package com.gamescrcpy.companion

import android.content.Context
import android.net.nsd.NsdManager
import android.net.nsd.NsdServiceInfo
import android.os.Build
import androidx.annotation.RequiresApi
import java.io.DataInputStream
import java.io.IOException
import java.net.Inet4Address
import java.net.InetSocketAddress
import java.net.Socket
import java.security.SecureRandom
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.locks.ReentrantLock
import kotlin.concurrent.withLock

enum class LanState { IDLE, PAIRING, SEARCHING, CONNECTED, FAILED }

data class LanAddress(val host: String, val port: Int)

fun interface Discovery {
    fun find(names: Set<String>, timeoutMillis: Long): Map<String, LanAddress>
}

interface PairingSource {
    val phone: ByteArray

    fun all(): List<Pairing>

    fun remember(latest: Pairing)
}

class LanConnector(
    private val pairings: PairingSource,
    private val discovery: Discovery,
    private val deliver: (LanConnection) -> Unit,
    private val events: Events,
    private val timing: Timing = Timing(),
    private val keepTrying: () -> Boolean = { true },
) : AutoCloseable {

    data class Timing(
        val connectMillis: Int = 3_000,
        val handshakeMillis: Int = 5_000,
        val discoverMillis: Long = 4_000,
        val firstBackoffMillis: Long = 2_000,
        val mostBackoffMillis: Long = 30_000,
        val stableMillis: Long = 10_000,
        val searchMillis: Long = 120_000,
    )

    interface Events {
        fun state(state: LanState)

        fun paired(pairing: Pairing)

        fun finished() = Unit
    }

    private sealed interface Outcome {
        class Joined(val connection: LanConnection, val pc: ByteArray) : Outcome

        class OtherPc(val pc: String) : Outcome

        data object Failed : Outcome
    }

    private val lock = ReentrantLock()
    private val changed = lock.newCondition()
    private val random = SecureRandom()
    private var running = true
    private var nudged = false
    private var resetBackoff = false
    private var searchBegan = 0L
    private var pending: QrLink? = null
    private var worker: Thread? = null

    @Volatile
    private var current: LanConnection? = null

    val isConnected: Boolean
        get() = current != null

    fun isSearching(): Boolean = lock.withLock { running && worker != null && current == null }

    fun start(link: QrLink?) {
        lock.withLock {
            if (!running) {
                return
            }
            if (link != null) {
                pending = link
            }
            searchBegan = System.nanoTime()
            nudged = true
            resetBackoff = true
            changed.signalAll()
            startWorkerLocked()
        }
        if (link != null) {
            current?.close()
        }
    }

    fun nudge() {
        lock.withLock {
            if (!running) {
                return
            }
            searchBegan = System.nanoTime()
            nudged = true
            resetBackoff = true
            changed.signalAll()
            if (keepTrying()) {
                startWorkerLocked()
            }
        }
    }

    private fun startWorkerLocked() {
        if (worker == null) {
            worker = Thread(::run, "companion-lan").also {
                it.isDaemon = true
                it.start()
            }
        }
    }

    fun stop() {
        lock.withLock {
            running = false
            changed.signalAll()
        }
    }

    override fun close() {
        stop()
        current?.close()
    }

    private fun run() {
        var backoff = timing.firstBackoffMillis
        while (isRunning()) {
            if (finishIfExpiredBeforeAttempt()) {
                return
            }
            if (takeBackoffReset()) {
                backoff = timing.firstBackoffMillis
            }
            val link = takePending()
            val connection = if (link != null) {
                events.state(LanState.PAIRING)
                pair(link)
            } else {
                events.state(LanState.SEARCHING)
                reconnect()
            }
            if (connection != null) {
                if (hasPending()) {
                    connection.close()
                    continue
                }
                val active = lock.withLock {
                    if (!running) {
                        false
                    } else {
                        current = connection
                        true
                    }
                }
                if (!active) {
                    connection.close()
                    continue
                }
                events.state(LanState.CONNECTED)
                val began = System.nanoTime()
                deliver(connection)
                connection.awaitClosed(Long.MAX_VALUE)
                lock.withLock {
                    current = null
                    searchBegan = System.nanoTime()
                }
                if (!keepTrying()) {
                    val idle = lock.withLock {
                        val stop = pending == null
                        if (stop) {
                            worker = null
                        }
                        stop
                    }
                    if (idle) {
                        events.state(LanState.IDLE)
                        events.finished()
                        return
                    }
                    continue
                }
                if (System.nanoTime() - began >= TimeUnit.MILLISECONDS.toNanos(timing.stableMillis)) {
                    backoff = timing.firstBackoffMillis
                    continue
                }
                val wait = remainingSearchMillis()
                if (wait <= 0L && finishIfExpiredBeforeAttempt()) {
                    return
                }
                events.state(LanState.SEARCHING)
                pause(backoff.coerceAtMost(wait))
                backoff = if (takeBackoffReset()) {
                    timing.firstBackoffMillis
                } else {
                    (backoff * 2).coerceAtMost(timing.mostBackoffMillis)
                }
                continue
            }
            val paired = pairings.all().isNotEmpty()
            var timedOut = false
            val exhausted = lock.withLock {
                timedOut = pending == null && !nudged && paired && keepTrying() && searchExpiredLocked()
                val none = pending == null && (!paired || !keepTrying() || timedOut)
                if (none) {
                    worker = null
                }
                none
            }
            if (exhausted) {
                events.state(
                    when {
                        timedOut && link == null -> LanState.IDLE
                        link != null || paired -> LanState.FAILED
                        else -> LanState.IDLE
                    },
                )
                events.finished()
                return
            }
            events.state(if (link != null) LanState.FAILED else LanState.SEARCHING)
            pause(backoff.coerceAtMost(remainingSearchMillis()))
            backoff = if (takeBackoffReset()) {
                timing.firstBackoffMillis
            } else {
                (backoff * 2).coerceAtMost(timing.mostBackoffMillis)
            }
        }
        lock.withLock { worker = null }
        events.finished()
    }

    private fun pair(link: QrLink): LanConnection? {
        val joined = join(link.host, link.port, link.token, link.key, null) as? Outcome.Joined ?: return null
        val pairing = Pairing(Hex.encode(joined.pc), Hex.encode(link.key), link.host, link.port)
        pairings.remember(pairing)
        events.paired(pairing)
        return joined.connection
    }

    private fun reconnect(): LanConnection? {
        val known = pairings.all()
        if (known.isEmpty()) {
            return null
        }
        val byPc = known.associateBy { it.pc }
        val seenAt = HashMap<LanAddress, String>()
        for (pairing in known) {
            val endpoint = LanAddress(pairing.host, pairing.port)
            val seen = seenAt[endpoint]
            if (seen != null && seen != pairing.pc) {
                continue
            }
            when (val outcome = attemptOutcome(pairing, pairing.host, pairing.port)) {
                is Outcome.Joined -> return outcome.connection
                is Outcome.OtherPc -> {
                    seenAt[endpoint] = outcome.pc
                    val actual = byPc[outcome.pc]
                    if (actual != null) {
                        (attemptOutcome(actual, pairing.host, pairing.port) as? Outcome.Joined)?.let { return it.connection }
                    }
                }
                Outcome.Failed -> Unit
            }
            if (!isRunning() || hasPending()) {
                return null
            }
        }
        val names = known.associateBy { "gs-" + it.pc }
        val discoverWait = remainingSearchMillis().coerceIn(1L, timing.discoverMillis)
        for ((name, address) in discovery.find(names.keys, discoverWait)) {
            val pairing = names[name] ?: continue
            if (address.host == pairing.host && address.port == pairing.port) {
                continue
            }
            (attemptOutcome(pairing, address.host, address.port) as? Outcome.Joined)?.let { return it.connection }
        }
        return null
    }

    private fun attemptOutcome(pairing: Pairing, host: String, port: Int): Outcome {
        val outcome = join(host, port, "", pairing.keyBytes, pairing.pcBytes)
        if (outcome is Outcome.Joined) {
            pairings.remember(pairing.copy(host = host, port = port))
        }
        return outcome
    }

    private fun join(host: String, port: Int, token: String, key: ByteArray, expectedPc: ByteArray?): Outcome {
        if (key.size != LanCodec.KEY_SIZE) {
            return Outcome.Failed
        }
        val socket = Socket()
        try {
            socket.connect(InetSocketAddress(host, port), timing.connectMillis)
            socket.soTimeout = timing.handshakeMillis
            socket.tcpNoDelay = true
            val nonce = ByteArray(LanCodec.NONCE_SIZE).also { random.nextBytes(it) }
            val hello = LanCodec.hello(token, pairings.phone, nonce)
            val output = socket.getOutputStream()
            output.write(hello)
            output.flush()
            val answer = ByteArray(LanCodec.REPLY_SIZE)
            DataInputStream(socket.getInputStream()).readFully(answer)
            val reply = LanCodec.parseReply(answer)
            if (reply.status != LanStatus.ACCEPTED) {
                socket.close()
                return Outcome.Failed
            }
            if (expectedPc != null && !reply.pc.contentEquals(expectedPc)) {
                socket.close()
                return Outcome.OtherPc(Hex.encode(reply.pc))
            }
            socket.soTimeout = 0
            val session = LanCodec.sessionKey(key, hello, answer)
            return Outcome.Joined(LanConnection(socket, session, Hex.encode(reply.pc), key.copyOf()), reply.pc)
        } catch (e: IOException) {
            runCatching { socket.close() }
            return Outcome.Failed
        } catch (e: IllegalArgumentException) {
            runCatching { socket.close() }
            return Outcome.Failed
        }
    }

    private fun isRunning(): Boolean = lock.withLock { running }

    private fun hasPending(): Boolean = lock.withLock { pending != null }

    private fun takeBackoffReset(): Boolean = lock.withLock {
        resetBackoff.also { resetBackoff = false }
    }

    private fun takePending(): QrLink? = lock.withLock {
        nudged = false
        pending.also { pending = null }
    }

    private fun finishIfExpiredBeforeAttempt(): Boolean {
        val paired = pairings.all().isNotEmpty()
        val stop = lock.withLock {
            val done = running && pending == null && !nudged && (!paired || !keepTrying() || searchExpiredLocked())
            if (done) {
                worker = null
            }
            done
        }
        if (stop) {
            events.state(LanState.IDLE)
            events.finished()
        }
        return stop
    }

    private fun searchExpiredLocked(): Boolean =
        System.nanoTime() - searchBegan >= TimeUnit.MILLISECONDS.toNanos(timing.searchMillis)

    private fun remainingSearchMillis(): Long = lock.withLock {
        val elapsed = System.nanoTime() - searchBegan
        val left = TimeUnit.MILLISECONDS.toNanos(timing.searchMillis) - elapsed
        if (left <= 0L) 0L else TimeUnit.NANOSECONDS.toMillis(left + 999_999L)
    }

    private fun pause(millis: Long) {
        if (millis <= 0L) {
            return
        }
        lock.withLock {
            if (running && !nudged && pending == null) {
                try {
                    changed.await(millis, TimeUnit.MILLISECONDS)
                } catch (e: InterruptedException) {
                    Thread.currentThread().interrupt()
                    running = false
                }
            }
        }
    }
}

class NsdDiscovery(private val context: Context) : Discovery {
    private val nsd: NsdManager? = context.getSystemService(NsdManager::class.java)

    override fun find(names: Set<String>, timeoutMillis: Long): Map<String, LanAddress> {
        val manager = nsd ?: return emptyMap()
        if (names.isEmpty()) {
            return emptyMap()
        }
        val found = ConcurrentHashMap<String, LanAddress>()
        val done = CountDownLatch(1)
        val record = { name: String, address: LanAddress ->
            found[name] = address
            if (found.keys.containsAll(names)) {
                done.countDown()
            }
        }
        val listener = object : NsdManager.DiscoveryListener {
            override fun onDiscoveryStarted(serviceType: String) = Unit

            override fun onDiscoveryStopped(serviceType: String) = Unit

            override fun onStartDiscoveryFailed(serviceType: String, errorCode: Int) {
                done.countDown()
            }

            override fun onStopDiscoveryFailed(serviceType: String, errorCode: Int) = Unit

            override fun onServiceLost(serviceInfo: NsdServiceInfo) = Unit

            override fun onServiceFound(serviceInfo: NsdServiceInfo) {
                val name = serviceInfo.serviceName
                if (name in names && !found.containsKey(name)) {
                    resolve(manager, serviceInfo) { address -> record(name, address) }
                }
            }
        }
        try {
            manager.discoverServices(SERVICE_TYPE, NsdManager.PROTOCOL_DNS_SD, listener)
        } catch (e: IllegalArgumentException) {
            return emptyMap()
        }
        try {
            done.await(timeoutMillis, TimeUnit.MILLISECONDS)
        } catch (e: InterruptedException) {
            Thread.currentThread().interrupt()
        }
        runCatching { manager.stopServiceDiscovery(listener) }
        return HashMap(found)
    }

    private fun resolve(manager: NsdManager, info: NsdServiceInfo, resolved: (LanAddress) -> Unit) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            follow(manager, info, resolved)
        } else {
            resolveOld(manager, info, resolved)
        }
    }

    @RequiresApi(Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
    private fun follow(manager: NsdManager, info: NsdServiceInfo, resolved: (LanAddress) -> Unit) {
        val callback = object : NsdManager.ServiceInfoCallback {
            override fun onServiceInfoCallbackRegistrationFailed(errorCode: Int) = Unit

            override fun onServiceUpdated(serviceInfo: NsdServiceInfo) {
                val addresses = serviceInfo.hostAddresses
                val host = addresses.firstOrNull { it is Inet4Address } ?: addresses.firstOrNull()
                val text = host?.hostAddress
                if (text != null) {
                    resolved(LanAddress(text, serviceInfo.port))
                    runCatching { manager.unregisterServiceInfoCallback(this) }
                }
            }

            override fun onServiceLost() = Unit

            override fun onServiceInfoCallbackUnregistered() = Unit
        }
        try {
            manager.registerServiceInfoCallback(info, context.mainExecutor, callback)
        } catch (e: IllegalArgumentException) {
            return
        }
    }

    @Suppress("DEPRECATION")
    private fun resolveOld(manager: NsdManager, info: NsdServiceInfo, resolved: (LanAddress) -> Unit) {
        manager.resolveService(info, object : NsdManager.ResolveListener {
            override fun onResolveFailed(serviceInfo: NsdServiceInfo, errorCode: Int) = Unit

            override fun onServiceResolved(serviceInfo: NsdServiceInfo) {
                val text = serviceInfo.host?.hostAddress ?: return
                resolved(LanAddress(text, serviceInfo.port))
            }
        })
    }

    private companion object {
        const val SERVICE_TYPE = "_gs-companion._tcp"
    }
}

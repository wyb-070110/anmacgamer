package com.gamescrcpy.companion

import android.app.PendingIntent
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService

class ConnectTileService : TileService() {
    private val main = Handler(Looper.getMainLooper())
    private val listener = CompanionState.Listener { main.post { update() } }

    override fun onStartListening() {
        super.onStartListening()
        CompanionState.addListener(listener)
        update()
    }

    override fun onStopListening() {
        CompanionState.removeListener(listener)
        main.removeCallbacksAndMessages(null)
        super.onStopListening()
    }

    override fun onClick() {
        super.onClick()
        if (PairingStore(this).all().isEmpty()) {
            openHome()
            return
        }
        try {
            startForegroundService(Intent(this, CompanionService::class.java).setAction(CompanionService.ACTION_CONNECT))
        } catch (e: IllegalStateException) {
            openHome()
        }
        update()
    }

    private fun update() {
        val tile = qsTile ?: return
        tile.state = if (CompanionState.connected) Tile.STATE_ACTIVE else Tile.STATE_INACTIVE
        tile.updateTile()
    }

    private fun openHome() {
        if (isLocked) {
            unlockAndRun { launchHome() }
        } else {
            launchHome()
        }
    }

    private fun launchHome() {
        val intent = Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            val pending = PendingIntent.getActivity(
                this,
                0,
                intent,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            startActivityAndCollapse(pending)
        } else {
            legacyOpen(intent)
        }
    }

    @Suppress("DEPRECATION", "StartActivityAndCollapseDeprecated")
    private fun legacyOpen(intent: Intent) {
        startActivityAndCollapse(intent)
    }
}

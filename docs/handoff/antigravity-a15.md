# A15 — the companion's 2-minute search does not stop on the phone (for Antigravity, 2026-12-03)

Work only in `~/GameScrcpy-macos-antigravity` (branch `mac/antigravity`). Start with
`git merge --ff-only ccr-e32722c2-75w11u` (A13 is merged there as `0d5d5a0`; this file comes after it). Rules:
`.agents/rules/project.md`. No push, tag, release, downloads (the Gradle cache is complete again, build with
`--offline`), no `brew`, do not touch the phone. Report at the end of `docs/handoff/antigravity.md`, commit on
`mac/antigravity`.

## What was measured (2026-12-02, Galaxy SM-F971B, Android 17, companion 2.3.4, Clash VPN running on the phone)

- Good: over wireless debugging the Mac now starts a stopped companion (`RUN_ANY_IN_BACKGROUND` → allow). Keep it.
- Bad: with the Mac app quit, `am start -n com.gamescrcpy.companion/.MainActivity` at ~20:53:15 started a search.
  At 150 s and still at 20:56 (3+ min) the service was running, the notification said 正在找电脑, and
  `TcpMetricsLogger` showed connects every ~3 s to the stored addresses `192.168.1.6:27185`, `:59104`, `:62359`
  (`err=110` timeouts after 3 s, some `err=115` after 17 ms). Two pairings are stored. Nobody touched the phone.
- The unit tests for the window (`LanConnectorTest.searchingStopsAfterSearchMillis…`, `aConnectionThatEndsStarts…`)
  pass, so something on the phone keeps restarting the window. The companion logs nothing, so it is not known what.

Suspects in `LanConnector.kt` / `CompanionService.kt`: `nudge()` from `watchNetwork`'s `onAvailable` (VPN on the
phone: the default network may come and go or be re-announced), `start()` through `ACTION_CONNECT` (MainActivity
`onCreate`, the tile), `syncChanged`, and `searchBegan = System.nanoTime()` after any connection ends — a connection
that is delivered and drops at once (for example `OtherPc`/handshake paths) restarts the window every loop.

## Do

1. Logging (`android.util.Log`, tag `GsLan`, info level, no keys or tokens, pc ids shortened to 6 hex): window
   (re)started and why (start / nudge with the network id / connection ended after N ms), each attempt's endpoint and
   outcome, discovery results, window expired, worker finished, service stop decision in `stopIfIdle`
   (which condition kept it alive).
2. Make the window robust whatever the cause turns out to be, with unit tests that fail before the change:
   - a connection that ends before `stableMillis` does **not** restart the window (only one that was stable does);
   - `onAvailable` for the network that was already the default does not nudge (remember the last network; a real
     change does);
   - repeated `ACTION_CONNECT`/`start(null)` while already searching does not extend the window beyond one
     `searchMillis` from the user's last explicit action (the tile, the Connect button and opening the app count as
     explicit; keep that).
3. `./gradlew :companion:testDebugUnitTest :companion:assembleDebug --offline` (env from the rules). The known
   failure `MirrorServerTest.closingAChannelFlushesControlFramesQueuedBeforeClose` exists on the main line already;
   leave it, list it. Bump to 2.3.5 / versionCode 13.
4. Report: what you changed, the tests, and the exact `adb logcat -s GsLan` reading Claude should take in the phone
   test (Claude asks the user first).

# A13 — companion: starts from adb every time, stops searching after a while (for Antigravity, 2026-12-02)

Work only in `~/GameScrcpy-macos-antigravity` (branch `mac/antigravity`). Start with
`git merge --ff-only ccr-e32722c2-75w11u` (head `049dd26` or newer, plus this file's commit). Rules and commands:
`.agents/rules/project.md`. No push, no tag, no release, no downloads, no `brew`. Do not touch the phone until the
user says so (through Claude). Report at the end of `docs/handoff/antigravity.md`; one commit per part.

## Part 1 — the Mac cannot start the companion over wireless debugging (cause found, fix is one call)

Measured on the user's Galaxy (SM-F971B, Android 17, companion 2.3.3) on 2026-12-02:
- Mac log, three times (18:57, 19:08, 19:12): `the companion could not be started: Starting service: Intent {
  cmp=com.gamescrcpy.companion/.CompanionService (has extras) } Error: Not found; no service started.`
- Phone logcat at the same moments: `ActivityManager: Background start not allowed: service ... from pid=... uid=2000
  pkg=com.android.shell startFg?=true`. The companion process was not running (it only started at 19:13 when the user
  opened the app by hand); once it runs, starting works. That is why it fails "sometimes".
- `cmd appops get com.gamescrcpy.companion RUN_ANY_IN_BACKGROUND` → `default`. Other apps on that phone: `allow`
  (Clash, Instagram, Pinduoduo) or `ignore` (Amazon, restricted). AOSP `ActiveServices.appRestrictedAnyInBackground`
  treats anything but `MODE_ALLOWED` as restricted, so a foreground-service start from adb into a stopped process
  returns null → "Not found". Standby bucket is 10 (active), not in the restricted list of `AppStateTracker`.

Fix in `src/app/CompanionLink.cpp`: after `grantCapture();` in the start path (around line 615) call a new
`allowBackgroundStart()` that runs `appops set com.gamescrcpy.companion RUN_ANY_IN_BACKGROUND allow` (declare it next
to `grantCapture()` in `CompanionLink.h`; add a comment with the reason above). `allow` is what an app has with the
normal "Optimized" battery setting: it is **not** a battery-optimisation exemption, do not add `deviceidle whitelist`.
Update `tests/unit/app/CompanionLinkTests.cpp` (the ordered command list in "asks before installing, then pushes,
installs, grants, starts and connects" and the command count after stop) and add a check that the appops set comes
before `am start-foreground-service`.

## Part 2 — the companion searches for the computer forever (battery)

Today (`android/companion/.../LanConnector.kt`, `run()`): with auto connect on and at least one pairing, while not
connected it tries each stored host:port, then a 4 s mDNS search (`NsdDiscovery`), then waits 2 s doubling to 30 s,
**without end**, inside a foreground service with a notification. With the Mac off, the phone wakes Wi-Fi every 30 s
all night.

Wanted: search only for a while after a reason, then stop completely.
- `LanConnector.Timing.searchMillis = 120_000`. The window restarts on `start()`, `nudge()` and when a connection ends.
  When it runs out with no pending QR link, the worker ends as it does today when exhausted. Add a way for the
  service to know the worker ended (e.g. `Events.finished()` with a default body, and `isSearching()` under the lock
  so a `start()` racing with it is not lost).
- `CompanionService`: when the connector finished, the LAN link is not connected, there is no adb server (`server`)
  and no mirror, stop the service (`stopSelf()`; `onDestroy` already tears everything down) so the notification goes.
- Reasons that start a search (already wired, keep them): opening the companion (`MainActivity.onCreate` →
  `connectNow()`), the **Connect** button on the home page, a Wi-Fi change while the service runs (`watchNetwork` →
  `nudge`), the end of an adb session (`ServerEvents.ended` → `startLan(null)`), a QR scan.
- Add a Quick Settings tile "Connect to computer" / "连接电脑" (`TileService`, `ACTION_QS_TILE`, permission
  `BIND_QUICK_SETTINGS_TILE`): on click, if paired, `startForegroundService(ACTION_CONNECT)`; if Android refuses
  (`ForegroundServiceStartNotAllowedException` / `IllegalStateException`), open `MainActivity` with
  `startActivityAndCollapse` (PendingIntent form on API 34+). Tile active while connected. Reuse an existing drawable.
- Home page: when paired, not connected and not searching, the note says (new string, both languages) "Stopped looking
  for the computer to save battery. Tap Connect to look again." / "为省电已停止寻找电脑。点"连接"再找一次。" instead
  of `home_idle`.
- Not doable without changing the Mac's USB handshake: waking the companion when the AOA cable is plugged in (the Mac
  only registers HID devices, the phone never enters accessory mode). Leave it.
- Tests: `android/companion/src/test/.../LanConnectorTest.kt` — the search stops after `searchMillis` with a fake
  discovery that finds nothing; `nudge()`/`start()` restart it; a connection that ends starts a new window. Use the
  test timing hooks, no real sleeps beyond what the existing tests do. Bump the companion to 2.3.4 / versionCode 12.

## Checks

`./gradlew :companion:testDebugUnitTest :companion:assembleDebug --offline` (gradle line in the rules),
`cmake --build --preset mac-app`, `ctest --preset mac-app -j8` (all pass), `python3 tools/check_source_rules.py`.
Then stop and report; Claude asks the user before the phone test (wireless debugging, companion not running →
the Mac must start it; then leave the phone unconnected 2 minutes → notification gone).

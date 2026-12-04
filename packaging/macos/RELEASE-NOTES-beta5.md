# anmacgamer 2.2.1 beta 5

Fifth macOS beta build / 第五个 macOS 测试版。
File / 文件：`anmacgamer-2.2.1-beta5-macos-universal.dmg` (Apple silicon and Intel, universal / Apple 芯片与 Intel 通用)

## English

### What is new since beta 4

- Companion comes back after wireless debugging drops: if wireless debugging drops for a moment while you mirror, the companion now reconnects as soon as the picture returns, instead of staying off until mirroring is restarted.
- Companion 2.3.6: a new start from the computer no longer fails with "the companion did not start listening" after the companion stopped on its own (idle or stopped). The Mac installs 2.3.6 on the phone the next time it starts the companion over USB or wireless debugging.

Beta 4 installs this update by itself (**anmacgamer > Check for Updates...**, or within a day), downloading only what changed.

### Requirements and install

- macOS 14 Sonoma or later (Apple silicon or Intel); Android 9 or later (Android 11+ for wireless debugging and audio). `adb` is bundled.
- From beta 4: nothing to do, the update arrives by itself.
- From beta 3 or earlier, or a new install: open the `.dmg` and drag `anmacgamer.app` to Applications. Beta builds are ad-hoc signed: on first launch, right-click `anmacgamer` in Applications and choose **Open**. If macOS says it is damaged, run once in Terminal:
  ```bash
  xattr -dr com.apple.quarantine /Applications/anmacgamer.app
  ```
- Allow Local Network when using wireless debugging or companion Wi-Fi mirroring.

### Known issues

- Beta 3 and earlier cannot update themselves: install from the DMG once.
- The first launch of a new version, including one installed by an automatic update, asks once for the login Keychain password (choose **Always Allow**); macOS may also ask again for Local Network or other permissions, because beta builds have no Developer ID signature.
- **anmacgamer Companion** must be installed once over USB debugging (or wireless debugging) before mirroring without USB debugging.
- Mirroring through the companion uses Android screen capture, which shows a black screen in apps that block capture.
- Capture cards, Bluetooth LE devices, and extension video filters are not available on macOS yet; USB AOA touch and serial devices have had limited hardware testing.
- On Intel Macs, TypeScript scripts run as usual, but the editor skips type checking.

## 中文

### 相比 beta 4 的变化

- 无线调试断开后伴侣自动恢复：投屏时无线调试短暂断开，画面恢复后伴侣会立即重新连上，不再一直关着、要重新开始投屏才恢复。
- 伴侣 2.3.6：伴侣自行停止（空闲或被停止）后，电脑再次启动它时不再报“伴侣没有开始监听”。下次通过 USB 调试或无线调试启动伴侣时，Mac 会自动把手机上的伴侣更新到 2.3.6。

已装 beta 4 的用户会自动收到这次更新（**anmacgamer > 检查更新…**，或一天之内自动检查），只下载有改动的部分。

### 系统要求与安装

- macOS 14 Sonoma 及以上（Apple 芯片或 Intel）；Android 9 及以上（无线调试与声音转发需 Android 11+），程序自带 `adb`。
- 从 beta 4 升级：无需任何操作，更新会自动到来。
- 从 beta 3 或更早版本升级、或首次安装：打开 `.dmg`，将 `anmacgamer.app` 拖入“应用程序”。测试版无开发者签名，首次打开请在“应用程序”中右键 `anmacgamer` 选择**打开**。若提示“已损坏”，在终端运行一次：
  ```bash
  xattr -dr com.apple.quarantine /Applications/anmacgamer.app
  ```
- 使用无线调试或伴侣 Wi-Fi 投屏时，请允许“本地网络”权限。

### 已知问题

- beta 3 及更早版本无法自动更新：请用 DMG 手动安装一次。
- 新版本首次启动（包括自动更新装上的版本）会询问一次登录钥匙串密码（请选“始终允许”）；由于测试版没有开发者签名，macOS 也可能再次询问“本地网络”等权限。
- 免 USB 调试投屏前，需先通过 USB 调试（或无线调试）安装一次 **anmacgamer 伴侣**。
- 伴侣投屏使用 Android 屏幕录制，在禁止录屏的应用里会显示黑屏。
- macOS 暂不支持采集卡、蓝牙 LE 设备与扩展视频滤镜；USB AOA 触控与串口设备的实机测试仍有限。
- 在 Intel Mac 上 TypeScript 脚本照常运行，但编辑器不做类型检查。

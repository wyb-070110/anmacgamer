# anmacgamer 2.2.1 beta 4

Fourth macOS beta build / 第四个 macOS 测试版。
File / 文件：`anmacgamer-2.2.1-beta4-macos-universal.dmg` (Apple silicon and Intel, universal / Apple 芯片与 Intel 通用)

## English

### What is new since beta 3

- Automatic updates: anmacgamer now updates itself. It checks once a day, and you can check yourself with **anmacgamer > Check for Updates...** or **Settings > About > Updates**. An update downloads only what changed (usually a few MB), installs, and restarts the app; no more DMGs to drag. **This is the last version you install by hand.** Updates are signed, and the app installs only updates signed with the anmacgamer release key.
- Key map editor on macOS: key fields now recognise the keys you type (before, they named nothing on macOS). Control maps to `Ctrl`, and Command maps to the Windows key, as in the mirror window.
- Mac keyboard picker: a button next to each key field opens a MacBook keyboard. Click a key to bind it, latch `Shift`, `Control` or `Option` first for combinations, or pick a mouse button or the wheel. Use it for keys macOS takes before the app sees them.
- Mirror window: a Screenshot button saves the current picture as a PNG next to your recordings. It works on every connection (adb and companion mirroring) and can sit on the toolbar (**More > Toolbar buttons...**); otherwise it is in the More menu and the menu bar.
- Companion 2.3.5: the companion looks for the computer for two minutes and then stops, with a Connect tile to look again; starting the companion over USB debugging also works when Android restricts apps in the background.

### Requirements and install

- macOS 14 Sonoma or later (Apple silicon or Intel); Android 9 or later (Android 11+ for wireless debugging and audio). `adb` is bundled.
- Open the `.dmg` and drag `anmacgamer.app` to Applications.
- Beta builds are ad-hoc signed. On first launch, right-click `anmacgamer` in Applications and choose **Open**. If macOS says it is damaged, run once in Terminal:
  ```bash
  xattr -dr com.apple.quarantine /Applications/anmacgamer.app
  ```
  Versions that arrive through automatic updates open without this step.
- Allow Local Network when using wireless debugging or companion Wi-Fi mirroring.

### Known issues

- Beta 3 and earlier cannot update themselves: install beta 4 from the DMG once.
- The first launch of a new version, including one installed by an automatic update, asks once for the login Keychain password (choose **Always Allow**); macOS may also ask again for Local Network or other permissions, because beta builds have no Developer ID signature.
- **anmacgamer Companion** must be installed once over USB debugging (or wireless debugging) before mirroring without USB debugging.
- Mirroring through the companion uses Android screen capture, which shows a black screen in apps that block capture.
- Capture cards, Bluetooth LE devices, and extension video filters are not available on macOS yet; USB AOA touch and serial devices have had limited hardware testing.
- On Intel Macs, TypeScript scripts run as usual, but the editor skips type checking.

## 中文

### 相比 beta 3 的变化

- 自动更新：anmacgamer 现在可以自行更新。每天自动检查一次，也可以通过**anmacgamer > 检查更新…**或**设置 > 关于 > 更新**手动检查。更新只下载有改动的部分（通常几 MB），装好后自动重启应用，不必再手动拖 DMG。**这是最后一个需要手动安装的版本。**更新包带有签名，应用只安装用 anmacgamer 发布密钥签名的更新。
- macOS 上的键位编辑器：按键框现在能识别按下的键（此前在 macOS 上识别不出任何键）。与投屏窗口一致，Control 对应 `Ctrl`，Command 对应 Windows 键。
- Mac 键盘选择器：每个按键框旁新增按钮，打开一张 MacBook 键盘图。点一个键即可绑定；先锁定 `Shift`、`Control` 或 `Option` 可绑定组合键；也可选择鼠标按键或滚轮。适合绑定那些被 macOS 先拦截、应用收不到的键。
- 投屏窗口：新增截图按钮，把当前画面存为 PNG，放在录屏文件旁边。所有连接方式（adb 与伴侣投屏）都可用；可放到工具栏（**更多 > 工具栏按钮…**），否则在“更多”菜单与菜单栏里。
- 伴侣 2.3.5：伴侣搜索电脑两分钟后自动停止，可点“连接”磁贴重新搜索；在 Android 限制后台应用时，经 USB 调试启动伴侣也能正常启动。

### 系统要求与安装

- macOS 14 Sonoma 及以上（Apple 芯片或 Intel）；Android 9 及以上（无线调试与声音转发需 Android 11+），程序自带 `adb`。
- 打开 `.dmg`，将 `anmacgamer.app` 拖入“应用程序”。
- 测试版无开发者签名，首次打开请在“应用程序”中右键 `anmacgamer` 选择**打开**。若提示“已损坏”，在终端运行一次：
  ```bash
  xattr -dr com.apple.quarantine /Applications/anmacgamer.app
  ```
  之后通过自动更新装上的版本无需这一步。
- 使用无线调试或伴侣 Wi-Fi 投屏时，请允许“本地网络”权限。

### 已知问题

- beta 3 及更早版本无法自动更新：请用 DMG 手动安装一次 beta 4。
- 新版本首次启动（包括自动更新装上的版本）会询问一次登录钥匙串密码（请选“始终允许”）；由于测试版没有开发者签名，macOS 也可能再次询问“本地网络”等权限。
- 免 USB 调试投屏前，需先通过 USB 调试（或无线调试）安装一次 **anmacgamer 伴侣**。
- 伴侣投屏使用 Android 屏幕录制，在禁止录屏的应用里会显示黑屏。
- macOS 暂不支持采集卡、蓝牙 LE 设备与扩展视频滤镜；USB AOA 触控与串口设备的实机测试仍有限。
- 在 Intel Mac 上 TypeScript 脚本照常运行，但编辑器不做类型检查。

# A14 — key capture in the key map editor on macOS, and a Mac keyboard picker (for Antigravity, 2026-12-02)

Work only in `~/GameScrcpy-macos-antigravity-a14` (branch `mac/antigravity-a14`, its own worktree, so A13 can keep
running in `~/GameScrcpy-macos-antigravity`). It starts at the main line; first run `cmake --preset mac-app` there
(a fresh build folder). Rules and commands: `.agents/rules/project.md`. No push, tag, release, downloads, `brew`; never
edit `~/GameScrcpy-macos`; do not quit the user's running app. Report at the end of `docs/handoff/antigravity.md` in
this worktree and commit on `mac/antigravity-a14`.

## The bug

The user: when making a key map by hand, clicking a key field to listen for a key does not recognise the key.

Cause (read, please confirm by measuring): `src/ui/controls/KeyCaptureField.qml` emits
`keyCaptured(key, event.nativeScanCode, modifiers)`, and `src/app/qml/KeyFieldRow.qml` turns it into a name with
`ProfileEditor::inputOfKey(nativeScanCode, modifiers)` (`src/app/ProfileEditor.cpp` ~1165), which decodes a Windows
PC set-1 scan code (`input::KeyboardDecoder`). On macOS Qt gives no scan code (`nativeScanCode()` is 0); the Mac key
is in `nativeVirtualKey()` (kVK_*). So nothing decodes. The table to translate already exists:
`src/platform/src/mac/KeyCodes.h` (`kScanCodeOfKey`: kVK → PC scan code, `kExtended` for extended keys), used by
`InputCapture.mm`, `KeyboardLayout.mm`, `Foreground.mm`. Other users of `KeyCaptureField`: `DeclaredParams.qml`
(~207), `src/ui/blueprint/DetailField.qml` (~122), `Gallery.qml`; check all of them.

Fix: pass the native virtual key too (or instead on macOS) and translate it with the existing table through a small
platform function (no second table). Keep Windows behaviour unchanged. Check also: modifier-only keys (⌘ ⌥ ⌃ ⇧ as
keys), keys macOS or the app's own menu shortcuts swallow (F1–F12 with and without fn, ⌘-combos: `Keys.onShortcutOverride`
already accepts while capturing — verify it really wins over the menu bar), and the Chinese input method being on
while capturing. Unit test for the kVK → name path (e.g. kVK 0x00 → `KeyA`, 0x7B → left arrow, 0x37 → left Meta).

## The Mac keyboard picker

Next to each key field, a button that opens a picker showing a Mac keyboard (US ANSI layout as on a MacBook: Esc,
F1–F12, number row, letters, ⇪ ⇧ fn ⌃ ⌥ ⌘ space ⌘ ⌥, arrows; Mac key names and symbols as the key hints already use).
Clicking a key binds it exactly as a captured key would (same name, same conflict check); modifiers can be toggled
first for chords (e.g. ⌥+Q). Also mouse buttons and wheel as small buttons under it. It is the way to bind keys the
system takes before the app sees them. Build it in `src/ui/controls/` with the existing controls and `Theme` (look at
the sibling pop-ups in the key map editor and reuse their container, spacing and type; no new visual style), keyboard
accessible, both languages (`src/app/i18n/anmacgamer_zh_CN.ts`). Names must come from the same key-name code the
profiles use, not a hand-written list that can drift.

## Checks

`cmake --build --preset mac-app`, `ctest --preset mac-app -j8` (all pass), `python3 tools/check_source_rules.py`.
Then run the editor on the demo device with your own `GS_DATA_DIR`
(`build/mac-app/bin/anmacgamer.app/Contents/MacOS/anmacgamer --demo-device tests/data/video/emulator_h264.media`),
open the key map editor, capture A, F5, ⌥+Q, ⌘ alone and an arrow by typing, and bind the same through the picker;
save screenshots of the picker (`screencapture -x -o -l <window id>`) into the report folder. Report: cause as
measured, changes, checks, screenshot paths.

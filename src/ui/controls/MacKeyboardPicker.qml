pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
import Anmacgamer.Theme

// A MacBook keyboard (US layout) to bind a key by clicking it: for keys macOS takes before the app sees them
// (F1–F12 without fn, Mission Control, ⌘ combinations) and for anyone who prefers to point. Keys are placed by their
// macOS key codes (kVK_*); the owner turns a code into the profile's key name, so names never come from this file.
// ⇧ ⌃ ⌥ latch for a combination; a latched one clicked again is bound on its own. ⌘ is a key of its own (profiles
// name it the Windows key) and never part of a combination, like fn, which has no key on a PC.
T.Popup {
    id: picker

    // The profile name of a key code with modifiers, or "" when the key cannot be bound.
    property var nameOf: (macKey, modifiers) => ""
    property int latched: Qt.NoModifier
    readonly property real unit: Theme.size.controlSmall
    readonly property real gap: Theme.space.xxs

    signal keyPicked(int macKey, int modifiers)
    signal mousePicked(int button, int modifiers)
    signal wheelPicked(int dx, int dy, int modifiers)

    readonly property var rows: [
        [[0x35, "esc", 1.75], [0x7A, "F1"], [0x78, "F2"], [0x63, "F3"], [0x76, "F4"], [0x60, "F5"], [0x61, "F6"],
         [0x62, "F7"], [0x64, "F8"], [0x65, "F9"], [0x6D, "F10"], [0x67, "F11"], [0x6F, "F12", 1.75]],
        [[0x32, "`"], [0x12, "1"], [0x13, "2"], [0x14, "3"], [0x15, "4"], [0x17, "5"], [0x16, "6"], [0x1A, "7"],
         [0x1C, "8"], [0x19, "9"], [0x1D, "0"], [0x1B, "-"], [0x18, "="], [0x33, "⌫", 1.5]],
        [[0x30, "⇥", 1.5], [0x0C, "Q"], [0x0D, "W"], [0x0E, "E"], [0x0F, "R"], [0x11, "T"], [0x10, "Y"], [0x20, "U"],
         [0x22, "I"], [0x1F, "O"], [0x23, "P"], [0x21, "["], [0x1E, "]"], [0x2A, "\\"]],
        [[0x39, "⇪", 1.75], [0x00, "A"], [0x01, "S"], [0x02, "D"], [0x03, "F"], [0x05, "G"], [0x04, "H"], [0x26, "J"],
         [0x28, "K"], [0x25, "L"], [0x29, ";"], [0x27, "'"], [0x24, "↩", 1.75]],
        [[0x38, "⇧", 2.25], [0x06, "Z"], [0x07, "X"], [0x08, "C"], [0x09, "V"], [0x0B, "B"], [0x2D, "N"], [0x2E, "M"],
         [0x2B, ","], [0x2F, "."], [0x2C, "/"], [0x3C, "⇧", 2.25]],
        [[0x3F, "fn"], [0x3B, "⌃"], [0x3A, "⌥"], [0x37, "⌘", 1.25], [0x31, "", 5], [0x36, "⌘", 1.25], [0x3D, "⌥"]]
    ]

    function modifierOf(macKey: int): int {
        switch (macKey) {
        case 0x38:
        case 0x3C:
            return Qt.ShiftModifier
        case 0x3B:
            return Qt.MetaModifier // macOS Control, as Qt reports it there
        case 0x3A:
        case 0x3D:
            return Qt.AltModifier
        default:
            return Qt.NoModifier
        }
    }

    function press(macKey: int) {
        const modifier = modifierOf(macKey)
        if (modifier !== Qt.NoModifier && (latched & modifier) === 0) {
            latched |= modifier
            return
        }
        const modifiers = modifier !== Qt.NoModifier ? Qt.NoModifier : latched
        latched = Qt.NoModifier
        close()
        keyPicked(macKey, modifiers)
    }

    implicitWidth: implicitContentWidth + leftPadding + rightPadding
    implicitHeight: implicitContentHeight + topPadding + bottomPadding
    padding: Theme.space.md
    margins: Theme.space.sm
    focus: true
    closePolicy: T.Popup.CloseOnEscape | T.Popup.CloseOnPressOutsideParent
    onAboutToShow: latched = Qt.NoModifier

    Accessible.role: Accessible.Dialog
    Accessible.name: qsTr("Mac keyboard")

    background: PopupSurface {
        radius: Theme.radius.lg
    }

    contentItem: Column {
        spacing: Theme.space.sm

        Text {
            width: board.width
            textFormat: Text.PlainText
            text: qsTr("Click a key. For a combination click ⇧, ⌃ or ⌥ first; click one of them twice to use it alone.")
            wrapMode: Text.Wrap
            color: Theme.colors.textSecondary
            font.pixelSize: Theme.type.caption.size
        }

        Column {
            id: board

            spacing: picker.gap

            Repeater {
                model: picker.rows

                delegate: Row {
                    id: line

                    required property var modelData
                    required property int index

                    spacing: picker.gap

                    Repeater {
                        model: line.modelData

                        delegate: PickerKey {
                            required property var modelData

                            macKey: modelData[0]
                            label: modelData[1]
                            span: modelData[2] ?? 1
                        }
                    }

                    // The inverted T of arrows at the end of the bottom row.
                    Row {
                        visible: line.index === picker.rows.length - 1
                        spacing: picker.gap

                        PickerKey {
                            macKey: 0x7B
                            label: "←"
                            tall: 0.5
                            anchors.bottom: parent.bottom
                        }

                        Column {
                            spacing: picker.gap

                            PickerKey { macKey: 0x7E; label: "↑"; tall: 0.5 }
                            PickerKey { macKey: 0x7D; label: "↓"; tall: 0.5 }
                        }

                        PickerKey {
                            macKey: 0x7C
                            label: "→"
                            tall: 0.5
                            anchors.bottom: parent.bottom
                        }
                    }
                }
            }
        }

        Row {
            spacing: picker.gap

            Repeater {
                model: [
                    { text: qsTr("Left click"), button: Qt.LeftButton },
                    { text: qsTr("Right click"), button: Qt.RightButton },
                    { text: qsTr("Middle click"), button: Qt.MiddleButton },
                    { text: qsTr("Wheel up"), dy: 120 },
                    { text: qsTr("Wheel down"), dy: -120 }
                ]

                delegate: Button {
                    required property var modelData

                    small: true
                    tone: "ghost"
                    text: modelData.text
                    focusPolicy: Qt.TabFocus
                    onClicked: {
                        const modifiers = picker.latched
                        picker.latched = Qt.NoModifier
                        picker.close()
                        if (modelData.button !== undefined)
                            picker.mousePicked(modelData.button, modifiers)
                        else
                            picker.wheelPicked(0, modelData.dy, modifiers)
                    }
                }
            }
        }
    }

    component PickerKey: T.AbstractButton {
        id: key

        property int macKey
        property string label
        property real span: 1
        property real tall: 1
        readonly property bool usable: picker.nameOf(macKey, Qt.NoModifier) !== ""
        readonly property bool held: picker.modifierOf(macKey) !== Qt.NoModifier
                                     && (picker.latched & picker.modifierOf(macKey)) !== 0

        width: picker.unit * span + picker.gap * (Math.ceil(span) - 1)
        height: tall < 1 ? (picker.unit - picker.gap) / 2 : picker.unit
        enabled: usable
        focusPolicy: Qt.TabFocus
        hoverEnabled: true
        opacity: enabled ? 1 : Theme.disabledOpacity

        Accessible.role: Accessible.Button
        Accessible.name: label === "" ? qsTr("Space") : label

        onClicked: picker.press(macKey)
        Keys.onReturnPressed: picker.press(macKey)
        Keys.onSpacePressed: picker.press(macKey)

        background: Rectangle {
            radius: Theme.radius.xs
            color: key.held ? Theme.colors.accent
                            : key.down ? Theme.colors.strokeDefault
                                       : key.hovered ? Theme.colors.bgElevated : Theme.colors.bgOverlay
            border.width: key.visualFocus ? Theme.size.focusRing : Theme.size.stroke
            border.color: key.visualFocus ? Theme.colors.accent : Theme.colors.strokeDefault
        }

        contentItem: Text {
            textFormat: Text.PlainText
            text: key.label
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: key.held ? Theme.colors.textOnAccent : Theme.colors.textPrimary
            font.pixelSize: key.label.length > 2 ? Theme.type.micro.size : Theme.type.caption.size
        }
    }
}

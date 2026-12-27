import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

Item {
    id: root

    property bool menuOpen: false
    property int selectedIndex: 0

    readonly property color bgMain: "#d9071426"
    readonly property color bgCard: "#eb091a30"
    readonly property color borderCyan: "#00e5ff"
    readonly property color cyan: "#22d3ee"
    readonly property color blueText: "#5ec8ff"
    readonly property color dangerRed: "#ff4d6d"
    readonly property color textMain: "#e6fbff"

    readonly property var actions: [
        { label: "Lock",     icon: "󰌾", danger: false, cmd: ["qs", "ipc", "call", "lockscreen", "lock"] },
        { label: "Suspend",  icon: "󰒲", danger: false, cmd: ["systemctl", "suspend"] },
        { label: "Reboot",   icon: "󰜉", danger: false, cmd: ["systemctl", "reboot"] },
        { label: "Shutdown", icon: "󰐥", danger: true,  cmd: ["systemctl", "poweroff"] }
    ]

    IpcHandler {
        target: "powermenu"
        function open(): void {
            root.selectedIndex = 0
            root.menuOpen = true
        }
        function close(): void {
            root.menuOpen = false
        }
        function toggle(): void {
            if (root.menuOpen) {
                root.menuOpen = false
            } else {
                root.selectedIndex = 0
                root.menuOpen = true
            }
        }
    }

    function runAction(idx: int): void {
        if (idx < 0 || idx >= root.actions.length) return
        const entry = root.actions[idx]
        root.menuOpen = false
        Quickshell.execDetached(entry.cmd)
    }

    PanelWindow {
        id: powerWin
        visible: root.menuOpen
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: "#66040b14"

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        MouseArea {
            anchors.fill: parent
            onClicked: root.menuOpen = false
        }

        Item {
            width: 560
            height: 220
            anchors.centerIn: parent
            clip: true

            MouseArea {
                anchors.fill: parent
                onClicked: {}
            }

            HudFrame {
                anchors.fill: parent
                notchW: 190
                cut: 16
                fillColor: root.bgMain
                strokeColor: root.borderCyan
                accentColor: root.cyan
            }

            Column {
                anchors.fill: parent
                anchors.leftMargin: 24
                anchors.rightMargin: 24
                anchors.topMargin: 28
                anchors.bottomMargin: 22
                spacing: 16

                Item {
                    width: parent.width
                    height: 26

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: "POWER MENU"
                        color: root.cyan
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 14
                        font.bold: true
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: "ESC / ENTER"
                        color: root.blueText
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                    }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 1
                        color: "#4d00e5ff"
                    }
                }

                Row {
                    width: parent.width
                    height: 116
                    spacing: 12

                    Repeater {
                        model: root.actions

                        delegate: Rectangle {
                            required property int index
                            required property var modelData

                            readonly property bool isSelected: root.selectedIndex === index || itemArea.containsMouse

                            width: Math.floor((parent.width - 36) / 4)
                            height: parent.height
                            radius: 6
                            color: isSelected
                                ? (modelData.danger ? "#33ff4d6d" : "#2900e5ff")
                                : root.bgCard
                            border.color: isSelected
                                ? (modelData.danger ? root.dangerRed : root.borderCyan)
                                : "#7300e5ff"
                            border.width: isSelected ? 2 : 1

                            Column {
                                anchors.centerIn: parent
                                width: parent.width - 10
                                spacing: 8

                                Text {
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    text: modelData.icon
                                    color: modelData.danger
                                        ? root.dangerRed
                                        : (isSelected ? root.cyan : root.blueText)
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 28
                                }

                                Text {
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                    text: modelData.label
                                    color: isSelected ? root.textMain : root.blueText
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 12
                                    font.bold: true
                                }
                            }

                            MouseArea {
                                id: itemArea
                                anchors.fill: parent
                                hoverEnabled: true
                                onEntered: root.selectedIndex = index
                                onClicked: root.runAction(index)
                            }
                        }
                    }
                }
            }

            FocusScope {
                anchors.fill: parent
                focus: root.menuOpen
                Keys.onEscapePressed: root.menuOpen = false
                Keys.onLeftPressed: root.selectedIndex = (root.selectedIndex + root.actions.length - 1) % root.actions.length
                Keys.onRightPressed: root.selectedIndex = (root.selectedIndex + 1) % root.actions.length
                Keys.onReturnPressed: root.runAction(root.selectedIndex)
                Keys.onEnterPressed: root.runAction(root.selectedIndex)
            }
        }
    }
}

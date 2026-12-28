import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Services.Pam

Item {
    id: root

    property bool locked: false
    property string password: ""
    property int attempts: 0
    property bool failed: false
    property string statusText: ""
    property string timeText: ""
    property string dateText: ""

    readonly property url wallpaper: "file://" + Quickshell.env("HOME") + "/.dotfiles/assets/hyperland_girl.jpg"

    readonly property color bgMain: "#d9071426"
    readonly property color borderCyan: "#00f2fe"
    readonly property color cyan: "#22d3ee"
    readonly property color blueText: "#006eff"
    readonly property color dangerRed: "#ff2e63"
    readonly property color inputBg: "#f20a0c10"

    Image {
        visible: false
        source: root.wallpaper
        asynchronous: false
        cache: true
    }

    IpcHandler {
        target: "lockscreen"
        function lock(): void { root.locked = true }
        function unlock(): void { root.locked = false }
    }

    PamContext {
        id: pam
        config: "login"

        onPamMessage: {
            if (pam.responseRequired) pam.respond(root.password)
        }

        onCompleted: (result) => {
            root.password = ""
            if (result === PamResult.Success) {
                root.attempts = 0
                root.failed = false
                root.statusText = ""
                root.locked = false
            } else {
                root.attempts += 1
                root.failed = true
                root.statusText = result === PamResult.Failed
                    ? "Incorrect password (" + root.attempts + ")"
                    : "Authentication error"
            }
        }

        onError: (error) => console.warn("PAM error:", PamError.toString(error))
    }

    function submitPassword(): void {
        if (pam.active || root.password.length === 0) return
        root.failed = false
        if (!pam.start()) {
            root.failed = true
            root.statusText = "Authentication error"
        }
    }

    Timer {
        interval: 1000
        running: root.locked
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!clockProc.running) clockProc.running = true
        }
    }

    Process {
        id: clockProc
        command: ["sh", "-c", "date '+%H:%M|%A, %d %B'"]
        stdout: SplitParser {
            onRead: (line) => {
                const parts = line.trim().split("|")
                if (parts.length >= 2) {
                    root.timeText = parts[0]
                    root.dateText = parts.slice(1).join("|")
                }
            }
        }
    }

    WlSessionLock {
        id: lock
        locked: root.locked

        WlSessionLockSurface {
            color: "#071426"

            Image {
                anchors.fill: parent
                source: root.wallpaper
                fillMode: Image.PreserveAspectCrop
                asynchronous: false
                cache: true
            }

            Rectangle {
                anchors.fill: parent
                color: "#59040b14"
            }

            Item {
                width: 460
                height: 310
                anchors.centerIn: parent

                HudFrame {
                    anchors.fill: parent
                    notchW: 160
                    cut: 16
                    fillColor: root.bgMain
                    strokeColor: root.failed ? root.dangerRed : root.borderCyan
                    accentColor: root.failed ? root.dangerRed : root.cyan
                }

                Column {
                    anchors.centerIn: parent
                    width: parent.width - 48
                    spacing: 12

                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: root.dateText
                        color: root.failed ? root.dangerRed : root.blueText
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 20
                    }

                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: root.timeText
                        color: root.failed ? root.dangerRed : root.borderCyan
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 70
                        font.bold: true
                    }

                    Rectangle {
                        width: 280
                        height: 52
                        anchors.horizontalCenter: parent.horizontalCenter
                        radius: 6
                        color: root.inputBg
                        border.color: root.failed ? root.dangerRed : root.borderCyan
                        border.width: 2

                        TextInput {
                            id: passInput
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 14
                            verticalAlignment: TextInput.AlignVCenter
                            horizontalAlignment: TextInput.AlignHCenter
                            echoMode: TextInput.Password
                            passwordCharacter: "●"
                            focus: root.locked
                            readOnly: pam.active
                            color: root.failed ? root.dangerRed : root.blueText
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 16
                            text: root.password
                            onTextChanged: root.password = text
                            Keys.onReturnPressed: root.submitPassword()
                            Keys.onEnterPressed: root.submitPassword()
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: passInput.text.length === 0 && !root.failed
                            text: "Enter Password..."
                            color: "#805ec8ff"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 13
                            font.italic: true
                        }
                    }

                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        visible: root.failed
                        text: root.statusText
                        color: root.dangerRed
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                        font.italic: true
                    }
                }
            }
        }
    }
}

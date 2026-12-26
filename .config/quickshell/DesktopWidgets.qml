import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

Item {
    id: root

    property bool widgetsVisible: true

    readonly property color bgMain: "#d9071426"
    readonly property color bgCard: "#eb091a30"
    readonly property color borderCyan: "#00e5ff"
    readonly property color cyan: "#22d3ee"
    readonly property color blueText: "#5ec8ff"
    readonly property color blueMid: "#2f8fdc"
    readonly property color textMain: "#e6fbff"
    readonly property color trough: "#f20c1a2e"

    property string sysTime: ""
    property int sysCpu: 0
    property int prevIdle: 0
    property int prevTotal: 0
    property int sysRam: 0
    property int sysTemp: 0
    property int sysDisk: 0
    property string sysWifi: "OFFLINE"
    property string sysBt: "NO BT"
    property string mediaTitle: "No media"
    property bool mediaPlaying: false

    IpcHandler {
        target: "widgets"
        function hide(): void { root.widgetsVisible = false }
        function reveal(): void { root.widgetsVisible = true }
        function toggle(): void { root.widgetsVisible = !root.widgetsVisible }
    }

    PanelWindow {
        id: sys_dashboard
        visible: root.widgetsVisible
        anchors {
            top: true
            right: true
        }
        margins {
            top: 56
            right: 18
        }
        implicitWidth: 332
        implicitHeight: 228
        color: "transparent"

        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        Item {
            anchors.fill: parent
            clip: true

            HudFrame {
                anchors.fill: parent
                notchW: 132
                cut: 14
                fillColor: root.bgMain
                strokeColor: root.borderCyan
                accentColor: root.cyan
            }

            Column {
                anchors.fill: parent
                anchors.leftMargin: 20
                anchors.rightMargin: 20
                anchors.topMargin: 22
                anchors.bottomMargin: 18
                spacing: 8

                Item {
                    width: parent.width
                    height: 22

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: "axkeya@archlinux"
                        color: root.cyan
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 13
                        font.bold: true
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.sysTime
                        color: root.blueText
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                    }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 1
                        color: "#4d00e5ff"
                    }
                }

                Column {
                    width: parent.width
                    spacing: 7

                    Column {
                        width: parent.width
                        spacing: 3
                        Item {
                            width: parent.width
                            height: 15
                            Text {
                                anchors.left: parent.left
                                text: "CPU"
                                color: root.textMain
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                                font.bold: true
                            }
                            Text {
                                anchors.right: parent.right
                                text: root.sysCpu + "% · " + root.sysTemp + "°C"
                                color: root.blueText
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                            }
                        }
                        Item {
                            width: parent.width
                            height: 6
                            Rectangle {
                                anchors.fill: parent
                                radius: 2
                                color: root.trough
                                border.color: "#3800e5ff"
                                border.width: 1
                            }
                            Rectangle {
                                width: parent.width * Math.max(0, Math.min(1, root.sysCpu / 100))
                                height: parent.height
                                radius: 2
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0.0; color: root.blueMid }
                                    GradientStop { position: 1.0; color: root.cyan }
                                }
                            }
                        }
                    }

                    Column {
                        width: parent.width
                        spacing: 3
                        Item {
                            width: parent.width
                            height: 15
                            Text {
                                anchors.left: parent.left
                                text: "RAM"
                                color: root.textMain
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                                font.bold: true
                            }
                            Text {
                                anchors.right: parent.right
                                text: root.sysRam + "%"
                                color: root.blueText
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                            }
                        }
                        Item {
                            width: parent.width
                            height: 6
                            Rectangle {
                                anchors.fill: parent
                                radius: 2
                                color: root.trough
                                border.color: "#3800e5ff"
                                border.width: 1
                            }
                            Rectangle {
                                width: parent.width * Math.max(0, Math.min(1, root.sysRam / 100))
                                height: parent.height
                                radius: 2
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0.0; color: "#1f6fd0" }
                                    GradientStop { position: 1.0; color: root.blueText }
                                }
                            }
                        }
                    }

                    Column {
                        width: parent.width
                        spacing: 3
                        Item {
                            width: parent.width
                            height: 15
                            Text {
                                anchors.left: parent.left
                                text: "DISK /"
                                color: root.textMain
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                                font.bold: true
                            }
                            Text {
                                anchors.right: parent.right
                                text: root.sysDisk + "%"
                                color: root.blueText
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                            }
                        }
                        Item {
                            width: parent.width
                            height: 6
                            Rectangle {
                                anchors.fill: parent
                                radius: 2
                                color: root.trough
                                border.color: "#3800e5ff"
                                border.width: 1
                            }
                            Rectangle {
                                width: parent.width * Math.max(0, Math.min(1, root.sysDisk / 100))
                                height: parent.height
                                radius: 2
                                gradient: Gradient {
                                    orientation: Gradient.Horizontal
                                    GradientStop { position: 0.0; color: root.blueMid }
                                    GradientStop { position: 1.0; color: "#5fd4f0" }
                                }
                            }
                        }
                    }
                }

                Row {
                    width: parent.width
                    spacing: 10

                    Rectangle {
                        width: (parent.width - 10) / 2
                        height: 28
                        radius: 4
                        color: root.bgCard
                        border.color: "#7300e5ff"
                        border.width: 1

                        Text {
                            anchors.centerIn: parent
                            width: parent.width - 12
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: "󰖩 " + (root.sysWifi.length > 0 ? root.sysWifi : "OFFLINE")
                            color: root.blueText
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 10
                            font.bold: true
                        }
                    }

                    Rectangle {
                        width: (parent.width - 10) / 2
                        height: 28
                        radius: 4
                        color: root.bgCard
                        border.color: "#7300e5ff"
                        border.width: 1

                        Text {
                            anchors.centerIn: parent
                            width: parent.width - 12
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: "󰂯 " + (root.sysBt.length > 0 ? root.sysBt : "NO BT")
                            color: root.blueText
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 10
                            font.bold: true
                        }
                    }
                }
            }
        }
    }

    PanelWindow {
        id: sys_player
        visible: root.widgetsVisible
        anchors {
            top: true
            right: true
        }
        margins {
            top: 56
            right: 364
        }
        implicitWidth: 264
        implicitHeight: 120
        color: "transparent"

        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        Item {
            anchors.fill: parent
            clip: true

            HudFrame {
                anchors.fill: parent
                notchW: 96
                cut: 12
                fillColor: root.bgMain
                strokeColor: root.borderCyan
                accentColor: root.cyan
            }

            Column {
                anchors.fill: parent
                anchors.leftMargin: 18
                anchors.rightMargin: 18
                anchors.topMargin: 24
                anchors.bottomMargin: 16
                spacing: 8

                Item {
                    width: parent.width
                    height: 22

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        elide: Text.ElideRight
                        text: root.mediaTitle
                        color: root.textMain
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        font.bold: true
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
                    spacing: 8

                    Repeater {
                        model: [
                            { icon: "󰒮", action: "prev", main: false },
                            { icon: root.mediaPlaying ? "󰏤" : "󰐊", action: "toggle", main: true },
                            { icon: "󰒭", action: "next", main: false }
                        ]

                        delegate: Rectangle {
                            required property var modelData
                            width: (parent.width - 16) / 3
                            height: 34
                            radius: 4
                            color: (modelData.main && root.mediaPlaying) ? "#4d2f8fdc" : (btnArea.containsMouse ? "#2900e5ff" : root.bgCard)
                            border.color: (btnArea.containsMouse || (modelData.main && root.mediaPlaying)) ? root.borderCyan : "#7300e5ff"
                            border.width: 1

                            Text {
                                anchors.centerIn: parent
                                text: modelData.icon
                                color: (modelData.main && root.mediaPlaying) ? root.cyan : (btnArea.containsMouse ? root.cyan : root.blueText)
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 13
                            }

                            MouseArea {
                                id: btnArea
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: {
                                    if (modelData.action === "prev") Quickshell.execDetached(["playerctl", "previous"])
                                    else if (modelData.action === "toggle") Quickshell.execDetached(["playerctl", "play-pause"])
                                    else Quickshell.execDetached(["playerctl", "next"])
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    PanelWindow {
        id: sys_webapps
        visible: root.widgetsVisible
        anchors {
            top: true
            right: true
        }
        margins {
            top: 190
            right: 364
        }
        implicitWidth: 264
        implicitHeight: 94
        color: "transparent"

        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        Item {
            anchors.fill: parent
            clip: true

            HudFrame {
                anchors.fill: parent
                notchW: 96
                cut: 12
                fillColor: root.bgMain
                strokeColor: root.borderCyan
                accentColor: root.cyan
            }

            Row {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                anchors.topMargin: 28
                anchors.bottomMargin: 16
                spacing: 8

                Repeater {
                    model: [
                        { icon: "󰗃", label: "YouTube", slug: "youtube" },
                        { icon: "󰊤", label: "GitHub", slug: "github" },
                        { icon: "󰑍", label: "Reddit", slug: "reddit" }
                    ]

                    delegate: Rectangle {
                        required property var modelData
                        width: Math.floor((parent.width - 16) / 3)
                        height: parent.height
                        radius: 4
                        color: appArea.containsMouse ? "#2900e5ff" : root.bgCard
                        border.color: appArea.containsMouse ? root.borderCyan : "#7300e5ff"
                        border.width: 1

                        Column {
                            anchors.centerIn: parent
                            width: parent.width - 8
                            spacing: 3

                            Text {
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                text: modelData.icon
                                color: appArea.containsMouse ? root.cyan : root.blueText
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 13
                            }

                            Text {
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                text: modelData.label
                                color: appArea.containsMouse ? root.cyan : root.blueText
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 10
                                font.bold: true
                            }
                        }

                        MouseArea {
                            id: appArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: Quickshell.execDetached(["sh", "-c", "~/.config/eww/scripts/webapp.sh " + modelData.slug])
                        }
                    }
                }
            }
        }
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: { if (!timeProc.running) timeProc.running = true }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!cpuProc.running) cpuProc.running = true
            if (!ramProc.running) ramProc.running = true
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: { if (!tempProc.running) tempProc.running = true }
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!wifiProc.running) wifiProc.running = true
            if (!btProc.running) btProc.running = true
        }
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: { if (!diskProc.running) diskProc.running = true }
    }

    Process {
        id: timeProc
        command: ["date", "+%H:%M · %d.%m"]
        stdout: SplitParser { onRead: (v) => root.sysTime = v.trim() }
    }

    Process {
        id: cpuProc
        command: ["head", "-n1", "/proc/stat"]
        stdout: SplitParser {
            onRead: (line) => {
                const p = line.trim().split(/\s+/).slice(1).map(Number)
                const idle = p[3] + p[4]
                const total = p.reduce((a, b) => a + b, 0)
                if (root.prevTotal > 0 && total > root.prevTotal) {
                    root.sysCpu = Math.round(100 * (1 - (idle - root.prevIdle) / (total - root.prevTotal)))
                }
                root.prevIdle = idle
                root.prevTotal = total
            }
        }
    }

    Process {
        id: ramProc
        command: ["sh", "-c", "free | awk '/Mem:/ {printf \"%d\", $3/$2*100}'"]
        stdout: SplitParser { onRead: (v) => root.sysRam = parseInt(v) || 0 }
    }

    Process {
        id: tempProc
        command: ["sh", "-c", "cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null || echo 0"]
        stdout: SplitParser { onRead: (v) => root.sysTemp = Math.round((parseInt(v) || 0) / 1000) }
    }

    Process {
        id: diskProc
        command: ["sh", "-c", "df -h / | awk 'NR==2 {print $5}' | tr -d '%'"]
        stdout: SplitParser { onRead: (v) => root.sysDisk = parseInt(v) || 0 }
    }

    Process {
        id: wifiProc
        command: ["sh", "-c", "nmcli -t -f active,ssid dev wifi 2>/dev/null | awk -F: '/^yes:/ {print $2; exit}' || iwgetid -r 2>/dev/null || echo OFFLINE"]
        stdout: SplitParser { onRead: (v) => root.sysWifi = v.trim() || "OFFLINE" }
    }

    Process {
        id: btProc
        command: ["sh", "-c", "bluetoothctl devices Connected 2>/dev/null | cut -d' ' -f3- | paste -sd ', ' - | sed 's/^$/NO BT/'"]
        stdout: SplitParser { onRead: (v) => root.sysBt = v.trim() || "NO BT" }
    }

    Process {
        id: mediaProc
        running: true
        command: ["sh", "-c", "~/.dotfiles/.config/eww/scripts/media.sh"]
        stdout: SplitParser {
            onRead: (line) => {
                try {
                    const obj = JSON.parse(line.trim())
                    if (obj.title !== undefined) root.mediaTitle = String(obj.title)
                    if (obj.playing !== undefined) root.mediaPlaying = Boolean(obj.playing)
                } catch (e) {}
            }
        }
    }
}

import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io

PanelWindow {
    id: bar
    anchors {
        top: true
        left: true
        right: true
    }
    margins {
        top: 6
        left: 12
        right: 12
    }
    implicitHeight: 34
    color: "transparent"

    readonly property color bg: "#e6061120"
    readonly property color accent: "#00e5ff"
    readonly property color accentDim: "#4000e5ff"
    readonly property color blueText: "#5ec8ff"
    readonly property color dimBlue: "#1e5c8a"
    readonly property color critical: "#ff2a6d"
    readonly property color warning: "#ffb703"

    property int cpuUsage: 0
    property int prevIdle: 0
    property int prevTotal: 0
    property int memUsage: 0
    property int tempC: 0
    property int volPct: 0
    property bool volMuted: false
    property int brightPct: 0
    property int batPct: 100
    property string batStatus: "Discharging"
    property string lang: "EN"
    property bool showDate: false

    component SegBar: Row {
        property int value: 0
        property color barColor: bar.accent
        property int segments: 5
        spacing: 2
        anchors.verticalCenter: parent.verticalCenter

        Repeater {
            model: segments
            Rectangle {
                width: 4
                height: 10
                color: (value >= (index + 1) * (100 / segments) - 10)
                    ? barColor
                    : "#2200e5ff"
                border.color: "#2800e5ff"
                border.width: 1
            }
        }
    }

    Item {
        id: leftMod
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: leftRow.implicitWidth + 40
        height: 30

        Shape {
            preferredRendererType: Shape.CurveRenderer
            anchors.fill: parent
            ShapePath {
                fillColor: bar.bg
                strokeColor: bar.accent
                strokeWidth: 1.5
                startX: 0; startY: 0
                PathLine { x: leftMod.width; y: 0 }
                PathLine { x: leftMod.width - 14; y: leftMod.height }
                PathLine { x: 0; y: leftMod.height }
                PathLine { x: 0; y: 0 }
            }
        }

        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: 3
            color: bar.accent
        }
        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            width: 46
            height: 3
            color: bar.accent
        }

        Row {
            id: leftRow
            anchors.left: parent.left
            anchors.leftMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            Text {
                text: "󰣇"
                color: bar.accent
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 15
                font.bold: true
                rightPadding: 6
                anchors.verticalCenter: parent.verticalCenter
            }

            Repeater {
                model: Hyprland.workspaces.values
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool isSpecial:
                        modelData.name.startsWith("special:") || modelData.id < 0
                    readonly property bool isActive: modelData.focused

                    visible: !isSpecial
                    width: isSpecial ? 0 : 22
                    height: 18
                    color: isActive ? "#3000e5ff" : (hoverArea.containsMouse ? "#202563eb" : "transparent")
                    border.color: isActive ? bar.accent : "transparent"
                    border.width: isActive ? 1 : 0
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        anchors.centerIn: parent
                        text: modelData.name
                        color: isActive ? "#e6fbff" : (hoverArea.containsMouse ? bar.accent : bar.dimBlue)
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        font.bold: true
                    }

                    MouseArea {
                        id: hoverArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: modelData.activate()
                    }
                }
            }

            Text {
                text: "❯❯"
                color: bar.accent
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 10
                font.bold: true
                leftPadding: 4
                anchors.verticalCenter: parent.verticalCenter
                opacity: 0.75
            }
        }
    }

    Item {
        id: centerMod
        anchors.centerIn: parent
        width: 150
        height: 30

        Shape {
            preferredRendererType: Shape.CurveRenderer
            anchors.fill: parent
            ShapePath {
                fillColor: bar.bg
                strokeColor: bar.accent
                strokeWidth: 1.5
                startX: 12; startY: 0
                PathLine { x: centerMod.width - 12; y: 0 }
                PathLine { x: centerMod.width; y: centerMod.height }
                PathLine { x: 0; y: centerMod.height }
                PathLine { x: 12; y: 0 }
            }
        }

        Row {
            anchors.left: parent.left
            anchors.leftMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Repeater {
                model: 3
                Rectangle {
                    width: 2; height: 10
                    color: bar.accent
                    opacity: 0.4 + index * 0.25
                }
            }
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Repeater {
                model: 3
                Rectangle {
                    width: 2; height: 10
                    color: bar.accent
                    opacity: 0.9 - index * 0.25
                }
            }
        }

        Text {
            id: clockText
            anchors.centerIn: parent
            color: "#e6fbff"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 12
            font.bold: true
            font.letterSpacing: 1.0
            text: bar.showDate
                ? Qt.formatDate(new Date(), "dd.MM.yyyy")
                : Qt.formatTime(new Date(), "HH:mm")

            MouseArea {
                anchors.fill: parent
                onClicked: {
                    bar.showDate = !bar.showDate
                    clockText.text = bar.showDate
                        ? Qt.formatDate(new Date(), "dd.MM.yyyy")
                        : Qt.formatTime(new Date(), "HH:mm")
                }
            }
        }

        Timer {
            interval: 1000
            running: true
            repeat: true
            onTriggered: {
                clockText.text = bar.showDate
                    ? Qt.formatDate(new Date(), "dd.MM.yyyy")
                    : Qt.formatTime(new Date(), "HH:mm")
            }
        }
    }

    Item {
        id: rightMod
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: rightRow.implicitWidth + 38
        height: 30

        Shape {
            preferredRendererType: Shape.CurveRenderer
            anchors.fill: parent
            ShapePath {
                fillColor: bar.bg
                strokeColor: bar.accent
                strokeWidth: 1.5
                startX: 0; startY: 0
                PathLine { x: rightMod.width; y: 0 }
                PathLine { x: rightMod.width; y: rightMod.height }
                PathLine { x: 14; y: rightMod.height }
                PathLine { x: 0; y: 0 }
            }
        }

        Rectangle {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: 3
            color: bar.accent
        }
        Rectangle {
            anchors.right: parent.right
            anchors.top: parent.top
            width: 56
            height: 3
            color: bar.accent
        }

        Row {
            id: rightRow
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 11

            Row {
                spacing: 4
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    text: ""
                    color: bar.accent
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 12
                }
                SegBar { value: bar.cpuUsage }
                Text {
                    text: bar.cpuUsage + "%"
                    color: bar.blueText
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 11
                    font.bold: true
                }
            }

            Row {
                spacing: 4
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    text: ""
                    color: bar.accent
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 12
                }
                SegBar { value: bar.memUsage }
                Text {
                    text: bar.memUsage + "%"
                    color: bar.blueText
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 11
                    font.bold: true
                }
            }

            Text {
                text: (bar.tempC >= 70 ? " " : " ") + bar.tempC + "°C"
                color: bar.tempC >= 80 ? bar.critical : bar.blueText
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 11
                font.bold: true
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                text: bar.volMuted ? "󰝟" : "󰕾 " + bar.volPct + "%"
                color: bar.volMuted ? "#5c7e8c" : bar.blueText
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 11
                font.bold: true
                anchors.verticalCenter: parent.verticalCenter

                MouseArea {
                    anchors.fill: parent
                    onClicked: Quickshell.execDetached(["pavucontrol"])
                    onWheel: (wheel) => {
                        if (wheel.angleDelta.y > 0)
                            Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "5%+"])
                        else
                            Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "5%-"])
                        volTimer.restart()
                        volProc.running = true
                    }
                }
            }

            Rectangle {
                width: 28
                height: 18
                color: "#2000e5ff"
                border.color: bar.accent
                border.width: 1
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    anchors.centerIn: parent
                    text: bar.lang
                    color: "#e6fbff"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 10
                    font.bold: true
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: langProc.running = true
                }
            }

            Text {
                text: "󰃞 " + bar.brightPct + "%"
                color: bar.blueText
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 11
                font.bold: true
                anchors.verticalCenter: parent.verticalCenter

                MouseArea {
                    anchors.fill: parent
                    onWheel: (wheel) => {
                        if (wheel.angleDelta.y > 0)
                            Quickshell.execDetached(["brightnessctl", "set", "+5%"])
                        else
                            Quickshell.execDetached(["brightnessctl", "set", "5%-"])
                        brightTimer.restart()
                        brightProc.running = true
                    }
                }
            }

            Row {
                spacing: 4
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    text: (bar.batStatus === "Charging" ? "󱐋" : "󰁹")
                    color: bar.batPct <= 15 ? bar.critical : (bar.batPct <= 30 ? bar.warning : bar.accent)
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 12
                }
                SegBar {
                    value: bar.batPct
                    barColor: bar.batPct <= 15 ? bar.critical : (bar.batPct <= 30 ? bar.warning : bar.accent)
                }
                Text {
                    text: bar.batPct + "%"
                    color: bar.batPct <= 15 ? bar.critical : (bar.batPct <= 30 ? bar.warning : bar.blueText)
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 11
                    font.bold: true

                    SequentialAnimation on opacity {
                        running: bar.batPct <= 15 && bar.batStatus !== "Charging"
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.3; duration: 600 }
                        NumberAnimation { to: 1.0; duration: 600 }
                    }
                }
            }
        }
    }

    Timer {
        id: langTimer
        interval: 250
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!langProc.running) langProc.running = true
        }
    }

    Timer {
        id: volTimer
        interval: 500
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!volProc.running) volProc.running = true
        }
    }

    Timer {
        id: brightTimer
        interval: 500
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!brightProc.running) brightProc.running = true
        }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!cpuProc.running) cpuProc.running = true
            if (!memProc.running) memProc.running = true
            if (!tempProc.running) tempProc.running = true
        }
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!batProc.running) batProc.running = true
        }
    }

    Process {
        id: cpuProc
        command: ["sh", "-c", "head -n1 /proc/stat"]
        stdout: SplitParser {
            onRead: (line) => {
                const p = line.trim().split(/\s+/).slice(1).map(Number)
                const idle = p[3] + p[4]
                const total = p.reduce((a, b) => a + b, 0)
                if (bar.prevTotal > 0 && total > bar.prevTotal) {
                    bar.cpuUsage = Math.round(100 * (1 - (idle - bar.prevIdle) / (total - bar.prevTotal)))
                }
                bar.prevIdle = idle
                bar.prevTotal = total
            }
        }
    }

    Process {
        id: memProc
        command: ["sh", "-c", "free | awk '/Mem:/ {printf \"%d\", $3/$2*100}'"]
        stdout: SplitParser { onRead: (v) => bar.memUsage = parseInt(v) || 0 }
    }

    Process {
        id: tempProc
        command: ["sh", "-c", "cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null || echo 0"]
        stdout: SplitParser { onRead: (v) => bar.tempC = Math.round((parseInt(v) || 0) / 1000) }
    }

    Process {
        id: volProc
        command: ["sh", "-c", "wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null"]
        stdout: SplitParser {
            onRead: (line) => {
                bar.volMuted = line.includes("MUTED")
                const m = line.match(/([0-9.]+)/)
                if (m) bar.volPct = Math.round(parseFloat(m[1]) * 100)
            }
        }
    }

    Process {
        id: brightProc
        command: ["sh", "-c", "brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d %"]
        stdout: SplitParser { onRead: (v) => bar.brightPct = parseInt(v) || 0 }
    }

    Process {
        id: batProc
        command: ["sh", "-c", "cat /sys/class/power_supply/BAT*/capacity /sys/class/power_supply/BAT*/status 2>/dev/null | paste -sd' '"]
        stdout: SplitParser {
            onRead: (line) => {
                const p = line.trim().split(/\s+/)
                if (p.length >= 2) {
                    bar.batPct = parseInt(p[0]) || 100
                    bar.batStatus = p[1]
                }
            }
        }
    }

    Process {
        id: langProc
        command: ["sh", "-c", "hyprctl devices -j | jq -r '.keyboards[] | select(.main == true) | .active_keymap' | head -n1"]
        stdout: SplitParser {
            onRead: (line) => {
                bar.lang = line.toLowerCase().includes("russian") ? "RU" : "EN"
            }
        }
    }
}


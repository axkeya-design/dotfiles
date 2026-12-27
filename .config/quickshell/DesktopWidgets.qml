import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Services.Mpris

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

    property string sysUserHost: Quickshell.env("USER") || "user"
    property string sysTime: ""
    property int sysCpu: 0
    property int prevIdle: 0
    property int prevTotal: 0
    property int sysRam: 0
    property int sysTemp: 0
    property int sysDisk: 0
    property string sysWifi: "OFFLINE"
    property string sysBt: "NO BT"

    // ---------- Плеер (MPRIS) ----------
    // Играющий плеер, иначе тот, которым управляли последним, иначе первый
    property string lastPlayer: ""
    readonly property var player: {
        const list = Mpris.players.values
        return list.find(p => p.isPlaying)
            || list.find(p => p.dbusName === root.lastPlayer)
            || list[0] || null
    }
    readonly property bool mediaPlaying: player !== null && player.isPlaying
    readonly property string mediaTitle: trackName(player)

    // Локальный файл: имя файла. Браузер и потоки: исполнитель и название
    function trackName(p) {
        if (!p) return "No media"
        const url = String((p.metadata && p.metadata["xesam:url"]) || "")
        if (url.startsWith("file://") || url.startsWith("/")) {
            let name = url.split("/").pop()
            if (url.startsWith("file://")) {
                try { name = decodeURIComponent(name) } catch (e) {}
            }
            name = name.replace(/\.(mp3|flac|ogg|opus|m4a|wav|aac|webm|mp4|mkv)$/i, "")
            if (name.length > 0) return name
        }
        const title = p.trackTitle || ""
        const artist = p.trackArtist || ""
        if (artist && title) return artist + " - " + title
        return title || artist || "No media"
    }

    function control(action) {
        const p = root.player
        if (!p) return
        root.lastPlayer = p.dbusName
        if (action === "prev") { if (p.canGoPrevious) p.previous() }
        else if (action === "next") { if (p.canGoNext) p.next() }
        else if (p.canTogglePlaying) p.togglePlaying()
    }

    IpcHandler {
        target: "widgets"
        function hide(): void { root.widgetsVisible = false }
        function reveal(): void { root.widgetsVisible = true }
        function toggle(): void { root.widgetsVisible = !root.widgetsVisible }
    }

    // ---------- Системная панель ----------
    PanelWindow {
        visible: root.widgetsVisible
        anchors { top: true; right: true }
        margins { top: 56; right: 18 }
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
                        font.family: "JetBrainsMono Nerd Font"
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.sysUserHost
                        color: root.cyan
                        font.pixelSize: 13
                        font.bold: true
                    }
                    Text {
                        font.family: "JetBrainsMono Nerd Font"
                        color: root.blueText
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.sysTime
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
                    Repeater {
                        model: 3
                        delegate: Column {
                            id: bar
                            required property int index
                            readonly property int value: [root.sysCpu, root.sysRam, root.sysDisk][index]
                            width: parent.width
                            spacing: 3

                            Item {
                                width: parent.width
                                height: 15
                                Text {
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 11
                                    anchors.left: parent.left
                                    text: ["CPU", "RAM", "DISK /"][bar.index]
                                    color: root.textMain
                                    font.bold: true
                                }
                                Text {
                                    font.family: "JetBrainsMono Nerd Font"
                                    color: root.blueText
                                    font.pixelSize: 11
                                    anchors.right: parent.right
                                    text: bar.value + "%" + (bar.index === 0 ? " · " + root.sysTemp + "°C" : "")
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
                                    width: parent.width * Math.max(0, Math.min(1, bar.value / 100))
                                    height: parent.height
                                    radius: 2
                                    gradient: Gradient {
                                        orientation: Gradient.Horizontal
                                        GradientStop { position: 0.0; color: bar.index === 1 ? "#1f6fd0" : root.blueMid }
                                        GradientStop { position: 1.0; color: [root.cyan, root.blueText, "#5fd4f0"][bar.index] }
                                    }
                                }
                            }
                        }
                    }
                }

                Row {
                    width: parent.width
                    spacing: 10
                    Repeater {
                        model: 2
                        delegate: Rectangle {
                            required property int index
                            width: (parent.width - 10) / 2
                            height: 28
                            radius: 4
                            color: root.bgCard
                            border.color: "#7300e5ff"
                            border.width: 1
                            Text {
                                font.family: "JetBrainsMono Nerd Font"
                                color: root.blueText
                                anchors.centerIn: parent
                                width: parent.width - 12
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                text: index === 0 ? "󰖩 " + (root.sysWifi || "OFFLINE") : "󰂯 " + (root.sysBt || "NO BT")
                                font.pixelSize: 10
                                font.bold: true
                            }
                        }
                    }
                }
            }
        }
    }

    // ---------- Панель плеера ----------
    PanelWindow {
        visible: root.widgetsVisible
        anchors { top: true; right: true }
        margins { top: 56; right: 364 }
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
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        text: root.mediaTitle
                        color: root.textMain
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
                        // Модель постоянная, поэтому кнопки не пересоздаются
                        model: ["prev", "toggle", "next"]

                        delegate: Rectangle {
                            id: btn
                            required property string modelData
                            readonly property bool active: modelData === "toggle" && root.mediaPlaying

                            width: (parent.width - 16) / 3
                            height: 34
                            radius: 4
                            color: active ? "#4d2f8fdc" : (btnArea.containsMouse ? "#2900e5ff" : root.bgCard)
                            border.color: (btnArea.containsMouse || active) ? root.borderCyan : "#7300e5ff"
                            border.width: 1

                            Text {
                                font.family: "JetBrainsMono Nerd Font"
                                anchors.centerIn: parent
                                // Играет: значок паузы. Пауза или стоп: значок play
                                text: btn.modelData === "prev" ? "󰒮"
                                    : btn.modelData === "next" ? "󰒭"
                                    : root.mediaPlaying ? "󰏤" : "󰐊"
                                color: (btn.active || btnArea.containsMouse) ? root.cyan : root.blueText
                                font.pixelSize: 13
                            }

                            MouseArea {
                                id: btnArea
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: root.control(btn.modelData)
                            }
                        }
                    }
                }
            }
        }
    }

    // ---------- Веб-приложения ----------
    PanelWindow {
        visible: root.widgetsVisible
        anchors { top: true; right: true }
        margins { top: 190; right: 364 }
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
                        { icon: "󰗃", label: "YouTube", url: "https://www.youtube.com" },
                        { icon: "󰊤", label: "GitHub", url: "https://github.com" },
                        { icon: "󰑍", label: "Reddit", url: "https://www.reddit.com" }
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
                                font.family: "JetBrainsMono Nerd Font"
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                text: modelData.icon
                                color: appArea.containsMouse ? root.cyan : root.blueText
                                font.pixelSize: 13
                            }
                            Text {
                                font.family: "JetBrainsMono Nerd Font"
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                text: modelData.label
                                color: appArea.containsMouse ? root.cyan : root.blueText
                                font.pixelSize: 10
                                font.bold: true
                            }
                        }

                        MouseArea {
                            id: appArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: Quickshell.execDetached(["xdg-open", modelData.url])
                        }
                    }
                }
            }
        }
    }

    // ---------- Опрос системы ----------
    Process {
        running: true
        command: ["sh", "-c", "printf '%s@%s' \"${USER:-$(id -un)}\" \"$(hostname 2>/dev/null || cat /etc/hostname 2>/dev/null || echo linux)\""]
        stdout: SplitParser { onRead: (v) => { const t = v.trim(); if (t.length > 0) root.sysUserHost = t } }
    }

    Timer {
        interval: 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            if (!cpuProc.running) cpuProc.running = true
            if (!ramProc.running) ramProc.running = true
        }
    }
    Timer {
        interval: 2000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: { if (!tempProc.running) tempProc.running = true }
    }
    Timer {
        interval: 5000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            if (!wifiProc.running) wifiProc.running = true
            if (!btProc.running) btProc.running = true
        }
    }
    Timer {
        interval: 10000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: { if (!timeProc.running) timeProc.running = true }
    }
    Timer {
        interval: 30000; running: true; repeat: true; triggeredOnStart: true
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
}


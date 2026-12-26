import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

Item {
    id: root

    property bool menuOpen: false
    property int selectedIndex: 0
    property var wallpapers: []
    property bool loading: false

    readonly property color bgMain: "#d9071426"
    readonly property color bgCard: "#eb091a30"
    readonly property color borderCyan: "#00e5ff"
    readonly property color cyan: "#22d3ee"
    readonly property color blueText: "#5ec8ff"
    readonly property color textMain: "#e6fbff"

    readonly property int columns: 4

    IpcHandler {
        target: "wallmenu"
        function open(): void {
            root.openMenu()
        }
        function close(): void {
            root.menuOpen = false
        }
        function toggle(): void {
            if (root.menuOpen) root.menuOpen = false
            else root.openMenu()
        }
    }

    function openMenu(forceRescan: bool): void {
        root.selectedIndex = 0
        root.menuOpen = true
        if (!scanProc.running) {
            scanProc.forceRescan = Boolean(forceRescan)
            root.loading = root.wallpapers.length === 0
            scanProc.running = true
        }
    }

    function applyWallpaper(path: string): void {
        if (!path || path.length === 0) return
        root.menuOpen = false
        Quickshell.execDetached([
            "awww", "img", path,
            "--transition-type", "simple",
            "--transition-fps", "60",
            "--transition-duration", "0.25"
        ])
    }

    function selectCurrent(): void {
        if (root.selectedIndex < 0 || root.selectedIndex >= root.wallpapers.length) return
        const item = root.wallpapers[root.selectedIndex]
        if (!item) return
        root.applyWallpaper(item.path)
    }

    Process {
        id: scanProc
        property bool forceRescan: false
        property var buffer: []

        command: [
            "sh", "-c",
            "dir=\"$HOME/.dotfiles/wallpapers\"; " +
            "cache=\"/tmp/qs_wallpapers.list\"; " +
            "[ -d \"$dir\" ] || { notify-send 'Error' \"Wallpaper directory not found: $dir\"; exit 1; }; " +
            "if [ \"" + (scanProc.forceRescan ? "1" : "0") + "\" = \"1\" ] || [ ! -s \"$cache\" ] || [ -z \"$(find \"$cache\" -mmin -1 2>/dev/null)\" ]; then " +
            "  find \"$dir\" -maxdepth 1 -type f \\( -iname '*.jpg' -o -iname '*.png' -o -iname '*.jpeg' -o -iname '*.webp' \\) | sort > \"$cache\"; " +
            "fi; " +
            "files=$(cat \"$cache\"); " +
            "rand=$(printf '%s\\n' \"$files\" | shuf -n 1); " +
            "if [ -n \"$rand\" ]; then printf 'RANDOM|%s|Random Wallpaper\\n' \"$rand\"; fi; " +
            "printf '%s\\n' \"$files\" | while IFS= read -r f; do " +
            "  [ -n \"$f\" ] && printf 'FILE|%s|%s\\n' \"$f\" \"$(basename \"$f\")\"; " +
            "done"
        ]

        onRunningChanged: {
            if (running) {
                buffer = []
            } else {
                root.wallpapers = buffer.slice()
                root.loading = false
                scanProc.forceRescan = false
                if (root.selectedIndex >= root.wallpapers.length) {
                    root.selectedIndex = 0
                }
            }
        }

        stdout: SplitParser {
            onRead: (line) => {
                const trimmed = line.trim()
                if (!trimmed) return
                const parts = trimmed.split("|")
                if (parts.length >= 3) {
                    scanProc.buffer.push({
                        kind: parts[0],
                        path: parts[1],
                        label: parts.slice(2).join("|")
                    })
                }
            }
        }
    }

    PanelWindow {
        id: wallWin
        visible: root.menuOpen
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: "#73040b14"

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        MouseArea {
            anchors.fill: parent
            onClicked: root.menuOpen = false
        }

        Item {
            width: Math.min(parent.width - 64, 1080)
            height: Math.min(parent.height - 96, 620)
            anchors.centerIn: parent
            clip: true

            MouseArea {
                anchors.fill: parent
                onClicked: {}
            }

            HudFrame {
                anchors.fill: parent
                notchW: 240
                cut: 18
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
                spacing: 14

                Item {
                    width: parent.width
                    height: 28

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: "WALLPAPERS"
                        color: root.cyan
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 15
                        font.bold: true
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: (root.loading ? "SCANNING..." : (root.wallpapers.length + " ITEMS")) + "  ·  R RESCAN  ·  HJKL / ENTER / ESC"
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

                Item {
                    width: parent.width
                    height: parent.height - 42
                    clip: true

                    Text {
                        anchors.centerIn: parent
                        visible: !root.loading && root.wallpapers.length === 0
                        text: "No wallpapers found in ~/.dotfiles/wallpapers"
                        color: root.blueText
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 13
                    }

                    GridView {
                        id: grid
                        anchors.fill: parent
                        visible: root.wallpapers.length > 0
                        cellWidth: Math.floor(width / root.columns)
                        cellHeight: 168
                        clip: true
                        cacheBuffer: 480
                        model: root.wallpapers
                        currentIndex: root.selectedIndex
                        highlightFollowsCurrentItem: true
                        boundsBehavior: Flickable.StopAtBounds

                        delegate: Item {
                            required property int index
                            required property var modelData

                            width: grid.cellWidth
                            height: grid.cellHeight

                            readonly property bool isSelected: root.selectedIndex === index || cardArea.containsMouse

                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: 6
                                radius: 6
                                color: isSelected ? "#2400e5ff" : root.bgCard
                                border.color: isSelected ? root.borderCyan : "#5900e5ff"
                                border.width: isSelected ? 2 : 1

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 8
                                    spacing: 6

                                    Rectangle {
                                        width: parent.width
                                        height: parent.height - 28
                                        radius: 4
                                        color: "#06101d"
                                        clip: true

                                        Image {
                                            anchors.fill: parent
                                            source: "file://" + modelData.path
                                            fillMode: Image.PreserveAspectCrop
                                            asynchronous: true
                                            cache: true
                                            sourceSize: Qt.size(240, 140)
                                        }

                                        Rectangle {
                                            visible: modelData.kind === "RANDOM"
                                            anchors.top: parent.top
                                            anchors.left: parent.left
                                            anchors.margins: 6
                                            radius: 3
                                            color: "#cc071426"
                                            border.color: root.borderCyan
                                            border.width: 1
                                            width: randText.implicitWidth + 12
                                            height: 20

                                            Text {
                                                id: randText
                                                anchors.centerIn: parent
                                                text: "󰒟 RANDOM"
                                                color: root.cyan
                                                font.family: "JetBrainsMono Nerd Font"
                                                font.pixelSize: 10
                                                font.bold: true
                                            }
                                        }
                                    }

                                    Text {
                                        width: parent.width
                                        height: 20
                                        verticalAlignment: Text.AlignVCenter
                                        horizontalAlignment: Text.AlignHCenter
                                        elide: Text.ElideMiddle
                                        text: modelData.label
                                        color: isSelected ? root.textMain : root.blueText
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 11
                                        font.bold: modelData.kind === "RANDOM" || isSelected
                                    }
                                }

                                MouseArea {
                                    id: cardArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onEntered: root.selectedIndex = index
                                    onClicked: root.applyWallpaper(modelData.path)
                                }
                            }
                        }
                    }
                }
            }

            FocusScope {
                anchors.fill: parent
                focus: root.menuOpen

                function moveBy(delta: int): void {
                    const count = root.wallpapers.length
                    if (count === 0) return
                    root.selectedIndex = (root.selectedIndex + delta + count) % count
                    grid.positionViewAtIndex(root.selectedIndex, GridView.Contain)
                }

                Keys.onEscapePressed: root.menuOpen = false
                Keys.onLeftPressed: moveBy(-1)
                Keys.onRightPressed: moveBy(1)
                Keys.onUpPressed: moveBy(-root.columns)
                Keys.onDownPressed: moveBy(root.columns)
                Keys.onReturnPressed: root.selectCurrent()
                Keys.onEnterPressed: root.selectCurrent()
                Keys.onPressed: (event) => {
                    if (event.key === Qt.Key_H) { moveBy(-1); event.accepted = true }
                    else if (event.key === Qt.Key_L) { moveBy(1); event.accepted = true }
                    else if (event.key === Qt.Key_K) { moveBy(-root.columns); event.accepted = true }
                    else if (event.key === Qt.Key_J) { moveBy(root.columns); event.accepted = true }
                    else if (event.key === Qt.Key_R) { root.openMenu(true); event.accepted = true }
                }
            }
        }
    }
}

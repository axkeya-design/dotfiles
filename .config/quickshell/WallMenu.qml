import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

Item {
    id: root

    property bool menuOpen: false
    property int selectedIndex: 0
    property bool loading: false
    property int pending: 0
    property var found: []
    property real intro: menuOpen ? 1 : 0

    Behavior on intro {
        NumberAnimation { duration: root.menuOpen ? 700 : 220 }
    }

    readonly property color cyan: "#00e5ff"
    readonly property color blueText: "#5ec8ff"
    readonly property color textMain: "#e6fbff"
    readonly property real lean: 0.2
    readonly property string wallDir: Quickshell.env("HOME") + "/.dotfiles/wallpapers"
    readonly property string cacheDir: Quickshell.env("HOME") + "/.cache/quickshell/wallthumbs"

    readonly property string scanScript: [
        'dir=$1; out=$2',
        '[ -d "$dir" ] || { notify-send "Error" "Wallpaper directory not found: $dir"; exit 1; }',
        'mkdir -p "$out"',
        'im=$(command -v magick || command -v convert)',
        'todo=()',
        'while IFS= read -r -d "" f; do',
        '  key=$(printf "%s" "$f:$(stat -L -c %Y:%s "$f")" | md5sum); t="$out/${key%% *}.jpg"',
        '  if [ -z "$im" ]; then printf "F|1|%s|%s\\n" "$f" "$f"',
        '  elif [ -s "$t" ]; then printf "F|1|%s|%s\\n" "$t" "$f"',
        '  else printf "F|0|%s|%s\\n" "$t" "$f"; todo+=("$f" "$t"); fi',
        'done < <(find -L "$dir" -maxdepth 1 -type f \\( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \\) -print0 | sort -z)',
        'echo END',
        '[ ${#todo[@]} -eq 0 ] && exit 0',
        'jobs=$(( ($(nproc) + 1) / 2 ))',
        'printf "%s\\0" "${todo[@]}" | xargs -0 -n 2 -P "$jobs" sh -c \'if "$0" "$1[0]" -auto-orient -thumbnail "960x600^" -gravity center -extent 960x600 -quality 86 "jpg:$2.tmp" && mv "$2.tmp" "$2"; then printf "T|%s\\n" "$2"; else printf "E|%s\\n" "$2"; fi\' "$im"'
    ].join("\n")

    IpcHandler {
        target: "wallmenu"
        function open(): void { root.openMenu() }
        function close(): void { root.menuOpen = false }
        function toggle(): void {
            if (root.menuOpen) root.menuOpen = false
            else root.openMenu()
        }
    }

    Component.onCompleted: scan()

    function scan(): void {
        if (scanProc.running) return
        found = []
        pending = 0
        loading = walls.count === 0
        scanProc.running = true
    }

    function openMenu(): void {
        pickRandom()
        selectedIndex = 0
        menuOpen = true
        keys.forceActiveFocus()
        scan()
    }

    function pickRandom(): void {
        if (walls.count < 2) return
        const item = walls.get(1 + Math.floor(Math.random() * (walls.count - 1)))
        walls.set(0, { kind: "RANDOM", path: item.path, thumb: item.thumb, ready: item.ready, label: "Random wallpaper" })
    }

    function rebuild(): void {
        loading = false
        let same = walls.count === (found.length ? found.length + 1 : 0)
        for (let i = 0; same && i < found.length; i++)
            same = walls.get(i + 1).thumb === found[i].thumb && walls.get(i + 1).path === found[i].path
        if (same) return
        walls.clear()
        if (found.length === 0) return
        walls.append({ kind: "RANDOM", path: "", thumb: "", ready: false, label: "Random wallpaper" })
        for (const item of found) walls.append(item)
        pickRandom()
        if (selectedIndex >= walls.count) selectedIndex = 0
    }

    function finishThumb(thumb: string, ok: bool): void {
        pending = Math.max(0, pending - 1)
        for (let i = 0; i < walls.count; i++) {
            if (walls.get(i).thumb !== thumb) continue
            if (!ok) walls.setProperty(i, "thumb", walls.get(i).path)
            walls.setProperty(i, "ready", true)
        }
    }

    function moveBy(delta: int): void {
        if (walls.count === 0) return
        selectedIndex = ((selectedIndex + delta) % walls.count + walls.count) % walls.count
    }

    function applyWallpaper(path: string): void {
        if (!path) return
        menuOpen = false
        Quickshell.execDetached([
            "awww", "img", path,
            "--transition-type", "simple",
            "--transition-fps", "60",
            "--transition-duration", "0.25"
        ])
    }

    function selectCurrent(): void {
        if (selectedIndex >= 0 && selectedIndex < walls.count)
            applyWallpaper(walls.get(selectedIndex).path)
    }

    ListModel { id: walls }

    Process {
        id: scanProc
        command: ["bash", "-c", root.scanScript, "--", root.wallDir, root.cacheDir]

        stdout: SplitParser {
            onRead: (line) => {
                const parts = line.split("|")
                if (parts[0] === "F") {
                    const path = parts.slice(3).join("|")
                    const ready = parts[1] === "1"
                    if (!ready) root.pending++
                    root.found.push({
                        kind: "FILE",
                        ready: ready,
                        thumb: parts[2],
                        path: path,
                        label: path.slice(path.lastIndexOf("/") + 1)
                    })
                } else if (line === "END") {
                    root.rebuild()
                } else if (parts[0] === "T" || parts[0] === "E") {
                    root.finishThumb(parts[1], parts[0] === "T")
                }
            }
        }

        onExited: root.loading = false
    }

    PanelWindow {
        id: wallWin
        visible: root.menuOpen || root.intro > 0.001
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: "transparent"

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "wallmenu"
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        Rectangle {
            anchors.fill: parent
            color: "#66020812"
            opacity: root.intro
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.menuOpen = false
            onWheel: (wheel) => root.moveBy(wheel.angleDelta.y < 0 ? 1 : -1)
        }

        Item {
            id: strip

            readonly property real openWidth: Math.min(wallWin.width * 0.44, 760)
            readonly property real slimWidth: 84
            readonly property real gap: 12

            width: parent.width
            height: Math.min(wallWin.height * 0.56, 520)
            anchors.centerIn: parent

            Repeater {
                model: walls

                delegate: Item {
                    id: slice

                    required property int index
                    required property string kind
                    required property string path
                    required property string thumb
                    required property string label
                    required property bool ready

                    readonly property int offset: index - root.selectedIndex
                    readonly property real openLeft: (strip.width - strip.openWidth) / 2
                    readonly property bool near: Math.abs(offset) <= 16

                    readonly property bool current: index === root.selectedIndex
                    readonly property real delay: Math.min(Math.abs(index - root.selectedIndex), 8) * 0.06
                    readonly property real progress: Math.max(0, Math.min(1, (root.intro - delay) / 0.52))
                    readonly property real eased: 1 - Math.pow(1 - progress, 3)

                    x: offset === 0 ? openLeft
                        : offset < 0 ? openLeft + offset * (strip.slimWidth + strip.gap)
                        : openLeft + strip.openWidth + strip.gap + (offset - 1) * (strip.slimWidth + strip.gap)
                    width: current ? strip.openWidth : strip.slimWidth
                    visible: near
                    height: strip.height

                    Behavior on x {
                        enabled: root.intro === 1
                        NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
                    }

                    Behavior on width {
                        enabled: root.intro === 1
                        NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
                    }

                    Item {
                        id: slab
                        width: parent.width
                        height: parent.height
                        y: (1 - slice.eased) * (slice.index % 2 ? 1 : -1) * wallWin.height * 0.55
                        opacity: slice.eased
                        clip: true

                        transform: Matrix4x4 {
                            matrix: Qt.matrix4x4(1, -root.lean, 0, root.lean * slab.height / 2,
                                                 0, 1, 0, 0,
                                                 0, 0, 1, 0,
                                                 0, 0, 0, 1)
                        }

                        Rectangle {
                            anchors.fill: parent
                            color: "#cc061426"
                        }

                        Image {
                            id: picture
                            x: -root.lean * slab.height / 2
                            width: slab.width + root.lean * slab.height
                            height: slab.height
                            source: slice.ready && slice.near ? "file://" + encodeURI(slice.thumb).replace(/#/g, "%23").replace(/\?/g, "%3F") : ""
                            sourceSize: Qt.size(960, 600)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            smooth: true

                            transform: Matrix4x4 {
                                matrix: Qt.matrix4x4(1, root.lean, 0, -root.lean * slab.height / 2,
                                                     0, 1, 0, 0,
                                                     0, 0, 1, 0,
                                                     0, 0, 0, 1)
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            color: "#02101f"
                            opacity: slice.current ? 0 : 0.45
                            Behavior on opacity { NumberAnimation { duration: 200 } }
                        }

                        Rectangle {
                            id: beam
                            width: parent.width
                            height: 2
                            color: root.cyan
                            opacity: 0
                        }

                        ParallelAnimation {
                            running: slice.current && root.menuOpen
                            NumberAnimation { target: beam; property: "y"; from: 0; to: slab.height; duration: 650; easing.type: Easing.InOutQuad }
                            NumberAnimation { target: beam; property: "opacity"; from: 1; to: 0; duration: 650; easing.type: Easing.InQuad }
                        }

                        Rectangle {
                            anchors.fill: parent
                            color: "transparent"
                            antialiasing: true
                            border.color: slice.current ? root.cyan : "#7000e5ff"
                            border.width: slice.current ? 2 : 1
                        }

                        Rectangle {
                            anchors.top: parent.top
                            anchors.left: parent.left
                            width: slice.current ? 120 : parent.width
                            height: 5
                            color: root.cyan
                            visible: slice.current || slice.kind === "RANDOM"
                        }

                        Rectangle {
                            anchors.bottom: parent.bottom
                            anchors.right: parent.right
                            width: 120
                            height: 5
                            color: root.cyan
                            visible: slice.current
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: slice.kind === "RANDOM"
                            text: "󰒟"
                            color: root.textMain
                            style: Text.Outline
                            styleColor: "#02101f"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 36
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                if (slice.current) root.applyWallpaper(slice.path)
                                else root.selectedIndex = slice.index
                            }
                            onWheel: (wheel) => root.moveBy(wheel.angleDelta.y < 0 ? 1 : -1)
                        }
                    }
                }
            }
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: strip.top
            anchors.bottomMargin: 22
            width: parent.width * 0.7 * root.intro
            height: 1
            color: "#8000e5ff"
        }

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: strip.bottom
            anchors.topMargin: 24
            spacing: 8
            opacity: root.intro

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.min(wallWin.width - 64, 720)
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideMiddle
                text: walls.count > 0
                    ? (root.selectedIndex === 0 ? "Random wallpaper" : "")
                    : (root.loading ? "Scanning wallpapers" : "No wallpapers found in ~/.dotfiles/wallpapers")
                color: root.textMain
                style: Text.Outline
                styleColor: "#02101f"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 18
                font.bold: true
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.pending > 0
                    ? "Caching thumbnails, " + root.pending + " left"
                    : (walls.count > 1 && root.selectedIndex > 0 ? root.selectedIndex + " / " + (walls.count - 1) : "H L move, Enter apply, R rescan, Esc close")
                color: root.blueText
                style: Text.Outline
                styleColor: "#02101f"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 11
            }
        }

        FocusScope {
            id: keys
            anchors.fill: parent
            focus: true

            Keys.onEscapePressed: root.menuOpen = false
            Keys.onLeftPressed: root.moveBy(-1)
            Keys.onRightPressed: root.moveBy(1)
            Keys.onUpPressed: root.moveBy(-5)
            Keys.onDownPressed: root.moveBy(5)
            Keys.onReturnPressed: root.selectCurrent()
            Keys.onEnterPressed: root.selectCurrent()
            Keys.onPressed: (event) => {
                if (event.key === Qt.Key_H) root.moveBy(-1)
                else if (event.key === Qt.Key_L) root.moveBy(1)
                else if (event.key === Qt.Key_K) root.moveBy(-5)
                else if (event.key === Qt.Key_J) root.moveBy(5)
                else if (event.key === Qt.Key_R) root.scan()
                else return
                event.accepted = true
            }
        }
    }
}

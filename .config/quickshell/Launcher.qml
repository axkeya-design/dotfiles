import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io

Item {
    id: root

    property bool open: false
    property string query: ""
    property int selectedIndex: 0
    property int currentTabIndex: 0
    property var customTabs: []

    readonly property color bg: "#fa061120"
    readonly property color bgSlot: "#cc040b16"
    readonly property color accent: "#00e5ff"
    readonly property color blueText: "#5ec8ff"
    readonly property color dimText: "#5c7e8c"
    readonly property real skew: 18
    readonly property real smallSkew: 8
    readonly property int gridCols: 4

    readonly property string configDir: (Quickshell.env("HOME") || "").replace(/\/+$/, "") + "/.config"
    readonly property string tabsConfigPath: configDir + "/launcher_tabs.json"

    readonly property var tabNames: {
        const names = ["ALL"]
        for (let i = 0; i < customTabs.length; i++) {
            if (customTabs[i] && customTabs[i].name) names.push(customTabs[i].name)
        }
        return names
    }

    readonly property var filteredApps: {
        const all = DesktopEntries.applications.values || []
        const q = query.trim().toLowerCase()
        const list = []
        let allowedKeys = null

        if (currentTabIndex > 0 && (currentTabIndex - 1) < customTabs.length) {
            const entries = customTabs[currentTabIndex - 1].entries || []
            allowedKeys = {}
            for (let k = 0; k < entries.length; k++) allowedKeys[entries[k]] = true
        }

        for (let i = 0; i < all.length; i++) {
            const app = all[i]
            if (!app || app.noDisplay) continue
            if (allowedKeys !== null) {
                const key = app.id || app.desktopId || app.name || ""
                if (!allowedKeys[key]) continue
            }
            const name = (app.name || "").toLowerCase()
            const execStr = (app.execString || "").toLowerCase()
            if (q.length === 0 || name.includes(q) || execStr.includes(q)) {
                list.push(app)
            }
        }
        return list
    }

    onSelectedIndexChanged: {
        if (open && grid.count > 0) {
            grid.positionViewAtIndex(selectedIndex, GridView.Contain)
        }
    }

    function resetStateSilent() {
        currentTabIndex = 0
        selectedIndex = 0
        query = ""
        searchInput.text = ""
        grid.positionViewAtBeginning()
    }

    function nextTab() {
        const len = tabNames.length
        if (len <= 1) return
        currentTabIndex = (currentTabIndex + 1) % len
        selectedIndex = 0
        grid.positionViewAtBeginning()
    }

    function prevTab() {
        const len = tabNames.length
        if (len <= 1) return
        currentTabIndex = (currentTabIndex - 1 + len) % len
        selectedIndex = 0
        grid.positionViewAtBeginning()
    }

    function saveTabsToDisk(tabsData) {
        customTabs = tabsData || []
        if (currentTabIndex > customTabs.length) currentTabIndex = 0
        const payload = JSON.stringify(customTabs)
        saveTabsProc.command = [
            "sh", "-c",
            "mkdir -p \"$1\" && printf '%s' \"$2\" > \"$3\"",
            "--",
            configDir,
            payload,
            tabsConfigPath
        ]
        saveTabsProc.running = true
    }

    // Имя иконки -> путь к файлу (запасной поиск, если тема Qt не нашла)
    property var iconIndex: ({})

    onOpenChanged: if (open) iconScanProc.running = true
    Component.onCompleted: {
        loadTabsProc.running = true
        iconScanProc.running = true
    }

    // Чем больше число, тем лучше файл: svg, затем самый крупный размер
    function iconScore(path) {
        if (path.endsWith(".svg")) return path.includes("symbolic") ? 1 : 10000
        const m = path.match(/\/(\d+)x\d+/)
        return m ? Number(m[1]) : 2
    }

    function buildIconIndex(output) {
        const index = {}
        const scores = {}
        const lines = output.split("\n")
        for (let i = 0; i < lines.length; i++) {
            const path = lines[i]
            if (!path) continue
            const key = path.slice(path.lastIndexOf("/") + 1).replace(/\.(svg|png|xpm)$/, "")
            const score = iconScore(path)
            if (scores[key] === undefined || score > scores[key]) {
                scores[key] = score
                index[key] = "file://" + encodeURI(path).replace(/#/g, "%23").replace(/\?/g, "%3F")
            }
        }
        iconIndex = index
    }

    function resolveIconSource(app) {
        const fallback = Quickshell.iconPath("application-x-executable", true)
        const icon = app ? (app.icon || "") : ""
        if (icon.length === 0) return fallback
        if (icon.startsWith("file://") || icon.startsWith("image://")) return icon
        if (icon.startsWith("/")) return "file://" + icon

        // Некоторые .desktop пишут Icon=name.png вместо Icon=name
        const name = icon.replace(/\.(svg|png|xpm)$/, "")
        // true: вернуть "" вместо розово-чёрной клетки, если иконки нет
        return Quickshell.iconPath(name, true) || iconIndex[name] || fallback
    }

    Process {
        id: iconScanProc
        command: [
            "sh", "-c",
            "IFS=:; for d in \"${XDG_DATA_HOME:-$HOME/.local/share}\" ${XDG_DATA_DIRS:-/usr/local/share:/usr/share} /var/lib/flatpak/exports/share \"$HOME/.local/share/flatpak/exports/share\"; do " +
            "find -L \"$d/icons/hicolor\" \"$d/pixmaps\" \\( -path '*/apps/*' -o -path '*/pixmaps/*' \\) \\( -name '*.svg' -o -name '*.png' -o -name '*.xpm' \\) 2>/dev/null; done"
        ]
        stdout: StdioCollector {
            onStreamFinished: root.buildIconIndex(text)
        }
    }

    property int closeWsId: 0
    property string closeWsName: ""

    function closeMenu() {
        const ws = Hyprland.focusedWorkspace
        if (open && ws) {
            closeWsId = ws.id
            closeWsName = ws.name
            wsGuard.restart()
        }
        open = false
        resetTimer.restart()
    }

    Connections {
        target: Hyprland
        enabled: wsGuard.running

        function onFocusedWorkspaceChanged() {
            const ws = Hyprland.focusedWorkspace
            if (!ws || ws.id === root.closeWsId) return
            wsGuard.stop()
            const target = root.closeWsId > 0 ? String(root.closeWsId) : "name:" + root.closeWsName
            Hyprland.dispatch(Hyprland.usingLua
                ? "hl.dsp.focus({ workspace = \"" + target + "\" })"
                : "workspace " + target)
        }
    }

    Timer {
        id: wsGuard
        interval: 400
    }

    function toggle() {
        if (!open) {
            wsGuard.stop()
            resetStateSilent()
            open = true
            searchInput.forceActiveFocus()
        } else {
            closeMenu()
        }
    }

    function launchSelected() {
        const list = filteredApps
        if (list.length > 0 && selectedIndex >= 0 && selectedIndex < list.length) {
            const app = list[selectedIndex]
            if (app && app.runInTerminal) {
                Quickshell.execDetached({
                    command: [
                        "sh", "-c",
                        "for t in \"$TERMINAL\" kitty foot alacritty ghostty wezterm konsole gnome-terminal xterm; do " +
                        "command -v \"$t\" >/dev/null 2>&1 || continue; " +
                        "case \"${t##*/}\" in gnome-terminal) exec \"$t\" -- \"$@\" ;; *) exec \"$t\" -e \"$@\" ;; esac; " +
                        "done",
                        "sh"
                    ].concat(Array.from(app.command)),
                    workingDirectory: app.workingDirectory
                })
            } else if (app && app.execute) {
                app.execute()
            } else if (app && app.command && app.command.length > 0) {
                Quickshell.execDetached(app.command)
            }
        }
        closeMenu()
    }

    Timer {
        id: resetTimer
        interval: 190
        repeat: false
        onTriggered: {
            if (!root.open) {
                root.currentTabIndex = 0
                root.selectedIndex = 0
                root.query = ""
            }
        }
    }

    Process {
        id: loadTabsProc
        property string buffer: ""
        command: [
            "sh", "-c",
            "mkdir -p \"$1\"; if [ -f \"$2\" ]; then cat \"$2\"; else printf '[]' > \"$2\" && echo '[]'; fi",
            "--",
            root.configDir,
            root.tabsConfigPath
        ]
        onStarted: buffer = ""
        stdout: SplitParser {
            onRead: (line) => { loadTabsProc.buffer += line }
        }
        onExited: () => {
            try {
                const parsed = JSON.parse(loadTabsProc.buffer)
                if (Array.isArray(parsed)) root.customTabs = parsed
            } catch (e) {
                root.customTabs = []
            }
        }
    }

    Process {
        id: saveTabsProc
    }

    IpcHandler {
        target: "launcher"
        function toggle(): void { root.toggle() }
        function open(): void {
            wsGuard.stop()
            root.resetStateSilent()
            root.open = true
            searchInput.forceActiveFocus()
        }
        function close(): void {
            root.closeMenu()
        }
    }

    PanelWindow {
        id: win
        visible: root.open || content.opacity > 0.01

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: "transparent"

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        Item {
            id: content
            anchors.fill: parent
            opacity: root.open ? 1.0 : 0.0

            Behavior on opacity {
                NumberAnimation {
                    duration: 160
                    easing.type: Easing.OutCubic
                }
            }

            Rectangle {
                anchors.fill: parent
                color: "#b802070f"
            }

            MouseArea {
                anchors.fill: parent
                onClicked: {
                    if (!tabsEditor.open) {
                        root.closeMenu()
                    }
                }
            }

            Column {
                id: launcherColumn
                anchors.centerIn: parent
                anchors.verticalCenterOffset: root.open ? 0 : 12
                scale: root.open ? 1.0 : 0.97
                spacing: 8
                width: 640

                Behavior on anchors.verticalCenterOffset {
                    NumberAnimation {
                        duration: 180
                        easing.type: Easing.OutCubic
                    }
                }

                Behavior on scale {
                    NumberAnimation {
                        duration: 180
                        easing.type: Easing.OutCubic
                    }
                }

                Item {
                    id: topTab
                    width: launcherColumn.width
                    height: 38

                    Shape {
                        width: topTab.width
                        height: topTab.height
                        ShapePath {
                            fillColor: root.bg
                            strokeColor: root.accent
                            strokeWidth: 1.5
                            startX: root.skew + 10; startY: 0
                            PathLine { x: topTab.width - root.skew - 10; y: 0 }
                            PathLine { x: topTab.width - 10; y: topTab.height }
                            PathLine { x: 10; y: topTab.height }
                            PathLine { x: root.skew + 10; y: 0 }
                        }
                        ShapePath {
                            fillColor: "transparent"
                            strokeColor: "#6600e5ff"
                            strokeWidth: 1.5
                            startX: 0; startY: topTab.height - 6
                            PathLine { x: 14; y: 6 }
                        }
                        ShapePath {
                            fillColor: "transparent"
                            strokeColor: "#6600e5ff"
                            strokeWidth: 1.5
                            startX: topTab.width; startY: topTab.height - 6
                            PathLine { x: topTab.width - 14; y: 6 }
                        }
                    }

                    Row {
                        anchors.centerIn: parent
                        spacing: 10
                        Text {
                            text: "◈"
                            color: root.accent
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 13
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            text: "LAUNCHER // " + (root.tabNames[root.currentTabIndex] || "ALL")
                            color: "#e6fbff"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 12
                            font.bold: true
                            font.letterSpacing: 2.0
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    Rectangle {
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 160
                        height: 2
                        color: root.accent
                    }
                }

                Item {
                    id: mainCard
                    width: launcherColumn.width
                    height: 396

                    Shape {
                        width: mainCard.width
                        height: mainCard.height
                        ShapePath {
                            fillColor: root.bg
                            strokeColor: root.accent
                            strokeWidth: 2
                            startX: root.skew; startY: 0
                            PathLine { x: mainCard.width - root.skew; y: 0 }
                            PathLine { x: mainCard.width; y: root.skew }
                            PathLine { x: mainCard.width; y: mainCard.height - root.skew }
                            PathLine { x: mainCard.width - root.skew; y: mainCard.height }
                            PathLine { x: root.skew; y: mainCard.height }
                            PathLine { x: 0; y: mainCard.height - root.skew }
                            PathLine { x: 0; y: root.skew }
                            PathLine { x: root.skew; y: 0 }
                        }
                        ShapePath {
                            fillColor: "transparent"
                            strokeColor: "#3300e5ff"
                            strokeWidth: 1
                            startX: root.skew + 6; startY: 6
                            PathLine { x: mainCard.width - root.skew - 6; y: 6 }
                            PathLine { x: mainCard.width - 6; y: root.skew + 6 }
                            PathLine { x: mainCard.width - 6; y: mainCard.height - root.skew - 6 }
                            PathLine { x: mainCard.width - root.skew - 6; y: mainCard.height - 6 }
                            PathLine { x: root.skew + 6; y: mainCard.height - 6 }
                            PathLine { x: 6; y: mainCard.height - root.skew - 6 }
                            PathLine { x: 6; y: root.skew + 6 }
                            PathLine { x: root.skew + 6; y: 6 }
                        }
                        ShapePath {
                            fillColor: root.accent
                            strokeColor: "transparent"
                            startX: 0; startY: 85
                            PathLine { x: 4; y: 89 }
                            PathLine { x: 4; y: 165 }
                            PathLine { x: 0; y: 169 }
                            PathLine { x: 0; y: 85 }
                        }
                        ShapePath {
                            fillColor: root.accent
                            strokeColor: "transparent"
                            startX: mainCard.width; startY: 85
                            PathLine { x: mainCard.width - 4; y: 89 }
                            PathLine { x: mainCard.width - 4; y: 165 }
                            PathLine { x: mainCard.width; y: 169 }
                            PathLine { x: mainCard.width; y: 85 }
                        }
                    }

                    Column {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 5
                        opacity: 0.04
                        clip: true
                        Repeater {
                            model: 66
                            Rectangle {
                                width: parent.width
                                height: 1
                                color: root.accent
                            }
                        }
                    }

                    Item {
                        id: tabsStripRow
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.leftMargin: 26
                        anchors.rightMargin: 26
                        anchors.topMargin: 16
                        height: 30

                        Flickable {
                            anchors.left: parent.left
                            anchors.right: editTabsBtn.left
                            anchors.rightMargin: 12
                            height: parent.height
                            contentWidth: tabBarRow.width
                            contentHeight: height
                            clip: true

                            Row {
                                id: tabBarRow
                                height: parent.height
                                spacing: 8

                                Repeater {
                                    model: root.tabNames
                                    delegate: Rectangle {
                                        id: tabChip
                                        required property string modelData
                                        required property int index
                                        readonly property bool isActive: index === root.currentTabIndex
                                        width: Math.max(58, tabLabel.implicitWidth + 26)
                                        height: 28
                                        color: isActive ? "#3800e5ff" : root.bgSlot
                                        border.color: isActive ? root.accent : "#4400e5ff"
                                        border.width: isActive ? 1.6 : 1

                                        Text {
                                            id: tabLabel
                                            anchors.centerIn: parent
                                            text: tabChip.modelData
                                            color: tabChip.isActive ? "#e6fbff" : root.blueText
                                            font.family: "JetBrainsMono Nerd Font"
                                            font.pixelSize: 10
                                            font.bold: tabChip.isActive
                                            font.letterSpacing: 1.0
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            onClicked: {
                                                root.currentTabIndex = tabChip.index
                                                root.selectedIndex = 0
                                                grid.positionViewAtBeginning()
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Item {
                            id: editTabsBtn
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            width: 82
                            height: 28

                            Shape {
                                width: editTabsBtn.width
                                height: editTabsBtn.height
                                ShapePath {
                                    fillColor: editTabsArea.containsMouse ? "#3800e5ff" : root.bgSlot
                                    strokeColor: root.accent
                                    strokeWidth: 1.2
                                    startX: root.smallSkew; startY: 0
                                    PathLine { x: editTabsBtn.width; y: 0 }
                                    PathLine { x: editTabsBtn.width; y: editTabsBtn.height - root.smallSkew }
                                    PathLine { x: editTabsBtn.width - root.smallSkew; y: editTabsBtn.height }
                                    PathLine { x: 0; y: editTabsBtn.height }
                                    PathLine { x: 0; y: root.smallSkew }
                                    PathLine { x: root.smallSkew; y: 0 }
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: "+ TABS"
                                color: "#e6fbff"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 9
                                font.bold: true
                                font.letterSpacing: 1.1
                            }

                            MouseArea {
                                id: editTabsArea
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: {
                                    const startIdx = root.currentTabIndex > 0 ? (root.currentTabIndex - 1) : 0
                                    tabsEditor.openEditor(root.customTabs, DesktopEntries.applications.values || [], startIdx)
                                }
                            }
                        }
                    }

                    Item {
                        id: headerRow
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: tabsStripRow.bottom
                        anchors.leftMargin: 28
                        anchors.rightMargin: 28
                        anchors.topMargin: 10
                        height: 20

                        Row {
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 8
                            Rectangle {
                                width: 6
                                height: 6
                                color: root.accent
                                rotation: 45
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Text {
                                text: "SEARCH / SLOTS"
                                color: root.accent
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                                font.bold: true
                                font.letterSpacing: 1.5
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        Text {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            text: "◈ " + (root.filteredApps.length > 0 ? (root.selectedIndex + 1) : 0) + " / " + root.filteredApps.length
                            color: root.blueText
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                            font.bold: true
                            font.letterSpacing: 1.0
                        }
                    }

                    Item {
                        id: searchBox
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: headerRow.bottom
                        anchors.leftMargin: 26
                        anchors.rightMargin: 26
                        anchors.topMargin: 10
                        height: 40

                        Shape {
                            width: searchBox.width
                            height: searchBox.height
                            ShapePath {
                                fillColor: root.bgSlot
                                strokeColor: "#8800e5ff"
                                strokeWidth: 1.2
                                startX: root.smallSkew; startY: 0
                                PathLine { x: searchBox.width; y: 0 }
                                PathLine { x: searchBox.width; y: searchBox.height - root.smallSkew }
                                PathLine { x: searchBox.width - root.smallSkew; y: searchBox.height }
                                PathLine { x: 0; y: searchBox.height }
                                PathLine { x: 0; y: root.smallSkew }
                                PathLine { x: root.smallSkew; y: 0 }
                            }
                        }

                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 14
                            spacing: 8

                            Text {
                                text: "❯"
                                color: root.accent
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 13
                                font.bold: true
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            TextInput {
                                id: searchInput
                                width: parent.width - 28
                                anchors.verticalCenter: parent.verticalCenter
                                color: "#e6fbff"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 13
                                clip: true
                                focus: true

                                onTextChanged: {
                                    root.query = text
                                    root.selectedIndex = 0
                                    grid.positionViewAtBeginning()
                                }

                                Keys.onPressed: (event) => {
                                    if (event.modifiers & Qt.ShiftModifier) {
                                        if (event.key === Qt.Key_L) {
                                            root.nextTab()
                                            event.accepted = true
                                        } else if (event.key === Qt.Key_H) {
                                            root.prevTab()
                                            event.accepted = true
                                        }
                                    }
                                }

                                Keys.onEscapePressed: {
                                    root.closeMenu()
                                }
                                Keys.onReturnPressed: root.launchSelected()
                                Keys.onEnterPressed: root.launchSelected()
                                Keys.onDownPressed: {
                                    const len = root.filteredApps.length
                                    if (len > 0) root.selectedIndex = (root.selectedIndex + root.gridCols) % len
                                }
                                Keys.onUpPressed: {
                                    const len = root.filteredApps.length
                                    if (len > 0) root.selectedIndex = (root.selectedIndex - root.gridCols + len) % len
                                }
                                Keys.onRightPressed: {
                                    const len = root.filteredApps.length
                                    if (len > 0) root.selectedIndex = (root.selectedIndex + 1) % len
                                }
                                Keys.onLeftPressed: {
                                    const len = root.filteredApps.length
                                    if (len > 0) root.selectedIndex = (root.selectedIndex - 1 + len) % len
                                }
                            }
                        }

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 34
                            anchors.verticalCenter: parent.verticalCenter
                            visible: searchInput.text.length === 0
                            text: "Type a command or name..."
                            color: root.dimText
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 12
                        }
                    }

                    GridView {
                        id: grid
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: searchBox.bottom
                        anchors.bottom: parent.bottom
                        anchors.leftMargin: 24
                        anchors.rightMargin: 24
                        anchors.topMargin: 12
                        anchors.bottomMargin: 22

                        readonly property int rows: 3
                        cellWidth: Math.floor(width / root.gridCols)
                        cellHeight: Math.floor(height / rows)

                        model: root.filteredApps
                        currentIndex: root.selectedIndex
                        cacheBuffer: cellHeight * 2
                        clip: true

                        delegate: Item {
                            id: appItem
                            required property var modelData
                            required property int index
                            readonly property bool isSelected: index === root.selectedIndex

                            width: grid.cellWidth
                            height: grid.cellHeight

                            Item {
                                id: slotFrame
                                anchors.fill: parent
                                anchors.margins: 4

                                Shape {
                                    width: slotFrame.width
                                    height: slotFrame.height
                                    ShapePath {
                                        fillColor: appItem.isSelected ? "#3800e5ff" : root.bgSlot
                                        strokeColor: appItem.isSelected ? root.accent : "#4400e5ff"
                                        strokeWidth: appItem.isSelected ? 1.8 : 1
                                        startX: root.smallSkew; startY: 0
                                        PathLine { x: slotFrame.width; y: 0 }
                                        PathLine { x: slotFrame.width; y: slotFrame.height - root.smallSkew }
                                        PathLine { x: slotFrame.width - root.smallSkew; y: slotFrame.height }
                                        PathLine { x: 0; y: slotFrame.height }
                                        PathLine { x: 0; y: root.smallSkew }
                                        PathLine { x: root.smallSkew; y: 0 }
                                    }
                                }

                                Shape {
                                    width: slotFrame.width
                                    height: slotFrame.height
                                    visible: appItem.isSelected
                                    ShapePath {
                                        fillColor: root.accent
                                        strokeColor: "transparent"
                                        startX: 0; startY: root.smallSkew
                                        PathLine { x: 4; y: root.smallSkew }
                                        PathLine { x: 4; y: slotFrame.height }
                                        PathLine { x: 0; y: slotFrame.height }
                                        PathLine { x: 0; y: root.smallSkew }
                                    }
                                }

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 6
                                    width: parent.width - 14

                                    Item {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: 34
                                        height: 34

                                        Image {
                                            id: appIcon
                                            anchors.fill: parent
                                            source: root.resolveIconSource(appItem.modelData)
                                            sourceSize: Qt.size(64, 64)
                                            fillMode: Image.PreserveAspectFit
                                            asynchronous: true
                                            cache: true
                                            smooth: true
                                            visible: status === Image.Ready
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            visible: appIcon.status === Image.Null || appIcon.status === Image.Error
                                            text: "◈"
                                            color: appItem.isSelected ? root.accent : root.blueText
                                            font.family: "JetBrainsMono Nerd Font"
                                            font.pixelSize: 20
                                        }
                                    }

                                    Text {
                                        width: parent.width
                                        horizontalAlignment: Text.AlignHCenter
                                        text: appItem.modelData.name || ""
                                        color: appItem.isSelected ? "#e6fbff" : root.blueText
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 10
                                        font.bold: appItem.isSelected
                                        elide: Text.ElideRight
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                onEntered: root.selectedIndex = index
                                onClicked: {
                                    root.selectedIndex = index
                                    root.launchSelected()
                                }
                            }
                        }
                    }
                }

                Item {
                    id: bottomBar
                    width: launcherColumn.width
                    height: 36

                    Shape {
                        width: bottomBar.width
                        height: bottomBar.height
                        ShapePath {
                            fillColor: root.bg
                            strokeColor: root.accent
                            strokeWidth: 1.5
                            startX: 10; startY: 0
                            PathLine { x: bottomBar.width - 10; y: 0 }
                            PathLine { x: bottomBar.width - root.skew - 10; y: bottomBar.height }
                            PathLine { x: root.skew + 10; y: bottomBar.height }
                            PathLine { x: 10; y: 0 }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: (root.filteredApps.length > 0
                            ? (root.filteredApps[root.selectedIndex]?.name || "").toUpperCase() + "  "
                            : "NO MATCHES  ") + "[SHIFT+L/H: TABS  |  ENTER: LAUNCH  |  ESC: EXIT]"
                        color: "#e6fbff"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 10
                        font.bold: true
                        font.letterSpacing: 1.1
                    }
                }
            }

            LauncherTabsEditor {
                id: tabsEditor
                onTabsUpdated: (updated) => root.saveTabsToDisk(updated)
                onClosed: searchInput.forceActiveFocus()
            }
        }
    }
}

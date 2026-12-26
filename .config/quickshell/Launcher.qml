import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

Item {
    id: root

    property bool open: false
    property string query: ""
    property int selectedIndex: 0

    readonly property color bg: "#fa061120"
    readonly property color bgSlot: "#cc040b16"
    readonly property color accent: "#00e5ff"
    readonly property color blueText: "#5ec8ff"
    readonly property color dimText: "#5c7e8c"
    readonly property real skew: 18
    readonly property int gridCols: 4

    readonly property var filteredApps: {
        const all = DesktopEntries.applications.values || []
        const q = query.trim().toLowerCase()
        const list = []
        for (let i = 0; i < all.length; i++) {
            const app = all[i]
            if (!app || app.noDisplay) continue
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

    function resolveIconSource(app) {
        if (!app) return ""
        const icon = app.icon || ""
        if (icon.startsWith("/") || icon.startsWith("file://"))
            return icon.startsWith("file://") ? icon : ("file://" + icon)
        if (icon.length > 0)
            return "image://icon/" + icon
        return ""
    }

    function toggle() {
        open = !open
        if (open) {
            query = ""
            selectedIndex = 0
            searchInput.text = ""
            grid.positionViewAtBeginning()
            searchInput.forceActiveFocus()
        }
    }

    function launchSelected() {
        const list = filteredApps
        if (list.length > 0 && selectedIndex >= 0 && selectedIndex < list.length) {
            const app = list[selectedIndex]
            if (app && app.execute) {
                app.execute()
            } else if (app && app.command && app.command.length > 0) {
                Quickshell.execDetached(app.command)
            }
        }
        open = false
    }

    IpcHandler {
        target: "launcher"
        function toggle(): void { root.toggle() }
        function open(): void {
            root.open = true
            root.query = ""
            root.selectedIndex = 0
            searchInput.text = ""
            grid.positionViewAtBeginning()
            searchInput.forceActiveFocus()
        }
        function close(): void { root.open = false }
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
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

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
                onClicked: root.open = false
            }

            Column {
                id: launcherColumn
                anchors.centerIn: parent
                anchors.verticalCenterOffset: root.open ? 0 : 12
                scale: root.open ? 1.0 : 0.97
                spacing: 10
                width: 620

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
                    width: parent.width
                    height: 36

                    Shape {
                        anchors.fill: parent
                        ShapePath {
                            fillColor: root.bg
                            strokeColor: root.accent
                            strokeWidth: 1.5
                            startX: root.skew; startY: 0
                            PathLine { x: launcherColumn.width - root.skew; y: 0 }
                            PathLine { x: launcherColumn.width; y: parent.height }
                            PathLine { x: 0; y: parent.height }
                            PathLine { x: root.skew; y: 0 }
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
                            text: "LAUNCHER // APPLICATIONS"
                            color: "#e6fbff"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 12
                            font.bold: true
                            font.letterSpacing: 1.5
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }

                Item {
                    id: mainCard
                    width: parent.width
                    height: 332

                    Shape {
                        anchors.fill: parent
                        ShapePath {
                            fillColor: root.bg
                            strokeColor: root.accent
                            strokeWidth: 2
                            startX: root.skew; startY: 0
                            PathLine { x: mainCard.width - root.skew; y: 0 }
                            PathLine { x: mainCard.width; y: root.skew }
                            PathLine { x: mainCard.width; y: mainCard.height }
                            PathLine { x: 0; y: mainCard.height }
                            PathLine { x: 0; y: root.skew }
                            PathLine { x: root.skew; y: 0 }
                        }
                    }

                    Item {
                        id: headerRow
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.leftMargin: 28
                        anchors.rightMargin: 28
                        anchors.topMargin: 14
                        height: 18

                        Text {
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            text: "SEARCH / SLOTS"
                            color: root.accent
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                            font.bold: true
                            font.letterSpacing: 1.2
                        }

                        Text {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            text: "◈ " + (root.filteredApps.length > 0 ? (root.selectedIndex + 1) : 0) + " / " + root.filteredApps.length
                            color: root.blueText
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                            font.bold: true
                        }
                    }

                    Rectangle {
                        id: searchBox
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: headerRow.bottom
                        anchors.leftMargin: 24
                        anchors.rightMargin: 24
                        anchors.topMargin: 8
                        height: 38
                        color: root.bgSlot
                        border.color: root.accent
                        border.width: 1

                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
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

                                Keys.onEscapePressed: root.open = false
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
                            anchors.leftMargin: 32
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
                        anchors.margins: 24
                        anchors.topMargin: 14

                        readonly property int rows: 3
                        cellWidth: Math.floor(width / root.gridCols)
                        cellHeight: Math.floor(height / rows)

                        model: root.filteredApps
                        currentIndex: root.selectedIndex
                        cacheBuffer: cellHeight * 2
                        clip: true

                        delegate: Item {
                            required property var modelData
                            required property int index
                            readonly property bool isSelected: index === root.selectedIndex

                            width: grid.cellWidth
                            height: grid.cellHeight

                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: 4
                                color: isSelected ? "#3800e5ff" : root.bgSlot
                                border.color: isSelected ? root.accent : "#5500e5ff"
                                border.width: isSelected ? 2 : 1
                            }

                            Column {
                                anchors.centerIn: parent
                                spacing: 6
                                width: parent.width - 16

                                Item {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: 36
                                    height: 36

                                    Image {
                                        anchors.fill: parent
                                        source: root.resolveIconSource(modelData)
                                        sourceSize: Qt.size(64, 64)
                                        fillMode: Image.PreserveAspectFit
                                        asynchronous: true
                                        cache: true
                                        smooth: true
                                        visible: status === Image.Ready
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        visible: !modelData.icon
                                        text: "◈"
                                        color: isSelected ? root.accent : root.blueText
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 20
                                    }
                                }

                                Text {
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    text: modelData.name || ""
                                    color: isSelected ? "#e6fbff" : root.blueText
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 10
                                    font.bold: isSelected
                                    elide: Text.ElideRight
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
                    width: parent.width
                    height: 34

                    Shape {
                        anchors.fill: parent
                        ShapePath {
                            fillColor: root.bg
                            strokeColor: root.accent
                            strokeWidth: 1.5
                            startX: 0; startY: 0
                            PathLine { x: launcherColumn.width; y: 0 }
                            PathLine { x: launcherColumn.width - root.skew; y: parent.height }
                            PathLine { x: root.skew; y: parent.height }
                            PathLine { x: 0; y: 0 }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: root.filteredApps.length > 0
                            ? (root.filteredApps[root.selectedIndex]?.name || "").toUpperCase() + "  [ENTER: LAUNCH  |  ESC: EXIT]"
                            : "NO MATCHES  [ESC: EXIT]"
                        color: "#e6fbff"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 10
                        font.bold: true
                        font.letterSpacing: 1.0
                    }
                }
            }
        }
    }
}

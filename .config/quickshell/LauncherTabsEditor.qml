import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io

Item {
    id: editorRoot

    property bool open: false
    property var tabs: []
    property int activeTabIndex: 0
    property string newTabName: ""
    property string desktopFilter: ""
    property var allApps: []

    signal tabsUpdated(var updatedTabs)
    signal closed()

    readonly property color bg: "#fa061120"
    readonly property color bgSlot: "#cc040b16"
    readonly property color accent: "#00e5ff"
    readonly property color blueText: "#5ec8ff"
    readonly property color dimText: "#5c7e8c"
    readonly property color critical: "#ff2a6d"
    readonly property real skew: 18
    readonly property real smallSkew: 8

    readonly property var filteredDesktopApps: {
        const q = desktopFilter.trim().toLowerCase()
        const out = []
        for (let i = 0; i < allApps.length; i++) {
            const app = allApps[i]
            if (!app) continue
            const id = String(appKey(app)).toLowerCase()
            const name = String(app.name || "").toLowerCase()
            if (q.length === 0 || name.includes(q) || id.includes(q)) {
                out.push(app)
            }
        }
        return out
    }

    function openEditor(currentTabs, appsList, startIndex) {
        tabs = JSON.parse(JSON.stringify(currentTabs || []))
        allApps = appsList || []
        activeTabIndex = (startIndex >= 0 && startIndex < tabs.length) ? startIndex : 0
        newTabName = ""
        desktopFilter = ""
        newTabInput.text = ""
        filterAppsInput.text = ""
        open = true
        newTabInput.forceActiveFocus()
    }

    function addTab() {
        const clean = newTabName.trim().toUpperCase()
        if (clean.length === 0 || clean === "ALL") return
        const next = tabs.slice()
        const exists = next.some(t => (t.name || "").toUpperCase() === clean)
        if (!exists) {
            next.push({ name: clean, entries: [] })
            tabs = next
            activeTabIndex = next.length - 1
            newTabName = ""
            newTabInput.text = ""
            saveTabs()
        }
    }

    function removeTab(idx) {
        if (idx < 0 || idx >= tabs.length) return
        const next = tabs.slice()
        next.splice(idx, 1)
        tabs = next
        activeTabIndex = Math.max(0, Math.min(activeTabIndex, tabs.length - 1))
        saveTabs()
    }

    function isAppInActiveTab(app) {
        if (activeTabIndex < 0 || activeTabIndex >= tabs.length) return false
        const tab = tabs[activeTabIndex]
        const entries = tab.entries || []
        const key = appKey(app)
        return entries.indexOf(key) !== -1
    }

    function appKey(app) {
        if (!app) return ""
        return app.id || app.desktopId || app.name || ""
    }

    function toggleAppInActiveTab(app) {
        if (tabs.length === 0) {
            if (newTabName.trim().length > 0) {
                addTab()
            } else {
                return
            }
        }
        if (activeTabIndex < 0 || activeTabIndex >= tabs.length) return
        const key = appKey(app)
        if (!key) return
        const next = JSON.parse(JSON.stringify(tabs))
        const entries = next[activeTabIndex].entries || []
        const pos = entries.indexOf(key)
        if (pos === -1) entries.push(key)
        else entries.splice(pos, 1)
        next[activeTabIndex].entries = entries
        tabs = next
        saveTabs()
    }

    function saveTabs() {
        tabsUpdated(JSON.parse(JSON.stringify(tabs)))
    }

    visible: open
    anchors.fill: parent
    z: 100

    Rectangle {
        anchors.fill: parent
        color: "#cc02070f"
    }

    MouseArea {
        anchors.fill: parent
        onClicked: {}
    }

    Column {
        anchors.centerIn: parent
        width: 680
        spacing: 8

        Item {
            id: edTop
            width: parent.width
            height: 36

            Shape {
                width: edTop.width
                height: edTop.height
                ShapePath {
                    fillColor: editorRoot.bg
                    strokeColor: editorRoot.accent
                    strokeWidth: 1.5
                    startX: editorRoot.skew + 10; startY: 0
                    PathLine { x: edTop.width - editorRoot.skew - 10; y: 0 }
                    PathLine { x: edTop.width - 10; y: edTop.height }
                    PathLine { x: 10; y: edTop.height }
                    PathLine { x: editorRoot.skew + 10; y: 0 }
                }
            }

            Text {
                anchors.centerIn: parent
                text: "TABS MANAGER // .DESKTOP ASSIGN"
                color: "#e6fbff"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 12
                font.bold: true
                font.letterSpacing: 1.8
            }
        }

        Item {
            id: edBody
            width: parent.width
            height: 440

            Shape {
                width: edBody.width
                height: edBody.height
                ShapePath {
                    fillColor: editorRoot.bg
                    strokeColor: editorRoot.accent
                    strokeWidth: 2
                    startX: editorRoot.skew; startY: 0
                    PathLine { x: edBody.width - editorRoot.skew; y: 0 }
                    PathLine { x: edBody.width; y: editorRoot.skew }
                    PathLine { x: edBody.width; y: edBody.height - editorRoot.skew }
                    PathLine { x: edBody.width - editorRoot.skew; y: edBody.height }
                    PathLine { x: editorRoot.skew; y: edBody.height }
                    PathLine { x: 0; y: edBody.height - editorRoot.skew }
                    PathLine { x: 0; y: editorRoot.skew }
                    PathLine { x: editorRoot.skew; y: 0 }
                }
            }

            Column {
                anchors.fill: parent
                anchors.margins: 22
                spacing: 10

                Row {
                    width: parent.width
                    spacing: 8

                    Item {
                        id: createBox
                        width: parent.width - 196
                        height: 34

                        Shape {
                            width: createBox.width
                            height: createBox.height
                            ShapePath {
                                fillColor: editorRoot.bgSlot
                                strokeColor: "#8800e5ff"
                                strokeWidth: 1.2
                                startX: editorRoot.smallSkew; startY: 0
                                PathLine { x: createBox.width; y: 0 }
                                PathLine { x: createBox.width; y: createBox.height - editorRoot.smallSkew }
                                PathLine { x: createBox.width - editorRoot.smallSkew; y: createBox.height }
                                PathLine { x: 0; y: createBox.height }
                                PathLine { x: 0; y: editorRoot.smallSkew }
                                PathLine { x: editorRoot.smallSkew; y: 0 }
                            }
                        }

                        TextInput {
                            id: newTabInput
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            verticalAlignment: TextInput.AlignVCenter
                            color: "#e6fbff"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 12
                            clip: true
                            onTextChanged: editorRoot.newTabName = text
                            Keys.onReturnPressed: editorRoot.addTab()
                            Keys.onEscapePressed: {
                                editorRoot.open = false
                                editorRoot.closed()
                            }
                        }

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            visible: newTabInput.text.length === 0
                            text: "New tab name (e.g. GAMES)..."
                            color: editorRoot.dimText
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                        }
                    }

                    Rectangle {
                        width: 90
                        height: 34
                        color: addArea.containsMouse ? "#3800e5ff" : editorRoot.bgSlot
                        border.color: editorRoot.accent
                        border.width: 1
                        Text {
                            anchors.centerIn: parent
                            text: "+ ADD TAB"
                            color: "#e6fbff"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 10
                            font.bold: true
                        }
                        MouseArea {
                            id: addArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: editorRoot.addTab()
                        }
                    }

                    Rectangle {
                        width: 90
                        height: 34
                        color: doneArea.containsMouse ? "#3800e5ff" : editorRoot.bgSlot
                        border.color: editorRoot.blueText
                        border.width: 1
                        Text {
                            anchors.centerIn: parent
                            text: "DONE"
                            color: "#e6fbff"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 10
                            font.bold: true
                        }
                        MouseArea {
                            id: doneArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                editorRoot.open = false
                                editorRoot.closed()
                            }
                        }
                    }
                }

                Flickable {
                    width: parent.width
                    height: 34
                    contentWidth: tabChipsRow.width
                    contentHeight: height
                    clip: true

                    Row {
                        id: tabChipsRow
                        spacing: 8
                        Repeater {
                            model: editorRoot.tabs
                            delegate: Rectangle {
                                id: chipRect
                                required property var modelData
                                required property int index
                                readonly property bool selected: index === editorRoot.activeTabIndex
                                height: 30
                                width: Math.max(64, chipContent.implicitWidth + 24)
                                color: selected ? "#3800e5ff" : editorRoot.bgSlot
                                border.color: selected ? editorRoot.accent : "#4400e5ff"
                                border.width: selected ? 1.6 : 1

                                Row {
                                    id: chipContent
                                    anchors.centerIn: parent
                                    spacing: 8
                                    Text {
                                        text: chipRect.modelData.name
                                        color: "#e6fbff"
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 10
                                        font.bold: chipRect.selected
                                    }
                                    Text {
                                        text: "×"
                                        color: editorRoot.critical
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 12
                                        font.bold: true
                                        MouseArea {
                                            anchors.fill: parent
                                            anchors.margins: -4
                                            onClicked: editorRoot.removeTab(chipRect.index)
                                        }
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    z: -1
                                    onClicked: editorRoot.activeTabIndex = chipRect.index
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 32
                    color: editorRoot.bgSlot
                    border.color: "#5500e5ff"
                    border.width: 1

                    TextInput {
                        id: filterAppsInput
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        verticalAlignment: TextInput.AlignVCenter
                        color: "#e6fbff"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        clip: true
                        onTextChanged: editorRoot.desktopFilter = text
                    }

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        visible: filterAppsInput.text.length === 0
                        text: "Filter .desktop entries..."
                        color: editorRoot.dimText
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                    }
                }

                ListView {
                    width: parent.width
                    height: 245
                    spacing: 5
                    clip: true
                    model: editorRoot.filteredDesktopApps

                    delegate: Rectangle {
                        id: rowRect
                        required property var modelData
                        readonly property bool checked: editorRoot.isAppInActiveTab(modelData)
                        width: ListView.view.width
                        height: 34
                        color: checked ? "#2800e5ff" : editorRoot.bgSlot
                        border.color: checked ? editorRoot.accent : "#3300e5ff"
                        border.width: 1

                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 10

                            Text {
                                text: rowRect.checked ? "[✓]" : "[ ]"
                                color: rowRect.checked ? editorRoot.accent : editorRoot.dimText
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                                font.bold: true
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Text {
                                text: (rowRect.modelData.name || "") + "  (" + (editorRoot.appKey(rowRect.modelData)) + ")"
                                color: rowRect.checked ? "#e6fbff" : editorRoot.blueText
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                                elide: Text.ElideRight
                                width: parent.width - 48
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: editorRoot.toggleAppInActiveTab(rowRect.modelData)
                        }
                    }
                }
            }
        }
    }
}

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
    property var networks: []
    property bool scanning: false
    property bool passwordMode: false
    property string targetSsid: ""
    property string statusText: ""
    property bool statusError: false

    readonly property color bg: "#fa061120"
    readonly property color bgSlot: "#cc040b16"
    readonly property color accent: "#00e5ff"
    readonly property color blueText: "#5ec8ff"
    readonly property color dimText: "#5c7e8c"
    readonly property color critical: "#ff2a6d"
    readonly property real skew: 18
    readonly property real smallSkew: 8

    readonly property var filteredItems: {
        const items = [{ ssid: "[ Disconnect ]", isDisconnect: true }]
        const q = query.trim().toLowerCase()
        for (let i = 0; i < networks.length; i++) {
            const ssid = networks[i]
            if (!ssid) continue
            if (q.length === 0 || ssid.toLowerCase().includes(q)) {
                items.push({ ssid: ssid, isDisconnect: false })
            }
        }
        return items
    }

    onSelectedIndexChanged: {
        if (open && listView.count > 0) {
            listView.positionViewAtIndex(selectedIndex, ListView.Contain)
        }
    }

    function toggle() {
        open = !open
        if (open) {
            passwordMode = false
            targetSsid = ""
            query = ""
            selectedIndex = 0
            statusText = ""
            statusError = false
            searchInput.text = ""
            passwordInput.text = ""
            scanning = true
            scanProc.running = true
            searchInput.forceActiveFocus()
        }
    }

    function rescan() {
        if (!rescanProc.running) {
            scanning = true
            statusText = "SCANNING..."
            statusError = false
            rescanProc.running = true
        }
    }

    function activateItem(item) {
        if (!item) return
        if (item.isDisconnect) {
            statusText = "DISCONNECTING..."
            statusError = false
            disconnectProc.running = true
            return
        }
        targetSsid = item.ssid
        pendingSsid.value = item.ssid
        checkSavedProc.running = true
    }

    function submitPassword() {
        const pwd = passwordInput.text
        passwordMode = false
        statusText = "CONNECTING TO " + targetSsid + "..."
        statusError = false
        connectNewProc.command = [
            "sh", "-c",
            pwd.length === 0
                ? "nmcli device wifi connect \"$1\""
                : "nmcli device wifi connect \"$1\" password \"$2\"",
            "--",
            targetSsid,
            pwd
        ]
        connectNewProc.running = true
    }

    QtObject {
        id: pendingSsid
        property string value: ""
    }

    IpcHandler {
        target: "wifi"
        function toggle(): void { root.toggle() }
        function open(): void {
            if (!root.open) root.toggle()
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
                id: wifiColumn
                anchors.centerIn: parent
                anchors.verticalCenterOffset: root.open ? 0 : 12
                scale: root.open ? 1.0 : 0.97
                spacing: 8
                width: 580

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
                    width: wifiColumn.width
                    height: 38

                    Shape {
                        anchors.fill: parent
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
                            text: "󰖩"
                            color: root.accent
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 13
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            text: "WI-FI // NETWORKS"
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
                        width: 140
                        height: 2
                        color: root.accent
                    }
                }

                Item {
                    id: mainPanel
                    width: wifiColumn.width
                    height: 440

                    Shape {
                        anchors.fill: parent
                        ShapePath {
                            fillColor: root.bg
                            strokeColor: root.accent
                            strokeWidth: 2
                            startX: root.skew; startY: 0
                            PathLine { x: mainPanel.width - root.skew; y: 0 }
                            PathLine { x: mainPanel.width; y: root.skew }
                            PathLine { x: mainPanel.width; y: mainPanel.height - root.skew }
                            PathLine { x: mainPanel.width - root.skew; y: mainPanel.height }
                            PathLine { x: root.skew; y: mainPanel.height }
                            PathLine { x: 0; y: mainPanel.height - root.skew }
                            PathLine { x: 0; y: root.skew }
                            PathLine { x: root.skew; y: 0 }
                        }
                        ShapePath {
                            fillColor: "transparent"
                            strokeColor: "#3300e5ff"
                            strokeWidth: 1
                            startX: root.skew + 6; startY: 6
                            PathLine { x: mainPanel.width - root.skew - 6; y: 6 }
                            PathLine { x: mainPanel.width - 6; y: root.skew + 6 }
                            PathLine { x: mainPanel.width - 6; y: mainPanel.height - root.skew - 6 }
                            PathLine { x: mainPanel.width - root.skew - 6; y: mainPanel.height - 6 }
                            PathLine { x: root.skew + 6; y: mainPanel.height - 6 }
                            PathLine { x: 6; y: mainPanel.height - root.skew - 6 }
                            PathLine { x: 6; y: root.skew + 6 }
                            PathLine { x: root.skew + 6; y: 6 }
                        }
                        ShapePath {
                            fillColor: root.accent
                            strokeColor: "transparent"
                            startX: 0; startY: 90
                            PathLine { x: 4; y: 94 }
                            PathLine { x: 4; y: 176 }
                            PathLine { x: 0; y: 180 }
                            PathLine { x: 0; y: 90 }
                        }
                        ShapePath {
                            fillColor: root.accent
                            strokeColor: "transparent"
                            startX: mainPanel.width; startY: 90
                            PathLine { x: mainPanel.width - 4; y: 94 }
                            PathLine { x: mainPanel.width - 4; y: 176 }
                            PathLine { x: mainPanel.width; y: 180 }
                            PathLine { x: mainPanel.width; y: 90 }
                        }
                    }

                    Column {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 5
                        opacity: 0.04
                        clip: true
                        Repeater {
                            model: 70
                            Rectangle {
                                width: parent.width
                                height: 1
                                color: root.accent
                            }
                        }
                    }

                    Item {
                        id: headerRow
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.leftMargin: 28
                        anchors.rightMargin: 28
                        anchors.topMargin: 20
                        height: 24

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
                                text: root.passwordMode ? ("PASSWORD // " + root.targetSsid) : "AVAILABLE SSIDS"
                                color: root.accent
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                                font.bold: true
                                font.letterSpacing: 1.5
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        Item {
                            id: scanBtn
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            width: 82
                            height: 24

                            Shape {
                                width: scanBtn.width
                                height: scanBtn.height
                                ShapePath {
                                    fillColor: scanArea.containsMouse ? "#3800e5ff" : root.bgSlot
                                    strokeColor: root.accent
                                    strokeWidth: 1.2
                                    startX: root.smallSkew; startY: 0
                                    PathLine { x: scanBtn.width; y: 0 }
                                    PathLine { x: scanBtn.width; y: scanBtn.height - root.smallSkew }
                                    PathLine { x: scanBtn.width - root.smallSkew; y: scanBtn.height }
                                    PathLine { x: 0; y: scanBtn.height }
                                    PathLine { x: 0; y: root.smallSkew }
                                    PathLine { x: root.smallSkew; y: 0 }
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: root.scanning ? "BUSY" : "RESCAN"
                                color: "#e6fbff"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 9
                                font.bold: true
                                font.letterSpacing: 1.2
                            }

                            MouseArea {
                                id: scanArea
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: root.rescan()
                            }
                        }
                    }

                    Item {
                        id: inputBox
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: headerRow.bottom
                        anchors.leftMargin: 26
                        anchors.rightMargin: 26
                        anchors.topMargin: 14
                        height: 40

                        Shape {
                            width: inputBox.width
                            height: inputBox.height
                            ShapePath {
                                fillColor: root.bgSlot
                                strokeColor: root.passwordMode ? root.accent : "#8800e5ff"
                                strokeWidth: 1.2
                                startX: root.smallSkew; startY: 0
                                PathLine { x: inputBox.width; y: 0 }
                                PathLine { x: inputBox.width; y: inputBox.height - root.smallSkew }
                                PathLine { x: inputBox.width - root.smallSkew; y: inputBox.height }
                                PathLine { x: 0; y: inputBox.height }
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
                                text: root.passwordMode ? "󰌆" : "❯"
                                color: root.accent
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 13
                                font.bold: true
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            TextInput {
                                id: searchInput
                                visible: !root.passwordMode
                                width: parent.width - 28
                                anchors.verticalCenter: parent.verticalCenter
                                color: "#e6fbff"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 13
                                clip: true

                                onTextChanged: {
                                    root.query = text
                                    root.selectedIndex = 0
                                }

                                Keys.onEscapePressed: root.open = false
                                Keys.onReturnPressed: root.activateItem(root.filteredItems[root.selectedIndex])
                                Keys.onEnterPressed: root.activateItem(root.filteredItems[root.selectedIndex])
                                Keys.onDownPressed: {
                                    const len = root.filteredItems.length
                                    if (len > 0) root.selectedIndex = (root.selectedIndex + 1) % len
                                }
                                Keys.onUpPressed: {
                                    const len = root.filteredItems.length
                                    if (len > 0) root.selectedIndex = (root.selectedIndex - 1 + len) % len
                                }
                            }

                            TextInput {
                                id: passwordInput
                                visible: root.passwordMode
                                width: parent.width - 28
                                anchors.verticalCenter: parent.verticalCenter
                                color: "#e6fbff"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 13
                                echoMode: TextInput.Password
                                clip: true

                                Keys.onEscapePressed: {
                                    root.passwordMode = false
                                    passwordInput.text = ""
                                    searchInput.forceActiveFocus()
                                }
                                Keys.onReturnPressed: root.submitPassword()
                                Keys.onEnterPressed: root.submitPassword()
                            }
                        }

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 34
                            anchors.verticalCenter: parent.verticalCenter
                            visible: (!root.passwordMode && searchInput.text.length === 0) || (root.passwordMode && passwordInput.text.length === 0)
                            text: root.passwordMode ? "Enter Wi-Fi password (empty for open)..." : "Filter SSID..."
                            color: root.dimText
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 12
                        }
                    }

                    ListView {
                        id: listView
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: inputBox.bottom
                        anchors.bottom: parent.bottom
                        anchors.leftMargin: 26
                        anchors.rightMargin: 26
                        anchors.topMargin: 16
                        anchors.bottomMargin: 26
                        spacing: 8
                        clip: true

                        model: root.filteredItems
                        currentIndex: root.selectedIndex

                        delegate: Item {
                            id: netItem
                            required property var modelData
                            required property int index
                            readonly property bool isSelected: index === root.selectedIndex
                            readonly property color itemBorderColor: modelData.isDisconnect
                                ? (isSelected ? root.critical : "#66ff2a6d")
                                : (isSelected ? root.accent : "#3a00e5ff")

                            width: listView.width
                            height: 38

                            Shape {
                                width: netItem.width
                                height: netItem.height
                                ShapePath {
                                    fillColor: netItem.isSelected ? "#3800e5ff" : root.bgSlot
                                    strokeColor: netItem.itemBorderColor
                                    strokeWidth: netItem.isSelected ? 1.8 : 1
                                    startX: root.smallSkew; startY: 0
                                    PathLine { x: netItem.width; y: 0 }
                                    PathLine { x: netItem.width; y: netItem.height - root.smallSkew }
                                    PathLine { x: netItem.width - root.smallSkew; y: netItem.height }
                                    PathLine { x: 0; y: netItem.height }
                                    PathLine { x: 0; y: root.smallSkew }
                                    PathLine { x: root.smallSkew; y: 0 }
                                }
                            }

                            Shape {
                                width: netItem.width
                                height: netItem.height
                                visible: netItem.isSelected || netItem.modelData.isDisconnect
                                ShapePath {
                                    fillColor: netItem.modelData.isDisconnect ? root.critical : root.accent
                                    strokeColor: "transparent"
                                    startX: 0; startY: root.smallSkew
                                    PathLine { x: 4; y: root.smallSkew }
                                    PathLine { x: 4; y: netItem.height }
                                    PathLine { x: 0; y: netItem.height }
                                    PathLine { x: 0; y: root.smallSkew }
                                }
                            }

                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: 16
                                anchors.rightMargin: 16
                                spacing: 10

                                Text {
                                    text: netItem.modelData.isDisconnect ? "󰖪" : "󰤨"
                                    color: netItem.modelData.isDisconnect ? root.critical : root.accent
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 13
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Text {
                                    text: netItem.modelData.ssid
                                    color: netItem.isSelected ? "#e6fbff" : (netItem.modelData.isDisconnect ? root.critical : root.blueText)
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 12
                                    font.bold: netItem.isSelected || netItem.modelData.isDisconnect
                                    anchors.verticalCenter: parent.verticalCenter
                                    elide: Text.ElideRight
                                    width: parent.width - 36
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                onEntered: root.selectedIndex = index
                                onClicked: {
                                    root.selectedIndex = index
                                    root.activateItem(modelData)
                                }
                            }
                        }
                    }
                }

                Item {
                    id: bottomBar
                    width: wifiColumn.width
                    height: 36

                    Shape {
                        anchors.fill: parent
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
                        text: root.statusText.length > 0
                            ? root.statusText
                            : (root.passwordMode ? "[ENTER: CONNECT  |  ESC: BACK]" : "[ENTER: SELECT  |  ESC: EXIT]")
                        color: root.statusError ? root.critical : "#e6fbff"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 10
                        font.bold: true
                        font.letterSpacing: 1.2
                    }
                }
            }
        }
    }

    Process {
        id: scanProc
        property var lines: []
        command: [
            "sh", "-c",
            "if [ \"$(nmcli radio wifi)\" = \"disabled\" ]; then nmcli radio wifi on; sleep 0.5; fi; nmcli -t -f SSID device wifi list --rescan no | grep -v '^$' | sort -u"
        ]
        onStarted: lines = []
        stdout: SplitParser {
            onRead: (line) => {
                const s = line.trim()
                if (s.length > 0 && !scanProc.lines.includes(s)) {
                    scanProc.lines.push(s)
                }
            }
        }
        onExited: () => {
            root.networks = scanProc.lines.slice()
            root.scanning = false
        }
    }

    Process {
        id: rescanProc
        property var lines: []
        command: [
            "sh", "-c",
            "nmcli device wifi rescan 2>/dev/null; nmcli -t -f SSID device wifi list --rescan no | grep -v '^$' | sort -u"
        ]
        onStarted: lines = []
        stdout: SplitParser {
            onRead: (line) => {
                const s = line.trim()
                if (s.length > 0 && !rescanProc.lines.includes(s)) {
                    rescanProc.lines.push(s)
                }
            }
        }
        onExited: () => {
            root.networks = rescanProc.lines.slice()
            root.scanning = false
            root.statusText = ""
        }
    }

    Process {
        id: disconnectProc
        command: [
            "sh", "-c",
            "dev=$(nmcli -t -f DEVICE,TYPE,STATE dev | grep ':wifi:connected' | cut -d: -f1); [ -n \"$dev\" ] && nmcli device disconnect \"$dev\""
        ]
        onExited: (code) => {
            root.statusError = code !== 0
            root.statusText = code === 0 ? "DISCONNECTED" : "DISCONNECT FAILED"
            Quickshell.execDetached(["notify-send", "Wi-Fi", code === 0 ? "Disconnected" : "Disconnect failed"])
        }
    }

    Process {
        id: checkSavedProc
        command: ["sh", "-c", "nmcli -g NAME connection show | grep -Fxq \"$1\"", "--", pendingSsid.value]
        onExited: (code) => {
            if (code === 0) {
                root.statusText = "CONNECTING TO " + root.targetSsid + "..."
                root.statusError = false
                connectSavedProc.command = ["nmcli", "connection", "up", "id", root.targetSsid]
                connectSavedProc.running = true
            } else {
                root.passwordMode = true
                passwordInput.text = ""
                passwordInput.forceActiveFocus()
            }
        }
    }

    Process {
        id: connectSavedProc
        onExited: (code) => {
            root.statusError = code !== 0
            root.statusText = code === 0 ? "CONNECTED: " + root.targetSsid : "FAILED TO CONNECT"
            Quickshell.execDetached(["notify-send", "Wi-Fi", code === 0 ? ("Connected to " + root.targetSsid) : "Failed to connect"])
            if (code === 0) root.open = false
        }
    }

    Process {
        id: connectNewProc
        onExited: (code) => {
            root.statusError = code !== 0
            root.statusText = code === 0 ? "CONNECTED: " + root.targetSsid : "CONNECTION FAILED"
            Quickshell.execDetached(["notify-send", "Wi-Fi", code === 0 ? ("Connected to " + root.targetSsid) : "Connection failed"])
            if (code === 0) root.open = false
        }
    }
}

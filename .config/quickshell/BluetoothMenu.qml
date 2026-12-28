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
    property var devices: []
    property bool scanning: false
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

    readonly property var filteredDevices: {
        const q = query.trim().toLowerCase()
        const out = []
        if (q.length === 0 || "disconnect".includes(q)) {
            out.push({ name: "[ Disconnect ]", mac: "", connected: false, isDisconnect: true })
        }
        for (let i = 0; i < devices.length; i++) {
            const dev = devices[i]
            if (!dev) continue
            const hay = (dev.name + " " + dev.mac).toLowerCase()
            if (q.length === 0 || hay.includes(q)) {
                out.push({
                    name: dev.name,
                    mac: dev.mac,
                    connected: dev.connected,
                    isDisconnect: false
                })
            }
        }
        return out
    }

    onSelectedIndexChanged: {
        if (open && listView.count > 0) {
            listView.positionViewAtIndex(selectedIndex, ListView.Contain)
        }
    }

    function toggle() {
        open = !open
        if (open) {
            query = ""
            selectedIndex = 0
            statusText = ""
            statusError = false
            searchInput.text = ""
            scanning = true
            initProc.running = true
            searchInput.forceActiveFocus()
        }
    }

    function rescan() {
        if (!scanProc.running) {
            scanning = true
            statusText = "SCANNING..."
            statusError = false
            scanProc.running = true
        }
    }

    function toggleDevice(dev) {
        if (!dev) return
        if (dev.isDisconnect) {
            statusText = "DISCONNECTING ALL..."
            statusError = false
            disconnectAllProc.running = true
            return
        }
        if (!dev.mac) return
        targetDev.name = dev.name
        targetDev.mac = dev.mac
        statusText = dev.connected ? ("DISCONNECTING " + dev.name + "...") : ("CONNECTING " + dev.name + "...")
        statusError = false
        toggleDevProc.running = true
    }

    QtObject {
        id: targetDev
        property string name: ""
        property string mac: ""
    }

    IpcHandler {
        target: "bluetooth"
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
                id: btColumn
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
                    width: btColumn.width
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
                            text: "󰂯"
                            color: root.accent
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 13
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            text: "BLUETOOTH // DEVICES"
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
                    width: btColumn.width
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
                                text: "PAIRED & DETECTED"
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
                                text: root.scanning ? "BUSY" : "SCAN"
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
                                strokeColor: "#8800e5ff"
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

                                onTextChanged: {
                                    root.query = text
                                    root.selectedIndex = 0
                                }

                                Keys.onEscapePressed: root.open = false
                                Keys.onReturnPressed: root.toggleDevice(root.filteredDevices[root.selectedIndex])
                                Keys.onEnterPressed: root.toggleDevice(root.filteredDevices[root.selectedIndex])
                                Keys.onDownPressed: {
                                    const len = root.filteredDevices.length
                                    if (len > 0) root.selectedIndex = (root.selectedIndex + 1) % len
                                }
                                Keys.onUpPressed: {
                                    const len = root.filteredDevices.length
                                    if (len > 0) root.selectedIndex = (root.selectedIndex - 1 + len) % len
                                }
                            }
                        }

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 34
                            anchors.verticalCenter: parent.verticalCenter
                            visible: searchInput.text.length === 0
                            text: "Filter device or MAC..."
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

                        model: root.filteredDevices
                        currentIndex: root.selectedIndex

                        delegate: Item {
                            id: devItem
                            required property var modelData
                            required property int index
                            readonly property bool isSelected: index === root.selectedIndex
                            readonly property color itemBorderColor: modelData.isDisconnect
                                ? (isSelected ? root.critical : "#66ff2a6d")
                                : (modelData.connected || isSelected ? root.accent : "#3a00e5ff")

                            width: listView.width
                            height: 40

                            Shape {
                                width: devItem.width
                                height: devItem.height
                                ShapePath {
                                    fillColor: devItem.isSelected ? "#3800e5ff" : root.bgSlot
                                    strokeColor: devItem.itemBorderColor
                                    strokeWidth: (devItem.isSelected || devItem.modelData.connected) ? 1.8 : 1
                                    startX: root.smallSkew; startY: 0
                                    PathLine { x: devItem.width; y: 0 }
                                    PathLine { x: devItem.width; y: devItem.height - root.smallSkew }
                                    PathLine { x: devItem.width - root.smallSkew; y: devItem.height }
                                    PathLine { x: 0; y: devItem.height }
                                    PathLine { x: 0; y: root.smallSkew }
                                    PathLine { x: root.smallSkew; y: 0 }
                                }
                            }

                            Shape {
                                width: devItem.width
                                height: devItem.height
                                ShapePath {
                                    fillColor: devItem.modelData.isDisconnect ? root.critical : root.accent
                                    strokeColor: "transparent"
                                    startX: 0; startY: root.smallSkew
                                    PathLine { x: 4; y: root.smallSkew }
                                    PathLine { x: 4; y: devItem.height }
                                    PathLine { x: 0; y: devItem.height }
                                    PathLine { x: 0; y: root.smallSkew }
                                }
                            }

                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: 16
                                anchors.rightMargin: 16
                                spacing: 10

                                Text {
                                    text: devItem.modelData.isDisconnect ? "󰂲" : (devItem.modelData.connected ? "󰂱" : "󰂯")
                                    color: devItem.modelData.isDisconnect ? root.critical : root.accent
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 13
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Text {
                                    text: devItem.modelData.isDisconnect
                                        ? devItem.modelData.name
                                        : (devItem.modelData.name + " -> " + devItem.modelData.mac)
                                    color: devItem.isSelected ? "#e6fbff" : (devItem.modelData.isDisconnect ? root.critical : root.blueText)
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 12
                                    font.bold: devItem.isSelected || devItem.modelData.connected || devItem.modelData.isDisconnect
                                    anchors.verticalCenter: parent.verticalCenter
                                    elide: Text.ElideRight
                                    width: parent.width - 110
                                }

                                Text {
                                    visible: !devItem.modelData.isDisconnect
                                    text: devItem.modelData.connected ? "ON" : "OFF"
                                    color: devItem.modelData.connected ? root.accent : root.dimText
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 10
                                    font.bold: true
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                onEntered: root.selectedIndex = index
                                onClicked: {
                                    root.selectedIndex = index
                                    root.toggleDevice(modelData)
                                }
                            }
                        }
                    }
                }

                Item {
                    id: bottomBar
                    width: btColumn.width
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
                            : "[ENTER: CONNECT/DISCONNECT  |  ESC: EXIT]"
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
        id: initProc
        property var lines: []
        command: [
            "bash", "-c",
            "bt_state=$(bluetoothctl show | grep -oP 'Powered:\\s*\\K\\w+'); if [ \"$bt_state\" = \"no\" ]; then bluetoothctl power on >/dev/null; sleep 1; fi; while IFS= read -r line; do mac=$(printf '%s' \"$line\" | awk '{print $2}'); name=$(printf '%s' \"$line\" | awk '{$1=\"\"; $2=\"\"; sub(/^[[:space:]]+/, \"\"); print}'); conn=0; bluetoothctl info \"$mac\" 2>/dev/null | grep -q 'Connected: yes' && conn=1; printf '%s\\t%s\\t%s\\n' \"$name\" \"$mac\" \"$conn\"; done < <(bluetoothctl devices)"
        ]
        onStarted: lines = []
        stdout: SplitParser {
            onRead: (line) => {
                const parts = line.trim().split("\t")
                if (parts.length >= 2 && parts[1].length > 0) {
                    initProc.lines.push({
                        name: parts[0] || "Unknown",
                        mac: parts[1],
                        connected: parts[2] === "1"
                    })
                }
            }
        }
        onExited: () => {
            root.devices = initProc.lines.slice()
            root.scanning = false
        }
    }

    Process {
        id: scanProc
        property var lines: []
        command: [
            "bash", "-c",
            "timeout 3 bluetoothctl scan on >/dev/null 2>&1; while IFS= read -r line; do mac=$(printf '%s' \"$line\" | awk '{print $2}'); name=$(printf '%s' \"$line\" | awk '{$1=\"\"; $2=\"\"; sub(/^[[:space:]]+/, \"\"); print}'); conn=0; bluetoothctl info \"$mac\" 2>/dev/null | grep -q 'Connected: yes' && conn=1; printf '%s\\t%s\\t%s\\n' \"$name\" \"$mac\" \"$conn\"; done < <(bluetoothctl devices)"
        ]
        onStarted: lines = []
        stdout: SplitParser {
            onRead: (line) => {
                const parts = line.trim().split("\t")
                if (parts.length >= 2 && parts[1].length > 0) {
                    scanProc.lines.push({
                        name: parts[0] || "Unknown",
                        mac: parts[1],
                        connected: parts[2] === "1"
                    })
                }
            }
        }
        onExited: () => {
            root.devices = scanProc.lines.slice()
            root.scanning = false
            root.statusText = ""
        }
    }

    Process {
        id: disconnectAllProc
        command: [
            "bash", "-c",
            "bluetoothctl devices Connected | awk '{print $2}' | xargs -r -n1 bluetoothctl disconnect"
        ]
        onExited: (code) => {
            root.statusError = code !== 0
            root.statusText = code === 0 ? "DISCONNECTED ALL" : "DISCONNECT FAILED"
            Quickshell.execDetached(["notify-send", "Bluetooth", code === 0 ? "Disconnected" : "Disconnect failed"])
            initProc.running = true
        }
    }

    Process {
        id: toggleDevProc
        command: [
            "bash", "-c",
            "if bluetoothctl info \"$1\" | grep -q 'Connected: yes'; then bluetoothctl disconnect \"$1\"; else bluetoothctl connect \"$1\"; fi",
            "--",
            targetDev.mac
        ]
        onExited: (code) => {
            root.statusError = code !== 0
            root.statusText = code === 0 ? ("UPDATED: " + targetDev.name) : ("FAILED: " + targetDev.name)
            initProc.running = true
        }
    }
}

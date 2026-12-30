import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications

Item {
    id: root

    readonly property int maxVisible: 3

    NotificationServer {
        id: notifServer
        keepOnReload: false
        bodySupported: true
        bodyMarkupSupported: true
        imageSupported: true
        actionsSupported: true

        onNotification: (notif) => {
            notif.tracked = true

            const list = notifServer.trackedNotifications.values
            if (list.length > root.maxVisible) {
                list[0].expire()
            }
        }
    }

    PanelWindow {
        id: win
        visible: notifServer.trackedNotifications.values.length > 0

        anchors {
            top: true
            right: true
        }
        margins {
            top: 46
            right: 16
        }

        implicitWidth: 320
        implicitHeight: Math.min(320, notifColumn.implicitHeight)
        color: "transparent"

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        mask: Region {
            item: notifColumn
        }

        Column {
            id: notifColumn
            width: parent.width
            spacing: 8

            Repeater {
                model: {
                    const arr = notifServer.trackedNotifications.values
                    return arr.slice(Math.max(0, arr.length - root.maxVisible))
                }

                delegate: Item {
                    id: card
                    required property var modelData
                    readonly property real skew: 22
                    readonly property bool isCritical: modelData.urgency === NotificationUrgency.Critical
                    readonly property color accent: isCritical ? "#ff2a6d" : "#00e5ff"
                    readonly property color bg: isCritical ? "#e6240c18" : "#e6071426"

                    readonly property string iconSource: {
                        if (modelData.image && modelData.image.length > 0)
                            return modelData.image
                        if (modelData.appIcon && modelData.appIcon.length > 0)
                            return "image://icon/" + modelData.appIcon
                        return ""
                    }

                    width: win.width
                    height: Math.max(76, textCol.implicitHeight + 22)

                    Timer {
                        interval: (card.modelData.expireTimeout && card.modelData.expireTimeout > 0)
                            ? Math.min(2500, card.modelData.expireTimeout * 500)
                            : 2500
                        running: true
                        repeat: false
                        onTriggered: card.modelData.expire()
                    }

                    Behavior on opacity {
                        OpacityAnimator {
                            duration: 260
                            easing.type: Easing.InCubic
                        }
                    }

                    ListView.onRemove: SequentialAnimation {
                        PropertyAction { target: card; property: "ListView.delayRemove"; value: true }
                        ParallelAnimation {
                            OpacityAnimator { target: card; to: 0; duration: 240; easing.type: Easing.InCubic }
                            NumberAnimation { target: card; property: "x"; to: 36; duration: 240; easing.type: Easing.InCubic }
                        }
                        PropertyAction { target: card; property: "ListView.delayRemove"; value: false }
                    }

                    Shape {
                        anchors.fill: parent
                        ShapePath {
                            fillColor: card.bg
                            strokeColor: card.accent
                            strokeWidth: 2

                            startX: 0; startY: 0
                            PathLine { x: card.width; y: 0 }
                            PathLine { x: card.width; y: card.height }
                            PathLine { x: card.skew; y: card.height }
                            PathLine { x: 0; y: 0 }
                        }
                    }

                    Item {
                        anchors.fill: parent

                        Repeater {
                            model: Math.ceil(card.height / 4)
                            Rectangle {
                                y: index * 4
                                x: (y / card.height) * card.skew + 1
                                width: Math.max(0, card.width - x - 1)
                                height: 1
                                color: card.accent
                                opacity: 0.06
                            }
                        }

                        Item {
                            id: sweepContainer
                            width: card.width
                            height: 18
                            y: -height

                            NumberAnimation on y {
                                from: -sweepContainer.height
                                to: card.height + sweepContainer.height
                                duration: 2400
                                loops: Animation.Infinite
                                running: true
                            }

                            Repeater {
                                model: 9
                                Rectangle {
                                    property real globalY: sweepContainer.y + index * 2
                                    y: index * 2
                                    x: Math.max(0, (globalY / card.height) * card.skew + 1)
                                    width: (globalY >= 0 && globalY <= card.height)
                                        ? Math.max(0, card.width - x - 1)
                                        : 0
                                    height: 2
                                    color: card.accent
                                    opacity: Math.sin((index / 8.0) * Math.PI) * 0.15
                                }
                            }
                        }
                    }

                    Rectangle {
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: 3
                        color: card.accent
                    }
                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        width: 72
                        height: 2
                        color: card.accent
                    }

                    Rectangle {
                        id: iconBox
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        width: 44
                        height: 44
                        color: "#99040b16"
                        border.color: card.accent
                        border.width: 1
                        clip: true

                        Image {
                            id: notifIcon
                            anchors.fill: parent
                            anchors.margins: 2
                            source: card.iconSource
                            fillMode: Image.PreserveAspectCrop
                            smooth: true
                            visible: status === Image.Ready
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: !notifIcon.visible
                            text: card.isCritical ? "!" : "◈"
                            color: card.accent
                            font.family: "JetBrains Mono Nerd Font"
                            font.pixelSize: 20
                            font.bold: true
                        }
                    }

                    Column {
                        id: textCol
                        anchors.left: parent.left
                        anchors.leftMargin: 26
                        anchors.right: iconBox.left
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2

                        Text {
                            text: "// " + (card.modelData.appName || "СИСТЕМА").toUpperCase()
                            color: card.isCritical ? "#ff6b8b" : "#00e5ff"
                            font.family: "JetBrains Mono Nerd Font"
                            font.pixelSize: 10
                            font.bold: true
                            font.letterSpacing: 1.2
                            elide: Text.ElideRight
                            width: parent.width
                        }
                        Text {
                            text: card.modelData.summary || ""
                            color: "#e6fbff"
                            font.family: "JetBrains Mono Nerd Font"
                            font.pixelSize: 12
                            font.bold: true
                            elide: Text.ElideRight
                            width: parent.width
                        }
                        Text {
                            visible: text.length > 0
                            text: card.modelData.body || ""
                            color: "#8eb9cf"
                            font.family: "JetBrains Mono Nerd Font"
                            font.pixelSize: 11
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                            width: parent.width
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: (mouse) => {
                            if (mouse.button === Qt.LeftButton) {
                                card.modelData.dismiss()
                            } else if (mouse.button === Qt.RightButton) {
                                const all = notifServer.trackedNotifications.values.slice()
                                for (const n of all) n.dismiss()
                            }
                        }
                    }
                }
            }
        }
    }
}

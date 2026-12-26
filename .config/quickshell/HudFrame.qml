import QtQuick
import QtQuick.Shapes

Item {
    id: frame

    property real notchW: 112
    property real cut: 14
    property color fillColor: "#d9071426"
    property color strokeColor: "#00e5ff"
    property color accentColor: "#22d3ee"

    Shape {
        anchors.fill: parent
        ShapePath {
            fillColor: frame.fillColor
            strokeColor: frame.strokeColor
            strokeWidth: 2
            startX: 0; startY: 16
            PathLine { x: 16; y: 0 }
            PathLine { x: frame.notchW; y: 0 }
            PathLine { x: frame.notchW + frame.cut; y: 10 }
            PathLine { x: frame.width - frame.cut; y: 10 }
            PathLine { x: frame.width; y: 10 + frame.cut }
            PathLine { x: frame.width; y: frame.height - frame.cut }
            PathLine { x: frame.width - frame.cut; y: frame.height }
            PathLine { x: frame.cut + 14; y: frame.height }
            PathLine { x: frame.cut; y: frame.height - 10 }
            PathLine { x: 0; y: frame.height - 10 }
            PathLine { x: 0; y: 16 }
        }
    }

    Shape {
        anchors.fill: parent
        anchors.margins: 5
        opacity: 0.45
        ShapePath {
            fillColor: "transparent"
            strokeColor: frame.accentColor
            strokeWidth: 1
            startX: 0; startY: 14
            PathLine { x: 14; y: 0 }
            PathLine { x: Math.max(24, frame.notchW - 8); y: 0 }
            PathLine { x: Math.max(36, frame.notchW + frame.cut - 8); y: 10 }
            PathLine { x: frame.width - frame.cut; y: 10 }
            PathLine { x: frame.width; y: 10 + frame.cut }
            PathLine { x: frame.width; y: frame.height - frame.cut }
            PathLine { x: frame.width - frame.cut; y: frame.height }
            PathLine { x: frame.cut + 12; y: frame.height }
            PathLine { x: frame.cut; y: frame.height - 10 }
            PathLine { x: 0; y: frame.height - 10 }
            PathLine { x: 0; y: 14 }
        }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.leftMargin: 18
        anchors.top: parent.top
        width: Math.max(24, frame.notchW - 22)
        height: 3
        color: frame.accentColor
    }

    Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: 18
        anchors.bottom: parent.bottom
        width: 44
        height: 2
        color: frame.accentColor
        opacity: 0.75
    }
}

import QtQuick

Item {
    id: root
    property var theme
    property string label: ""
    property real value: 0
    property color tint: theme ? theme.foreground : "#ffffff"

    implicitHeight: 34

    Text {
        anchors.left: parent.left
        anchors.top: parent.top
        text: root.label
        color: root.theme.muted
        font.family: root.theme.fontFamily
        font.pixelSize: 10
    }
    Text {
        anchors.right: parent.right
        anchors.top: parent.top
        text: Math.round(root.value * 100)
        color: root.theme.muted
        font.family: root.theme.fontFamily
        font.pixelSize: 10
    }
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 4
        radius: 2
        color: Qt.rgba(root.theme.foreground.r, root.theme.foreground.g, root.theme.foreground.b, 0.08)
        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, root.value))
            height: parent.height
            radius: 2
            color: Qt.rgba(root.tint.r, root.tint.g, root.tint.b, 0.85)
        }
    }
}

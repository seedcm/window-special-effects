import QtQuick

Item {
    id: root
    property var theme
    property string label: ""
    property string hint: ""
    property bool checked: false
    signal toggled(bool value)

    implicitHeight: hint.length > 0 ? 54 : 42

    Column {
        anchors.left: parent.left
        anchors.right: sw.left
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Text {
            text: root.label
            color: root.theme.foreground
            font.family: root.theme.fontFamily
            font.pixelSize: 13
        }
        Text {
            visible: root.hint.length > 0
            text: root.hint
            color: root.theme.muted
            font.family: root.theme.fontFamily
            font.pixelSize: 10
            wrapMode: Text.WordWrap
        }
    }

    Rectangle {
        id: sw
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 40
        height: 22
        radius: 11
        color: root.checked ? Qt.rgba(root.theme.foreground.r, root.theme.foreground.g, root.theme.foreground.b, 0.22)
            : Qt.rgba(root.theme.foreground.r, root.theme.foreground.g, root.theme.foreground.b, 0.05)
        border.width: 1
        border.color: root.checked ? Qt.rgba(root.theme.foreground.r, root.theme.foreground.g, root.theme.foreground.b, 0.45)
            : root.theme.border

        Rectangle {
            x: root.checked ? parent.width - width - 3 : 3
            anchors.verticalCenter: parent.verticalCenter
            width: 15
            height: 15
            radius: 8
            color: root.checked ? root.theme.foreground : root.theme.muted
            Behavior on x { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
}

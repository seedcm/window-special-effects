import QtQuick

Column {
    id: root
    property var theme
    property string title: ""
    property string hint: ""
    default property alias content: body.data
    spacing: 12

    Text {
        text: root.title
        color: root.theme.foreground
        font.family: root.theme.fontFamily
        font.pixelSize: 13
        font.letterSpacing: 0.4
    }
    Text {
        visible: root.hint.length > 0
        text: root.hint
        color: root.theme.muted
        font.family: root.theme.fontFamily
        font.pixelSize: 10
        wrapMode: Text.WordWrap
        width: root.width
        topPadding: -6
    }
    Rectangle {
        width: root.width
        height: 1
        color: root.theme.border
    }
    Column {
        id: body
        width: root.width
        spacing: 8
    }
}

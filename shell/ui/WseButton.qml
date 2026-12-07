import QtQuick

Rectangle {
    id: root
    property var theme
    property string text: ""
    property string glyph: ""
    property bool primary: false
    property bool quiet: false
    signal clicked()

    implicitHeight: 34
    implicitWidth: content.implicitWidth + 26
    radius: 9
    color: primary ? Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.12)
        : (mouse.containsMouse && !quiet ? theme.cardHover : "transparent")
    border.width: primary ? 1 : (quiet ? 0 : 1)
    border.color: primary ? Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.28)
        : theme.border

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 7
        Text {
            visible: root.glyph.length > 0
            text: root.glyph
            color: root.primary ? root.theme.foreground : root.theme.muted
            font.family: root.theme.fontFamily
            font.pixelSize: 13
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            text: root.text
            color: root.primary ? root.theme.foreground : root.theme.muted
            font.family: root.theme.fontFamily
            font.pixelSize: 12
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}

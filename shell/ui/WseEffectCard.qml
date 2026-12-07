import QtQuick

Rectangle {
    id: root
    property var theme
    property var effect: ({})
    property bool selected: false
    signal clicked()

    implicitHeight: 72
    radius: 12
    color: selected
        ? Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.075)
        : (mouse.containsMouse ? theme.cardHover : theme.card)
    border.width: 1
    border.color: selected
        ? Qt.rgba(theme.foreground.r, theme.foreground.g, theme.foreground.b, 0.38)
        : theme.border

    function glyphFor(id) {
        if (id === "fire") return "✹"
        if (id === "ripple") return "≈"
        if (id === "glow") return "✦"
        return "◆"
    }

    Rectangle {
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 34
        height: 34
        radius: 10
        color: Qt.rgba(Qt.color(root.effect.accent || "#ffffff").r,
                       Qt.color(root.effect.accent || "#ffffff").g,
                       Qt.color(root.effect.accent || "#ffffff").b, 0.14)
        border.width: 1
        border.color: Qt.rgba(Qt.color(root.effect.accent || "#ffffff").r,
                              Qt.color(root.effect.accent || "#ffffff").g,
                              Qt.color(root.effect.accent || "#ffffff").b, 0.32)
        Text {
            anchors.centerIn: parent
            text: root.glyphFor(root.effect.id || "")
            color: Qt.color(root.effect.accent || "#ffffff")
            font.family: root.theme.fontFamily
            font.pixelSize: 17
        }
    }

    Column {
        anchors.left: parent.left
        anchors.leftMargin: 58
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3
        Text {
            text: root.effect.name || root.effect.id || ""
            color: root.theme.foreground
            font.family: root.theme.fontFamily
            font.pixelSize: 12
        }
        Text {
            text: root.effect.description || ""
            color: root.theme.muted
            font.family: root.theme.fontFamily
            font.pixelSize: 9
            elide: Text.ElideRight
            width: parent.width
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

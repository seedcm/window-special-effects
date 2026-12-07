import QtQuick

Item {
    id: root
    property var theme
    property var options: []
    property string current: ""
    signal selected(string key)

    implicitHeight: flow.height

    Flow {
        id: flow
        width: parent.width
        spacing: 6
        Repeater {
            model: root.options
            delegate: Rectangle {
                required property var modelData
                width: 76
                height: 30
                radius: 8
                color: root.current === modelData.key
                    ? Qt.rgba(root.theme.foreground.r, root.theme.foreground.g, root.theme.foreground.b, 0.14)
                    : "transparent"
                border.width: 1
                border.color: root.current === modelData.key
                    ? Qt.rgba(root.theme.foreground.r, root.theme.foreground.g, root.theme.foreground.b, 0.40)
                    : root.theme.border
                Text {
                    anchors.centerIn: parent
                    text: modelData.label
                    color: root.current === modelData.key ? root.theme.foreground : root.theme.muted
                    font.family: root.theme.fontFamily
                    font.pixelSize: 11
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selected(modelData.key)
                }
            }
        }
    }
}

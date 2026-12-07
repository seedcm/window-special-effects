import QtQuick

Item {
    id: root
    property var theme
    property color value: "#f2f2f2"
    signal picked(color c)

    implicitHeight: 80

    readonly property var palette: [
        "#f2f2f2", "#8be7ff", "#7ef0c0", "#b69bff",
        "#ffd479", "#ff9c6b", "#ff7a9c", "#9aa8ff"
    ]

    function normalize(raw) {
        var s = String(raw || "").trim()
        if (s.charAt(0) === "#") s = s.substring(1)
        if (!/^[0-9a-fA-F]{6}$/.test(s)) return ""
        return "#" + s.toLowerCase()
    }

    Column {
        width: parent.width
        spacing: 10

        Row {
            spacing: 7
            Repeater {
                model: root.palette
                delegate: Rectangle {
                    required property string modelData
                    width: 30; height: 30; radius: 8
                    color: modelData
                    border.width: String(root.value).toLowerCase() === String(modelData).toLowerCase() ? 2 : 1
                    border.color: border.width > 1 ? root.theme.foreground : root.theme.border
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.picked(parent.color)
                    }
                }
            }
        }

        Row {
            spacing: 9
            Rectangle {
                width: 128; height: 34; radius: 8
                color: root.theme.card
                border.width: 1
                border.color: root.theme.border
                TextInput {
                    id: hex
                    anchors.fill: parent
                    anchors.leftMargin: 9
                    anchors.rightMargin: 9
                    verticalAlignment: TextInput.AlignVCenter
                    text: String(root.value).toUpperCase()
                    color: root.theme.foreground
                    selectionColor: root.theme.accent
                    selectedTextColor: root.theme.background
                    font.family: root.theme.fontFamily
                    font.pixelSize: 12
                    selectByMouse: true
                    onEditingFinished: {
                        var next = root.normalize(text)
                        if (next.length > 0) {
                            root.picked(next)
                            text = next.toUpperCase()
                        } else {
                            text = String(root.value).toUpperCase()
                        }
                    }
                }
            }
            Rectangle {
                width: 34; height: 34; radius: 8
                color: root.value
                border.width: 1
                border.color: root.theme.border
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "自定义 HEX"
                color: root.theme.muted
                font.family: root.theme.fontFamily
                font.pixelSize: 10
            }
        }
    }
}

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

    function applyHex() {
        var next = normalize(hex.text)
        if (next.length > 0) {
            root.picked(next)
            hex.text = next.toUpperCase()
        } else {
            hex.text = String(root.value).toUpperCase()
        }
    }

    function pickPreset(c) {
        hex.focus = false
        root.picked(c)
        hex.text = String(c).toUpperCase()
    }

    function randomize() {
        var c = String(Qt.hsla(Math.random(), 0.62, 0.58, 1))
        if (c.length > 7) c = c.substring(0, 7)
        root.pickPreset(c)
    }

    onValueChanged: if (hex && !hex.activeFocus) hex.text = String(value).toUpperCase()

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
                        onClicked: root.pickPreset(parent.color)
                    }
                }
            }
        }

        Row {
            spacing: 8
            Rectangle {
                width: 120; height: 34; radius: 8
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
                    onAccepted: root.applyHex()
                }
            }
            Rectangle {
                width: 46; height: 34; radius: 8
                color: root.theme.card
                border.width: 1
                border.color: root.theme.border
                Text {
                    anchors.centerIn: parent
                    text: "应用"
                    color: root.theme.foreground
                    font.family: root.theme.fontFamily
                    font.pixelSize: 11
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.applyHex()
                }
            }
            Rectangle {
                width: 46; height: 34; radius: 8
                color: root.theme.card
                border.width: 1
                border.color: root.theme.border
                Text {
                    anchors.centerIn: parent
                    text: "随机"
                    color: root.theme.foreground
                    font.family: root.theme.fontFamily
                    font.pixelSize: 11
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.randomize()
                }
            }
            Rectangle {
                width: 34; height: 34; radius: 8
                color: root.value
                border.width: 1
                border.color: root.theme.border
            }
        }
    }
}

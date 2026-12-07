import QtQuick

Item {
    id: root
    property var theme
    property string label: ""
    property real from: 0
    property real to: 1
    property real step: 0.01
    property int decimals: 2
    property string suffix: ""
    property real sourceValue: 0
    property real value: 0

    signal moved(real value)

    implicitHeight: 50
    onSourceValueChanged: if (!drag.pressed) value = sourceValue
    Component.onCompleted: value = sourceValue

    Text {
        anchors.left: parent.left
        anchors.top: parent.top
        text: root.label
        color: root.theme.muted
        font.family: root.theme.fontFamily
        font.pixelSize: 11
    }
    Text {
        anchors.right: parent.right
        anchors.top: parent.top
        text: Number(root.value).toFixed(root.decimals) + root.suffix
        color: root.theme.foreground
        font.family: root.theme.fontFamily
        font.pixelSize: 11
    }

    Rectangle {
        id: track
        anchors.left: parent.left
        anchors.right: parent.right
        y: 32
        height: 4
        radius: 2
        color: Qt.rgba(root.theme.foreground.r, root.theme.foreground.g, root.theme.foreground.b, 0.08)

        Rectangle {
            width: track.width * Math.max(0, Math.min(1, (root.value - root.from) / (root.to - root.from)))
            height: parent.height
            radius: 2
            color: Qt.rgba(root.theme.foreground.r, root.theme.foreground.g, root.theme.foreground.b, 0.55)
        }
    }

    Rectangle {
        id: handle
        x: Math.max(0, Math.min(track.width - width,
            track.width * Math.max(0, Math.min(1, (root.value - root.from) / (root.to - root.from))) - width / 2))
        y: track.y - (height - track.height) / 2
        width: 14
        height: 14
        radius: 7
        color: root.theme.foreground
        border.width: 3
        border.color: root.theme.panel
    }

    MouseArea {
        id: drag
        anchors.left: parent.left
        anchors.right: parent.right
        y: 24
        height: 20
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        function update(mx) {
            var ratio = Math.max(0, Math.min(1, (mx - track.x) / track.width))
            var raw = root.from + ratio * (root.to - root.from)
            var stepped = Math.round(raw / root.step) * root.step
            root.value = Math.max(root.from, Math.min(root.to, stepped))
            root.moved(root.value)
        }
        onPressed: function(mouse) { update(mouse.x) }
        onPositionChanged: function(mouse) { if (pressed) update(mouse.x) }
    }
}

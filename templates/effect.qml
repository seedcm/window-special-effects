import QtQuick

Item {
    id: root
    anchors.fill: parent

    // ---- host contract (do not rename) -------------------------------
    property real time: 0
    property vector2d windowPos: Qt.vector2d(0, 0)
    property vector2d windowSize: Qt.vector2d(1, 1)
    property real radius: 8
    property real thickness: 3
    property real brightness: 1
    property real clarity: 0.6
    property real density: 1
    property real effectOpacity: 1
    property vector4d edges: Qt.vector4d(1, 1, 1, 1)
    property color accent: "#ffffff"
    property bool breathing: true
    property real breathDepth: 0.35
    property real breathSpeed: 1.0
    property string motion: "cw"
    property real padding: 40
    property real seed: 0

    ShaderEffect {
        anchors.fill: parent
        blending: true
        fragmentShader: "shader.frag.qsb"

        property vector2d uSize: Qt.vector2d(width, height)
        property vector2d uWinPos: root.windowPos
        property vector2d uWinSize: root.windowSize
        property real uRadius: root.radius
        property real uThickness: root.thickness
        property real uBrightness: root.brightness
        property real uClarity: root.clarity
        property real uDensity: root.density
        property real uOpacity: root.effectOpacity
        property real uTime: root.time
        property real uBreathDepth: root.breathing ? root.breathDepth : 0.0
        property real uBreathSpeed: root.breathSpeed
        property real uMotion: root.motion === "ccw" ? 1.0
            : root.motion === "left" ? 2.0
            : root.motion === "right" ? 3.0
            : root.motion === "top" ? 4.0
            : root.motion === "bottom" ? 5.0 : 0.0
        property vector4d uEdges: root.edges
        property color uAccent: root.accent
        property real uPad: root.padding
        property real uSeed: root.seed
    }
}

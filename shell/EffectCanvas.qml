import QtQuick
import Quickshell

Item {
    id: canvas

    property string effectId: ""
    property string effectDir: ""
    property var meta: null
    property var reactive: null
    property real time: 0
    property real speed: 1
    property var winPos: Qt.vector2d(0, 0)
    property var winSize: Qt.vector2d(1, 1)
    property real radius: 8
    property real thickness: 3
    property real brightness: 1
    property real clarity: 0.65
    property real density: 1
    property real effectOpacity: 0.9
    property real padding: 40
    property vector4d edges: Qt.vector4d(1, 1, 1, 1)
    property color accent: "#ffffff"
    property real seed: 0
    property int generation: 0

    readonly property var effectItem: effectLoader.item
    readonly property color effectiveAccent: meta && meta.accent ? meta.accent : accent
    readonly property real level: reactive ? reactive.level : 0
    readonly property real bass: reactive ? reactive.bass : 0
    readonly property real mid: reactive ? reactive.mid : 0
    readonly property real treble: reactive ? reactive.treble : 0

    function sourceUrl() {
        if (!effectDir) return ""
        return "file://" + effectDir + "/effect.qml"
    }

    function reload() {
        var url = sourceUrl()
        effectLoader.source = ""
        Qt.callLater(function() { effectLoader.source = url })
    }

    onGenerationChanged: reload()
    onEffectDirChanged: {
        effectLoader.source = ""
        Qt.callLater(function() { effectLoader.source = canvas.sourceUrl() })
    }

    Loader {
        id: effectLoader
        anchors.fill: parent
        asynchronous: false
        source: canvas.sourceUrl()
        onStatusChanged: {
            if (status === Loader.Error) console.log("window-effects: effect failed: " + canvas.effectDir)
        }
    }

    Binding { target: effectLoader.item; property: "time"; value: canvas.time * canvas.speed; when: effectLoader.item !== null }
    Binding { target: effectLoader.item; property: "windowPos"; value: canvas.winPos; when: effectLoader.item !== null }
    Binding { target: effectLoader.item; property: "windowSize"; value: canvas.winSize; when: effectLoader.item !== null }
    Binding { target: effectLoader.item; property: "radius"; value: canvas.radius; when: effectLoader.item !== null }
    Binding { target: effectLoader.item; property: "thickness"; value: canvas.thickness; when: effectLoader.item !== null }
    Binding { target: effectLoader.item; property: "brightness"; value: canvas.brightness; when: effectLoader.item !== null }
    Binding { target: effectLoader.item; property: "clarity"; value: canvas.clarity; when: effectLoader.item !== null }
    Binding { target: effectLoader.item; property: "density"; value: canvas.density; when: effectLoader.item !== null }
    Binding { target: effectLoader.item; property: "effectOpacity"; value: canvas.effectOpacity; when: effectLoader.item !== null }
    Binding { target: effectLoader.item; property: "level"; value: canvas.level; when: effectLoader.item !== null }
    Binding { target: effectLoader.item; property: "bass"; value: canvas.bass; when: effectLoader.item !== null }
    Binding { target: effectLoader.item; property: "mid"; value: canvas.mid; when: effectLoader.item !== null }
    Binding { target: effectLoader.item; property: "treble"; value: canvas.treble; when: effectLoader.item !== null }
    Binding { target: effectLoader.item; property: "edges"; value: canvas.edges; when: effectLoader.item !== null }
    Binding { target: effectLoader.item; property: "accent"; value: canvas.effectiveAccent; when: effectLoader.item !== null }
    Binding { target: effectLoader.item; property: "padding"; value: canvas.padding; when: effectLoader.item !== null }
    Binding { target: effectLoader.item; property: "seed"; value: canvas.seed; when: effectLoader.item !== null }
}

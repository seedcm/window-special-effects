import QtQuick
import Quickshell
import Quickshell.Wayland

Item {
    id: overlay
    property var app

    readonly property var st: app.winState
    readonly property var scr: app.screenFor(st.monitor)
    readonly property real wx: (Number(st.x) || 0) - (scr ? scr.x : 0)
    readonly property real wy: (Number(st.y) || 0) - (scr ? scr.y : 0)
    readonly property real ww: Number(st.w) || 0
    readonly property real wh: Number(st.h) || 0
    readonly property real pad: app.padding

    readonly property real surfLeft: Math.max(0, wx - pad)
    readonly property real surfTop: Math.max(0, wy - pad)
    readonly property real surfRight: Math.min(scr ? scr.width : (wx + ww + pad), wx + ww + pad)
    readonly property real surfBottom: Math.min(scr ? scr.height : (wy + wh + pad), wy + wh + pad)
    readonly property real sw: Math.max(0, surfRight - surfLeft)
    readonly property real sh: Math.max(0, surfBottom - surfTop)
    readonly property real ox: wx - surfLeft
    readonly property real oy: wy - surfTop

    readonly property bool shown: app.effectsVisible && scr !== null && ww > 4 && wh > 4 && sw > 8 && sh > 8

    PanelWindow {
        id: window
        screen: overlay.scr
        visible: overlay.shown
        color: "transparent"
        anchors { top: true; left: true }
        margins { top: Math.round(overlay.surfTop); left: Math.round(overlay.surfLeft) }
        implicitWidth: Math.max(1, Math.round(overlay.sw))
        implicitHeight: Math.max(1, Math.round(overlay.sh))
        exclusiveZone: 0
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        WlrLayershell.namespace: "window-effects"
        mask: Region {}

        EffectCanvas {
            anchors.fill: parent
            effectId: overlay.app.effect
            effectDir: overlay.app.effectDir(overlay.app.effect)
            meta: overlay.app.findEffect(overlay.app.effect)
            reactive: overlay.app.reactiveState
            time: overlay.app.clock
            speed: overlay.app.speed
            winPos: Qt.vector2d(overlay.ox, overlay.oy)
            winSize: Qt.vector2d(overlay.ww, overlay.wh)
            radius: overlay.app.radius >= 0 ? overlay.app.radius : (Number(overlay.st.rounding) || 8)
            thickness: overlay.app.thickness
            brightness: overlay.app.brightness
            clarity: overlay.app.clarity
            density: overlay.app.density
            effectOpacity: overlay.app.effectOpacity
            padding: overlay.app.padding
            edges: overlay.app.edgeVector
            seed: overlay.app.effectSeed
            generation: overlay.app.effectReload
        }
    }
}

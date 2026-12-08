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
    // A thick border must never be clipped by its own layer surface.
    readonly property real pad: Math.max(app.padding, app.thickness * 2 + 8)

    // Hyprland reports reserved space (bar, dock) in logical pixels. Quickshell
    // positions top/left-anchored layer surfaces inside that available area, so
    // subtract the reserved top/left before handing margins to the compositor.
    readonly property var reserved: (st.reserved && st.reserved.length >= 4)
        ? st.reserved : [0, 0, 0, 0]
    readonly property real availLeft: Number(reserved[0]) || 0
    readonly property real availTop: Number(reserved[1]) || 0

    readonly property real surfLeft: Math.max(0, wx - pad)
    readonly property real surfTop: Math.max(0, wy - pad)
    readonly property real surfRight: Math.min(scr ? scr.width : (wx + ww + pad), wx + ww + pad)
    readonly property real surfBottom: Math.min(scr ? scr.height : (wy + wh + pad), wy + wh + pad)
    readonly property real marginLeft: Math.max(0, surfLeft - availLeft)
    readonly property real marginTop: Math.max(0, surfTop - availTop)
    readonly property real actualLeft: availLeft + marginLeft
    readonly property real actualTop: availTop + marginTop
    readonly property real sw: Math.max(0, surfRight - actualLeft)
    readonly property real sh: Math.max(0, surfBottom - actualTop)
    readonly property real ox: wx - actualLeft
    readonly property real oy: wy - actualTop

    readonly property bool shown: app.effectsVisible && scr !== null && ww > 4 && wh > 4 && sw > 8 && sh > 8

    PanelWindow {
        id: window
        screen: overlay.scr
        visible: overlay.shown && overlay.app.effectReveal > 0.01
        color: "transparent"
        anchors { top: true; left: true }
        margins { top: Math.round(overlay.marginTop); left: Math.round(overlay.marginLeft) }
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
            opacity: overlay.app.effectReveal
            effectId: overlay.app.effect
            effectDir: overlay.app.effectDir(overlay.app.effect)
            meta: overlay.app.findEffect(overlay.app.effect)
            time: overlay.app.clock
            speed: overlay.app.effectiveSpeed
            winPos: Qt.vector2d(overlay.ox, overlay.oy)
            winSize: Qt.vector2d(overlay.ww, overlay.wh)
            radius: overlay.st.rounding !== undefined && overlay.st.rounding !== null
                ? Number(overlay.st.rounding) : 6
            thickness: overlay.app.thickness
            brightness: overlay.app.effectiveBrightness
            clarity: overlay.app.clarity
            density: overlay.app.effectiveDensity
            effectOpacity: overlay.app.effectOpacity
            accent: overlay.app.activeColor
            breathing: overlay.app.breathing
            breathDepth: overlay.app.breathDepth
            breathSpeed: overlay.app.effectiveBreathSpeed
            motion: overlay.app.motion
            padding: overlay.pad
            edges: overlay.app.edgeVector
            seed: overlay.app.effectSeed
            generation: overlay.app.effectReload
        }
    }
}

import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: theme
    visible: false

    readonly property string fontFamily: "JetBrainsMono Nerd Font"
    property color background: "#050505"
    property color panel: "#0b0b0c"
    property color card: "#111113"
    property color cardHover: "#171719"
    property color border: "#242427"
    property color borderStrong: "#3a3a3e"
    property color foreground: "#f1f1f1"
    property color muted: "#8b8b90"
    property color dim: "#5c5c61"
    property color accent: "#d8d8d8"
    property color danger: "#ff6b6b"

    readonly property string stateHome: Quickshell.env("XDG_STATE_HOME")
        || ((Quickshell.env("HOME") || "") + "/.local/state")
    readonly property string colorsPath: stateHome + "/omarchy/current/theme/colors.toml"

    FileView {
        id: colorsFile
        path: theme.colorsPath
        watchChanges: true
        preload: true
        onFileChanged: reload()
        onLoaded: theme.applyColors(text())
    }

    function applyColors(raw) {
        var lines = String(raw || "").split("\n")
        var found = {}
        for (var i = 0; i < lines.length; i++) {
            var m = lines[i].match(/^\s*([a-zA-Z_]+)\s*=\s*"([^"]+)"/)
            if (m) found[m[1]] = m[2]
        }
        if (found.background) theme.background = found.background
        if (found.dark_background) theme.panel = found.dark_background
        if (found.lighter_background) theme.card = found.lighter_background
        if (found.foreground) theme.foreground = found.foreground
        if (found.muted) theme.muted = found.muted
        if (found.accent) theme.accent = found.accent
        if (found.dark_foreground) theme.dim = found.dark_foreground
        if (found.red) theme.danger = found.red
        theme.border = Qt.darker(theme.foreground, 7.5)
        theme.borderStrong = Qt.darker(theme.foreground, 4.2)
        theme.cardHover = Qt.lighter(theme.card, 1.35)
    }
}

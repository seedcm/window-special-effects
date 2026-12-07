import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: reactive
    visible: false

    property bool keyboardOn: true
    property bool micOn: false
    property bool playbackOn: false
    property real keyGain: 0.8
    property real audioGain: 1.0
    property real smoothing: 0.7
    property string helperPath: ""

    readonly property bool wantAudio: micOn || playbackOn
    property real keyLevel: 0
    property real micLevel: 0
    property real playLevel: 0
    property real bass: 0
    property real mid: 0
    property real treble: 0
    property real level: 0
    property bool audioReady: false
    property string audioError: ""

    property real micTarget: 0
    property real playTarget: 0
    property real bassTarget: 0
    property real midTarget: 0
    property real trebleTarget: 0

    function clamp01(v) { return Math.max(0, Math.min(1, v)) }

    function keyPulse() {
        if (!keyboardOn) return
        keyLevel = clamp01(keyLevel + 0.38 * keyGain)
    }

    function tick(dt) {
        keyLevel *= Math.exp(-dt * 3.2)
        if (keyLevel < 0.002) keyLevel = 0

        var attack = 1 - Math.exp(-dt / 0.045)
        var release = 1 - Math.exp(-dt / (0.10 + smoothing * 0.55))
        micLevel += ((micOn ? micTarget : 0) - micLevel) * (micTarget > micLevel ? attack : release)
        playLevel += ((playbackOn ? playTarget : 0) - playLevel) * (playTarget > playLevel ? attack : release)
        bass += ((micOn || playbackOn ? bassTarget : 0) - bass) * (bassTarget > bass ? attack : release)
        mid += ((micOn || playbackOn ? midTarget : 0) - mid) * (midTarget > mid ? attack : release)
        treble += ((micOn || playbackOn ? trebleTarget : 0) - treble) * (trebleTarget > treble ? attack : release)

        level = clamp01(Math.max(keyLevel, micLevel * audioGain, playLevel * audioGain))
    }

    function restartAudio() {
        audioProcess.running = false
        audioRestart.restart()
    }

    function onLine(line) {
        var s = String(line).trim()
        if (s.length === 0 || s.charAt(0) !== "{") return
        try {
            var o = JSON.parse(s)
            micTarget = Number(o.mic || 0)
            playTarget = Number(o.play || 0)
            bassTarget = Number(o.bass || 0)
            midTarget = Number(o.mid || 0)
            trebleTarget = Number(o.treble || 0)
            audioReady = true
            audioError = ""
        } catch (e) {
            audioError = String(e)
        }
    }

    onWantAudioChanged: restartAudio()
    Component.onCompleted: if (wantAudio) restartAudio()

    Timer {
        id: audioRestart
        interval: 1200
        repeat: false
        onTriggered: {
            if (!reactive.wantAudio || reactive.helperPath.length === 0) return
            if (!audioProcess.running) audioProcess.running = true
        }
    }

    Process {
        id: audioProcess
        command: {
            var cmd = [reactive.helperPath]
            if (reactive.micOn) cmd.push("--mic")
            if (reactive.playbackOn) cmd.push("--playback")
            cmd.push("--gain", "1.0")
            return cmd
        }
        running: false
        stdinEnabled: false
        stdout: SplitParser {
            onRead: function(line) { reactive.onLine(line) }
        }
        stderr: SplitParser {
            onRead: function(line) {
                var s = String(line).trim()
                if (s.length > 0) reactive.audioError = s
            }
        }
        onExited: {
            reactive.audioReady = false
            if (reactive.wantAudio) audioRestart.restart()
        }
    }
}

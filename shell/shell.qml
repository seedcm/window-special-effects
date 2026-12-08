import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

ShellRoot {
    id: root

    readonly property string home: Quickshell.env("HOME") || ""
    readonly property string configDir: Quickshell.env("WINDOW_EFFECTS_CONFIG_DIR")
        || ((Quickshell.env("XDG_CONFIG_HOME") || (home + "/.config")) + "/window-effects")
    readonly property string effectsDir: configDir + "/effects"
    readonly property string configPath: configDir + "/config.json"
    readonly property string runtimeDir: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"
    readonly property string statePath: runtimeDir + "/window-effects-state.json"
    readonly property string fpsStatePath: runtimeDir + "/system-fps-show/state.json"
    readonly property string metricsPath: (Quickshell.env("WINDOW_EFFECTS_HOME")
        || (home + "/.local/lib/window-effects")) + "/wse-metrics.py"

    property bool effectsEnabled: true
    property string effect: "glow"
    property string position: "border"
    property real brightness: 1.0
    property real clarity: 0.65
    property real density: 1.0
    property real effectOpacity: 0.9
    property string effectColor: "#f2f2f2"
    property bool randomColor: false
    property color animatedColor: "#f2f2f2"
    property bool systemTakeover: true
    property bool fpsFollow: true
    property int fpsTarget: 60
    property string dataMode: "focus"
    property var fpsInfo: ({ available: false, stateAvailable: false, value: 0,
                            frametime: 0, focusCpu: 0, focusCpuAvailable: false,
                            focusGpu: 0, focusGpuAvailable: false, focusMem: 0,
                            globalCpu: 0, globalCpuAvailable: false,
                            globalGpu: 0, globalGpuAvailable: false, globalMem: 0,
                            cpuTemp: 0, gpuTemp: 0, source: "", refresh: 0,
                            windowClass: "", generatedAt: 0 })
    readonly property color activeColor: randomColorActive ? animatedColor : effectColor
    property bool breathing: true
    property real breathDepth: 0.55
    property real breathSpeed: 1.0
    property real idleDelay: 2.2
    property string renderer: "gpu"
    property string motion: "cw"
    property bool adaptive: true
    property var metrics: ({ pid: 0, class: "", cores: 0, totalCores: 0,
                            coreRatio: 0, cpu: 0, cpuRatio: 0,
                            gpu: 0, gpuRatio: 0, gpuActive: false })
    property real smoothCoreRatio: 0
    property real smoothCpuRatio: 0
    property real smoothGpuRatio: 0
    property real smoothFpsRatio: 1.0
    property bool brightnessTakeover: false
    property real takeoverMin: 1.0
    property real thickness: 3.0
    property real speed: 1.0
    property int padding: 40
    property int fps: 30
    property bool fullscreen: false
    property bool idlePause: true

    property var winState: ({ active: false })
    property bool settingsOpen: false
    property real clock: 0
    property int effectReload: 0
    property bool configLoaded: false
    property bool suppressConfigRead: false
    property bool stateLoaded: false
    property var monitorReserved: ({})
    property real effectReveal: 0
    property bool recentlyActive: true

    readonly property var catalogEffect: catalog.find(effect)
    readonly property bool effectsVisible: effectsEnabled && winState.active === true && !settingsOpen
        && (fullscreen || !Number(winState.fullscreen || 0))
    readonly property bool idleBreathing: breathing && idlePause && effectsVisible && !recentlyActive
    readonly property bool adaptiveActive: systemTakeover && adaptive
    readonly property bool randomColorActive: systemTakeover && randomColor
    readonly property bool brightnessTakeoverActive: systemTakeover && brightnessTakeover
    readonly property bool systemMetricsActive: systemTakeover && (adaptive || brightnessTakeover)
    readonly property bool focusDataMode: dataMode === "focus"
    readonly property bool fpsFollowActive: systemTakeover && fpsFollow && focusDataMode
    readonly property real fpsRatioTarget: fpsFollowActive && fpsInfo.available
        ? Math.max(0, Math.min(1, Number(fpsInfo.value) / Math.max(1, fpsTarget)))
        : 1.0
    readonly property real sourceCpuPercent: focusDataMode
        ? (fpsInfo.stateAvailable && fpsInfo.focusCpuAvailable
            ? Number(fpsInfo.focusCpu) : Number(metrics.cpu) || 0)
        : (fpsInfo.stateAvailable && fpsInfo.globalCpuAvailable ? Number(fpsInfo.globalCpu) : 0)
    readonly property real sourceGpuPercent: focusDataMode
        ? (fpsInfo.stateAvailable && fpsInfo.focusGpuAvailable
            ? Number(fpsInfo.focusGpu) : Number(metrics.gpu) || 0)
        : (fpsInfo.stateAvailable && fpsInfo.globalGpuAvailable ? Number(fpsInfo.globalGpu) : 0)
    readonly property real sourceMemPercent: focusDataMode
        ? (fpsInfo.stateAvailable ? Number(fpsInfo.focusMem) || 0 : 0)
        : (fpsInfo.stateAvailable ? Number(fpsInfo.globalMem) || 0 : 0)
    readonly property real sourceCpuRatio: Math.max(0, Math.min(1, sourceCpuPercent / 100.0))
    readonly property real sourceGpuRatio: Math.max(0, Math.min(1, sourceGpuPercent / 100.0))
    readonly property real sourceCoreRatio: focusDataMode
        ? metricCoreRatio : Math.max(0, Math.min(1, Number(fpsInfo.globalCpu) / 100.0 || 0))
    readonly property real cpuThermal: fpsInfo.stateAvailable && Number(fpsInfo.cpuTemp) > 0
        ? Math.max(0, Math.min(1, (Number(fpsInfo.cpuTemp) - 75.0) / 20.0)) : 0
    readonly property real gpuThermal: fpsInfo.stateAvailable && Number(fpsInfo.gpuTemp) > 0
        ? Math.max(0, Math.min(1, (Number(fpsInfo.gpuTemp) - 75.0) / 20.0)) : 0
    readonly property real memoryPressure: fpsInfo.stateAvailable && sourceMemPercent > 0
        ? Math.max(0, Math.min(1, (sourceMemPercent - 80.0) / 15.0)) : 0
    readonly property real metricCoreRatio: Math.max(0, Math.min(1, Number(metrics.coreRatio) || 0))
    readonly property real metricCpuRatio: Math.max(0, Math.min(1, Number(metrics.cpuRatio) || 0))
    readonly property real metricGpuRatio: Math.max(0, Math.min(1, Number(metrics.gpuRatio) || 0))
    // User values are the baseline; each metric interpolates the value toward
    // its configured maximum as the metric reaches 100%.
    readonly property real effectiveDensity: (adaptiveActive
        ? density + (3.0 - density) * smoothCoreRatio : density)
        * (adaptiveActive ? 1.0 - 0.30 * cpuThermal - 0.20 * memoryPressure : 1.0)
        * (fpsFollowActive ? 0.55 + 0.45 * smoothFpsRatio : 1.0)
    readonly property real effectiveSpeed: (adaptiveActive
        ? speed + (4.0 - speed) * smoothCpuRatio : speed)
        * (adaptiveActive ? 1.0 - 0.35 * cpuThermal : 1.0)
        * (fpsFollowActive ? 0.70 + 0.30 * smoothFpsRatio : 1.0)
    readonly property real effectiveBrightness: (brightnessTakeoverActive
        ? takeoverMin + (3.0 - takeoverMin) * systemLoadRatio
        : (adaptiveActive ? brightness + (3.0 - brightness) * smoothGpuRatio : brightness))
        * (systemTakeover ? 1.0 - 0.35 * gpuThermal : 1.0)
    readonly property real systemLoadRatio: Math.max(smoothCpuRatio, smoothGpuRatio)
    readonly property real takeoverBrightness: Math.max(0, Math.min(3.0,
        takeoverMin + (3.0 - takeoverMin) * systemLoadRatio))
    readonly property var edgeVector: {
        switch (position) {
        case "top": return Qt.vector4d(1, 0, 0, 0)
        case "bottom": return Qt.vector4d(0, 0, 1, 0)
        case "left": return Qt.vector4d(0, 0, 0, 1)
        case "right": return Qt.vector4d(0, 1, 0, 0)
        case "top-bottom": return Qt.vector4d(1, 0, 1, 0)
        case "left-right": return Qt.vector4d(0, 1, 0, 1)
        default: return Qt.vector4d(1, 1, 1, 1)
        }
    }
    readonly property real effectSeed: {
        var h = 0
        for (var i = 0; i < effect.length; i++) h = (h * 31 + effect.charCodeAt(i)) % 1000
        return h / 100
    }

    function screenFor(name) {
        var screens = Quickshell.screens
        for (var i = 0; i < screens.length; i++)
            if (String(screens[i].name) === String(name || "")) return screens[i]
        return screens.length ? screens[0] : null
    }

    function effectDir(id) {
        return catalog.dirFor(id)
    }

    function findEffect(id) {
        return catalog.find(id)
    }

    function reloadEffectsNow() {
        catalog.reload()
        effectReload++
    }

    function syncRandomColor() {
        if (randomColorActive) {
            animatedColor = effectColor
            randomColorTimer.interval = 1000
            randomColorTimer.restart()
        } else {
            randomColorAnim.stop()
            animatedColor = effectColor
        }
        markActive()
    }

    function pickRandomColor() {
        var c = Qt.hsla(Math.random(), 0.55 + Math.random() * 0.25,
                         0.50 + Math.random() * 0.15, 1)
        randomColorAnim.stop()
        randomColorAnim.from = animatedColor
        randomColorAnim.to = c
        randomColorAnim.start()
        randomColorTimer.interval = 6000 + Math.floor(Math.random() * 7000)
    }

    function markActive() {
        recentlyActive = true
        activityTimer.restart()
    }

    function applyFpsState(raw) {
        var d
        try { d = JSON.parse(raw) } catch (e) { return }
        if (!d || typeof d !== "object") return
        var f = d.fps || ({})
        var c = d.cpu || ({})
        var g = d.gpu || ({})
        var m = d.memory || ({})
        var generated = Number(d.generated_at) || 0
        var fresh = generated <= 0 || (Date.now() / 1000 - generated < 5)
        var focusCpuRaw = c.process_percent
        var globalCpuRaw = c.system_percent
        var focusGpuRaw = g.process_percent
        var globalGpuRaw = g.system_percent
        if (globalGpuRaw === null || globalGpuRaw === undefined) globalGpuRaw = g.global_percent
        var gpuTemp = g.global_temperature_c
        if (gpuTemp === null || gpuTemp === undefined) gpuTemp = g.temperature_c
        fpsInfo = {
            available: fresh && f.available === true,
            stateAvailable: fresh,
            value: Number(f.value) || 0,
            frametime: Number(f.frametime_ms) || 0,
            focusCpu: Number(focusCpuRaw) || 0,
            focusCpuAvailable: focusCpuRaw !== null && focusCpuRaw !== undefined,
            focusGpu: Number(focusGpuRaw) || 0,
            focusGpuAvailable: focusGpuRaw !== null && focusGpuRaw !== undefined,
            focusMem: Number(m.process_percent) || 0,
            globalCpu: Number(globalCpuRaw) || 0,
            globalCpuAvailable: globalCpuRaw !== null && globalCpuRaw !== undefined,
            globalGpu: Number(globalGpuRaw) || 0,
            globalGpuAvailable: globalGpuRaw !== null && globalGpuRaw !== undefined,
            globalMem: Number(m.system_percent) || 0,
            cpuTemp: Number(c.temperature_c) || 0,
            gpuTemp: Number(gpuTemp) || 0,
            source: String(f.source || ""),
            refresh: Number(d.display && d.display.refresh_hz) || 0,
            windowClass: String(d.window && d.window.class || ""),
            generatedAt: generated
        }
    }

    function clearFpsState() {
        fpsInfo = { available: false, stateAvailable: false, value: 0,
                    frametime: 0, focusCpu: 0, focusCpuAvailable: false,
                    focusGpu: 0, focusGpuAvailable: false, focusMem: 0,
                    globalCpu: 0, globalCpuAvailable: false,
                    globalGpu: 0, globalGpuAvailable: false, globalMem: 0,
                    cpuTemp: 0, gpuTemp: 0, source: "", refresh: 0,
                    windowClass: "", generatedAt: 0 }
    }

    function applyMetrics(raw) {
        var d
        try { d = JSON.parse(raw) } catch (e) { return }
        if (!d || typeof d !== "object") return
        var prev = metrics || ({})
        var next = {
            pid: Number(d.pid) || 0,
            class: String(d.class || ""),
            cores: Number(d.cores) || 0,
            totalCores: Number(d.totalCores) || 0,
            coreRatio: Math.max(0, Math.min(1, Number(d.coreRatio) || 0)),
            cpu: Math.max(0, Math.min(100, Number(d.cpu) || 0)),
            cpuRatio: Math.max(0, Math.min(1, Number(d.cpuRatio) || 0)),
            gpu: Math.max(0, Math.min(100, Number(d.gpu) || 0)),
            gpuRatio: Math.max(0, Math.min(1, Number(d.gpuRatio) || 0)),
            gpuActive: d.gpuActive === true
        }
        metrics = next
        if (!adaptive) return
        var changed = Math.abs(next.coreRatio - (Number(prev.coreRatio) || 0)) > 0.01
            || Math.abs(next.cpuRatio - (Number(prev.cpuRatio) || 0)) > 0.01
            || Math.abs(next.gpuRatio - (Number(prev.gpuRatio) || 0)) > 0.01
        if (changed) markActive()
    }

    function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)) }

    function setValue(key, value) {
        if (key === "enabled") effectsEnabled = !!value
        else if (key === "effect") { if (catalog.find(value)) effect = String(value) }
        else if (key === "position") {
            var ok = ["border", "top", "bottom", "left", "right", "top-bottom", "left-right"]
            if (ok.indexOf(value) >= 0) position = String(value)
        }
        else if (key === "brightness") brightness = clamp(Number(value), 0, 3)
        else if (key === "clarity") clarity = clamp(Number(value), 0, 1)
        else if (key === "density") density = clamp(Number(value), 0.2, 3)
        else if (key === "opacity") effectOpacity = clamp(Number(value), 0, 1)
        else if (key === "color") {
            var c = String(value).trim()
            if (/^#?[0-9a-fA-F]{6}$/.test(c)) {
                c = c.charAt(0) === "#" ? c : "#" + c
                effectColor = c.toLowerCase()
                randomColor = false
                randomColorAnim.stop()
                animatedColor = effectColor
            }
        }
        else if (key === "randomColor") {
            if (!!value) {
                randomColor = true
                animatedColor = effectColor
                randomColorTimer.interval = 1000
                randomColorTimer.restart()
            } else {
                effectColor = String(animatedColor).toLowerCase()
                randomColor = false
                randomColorAnim.stop()
            }
            markActive()
            scheduleSave()
            return
        }
        else if (key === "breathing") breathing = !!value
        else if (key === "breathDepth") breathDepth = clamp(Number(value), 0, 1)
        else if (key === "breathSpeed") breathSpeed = clamp(Number(value), 0.2, 3)
        else if (key === "idleDelay") idleDelay = clamp(Number(value), 0.5, 30)
        else if (key === "motion") {
            var modes = ["cw", "ccw", "left", "right", "top", "bottom"]
            if (modes.indexOf(String(value)) >= 0) motion = String(value)
        }
        else if (key === "adaptive") adaptive = !!value
        else if (key === "systemTakeover") {
            systemTakeover = !!value
            syncRandomColor()
            markActive()
            scheduleSave()
            return
        }
        else if (key === "dataMode") {
            if (value === "focus" || value === "global") dataMode = String(value)
        }
        else if (key === "fpsFollow") fpsFollow = !!value
        else if (key === "fpsTarget") fpsTarget = Math.round(clamp(Number(value), 30, 240))
        else if (key === "brightnessTakeover") {
            brightnessTakeover = !!value
            markActive()
            scheduleSave()
            return
        }
        else if (key === "takeoverMin") {
            takeoverMin = clamp(Number(value), 0, 3)
        }
        else if (key === "renderer") {
            var r = String(value)
            if ((r === "gpu" || r === "cpu") && r !== renderer) {
                renderer = r
                markActive()
                flushConfig()
                rendererRestartTimer.restart()
            }
            return
        }
        else if (key === "thickness") thickness = clamp(Number(value), 1, 20)
        else if (key === "speed") speed = clamp(Number(value), 0.1, 4)
        else if (key === "padding") padding = Math.round(clamp(Number(value), 0, 96))
        else if (key === "fps") fps = Math.round(clamp(Number(value), 24, 144))
        else if (key === "fullscreen") fullscreen = !!value
        else if (key === "idlePause") idlePause = !!value
        markActive()
        scheduleSave()
    }

    function configObject() {
        return {
            version: 1, enabled: effectsEnabled, effect: effect, position: position,
            brightness: brightness, clarity: clarity, density: density,
            opacity: effectOpacity, color: effectColor, randomColor: randomColor,
            breathing: breathing,
            breathDepth: breathDepth, breathSpeed: breathSpeed, idleDelay: idleDelay,
            renderer: renderer, motion: motion, adaptive: adaptive,
            systemTakeover: systemTakeover, brightnessTakeover: brightnessTakeover,
            fpsFollow: fpsFollow, fpsTarget: fpsTarget, dataMode: dataMode,
            takeoverMin: takeoverMin,
            thickness: thickness, speed: speed,
            padding: padding, fps: fps, fullscreen: fullscreen, idlePause: idlePause
        }
    }

    function applyConfig(raw) {
        var d
        try { d = JSON.parse(raw) } catch (e) { console.log("window-effects: bad config: " + e); configLoaded = true; return }
        if (!d || typeof d !== "object") { configLoaded = true; return }
        if (d.enabled !== undefined) effectsEnabled = d.enabled !== false
        if (d.effect !== undefined) effect = String(d.effect)
        if (d.position !== undefined) position = String(d.position)
        if (d.brightness !== undefined) brightness = clamp(Number(d.brightness), 0, 3)
        if (d.clarity !== undefined) clarity = clamp(Number(d.clarity), 0, 1)
        if (d.density !== undefined) density = clamp(Number(d.density), 0.2, 3)
        if (d.opacity !== undefined) effectOpacity = clamp(Number(d.opacity), 0, 1)
        if (d.color !== undefined) {
            var cc = String(d.color).trim()
            if (/^#?[0-9a-fA-F]{6}$/.test(cc))
                effectColor = (cc.charAt(0) === "#" ? cc : "#" + cc).toLowerCase()
        }
        if (d.randomColor !== undefined) randomColor = !!d.randomColor
        if (d.breathing !== undefined) breathing = !!d.breathing
        if (d.breathDepth !== undefined) breathDepth = clamp(Number(d.breathDepth), 0, 1)
        if (d.breathSpeed !== undefined) breathSpeed = clamp(Number(d.breathSpeed), 0.2, 3)
        if (d.idleDelay !== undefined) idleDelay = clamp(Number(d.idleDelay), 0.5, 30)
        if (d.renderer === "gpu" || d.renderer === "cpu") renderer = d.renderer
        if (["cw", "ccw", "left", "right", "top", "bottom"].indexOf(String(d.motion)) >= 0)
            motion = String(d.motion)
        if (d.adaptive !== undefined) adaptive = !!d.adaptive
        if (d.brightnessTakeover !== undefined) {
            brightnessTakeover = !!d.brightnessTakeover
            if (d.systemTakeover !== undefined) systemTakeover = !!d.systemTakeover
        } else if (d.systemTakeover !== undefined) {
            // Migrate the old config where systemTakeover meant brightness takeover.
            brightnessTakeover = !!d.systemTakeover
            systemTakeover = true
        }
        if (d.fpsFollow !== undefined) fpsFollow = !!d.fpsFollow
        if (d.fpsTarget !== undefined) fpsTarget = Math.round(clamp(Number(d.fpsTarget), 30, 240))
        if (d.dataMode === "focus" || d.dataMode === "global") dataMode = d.dataMode
        if (d.takeoverMin !== undefined) takeoverMin = clamp(Number(d.takeoverMin), 0, 3)
        if (d.thickness !== undefined) thickness = clamp(Number(d.thickness), 1, 20)
        if (d.speed !== undefined) speed = clamp(Number(d.speed), 0.1, 4)
        if (d.padding !== undefined) padding = Math.round(clamp(Number(d.padding), 0, 96))
        if (d.fps !== undefined) fps = Math.round(clamp(Number(d.fps), 24, 144))
        if (d.fullscreen !== undefined) fullscreen = !!d.fullscreen
        if (d.idlePause !== undefined) idlePause = !!d.idlePause
        configLoaded = true
        markActive()
    }

    function flushConfig() {
        if (!configLoaded) return
        suppressConfigRead = true
        configFile.setText(JSON.stringify(configObject(), null, 2) + "\n")
        saveGuard.restart()
    }

    function scheduleSave() {
        if (!configLoaded || suppressConfigRead) return
        saveTimer.restart()
    }

    function commitState(next) {
        var prev = winState || ({ active: false })
        var prevAddress = String(prev.address || "")
        var nextAddress = String(next.address || "")
        var hadFocus = prev.active === true
        var hasFocus = next.active === true
        var addressChanged = hasFocus && nextAddress.length > 0 && nextAddress !== prevAddress
        var invalid = hasFocus && (Number(next.w) <= 4 || Number(next.h) <= 4)
        var newFocus = hasFocus && !hadFocus

        // A closed last window must leave no stale layer behind.
        if (!hasFocus) {
            effectReveal = 0
            revealAnim.stop()
        }

        // Do not show the surface sliding from the old window to the new one.
        // Drop it instantly, let the compositor settle, then fade in on the new window.
        if (addressChanged || invalid || newFocus) {
            effectReveal = 0
            revealAnim.stop()
            revealTimer.restart()
            markActive()
        }

        winState = next
        lastStateAt = Date.now()
        stateLoaded = true

        if (invalid) stateReprobe.restart()
        if (hasFocus && !invalid && effectReveal < 0.01 && !revealTimer.running)
            revealTimer.restart()
    }

    function applyState(raw) {
        var d
        try { d = JSON.parse(raw) } catch (e) { return }
        if (!d || typeof d !== "object") return
        var reserved = [0, 0, 0, 0]
        if (Array.isArray(d.reserved) && d.reserved.length >= 4)
            reserved = [Number(d.reserved[0]) || 0, Number(d.reserved[1]) || 0,
                        Number(d.reserved[2]) || 0, Number(d.reserved[3]) || 0]
        var next = {
            active: d.active === true,
            address: String(d.address || ""),
            x: Number(d.x) || 0, y: Number(d.y) || 0,
            w: Number(d.w) || 0, h: Number(d.h) || 0,
            monitor: String(d.monitor || ""),
            fullscreen: Number(d.fullscreen) || 0,
            floating: d.floating === true,
            class: String(d.class || ""),
            title: String(d.title || ""),
            border: Number(d.border) || 0,
            rounding: Number(d.rounding) || 0,
            reserved: reserved
        }
        commitState(next)
    }

    function applyMonitors(raw) {
        try {
            var list = JSON.parse(raw)
            if (!Array.isArray(list)) return
            var map = {}
            for (var i = 0; i < list.length; i++) {
                var m = list[i]
                if (!m || !m.name) continue
                var r = Array.isArray(m.reserved) ? m.reserved : [0, 0, 0, 0]
                map[String(m.name)] = [Number(r[0]) || 0, Number(r[1]) || 0,
                                       Number(r[2]) || 0, Number(r[3]) || 0]
            }
            monitorReserved = map
        } catch (e) {}
    }

    function applyHyprctl(raw) {
        var d
        try { d = JSON.parse(raw) } catch (e) { return }
        if (!d || !d.address) {
            commitState({ active: false, address: "", x: 0, y: 0, w: 0, h: 0,
                          monitor: "", fullscreen: 0, floating: false,
                          class: "", title: "", border: 0, rounding: 0,
                          reserved: [0, 0, 0, 0] })
            return
        }
        var screens = Quickshell.screens
        var mon = screens.length ? screens[Math.min(Number(d.monitor) || 0, screens.length - 1)] : null
        var monName = mon ? String(mon.name) : ""
        var reserved = monitorReserved[monName] || [0, 0, 0, 0]
        commitState({
            active: true, address: String(d.address), x: Number(d.at && d.at[0]) || 0,
            y: Number(d.at && d.at[1]) || 0, w: Number(d.size && d.size[0]) || 0,
            h: Number(d.size && d.size[1]) || 0, monitor: monName,
            fullscreen: Number(d.fullscreen) || 0, floating: d.floating === true,
            class: String(d.class || ""), title: String(d.title || ""),
            border: 2, rounding: 6, reserved: reserved
        })
    }

    function probeActive() {
        if (!activeProbe.running) activeProbe.running = true
    }

    function snapshot() {
        return {
            active: winState.active, enabled: effectsEnabled, effect: effect, position: position,
            settingsOpen: settingsOpen, reveal: effectReveal, idlePause: idlePause,
            recentlyActive: recentlyActive, frameRunning: frameTimer.running, window: winState,
            adaptive: adaptive, metrics: metrics, randomColor: randomColor,
            systemTakeover: systemTakeover, brightnessTakeover: brightnessTakeover,
            fpsFollow: fpsFollow, fpsTarget: fpsTarget, dataMode: dataMode,
            fps: { available: fpsInfo.available, stateAvailable: fpsInfo.stateAvailable,
                   value: fpsInfo.value, target: fpsTarget, ratio: fpsRatioTarget,
                   mode: dataMode,
                   cpu: sourceCpuPercent, gpu: sourceGpuPercent, mem: sourceMemPercent,
                   focusCpu: fpsInfo.focusCpu, globalCpu: fpsInfo.globalCpu,
                   focusGpu: fpsInfo.focusGpu, globalGpu: fpsInfo.globalGpu,
                   cpuTemp: fpsInfo.cpuTemp, gpuTemp: fpsInfo.gpuTemp,
                   source: fpsInfo.source, refresh: fpsInfo.refresh },
            activeColor: String(activeColor),
            effective: { density: effectiveDensity, speed: effectiveSpeed,
                         brightness: effectiveBrightness },
            takeover: { enabled: brightnessTakeoverActive, min: takeoverMin,
                        load: systemLoadRatio, brightness: effectiveBrightness }
        }
    }

    Theme { id: theme }
    EffectCatalog { id: catalog; effectsDir: root.effectsDir; selectedId: root.effect }
    EffectOverlay { app: root }

    Process {
        id: metricsProcess
        command: ["python3", root.metricsPath, "--interval", "1.0"]
        running: root.systemMetricsActive
        stdout: SplitParser {
            onRead: function(line) { root.applyMetrics(line) }
        }
    }

    onRandomColorChanged: syncRandomColor()

    onFpsFollowChanged: {
        if (!fpsFollowActive) smoothFpsRatio = 1.0
        markActive()
    }

    onAdaptiveChanged: {
        if (!systemMetricsActive) {
            smoothCoreRatio = 0
            smoothCpuRatio = 0
            smoothGpuRatio = 0
        }
        markActive()
    }

    onBrightnessTakeoverChanged: {
        if (!systemMetricsActive) {
            smoothCoreRatio = 0
            smoothCpuRatio = 0
            smoothGpuRatio = 0
        }
        markActive()
    }

    onSystemTakeoverChanged: {
        if (!systemMetricsActive) {
            smoothCoreRatio = 0
            smoothCpuRatio = 0
            smoothGpuRatio = 0
        }
        if (!systemTakeover) smoothFpsRatio = 1.0
        syncRandomColor()
        markActive()
    }
    onIdlePauseChanged: markActive()

    onEffectsVisibleChanged: {
        if (effectsVisible) {
            markActive()
            if (winState.active && winState.w > 4 && winState.h > 4 && effectReveal < 0.01)
                revealTimer.restart()
        }
    }

    SettingsPanel { app: root; theme: theme; catalog: catalog }

    Timer {
        id: frameTimer
        // When breathing is on, keep a low-rate timer alive after the idle
        // delay so the pulse remains visible instead of freezing.
        interval: root.idleBreathing ? 125 : (1000 / Math.max(24, root.fps))
        repeat: true
        running: root.settingsOpen
            || (root.effectsVisible
                && (!root.idlePause || root.recentlyActive || revealAnim.running
                    || root.breathing || adaptiveSmoother.running
                    || randomColorAnim.running))
        onTriggered: {
            if (root.effectsVisible && root.effectReveal < 0.999
                && !revealAnim.running && !revealTimer.running)
                revealTimer.restart()
            root.clock += interval / 1000
        }
    }

    Timer {
        id: rendererRestartTimer
        interval: 450
        repeat: false
        onTriggered: rendererRestart.running = true
    }

    Process {
        id: rendererRestart
        command: ["systemctl", "--user", "restart", "window-effects.service"]
        running: false
    }

    Timer {
        id: randomColorTimer
        interval: 1000
        repeat: true
        running: root.randomColorActive
        onTriggered: root.pickRandomColor()
    }

    ColorAnimation {
        id: randomColorAnim
        target: root
        property: "animatedColor"
        duration: 1800
        easing.type: Easing.InOutCubic
    }

    Timer {
        id: adaptiveSmoother
        interval: 50
        repeat: true
        running: (root.systemMetricsActive || root.fpsFollowActive)
            && (Math.abs(root.metricCoreRatio - root.smoothCoreRatio) > 0.002
                || Math.abs(root.sourceCpuRatio - root.smoothCpuRatio) > 0.002
                || Math.abs(root.sourceGpuRatio - root.smoothGpuRatio) > 0.002
                || Math.abs(root.fpsRatioTarget - root.smoothFpsRatio) > 0.002)
        onTriggered: {
            var alpha = 1.0 - Math.exp(-0.05 / 0.70)
            root.smoothCoreRatio += (root.sourceCoreRatio - root.smoothCoreRatio) * alpha
            root.smoothCpuRatio += (root.sourceCpuRatio - root.smoothCpuRatio) * alpha
            root.smoothGpuRatio += (root.sourceGpuRatio - root.smoothGpuRatio) * alpha
            root.smoothFpsRatio += (root.fpsRatioTarget - root.smoothFpsRatio) * alpha
        }
    }

    Timer {
        id: activityTimer
        interval: Math.round(root.idleDelay * 1000)
        repeat: false
        onTriggered: root.recentlyActive = false
    }

    Timer {
        id: saveTimer
        interval: 350
        repeat: false
        onTriggered: root.flushConfig()
    }

    Timer {
        id: saveGuard
        interval: 300
        repeat: false
        onTriggered: root.suppressConfigRead = false
    }

    FileView {
        id: configFile
        path: root.configPath
        watchChanges: true
        preload: true
        atomicWrites: true
        onFileChanged: if (!root.suppressConfigRead) reload()
        onLoaded: if (!root.suppressConfigRead) root.applyConfig(text())
        onLoadFailed: {
            root.configLoaded = true
            root.flushConfig()
        }
    }

    FileView {
        id: fpsStateFile
        path: root.fpsStatePath
        watchChanges: true
        preload: true
        onFileChanged: reload()
        onLoaded: root.applyFpsState(text())
        onLoadFailed: root.clearFpsState()
    }

    Timer {
        id: fpsFreshnessTimer
        interval: 1000
        repeat: true
        running: true
        onTriggered: {
            if (root.fpsInfo.available && root.fpsInfo.generatedAt > 0
                && Date.now() / 1000 - root.fpsInfo.generatedAt > 5)
                root.clearFpsState()
        }
    }

    Timer {
        id: fpsRetryTimer
        interval: 5000
        repeat: true
        running: root.systemTakeover && root.fpsFollow
        onTriggered: if (!root.fpsInfo.available) fpsStateFile.reload()
    }

    FileView {
        id: stateFile
        path: root.statePath
        watchChanges: true
        preload: true
        onFileChanged: reload()
        onLoaded: root.applyState(text())
        onLoadFailed: root.probeActive()
    }

    Process {
        id: activeProbe
        command: ["hyprctl", "activewindow", "-j"]
        running: false
        stdout: StdioCollector { waitForEnd: true; onStreamFinished: root.applyHyprctl(text) }
    }

    Process {
        id: monitorProbe
        command: ["hyprctl", "monitors", "-j"]
        running: true
        stdout: StdioCollector { waitForEnd: true; onStreamFinished: root.applyMonitors(text) }
    }

    Timer {
        id: revealTimer
        interval: 130
        repeat: false
        onTriggered: {
            if (root.effectsVisible && root.winState.active
                && root.winState.w > 4 && root.winState.h > 4)
                revealAnim.restart()
        }
    }

    NumberAnimation {
        id: revealAnim
        target: root
        property: "effectReveal"
        from: 0
        to: 1
        duration: 180
        easing.type: Easing.OutCubic
    }

    Timer {
        id: closeProbe
        interval: 150
        repeat: false
        onTriggered: root.probeActive()
    }

    Timer {
        id: stateReprobe
        interval: 180
        repeat: false
        onTriggered: root.probeActive()
    }

    Timer {
        interval: 700
        running: root.configLoaded && !root.stateLoaded
        repeat: false
        onTriggered: root.probeActive()
    }

    Connections {
        target: Hyprland
        function normalizeAddress(value) {
            var address = String(value || "").split(",")[0].trim()
            if (address.length > 0 && address.indexOf("0x") !== 0) address = "0x" + address
            return address
        }

        function onRawEvent(event) {
            // activewindow also fires when only the title changes (terminals
            // with a spinner). Treating it as focus caused a hide/recreate
            // every second; only activewindowv2's address is a real change.
            if (event.name === "closewindow") {
                var closed = normalizeAddress(event.data)
                if (closed.length === 0
                    || closed === normalizeAddress(root.winState.address)) {
                    root.effectReveal = 0
                    revealAnim.stop()
                    closeProbe.restart()
                }
            }
            var focusEvents = ["workspace", "focusedmon"]
            if (focusEvents.indexOf(event.name) >= 0) {
                root.effectReveal = 0
                revealAnim.stop()
            } else if (event.name === "activewindowv2") {
                var nextAddress = normalizeAddress(event.data)
                if (nextAddress.length > 0
                    && nextAddress !== normalizeAddress(root.winState.address)) {
                    root.effectReveal = 0
                    revealAnim.stop()
                }
            }
            var names = ["activewindowv2", "openwindow", "closewindow",
                         "movewindow", "fullscreen", "workspace", "focusedmon"]
            if (names.indexOf(event.name) >= 0 && Date.now() - root.lastStateAt > 1400)
                root.probeActive()
        }
    }

    Connections {
        target: catalog
        function onEffectsChanged() {
            if (catalog.effects.length > 0 && !catalog.find(root.effect))
                root.effect = catalog.effects[0].id
        }
    }

    property double lastStateAt: 0

    IpcHandler {
        target: "effects"

        function ping(): string { return "pong" }

        function toggle(): string {
            root.setValue("enabled", !root.effectsEnabled)
            return root.effectsEnabled ? "on" : "off"
        }

        function setEnabled(value: bool): string {
            root.setValue("enabled",
                value === true || value === "true" || value === "on" || value === "1")
            return root.effectsEnabled ? "on" : "off"
        }

        function setEffect(id: string): string {
            root.setValue("effect", String(id))
            return root.effect
        }

        function nextEffect(): string {
            var list = catalog.effects
            if (list.length === 0) return ""
            var idx = 0
            for (var i = 0; i < list.length; i++) if (list[i].id === root.effect) idx = i
            root.setValue("effect", list[(idx + 1) % list.length].id)
            return root.effect
        }

        function openSettings(): string { root.settingsOpen = true; return "ok" }
        function closeSettings(): string { root.settingsOpen = false; return "ok" }

        function set(key: string, value: string): string {
            var k = String(key)
            var b = value === true || value === "true" || value === "on" || value === "1"
            if (k === "enabled" || k === "fullscreen" || k === "idlePause"
                || k === "breathing" || k === "adaptive" || k === "systemTakeover"
                || k === "brightnessTakeover" || k === "randomColor" || k === "fpsFollow")
                root.setValue(k, b)
            else if (k === "dataMode")
                root.setValue(k, String(value))
            else if (k === "renderer")
                root.setValue(k, String(value))
            else if (k === "brightness" || k === "clarity" || k === "density" || k === "opacity"
                     || k === "thickness" || k === "speed" || k === "padding" || k === "fps"
                     || k === "breathDepth" || k === "breathSpeed" || k === "idleDelay"
                     || k === "takeoverMin" || k === "fpsTarget")
                root.setValue(k, Number(value))
            else
                root.setValue(k, String(value))
            return JSON.stringify(root.configObject())
        }

        function getState(): string { return JSON.stringify(root.snapshot()) }
        function reloadConfig(): string { configFile.reload(); return "ok" }
        function reloadEffects(): string { catalog.reload(); root.effectReload++; return "ok" }
    }
}

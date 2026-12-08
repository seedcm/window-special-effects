import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "ui"

PanelWindow {
    id: panel
    property var app
    property var theme
    property var catalog

    readonly property bool open: app.settingsOpen
    readonly property int cardW: Math.min(900, width - 96)
    readonly property int cardH: Math.min(800, height - 72)
    readonly property int sideW: 216
    readonly property int gap: 22

    screen: app.screenFor(app.winState.monitor) || (Quickshell.screens.length ? Quickshell.screens[0] : null)
    visible: open
    color: "transparent"
    anchors { top: true; left: true; right: true; bottom: true }
    exclusiveZone: 0
    exclusionMode: ExclusionMode.Ignore
    focusable: open
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "window-effects-settings"
    mask: Region { item: backdrop }

    onOpenChanged: {
        if (open) Qt.callLater(function() { focusScope.forceActiveFocus() })
    }

        FocusScope {
            id: focusScope
            anchors.fill: parent
            focus: panel.open
            Keys.onPressed: function(event) {
                if (event.key === Qt.Key_Escape) {
                    panel.app.settingsOpen = false
                    event.accepted = true
                } else if (event.key === Qt.Key_PageDown) {
                    flick.contentY = Math.min(flick.contentHeight - flick.height, flick.contentY + flick.height * 0.82)
                    event.accepted = true
                } else if (event.key === Qt.Key_PageUp) {
                    flick.contentY = Math.max(0, flick.contentY - flick.height * 0.82)
                    event.accepted = true
                }
            }

            Rectangle {
                id: backdrop
                anchors.fill: parent
                color: "#000000"
                opacity: 0.62

                MouseArea {
                    anchors.fill: parent
                    onClicked: panel.app.settingsOpen = false
                }
            }

            Rectangle {
                id: card
                width: panel.cardW
                height: panel.cardH
                anchors.centerIn: parent
                radius: 18
                color: panel.theme.panel
                border.width: 1
                border.color: Qt.rgba(panel.theme.foreground.r, panel.theme.foreground.g, panel.theme.foreground.b, 0.16)

                MouseArea {
                    anchors.fill: parent
                    onClicked: {}
                }

                // header -------------------------------------------------
                Item {
                    id: header
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 78

                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 24
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 13

                        Rectangle {
                            width: 38
                            height: 38
                            radius: 11
                            color: Qt.rgba(panel.theme.foreground.r, panel.theme.foreground.g, panel.theme.foreground.b, 0.08)
                            border.width: 1
                            border.color: Qt.rgba(panel.theme.foreground.r, panel.theme.foreground.g, panel.theme.foreground.b, 0.22)
                            Text {
                                anchors.centerIn: parent
                                text: "✦"
                                color: panel.theme.foreground
                                font.family: panel.theme.fontFamily
                                font.pixelSize: 17
                            }
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 3
                            Text {
                                text: "窗口特效"
                                color: panel.theme.foreground
                                font.family: panel.theme.fontFamily
                                font.pixelSize: 19
                                font.letterSpacing: 0.5
                            }
                            Text {
                                text: "WINDOW SPECIAL EFFECTS"
                                color: panel.theme.muted
                                font.family: panel.theme.fontFamily
                                font.pixelSize: 9
                                font.letterSpacing: 2.2
                            }
                        }
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 20
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 10

                        Rectangle {
                            width: 92
                            height: 30
                            radius: 15
                            color: panel.app.effectsEnabled
                                ? Qt.rgba(0.42, 0.90, 0.58, 0.10)
                                : Qt.rgba(panel.theme.foreground.r, panel.theme.foreground.g, panel.theme.foreground.b, 0.05)
                            border.width: 1
                            border.color: panel.app.effectsEnabled
                                ? Qt.rgba(0.42, 0.90, 0.58, 0.30)
                                : panel.theme.border

                            Row {
                                anchors.centerIn: parent
                                spacing: 7
                                Rectangle {
                                    width: 6; height: 6; radius: 3
                                    color: panel.app.effectsEnabled ? "#6be08b" : panel.theme.dim
                                }
                                Text {
                                    text: panel.app.effectsEnabled ? "运行中" : "已暂停"
                                    color: panel.app.effectsEnabled ? "#a9f0bd" : panel.theme.muted
                                    font.family: panel.theme.fontFamily
                                    font.pixelSize: 10
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: panel.app.setValue("enabled", !panel.app.effectsEnabled)
                            }
                        }

                        Rectangle {
                            width: 30
                            height: 30
                            radius: 9
                            color: closeMouse.containsMouse
                                ? Qt.rgba(panel.theme.foreground.r, panel.theme.foreground.g, panel.theme.foreground.b, 0.10)
                                : "transparent"
                            Text {
                                anchors.centerIn: parent
                                text: "✕"
                                color: panel.theme.muted
                                font.family: panel.theme.fontFamily
                                font.pixelSize: 13
                            }
                            MouseArea {
                                id: closeMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: panel.app.settingsOpen = false
                            }
                        }
                    }

                    Rectangle {
                        anchors.bottom: parent.bottom
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: 1
                        color: panel.theme.border
                    }
                }

                // body ---------------------------------------------------
                Item {
                    id: body
                    anchors.top: header.bottom
                    anchors.bottom: footer.top
                    anchors.left: parent.left
                    anchors.right: parent.right

                    Item {
                        id: bodyContent
                        x: 24
                        y: 18
                        width: parent.width - 48
                        height: parent.height - 18

                        Column {
                            id: side
                            width: panel.sideW
                            spacing: 8

                            Text {
                                text: "特效 / EFFECTS"
                                color: panel.theme.muted
                                font.family: panel.theme.fontFamily
                                font.pixelSize: 9
                                font.letterSpacing: 1.6
                                bottomPadding: 2
                            }

                            Repeater {
                                model: panel.catalog ? panel.catalog.effects : []
                                delegate: WseEffectCard {
                                    required property var modelData
                                    width: side.width
                                    theme: panel.theme
                                    effect: modelData
                                    selected: panel.app.effect === modelData.id
                                    onClicked: panel.app.setValue("effect", modelData.id)
                                }
                            }

                            Item { width: 1; height: 6 }

                            WseButton {
                                width: side.width
                                theme: panel.theme
                                text: "打开特效目录"
                                glyph: "▸"
                                onClicked: openDir.running = true
                            }
                            WseButton {
                                width: side.width
                                theme: panel.theme
                                text: "重载特效"
                                glyph: "↻"
                                onClicked: restartProc.running = true
                            }

                            Item { width: 1; height: 4 }

                            Text {
                                text: "实时预览 / PREVIEW"
                                color: panel.theme.muted
                                font.family: panel.theme.fontFamily
                                font.pixelSize: 9
                                font.letterSpacing: 1.4
                            }

                            Rectangle {
                                width: side.width
                                height: 150
                                radius: 10
                                color: panel.theme.card
                                border.width: 1
                                border.color: panel.theme.border
                                clip: true

                                Rectangle {
                                    x: 18; y: 24
                                    width: parent.width - 36
                                    height: parent.height - 48
                                    radius: Number(panel.app.winState.rounding) || 6
                                    color: Qt.rgba(0, 0, 0, 0.55)
                                    border.width: 1
                                    border.color: Qt.rgba(panel.theme.foreground.r, panel.theme.foreground.g, panel.theme.foreground.b, 0.16)
                                    Text {
                                        anchors.centerIn: parent
                                        text: panel.app.winState.class || "focus window"
                                        color: panel.theme.dim
                                        font.family: panel.theme.fontFamily
                                        font.pixelSize: 9
                                    }
                                }

                                EffectCanvas {
                                    anchors.fill: parent
                                    effectId: panel.app.effect
                                    effectDir: panel.app.effectDir(panel.app.effect)
                                    meta: panel.app.findEffect(panel.app.effect)
                                    time: panel.app.clock
                                    speed: panel.app.effectiveSpeed
                                    winPos: Qt.vector2d(18, 24)
                                    winSize: Qt.vector2d(parent.width - 36, parent.height - 48)
                                    radius: Number(panel.app.winState.rounding) || 6
                                    thickness: panel.app.thickness
                                    brightness: panel.app.effectiveBrightness
                                    clarity: panel.app.clarity
                                    density: panel.app.effectiveDensity
                                    effectOpacity: panel.app.effectOpacity
                                    accent: panel.app.activeColor
                                    breathing: panel.app.breathing
                                    breathDepth: panel.app.breathDepth
                                    breathSpeed: panel.app.breathSpeed
                                    motion: panel.app.motion
                                    padding: Math.max(panel.app.padding, panel.app.thickness * 2 + 8)
                                    edges: panel.app.edgeVector
                                    seed: panel.app.effectSeed
                                    generation: panel.app.effectReload
                                }
                            }
                        }

                        Flickable {
                            id: flick
                            x: panel.sideW + panel.gap
                            width: bodyContent.width - panel.sideW - panel.gap
                            height: bodyContent.height
                            contentWidth: width
                            contentHeight: contentColumn.height
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds

                            Column {
                                id: contentColumn
                                width: flick.width - 8
                                spacing: 20

                                WseSection {
                                    width: contentColumn.width
                                    theme: panel.theme
                                    title: "基础 / ESSENTIALS"
                                    hint: "只作用于当前获得焦点的窗口；关闭设置后自动恢复。"
                                    WseToggle {
                                        width: parent.width
                                        theme: panel.theme
                                        label: "启用窗口特效"
                                        hint: "Super+Alt+W 随时开关"
                                        checked: panel.app.effectsEnabled
                                        onToggled: function(value) { panel.app.setValue("enabled", value) }
                                    }
                                    Item { width: 1; height: 4 }
                                    Text {
                                        text: "显示位置"
                                        color: panel.theme.muted
                                        font.family: panel.theme.fontFamily
                                        font.pixelSize: 11
                                    }
                                    WseSegmented {
                                        width: parent.width
                                        theme: panel.theme
                                        current: panel.app.position
                                        options: [
                                            { key: "border", label: "四边" },
                                            { key: "top", label: "仅顶部" },
                                            { key: "bottom", label: "仅底部" },
                                            { key: "left", label: "仅左侧" },
                                            { key: "right", label: "仅右侧" },
                                            { key: "top-bottom", label: "上下" },
                                            { key: "left-right", label: "左右" }
                                        ]
                                        onSelected: function(key) { panel.app.setValue("position", key) }
                                    }
                                    Grid {
                                        width: parent.width
                                        columns: 2
                                        columnSpacing: 18
                                        rowSpacing: 2
                                        WseSlider {
                                            width: (parent.width - 18) / 2
                                            theme: panel.theme
                                            label: "亮度"
                                            from: 0; to: 2; step: 0.01
                                            sourceValue: panel.app.brightness
                                            onMoved: function(v) { panel.app.setValue("brightness", v) }
                                        }
                                        WseSlider {
                                            width: (parent.width - 18) / 2
                                            theme: panel.theme
                                            label: "清晰度"
                                            from: 0; to: 1; step: 0.01
                                            sourceValue: panel.app.clarity
                                            onMoved: function(v) { panel.app.setValue("clarity", v) }
                                        }
                                        WseSlider {
                                            width: (parent.width - 18) / 2
                                            theme: panel.theme
                                            label: "密集度"
                                            from: 0.2; to: 3; step: 0.01
                                            sourceValue: panel.app.density
                                            onMoved: function(v) { panel.app.setValue("density", v) }
                                        }
                                        WseSlider {
                                            width: (parent.width - 18) / 2
                                            theme: panel.theme
                                            label: "透明度"
                                            from: 0; to: 1; step: 0.01
                                            sourceValue: panel.app.effectOpacity
                                            onMoved: function(v) { panel.app.setValue("opacity", v) }
                                        }
                                    }
                                }

                                WseSection {
                                    width: contentColumn.width
                                    theme: panel.theme
                                    title: "系统接管 / SYSTEM TAKEOVER"
                                    hint: "统一管理所有由应用自动触发的行为；关闭后完全使用手动颜色、密集度、速度、亮度和呼吸速度。"
                                    WseToggle {
                                        width: parent.width
                                        theme: panel.theme
                                        label: "系统接管"
                                        hint: "开启后，下面的自动项才会生效。"
                                        checked: panel.app.systemTakeover
                                        onToggled: function(value) { panel.app.setValue("systemTakeover", value) }
                                    }
                                    Text {
                                        text: "数据源（二选一）"
                                        color: panel.theme.muted
                                        font.family: panel.theme.fontFamily
                                        font.pixelSize: 11
                                    }
                                    WseSegmented {
                                        width: parent.width
                                        theme: panel.theme
                                        current: panel.app.dataMode
                                        options: [
                                            { key: "focus", label: "焦点行" },
                                            { key: "global", label: "整机行" }
                                        ]
                                        onSelected: function(key) { panel.app.setValue("dataMode", key) }
                                    }
                                    WseToggle {
                                        width: parent.width
                                        theme: panel.theme
                                        enabled: panel.app.systemTakeover
                                        opacity: panel.app.systemTakeover ? 1.0 : 0.45
                                        label: "跟随 CPU/GPU 负载"
                                        hint: "核心数→密集度，CPU→速度，GPU→亮度。"
                                        checked: panel.app.systemTakeover && panel.app.adaptive
                                        onToggled: function(value) { panel.app.setValue("adaptive", value) }
                                    }
                                    WseToggle {
                                        width: parent.width
                                        theme: panel.theme
                                        enabled: panel.app.systemTakeover
                                        opacity: panel.app.systemTakeover ? 1.0 : 0.45
                                        label: "随机颜色"
                                        hint: "启动后由应用接管，约每 6–13 秒平滑切换；手动选色会关闭它。"
                                        checked: panel.app.systemTakeover && panel.app.randomColor
                                        onToggled: function(value) { panel.app.setValue("randomColor", value) }
                                    }
                                    WseToggle {
                                        width: parent.width
                                        theme: panel.theme
                                        enabled: panel.app.systemTakeover
                                        opacity: panel.app.systemTakeover ? 1.0 : 0.45
                                        label: "按负载接管动画亮度"
                                        hint: "CPU/GPU 负荷取较高者，最高到动画上限 3.0。"
                                        checked: panel.app.systemTakeover && panel.app.brightnessTakeover
                                        onToggled: function(value) { panel.app.setValue("brightnessTakeover", value) }
                                    }
                                    WseToggle {
                                        width: parent.width
                                        theme: panel.theme
                                        label: "跟随 FPS"
                                        hint: "仅焦点行提供 FPS；低于目标时降低密度和速度。"
                                        enabled: panel.app.systemTakeover && panel.app.focusDataMode
                                        opacity: (panel.app.systemTakeover && panel.app.focusDataMode) ? 1.0 : 0.45
                                        checked: panel.app.systemTakeover && panel.app.focusDataMode && panel.app.fpsFollow
                                        onToggled: function(value) { panel.app.setValue("fpsFollow", value) }
                                    }
                                    WseSlider {
                                        width: parent.width
                                        theme: panel.theme
                                        visible: panel.app.systemTakeover && panel.app.focusDataMode && panel.app.fpsFollow
                                        label: "FPS 目标"
                                        from: 30; to: 240; step: 5; decimals: 0; suffix: " fps"
                                        sourceValue: panel.app.fpsTarget
                                        onMoved: function(v) { panel.app.setValue("fpsTarget", v) }
                                    }
                                    Text {
                                        width: parent.width
                                        visible: panel.app.systemTakeover && panel.app.focusDataMode && panel.app.fpsFollow
                                        text: panel.app.fpsInfo.available
                                            ? "FPS " + Math.round(Number(panel.app.fpsInfo.value) || 0)
                                                + " / 目标 " + panel.app.fpsTarget
                                                + " · 保护 " + Math.round(Number(panel.app.fpsRatioTarget) * 100) + "%"
                                                + (panel.app.fpsInfo.source.length > 0 ? " · " + panel.app.fpsInfo.source : "")
                                            : "FPS 不可用：需要 system-fps-show 运行，并用 fps-launch 启动应用。"
                                        color: panel.theme.muted
                                        font.family: panel.theme.fontFamily
                                        font.pixelSize: 11
                                    }
                                    Text {
                                        width: parent.width
                                        visible: panel.app.systemTakeover && !panel.app.focusDataMode
                                        text: "整机行不提供焦点 FPS，FPS 保护关闭。"
                                        color: panel.theme.muted
                                        font.family: panel.theme.fontFamily
                                        font.pixelSize: 11
                                    }

                                    Column {
                                        width: parent.width
                                        spacing: 6
                                        visible: panel.app.systemTakeover && (panel.app.adaptive || panel.app.brightnessTakeover || panel.app.fpsFollow)
                                        Text {
                                            width: parent.width
                                            text: panel.app.focusDataMode
                                                ? "核心 " + (panel.app.metrics.cores || 0) + " / " + (panel.app.metrics.totalCores || 0)
                                                    + " 核   ·   密集度 " + Number(panel.app.density).toFixed(2)
                                                    + " → " + Number(panel.app.effectiveDensity).toFixed(2)
                                                : "整机 CPU " + Math.round(panel.app.sourceCpuPercent) + "%"
                                                    + "   ·   密集度 " + Number(panel.app.density).toFixed(2)
                                                    + " → " + Number(panel.app.effectiveDensity).toFixed(2)
                                            color: panel.theme.muted
                                            font.family: panel.theme.fontFamily
                                            font.pixelSize: 11
                                        }
                                        Text {
                                            width: parent.width
                                            text: "CPU " + Math.round(panel.app.sourceCpuPercent) + "%"
                                                + (panel.app.fpsInfo.stateAvailable && panel.app.fpsInfo.cpuTemp > 0
                                                    ? " " + Math.round(panel.app.fpsInfo.cpuTemp) + "°C" : "")
                                                + "   ·   速度 " + Number(panel.app.speed).toFixed(2)
                                                + " → " + Number(panel.app.effectiveSpeed).toFixed(2)
                                            color: panel.theme.muted
                                            font.family: panel.theme.fontFamily
                                            font.pixelSize: 11
                                        }
                                        Text {
                                            width: parent.width
                                            text: "GPU " + Math.round(panel.app.sourceGpuPercent) + "%"
                                                + (panel.app.fpsInfo.stateAvailable && panel.app.fpsInfo.gpuTemp > 0
                                                    ? " " + Math.round(panel.app.fpsInfo.gpuTemp) + "°C" : "")
                                                + "   ·   亮度 " + Number(panel.app.brightness).toFixed(2)
                                                + " → " + Number(panel.app.effectiveBrightness).toFixed(2)
                                            color: panel.theme.muted
                                            font.family: panel.theme.fontFamily
                                            font.pixelSize: 11
                                        }
                                        Text {
                                            visible: panel.app.fpsInfo.stateAvailable
                                            width: parent.width
                                            text: "MEM " + Math.round(panel.app.sourceMemPercent) + "%"
                                                + "   ·   数据源 " + (panel.app.focusDataMode ? "焦点行" : "整机行")
                                                + " · system-fps-show"
                                            color: panel.theme.muted
                                            font.family: panel.theme.fontFamily
                                            font.pixelSize: 11
                                        }
                                        Text {
                                            visible: panel.app.brightnessTakeover
                                            width: parent.width
                                            text: "亮度接管：最低 " + Number(panel.app.takeoverMin).toFixed(2)
                                                + " → 当前 " + Number(panel.app.effectiveBrightness).toFixed(2)
                                                + " · 上限 3.0"
                                            color: panel.theme.muted
                                            font.family: panel.theme.fontFamily
                                            font.pixelSize: 11
                                        }
                                    }

                                    WseSlider {
                                        width: parent.width
                                        theme: panel.theme
                                        visible: panel.app.systemTakeover && panel.app.brightnessTakeover
                                        label: "接管最低亮度"
                                        from: 0; to: 3; step: 0.05; decimals: 2
                                        sourceValue: panel.app.takeoverMin
                                        onMoved: function(v) { panel.app.setValue("takeoverMin", v) }
                                    }

                                    Text {
                                        width: parent.width
                                        visible: panel.app.systemTakeover && !panel.app.adaptive && !panel.app.brightnessTakeover
                                        text: "系统接管已开启，但还没有选择自动项。"
                                        color: panel.theme.muted
                                        font.family: panel.theme.fontFamily
                                        font.pixelSize: 11
                                    }
                                    Text {
                                        width: parent.width
                                        visible: !panel.app.systemTakeover
                                        text: "已关闭：全部使用手动设置。"
                                        color: panel.theme.muted
                                        font.family: panel.theme.fontFamily
                                        font.pixelSize: 11
                                    }
                                }

                                WseSection {
                                    width: contentColumn.width
                                    theme: panel.theme
                                    title: "颜色 / COLOR"
                                    hint: "自定义扫光、光晕和边框的颜色；也可以直接输入 HEX。"
                                    WseColor {
                                        width: parent.width
                                        theme: panel.theme
                                        value: panel.app.activeColor
                                        onPicked: function(c) { panel.app.setValue("color", String(c)) }
                                    }
                                }

                                WseSection {
                                    width: contentColumn.width
                                    theme: panel.theme
                                    title: "形态 / SHAPE"
                                    hint: "边框宽度与光晕范围决定“贴边”还是“漂浮”。"
                                    Grid {
                                        width: parent.width
                                        columns: 2
                                        columnSpacing: 18
                                        rowSpacing: 2
                                        WseSlider {
                                            width: (parent.width - 18) / 2
                                            theme: panel.theme
                                            label: "边框宽度"
                                            from: 1; to: 12; step: 0.5; decimals: 1
                                            sourceValue: panel.app.thickness
                                            onMoved: function(v) { panel.app.setValue("thickness", v) }
                                        }
                                        WseSlider {
                                            width: (parent.width - 18) / 2
                                            theme: panel.theme
                                            label: "光晕范围"
                                            from: 0; to: 72; step: 1; decimals: 0; suffix: " px"
                                            sourceValue: panel.app.padding
                                            onMoved: function(v) { panel.app.setValue("padding", v) }
                                        }
                                        WseSlider {
                                            width: (parent.width - 18) / 2
                                            theme: panel.theme
                                            label: "速度"
                                            from: 0.2; to: 3; step: 0.05
                                            sourceValue: panel.app.speed
                                            onMoved: function(v) { panel.app.setValue("speed", v) }
                                        }
                                        WseSlider {
                                            width: (parent.width - 18) / 2
                                            theme: panel.theme
                                            label: "帧率"
                                            from: 30; to: 144; step: 1; decimals: 0; suffix: " fps"
                                            sourceValue: panel.app.fps
                                            onMoved: function(v) { panel.app.setValue("fps", v) }
                                        }
                                    }
                                    WseToggle {
                                        width: parent.width
                                        theme: panel.theme
                                        label: "全屏窗口也显示"
                                        hint: "有些全屏应用会把特效盖住，这是混成器的层级行为。"
                                        checked: panel.app.fullscreen
                                        onToggled: function(value) { panel.app.setValue("fullscreen", value) }
                                    }
                                    WseToggle {
                                        width: parent.width
                                        theme: panel.theme
                                        label: "空闲暂停动画"
                                        hint: "到达设定时间后停帧；开启呼吸时保留低速呼吸。"
                                        checked: panel.app.idlePause
                                        onToggled: function(value) { panel.app.setValue("idlePause", value) }
                                    }
                                    WseSlider {
                                        width: parent.width
                                        theme: panel.theme
                                        label: "空闲暂停时间"
                                        from: 0.5; to: 15; step: 0.5; decimals: 1; suffix: " s"
                                        sourceValue: panel.app.idleDelay
                                        onMoved: function(v) { panel.app.setValue("idleDelay", v) }
                                    }
                                }

                                WseSection {
                                    width: contentColumn.width
                                    theme: panel.theme
                                    title: "运动 / MOTION"
                                    hint: "顺时针或逆时针环绕；向左/右/上/下会把亮部向对应边汇聚。"
                                    WseSegmented {
                                        width: parent.width
                                        theme: panel.theme
                                        current: panel.app.motion
                                        options: [
                                            { key: "cw", label: "顺时针" },
                                            { key: "ccw", label: "逆时针" },
                                            { key: "left", label: "向左" },
                                            { key: "right", label: "向右" },
                                            { key: "top", label: "向上" },
                                            { key: "bottom", label: "向下" }
                                        ]
                                        onSelected: function(key) { panel.app.setValue("motion", key) }
                                    }
                                }

                                WseSection {
                                    width: contentColumn.width
                                    theme: panel.theme
                                    title: "渲染 / RENDERER"
                                    hint: "切换后自动重启服务。GPU 默认独显；CPU 使用 Mesa llvmpipe，占用更高。"
                                    WseSegmented {
                                        width: parent.width
                                        theme: panel.theme
                                        current: panel.app.renderer
                                        options: [
                                            { key: "gpu", label: "GPU" },
                                            { key: "cpu", label: "CPU" }
                                        ]
                                        onSelected: function(key) { panel.app.setValue("renderer", key) }
                                    }
                                }

                                WseSection {
                                    width: contentColumn.width
                                    theme: panel.theme
                                    title: "呼吸 / BREATH"
                                    hint: "让光晕缓慢起伏；深度和速度都可以调。"
                                    WseToggle {
                                        width: parent.width
                                        theme: panel.theme
                                        label: "呼吸"
                                        hint: "只改变光晕的强度与范围；开启时空闲会以低帧率继续呼吸。"
                                        checked: panel.app.breathing
                                        onToggled: function(value) { panel.app.setValue("breathing", value) }
                                    }
                                    Grid {
                                        width: parent.width
                                        columns: 2
                                        columnSpacing: 18
                                        rowSpacing: 2
                                        WseSlider {
                                            width: (parent.width - 18) / 2
                                            theme: panel.theme
                                            label: "呼吸深度"
                                            from: 0; to: 1; step: 0.01
                                            sourceValue: panel.app.breathDepth
                                            onMoved: function(v) { panel.app.setValue("breathDepth", v) }
                                        }
                                        WseSlider {
                                            width: (parent.width - 18) / 2
                                            theme: panel.theme
                                            label: "呼吸速度"
                                            from: 0.2; to: 3; step: 0.05; suffix: "x"
                                            sourceValue: panel.app.breathSpeed
                                            onMoved: function(v) { panel.app.setValue("breathSpeed", v) }
                                        }
                                    }
                                }

                                Item { width: 1; height: 8 }
                            }
                        }

                        Rectangle {
                            visible: flick.contentHeight > flick.height
                            x: flick.x + flick.width - 3
                            y: flick.y + (flick.height - height) * (flick.contentY / Math.max(1, flick.contentHeight - flick.height))
                            width: 3
                            height: Math.max(24, flick.height * flick.height / Math.max(1, flick.contentHeight))
                            radius: 2
                            color: Qt.rgba(panel.theme.foreground.r, panel.theme.foreground.g, panel.theme.foreground.b, 0.16)
                        }
                    }
                }

                // footer -------------------------------------------------
                Item {
                    id: footer
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 58

                    Rectangle {
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: 1
                        color: panel.theme.border
                    }

                    Column {
                        anchors.left: parent.left
                        anchors.leftMargin: 24
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Text {
                            text: "SUPER + ALT + W 开关    D 设置    0 关闭"
                            color: panel.theme.muted
                            font.family: panel.theme.fontFamily
                            font.pixelSize: 9
                            font.letterSpacing: 0.4
                        }
                        Text {
                            text: panel.app.effectsDir
                            color: panel.theme.dim
                            font.family: panel.theme.fontFamily
                            font.pixelSize: 8
                            elide: Text.ElideMiddle
                            width: 450
                        }
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 20
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8
                        WseButton {
                            theme: panel.theme
                            text: "打开目录"
                            glyph: "▸"
                            onClicked: openDir.running = true
                        }
                        WseButton {
                            theme: panel.theme
                            text: "完成"
                            glyph: "✓"
                            primary: true
                            onClicked: panel.app.settingsOpen = false
                        }
                    }
                }
            }
        }

    Process {
        id: openDir
        command: ["xdg-open", panel.app.effectsDir]
        running: false
    }

    Process {
        id: restartProc
        command: ["systemctl", "--user", "restart", "window-effects.service"]
        running: false
    }
}

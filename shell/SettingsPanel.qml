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
                } else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_3
                           && panel.catalog && panel.catalog.effects.length >= event.key - Qt.Key_0) {
                    panel.app.setValue("effect", panel.catalog.effects[event.key - Qt.Key_1].id)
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
                                        WseSlider {
                                            width: (parent.width - 18) / 2
                                            theme: panel.theme
                                            label: "圆角（-1 跟随系统）"
                                            from: -1; to: 32; step: 1; decimals: 0
                                            sourceValue: panel.app.radius
                                            onMoved: function(v) { panel.app.setValue("radius", v) }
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
                                }

                                WseSection {
                                    width: contentColumn.width
                                    theme: panel.theme
                                    title: "响应 / RESPONSE"
                                    hint: "按键、麦克风和系统音频会改变特效的亮度与密度。"
                                    WseToggle {
                                        width: parent.width
                                        theme: panel.theme
                                        label: "按键脉冲"
                                        hint: "每次按键让特效轻轻一亮；零额外进程。"
                                        checked: panel.app.keyboard
                                        onToggled: function(value) { panel.app.setValue("keyboard", value) }
                                    }
                                    WseToggle {
                                        width: parent.width
                                        theme: panel.theme
                                        label: "麦克风"
                                        hint: "默认关闭；开启后持续读取麦克风音量。"
                                        checked: panel.app.mic
                                        onToggled: function(value) { panel.app.setValue("mic", value) }
                                    }
                                    WseToggle {
                                        width: parent.width
                                        theme: panel.theme
                                        label: "系统音频"
                                        hint: "监听默认输出（音乐、视频、游戏），不采集麦克风。"
                                        checked: panel.app.playback
                                        onToggled: function(value) { panel.app.setValue("playback", value) }
                                    }

                                    Row {
                                        width: parent.width
                                        spacing: 18
                                        WseMeter {
                                            width: (parent.width - 36) / 3
                                            theme: panel.theme
                                            label: "按键"
                                            value: panel.app.reactiveState.keyLevel
                                            tint: "#ffd479"
                                        }
                                        WseMeter {
                                            width: (parent.width - 36) / 3
                                            theme: panel.theme
                                            label: "麦克风"
                                            value: panel.app.reactiveState.micLevel
                                            tint: "#8be7ff"
                                        }
                                        WseMeter {
                                            width: (parent.width - 36) / 3
                                            theme: panel.theme
                                            label: "系统音频"
                                            value: panel.app.reactiveState.playLevel
                                            tint: "#b69bff"
                                        }
                                    }
                                    Row {
                                        width: parent.width
                                        spacing: 18
                                        WseMeter {
                                            width: (parent.width - 36) / 3
                                            theme: panel.theme
                                            label: "低频"
                                            value: panel.app.reactiveState.bass
                                            tint: "#ff9c6b"
                                        }
                                        WseMeter {
                                            width: (parent.width - 36) / 3
                                            theme: panel.theme
                                            label: "中频"
                                            value: panel.app.reactiveState.mid
                                            tint: "#8be7ff"
                                        }
                                        WseMeter {
                                            width: (parent.width - 36) / 3
                                            theme: panel.theme
                                            label: "高频"
                                            value: panel.app.reactiveState.treble
                                            tint: "#d8b6ff"
                                        }
                                    }
                                    Grid {
                                        width: parent.width
                                        columns: 2
                                        columnSpacing: 18
                                        rowSpacing: 2
                                        WseSlider {
                                            width: (parent.width - 18) / 2
                                            theme: panel.theme
                                            label: "按键增益"
                                            from: 0; to: 2; step: 0.01
                                            sourceValue: panel.app.keyGain
                                            onMoved: function(v) { panel.app.setValue("keyGain", v) }
                                        }
                                        WseSlider {
                                            width: (parent.width - 18) / 2
                                            theme: panel.theme
                                            label: "音频增益"
                                            from: 0; to: 3; step: 0.01
                                            sourceValue: panel.app.audioGain
                                            onMoved: function(v) { panel.app.setValue("audioGain", v) }
                                        }
                                        WseSlider {
                                            width: (parent.width - 18) / 2
                                            theme: panel.theme
                                            label: "平滑（越大越慢）"
                                            from: 0; to: 0.95; step: 0.01
                                            sourceValue: panel.app.smoothing
                                            onMoved: function(v) { panel.app.setValue("smoothing", v) }
                                        }
                                    }
                                    Text {
                                        visible: panel.app.reactiveState.audioError.length > 0
                                        text: panel.app.reactiveState.audioError
                                        color: panel.theme.danger
                                        font.family: panel.theme.fontFamily
                                        font.pixelSize: 10
                                        width: parent.width
                                        wrapMode: Text.WordWrap
                                    }
                                }

                                WseSection {
                                    width: contentColumn.width
                                    theme: panel.theme
                                    title: "实时预览 / LIVE PREVIEW"
                                    hint: "滑杆会立即作用到上面的真实窗口；这里同时也是一块试色板。"
                                    Item {
                                        width: parent.width
                                        height: 180
                                        clip: true

                                        Rectangle {
                                            anchors.fill: parent
                                            radius: 12
                                            color: "#060607"
                                            border.width: 1
                                            border.color: panel.theme.border
                                        }

                                        Rectangle {
                                            x: 42; y: 50
                                            width: parent.width - 84
                                            height: 82
                                            radius: 8
                                            color: "#0d0d0f"
                                            border.width: 1
                                            border.color: Qt.rgba(panel.theme.foreground.r, panel.theme.foreground.g, panel.theme.foreground.b, 0.12)
                                            Text {
                                                anchors.centerIn: parent
                                                text: panel.app.winState.class || "focus window"
                                                color: panel.theme.dim
                                                font.family: panel.theme.fontFamily
                                                font.pixelSize: 10
                                            }
                                        }

                                        EffectCanvas {
                                            anchors.fill: parent
                                            effectId: panel.app.effect
                                            effectDir: panel.app.effectDir(panel.app.effect)
                                            meta: panel.app.findEffect(panel.app.effect)
                                            reactive: panel.app.reactiveState
                                            time: panel.app.clock
                                            speed: panel.app.speed
                                            winPos: Qt.vector2d(42, 50)
                                            winSize: Qt.vector2d(parent.width - 84, 82)
                                            radius: 8
                                            thickness: panel.app.thickness
                                            brightness: panel.app.brightness
                                            clarity: panel.app.clarity
                                            density: panel.app.density
                                            effectOpacity: panel.app.effectOpacity
                                            padding: panel.app.padding
                                            edges: panel.app.edgeVector
                                            seed: panel.app.effectSeed
                                            generation: panel.app.effectReload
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
                            text: "SUPER + ALT + W 开关    E 切换    1 / 2 / 3 直选    D 设置"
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

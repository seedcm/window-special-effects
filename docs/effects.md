# 写自己的窗口特效

一个特效就是一个目录：一段 QML 负责声明参数，一段 GLSL 负责画。宿主（Quickshell）把焦点窗口的几何写进 QML 属性，再映射到着色器 uniform。

## 目录结构

    ~/.config/window-effects/effects/<id>/
      effect.qml        # 必需：宿主契约 + ShaderEffect
      shader.frag       # 必需：GLSL ES 310 源码
      shader.frag.qsb   # 必需：qsb 编译产物
      effect.json       # 可选：名称、描述、强调色

effect.json 示例：

    {
      "id": "plasma",
      "name": "等离子",
      "nameEn": "Plasma",
      "description": "青紫色的电弧沿着窗沿游走。",
      "accent": "#b28cff",
      "builtin": false
    }

修改 effect.json 后运行 window-effects rescan，或重启服务。

## 最快流程

    window-effects new-effect plasma --name "等离子"
    $EDITOR ~/.config/window-effects/effects/plasma/shader.frag
    window-effects compile plasma
    window-effects reload
    window-effects effect plasma

new-effect 会复制 templates/effect.qml 和 templates/shader.frag，并把新条目加入 effects/index.json。已经存在的目录不会被覆盖。

## 宿主契约

effect.qml 的根 Item 必须声明下面这些属性。宿主会持续写入它们；你可以只使用其中一部分，但不要改名字。

| 属性 | 类型 | 含义 |
| --- | --- | --- |
| time | real | 秒；已经乘过设置里的“速度” |
| windowPos | vector2d | 窗口左上角在表面内的坐标（逻辑像素） |
| windowSize | vector2d | 窗口宽高（逻辑像素） |
| radius | real | 系统圆角；由宿主从 Hyprland 传入，不是用户设置 |
| thickness | real | 边框宽度 |
| brightness | real | 亮度 |
| clarity | real | 清晰度，越高细节越锐利 |
| density | real | 密集度，控制图案频率 |
| effectOpacity | real | 透明度，0 到 1 |
| motion | string | cw / ccw / left / right / top / bottom |
| breathing | bool | 是否开启呼吸 |
| breathDepth | real | 呼吸深度，0 到 1；默认 0.55，0 等价关闭 |
| breathSpeed | real | 呼吸速度倍率，0.2 到 3 |
| edges | vector4d | 显示边：x=上，y=右，z=下，w=左；1 表示显示 |
| accent | color | 扫光颜色；宿主传用户自定义色，effect.json 的 accent 作默认 |
| padding | real | 光晕范围（表面在窗口外扩的像素） |
| seed | real | 每个特效的固定随机种子 |

最小 effect.qml：

    import QtQuick

    Item {
        id: root
        anchors.fill: parent

        property real time: 0
        property vector2d windowPos: Qt.vector2d(0, 0)
        property vector2d windowSize: Qt.vector2d(1, 1)
        property real radius: 8
        property real thickness: 3
        property real brightness: 1
        property real clarity: 0.6
        property real density: 1
        property real effectOpacity: 0.9
        property string motion: "cw"
        property bool breathing: true
        property real breathDepth: 0.35
        property real breathSpeed: 1.0
        property vector4d edges: Qt.vector4d(1, 1, 1, 1)
        property color accent: "#ffffff"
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

## 着色器要求

Qt 6 的 ShaderEffect 只接受 qsb 编译后的文件。varying 写法已经过时，必须用 Vulkan 风格 GLSL：

    #version 310 es
    precision highp float;

    layout(location = 0) in vec2 qt_TexCoord0;
    layout(location = 0) out vec4 fragColor;

    layout(std140, binding = 0) uniform buf {
      mat4 qt_Matrix;      // 必须第一个
      float qt_Opacity;    // 必须第二个
      vec2 uSize;
      vec2 uWinPos;
      vec2 uWinSize;
      float uRadius;
      float uThickness;
      float uBrightness;
      float uClarity;
      float uDensity;
      float uOpacity;
      float uTime;
      float uBreathDepth;
      float uBreathSpeed;
      float uMotion;
      vec4 uEdges;
      vec4 uAccent;
      float uPad;
      float uSeed;
    };

    void main() {
      vec2 p = qt_TexCoord0 * uSize;
      // ... 你的效果
      fragColor = vec4(0.0);
    }

注意：

- uniform 必须放在 std140 的 uniform block 里；不能有裸 uniform。
- qt_Matrix 和 qt_Opacity 必须是前两个成员；只提供 fragment shader 时，Qt 的内置 vertex shader 依赖这个布局。
- 输出变量叫 fragColor，不再用 gl_FragColor。
- 颜色按预乘 alpha 输出：fragColor = vec4(rgb * a, a)。
- 透明度要乘 qt_Opacity 和 uOpacity。

uniform 的含义和 QML 属性一一对应；uSize 是表面尺寸，不是窗口尺寸。窗口矩形在表面内的位置是 uWinPos + uWinSize。

粗边框建议用高斯/指数衰减的单个 profile，不要用多个 flat smoothstep 叠加；否则边框拉宽时会变成实心画框。覆盖层会自动把 padding 扩到 thickness*2+8，粗边框不会被表面裁切。

## 一个够用的 SDF 骨架

圆角窗口用 signed distance field 最稳：

    float sdRoundBox(vec2 p, vec2 b, float r) {
      vec2 q = abs(p) - b + r;
      return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
    }

    // p: 表面坐标；c: 窗口中心；b: 半宽高
    float d = sdRoundBox(p - c, b, min(uRadius, min(b.x, b.y)));
    // d < 0 在窗口内，d > 0 在窗口外，|d| 是到窗沿的距离

在对噪声采样之前先剪掉窗口内部，能省很多像素：

    if (d < -(uThickness * 2.2 + 2.0) || d > uPad + 8.0) {
      fragColor = vec4(0.0);
      return;
    }

只画一条边时，用 uEdges 和到四条边的距离做遮罩：

    vec2 q = p - uWinPos;
    float f = max(8.0, uThickness * 3.0);
    float mT = 1.0 - smoothstep(0.0, f, abs(q.y));
    float mB = 1.0 - smoothstep(0.0, f, abs(q.y - uWinSize.y));
    float mL = 1.0 - smoothstep(0.0, f, abs(q.x));
    float mR = 1.0 - smoothstep(0.0, f, abs(q.x - uWinSize.x));
    float mask = max(max(uEdges.x * mT, uEdges.z * mB),
                     max(uEdges.w * mL, uEdges.y * mR));
    if (uEdges.x + uEdges.y + uEdges.z + uEdges.w > 3.5) mask = 1.0;

## 编译和重载

修改 shader.frag 后：

    window-effects compile plasma
    window-effects reload
    window-effects effect plasma

window-effects reload 会重启 Quickshell 服务。Qt 会按 URL 缓存 QSB，简单地重建 ShaderEffect 可能仍然读到旧文件；重启是最可靠的重载方式。

qsb 找不到时：

    sudo pacman -S qt6-shadertools

或者让安装脚本从 Arch 包缓存/镜像里取一份到 ~/.local/lib/window-effects/qsb（不需要 root）：

    ./install.sh

如果只改了 effect.qml 的结构（不是着色器），最稳妥的是：

    systemctl --user restart window-effects.service

重启服务会重新读取 .qsb；设置面板会短暂关闭，效果随后自动恢复。

## 调试

- 编译失败时看 qsb 的 stderr；window-effects compile 会原样打印。
- 运行时错误：

    journalctl --user -u window-effects.service -n 80 --no-pager

- 确认 QSB 文件存在且比 frag 新：

    ls -l ~/.config/window-effects/effects/plasma/

- effect.qml 里的属性名必须与宿主契约一致；少一个属性时 Loader 不会报很明显的错，先对照模板。
- 不要读取纹理或网络；这个表面没有 source，只有程序化绘制。
- 避免超过 4 层的 FBM 和逐像素循环；边框只有几十万像素，但 60 fps 下仍要克制。

## 性能建议

- 先算 d，再决定是否采样噪声；窗口中心 80% 的像素应该直接返回。
- 光晕用 exp(-d/k) 或 smoothstep，不要做多次模糊。
- 效果只依赖 uniform，不要在 QML 里逐帧创建对象或字符串。
- 用 uTime 和参数做动态，而不是增加更多层。
- 如果只想画一条 2px 的线，thickness 调小、padding 调小，表面自然更小。

## 分享

把整个 effects/<id> 目录（含 effect.qml、shader.frag、shader.frag.qsb、effect.json）发给别人，放进同一个 effects 目录，运行 window-effects rescan 即可。不要把不可信的 effect.qml 放进你的配置目录：它和普通 QML 一样可以执行代码。

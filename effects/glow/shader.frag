#version 310 es
precision highp float;
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
  mat4 qt_Matrix;
  float qt_Opacity;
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

float sdRoundBox(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + r;
  return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

float edgeMask(vec2 p) {
  vec2 q = p - uWinPos;
  float f = max(8.0, uThickness * 3.0);
  float mT = 1.0 - smoothstep(0.0, f, abs(q.y));
  float mB = 1.0 - smoothstep(0.0, f, abs(q.y - uWinSize.y));
  float mL = 1.0 - smoothstep(0.0, f, abs(q.x));
  float mR = 1.0 - smoothstep(0.0, f, abs(q.x - uWinSize.x));
  float m = max(max(uEdges.x * mT, uEdges.z * mB), max(uEdges.w * mL, uEdges.y * mR));
  if (uEdges.x + uEdges.y + uEdges.z + uEdges.w > 3.5) m = 1.0;
  return m;
}

void main() {
  vec2 p = qt_TexCoord0 * uSize;
  vec2 c = uWinPos + uWinSize * 0.5;
  vec2 b = max(uWinSize * 0.5, vec2(1.0));
  float radius = min(uRadius, min(b.x, b.y));
  float d = sdRoundBox(p - c, b, radius);
  if (d < -(uThickness * 2.2 + 2.0) || d > uPad + 8.0) {
    fragColor = vec4(0.0);
    return;
  }
  float dist = max(d, 0.0);
  vec2 q = (p - c) / b;
  float ang = atan(q.y, q.x);

  // Keep the angular frequency integral. A fractional lobe count makes the
  // highlight jump at atan()'s +/-pi seam (the middle of the left edge).
  float lobes = max(1.0, floor(1.0 + uDensity * 2.0 + 0.5));
  float sharp = 5.0 + uClarity * 10.0;
  // 0 = clockwise, 1 = counter-clockwise, 2..5 = gather toward left/right/top/bottom.
  float direction = (uMotion > 0.5 && uMotion < 1.5) ? -1.0 : 1.0;
  float sweep = pow(0.5 + 0.5 * cos(ang * lobes - uTime * 1.70 * direction + uSeed), sharp);
  // The secondary highlight must travel in the same direction as the primary;
  // the old opposite sign made the glow appear to reverse mid-animation.
  float sweep2 = pow(0.5 + 0.5 * cos(ang * (lobes + 1.0) - uTime * 0.90 * direction + 2.0), sharp * 1.4) * 0.55;
  float motionMask = 1.0;

  if (uMotion > 1.5) {
    // Directional flow: a repeating light wave crosses the border from the
    // opposite edge toward the chosen edge, while that edge also keeps a
    // standing glow so the energy visibly accumulates there.
    float axis = uMotion < 2.5 ? -q.x
               : uMotion < 3.5 ? q.x
               : uMotion < 4.5 ? -q.y : q.y;
    float sideEnergy = smoothstep(-1.0, 1.0, axis);
    float phase = axis * (3.0 + uDensity * 4.0) - uTime * 2.40;
    float motionSharp = 2.5 + uClarity * 4.5;
    float wave = pow(0.5 + 0.5 * cos(phase), motionSharp);
    float wave2 = pow(0.5 + 0.5 * cos(phase * 0.55 + 1.4), motionSharp * 0.75) * 0.45;
    float pulse = max(wave, wave2 * 0.70);
    float side = 0.55 + 0.45 * sideEnergy;
    float targetGlow = smoothstep(0.55, 1.0, axis) * 0.12;
    sweep = clamp(pulse * side + targetGlow, 0.0, 1.25);
    sweep2 = 0.06;
    // Keep only a dim base; the moving pulse must be what the eye follows.
    motionMask = 0.12 + 0.88 * clamp(pulse * side + targetGlow, 0.0, 1.0);
  }
  // A wide border must read as a soft glow, not a solid frame. Gaussian
  // profiles have no flat plateau or hard inner/outer edges.
  float t = max(uThickness, 1.0);
  float breathWave = 0.5 - 0.5 * cos(uTime * max(0.05, uBreathSpeed) * 2.0);
  float breathe = 1.0 - uBreathDepth * 0.70 * breathWave;
  // One soft profile: no bright core, no hard inner/outer edge. Wider
  // borders become a broad low-alpha glow instead of a solid frame.
  float band = exp(-pow(abs(d) / (t * 0.70 + 2.0), 2.0));
  // Glow outward from the window edge; do not paint a frame inside the
  // window content, especially when the border width is large.
  float outside = smoothstep(-1.5, 0.0, d);
  float haloReach = max(8.0, uPad * 0.55 * (1.0 + uBreathDepth * 0.30 * breathWave));
  float halo = exp(-dist / haloReach) * (0.18 + 0.82 * max(sweep, sweep2))
             * smoothstep(-2.0, 0.0, d);
  float thickAtten = 1.0 / (1.0 + t * 0.055);

  // Fade near the layer surface edge. When a window is close to the screen
  // edge the glow would otherwise be clipped by the surface with a hard cut.
  float surfaceFade = smoothstep(0.0, 10.0,
      min(min(p.x, uSize.x - p.x), min(p.y, uSize.y - p.y)));
  float a = (band * outside * (0.70 + 0.40 * sweep)
             + halo * (0.38 + 0.55 * max(sweep, sweep2)))
             * breathe * thickAtten * motionMask * edgeMask(p) * surfaceFade;
  a = clamp(a * uOpacity * qt_Opacity, 0.0, 1.0);

  vec3 col = mix(uAccent.rgb, vec3(1.0), 0.05 + 0.45 * sweep);
  col = mix(col, vec3(1.0), sweep2 * 0.15 + band * 0.10);
  col *= 0.95;
  col *= uBrightness;
  fragColor = vec4(col * a, a);
}

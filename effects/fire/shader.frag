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
  float uLevel;
  float uBass;
  float uMid;
  float uTreble;
  vec4 uEdges;
  vec4 uAccent;
  float uPad;
  float uSeed;
};

float sdRoundBox(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + r;
  return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

float hash21(vec2 p) {
  p = fract(p * vec2(123.34, 456.21));
  p += dot(p, p + 45.32);
  return fract(p.x * p.y);
}

float vnoise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  float a = hash21(i);
  float b = hash21(i + vec2(1.0, 0.0));
  float c = hash21(i + vec2(0.0, 1.0));
  float d = hash21(i + vec2(1.0, 1.0));
  return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
  float v = 0.0;
  float a = 0.5;
  mat2 m = mat2(1.6, 1.2, -1.2, 1.6);
  for (int i = 0; i < 4; i++) {
    v += a * vnoise(p);
    p = m * p;
    a *= 0.5;
  }
  return v;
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
  float energy = clamp(uLevel * 0.55 + uBass * 0.35 + uMid * 0.15, 0.0, 1.25);

  float n1 = fbm(vec2(ang * 2.4 * uDensity + uSeed, dist * 0.055 * uDensity - uTime * 1.85));
  float n2 = fbm(vec2(ang * 5.0 * uDensity - uSeed * 1.7, dist * 0.13 * uDensity - uTime * 2.8) + n1 * 0.7);
  float heat = mix(n1, n2, 0.15 + 0.75 * uClarity);
  heat = smoothstep(0.16, 0.92, heat);

  float reach = uThickness * 2.0 + (6.0 + uPad * 0.55) * (0.18 + heat * 0.95 + energy * 0.5);
  float flame = smoothstep(reach, 0.0, dist) * smoothstep(-uThickness * 2.2, 0.0, d);
  float core = smoothstep(uThickness * 1.35, 0.0, abs(d)) * smoothstep(-uThickness * 2.0, 0.0, d);
  float halo = exp(-dist / max(8.0, uPad * 0.55)) * (0.20 + 0.80 * heat) * smoothstep(-2.0, 0.0, d);
  float ember = pow(fbm(vec2(ang * 9.0 * uDensity, dist * 0.22 * uDensity - uTime * 3.5)), 3.0)
              * smoothstep(0.1, 0.8, heat) * smoothstep(0.0, 0.7, heat)
              * smoothstep(-uThickness * 2.0, 0.0, d);

  float a = (core * 0.95 + flame * heat * 0.90 + halo * 0.55 + ember * 0.45) * edgeMask(p);
  a = clamp(a * uOpacity * qt_Opacity, 0.0, 1.0);

  vec3 col = mix(vec3(0.28, 0.015, 0.0), vec3(1.0, 0.16, 0.01), smoothstep(0.15, 0.60, heat));
  col = mix(col, vec3(1.0, 0.58, 0.12), smoothstep(0.55, 0.90, heat));
  col = mix(col, vec3(1.0, 0.93, 0.62), core * 0.55 + ember * 0.30);
  col *= 0.82 + energy * 0.35;
  col = mix(col, uAccent.rgb, 0.06);
  col *= uBrightness;
  fragColor = vec4(col * a, a);
}

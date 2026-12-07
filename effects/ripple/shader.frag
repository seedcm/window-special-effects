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

  float push = uBass * 7.0 + uLevel * 3.0;
  float wave = sin((dist - push) * 0.20 * uDensity - uTime * 2.30 + ang * 3.4 + uSeed);
  wave += 0.55 * sin((dist - push) * 0.09 * uDensity + uTime * 1.45 - ang * 2.2 + 1.7);
  wave = clamp(0.5 + 0.5 * wave / 1.55, 0.0, 1.0);
  float crest = smoothstep(0.54 - uClarity * 0.10, 0.94, wave);

  float line = smoothstep(uThickness + 2.0, 0.0, abs(d));
  float halo = exp(-dist / max(8.0, uPad * 0.50)) * (0.15 + 0.85 * crest) * smoothstep(-2.0, 0.0, d);
  float shimmer = smoothstep(0.65, 1.0, wave) * smoothstep(0.0, 6.0, dist) * 0.18;

  float a = (line * (0.55 + 0.45 * crest) + halo * 0.65 + shimmer) * edgeMask(p);
  a = clamp(a * uOpacity * qt_Opacity, 0.0, 1.0);

  vec3 col = mix(vec3(0.01, 0.07, 0.18), vec3(0.28, 0.84, 1.0), crest);
  col = mix(col, vec3(0.75, 0.98, 1.0), line * 0.55 + shimmer);
  col += uAccent.rgb * 0.12;
  col *= 0.80 + uLevel * 0.35 + uBass * 0.30;
  col *= uBrightness;
  fragColor = vec4(col * a, a);
}

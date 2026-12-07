#version 310 es
precision highp float;
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

// Qt 6 ShaderEffect: qt_Matrix and qt_Opacity must be the first two members.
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
  float d = sdRoundBox(p - c, b, min(uRadius, min(b.x, b.y)));
  float outside = max(d, 0.0);
  float line = smoothstep(uThickness + 1.5, 0.0, abs(d));
  float halo = exp(-outside / max(8.0, uPad * 0.5)) * step(0.0, d);
  float a = clamp((line * 0.8 + halo * 0.55) * uOpacity * uBrightness, 0.0, 1.0) * qt_Opacity;
  vec3 col = mix(uAccent.rgb, vec3(1.0), line * 0.5) * uBrightness;
  fragColor = vec4(col * a, a);
}

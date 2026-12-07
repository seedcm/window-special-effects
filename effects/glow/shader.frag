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
  float sweep = pow(0.5 + 0.5 * cos(ang * lobes - uTime * 1.70 + uSeed), sharp);
  float sweep2 = pow(0.5 + 0.5 * cos(ang * (lobes + 1.0) + uTime * 0.90 + 2.0), sharp * 1.4) * 0.55;
  float breathe = 0.90 + 0.10 * sin(uTime * 2.10);

  float line = smoothstep(uThickness + 2.0, 0.0, abs(d));
  float halo = exp(-dist / max(8.0, uPad * 0.55)) * (0.18 + 0.82 * max(sweep, sweep2)) * smoothstep(-2.0, 0.0, d);
  float core = smoothstep(uThickness * 1.2, 0.0, abs(d)) * smoothstep(-2.0, 0.0, d);

  // Fade near the layer surface edge. When a window is close to the screen
  // edge the glow would otherwise be clipped by the surface with a hard cut.
  float surfaceFade = smoothstep(0.0, 10.0,
      min(min(p.x, uSize.x - p.x), min(p.y, uSize.y - p.y)));
  float a = (core * 0.55 + line * (0.62 + 0.55 * sweep)
             + halo * (0.38 + 0.55 * max(sweep, sweep2)))
             * breathe * edgeMask(p) * surfaceFade;
  a = clamp(a * uOpacity * qt_Opacity, 0.0, 1.0);

  vec3 col = mix(uAccent.rgb, vec3(1.0), 0.35 + 0.55 * sweep);
  col = mix(col, vec3(0.80, 0.94, 1.0), sweep2 * 0.40 + core * 0.35);
  col *= 0.95;
  col *= uBrightness;
  fragColor = vec4(col * a, a);
}

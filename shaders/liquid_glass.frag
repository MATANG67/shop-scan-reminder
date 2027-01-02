#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uResolution;   // Widget width, height in logical px
uniform vec2 uTouch;        // Normalized touch position (0..1)
uniform float uPress;       // Spring press/drag intensity (0..1)
uniform float uRadius;      // Corner radius in logical px
uniform float uTime;        // Subtle chromatic phase

out vec4 fragColor;

float sdRoundedBox(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + r;
  return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 uv = fragCoord / max(uResolution, vec2(1.0));
  vec2 center = uResolution * 0.5;
  vec2 p = fragCoord - center;

  float r = min(uRadius, min(center.x, center.y));
  float dist = sdRoundedBox(p, center, r);

  if (dist > 0.0) {
    fragColor = vec4(0.0);
    return;
  }

  float edgeDist = -dist;
  float rimBand = exp(-edgeDist * 0.22);

  vec2 lightDir = normalize(vec2(-0.75, -0.85));
  vec2 normalApprox = normalize(p + vec2(0.0001));
  float fresnelLight = clamp(dot(normalApprox, lightDir) * 0.5 + 0.5, 0.0, 1.0);

  float chromaShift = sin(uTime + uv.x * 4.0 + uv.y * 3.0) * 0.5 + 0.5;
  vec3 cyanRim = vec3(0.55, 0.92, 1.0);
  vec3 warmRim = vec3(1.0, 0.88, 0.98);
  vec3 rimColor = mix(cyanRim, warmRim, chromaShift * 0.35);

  float aspect = uResolution.x / max(uResolution.y, 1.0);
  float touchDist = length((uv - uTouch) * vec2(aspect, 1.0));
  float touchGlare = exp(-touchDist * touchDist * (8.0 - 3.0 * uPress)) * (0.14 + 0.28 * uPress);

  float topLeftRim = smoothstep(3.0, 0.0, edgeDist) * (0.18 + 0.50 * fresnelLight);
  float innerGlow = rimBand * (0.08 + 0.12 * fresnelLight);

  vec3 finalRgb = rimColor * (innerGlow + topLeftRim) + vec3(1.0) * touchGlare;
  float alpha = clamp(innerGlow + topLeftRim * 0.72 + touchGlare, 0.0, 0.72);

  fragColor = vec4(finalRgb * alpha, alpha);
}

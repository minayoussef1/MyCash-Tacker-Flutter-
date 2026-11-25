#include <flutter/runtime_effect.glsl>
precision mediump float;

uniform vec2 uSize;
uniform float uStrength;
uniform float uTime;
uniform sampler2D uTexture;

out vec4 fragColor;

// عدسة زجاج: الحواف بتنحني لجوه (انكسار)، مع تموج خفيف ولمعة على الحافة وتشبع بسيط
void main() {
  vec2 frag = FlutterFragCoord().xy;
  vec2 uv = frag / uSize;
  vec2 c = uv - 0.5;

  vec2 q = c * vec2(1.0, 1.6);
  float r = length(q);
  float bulge = smoothstep(0.0, 0.6, r);

  vec2 offset = c * bulge * uStrength;
  offset.x += sin(uv.y * 14.0 + uTime) * 0.006 * uStrength;

  vec2 src = clamp(uv - offset, 0.0, 1.0);
  vec4 col = texture(uTexture, src);

  float rim = smoothstep(0.42, 0.5, r);
  col.rgb += rim * 0.25;

  float l = dot(col.rgb, vec3(0.299, 0.587, 0.114));
  col.rgb = mix(vec3(l), col.rgb, 1.25);

  fragColor = vec4(col.rgb, 1.0);
}

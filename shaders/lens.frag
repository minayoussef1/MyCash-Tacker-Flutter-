#include <flutter/runtime_effect.glsl>
precision mediump float;

uniform vec2 uSize;
uniform float uStrength;
uniform float uTime;
uniform sampler2D uTexture;

out vec4 fragColor;

// عدسة زي نقطة الميّة: انكسار ناعم من النص لحواف محدّبة، من غير أي تموج.
void main() {
  vec2 frag = FlutterFragCoord().xy;
  vec2 uv = frag / uSize;
  vec2 c = uv - 0.5;

  // شكل كبسولة: المسافة بتتصحح حسب نسبة الطول للعرض
  vec2 q = c * vec2(1.0, 1.5);
  float r = length(q);

  // انحناء ناعم: كل ما تقرب من الحافة الإزاحة بتزيد بنعومة (عدسة محدّبة)
  float bulge = smoothstep(0.0, 0.5, r);
  vec2 offset = c * bulge * bulge * uStrength;

  vec2 src = clamp(uv - offset, 0.0, 1.0);
  vec4 col = texture(uTexture, src);

  // لمعة خفيفة على الحافة بس، زي انعكاس الضوء على نقطة الميّة
  float rim = smoothstep(0.40, 0.50, r);
  col.rgb += rim * 0.42;

  // لمعة ضوء ناعمة زي الزجاج
  float spec = pow(max(0.0, 1.0 - length(q - vec2(-0.2, 0.3)) * 2.2), 3.0);
  col.rgb += spec * 0.30;

  // تشبع بسيط
  float l = dot(col.rgb, vec3(0.299, 0.587, 0.114));
  col.rgb = mix(vec3(l), col.rgb, 1.15);

  fragColor = vec4(col.rgb, 1.0);
}

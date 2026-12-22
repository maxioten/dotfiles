#version 440
// Lights a skin exactly like the room in the wallpaper: the indoor part of ~/.config/cute/daynight/dn.frag.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix; float qt_Opacity; float monitor;
    vec4 intMul; vec4 winAdd; vec4 place;       // place = x, y, w, h of this skin inside the whole video frame, 0..1
};
layout(binding = 1) uniform sampler2D source;
layout(binding = 2) uniform sampler2D light;
void main() {
    vec4 s = texture(source, qt_TexCoord0);
    if (s.a < 0.01) { fragColor = vec4(0.0); return; }
    vec3 c = s.rgb / s.a;
    vec3 L = texture(light, place.xy + qt_TexCoord0 * place.zw).rgb;
    vec3 ci = mix(c, vec3(dot(c, vec3(0.3, 0.59, 0.11))), intMul.a);
    vec3 mon = vec3(0.45, 0.65, 1.5);
    vec3 col = ci * intMul.rgb * (1.0 + winAdd.a * L.r) + winAdd.rgb * L.r;
    col += ci * L.g * mon * monitor + L.g * L.g * mon * monitor * 0.04;
    fragColor = vec4(clamp(col, 0.0, 1.0) * s.a, s.a) * qt_Opacity;
}

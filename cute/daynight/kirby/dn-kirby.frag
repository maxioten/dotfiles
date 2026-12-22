#version 440
// Day/night grading for the Kirby lock screen (star window sky + room light).
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 vidScale;
    vec4 up;       // sky ramp: upper sky
    vec4 lo;       // lower sky
    vec4 tl;       // trees (light)
    vec4 td;       // trees (dark)
    vec4 intMul;   // rgb, a = desaturation
    vec4 winAdd;   // rgb added by the daylight, a = how much daylight boosts
    vec4 misc;     // x = origW, y = moon/stars visibility, z = room glow, w = afternoon (0 morning .. 1 afternoon)
    vec4 beamCol;  // rgb sunlight patch colour, a = strength
};
layout(binding = 1) uniform sampler2D src;
layout(binding = 2) uniform sampler2D mask;    // nearest: r window, g sky tone, b 255 moon/stars, 128 lights
layout(binding = 3) uniform sampler2D light;   // linear: r daylight, g warm glow, b TV glow
layout(binding = 4) uniform sampler2D beam;    // linear: r morning patch, g afternoon patch

void main() {
    vec2 uv = qt_TexCoord0;
    vec3 c = texture(src, uv).rgb;
    vec2 vp = 0.5 + (uv - 0.5) * vidScale;
    vec3 m = texture(mask, vp).rgb;
    vec3 L = texture(light, vp).rgb;
    vec3 col;
    if (m.r > 0.5) {
        float t = m.g;
        // sky: zenith -> horizon in 7 pixel-art bands down the star; the art's own two bands stay as a slight shade
        float gy = floor(clamp((vp.y - 0.07) / 0.33, 0.0, 1.0) * 7.0) / 6.0;
        vec3 skyc = mix(up.rgb, lo.rgb, gy) * (t < 0.2 ? 1.05 : 1.0);
        vec3 trees = mix(tl.rgb, td.rgb, clamp((t - 0.8) / 0.2, 0.0, 1.0));
        vec3 ramp = t < 0.6 ? skyc : trees;
        bool moon = m.b > 0.9;
        col = mix(ramp, c, moon ? misc.y : misc.x);
    } else {
        float l = dot(c, vec3(0.3, 0.59, 0.11));
        vec3 ci = mix(c, vec3(l), intMul.a);
        col = ci * intMul.rgb * (1.0 + winAdd.a * L.r) + winAdd.rgb * L.r;
        vec3 warm = vec3(1.0, 0.62, 0.32), tv = vec3(0.55, 0.9, 0.85);
        col += (ci * L.g * warm * 0.55 + L.g * L.g * warm * 0.04) * misc.z;
        col += (ci * L.b * tv * 0.45 + L.b * L.b * tv * 0.03) * misc.z;
        vec2 bm = texture(beam, vp).rg;
        float b = mix(bm.r, bm.g, misc.w) * beamCol.a;
        col += (ci * 1.3 + 0.06) * b * beamCol.rgb;
        if (m.b > 0.4 && m.b < 0.6) col = max(col, c);
    }
    fragColor = vec4(clamp(col, 0.0, 1.0), 1.0) * qt_Opacity;
}

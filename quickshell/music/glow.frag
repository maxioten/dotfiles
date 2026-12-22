#version 440
// light from the TV on the wall: big pixels, only ever adds light (alpha 0), weaker further out
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; vec2 size; vec2 hole; };
layout(binding = 1) uniform sampler2D src;
void main() {
    vec2 px = (floor(qt_TexCoord0 * size / 8.0) + 0.5) * 8.0;
    vec2 d = max(abs(px - size * 0.5) - hole * 0.5, 0.0);
    float far = 1.0 - clamp(length(d) / ((size.x - hole.x) * 0.5), 0.0, 1.0);
    far = floor(far * 5.0 + 0.5) / 5.0;
    vec2 uv = (floor(px / size * vec2(18.0, 10.0)) + 0.5) / vec2(18.0, 10.0);
    vec3 c = vec3(0.0);
    for (int x = -2; x <= 2; x++) for (int y = -2; y <= 2; y++) c += texture(src, clamp(mix(uv, vec2(0.5), 0.25) + vec2(x, y) * 0.05, 0.0, 1.0)).rgb;
    c /= 25.0;
    fragColor = vec4((c * 0.9 + vec3(0.10, 0.04, 0.08)) * far * 0.6, 0.0) * qt_Opacity;
}

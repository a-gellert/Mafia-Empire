#version 140
in mediump vec3 var_normal;
in highp vec3 var_world;
in highp vec3 var_eye;
in mediump vec4 var_color;
in mediump vec4 var_tint;
in mediump float var_fog;
out vec4 out_fragColor;
#include "/art/materials/light.glsl"
uniform fs_house
{
    highp vec4 focus; // xyz: игрок, w: радиус окна в домах, которые его закрывают
};
void main()
{
    vec3 ray = var_world - var_eye;
    float l = length(ray);
    ray /= l;
    float t = dot(focus.xyz - var_eye, ray);
    if (focus.w > 0.0 && t > l + 1.6 && var_world.y > 0.5) {
        float d = length(var_eye + ray * t - focus.xyz) / focus.w;
        float grain = fract(52.9829189 * fract(dot(floor(gl_FragCoord.xy), vec2(0.06711056, 0.00583715))));
        if (d < 1.0 && grain > smoothstep(0.7, 1.0, d)) discard;
    }
    float code = floor(var_color.a + 0.5);
    vec3 n = normalize(var_normal), v = -ray;
    if (dot(n, v) < 0.0) n = -n;
    vec3 col = lit(var_color.rgb, code, n, v) * var_tint.rgb;
    if (code == 4.0) col = mix(col, vec3(1.0, 0.80, 0.42), night.x * var_tint.a * 0.95);
    else col = mix(col, vec3(1.0), var_tint.a);
    out_fragColor = vec4(mix(col, fog_color.rgb, var_fog), 1.0);
}

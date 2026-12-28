#version 140
in mediump vec3 var_normal;
in highp vec3 var_view;
in mediump vec4 var_color;
in mediump vec4 var_tint;
in mediump float var_fog;
out vec4 out_fragColor;
#include "/art/materials/light.glsl"
void main()
{
    vec3 n = normalize(var_normal), v = normalize(var_view);
    if (dot(n, v) < 0.0) n = -n;
    vec3 col = lit(var_color.rgb, floor(var_color.a + 0.5), n, v) * var_tint.rgb;
    col = mix(col, vec3(1.0), var_tint.a);
    out_fragColor = vec4(mix(col, fog_color.rgb, var_fog), 1.0);
}

#version 140
in mediump vec3 var_normal;
in highp vec3 var_world;
in mediump vec4 var_color;
in mediump float var_fog;
out vec4 out_fragColor;
#include "/art/materials/light.glsl"
void main()
{
    vec3 col = lit(var_color.rgb, 7.0, normalize(var_normal), vec3(0.0, 1.0, 0.0));
    // пятна света под фонарями: они стоят по сетке у перекрёстков (src/view/city.lua)
    if (night.x > 0.01) {
        vec2 q = vec2(mod(var_world.x + 26.0, 52.0) - 26.0, mod(var_world.z + 22.0, 44.0) - 22.0);
        float d = length(abs(q) - vec2(7.2, 6.2));
        col += var_color.rgb * vec3(1.0, 0.74, 0.38) * night.x * 0.85 * exp(-d * d * 0.045);
    }
    out_fragColor = vec4(mix(col, fog_color.rgb, var_fog), 1.0);
}

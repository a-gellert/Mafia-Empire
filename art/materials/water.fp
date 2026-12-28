#version 140
in mediump vec3 var_normal;
in highp vec3 var_world;
in mediump vec4 var_color;
in mediump float var_fog;
out vec4 out_fragColor;
uniform fs_uniforms
{
    highp vec4 time;
    mediump vec4 water_deep;
    mediump vec4 water_light;
    mediump vec4 sun_color;
    mediump vec4 fog_color;
};
void main()
{
    vec2 p = var_world.xz;
    float a = sin(p.x * 0.55 + time.x * 0.9 + sin(p.y * 0.35 + time.x * 0.5) * 1.6);
    float b = sin(p.y * 0.9 - time.x * 1.1 + sin(p.x * 0.4 - time.x * 0.4) * 1.9);
    float w = a * b;
    vec3 col = mix(water_deep.rgb, water_light.rgb, 0.25 + 0.2 * w + 0.45 * smoothstep(0.86, 0.95, w));
    out_fragColor = vec4(mix(col * (0.35 + 0.65 * sun_color.rgb), fog_color.rgb, var_fog), 1.0);
}

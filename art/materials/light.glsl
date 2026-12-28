// Общий свет города. Код поверхности приходит в альфе вершины * 7: 0 свечение, 1 краска семьи, 2 вторая краска, 3 тёмная краска, 4 стекло, 5 металл, 6 кожа и лак, 7 матовое.
uniform fs_light
{
    mediump vec4 sun_dir;    // на солнце или луну
    mediump vec4 sun_color;
    mediump vec4 amb_sky;
    mediump vec4 amb_ground;
    mediump vec4 fog_color;
    mediump vec4 night;      // x: 0 день .. 1 ночь
};

vec3 lit(vec3 base, float code, vec3 n, vec3 v)
{
    if (code < 0.5) return base * mix(0.94, 1.25, night.x);
    float nl = dot(n, sun_dir.xyz);
    // мягкая ступенька вместо ровного перехода: рисованный вид
    float k = smoothstep(-0.05, 0.45, nl) * 0.75 + smoothstep(0.45, 0.95, nl) * 0.25;
    vec3 amb = mix(amb_ground.rgb, amb_sky.rgb, n.y * 0.5 + 0.5);
    vec3 col = base * (amb * 0.72 + sun_color.rgb * k * 0.72);
    float fr = 1.0 - max(dot(n, v), 0.0);
    vec3 h = normalize(sun_dir.xyz + v);
    float sp = max(dot(n, h), 0.0);
    if (code > 3.5 && code < 4.5) {
        col = mix(col, amb_sky.rgb, 0.25 + 0.4 * fr * fr) + sun_color.rgb * pow(sp, 60.0) * 0.8;
    } else if (code > 4.5 && code < 5.5) {
        vec3 r = reflect(-v, n);
        vec3 env = mix(amb_ground.rgb * 0.6, amb_sky.rgb * 1.15, smoothstep(-0.15, 0.35, r.y));
        col = base * (env * 0.8 + sun_color.rgb * k * 0.35) + sun_color.rgb * pow(sp, 40.0) * 0.7;
    } else if (code > 5.5 && code < 6.5) {
        col += sun_color.rgb * pow(sp, 26.0) * 0.16;
    } else if (code < 3.5) {
        col += sun_color.rgb * pow(sp, 30.0) * 0.10;
    }
    return col + base * amb_sky.rgb * fr * fr * fr * 0.35;
}

#version 140
in highp vec2 var_local;
in mediump vec2 var_uv;
in mediump vec4 var_tint;
in mediump vec4 var_anim;
out vec4 out_fragColor;
uniform fs_uniforms { highp vec4 time; };
void main()
{
    float a = var_tint.a;
    vec3 c = var_tint.rgb;
    if (var_anim.x < 0.5) {
        if (var_uv.x > var_anim.y) a *= 0.32;
    } else if (var_anim.x < 1.5) {
        float d = length(var_local);
        a *= smoothstep(1.0, 0.45, d);
    }
    out_fragColor = vec4(c * a, a);
}

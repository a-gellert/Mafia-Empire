in highp vec4 position;
in mediump vec3 normal;
in mediump vec4 color;
in highp vec2 texcoord0; // часть, ось x
in highp vec2 texcoord1; // ось y, ось z
in highp mat4 mtx_world;
in mediump vec4 paint1;
in mediump vec4 paint2;
in mediump vec4 tint;    // rgb: свет места, a: белая вспышка
in highp vec4 anim;

mat3 rx(float a) { float s = sin(a), c = cos(a); return mat3(1.0, 0.0, 0.0, 0.0, c, s, 0.0, -s, c); }
mat3 ry(float a) { float s = sin(a), c = cos(a); return mat3(c, 0.0, -s, 0.0, 1.0, 0.0, s, 0.0, c); }
mat3 rz(float a) { float s = sin(a), c = cos(a); return mat3(c, s, 0.0, -s, c, 0.0, 0.0, 0.0, 1.0); }
// движок переворачивает v у текстурных координат
vec3 pivot_of() { return vec3(1.0 - texcoord0.y, texcoord1.x, 1.0 - texcoord1.y); }
vec4 painted(float code)
{
    vec3 c = color.rgb;
    if (code == 1.0) c *= paint1.rgb;
    else if (code == 2.0) c *= paint2.rgb;
    else if (code == 3.0) c *= paint1.rgb * 0.62;
    return vec4(c, code);
}

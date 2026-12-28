#version 140
out vec4 out_fragColor;
uniform fs_uniforms { mediump vec4 shade_color; };
void main() { out_fragColor = shade_color; }

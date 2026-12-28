float haze(vec3 world, vec3 eye)
{
    float l = length(world - eye);
    return clamp((l - fog_params.x) / (fog_params.y - fog_params.x), 0.0, 1.0) * fog_params.z;
}
vec3 eye_of(mat4 view) { return -(view[3].xyz * mat3(view)); }

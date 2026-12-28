"""Материалы с одинаковым набором краски на каждый экземпляр: python -B tools/materials.py -> art/materials/*.material
paint1 — цвет семьи, paint2 — вторая краска, tint — свет места и вспышка, anim — у каждого вида своё (см. *.vp)."""
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "materials"))
VEC = {
    "time": (0, 1, 0, 0), "sun_dir": (-0.62, 0.66, 0.42, 0), "sun_color": (1, 0.9, 0.72, 1), "fog_color": (0.86, 0.78, 0.68, 1), "fog_params": (60, 150, 0.9, 0),
    "amb_sky": (0.66, 0.70, 0.82, 1), "amb_ground": (0.56, 0.46, 0.40, 1), "night": (0, 0, 0, 0), "focus": (0, -100, 0, 0), "shade_color": (0.16, 0.10, 0.24, 0.42),
    "water_deep": (0.16, 0.36, 0.44, 1), "water_light": (0.42, 0.66, 0.68, 1),
}


def const(kind, name):
    if name in ("mtx_view", "mtx_proj"):
        return '%s_constants {\n  name: "%s"\n  type: CONSTANT_TYPE_%s\n}\n' % (kind, name, name[4:].upper().replace("PROJ", "PROJECTION"))
    return '%s_constants {\n  name: "%s"\n  type: CONSTANT_TYPE_USER\n  value {\n    x: %g\n    y: %g\n    z: %g\n    w: %g\n  }\n}\n' % ((kind, name) + VEC[name])


def attr(name, v):
    return ('attributes {\n  name: "%s"\n  semantic_type: SEMANTIC_TYPE_NONE\n  double_values {\n%s  }\n  data_type: TYPE_FLOAT\n  vector_type: VECTOR_TYPE_VEC4\n'
            '  step_function: VERTEX_STEP_FUNCTION_INSTANCE\n}\n') % (name, "".join("    v: %g\n" % q for q in v))


FOG = ["fog_color", "fog_params"]
LIGHT = ["sun_dir", "sun_color", "amb_sky", "amb_ground", "fog_color", "night"]
ONES = [("paint1", (1, 1, 1, 1)), ("paint2", (1, 1, 1, 1)), ("tint", (1, 1, 1, 0)), ("anim", (0, 0, 0, 0))]


def material(name, tag, vs, fs, attrs=(), fp=None):
    s = 'name: "%s"\ntags: "%s"\nvertex_program: "/art/materials/%s.vp"\nfragment_program: "/art/materials/%s.fp"\nvertex_space: VERTEX_SPACE_LOCAL\n' % (name, tag, name, fp or name)
    s += "".join(const("vertex", n) for n in ["mtx_view", "mtx_proj"] + vs) + "".join(const("fragment", n) for n in fs) + "".join(attr(n, v) for n, v in attrs)
    open(os.path.join(ROOT, name + ".material"), "w", newline="\n").write(s)


material("person", "model", ["time"] + FOG, LIGHT, ONES, "solid")
material("car", "model", FOG, LIGHT, ONES, "solid")
material("house", "house", ["time"] + FOG, LIGHT + ["focus"], ONES)
material("ground", "model", FOG, LIGHT)
material("water", "model", FOG, ["time", "water_deep", "water_light", "sun_color", "fog_color"])
material("shade", "shade", [], ["shade_color"])
material("mark", "mark", ["time"], ["time"], ONES[2:])
material("spark", "spark", [], [], ONES[2:3])

"""Люди: крупная голова, широкие плечи, шляпы. Смотрят на +Z, правая рука на -X.
Части: 0 туловище, 1 голова, 2 левая рука, 3 правая, 4 левая нога, 5 правая, 6 пистолет, 7 автомат, 8 дробовик, 9 бита.
Краски: PAINT — костюм (paint1), DARK — он же темнее, LIGHT — цвет семьи (paint2): лента, галстук, платок."""
from kit import *  # noqa: F403

FLESH = rgb("f0b88c")
SHIRT = rgb("fff6e6")
SHOE = rgb("2b2026")
HAIR = rgb("4a2c1e")
HIP, SHO, NECK = 0.62, 1.20, 1.34


def legs(m, code=DARK, color=WHITE, short=False):
    for s, part in ((1, 4), (-1, 5)):
        g = tube([(s * 0.125, HIP + 0.02, 0), (s * 0.135, 0.34, 0.01), (s * 0.135, 0.10, -0.01)], [0.125, 0.105, 0.09], 8, color, code)
        g += ellipsoid((s * 0.14, 0.065, 0.06), (0.095, 0.07, 0.17), 10, 5, SHOE, SKIN)
        m.add(g, part, (s * 0.125, HIP, 0))


def arms(m, sleeve=PAINT, color=WHITE, rolled=False, wide=1.0):
    for s, part in ((1, 2), (-1, 3)):
        x = 0.30 * wide
        g = tube([(s * x, SHO + 0.02, 0), (s * (x + 0.07), 0.98, -0.01), (s * (x + 0.055), 0.80, 0.05)], [0.105 * wide, 0.092 * wide, 0.078 * wide], 8, color, sleeve)
        if rolled:
            g += tube([(s * (x + 0.068), 0.95, 0), (s * (x + 0.055), 0.74, 0.06)], [0.082, 0.072], 8, FLESH, SKIN)
            g += tube([(s * (x + 0.07), 0.97, -0.01), (s * (x + 0.068), 0.93, 0.0)], [0.108, 0.108], 8, color, sleeve)
        else:
            g += tube([(s * (x + 0.056), 0.80, 0.045), (s * (x + 0.053), 0.765, 0.055)], [0.083, 0.083], 8, SHIRT, MATTE)
        g += ellipsoid((s * (x + 0.05), 0.70, 0.07), (0.075, 0.085, 0.08), 8, 5, FLESH, SKIN)
        m.add(g, part, (s * x, SHO, 0))


def guns(m, wide=1.0):
    x = -0.35 * wide
    piv = (-0.30 * wide, SHO, 0)
    dark, wood = rgb("33363f"), rgb("9a5c2c")
    p = rbox((x, 0.55, 0.10), (0.05, 0.27, 0.075), 0.01, dark, METAL) + rbox((x, 0.67, 0.055), (0.045, 0.08, 0.13), 0.01, wood)
    m.add(p, 6, piv)
    t = rbox((x, 0.50, 0.12), (0.07, 0.36, 0.09), 0.012, dark, METAL) + tube([(x, 0.34, 0.13), (x, 0.06, 0.13)], 0.024, 6, dark, METAL)
    t += lathe([(0.115, -0.035), (0.115, 0.035)], 12, dark, METAL, cap0=True, cap1=True).rot(0, 0, 90).move(x, 0.46, 0.02)
    t += rbox((x, 0.79, 0.10), (0.055, 0.26, 0.11), 0.02, wood) + rbox((x, 0.27, 0.10), (0.05, 0.14, 0.07), 0.015, wood)
    m.add(t, 7, piv)
    s = tube([(x - 0.022, 0.62, 0.12), (x - 0.022, 0.04, 0.12)], 0.026, 6, dark, METAL) + tube([(x + 0.022, 0.62, 0.12), (x + 0.022, 0.04, 0.12)], 0.026, 6, dark, METAL)
    s += rbox((x, 0.74, 0.09), (0.06, 0.32, 0.11), 0.02, wood) + rbox((x, 0.36, 0.09), (0.065, 0.2, 0.06), 0.015, wood)
    m.add(s, 8, piv)
    b = lathe([(0.03, 0), (0.028, 0.18), (0.045, 0.45), (0.062, 0.66), (0.05, 0.78), (0.0, 0.8)], 8, rgb("c98a4a"), SKIN, cap0=True).rot(180, 0, 0).move(x, 0.80, 0.08)
    b += tube([(x, 0.80, 0.08), (x, 0.66, 0.08)], 0.036, 6, INK)
    m.add(b, 9, piv)


def torso(kind, wide=1.0):
    g = Geo()
    col, code = WHITE, PAINT
    if kind == "vest":
        g += lathe([(0.20, 0.55), (0.262, 0.62), (0.255, 0.86), (0.30, 1.12), (0.25, 1.27), (0.11, 1.34)], 14, SHIRT, MATTE, sx=wide, sz=0.72 * wide, cap0=True)
        g += lathe([(0.272, 0.66), (0.268, 0.86), (0.312, 1.10), (0.28, 1.2)], 14, col, code, sx=wide, sz=0.73 * wide)
    elif kind == "dress":
        g += lathe([(0.36, 0.42), (0.30, 0.62), (0.20, 0.88), (0.235, 1.10), (0.19, 1.24), (0.09, 1.33)], 14, col, code, sz=0.85, cap0=True)
        g += torus((0, 0.88, 0), 0.20, 0.03, 14, 5, WHITE, LIGHT, sz=0.85)
        return g
    elif kind == "coat":
        g += lathe([(0.33, 0.30), (0.29, 0.62), (0.262, 0.88), (0.325, 1.14), (0.27, 1.28), (0.12, 1.35)], 14, col, code, sx=wide, sz=0.74 * wide, cap0=True)
    else:
        g += lathe([(0.27, 0.50), (0.275, 0.64), (0.252, 0.88), (0.318, 1.13), (0.262, 1.27), (0.115, 1.34)], 14, col, code, sx=wide, sz=0.72 * wide, cap0=True)
    z = 0.236 * wide
    if kind in ("suit", "coat"):
        # рубашка клином, галстук и лацканы
        g += poly([(-0.11, 1.26), (0, 0.93), (0.11, 1.26)], z + 0.004, SHIRT).deform(lambda v: V(v.x, v.y, v.z - 0.10 * max(0.0, (v.y - 1.0) / 0.3) ** 2 * 0.9))
        g += poly([(-0.035, 1.22), (-0.045, 1.02), (0, 0.95), (0.045, 1.02), (0.035, 1.22)], z + 0.012, WHITE, LIGHT).deform(lambda v: V(v.x, v.y, v.z - 0.09 * max(0.0, (v.y - 1.0) / 0.3) ** 2 * 0.9))
        for s in (-1, 1):
            g += poly([(s * 0.10, 1.29), (s * 0.18, 1.16), (s * 0.13, 1.13), (s * 0.005, 0.90), (s * 0.02, 0.97)], z + 0.016, WHITE, DARK).deform(lambda v: V(v.x, v.y, v.z - 0.10 * max(0.0, (v.y - 1.0) / 0.3) ** 2 - abs(v.x) * 0.22))
            for y in (0.84, 0.74):
                g += ellipsoid((s * 0.075, y, z - 0.012), (0.02, 0.02, 0.014), 6, 3, GOLD, METAL)
        g += rbox((0.17, 1.08, z - 0.055), (0.07, 0.035, 0.03), 0.005, WHITE, LIGHT).rot(0, 24, 0, (0.17, 1.08, z - 0.055))
    elif kind == "vest":
        g += poly([(-0.035, 1.26), (-0.05, 1.08), (0, 1.0), (0.05, 1.08), (0.035, 1.26)], z + 0.004, WHITE, LIGHT).deform(lambda v: V(v.x, v.y, v.z - 0.06 * max(0.0, (v.y - 1.05) / 0.2)))
        for y in (0.94, 0.84, 0.74):
            g += ellipsoid((0, y, z - 0.028), (0.02, 0.02, 0.014), 6, 3, GOLD, METAL)
    elif kind == "uniform":
        for y in (1.10, 0.99, 0.79):
            for s in (-1, 1):
                g += ellipsoid((s * 0.06, y, z - 0.012), (0.018, 0.018, 0.014), 6, 3, GOLD, METAL)
        g += lathe([(0.268, 0.855), (0.268, 0.915)], 14, INK, SKIN, sz=0.74) + rbox((0, 0.885, z - 0.03), (0.08, 0.07, 0.03), 0.008, GOLD, METAL)
        g += ellipsoid((0.14, 1.10, z - 0.03), (0.045, 0.05, 0.02), 6, 4, GOLD, METAL)
    return g


def head(hat, face="", hair=HAIR):
    g = ellipsoid((0, 1.585, 0.0), (0.245, 0.265, 0.24), 16, 10, FLESH, SKIN)
    g += tube([(0, 1.30, 0), (0, 1.42, 0)], 0.09, 8, FLESH, SKIN)
    g += ellipsoid((0, 1.555, 0.25), (0.05, 0.045, 0.06), 8, 5, shade(FLESH, 0.93), SKIN)
    for s in (-1, 1):
        g += ellipsoid((s * 0.092, 1.625, 0.205), (0.052, 0.062, 0.035), 8, 6, WHITE, SKIN)
        g += ellipsoid((s * 0.086, 1.62, 0.236), (0.024, 0.032, 0.014), 8, 5, INK, SKIN)
        g += rbox((s * 0.095, 1.705, 0.222), (0.115, 0.026, 0.03), 0.008, hair).rot(0, 0, s * (-9 if face != "soft" else 8), (s * 0.095, 1.705, 0.222))
        g += ellipsoid((s * 0.245, 1.575, 0.0), (0.035, 0.06, 0.045), 8, 5, FLESH, SKIN)
    if face == "moustache":
        for s in (-1, 1):
            g += ellipsoid((s * 0.05, 1.492, 0.232), (0.066, 0.024, 0.03), 8, 4, hair).rot(0, 0, s * -10, (0, 1.49, 0.23))
    elif face == "stubble":
        g += ellipsoid((0, 1.485, 0.05), (0.205, 0.14, 0.195), 12, 6, shade(FLESH, 0.72), SKIN, lat1=25)
    if face == "soft":
        g += ellipsoid((0, 1.475, 0.222), (0.05, 0.02, 0.02), 8, 4, rgb("c23a3a"), SKIN)
        g += ellipsoid((0, 1.56, -0.05), (0.275, 0.25, 0.235), 14, 8, hair, SKIN)
    else:
        g += ellipsoid((0, 1.62, -0.035), (0.252, 0.25, 0.225), 14, 8, hair, MATTE, lat0=-28)
        g += quad(-0.05, 1.462, 0.05, 1.474, 0.228, shade(FLESH, 0.55))
    # ---- шляпы
    if hat == "fedora":
        g += lathe([(0.0, 1.735), (0.40, 1.715), (0.425, 1.73), (0.40, 1.742), (0.26, 1.765)], 18, WHITE, PAINT, sz=1.08).deform(lambda v: V(v.x, v.y + (0.05 if abs(v.x) > 0.3 else 0) - (0.035 if v.z > 0.3 else 0), v.z))
        g += lathe([(0.262, 1.75), (0.258, 1.82)], 16, WHITE, LIGHT, sz=1.05)
        g += lathe([(0.255, 1.82), (0.24, 1.94), (0.20, 1.995), (0.06, 1.955), (0, 1.95)], 16, WHITE, PAINT, sz=1.05).deform(lambda v: V(v.x * (0.72 if v.z > 0.05 and v.y > 1.88 else 1), v.y, v.z))
    elif hat == "cap":
        g += ellipsoid((0, 1.76, -0.02), (0.30, 0.13, 0.30), 14, 6, WHITE, PAINT, lat0=-25)
        g += ellipsoid((0, 1.725, 0.20), (0.19, 0.03, 0.16), 12, 4, WHITE, DARK).rot(10, 0, 0, (0, 1.72, 0.1)) + ellipsoid((0, 1.89, -0.02), (0.03, 0.02, 0.03), 6, 3, WHITE, LIGHT)
    elif hat == "bowler":
        g += lathe([(0.0, 1.73), (0.33, 1.715), (0.35, 1.735), (0.26, 1.75)], 16, WHITE, PAINT, sz=1.1) + lathe([(0.262, 1.745), (0.258, 1.80)], 16, WHITE, LIGHT, sz=1.05)
        g += lathe([(0.256, 1.80), (0.245, 1.89), (0.18, 1.965), (0, 1.99)], 16, WHITE, PAINT, sz=1.05)
    elif hat == "cop":
        g += lathe([(0.25, 1.72), (0.262, 1.80)], 16, INK, SKIN) + lathe([(0.262, 1.80), (0.335, 1.88), (0.31, 1.92), (0, 1.935)], 16, WHITE, PAINT)
        g += ellipsoid((0, 1.735, 0.22), (0.17, 0.022, 0.13), 12, 4, INK, SKIN).rot(14, 0, 0, (0, 1.73, 0.15)) + ellipsoid((0, 1.845, 0.29), (0.05, 0.055, 0.025), 6, 4, GOLD, METAL)
    elif hat == "cloche":
        g += lathe([(0.33, 1.655), (0.285, 1.70), (0.275, 1.80), (0.21, 1.915), (0, 1.96)], 16, WHITE, PAINT, sz=1.02) + lathe([(0.289, 1.70), (0.284, 1.755)], 16, WHITE, LIGHT, sz=1.02)
        g += ellipsoid((0.27, 1.74, 0.09), (0.05, 0.06, 0.06), 8, 5, WHITE, LIGHT)
    return g


def man(body, hat, face, wide=1.0, hair=HAIR, armed=True):
    m = Model()
    m.add(torso(body, wide))
    m.add(head(hat, face, hair), 1, (0, NECK, 0))
    if body == "dress":
        for s, part in ((1, 4), (-1, 5)):
            g = tube([(s * 0.09, HIP, 0), (s * 0.09, 0.10, 0)], [0.075, 0.055], 8, FLESH, SKIN) + ellipsoid((s * 0.09, 0.06, 0.05), (0.065, 0.06, 0.13), 8, 4, WHITE, LIGHT)
            m.add(g, part, (s * 0.09, HIP, 0))
        arms(m, PAINT, WHITE, True, 0.82)
    else:
        legs(m)
        arms(m, MATTE if body == "vest" else PAINT, SHIRT if body == "vest" else WHITE, body == "vest", wide)
    if armed:
        guns(m, wide)
    return m


LIST = [
    ("p_boss", lambda: man("coat", "fedora", "moustache")),
    ("p_suit", lambda: man("suit", "fedora", "")),
    ("p_vest", lambda: man("vest", "cap", "stubble", hair=rgb("7a4522"))),
    ("p_big", lambda: man("suit", "bowler", "stubble", 1.18)),
    ("p_cop", lambda: man("uniform", "cop", "moustache")),
    ("p_woman", lambda: man("dress", "cloche", "soft", hair=rgb("5a2f1c"), armed=False)),
    ("p_man", lambda: man("suit", "bowler", "moustache", hair=rgb("6a6a70"), armed=False)),
]


def build():
    for name, fn in LIST:
        a = fn().pack(0.3, 0.5, 50.0, None)
        save("people", name, "person", a, 1 / 1024)

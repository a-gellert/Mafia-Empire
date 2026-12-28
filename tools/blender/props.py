"""Мелочи улицы, метки и эффекты."""
from kit import *  # noqa: F403

LEAF = rgb("5f9a4c")


def tree():
    m = Model()
    g = tube([(0, 0, 0), (0.05, 1.2, 0), (0, 2.2, 0.05)], [0.2, 0.14, 0.1], 7, WOOD_D)
    for x, y, z, r, k in ((0, 3.3, 0, 1.35, 1.0), (0.75, 2.75, 0.3, 0.9, 0.9), (-0.7, 2.85, -0.2, 0.95, 0.94), (0.1, 4.2, 0.1, 0.9, 1.1)):
        g += ellipsoid((x, y, z), (r, r * 0.86, r), 10, 6, shade(LEAF, k))
    return m.add(g)


def poplar():
    g = tube([(0, 0, 0), (0, 1.0, 0)], 0.13, 6, WOOD_D) + lathe([(0.0, 0.7), (0.75, 1.3), (0.85, 2.4), (0.6, 4.0), (0.25, 5.2), (0, 5.6)], 9, rgb("4d8a4a"))
    return Model().add(g)


def bush():
    return Model().add(ellipsoid((0, 0.4, 0), (0.75, 0.55, 0.6), 9, 5, shade(LEAF, 0.92)) + ellipsoid((0.5, 0.32, 0.2), (0.45, 0.4, 0.4), 8, 5, LEAF))


def lamp():
    g = lathe([(0.2, 0), (0.22, 0.3), (0.09, 0.45), (0.065, 3.3)], 8, rgb("35403f"), SKIN, cap0=True)
    for s in (-1, 1):
        g += tube([(0, 3.2, 0), (s * 0.35, 3.5, 0), (s * 0.55, 3.35, 0)], 0.035, 5, rgb("35403f")) + ellipsoid((s * 0.55, 3.2, 0), (0.19, 0.21, 0.19), 8, 6, rgb("fff0b8"), GLOW) + lathe([(0.17, 3.36), (0, 3.52)], 8, rgb("35403f")).move(s * 0.55)
    return Model().add(g)


def bench():
    g = Geo()
    for k in range(3):
        g += box(-0.9, 0.46, -0.24 + k * 0.17, 0.9, 0.52, -0.10 + k * 0.17, WOOD)
    for k in range(2):
        g += box(-0.9, 0.68 + k * 0.19, -0.33, 0.9, 0.82 + k * 0.19, -0.27, WOOD)
    for x in (-0.75, 0.75):
        g += box(x - 0.04, 0, -0.3, x + 0.04, 0.46, 0.24, INK) + box(x - 0.04, 0.46, -0.34, x + 0.04, 1.05, -0.27, INK)
    return Model().add(g)


def hydrant():
    c = rgb("d8433a")
    return Model().add(lathe([(0.17, 0), (0.13, 0.08), (0.13, 0.5), (0.17, 0.55), (0.1, 0.72), (0, 0.78)], 9, c, SKIN) + tube([(-0.22, 0.42, 0), (0.22, 0.42, 0)], 0.065, 6, c, SKIN))


def mailbox():
    g = box(-0.2, 0, -0.15, -0.14, 0.4, 0.15, INK) + box(0.14, 0, -0.15, 0.2, 0.4, 0.15, INK) + rbox((0, 0.75, 0), (0.5, 0.75, 0.42), 0.12, rgb("3d6a9a"), SKIN) + quad(-0.16, 0.92, 0.16, 0.98, 0.215, INK)
    return Model().add(g)


def crates():
    g = Geo()
    for x, y, z, s in ((0, 0, 0, 0.9), (0.95, 0, 0.1, 0.8), (0.35, 0.9, 0, 0.7)):
        g += rbox((x, y + s / 2, z), (s, s, s), 0.03, rgb("b98652"))
        g += box(x - s / 2 - 0.015, y + s * 0.42, z - s / 2 - 0.015, x + s / 2 + 0.015, y + s * 0.56, z + s / 2 + 0.015, WOOD, MATTE, "xXZz")
    return Model().add(g)


def barrels():
    g = Geo()
    for x, z in ((0, 0), (0.85, 0.15)):
        g += lathe([(0.33, 0), (0.41, 0.45), (0.33, 0.9)], 10, rgb("8a5a35"), cap0=True, cap1=True).move(x, 0, z) + lathe([(0.392, 0.2), (0.4, 0.27)], 10, INK).move(x, 0, z) + lathe([(0.4, 0.63), (0.392, 0.7)], 10, INK).move(x, 0, z)
    return Model().add(g)


def bin_():
    return Model().add(lathe([(0.24, 0), (0.29, 0.75), (0.32, 0.76)], 10, STEEL, METAL, cap0=True) + ellipsoid((0, 0.77, 0), (0.31, 0.13, 0.31), 10, 4, STEEL, METAL, lat0=0) + tube([(-0.08, 0.92, 0), (0.08, 0.92, 0)], 0.025, 4, INK))


def fence():
    g = box(-3, 0.35, -0.03, 3, 0.45, 0.03, INK) + box(-3, 1.05, -0.03, 3, 1.15, 0.03, INK)
    for k in range(13):
        g += box(-3 + k * 0.5 - 0.03, 0, -0.03, -3 + k * 0.5 + 0.03, 1.35, 0.03, INK, MATTE, "xXzZ")
    return Model().add(g)


def boat():
    hull = []
    for z, w, y in ((-7, 1.6, 0.2), (-5, 2.2, 0), (1, 2.3, 0), (5, 1.5, 0.3), (7.5, 0.1, 0.9)):
        hull.append([V(-w, 1.6 + y, z), V(-w * 0.75, 0, z), V(w * 0.75, 0, z), V(w, 1.6 + y, z)])
    g = loft(hull, rgb("7a2e2a"), MATTE, closed=False) + loft([[p + V(0, 0.02, 0) for p in (r[0], r[3])] for r in hull], WOOD, MATTE, closed=False)
    g += loft([[r[0], r[0] + V(0, 0.4, 0)] for r in hull], TRIM_, MATTE, closed=False) + loft([[r[3], r[3] + V(0, 0.4, 0)] for r in hull], TRIM_, MATTE, closed=False)
    g += rbox((0, 2.7, -3.4), (2.6, 2.0, 3.2), 0.1, TRIM_) + box(-1.5, 3.7, -5.2, 1.5, 3.85, -1.6, ROOF_) + lathe([(0.5, 3.8), (0.45, 5.8)], 10, rgb("d8433a"), cap1=True).move(0, 0, -3.8) + lathe([(0.51, 5.2), (0.5, 5.5)], 10, INK).move(0, 0, -3.8)
    for x in (-0.8, 0.8):
        g += quad(x - 0.4, 2.6, x + 0.4, 3.3, -1.78, rgb("8fb6c4"), GLASS)
    return Model().add(g)


TRIM_, ROOF_ = rgb("e9dcc0"), rgb("5a5058")


def ring():
    """Круг захвата: uv.x — угол 0..1, uv.y — 0 внутри, 1 снаружи; шейдер красит долю."""
    g = Geo()
    n = 64
    for i in range(n):
        a, b = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
        k = len(g.v)
        for r, t in ((0.90, a), (1.0, a), (1.0, b), (0.90, b)):
            g.v.append(V(math.sin(t) * r, 0, -math.cos(t) * r))
        g.f.append(((k, k + 1, k + 2, k + 3), WHITE, MATTE))
    a = arrays(g)
    uv = []
    for i in range(len(a["pos"])):
        x, _, z = a["pos"][i]
        q = math.atan2(x, -z) / (2 * math.pi) % 1.0
        uv.append((q, 0.0 if math.hypot(x, z) < 0.95 else 1.0))
    a["uv"] = np.array(uv, np.float32)
    # последний шаг круга замыкается единицей, а не нулём
    for t in a["tri"]:
        if a["uv"][t, 0].max() > 0.9:
            for v in t:
                if a["uv"][v, 0] < 0.1:
                    a["uv"][v, 0] = 1.0
    a["uv1"] = a["uv"]
    return a


def fx_mesh(g):
    a = arrays(g)
    a["uv1"] = a["uv"]
    return a


def build():
    for name, fn in (("tree", tree), ("poplar", poplar), ("bush", bush), ("lamp", lamp), ("bench", bench), ("hydrant", hydrant), ("mailbox", mailbox), ("crates", crates), ("barrels", barrels), ("bin", bin_), ("fence", fence), ("boat", boat)):
        save("props", "o_" + name, "house", fn().pack(0.7, 0.5, 45.0), 1 / 512)
    save("fx", "f_ring", "mark", ring(), 1 / 512)
    save("fx", "f_disc", "mark", fx_mesh(disc(0, 0, 0, 1, 24, WHITE, MATTE, "y")), 1 / 512)
    arrow = poly([(0, 0), (0.55, 0.75), (0.22, 0.75), (0.22, 1.5), (-0.22, 1.5), (-0.22, 0.75), (-0.55, 0.75)], 0.12, WHITE)
    solid = Geo().add(arrow).add(arrow.copy().move(0, 0, -0.24))
    n = 7
    for i in range(n):
        solid.f.append(((i, (i + 1) % n, (i + 1) % n + n, i + n), shade(WHITE, 0.72), MATTE))
    save("fx", "f_arrow", "spark", fx_mesh(solid), 1 / 512)
    save("fx", "f_tracer", "spark", fx_mesh(box(-0.03, -0.03, 0, 0.03, 0.03, 1, WHITE)), 1 / 512)
    save("fx", "f_puff", "spark", fx_mesh(ellipsoid((0, 0, 0), (0.5, 0.5, 0.5), 8, 5, WHITE)), 1 / 512)
    star = Geo()
    for k in range(3):
        p = [(math.cos(math.radians(j * 45)) * (0.5 if j % 2 == 0 else 0.16), math.sin(math.radians(j * 45)) * (0.5 if j % 2 == 0 else 0.16)) for j in range(8)]
        star += poly(p, 0, WHITE).rot(0, k * 60, 0)
    save("fx", "f_star", "spark", fx_mesh(star), 1 / 512)
    save("fx", "f_coin", "spark", fx_mesh(lathe([(0.0, -0.05), (0.3, -0.05), (0.3, 0.05), (0, 0.05)], 12, WHITE).rot(90, 0, 0) + disc(0, 0, 0.056, 0.2, 10, shade(WHITE, 0.8)) + disc(0, 0, -0.056, 0.2, 10, shade(WHITE, 0.8))), 1 / 512)

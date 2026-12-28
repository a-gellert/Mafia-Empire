"""Машины 30-х. Смотрят на +Z. Части: 0 кузов, 1 переднее левое колесо, 2 переднее правое, 3 и 4 задние.
Краски: PAINT — кузов (paint1), DARK — крылья, LIGHT — полоса цвета семьи (paint2)."""
from kit import *  # noqa: F403

TIRE, WALL = rgb("26232b"), rgb("f4ecd8")
GLS = rgb("a9d4e2")
CHROME = rgb("d9dce2")


def wheel(r, w, white=True):
    g = lathe([(r * 0.62, -w / 2), (r * 0.94, -w / 2), (r, -w * 0.3), (r, w * 0.3), (r * 0.94, w / 2), (r * 0.62, w / 2)], 16, TIRE, SKIN)
    for s in (-1, 1):
        g += disc(0, s * w * 0.46, 0, r * 0.70, 14, WALL if white else rgb("6b5a48"), MATTE, "y")
        g += lathe([(r * 0.42, 0), (r * 0.34, 0.05), (0, 0.065)], 10, CHROME, METAL).scale(1, s, 1).move(0, s * w * 0.46, 0)
        for k in range(4):
            a = k * math.pi / 2
            g += rbox((math.cos(a) * r * 0.55, s * w * 0.475, math.sin(a) * r * 0.55), (0.07, 0.02, 0.07), 0.005, rgb("8a8078"))
    return g.rot(0, 0, 90)


def fender(x, y, z, r, w, a0, a1, tail=0.0):
    """Крыло дугой над колесом."""
    rings = []
    n = 9
    for i in range(n + 1):
        a = math.radians(lerp(a0, a1, i / n))
        cy, cz = y + math.sin(a) * r, z + math.cos(a) * r
        if i == n and tail:
            cz -= tail
        nx = V(0, math.sin(a), math.cos(a))
        c = V(x, cy, cz)
        k = 0.75 + 0.25 * math.sin(math.pi * i / n)
        rings.append([c + V(-w / 2, 0, 0) - nx * 0.05, c + V(-w * 0.42 * k, 0, 0) + nx * 0.05, c + V(0, 0, 0) + nx * 0.09, c + V(w * 0.42 * k, 0, 0) + nx * 0.05, c + V(w / 2, 0, 0) - nx * 0.05])
    return loft(rings, WHITE, DARK, closed=False)


def body(L, W, hood, cabin, top, wr, open_top=False, taxi=False, trunk=0.5, cop=False):
    """L — длина базы, W — ширина кузова, hood — длина капота, cabin — длина кабины, top — высота крыши."""
    g = Geo()
    base, belt = 0.42, 0.98
    zf = L / 2 + 0.30             # решётка
    zc = zf - hood                # лобовое стекло
    zr = zc - cabin               # зад кабины
    # капот сужается к решётке
    rings = []
    for z, w, y1 in ((zc, W * 0.86, belt + 0.10), (lerp(zc, zf, 0.5), W * 0.70, belt + 0.07), (zf, W * 0.50, belt)):
        hw = w / 2
        rings.append([V(-hw, base, z), V(-hw, y1 - 0.14, z), V(-hw * 0.72, y1, z), V(0, y1 + 0.05, z), V(hw * 0.72, y1, z), V(hw, y1 - 0.14, z), V(hw, base, z)])
    g += loft(rings, WHITE, PAINT, closed=False)
    g += rbox((0, (base + belt) / 2 + 0.02, zf + 0.01), (W * 0.46, belt - base, 0.10), 0.05, CHROME, METAL)
    for k in range(5):
        x = (k - 2) * W * 0.078
        g += quad(x - 0.018, base + 0.06, x + 0.018, belt - 0.06, zf + 0.065, INK)
    g += ellipsoid((0, belt + 0.10, zf - 0.02), (0.035, 0.09, 0.06), 6, 4, GOLD, METAL)
    for s in (-1, 1):
        for k in range(4):
            g += rbox((s * (W * 0.40 - k * 0.022), 0.78, zc + 0.24 + k * hood * 0.16), (0.02, 0.2, 0.05), 0.004, INK)
    # кабина
    g += rbox((0, (base + belt) / 2, (zc + zr) / 2), (W, belt - base + 0.06, cabin + 0.04), 0.10, WHITE, PAINT)
    g += rbox((0, belt - 0.02, (zc + zr) / 2), (W + 0.03, 0.07, cabin + 0.06), 0.02, WHITE, LIGHT)
    if open_top:
        g += rbox((0, belt + 0.03, (zc + zr) / 2 - 0.05), (W * 0.8, 0.06, cabin * 0.72), 0.02, rgb("6a3a2a"), SKIN)
        g += rbox((0, belt + 0.16, zr + 0.22), (W * 0.76, 0.34, 0.16), 0.06, rgb("8a4a30"), SKIN)
        g += rbox((0, belt + 0.22, zc - 0.02), (W * 0.82, 0.36, 0.05), 0.02, GLS, GLASS).rot(-16, 0, 0, (0, belt, zc))
        g += tube([(-W * 0.42, belt, zc), (-W * 0.42, belt + 0.42, zc - 0.12), (W * 0.42, belt + 0.42, zc - 0.12), (W * 0.42, belt, zc)], 0.022, 6, CHROME, METAL)
        g += torus((0, 0, 0), 0.15, 0.018, 12, 4, INK).rot(62, 0, 0).move(-W * 0.2, belt + 0.16, zc - 0.32)
    else:
        mid = (zc + zr) / 2
        h = top - belt
        g += rbox((0, belt + h / 2, mid - 0.03), (W * 0.93, h, cabin * 0.94), 0.13, WHITE, PAINT, 0.93)
        g += rbox((0, top + 0.01, mid - 0.03), (W * 0.84, 0.09, cabin * 0.86), 0.04, WHITE, DARK)
        g += rbox((0, belt + h * 0.50, zc - 0.045), (W * 0.74, h * 0.56, 0.06), 0.02, GLS, GLASS).rot(-5, 0, 0, (0, belt, zc))
        g += rbox((0, belt + h * 0.54, zr + 0.03), (W * 0.42, h * 0.36, 0.07), 0.02, GLS, GLASS)
        n = max(1, round(cabin / 0.85))
        for s in (-1, 1):
            for k in range(n):
                z = zc - 0.14 - (k + 0.5) * (cabin - 0.28) / n
                g += rbox((s * W * 0.452, belt + h * 0.48, z), (0.05, h * 0.50, (cabin - 0.28) / n - 0.14), 0.015, GLS, GLASS)
                g += quad(-0.01, 0, 0.01, 0.46, 0, INK).rot(0, 90 * s, 0).move(s * (W / 2 + 0.012), base + 0.05, z - (cabin - 0.28) / n / 2)
                g += rbox((s * (W / 2 + 0.03), 0.84, z + 0.14), (0.05, 0.035, 0.13), 0.01, CHROME, METAL)
    # багажник
    if trunk:
        g += ellipsoid((0, base + 0.14, zr + 0.02), (W * 0.42, belt - base - 0.10, trunk), 14, 8, WHITE, PAINT, power=3.0, vpower=2.6)
        sp = lathe([(0.20, -0.06), (0.30, -0.06), (0.32, 0), (0.30, 0.06), (0.20, 0.06)], 14, TIRE, SKIN) + disc(0, -0.05, 0, 0.21, 12, CHROME, METAL, "y")
        g += sp.rot(82, 0, 0).move(0, 0.78, zr - trunk - 0.05)
    # подножки, фары, бампер
    for s in (-1, 1):
        g += rbox((s * (W / 2 + 0.13), 0.33, 0), (0.30, 0.06, L * 0.62), 0.02, rgb("4a4048"), SKIN)
        g += fender(s * (W / 2 + 0.10), wr, L / 2, wr + 0.13, 0.40, -8, 170, 0.14)
        g += fender(s * (W / 2 + 0.10), wr, -L / 2, wr + 0.13, 0.40, 10, 188)
        g += ellipsoid((s * W * 0.40, 0.88, zf - 0.02), (0.135, 0.135, 0.17), 10, 6, CHROME, METAL)
        g += disc(s * W * 0.40, 0.88, zf + 0.135, 0.105, 10, rgb("fff2b0"), GLOW)
        g += disc(s * (W / 2 + 0.02), 0.62, zr - trunk * 0.72 - 0.02, 0.05, 8, rgb("ff4a3a"), GLOW)
    g += tube([(-W * 0.58, 0.40, zf + 0.10), (-W * 0.3, 0.40, zf + 0.20), (W * 0.3, 0.40, zf + 0.20), (W * 0.58, 0.40, zf + 0.10)], 0.045, 6, CHROME, METAL)
    g += tube([(-W * 0.56, 0.42, zr - trunk - 0.02), (W * 0.56, 0.42, zr - trunk - 0.02)], 0.045, 6, CHROME, METAL)
    g += box(-W * 0.36, 0.30, -L / 2, W * 0.36, 0.44, L / 2, INK, MATTE)
    return g, (zf, zc, zr)


def assemble(g, L, W, wr, ww=0.20, white=True):
    m = Model().add(g)
    for s, z, part in ((1, L / 2, 1), (-1, L / 2, 2), (1, -L / 2, 3), (-1, -L / 2, 4)):
        p = (s * (W / 2 + 0.10), wr, z)
        m.add(wheel(wr, ww, white).move(*p), part, p)
    return m


def jalopy():
    g, (zf, zc, zr) = body(2.0, 1.22, 0.86, 1.30, 1.72, 0.40, trunk=0.0)
    g += box(-0.42, 0.5, zr - 0.42, 0.42, 0.86, zr, WOOD, MATTE) + rbox((0, 0.93, zr - 0.2), (0.6, 0.2, 0.34), 0.03, rgb("a06a3a"), SKIN)
    g += rbox((0.32, 0.72, zc - 0.5), (0.7, 0.22, 0.5), 0.01, rgb("a89478")).move(0.02) + quad(-0.2, 1.82, 0.12, 1.83, 0, WOOD)
    return assemble(g, 2.0, 1.22, 0.40, 0.14, False)


def sedan():
    g, _ = body(2.4, 1.34, 1.0, 1.62, 1.66, 0.42, trunk=0.46)
    return assemble(g, 2.4, 1.34, 0.42)


def limo():
    g, _ = body(3.6, 1.46, 1.30, 2.60, 1.74, 0.45, trunk=0.56)
    for s in (-1, 1):
        g += tube([(s * 0.66, 0.95, 2.0), (s * 0.66, 1.42, 2.0)], 0.014, 5, CHROME, METAL) + quad(0, 0, 0.30, 0.18, 0, WHITE, LIGHT).rot(0, 90, 0).move(s * 0.66, 1.22, 2.0)
    return assemble(g, 3.6, 1.46, 0.45, 0.22)


def roadster():
    g, _ = body(2.4, 1.32, 1.42, 1.02, 1.5, 0.43, open_top=True, trunk=0.72)
    for s in (-1, 1):
        g += tube([(s * 0.52, 0.70, 0.75), (s * 0.80, 0.56, 0.45), (s * 0.82, 0.38, -0.2), (s * 0.80, 0.36, -1.4)], 0.045, 6, CHROME, METAL)
    return assemble(g, 2.4, 1.32, 0.43)


def van():
    g, (zf, zc, zr) = body(3.0, 1.5, 0.92, 1.0, 1.86, 0.45, trunk=0.0)
    z0, z1 = zr - 1.62, zr + 0.06
    g += rbox((0, 1.32, (z0 + z1) / 2), (1.66, 1.62, z1 - z0), 0.09, WHITE, PAINT)
    g += rbox((0, 1.28, (z0 + z1) / 2), (1.69, 0.34, z1 - z0 - 0.16), 0.02, WHITE, LIGHT)
    g += rbox((0, 2.15, (z0 + z1) / 2), (1.5, 0.06, z1 - z0 - 0.2), 0.02, WHITE, DARK)
    for s in (-1, 1):
        g += quad(s * 0.37 - 0.34, 0.62, s * 0.37 + 0.34, 2.0, 0, WHITE, DARK).rot(0, 180, 0).move(0, 0, z0 - 0.01)
    return assemble(g, 3.0, 1.5, 0.45, 0.22, False)


def police():
    g, (zf, zc, zr) = body(2.4, 1.36, 1.0, 1.62, 1.66, 0.42, trunk=0.46)
    g += ellipsoid((0, 1.80, 0.1), (0.13, 0.15, 0.13), 10, 6, rgb("ff3a34"), GLOW) + lathe([(0.16, 1.70), (0.15, 1.75)], 10, CHROME, METAL, cap1=True).move(0, 0, 0.1)
    for s in (-1, 1):
        star = [(math.cos(math.radians(90 + k * 36)) * (0.17 if k % 2 == 0 else 0.075), math.sin(math.radians(90 + k * 36)) * (0.17 if k % 2 == 0 else 0.075)) for k in range(10)]
        g += poly(star, 0, GOLD).rot(0, 90 * s, 0).move(s * 0.70, 0.70, zc - 0.55)
    return assemble(g, 2.4, 1.36, 0.42)


LIST = [("c_jalopy", jalopy), ("c_sedan", sedan), ("c_van", van), ("c_roadster", roadster), ("c_limo", limo), ("c_police", police)]


def build():
    for name, fn in LIST:
        # модель крупнее людей в жизни меньше: увеличиваем до размеров улицы
        m = fn()
        k = 1.28
        m.parts = [(g.scale(k), p, tuple(v * k for v in piv)) for g, p, piv in m.parts]
        save("cars", name, "car", m.pack(0.5, 0.55, 42.0), 1 / 1024)

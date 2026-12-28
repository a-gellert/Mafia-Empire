"""Дома: середина участка в нуле, фасад на +Z (z = d / 2), низ на земле.
Краски: PAINT — цвет владельца (навес, вывеска, флаг), LIGHT — краска стен (paint2), GLASS — окна, светятся вечером.
Части: 0 всегда, 9 — только у занятого заведения (флаг качается), 11 — со второго уровня, 12 — с третьего."""
from kit import *  # noqa: F403

TRIM = rgb("e9dcc0")
ROOF = rgb("5a5058")
ROOF_L = rgb("756a70")
PANE = rgb("8fb6c4")
DOOR = rgb("6b3b26")
BASE = rgb("8d8078")
S = 3.0  # высота этажа


def window(x, y, z, w=1.0, h=1.5, sill=True, arch=False):
    g = quad(x - w / 2 - 0.12, y - h / 2 - 0.12, x + w / 2 + 0.12, y + h / 2 + 0.12, z + 0.02, TRIM)
    g += quad(x - w / 2, y - h / 2, x + w / 2, y + h / 2, z + 0.035, PANE, GLASS)
    g += quad(x - 0.035, y - h / 2, x + 0.035, y + h / 2, z + 0.05, TRIM) + quad(x - w / 2, y + 0.08, x + w / 2, y + 0.15, z + 0.05, TRIM)
    if sill:
        g += box(x - w / 2 - 0.18, y - h / 2 - 0.22, z, x + w / 2 + 0.18, y - h / 2 - 0.10, z + 0.16, TRIM, MATTE, "xXYZy")
    if arch:
        g += box(x - w / 2 - 0.18, y + h / 2 + 0.10, z, x + w / 2 + 0.18, y + h / 2 + 0.24, z + 0.12, TRIM, MATTE, "xXYZy")
    return g


def sides(g, w, d, y0, floors, n=2, back=True):
    """Окна по бокам и сзади: попроще."""
    for f in range(floors):
        y = y0 + S * f + S * 0.55
        for s in (-1, 1):
            for k in range(n):
                z = (k - (n - 1) / 2) * d / (n + 0.4)
                q = quad(-0.55, y - 0.75, 0.55, y + 0.75, 0.02, TRIM) + quad(-0.42, y - 0.62, 0.42, y + 0.62, 0.035, PANE, GLASS)
                g += q.rot(0, 90 * s, 0).move(s * w / 2, 0, z)
        if back:
            m = max(2, int(w / 3.6))
            for k in range(m):
                x = (k - (m - 1) / 2) * w / m
                g += (quad(-0.55, y - 0.75, 0.55, y + 0.75, 0.02, TRIM) + quad(-0.42, y - 0.62, 0.42, y + 0.62, 0.035, PANE, GLASS)).rot(0, 180, 0).move(x, 0, -d / 2)
    return g


def shell(w, d, h, roof=ROOF, wall=WHITE, code=LIGHT, parapet=0.55, base=True, cornice=TRIM):
    """Коробка дома с карнизом и парапетом."""
    g = box(-w / 2, 0, -d / 2, w / 2, h, d / 2, wall, code, "xXzZ")
    g += flat(-w / 2 + 0.25, -d / 2 + 0.25, w / 2 - 0.25, d / 2 - 0.25, h, roof)
    t, p = 0.25, parapet
    for x0, z0, x1, z1 in ((-w / 2, d / 2 - t, w / 2, d / 2), (-w / 2, -d / 2, w / 2, -d / 2 + t), (-w / 2, -d / 2 + t, -w / 2 + t, d / 2 - t), (w / 2 - t, -d / 2 + t, w / 2, d / 2 - t)):
        g += box(x0, h - 0.01, z0, x1, h + p, z1, wall, code, "xXzZY")
    g += box(-w / 2 - 0.02, h + p, d / 2 - t - 0.06, w / 2 + 0.02, h + p + 0.12, d / 2 + 0.06, cornice, MATTE, "xXzZYy")
    if cornice:
        g += box(-w / 2 - 0.02, h - 0.28, d / 2, w / 2 + 0.02, h - 0.02, d / 2 + 0.24, cornice, MATTE, "xXYZy")
    if base:
        g += box(-w / 2 - 0.04, 0, d / 2, w / 2 + 0.04, 0.42, d / 2 + 0.06, BASE, MATTE, "xXYZ")
    return g


def door(x, z, w=1.2, h=2.3, color=DOOR, steps=True):
    g = quad(x - w / 2 - 0.16, 0, x + w / 2 + 0.16, h + 0.18, z + 0.07, TRIM) + quad(x - w / 2, 0.05, x + w / 2, h, z + 0.085, color)
    g += quad(x - w * 0.32, h * 0.48, x + w * 0.32, h * 0.88, z + 0.10, PANE, GLASS) + ellipsoid((x + w * 0.36, h * 0.42, z + 0.12), (0.05, 0.05, 0.05), 6, 4, GOLD, METAL)
    if steps:
        g += box(x - w / 2 - 0.3, 0, z, x + w / 2 + 0.3, 0.14, z + 0.5, rgb("b5aa9c"), MATTE, "xXYZ")
    return g


def shopfront(x0, x1, z, h=2.35, frame=WOOD_D):
    """Витрина."""
    g = box(x0, 0, z, x1, h + 0.25, z + 0.08, frame, MATTE, "xXYZ")
    n = max(1, round((x1 - x0) / 1.7))
    w = (x1 - x0) / n
    for k in range(n):
        a = x0 + k * w + 0.12
        g += quad(a, 0.62, a + w - 0.24, h, z + 0.10, PANE, GLASS) + quad(a, 0.14, a + w - 0.24, 0.50, z + 0.10, shade(frame, 0.8))
    return g


def awning(x0, x1, y, z, depth=1.3, drop=0.55, stripes=True):
    """Навес полосами: цвет семьи через одну."""
    g = Geo()
    n = max(2, round((x1 - x0) / 0.55))
    w = (x1 - x0) / n
    for k in range(n):
        a, b = x0 + k * w, x0 + (k + 1) * w
        c, code = (WHITE, PAINT) if k % 2 == 0 or not stripes else (rgb("fff4dc"), MATTE)
        q = Geo()
        q.v = [V(a, y, z), V(b, y, z), V(b, y - drop, z + depth), V(a, y - drop, z + depth), V(b, y - drop - 0.24, z + depth), V(a, y - drop - 0.24, z + depth), V((a + b) / 2, y - drop - 0.34, z + depth)]
        q.f = [((3, 2, 1, 0), c, code), ((5, 6, 4, 2, 3), c, code)]
        g += q
    for x in (x0, x1):
        q = Geo()
        q.v = [V(x, y, z), V(x, y - drop, z + depth), V(x, y - drop - 0.2, z + depth), V(x, y - drop - 0.2, z)]
        q.f = [((0, 1, 2, 3), WHITE, DARK)]
        g += q
    return g


def board(x0, x1, y0, y1, z, t=0.18):
    """Вывеска: щит цвета семьи в золотой раме."""
    return box(x0, y0, z, x1, y1, z + t, GOLD, METAL, "xXyYZ") + box(x0 + 0.10, y0 + 0.10, z + t, x1 - 0.10, y1 - 0.10, z + t + 0.03, WHITE, PAINT, "xXyYZ")


def flag(m, x, y, z, h=2.4, s=1.0):
    """Флагшток стоит всегда, полотнище — только у семьи."""
    m.add(tube([(x, y, z), (x, y + h, z)], 0.05, 6, rgb("d8cdb8")) + ellipsoid((x, y + h + 0.06, z), (0.09, 0.09, 0.09), 6, 4, GOLD, METAL))
    g = Geo()
    n = 6
    for k in range(n + 1):
        fx = x + 0.04 + k * 0.27 * s
        g.v += [V(fx, y + h - 0.05, z), V(fx, y + h - 1.05 * s, z)]
    g.f = [((2 * k, 2 * k + 1, 2 * k + 3, 2 * k + 2), WHITE, PAINT) for k in range(n)]
    cx, cy = x + 0.85 * s, y + h - 0.55 * s
    g += disc(cx, cy, z + 0.02, 0.27 * s, 10, CREAM) + disc(cx, cy, z - 0.02, 0.27 * s, 10, CREAM)
    m.add(g, 9, (x, y + h, z))


def lamp(x, y, z):
    return tube([(x, y, z), (x, y + 0.25, z + 0.25), (x, y + 0.1, z + 0.45)], 0.03, 5, INK) + lathe([(0.2, -0.06), (0.09, 0.08)], 8, INK, cap1=True).move(x, y + 0.02, z + 0.45) + ellipsoid((x, y - 0.06, z + 0.45), (0.1, 0.09, 0.1), 8, 4, rgb("ffe7a0"), GLOW)


def tank(x, y, z, s=1.0):
    """Бак для воды на крыше."""
    g = lathe([(0.85, 0.9), (0.9, 1.1), (0.88, 2.2), (0.95, 2.25), (0.0, 3.0)], 12, WOOD, MATTE, cap0=True)
    for a in range(4):
        q = math.radians(45 + a * 90)
        g += tube([(math.cos(q) * 0.75, 0, math.sin(q) * 0.75), (math.cos(q) * 0.65, 0.95, math.sin(q) * 0.65)], 0.06, 5, INK)
    for yy in (1.3, 1.9):
        g += lathe([(0.905, yy - 0.03), (0.905, yy + 0.03)], 12, INK)
    return g.scale(s).move(x, y, z)


def chimney(x, y, z, h=1.3):
    return box(x - 0.35, y, z - 0.35, x + 0.35, y + h, z + 0.35, rgb("a0563c"), MATTE, "xXzZ") + box(x - 0.45, y + h, z - 0.45, x + 0.45, y + h + 0.18, z + 0.45, TRIM, MATTE) + box(x - 0.2, y + h + 0.18, z - 0.2, x + 0.2, y + h + 0.45, z + 0.2, INK)


def hatch(x, y, z):
    return box(x - 0.9, y, z - 0.7, x + 0.9, y + 1.5, z + 0.7, rgb("9a8d84"), MATTE, "xXzZY") + quad(x - 0.4, y, x + 0.4, y + 1.25, z + 0.71, DOOR)


def skylight(x, y, z, w=2.2, d=1.4):
    g = Geo()
    g.v = [V(x - w / 2, y + 0.2, z + d / 2), V(x + w / 2, y + 0.2, z + d / 2), V(x + w / 2, y + 0.8, z), V(x - w / 2, y + 0.8, z), V(x - w / 2, y + 0.2, z - d / 2), V(x + w / 2, y + 0.2, z - d / 2)]
    g.f = [((0, 1, 2, 3), PANE, GLASS), ((3, 2, 5, 4), PANE, GLASS), ((0, 3, 4), TRIM, MATTE), ((1, 5, 2), TRIM, MATTE)]
    return g + box(x - w / 2 - 0.1, y, z - d / 2 - 0.1, x + w / 2 + 0.1, y + 0.2, z + d / 2 + 0.1, TRIM, MATTE, "xXzZY")


def front(g, w, z, y0, floors, n, arch=False, ww=1.0):
    for f in range(floors):
        for k in range(n):
            g += window((k - (n - 1) / 2) * w / n, y0 + S * f + S * 0.52, z, ww, 1.55, True, arch)
    return g


def belt(w, y, z, color=TRIM):
    return box(-w / 2 - 0.01, y - 0.10, z, w / 2 + 0.01, y + 0.10, z + 0.12, color, MATTE, "xXYZy")


# ===================================================================== ЖИЛЫЕ
def h1():
    w, d, h = 12, 12, 2 * S + 0.4
    g = Geo()
    for s in (-1, 1):  # дом на две семьи
        a = shell(w / 2 - 0.02, d, h - (0.5 if s > 0 else 0))
        a += door(-1.4, d / 2) + window(1.1, 1.75, d / 2, 1.4, 1.5) + lamp(-1.4, 2.75, d / 2)
        front(a, w / 2, d / 2, S + 0.1, 1, 2)
        sides(a, w / 2 - 0.02, d, 0.1, 2, 2)
        a += chimney(1.6, h - 0.5, -3.2)
        g += a.move(s * w / 4)
    g += tube([(-4.6, h, -1), (-4.6, h + 1.5, -1)], 0.05, 5, WOOD) + tube([(-1.2, h, -1), (-1.2, h + 1.5, -1)], 0.05, 5, WOOD) + tube([(-4.6, h + 1.4, -1), (-2.9, h + 1.2, -1), (-1.2, h + 1.4, -1)], 0.02, 3, CREAM)
    for k, c in enumerate(("fff6e6", "d96a5a", "7fb0c8", "fff6e6")):
        g += quad(-4.3 + k * 0.78, h + 0.45, -3.75 + k * 0.78, h + 1.25, -1, rgb(c))
    return Model().add(g), [(-6, 6, -6, 6, h)]


def h2():
    w, d, h = 12, 12, 3 * S + 0.4
    g = shell(w, d, h)
    g += door(0, d / 2, 1.5) + box(-1.5, 2.7, d / 2, 1.5, 2.9, d / 2 + 1.0, TRIM, MATTE) + lamp(-1.9, 2.3, d / 2) + lamp(1.9, 2.3, d / 2)
    for x in (-4.2, 4.2):
        g += window(x, 1.75, d / 2, 2.2, 1.6)
    front(g, w, d / 2, S + 0.2, 2, 4, True)
    g += belt(w, S + 0.15, d / 2)
    sides(g, w, d, 0.1, 3)
    # пожарная лестница
    for f in (1, 2):
        y = S * f + 0.35
        g += box(2.9, y, d / 2 + 0.05, 5.7, y + 0.06, d / 2 + 1.0, INK, MATTE)
        for x in (2.9, 3.6, 4.3, 5.0, 5.7):
            g += box(x - 0.02, y, d / 2 + 0.96, x + 0.02, y + 0.85, d / 2 + 1.0, INK, MATTE, "xXZz")
        g += box(2.9, y + 0.82, d / 2 + 0.95, 5.7, y + 0.87, d / 2 + 1.01, INK, MATTE)
    g += tube([(3.1, 0.35 + S, d / 2 + 0.7), (5.4, 0.35 + 2 * S, d / 2 + 0.7)], 0.05, 4, INK)
    g += tank(-3.0, h, -2.5) + hatch(2.8, h, -2.6) + chimney(0, h, -4.6, 0.9)
    return Model().add(g), [(-6, 6, -6, 6, h)]


def h3():
    w, d, h = 12, 12, 3 * S + 0.8
    g = shell(w, d, h, parapet=0.4)
    z = d / 2
    for x in (-5.6, -1.95, 1.95, 5.6):  # пилястры
        g += box(x - 0.35, 0, z, x + 0.35, h + 1.0, z + 0.28, TRIM, MATTE, "xXYZ")
        g += box(x - 0.42, h + 1.0, z - 0.2, x + 0.42, h + 1.25, z + 0.34, GOLD, METAL)
    g += door(0, z, 1.7, 2.5, rgb("35544e")) + box(-1.5, 2.85, z, 1.5, 3.05, z + 1.3, rgb("35544e"), MATTE)
    for x in (-3.8, 3.8):
        g += shopfront(x - 1.4, x + 1.4, z)
    for f in (1, 2):
        for x in (-3.8, 0, 3.8):
            g += window(x, S * f + 1.9, z, 2.0, 1.7, False) + box(x - 1.25, S * f + 0.55, z, x + 1.25, S * f + 0.95, z + 0.08, rgb("b9964a"), MATTE, "xXYZy")
    sides(g, w, d, 0.4, 3)
    g += skylight(-2.4, h, 0) + hatch(3.2, h, -3.0) + box(-1.6, h, z - 0.4, 1.6, h + 1.7, z + 0.05, TRIM, MATTE) + box(-1.0, h + 1.7, z - 0.35, 1.0, h + 2.3, z, TRIM, MATTE)
    return Model().add(g), [(-6, 6, -6, 6, h)]


def h4():
    w, d, h = 12, 12, 3 * S + 0.6
    g = shell(w, d, h)
    z = d / 2
    g += door(0, z, 1.8, 2.5, rgb("7a2e2e")) + awning(-1.7, 1.7, 3.1, z, 1.5, 0.35, False).paint(rgb("7a2e2e"), MATTE)
    for x in (-3.8, 3.8):
        g += window(x, 1.8, z, 2.4, 1.7, True)
    front(g, w, z, S + 0.3, 2, 5, False, 0.95)
    g += belt(w, S + 0.2, z)
    sides(g, w, d, 0.3, 3)
    a = shell(w - 3.4, d - 4.0, 2 * S, parapet=0.5, base=False)  # уступ
    front(a, w - 3.4, (d - 4.0) / 2, 0.2, 2, 3)
    sides(a, w - 3.4, d - 4.0, 0.2, 2, 2)
    g += a.move(0, h, -0.6)
    g += tank(2.2, h + 2 * S, -1.6, 0.85) + tube([(-2.6, h + 2 * S, -1), (-2.6, h + 2 * S + 3.2, -1)], [0.09, 0.03], 5, STEEL, METAL) + ellipsoid((-2.6, h + 2 * S + 3.2, -1), (0.13, 0.13, 0.13), 6, 4, rgb("ff5a4a"), GLOW)
    return Model().add(g), [(-6, 6, -6, 6, h), (-4.3, 4.3, -4.6, 3.4, h + 2 * S)]


# ================================================================== ЗАВЕДЕНИЯ
def levels(m, w, z, y):
    """Что появляется с уровнем: фонари и кадки, потом золотой кант и лампочки."""
    g = Geo()
    for s in (-1, 1):
        x = s * (w / 2 - 0.5)
        g += lathe([(0.24, 0), (0.32, 0.45), (0.28, 0.45)], 8, rgb("b0603c"), cap0=True).move(x, 0, z + 0.9) + ellipsoid((x, 0.85, z + 0.9), (0.38, 0.5, 0.38), 8, 5, rgb("4f8f4a"))
        g += lamp(x, y - 0.5, z)
    m.add(g, 11)
    g = box(-w / 2, y + 0.98, z + 0.05, w / 2, y + 1.08, z + 0.22, GOLD, METAL)
    n = int(w / 0.8)
    for k in range(n + 1):
        g += ellipsoid((-w / 2 + 0.2 + k * (w - 0.4) / n, y + 1.18, z + 0.16), (0.09, 0.09, 0.09), 6, 4, rgb("ffe08a"), GLOW)
    m.add(g, 12)


def kiosk():
    m = Model()
    g = box(-1.6, 0, 1.9, 1.6, 0.95, 4.4, WHITE, PAINT) + box(-1.7, 0.92, 1.8, 1.7, 1.04, 4.75, WOOD) + box(-1.5, 0.95, 1.95, 1.5, 2.3, 2.3, WOOD_D)
    for x in (-1.5, 1.5):
        g += box(x - 0.08, 0.95, 4.1, x + 0.08, 2.35, 4.26, WOOD) + box(x - 0.05, 0.95, 2.2, x + 0.05, 2.3, 4.2, WOOD_D, MATTE, "xX")
    g += awning(-1.9, 1.9, 3.0, 3.2, 1.9, 0.6) + awning(-1.9, 1.9, 3.0, -3.2, 1.6, 0.6).rot(0, 180, 0).move(0, 0, 0)
    for k in range(5):  # газеты
        g += box(-1.35 + k * 0.56, 1.04, 4.35, -0.95 + k * 0.56, 1.12 + (k % 3) * 0.05, 4.7, rgb("f4eee0"))
    for r in range(2):
        for k in range(4):
            g += quad(-1.3 + k * 0.68, 1.15 + r * 0.55, -0.76 + k * 0.68, 1.60 + r * 0.55, 2.32, rgb(("f4eee0", "e8b04a", "d9695a", "8fb8c8")[(k + r) % 4]))
    g += box(-0.9, 3.0, 3.0, 0.9, 3.6, 3.2, GOLD, METAL) + quad(-0.8, 3.08, 0.8, 3.52, 3.22, CREAM) + quad(-0.6, 3.34, 0.6, 3.42, 3.24, INK) + quad(-0.6, 3.18, 0.3, 3.26, 3.24, INK)
    m.add(g)
    flag(m, 1.5, 2.6, 2.4, 1.6, 0.7)
    g = lathe([(0.24, 0), (0.32, 0.45)], 8, rgb("b0603c"), cap0=True).move(-2.2, 0, 4.4) + ellipsoid((-2.2, 0.85, 4.4), (0.35, 0.5, 0.35), 8, 5, rgb("4f8f4a"))
    m.add(g, 11)
    m.add(box(-1.9, 2.42, 5.02, 1.9, 2.5, 5.1, GOLD, METAL), 12)
    return m, [(-1.8, 1.8, 1.8, 4.6, 2.8)]


def base_shop(w, d, h, floors, n, upper=True):
    g = shell(w, d, h)
    z = d / 2
    if upper:
        front(g, w, z, h - S * (floors - 1) - 0.1, floors - 1, n)
    sides(g, w, d, 0.2, floors)
    return g, z


def barber():
    m = Model()
    w, h = 11.6, 2 * S + 0.4
    g, z = base_shop(w, 12, h, 2, 4)
    g += shopfront(-5.2, -1.0, z) + door(0.2, z) + shopfront(1.4, 5.2, z)
    g += board(-3.4, 3.4, 2.95, 3.85, z) + awning(-5.3, 5.3, 2.9, z + 0.05, 1.2, 0.45)
    # ножницы и расчёска
    for s in (-1, 1):
        g += tube([(s * 0.42, 3.22, z + 0.25), (-s * 0.42, 3.62, z + 0.25)], 0.05, 4, CREAM) + torus((0, 0, 0), 0.14, 0.04, 9, 4, CREAM).rot(90, 0, 0).move(s * 0.52, 3.18, z + 0.25)
    g += quad(-2.8, 3.42, -1.4, 3.60, z + 0.23, CREAM) + quad(1.4, 3.42, 2.8, 3.60, z + 0.23, CREAM)
    # столбик цирюльника
    for x in (-5.45,):
        g += lathe([(0.2, 1.0), (0.24, 1.15), (0.17, 1.2)], 10, GOLD, METAL).move(x, 0, z + 0.3) + lathe([(0.17, 2.4), (0.24, 2.45), (0.1, 2.75)], 10, GOLD, METAL, cap1=True).move(x, 0, z + 0.3)
        for k in range(6):
            g += lathe([(0.16, 1.2 + k * 0.2), (0.16, 1.4 + k * 0.2)], 10, rgb(("f6f0e4", "d8433a", "f6f0e4", "3f6fb8", "f6f0e4", "d8433a")[k])).move(x, 0, z + 0.3)
    g += hatch(3, h, -2) + chimney(-3, h, -3)
    m.add(g)
    flag(m, 4.6, h, z - 0.4)
    levels(m, w, z, 2.95)
    return m, [(-6, 6, -6, 6, h)]


def bar():
    m = Model()
    w, h = 11.6, 2 * S + 0.2
    g, z = base_shop(w, 12, h, 2, 3)
    g += door(-0.1, z, 1.7, 2.4, rgb("3c5a3a")) + shopfront(-5.2, -1.5, z, 2.2, rgb("4a2e1e")) + shopfront(1.4, 5.2, z, 2.2, rgb("4a2e1e"))
    g += board(-4.6, 4.6, 2.75, 3.65, z)
    for x in (-3.2, 3.2):
        g += quad(x - 0.9, 3.12, x + 0.9, 3.28, z + 0.23, CREAM)
    # кружка над входом
    k = lathe([(0.52, 0), (0.55, 0.06), (0.50, 0.95)], 12, rgb("f0b83a"), SKIN, cap0=True) + ellipsoid((0, 1.0, 0), (0.58, 0.22, 0.58), 12, 5, rgb("fff6e6")) + ellipsoid((0.3, 1.12, 0.2), (0.24, 0.18, 0.24), 8, 5, rgb("fff6e6"))
    k += torus((0, 0, 0), 0.30, 0.08, 12, 5, rgb("e0a42e"), SKIN).rot(90, 0, 0).move(0.66, 0.48, 0)
    g += k.move(0, 3.75, z + 0.45) + box(-0.8, 3.62, z, 0.8, 3.76, z + 1.0, WOOD_D)
    for x in (-4.7, 4.9):
        g += lathe([(0.34, 0), (0.42, 0.45), (0.34, 0.9)], 10, WOOD, cap0=True, cap1=True).move(x, 0, z + 0.7) + lathe([(0.40, 0.2), (0.41, 0.26)], 10, INK).move(x, 0, z + 0.7) + lathe([(0.40, 0.64), (0.39, 0.7)], 10, INK).move(x, 0, z + 0.7)
    g += tank(-3, h, -2.5, 0.85) + chimney(3.4, h, -3)
    m.add(g)
    flag(m, 4.6, h, z - 0.4)
    levels(m, w, z, 2.75)
    return m, [(-6, 6, -6, 6, h)]


def garage():
    m = Model()
    w, h = 17.6, 4.6
    g = shell(w, 12, h, parapet=0.4)
    z = 6
    for x in (-4.9, 0.6):
        g += quad(x - 2.2, 0, x + 2.2, 3.3, z + 0.03, INK)
        for k in range(4):
            g += box(x - 2.1, 2.5 + k * 0.2, z + 0.04, x + 2.1, 2.64 + k * 0.2, z + 0.10, STEEL, METAL, "YZy")
        g += box(x - 2.45, 0, z, x - 2.2, 3.5, z + 0.12, TRIM, MATTE, "xXYZ") + box(x + 2.2, 0, z, x + 2.45, 3.5, z + 0.12, TRIM, MATTE, "xXYZ") + box(x - 2.45, 3.3, z, x + 2.45, 3.55, z + 0.14, TRIM, MATTE, "xXYZy")
    g += door(4.6, z, 1.2, 2.3) + window(6.9, 1.8, z, 2.0, 1.4)
    g += board(-7.6, 3.2, 3.75, 4.85, z)
    # гаечный ключ и шестерня
    g += tube([(-3.6, 4.05, z + 0.26), (-1.2, 4.55, z + 0.26)], 0.09, 4, CREAM) + torus((0, 0, 0), 0.24, 0.09, 8, 4, CREAM, arc=(40, 320)).rot(90, 0, 0).move(-1.05, 4.6, z + 0.26) + torus((0, 0, 0), 0.20, 0.09, 8, 4, CREAM, arc=(40, 320)).rot(90, 0, 180).move(-3.75, 4.0, z + 0.26)
    # колонка
    p = box(-0.35, 0, -0.25, 0.35, 0.15, 0.25, BASE) + rbox((0, 0.95, 0), (0.55, 1.6, 0.4), 0.05, WHITE, PAINT) + ellipsoid((0, 2.05, 0), (0.3, 0.3, 0.14), 12, 6, rgb("fff3c0"), GLOW) + quad(-0.18, 1.1, 0.18, 1.5, 0.21, CREAM)
    p += tube([(0.28, 1.2, 0.05), (0.55, 0.7, 0.1), (0.5, 0.35, 0.1), (0.3, 0.6, 0.12)], 0.035, 5, INK)
    g += p.move(6.4, 0, z + 1.0)
    for k in range(3):
        g += torus((0, 0, 0), 0.34, 0.13, 12, 6, rgb("2b2730")).move(-8.0, 0.14 + k * 0.25, z + 0.8)
    g += skylight(-4.9, h, 0, 3.4, 2) + skylight(0.6, h, 0, 3.4, 2) + chimney(6.4, h, -3, 1.6)
    m.add(g)
    flag(m, 8.2, h, z - 0.4)
    levels(m, w, z, 3.72)
    return m, [(-9, 9, -6, 6, h)]


def restaurant():
    m = Model()
    w, h = 11.6, 2 * S + 0.6
    g, z = base_shop(w, 12, h, 2, 4)
    g += shopfront(-5.3, -1.1, z) + door(0, z, 1.7, 2.4, rgb("7a2e2e")) + shopfront(1.1, 5.3, z)
    g += awning(-5.5, 5.5, 3.0, z + 0.05, 1.7, 0.6) + board(-3.0, 3.0, 3.15, 4.05, z)
    # вилка и нож
    g += tube([(-0.35, 3.30, z + 0.26), (-0.35, 3.92, z + 0.26)], 0.045, 4, CREAM) + quad(-0.47, 3.68, -0.23, 3.92, z + 0.27, CREAM) + tube([(0.35, 3.30, z + 0.26), (0.35, 3.6, z + 0.26)], 0.045, 4, CREAM) + poly([(0.27, 3.55), (0.43, 3.55), (0.43, 3.92), (0.33, 3.88)], z + 0.27, CREAM)
    g += disc(0, 3.6, z + 0.24, 0.24, 12, CREAM)
    for x in (-3.9, 3.9):  # столики
        g += lathe([(0.26, 0), (0.05, 0.05), (0.05, 0.72)], 8, INK).move(x, 0, z + 1.6) + lathe([(0.55, 0.72), (0.55, 0.78)], 12, rgb("fff6e6"), cap1=True).move(x, 0, z + 1.6) + ellipsoid((x, 0.9, z + 1.6), (0.07, 0.14, 0.07), 6, 4, rgb("d8433a"))
        for s in (-1, 1):
            g += box(x + s * 0.85 - 0.2, 0, z + 1.4, x + s * 0.85 + 0.2, 0.46, z + 1.8, WOOD) + box(x + s * 1.0 - 0.04, 0.46, z + 1.4, x + s * 1.0 + 0.04, 0.95, z + 1.8, WOOD)
    g += hatch(-3, h, -2.6) + chimney(3, h, -3, 1.7) + skylight(0.6, h, 0.6)
    m.add(g)
    flag(m, 4.6, h, z - 0.4)
    levels(m, w, z, 3.15)
    return m, [(-6, 6, -6, 6, h)]


def warehouse():
    m = Model()
    w, d, h = 17.6, 11.6, 4.4
    z = d / 2
    g = box(-w / 2, 0, -z, w / 2, h, z, WHITE, LIGHT, "xXzZ")
    # двускатная крыша двумя пролётами
    for s in (-1, 1):
        r = Geo()
        x0, x1 = (-w / 2 - 0.2, 0) if s < 0 else (0, w / 2 + 0.2)
        xm = (x0 + x1) / 2
        r.v = [V(x0, h, z + 0.25), V(xm, h + 2.0, z + 0.25), V(x1, h, z + 0.25), V(x0, h, -z - 0.25), V(xm, h + 2.0, -z - 0.25), V(x1, h, -z - 0.25)]
        r.f = [((0, 1, 4, 3), ROOF, MATTE), ((1, 2, 5, 4), ROOF_L, MATTE), ((0, 2, 1), WHITE, LIGHT), ((3, 4, 5), WHITE, LIGHT)]
        g += r
        g += disc(xm, h + 0.85, z + 0.28, 0.5, 12, TRIM) + disc(xm, h + 0.85, z + 0.30, 0.38, 12, PANE, GLASS)
        g += quad(xm - 2.4, 0, xm + 2.4, 3.4, z + 0.03, WOOD_D)
        for k in (-1, 1):
            g += box(xm + k * 1.15 - 1.05, 0.05, z + 0.04, xm + k * 1.15 + 1.05, 3.3, z + 0.14, WOOD, MATTE, "xXYZ")
            g += tube([(xm + k * 1.15 - 0.95, 0.2, z + 0.17), (xm + k * 1.15 + 0.95, 3.15, z + 0.17)], 0.07, 4, WOOD_D)
        g += box(xm - 2.7, 3.4, z, xm + 2.7, 3.62, z + 0.2, INK)
    sides(g, w, d, 0.6, 1, 3, False)
    g += board(-3.2, 3.2, 3.75, 4.75, z + 0.22)
    g += box(-0.45, 3.95, z + 0.45, 0.45, 4.55, z + 0.5, CREAM) + quad(-0.45, 4.2, 0.45, 4.27, z + 0.52, WOOD) + quad(-0.04, 3.95, 0.04, 4.55, z + 0.52, WOOD)
    for x, y, zz, s in ((-8.0, 0, 6.7, 1.0), (-7.0, 0, 6.8, 0.9), (-7.6, 1.0, 6.7, 0.8), (7.9, 0, 6.8, 1.0)):
        g += rbox((x, y + s / 2, zz), (s, s, s), 0.03, rgb("b98652")) + box(x - s / 2 - 0.02, y + s * 0.42, zz - s / 2 - 0.02, x + s / 2 + 0.02, y + s * 0.58, zz + s / 2 + 0.02, WOOD, MATTE, "xXZ")
    m.add(g)
    flag(m, 0, h, z - 0.2, 2.8)
    levels(m, w, z, 3.7)
    return m, [(-9, 9, -6, 6, h + 0.8)]


def casino():
    m = Model()
    w, h = 17.6, 2 * S + 1.2
    g = shell(w, 12, h, parapet=0.8)
    z = 6
    for x in (-8.3, -4.6, 4.6, 8.3):
        g += box(x - 0.4, 0, z, x + 0.4, h + 1.4, z + 0.4, TRIM, MATTE, "xXYZ") + ellipsoid((x, h + 1.7, z + 0.1), (0.4, 0.4, 0.4), 10, 6, GOLD, METAL)
    for x in (-6.45, 6.45):
        g += shopfront(x - 1.4, x + 1.4, z, 2.6, rgb("5a1f2a")) + window(x, S + 1.9, z, 2.2, 1.8, True, True)
    g += quad(-3.9, 0, 3.9, 3.2, z + 0.05, rgb("5a1f2a"))
    for x in (-2.2, 0, 2.2):
        g += door(x, z + 0.02, 1.5, 2.6, rgb("8a2a34"), False)
    # маркиза с лампочками
    c = Geo()
    c.v = [V(-4.4, 3.3, z), V(4.4, 3.3, z), V(3.4, 3.3, z + 2.2), V(-3.4, 3.3, z + 2.2), V(-4.4, 4.4, z), V(4.4, 4.4, z), V(3.4, 4.4, z + 2.2), V(-3.4, 4.4, z + 2.2)]
    c.f = [((0, 1, 2, 3), rgb("ffe7a0"), GLOW), ((4, 7, 6, 5), ROOF, MATTE), ((3, 2, 6, 7), WHITE, PAINT), ((0, 3, 7, 4), WHITE, PAINT), ((2, 1, 5, 6), WHITE, PAINT)]
    g += c
    for k in range(9):
        for y in (3.4, 4.3):
            g += ellipsoid((-3.3 + k * 0.825, y, z + 2.24), (0.10, 0.10, 0.08), 6, 4, rgb("ffe07a"), GLOW)
    # масти
    g += poly([(0, 4.2), (0.26, 3.85), (0, 3.5), (-0.26, 3.85)], z + 2.25, rgb("ff6a5a"), GLOW)
    for x in (-1.7, 1.7):
        g += disc(x - 0.15, 3.80, z + 2.25, 0.17, 10, CREAM, GLOW) + disc(x + 0.15, 3.80, z + 2.25, 0.17, 10, CREAM, GLOW) + disc(x, 4.03, z + 2.25, 0.17, 10, CREAM, GLOW) + poly([(x - 0.14, 3.5), (x + 0.14, 3.5), (x, 3.95)], z + 2.25, CREAM, GLOW)
    # башня с кубиком
    g += box(-1.8, h, z - 1.6, 1.8, h + 1.6, z + 0.2, WHITE, PAINT) + box(-2.0, h + 1.6, z - 1.8, 2.0, h + 1.85, z + 0.4, GOLD, METAL)
    d = rbox((0, 0, 0), (1.7, 1.7, 1.7), 0.22, rgb("fff6e6"), SKIN)
    for x, y in ((-0.42, 0.42), (0.42, -0.42), (0, 0), (-0.42, -0.42), (0.42, 0.42)):
        d += disc(x, y, 0.87, 0.15, 8, INK)
    for x, y in ((-0.4, 0.4), (0.4, -0.4)):
        d += disc(x, y, 0.87, 0.15, 8, INK).rot(-90, 0, 0) + disc(x, y, 0.87, 0.15, 8, INK).rot(0, 90, 0)
    g += d.rot(18, -28, 8).move(0, h + 2.95, z - 0.7)
    sides(g, w, 12, 0.5, 2)
    g += skylight(-5.5, h, -1.5, 3, 2) + skylight(5.5, h, -1.5, 3, 2)
    m.add(g)
    flag(m, -8.2, h, z - 0.5)
    levels(m, w, z, 4.6)
    return m, [(-9, 9, -6, 6, h)]


def hotel():
    m = Model()
    w, h = 17.6, 4 * S + 0.8
    g = shell(w, 12, h, parapet=0.7)
    z = 6
    for x in (-8.4, 8.4):
        g += box(x - 0.4, 0, z, x + 0.4, h + 0.9, z + 0.25, TRIM, MATTE, "xXYZ")
    g += shopfront(-7.7, -2.7, z, 2.7) + shopfront(2.7, 7.7, z, 2.7)
    g += quad(-2.3, 0, 2.3, 3.0, z + 0.05, WOOD_D) + door(-1.0, z + 0.03, 1.6, 2.6, rgb("7a2e2e"), False) + door(1.0, z + 0.03, 1.6, 2.6, rgb("7a2e2e"), False)
    g += awning(-2.5, 2.5, 3.4, z, 2.6, 0.35, False)
    for x in (-2.3, 2.3):
        g += tube([(x, 0, z + 2.45), (x, 2.9, z + 2.45)], 0.06, 6, GOLD, METAL)
    g += flat(-1.1, z, 1.1, z + 3.0, 0.03, WHITE, DARK)
    g += belt(w, S + 0.55, z)
    front(g, w, z, S + 0.7, 3, 6, True)
    # вертикальная вывеска со звёздами
    g += box(6.6, S + 1.2, z + 0.2, 7.0, h + 1.8, z + 1.8, WHITE, PAINT) + box(6.55, S + 1.1, z + 0.15, 7.05, S + 1.25, z + 1.85, GOLD, METAL) + box(6.55, h + 1.8, z + 0.15, 7.05, h + 1.95, z + 1.85, GOLD, METAL)
    star = [(math.cos(math.radians(90 + k * 36)) * (0.52 if k % 2 == 0 else 0.22), math.sin(math.radians(90 + k * 36)) * (0.52 if k % 2 == 0 else 0.22)) for k in range(10)]
    for k in range(5):
        for s in (-1, 1):
            g += poly(star, 0.22, rgb("ffe07a"), GLOW).rot(0, 90 * s, 0).move(6.8, S + 2.5 + k * 1.75, z + 1.0)
    sides(g, w, 12, 0.6, 4, 3)
    g += tank(-5, h, -2.5, 1.1) + hatch(5, h, -2) + box(-2.5, h, -3, 2.5, h + 2.4, 1, WHITE, LIGHT, "xXzZ") + flat(-2.6, -3.1, 2.6, 1.1, h + 2.42, ROOF_L)
    m.add(g)
    flag(m, 0, h + 2.4, -1, 3.2, 1.4)
    levels(m, w, z, 3.0)
    return m, [(-9, 9, -6, 6, h)]


def port():
    m = Model()
    w = 35.4
    g = Geo()
    z = 6
    a, _ = warehouse()
    whole = Geo()
    for q, p, _ in a.parts[:1]:
        whole.add(q)
    g += whole.move(-8.8)
    # контора с маяком-башней
    o = shell(9, 11.6, 2 * S + 0.4)
    o += door(0, 5.8, 1.6, 2.5) + window(-2.8, 1.8, 5.8, 1.8, 1.6) + window(2.8, 1.8, 5.8, 1.8, 1.6)
    front(o, 9, 5.8, S + 0.2, 1, 3)
    sides(o, 9, 11.6, 0.2, 2)
    o += lathe([(1.7, 2 * S + 0.4), (1.5, 2 * S + 3.6), (1.85, 2 * S + 3.7), (1.85, 2 * S + 3.9)], 10, WHITE, PAINT, cap1=True).move(2.0, 0, 2.5)
    o += lathe([(1.1, 2 * S + 3.9), (1.1, 2 * S + 5.0)], 10, rgb("ffeeb0"), GLOW).move(2.0, 0, 2.5) + lathe([(1.5, 2 * S + 5.0), (0, 2 * S + 6.2)], 10, WHITE, DARK).move(2.0, 0, 2.5)
    o += board(-3.4, 3.4, 3.0, 3.9, 5.8)
    # якорь
    o += tube([(0, 3.12, 6.05), (0, 3.7, 6.05)], 0.05, 4, CREAM) + tube([(-0.32, 3.32, 6.05), (-0.2, 3.14, 6.05), (0, 3.1, 6.05), (0.2, 3.14, 6.05), (0.32, 3.32, 6.05)], 0.05, 4, CREAM) + tube([(-0.18, 3.6, 6.05), (0.18, 3.6, 6.05)], 0.04, 4, CREAM)
    g += o.move(4.6)
    # кран
    c = Geo()
    for x in (-1.3, 1.3):
        for zz in (-1.3, 1.3):
            c += tube([(x, 0, zz), (x * 0.6, 6.2, zz * 0.6)], 0.14, 4, rgb("d9a032"), SKIN)
        c += tube([(x, 0.4, -1.3), (x * 0.8, 3.1, 1.05)], 0.07, 4, rgb("d9a032"))
    c += rbox((0, 6.9, 0), (2.2, 1.6, 2.4), 0.1, rgb("e8b23c"), SKIN) + box(-0.8, 6.7, 1.22, 0.8, 7.4, 1.26, PANE, GLASS)
    c += tube([(0, 7.4, 0.8), (-6.5, 11.4, 2.6)], 0.2, 4, rgb("d9a032")) + tube([(0, 8.6, -0.6), (-6.5, 11.4, 2.6)], 0.05, 4, INK) + tube([(-6.5, 11.3, 2.6), (-6.5, 4.2, 2.6)], 0.04, 4, INK)
    c += rbox((-6.5, 3.4, 2.6), (1.8, 1.5, 1.5), 0.05, rgb("b98652"))
    g += c.move(13.4, 0, -1)
    for x, y, zz, s, col in ((10.6, 0, 4.6, 1.5, "b98652"), (12.2, 0, 4.8, 1.3, "a8743f"), (11.2, 1.5, 4.6, 1.2, "c4955f"), (16.6, 0, 4.4, 1.5, "a8743f"), (16.4, 0, -4.4, 1.6, "b98652")):
        g += rbox((x, y + s / 2, zz), (s, s, s), 0.04, rgb(col))
    for k in range(4):
        g += lathe([(0.36, 0), (0.44, 0.48), (0.36, 0.95)], 10, rgb("7a4a2c"), cap0=True, cap1=True).move(14.6 + (k % 2) * 0.95, 0, 4.0 + (k // 2) * 0.95)
    m.add(g)
    flag(m, 8.4, 2 * S + 0.4, 5.4, 3.0, 1.3)
    gl = Geo()
    for x in (0.6, 8.6):
        gl += lamp(x, 2.7, 5.8)
    m.add(gl, 11)
    m.add(box(0.2, 6.9, 5.9, 9.0, 7.05, 6.1, GOLD, METAL), 12)
    return m, [(-17.6, 0, -6, 6, 5.2), (0.1, 9.1, -6, 6, 6.4), (12.2, 14.6, -2.2, 0.2, 7.4)]


# ======================================================================= ШТАБ
def hq1():
    m = Model()
    g = Geo()
    pl = [rgb("9a7148"), rgb("87603c"), rgb("a87e54"), rgb("7c5836")]
    w, h, z = 11, 3.2, 4.4
    n = 16
    for k in range(n):  # доски вразнобой
        x0 = -w / 2 + k * w / n
        g += box(x0, 0, z - 0.1, x0 + w / n - 0.03, h + (0.12 if k % 3 == 0 else 0), z, pl[k * 7 % 4], MATTE, "xXYZ")
    g += box(-w / 2, 0, -4.5, w / 2, h, z - 0.1, pl[1], MATTE, "xXz")
    r = Geo()
    r.v = [V(-w / 2 - 0.5, h, z + 0.7), V(w / 2 + 0.5, h - 0.15, z + 0.7), V(w / 2 + 0.5, h + 1.7, 0), V(-w / 2 - 0.5, h + 1.7, 0), V(-w / 2 - 0.5, h, -5), V(w / 2 + 0.5, h, -5)]
    r.f = [((0, 1, 2, 3), rgb("7d6f6a"), MATTE), ((3, 2, 5, 4), rgb("6a5d5a"), MATTE), ((0, 3, 4), pl[3], MATTE), ((1, 5, 2), pl[3], MATTE)]
    g += r
    for x, zz, c in ((-3, 2.6, "a0563c"), (2, 1.4, "8d8078"), (4, 3.2, "b98652")):  # заплаты
        y = h + 1.7 - (zz / 5.1) * 1.75 + 0.04
        q = Geo()
        q.v = [V(x - 0.8, y - 0.2, zz + 0.6), V(x + 0.8, y - 0.2, zz + 0.6), V(x + 0.8, y + 0.2, zz - 0.6), V(x - 0.8, y + 0.2, zz - 0.6)]
        q.f = [((0, 1, 2, 3), rgb(c), MATTE)]
        g += q
    g += door(-1.5, z - 0.05, 1.3, 2.2, rgb("5a4030"), False) + window(2.4, 1.6, z - 0.03, 1.5, 1.2) + tube([(1.6, 1.0, z + 0.08), (3.2, 2.2, z + 0.08)], 0.09, 4, pl[2])
    g += box(-2.7, 2.42, z, -0.3, 3.0, z + 0.12, WHITE, PAINT)
    g += torus((0, 0, 0), 0.34, 0.13, 12, 6, rgb("2b2730")).move(4.6, 0.14, z + 0.9) + lathe([(0.34, 0), (0.34, 1.0)], 10, rgb("5a7a7a"), cap1=True).move(-4.9, 0, z + 0.6) + tube([(4, h + 1.0, -2), (4, h + 2.6, -2)], 0.16, 6, INK)
    m.add(g)
    flag(m, -5.0, h, z - 0.3, 2.2, 0.9)
    return m, [(-5.5, 5.5, -4.5, 4.4, h + 0.6)]


def hq2():
    m = Model()
    w, h, z = 15, 2 * S + 0.4, 6
    g = shell(w, 11.6, h).move(0, 0, 0.1)
    g += door(0, z, 1.7, 2.5) + box(-1.6, 2.9, z, 1.6, 3.1, z + 1.3, TRIM) + tube([(-1.4, 0, z + 1.1), (-1.4, 2.9, z + 1.1)], 0.09, 8, TRIM) + tube([(1.4, 0, z + 1.1), (1.4, 2.9, z + 1.1)], 0.09, 8, TRIM)
    for x in (-5.2, -3.0, 3.0, 5.2):
        g += window(x, 1.8, z - 0.1, 1.3, 1.6)
    front(g, w, z - 0.1, S + 0.2, 1, 5, True)
    g += box(-1.6, 3.12, z + 1.1, 1.6, 3.7, z + 1.2, WHITE, PAINT) + belt(w, S + 0.1, z - 0.1)
    sides(g, w, 11.6, 0.2, 2)
    g += chimney(-5, h, -3) + chimney(5, h, -3) + hatch(1, h, -2)
    m.add(g)
    flag(m, 0, h + 0.5, z - 0.5, 2.6, 1.1)
    return m, [(-7.5, 7.5, -5.7, 5.9, h)]


def hq3():
    m = Model()
    w, h, z = 17, 3 * S + 0.4, 6
    g = shell(w, 11.6, h)
    zf = 5.8
    for x in (-3.0, -1.0, 1.0, 3.0):  # колонны
        g += lathe([(0.42, 0.3), (0.36, 0.5), (0.31, 5.7), (0.44, 5.95)], 12, TRIM).move(x, 0, zf + 1.3)
    g += box(-3.7, 0, zf, 3.7, 0.3, zf + 1.9, rgb("cfc4b0")) + box(-3.7, 5.95, zf, 3.7, 6.5, zf + 1.8, TRIM)
    p = poly([(-3.9, 6.5), (3.9, 6.5), (0, 8.0)], zf + 1.8, TRIM) + poly([(-2.6, 6.75), (2.6, 6.75), (0, 7.7)], zf + 1.84, WHITE, PAINT)
    q = Geo()
    q.v = [V(-3.9, 6.5, zf + 1.8), V(0, 8.0, zf + 1.8), V(3.9, 6.5, zf + 1.8), V(-3.9, 6.5, zf), V(0, 8.0, zf), V(3.9, 6.5, zf)]
    q.f = [((0, 1, 4, 3), ROOF, MATTE), ((1, 2, 5, 4), ROOF, MATTE)]
    g += p + q + door(0, zf, 2.0, 2.9, rgb("35241c"), False)
    for x in (-6.8, -4.9, 4.9, 6.8):
        for f in range(3):
            g += window(x, 1.9 + f * S, zf, 1.2, 1.7, True, True)
    for x in (-1.9, 0, 1.9):
        g += window(x, S + 1.9, zf, 1.1, 1.7) + window(x, 2 * S + 2.6, zf, 1.1, 1.3)
    sides(g, w, 11.6, 0.3, 3)
    g += chimney(-6.5, h, -3) + chimney(6.5, h, -3) + skylight(0, h, -1.5, 4, 2.4)
    m.add(g)
    flag(m, -8.0, h + 0.5, zf - 0.5, 2.6, 1.1)
    flag(m, 6.2, h + 0.5, zf - 0.5, 2.6, 1.1)
    return m, [(-8.5, 8.5, -5.8, 5.8, h)]


def hq4():
    m, mass = hq3()
    g = Geo()
    h = 3 * S + 0.4
    # купол, статуи, фонтан, золото
    g += lathe([(3.4, h), (3.4, h + 1.6), (3.7, h + 1.7), (3.7, h + 1.9)], 16, TRIM).move(0, 0, -1)
    for k in range(8):
        a = math.radians(k * 45 + 22.5)
        g += (quad(-0.45, 0.3, 0.45, 1.35, 0, PANE, GLASS)).move(0, h, 3.34).rot(0, math.degrees(a), 0).move(0, 0, -1)
    g += lathe([(3.4, h + 1.9), (3.1, h + 3.2), (2.2, h + 4.4), (0.9, h + 5.1), (0.7, h + 5.2), (0.6, h + 6.0), (0, h + 6.6)], 16, GOLD, METAL).move(0, 0, -1)
    g += box(-8.7, h + 0.62, 5.6, 8.7, h + 0.82, 5.95, GOLD, METAL)
    for s in (-1, 1):
        g += box(s * 5.8 - 0.5, 0, 6.6, s * 5.8 + 0.5, 0.9, 7.6, TRIM)
        # львы у входа: туловище, грива, морда
        g += ellipsoid((s * 5.8, 1.3, 7.0), (0.32, 0.38, 0.5), 10, 6, GOLD, METAL) + ellipsoid((s * 5.8, 1.85, 7.25), (0.36, 0.36, 0.26), 10, 6, GOLD, METAL) + ellipsoid((s * 5.8, 1.82, 7.45), (0.2, 0.2, 0.2), 8, 5, GOLD, METAL)
        g += lathe([(0.24, 0), (0.32, 0.5)], 8, rgb("b0603c"), cap0=True).move(s * 3.6, 0, 8.4) + ellipsoid((s * 3.6, 1.1, 8.4), (0.45, 0.75, 0.45), 8, 6, rgb("4f8f4a"))
    g += flat(-1.0, 7.7, 1.0, 9.2, 0.04, WHITE, PAINT)
    m.add(g)
    flag(m, 0, h + 6.4, -1, 2.6, 1.3)
    return m, mass + [(-3.4, 3.4, -4.4, 2.4, h + 3)]


LIST = [("h1", h1), ("h2", h2), ("h3", h3), ("h4", h4), ("kiosk", kiosk), ("barber", barber), ("bar", bar), ("garage", garage), ("restaurant", restaurant), ("warehouse", warehouse),
        ("casino", casino), ("hotel", hotel), ("port", port), ("hq1", hq1), ("hq2", hq2), ("hq3", hq3), ("hq4", hq4)]
SUN = (-0.62, 0.66, 0.42)  # куда светит: на восток и на север, так же в src/data/sky_db.lua


def hull(pts):
    pts = sorted(set((round(x, 3), round(y, 3)) for x, y in pts))

    def half(p):
        out = []
        for q in p:
            while len(out) > 1 and (out[-1][0] - out[-2][0]) * (q[1] - out[-2][1]) - (out[-1][1] - out[-2][1]) * (q[0] - out[-2][0]) <= 0:
                out.pop()
            out.append(q)
        return out[:-1]
    return half(pts) + half(pts[::-1])


def shadow(mass, turned=False):
    """Плоская тень на земле от коробок дома. turned — дом повёрнут фасадом на север."""
    g = Geo()
    s = -1 if turned else 1
    kx, kz = -SUN[0] / SUN[1] * s, -SUN[2] / SUN[1] * s
    for x0, x1, z0, z1, h in mass:
        pts = [(x, z) for x in (x0, x1) for z in (z0, z1)]
        pts += [(x + kx * h, z + kz * h) for x, z in pts]
        p = hull(pts)
        b = len(g.v)
        g.v += [V(x, 0, z) for x, z in p]
        g.f.append((tuple(range(b, b + len(p))), WHITE, MATTE))
    return g


def build(only=None):
    for name, fn in LIST:
        if only and name not in only:
            continue
        m, mass = fn()
        save("houses", "b_" + name, "house", m.pack(1.3, 0.55, 40.0), 1 / 256)
        for t in ((False, True) if name in ("h1", "h2", "h3", "h4") else (False,)):
            a = arrays(shadow(mass, t))
            a["uv1"] = a["uv"]
            save("shadows", "s_" + name + ("n" if t else ""), "shade", a, 1 / 128)

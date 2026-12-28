"""Земля по карте города: асфальт, разметка, тротуары, дворы, газоны, набережная. tools/blender/city.json пишет tools/export_city.lua."""
from kit import *  # noqa: F403

ASPHALT = rgb("6f6a76")
LINE = rgb("e8dcb8")
WALK = rgb("c9bda9")
WALK_D = rgb("b6a994")
KERB = rgb("ddd2bf")
YARD = rgb("a3917a")
GRASS = rgb("7ba85a")
PATH = rgb("d6c39c")
QUAY = rgb("b9ad9b")


def build():
    c = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "city.json"), encoding="utf-8"))
    C, R, BW, BD, RD, W = c["cols"], c["rows"], c["bw"], c["bd"], c["road"], c["walk"]
    px, pz = BW + RD, BD + RD
    sx = lambda i: (i - C / 2) * px
    sz = lambda j: (j - R / 2) * pz
    X, Z = sx(C) + RD / 2, sz(R) + RD / 2
    g = Geo()
    rnd = np.random.RandomState(5)
    # асфальт кусками: у каждого свой оттенок, видно, что его латали
    for i in range(C + 1):
        for j in range(R):
            g += flat(sx(i) - RD / 2, sz(j) + RD / 2, sx(i) + RD / 2, sz(j + 1) - RD / 2, 0, shade(ASPHALT, 0.97 + rnd.rand() * 0.06))
    for j in range(R + 1):
        for i in range(C):
            g += flat(sx(i) + RD / 2, sz(j) - RD / 2, sx(i + 1) - RD / 2, sz(j) + RD / 2, 0, shade(ASPHALT, 0.97 + rnd.rand() * 0.06))
        for i in range(C + 1):
            g += flat(sx(i) - RD / 2, sz(j) - RD / 2, sx(i) + RD / 2, sz(j) + RD / 2, 0, shade(ASPHALT, 0.94))
    y = 0.012
    for j in range(R + 1):  # осевые и переходы
        for i in range(C):
            a, b = sx(i) + RD / 2 + 3.4, sx(i + 1) - RD / 2 - 3.4
            n = int((b - a) / 3)
            for k in range(n):
                x = a + (k + 0.25) * (b - a) / n
                g += flat(x, sz(j) - 0.09, x + 1.5, sz(j) + 0.09, y, LINE)
            for x in (sx(i) + RD / 2 + 0.7, sx(i + 1) - RD / 2 - 2.5):
                for k in range(8):
                    q = sz(j) - RD / 2 + 0.55 + k * 1.2
                    g += flat(x, q, x + 1.8, q + 0.6, y, LINE)
    for i in range(C + 1):
        for j in range(R):
            a, b = sz(j) + RD / 2 + 3.4, sz(j + 1) - RD / 2 - 3.4
            n = int((b - a) / 3)
            for k in range(n):
                q = a + (k + 0.25) * (b - a) / n
                g += flat(sx(i) - 0.09, q, sx(i) + 0.09, q + 1.5, y, LINE)
            for q in (sz(j) + RD / 2 + 0.7, sz(j + 1) - RD / 2 - 2.5):
                for k in range(8):
                    x = sx(i) - RD / 2 + 0.55 + k * 1.2
                    g += flat(x, q, x + 0.6, q + 1.8, y, LINE)
    for _ in range(90):  # люки и заплаты
        i, along = rnd.randint(0, C + 1), rnd.uniform(-Z, Z)
        if rnd.rand() < 0.5:
            g += disc(sx(i) + rnd.uniform(-3.5, 3.5), 0.014, along, 0.42, 10, rgb("4c4852"), MATTE, "y")
        else:
            x, w, d = rnd.uniform(-X, X), rnd.uniform(1, 3), rnd.uniform(0.8, 2)
            q = sz(rnd.randint(0, R + 1)) + rnd.uniform(-3.5, 2)
            g += flat(x, q, x + w, q + d, 0.008, shade(ASPHALT, 0.9))

    def pavement(x0, z0, x1, z1, inner):
        """Квартал: бордюр, плитка по краю, середина."""
        h = 0.10
        out = box(x0, 0, z0, x1, h, z1, KERB, MATTE, "xXzZ")
        for a, b, d, e in ((x0, z0, x1, z0 + 0.3), (x0, z1 - 0.3, x1, z1), (x0, z0 + 0.3, x0 + 0.3, z1 - 0.3), (x1 - 0.3, z0 + 0.3, x1, z1 - 0.3)):
            out += flat(a, b, d, e, h, KERB)
        t = 1.5
        nx, nz = round((x1 - x0 - 0.6) / t), round((z1 - z0 - 0.6) / t)
        ux, uz = (x1 - x0 - 0.6) / nx, (z1 - z0 - 0.6) / nz
        for i in range(nx):
            for j in range(nz):
                if not (min(i, nx - 1 - i) < 2 or min(j, nz - 1 - j) < 2):
                    continue
                col = WALK if (i + j) % 2 else shade(WALK, 0.955)
                if rnd.rand() < 0.05:
                    col = WALK_D
                out += flat(x0 + 0.3 + i * ux, z0 + 0.3 + j * uz, x0 + 0.3 + (i + 1) * ux, z0 + 0.3 + (j + 1) * uz, h, col)
        out += flat(x0 + 0.3 + 2 * ux, z0 + 0.3 + 2 * uz, x1 - 0.3 - 2 * ux, z1 - 0.3 - 2 * uz, h, inner)
        return out
    for i in range(C):
        for j in range(R):
            g += pavement(sx(i) + RD / 2, sz(j) + RD / 2, sx(i + 1) - RD / 2, sz(j + 1) - RD / 2, YARD)
    h = 0.115
    for l in c["lots"]:
        x0, x1, z0, z1 = l["x"] - l["w"] / 2, l["x"] + l["w"] / 2, l["z"] - 6, l["z"] + 6
        if l["kind"] == "park":
            g += flat(x0 + 0.2, z0 + 0.2, x1 - 0.2, z1 - 0.2, h, GRASS)
            g += flat(l["x"] - 0.8, z0 + 0.2, l["x"] + 0.8, z1 - 0.2, h + 0.008, PATH) + flat(x0 + 0.2, l["z"] - 0.8, x1 - 0.2, l["z"] + 0.8, h + 0.008, PATH) + disc(l["x"], h + 0.012, l["z"], 2.2, 16, PATH, MATTE, "y")
        elif l["kind"] == "yard":
            g += flat(x0 + 0.1, z0 + 0.1, x1 - 0.1, z1 - 0.1, h, rgb("b59f80"))
            for _ in range(5):
                a, b = rnd.uniform(x0 + 0.6, x1 - 1.6), rnd.uniform(z0 + 0.6, z1 - 1.6)
                g += flat(a, b, a + rnd.uniform(0.5, 1.2), b + rnd.uniform(0.4, 1.0), h + 0.006, rgb("a08c70"))
        elif l["kind"] == "kiosk":
            g += flat(x0 + 0.1, z0 + 0.1, x1 - 0.1, l["z"] + 0.6, h, GRASS)
    # за городом: север и запад — ещё ряд кварталов, юг и восток — набережная
    far = 62
    g += flat(-X - far, -Z - far, X + 6, -Z - 3, 0.05, YARD) + flat(-X - far, -Z - 3, -X - 3, Z + 6, 0.05, YARD)
    g += box(-X - 3, 0, -Z - 3, X + 3, 0.10, -Z, WALK, MATTE, "ZY") + box(-X - 3, 0, -Z, -X, 0.10, Z + 3, WALK, MATTE, "XY")
    g += box(-X - far, -2, Z, X + 6, 0.10, Z + 6, QUAY, MATTE, "xXzZY") + box(X, -2, -Z - far, X + 6, 0.10, Z + 6, QUAY, MATTE, "xXzZY")
    for k in range(int((2 * X) / 4)):  # тумбы на набережной
        g += lathe([(0.22, 0.1), (0.2, 0.7), (0.3, 0.8), (0, 0.9)], 7, INK).move(-X + 2 + k * 4, 0, Z + 5.4)
    for k in range(int((2 * Z) / 4)):
        g += lathe([(0.22, 0.1), (0.2, 0.7), (0.3, 0.8), (0, 0.9)], 7, INK).move(X + 5.4, 0, -Z + 2 + k * 4)
    a = arrays(g)
    a["uv1"] = a["uv"]
    # режем по кварталам, чтобы вне кадра земля не рисовалась
    cen = a["pos"][a["tri"]].mean(1)
    gx = np.clip(((cen[:, 0] + X) / (2 * X) * 3).astype(int), 0, 2)
    gz = np.clip(((cen[:, 2] + Z) / (2 * Z) * 3).astype(int), 0, 2)
    for i in range(3):
        for j in range(3):
            t = a["tri"][(gx == i) & (gz == j)]
            used, inv = np.unique(t.reshape(-1), return_inverse=True)
            part = {k: a[k][used] for k in ("pos", "nrm", "col", "uv", "uv1")}
            part["tri"] = inv.reshape(-1, 3)
            save("ground", "g_%d%d" % (i, j), "ground", part, 1 / 128)
    w = flat(-X - far, -Z - far, X + 140, Z + 90, -1.2, WHITE)
    a = arrays(w)
    a["uv1"] = a["uv"]
    save("ground", "g_water", "water", a, 1 / 16)

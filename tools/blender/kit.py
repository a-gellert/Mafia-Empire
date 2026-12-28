"""Общее для моделей: сборка из частей, затенение, запись .glb и .model.
Часть (part) и её ось поворота лежат в координатах текстуры, шейдер крутит части сам: art/materials/{person,car,house}.vp"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from geo import *  # noqa: E402,F403
import geo  # noqa: E402

ART = os.path.join(ROOT, "art", "models")
INK = rgb("2a2430")
CREAM = rgb("f6e7c4")
GOLD = rgb("f0b83a")
STEEL = rgb("aeb4bd")
WOOD = rgb("8a5a35")
WOOD_D = rgb("5e3b24")
DONE = {}


def shade(c, k):
    return tuple(clamp(v * k) for v in c)


class Model:
    def __init__(self):
        self.parts = []

    def add(self, g, part=0, pivot=(0, 0, 0)):
        self.parts.append((g, part, pivot))
        return self

    def __iadd__(self, g):
        return self.add(g)

    def pack(self, dist=0.35, strength=0.55, sharp=40.0, ground=0.0):
        whole = Geo()
        for g, _, _ in self.parts:
            whole.add(g)
        ao = bake_ao(whole, dist, strength, ground) if strength else [1.0] * len(whole.v)
        out, at, base = [], 0, 0
        for g, part, piv in self.parts:
            a = arrays(g, sharp=sharp, ao=ao[at:at + len(g.v)])
            at += len(g.v)
            n = len(a["pos"])
            a["uv"] = np.tile(np.array([part, piv[0]], np.float32), (n, 1))
            a["uv1"] = np.tile(np.array([piv[1], piv[2]], np.float32), (n, 1))
            a["tri"] = a["tri"] + base
            base += n
            out.append(a)
        return {k: np.concatenate([a[k] for a in out]) for k in ("pos", "nrm", "col", "uv", "uv1", "tri")}


def save(kind, name, material, a, step=1 / 512):
    os.makedirs(os.path.join(ART, kind), exist_ok=True)
    write_glb(os.path.join(ART, kind, name + ".glb"), [(name, a)], step=step)
    open(os.path.join(ART, kind, name + ".model"), "w", newline="\n").write(
        'mesh: "/art/models/%s/%s.glb"\nname: "{{NAME}}"\nmaterials {\n  name: "default"\n  material: "/art/materials/%s.material"\n}\n' % (kind, name, material))
    DONE[name] = (len(a["pos"]), len(a["tri"]))


def quad(x0, y0, x1, y1, z, color, code=MATTE):
    """Лист в плоскости фасада, смотрит на +Z."""
    g = Geo()
    g.v = [V(x0, y0, z), V(x1, y0, z), V(x1, y1, z), V(x0, y1, z)]
    g.f = [((0, 1, 2, 3), color, code)]
    return g


def flat(x0, z0, x1, z1, y, color, code=MATTE):
    """Лист на земле."""
    g = Geo()
    g.v = [V(x0, y, z1), V(x1, y, z1), V(x1, y, z0), V(x0, y, z0)]
    g.f = [((0, 1, 2, 3), color, code)]
    return g


def box(x0, y0, z0, x1, y1, z1, color, code=MATTE, faces="xXyYzZ"):
    """Простая коробка; faces — какие стороны нужны (y — низ, Y — верх, Z — фасад)."""
    g = Geo()
    g.v = [V(x0, y0, z0), V(x1, y0, z0), V(x1, y0, z1), V(x0, y0, z1), V(x0, y1, z0), V(x1, y1, z0), V(x1, y1, z1), V(x0, y1, z1)]
    F = {"y": (0, 1, 2, 3), "Y": (7, 6, 5, 4), "z": (0, 4, 5, 1), "X": (1, 5, 6, 2), "Z": (2, 6, 7, 3), "x": (3, 7, 4, 0)}
    g.f = [(F[k], color, code) for k in faces]
    return g


def disc(cx, cy, cz, r, n, color, code=MATTE, axis="z", r2=None):
    g = Geo()
    for i in range(n):
        a = 2 * math.pi * i / n
        p, q = math.cos(a) * r, math.sin(a) * (r2 or r)
        g.v.append(V(cx + p, cy + q, cz) if axis == "z" else V(cx + p, cy, cz + q) if axis == "y" else V(cx, cy + q, cz + p))
    g.f = [(tuple(range(n)), color, code)]
    return g


def poly(pts, z, color, code=MATTE):
    g = Geo()
    g.v = [V(x, y, z) for x, y in pts]
    g.f = [(tuple(range(len(pts))), color, code)]
    return g

"""Все модели: blender -b --factory-startup --python tools/blender/build.py -- [people] [cars] [houses] [props] [ground]
-> art/models/**. Потом python tools/objects.py: объекты и фабрики для игры."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import DONE  # noqa: E402

what = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
for name in ("people", "autos", "houses", "props", "ground"):
    if not what or name in what or (name == "autos" and "cars" in what):
        __import__(name).build()
for n, (v, t) in DONE.items():
    print("MODEL %-14s %6d вершин %6d треугольников" % (n, v, t))

"""По объекту на модель и один объект с фабриками на все: python -B tools/objects.py -> art/objects/*.go, app/objects.go"""
import glob
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
OUT = os.path.join(ROOT, "art", "objects")
os.makedirs(OUT, exist_ok=True)
for f in glob.glob(os.path.join(OUT, "*.go")):
    os.remove(f)
names = []
for p in sorted(glob.glob(os.path.join(ROOT, "art", "models", "*", "*.model"))):
    n = os.path.basename(p)[:-6]
    names.append(n)
    open(os.path.join(OUT, n + ".go"), "w", newline="\n").write('components {\n  id: "m"\n  component: "/art/models/%s/%s.model"\n}\n' % (os.path.basename(os.path.dirname(p)), n))
s = "".join('embedded_components {\n  id: "%s"\n  type: "factory"\n  data: "prototype: \\"/art/objects/%s.go\\"\\n"\n  ""\n}\n' % (n, n) for n in names)
open(os.path.join(ROOT, "app", "objects.go"), "w", newline="\n").write(s)
print(len(names), "objects")

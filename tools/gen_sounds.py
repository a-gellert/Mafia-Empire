"""Звуки: часть синтезируется здесь (выстрелы, сирена, гудок, музыка), часть взята из CC0-наборов (art/audio/CREDITS.md).

  python -B tools/gen_sounds.py [имя ...]   -> art/audio/*.ogg, *.sound, app/audio.go. Нужен ffmpeg.
"""
import array, math, os, random, subprocess, sys, tempfile, wave
from concurrent.futures import ProcessPoolExecutor

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "art", "audio")
SR = 32000
TAU = math.tau


def buf(sec): return [0.0] * int(sec * SR)


def lowpass(x, hz):
    k, y, out = 1 - math.exp(-TAU * hz / SR), 0.0, []
    for v in x:
        y += (v - y) * k
        out.append(y)
    return out


def noise(rnd, sec, hz, decay, attack=0.001):
    n = int(sec * SR)
    x = lowpass([rnd.uniform(-1, 1) for _ in range(n)], hz)
    return [v * min(1, i / SR / attack) * math.exp(-i / SR / decay) for i, v in enumerate(x)]


def thump(sec, f0, f1, decay):
    out, ph = [], 0.0
    for i in range(int(sec * SR)):
        t = i / SR
        ph += TAU * (f1 + (f0 - f1) * math.exp(-t * 28)) / SR
        out.append(math.sin(ph) * math.exp(-t / decay))
    return out


def mix(dst, src, at=0.0, gain=1.0):
    k = int(at * SR)
    if len(dst) < k + len(src):
        dst.extend([0.0] * (k + len(src) - len(dst)))
    for i, v in enumerate(src):
        dst[k + i] += v * gain


def gun(seed, sec, crack, body, low, tail):
    r = random.Random(seed)
    b = buf(sec)
    mix(b, noise(r, 0.05, 9000, 0.008), 0, crack)
    mix(b, noise(r, sec, 1700, body), 0, 2.2)
    mix(b, thump(sec, 190, 55, low), 0, 0.9)
    mix(b, noise(r, sec, 600, tail, 0.02), 0.03, 1.6)
    return [math.tanh(v * 1.5) for v in b]


# -------------------------------------------------------------------- инструменты
def freq(n): return 440 * 2 ** ((n - 69) / 12)


def pluck(rnd, note, sec, bright=0.45, damp=0.996):
    """Струна Карплуса — Стронга: контрабас и гитара."""
    p = max(2, int(SR / freq(note)))
    line = lowpass([rnd.uniform(-1, 1) for _ in range(p)], 400 + 5000 * bright)
    out, k = [], 0
    for i in range(int(sec * SR)):
        v = line[k]
        nx = line[(k + 1) % p]
        line[k] = (v + nx) * 0.5 * damp
        k = (k + 1) % p
        out.append(v)
    fade = int(0.03 * SR)
    for i in range(min(fade, len(out))):
        out[-1 - i] *= i / fade
    return out


def piano(note, sec, vel=1.0):
    f, out = freq(note), []
    d = 0.9 * 2 ** (-(note - 60) / 24)
    for i in range(int(sec * SR)):
        t = i / SR
        e = min(1, t / 0.004) * math.exp(-t / d)
        out.append(vel * e * (math.sin(TAU * f * t) + 0.45 * math.sin(TAU * f * 2.001 * t) * math.exp(-t * 3) + 0.22 * math.sin(TAU * f * 3.003 * t) * math.exp(-t * 6)))
    fade = int(0.04 * SR)
    for i in range(min(fade, len(out))):
        out[-1 - i] *= i / fade
    return out


def horn(note, sec, vel=1.0, mute=True):
    """Труба под сурдину: тон с медленным вибрато и мягким началом."""
    f, out, ph = freq(note), [], 0.0
    for i in range(int(sec * SR)):
        t = i / SR
        vib = 1 + 0.006 * math.sin(TAU * 5.2 * t) * min(1, max(0, t - 0.15) * 4)
        ph += TAU * f * vib * (1 - 0.03 * math.exp(-t * 30)) / SR
        e = min(1, t / 0.035) * min(1, (sec - t) / 0.07)
        s = sum(math.sin(ph * k) * a for k, a in ((1, 0.55), (2, 0.6), (3, 0.5), (4, 0.34), (5, 0.24), (6, 0.12)))
        out.append(math.tanh(s * 0.8) * e * vel)
    return out if not mute else lowpass(out, 2600)


def brush(rnd, sec, vel, hz=6000):
    x = noise(rnd, sec, hz, sec * 0.4, 0.012)
    low = lowpass(x, 1800)
    return [(a - b) * vel for a, b in zip(x, low)]


def swing(bpm, bars, chords, seed, lead=None, drive=False):
    """Небольшой джазовый состав: шагающий бас, щётки, рояль слабыми долями, труба."""
    r = random.Random(seed)
    beat = 60 / bpm
    total = bars * 4 * beat
    out = buf(total + 2.5)
    for bar in range(bars):
        root, kind = chords[bar % len(chords)]
        nxt = chords[(bar + 1) % len(chords)][0]
        third = 3 if kind != "7" else 4
        line = [root, root + third, root + 7, nxt + (1 if (bar % 2) else -1)]
        if bar % 4 == 2: line = [root, root + 7, root + 10, nxt + 1]
        t0 = bar * 4 * beat
        for q, n in enumerate(line):
            while n > 45: n -= 12
            while n < 28: n += 12
            mix(out, pluck(r, n, beat * 1.05, 0.30, 0.9965), t0 + q * beat + r.uniform(0, 0.008), 1.15)
            mix(out, brush(r, 0.16, 0.7 if q % 2 else 0.35), t0 + q * beat, 0.8)
            if q % 2 or drive: mix(out, brush(r, 0.09, 0.4), t0 + (q + 0.66) * beat, 0.8)
            if drive and q % 2 == 0: mix(out, thump(0.16, 110, 48, 0.07), t0 + q * beat, 0.55)
        voices = [root + 12 * ((60 - root) // 12) + d for d in (third, 7 if kind != "dim" else 6, 10 if kind != "dim" else 9, 14)]
        hits = ([0.66, 2.66] if bar % 2 else [1.0, 2.66]) if not drive else [0, 1.66, 3]
        for h in hits:
            for v in voices:
                mix(out, piano(v, beat * (0.9 if not drive else 0.5), 0.17), t0 + h * beat + r.uniform(0, 0.01))
    for at, n, d in lead or []:
        mix(out, horn(n, d * beat * 0.95, 0.34), at * beat)
    # хвост последнего такта возвращается в начало: петля без щелчка
    n = int(total * SR)
    head = out[:n]
    for i, v in enumerate(out[n:]):
        head[i % n] += v
    return head


Dm = (38, "m"); Gm = (43, "m"); A7 = (45, "7"); Bb7 = (46, "7"); E0 = (40, "dim"); C7 = (36, "7"); F7 = (41, "7"); Am = (45, "m"); E7 = (40, "7")


def music_city():
    ch = [Dm, Dm, Gm, A7, Dm, Bb7, E0, A7, Gm, C7, F7, Bb7, E0, A7, Dm, A7]
    lead = [(0, 69, 1.5), (1.66, 65, .8), (2.66, 62, 1.6), (8, 70, 1.3), (9.66, 67, .8), (10.66, 65, .7), (11.66, 64, 2.2), (16, 62, .9), (17, 65, .6), (17.66, 69, 2), (20, 68, 1.6), (22, 65, 1.2), (24, 64, 1), (25, 67, .6), (25.66, 70, 1.6), (28, 69, 3),
            (32, 74, 2), (34.66, 72, .8), (35.66, 70, 2), (38, 67, 1.4), (40, 69, 1.6), (42, 65, .8), (43, 60, .8), (44, 62, 2.6), (48, 64, .9), (49, 67, .6), (49.66, 70, 1.8), (52, 73, 1), (53, 69, .6), (53.66, 67, 1), (55, 64, .8), (56, 62, 4)]
    return swing(112, 16, ch, 5, lead)


def music_fight():
    ch = [Dm, Dm, Gm, Dm, Bb7, A7, Dm, A7]
    lead = [(0, 62, .5), (.66, 65, .5), (1.33, 69, 1.2), (4, 62, .5), (4.66, 65, .5), (5.33, 70, 1.2), (8, 67, .5), (8.66, 70, .5), (9.33, 74, 1.6), (12, 72, .5), (12.66, 69, .5), (13.33, 65, 1.4), (16, 68, 1), (17.33, 65, .6), (18, 62, 1.4), (20, 61, 1), (21.33, 64, .6), (22, 67, 1.4), (24, 69, 1), (25.33, 65, .5), (26, 62, 3)]
    return swing(178, 8, ch, 9, lead, True)


def jingle(notes, sec=1.6, vel=0.4):
    out = buf(sec)
    for at, n, d in notes:
        mix(out, horn(n, d, vel, False), at)
        mix(out, piano(n - 12, d + 0.4, 0.3), at)
    return lowpass(out, 5200)


def siren():
    sec, out, ph = 4.0, [], 0.0
    for i in range(int(sec * SR)):
        t = i / SR
        f = 520 + 330 * (0.5 - 0.5 * math.cos(TAU * t / sec))
        ph += TAU * f / SR
        out.append(math.tanh(1.6 * math.sin(ph) + 0.5 * math.sin(2 * ph)) * 0.5)
    k = round(ph / TAU) * TAU / ph  # целое число волн: конец петли сходится с началом
    ph, out = 0.0, []
    for i in range(int(sec * SR)):
        t = i / SR
        ph += TAU * k * (520 + 330 * (0.5 - 0.5 * math.cos(TAU * t / sec))) / SR
        out.append(math.tanh(1.6 * math.sin(ph) + 0.5 * math.sin(2 * ph)) * 0.5)
    return lowpass(out, 2600)


def ahooga():
    out, ph = [], 0.0
    for i in range(int(0.85 * SR)):
        t = i / SR
        f = 210 + 170 * min(1, t / 0.16) if t < 0.5 else 380 - 190 * (t - 0.5) / 0.35
        ph += TAU * f / SR
        s = 1 if math.sin(ph) > 0 else -1
        out.append(s * min(1, t / 0.02) * min(1, (0.85 - t) / 0.08))
    return lowpass(out, 1500)


def whistle():
    out, ph = [], 0.0
    for i in range(int(0.7 * SR)):
        t = i / SR
        ph += TAU * (2350 + 140 * math.sin(TAU * 31 * t)) / SR
        out.append(math.sin(ph) * (0.75 + 0.25 * math.sin(TAU * 31 * t)) * min(1, t / 0.02) * min(1, (0.7 - t) / 0.12))
    return out


def volley():
    b = buf(0.8)
    for k in range(4): mix(b, gun(40 + k, 0.5, 1.0, 0.05, 0.08, 0.16), k * 0.055, 0.7)
    return b


def door():
    r = random.Random(3)
    b = buf(0.35)
    mix(b, thump(0.3, 160, 70, 0.05), 0, 1); mix(b, noise(r, 0.2, 1200, 0.03), 0, 1.6); mix(b, noise(r, 0.05, 6000, 0.008), 0.07, 0.6)
    return b


SYNTH = {
    "pistol": lambda: gun(1, 0.42, 1.2, 0.045, 0.06, 0.12), "tommy": lambda: gun(2, 0.24, 1.0, 0.03, 0.045, 0.05), "shotgun": lambda: gun(3, 0.75, 1.0, 0.09, 0.13, 0.24), "volley": volley,
    "siren": siren, "horn": ahooga, "alarm": whistle, "door": door,
    "capture": lambda: jingle([(0, 62, .16), (.16, 65, .16), (.32, 69, .16), (.48, 74, .7)]), "lost": lambda: jingle([(0, 65, .26), (.28, 62, .26), (.56, 57, .8)]),
    "stage": lambda: jingle([(0, 62, .2), (0, 57, .2), (.22, 65, .2), (.22, 62, .2), (.44, 69, .2), (.44, 65, .2), (.66, 74, 1.3), (.66, 69, 1.3), (.66, 65, 1.3)], 2.2, 0.3), "job": lambda: jingle([(0, 69, .12), (.13, 74, .3)], 0.7),
    "music_city": music_city, "music_fight": music_fight,
}
# взяты из других проектов автора, источник каждой записи — CREDITS.md
COPY = {"click": "K:click", "deny": "K:deny", "coin": "K:coin", "buy": "K:buy", "crash": "K:crash", "engine": "K:engine", "hit": "G:hit1", "down": "G:hit3", "bat": "G:hit2"}
SRC = {"K": "../Mine Kart/art/audio/", "G": "../Project_GL/assets/audio/"}
LOOP = {"engine", "siren", "music_city", "music_fight"}


def make(name):
    x = SYNTH[name]()
    top = max(abs(v) for v in x) or 1
    data = array.array("h", (int(max(-1, min(1, v / top * 0.9)) * 32767) for v in x))
    tmp = os.path.join(tempfile.gettempdir(), "mafia_%s.wav" % name)
    with wave.open(tmp, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(data.tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "2", os.path.join(OUT, name + ".ogg")], check=True)
    os.remove(tmp)
    return "%s %.1f с" % (name, len(x) / SR)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    want = sys.argv[1:] or list(SYNTH)
    with ProcessPoolExecutor(6) as pool:
        for s in pool.map(make, [n for n in want if n in SYNTH]): print(s)
    for name, ref in COPY.items():
        src = os.path.join(ROOT, SRC[ref[0]] + ref[2:] + ".ogg")
        if os.path.exists(src) and not os.path.exists(os.path.join(OUT, name + ".ogg")):
            open(os.path.join(OUT, name + ".ogg"), "wb").write(open(src, "rb").read())
    names = sorted(f[:-4] for f in os.listdir(OUT) if f.endswith(".ogg"))
    for n in names:
        open(os.path.join(OUT, n + ".sound"), "w", newline="\n").write('sound: "/art/audio/%s.ogg"\nlooping: %d\ngroup: "master"\ngain: 1.0\n' % (n, n in LOOP))
    open(os.path.join(ROOT, "app", "audio.go"), "w", newline="\n").write("".join('components {\n  id: "%s"\n  component: "/art/audio/%s.sound"\n}\n' % (n, n) for n in names))
    print(len(names), "звуков")

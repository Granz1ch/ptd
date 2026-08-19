#!/usr/bin/env python3
"""Синтез звуковых эффектов Pet Tower Defense -> assets/sfx/*.wav
(чистый Python, без зависимостей). Запуск: python3 tools/make_sfx.py"""
import math
import os
import random
import struct
import wave

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "sfx")


def silence(dur):
    return [0.0] * int(SR * dur)


def tone(f0, f1, dur, kind="sine", vol=0.5, attack=0.004, curve=1.0):
    n = int(SR * dur)
    out = []
    for i in range(n):
        t = i / SR
        k = i / max(n - 1, 1)
        f = f0 + (f1 - f0) * (k ** curve)
        ph = 2 * math.pi * f * t
        if kind == "sine":
            v = math.sin(ph)
        elif kind == "square":
            v = 1.0 if math.sin(ph) >= 0 else -1.0
        elif kind == "saw":
            v = 2.0 * ((f * t) % 1.0) - 1.0
        elif kind == "tri":
            v = 2.0 / math.pi * math.asin(math.sin(ph))
        else:
            v = math.sin(ph)
        a = min(1.0, t / max(attack, 1e-5))
        dec = math.exp(-3.0 * k)
        out.append(v * vol * a * dec)
    return out


def noise(dur, vol=0.3, decay=6.0, seed=3):
    rnd = random.Random(seed)
    n = int(SR * dur)
    out = []
    for i in range(n):
        k = i / max(n - 1, 1)
        out.append((rnd.random() * 2 - 1) * vol * math.exp(-decay * k))
    return out


def concat(*tracks):
    out = []
    for t in tracks:
        out.extend(t)
    return out


def mix(*tracks):
    n = max(len(t) for t in tracks)
    out = [0.0] * n
    for t in tracks:
        for i, v in enumerate(t):
            out[i] += v
    return out


def delay(track, sec):
    return silence(sec) + track


def save(name, samples, master=0.85):
    peak = max(1e-6, max(abs(s) for s in samples))
    scale = master / peak
    data = b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s * scale)) * 32767)) for s in samples)
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data)
    print("ok", path, "%.2fs" % (len(samples) / SR))


# --- UI ---
save("click", tone(660, 520, 0.05, "square", 0.35))
save("tick", tone(1050, 980, 0.028, "square", 0.22))
save("pop", tone(420, 170, 0.11, "sine", 0.55))
save("place", mix(tone(300, 620, 0.13, "sine", 0.5), delay(tone(900, 900, 0.05, "sine", 0.25), 0.05)))
def _decayed(track, k):
    return [v * math.exp(-k * i / len(track)) for i, v in enumerate(track)]


save("coin", concat(
    _decayed(tone(988, 988, 0.07, "sine", 1.0), 7.0),
    _decayed(tone(1319, 1319, 0.16, "sine", 1.0), 5.0),
))

# --- Бой ---
save("shoot", mix(tone(900, 320, 0.07, "square", 0.22), noise(0.03, 0.1, 12)))
save("hit", mix(noise(0.045, 0.3, 14), tone(240, 160, 0.06, "sine", 0.3)))
save("kill", mix(tone(500, 950, 0.14, "sine", 0.5), noise(0.06, 0.25, 10), delay(tone(1200, 1400, 0.06, "sine", 0.2), 0.05)))
save("leak", mix(tone(330, 165, 0.4, "saw", 0.3), delay(tone(330, 165, 0.4, "saw", 0.22), 0.18)))
save("upgrade", concat(
    tone(523, 523, 0.09, "sine", 0.4),
    tone(659, 659, 0.09, "sine", 0.4),
    tone(784, 784, 0.09, "sine", 0.4),
    tone(1047, 1047, 0.16, "sine", 0.45),
))
save("wave", mix(tone(131, 131, 0.55, "saw", 0.28), tone(196, 196, 0.55, "saw", 0.22), tone(262, 262, 0.5, "sine", 0.2)))

# --- Победные джинглы по тирам редкости ---
save("win0", mix(tone(523, 523, 0.22, "sine", 0.4), tone(659, 659, 0.22, "sine", 0.4)))
save("win1", concat(
    tone(523, 523, 0.08, "sine", 0.4), tone(659, 659, 0.08, "sine", 0.4),
    tone(784, 784, 0.08, "sine", 0.4), tone(1047, 1047, 0.18, "sine", 0.45),
))
save("win2", mix(
    concat(tone(523, 523, 0.07, "sine", 0.35), tone(659, 659, 0.07, "sine", 0.35),
           tone(784, 784, 0.07, "sine", 0.35), tone(1047, 1047, 0.07, "sine", 0.4),
           tone(1319, 1319, 0.2, "sine", 0.45)),
    delay(tone(1568, 1568, 0.16, "tri", 0.2), 0.28),
))
save("win3", mix(
    concat(tone(523, 523, 0.09, "square", 0.22), tone(523, 523, 0.06, "sine", 0.3),
           tone(784, 784, 0.09, "square", 0.22), tone(1047, 1047, 0.1, "square", 0.22)),
    mix(tone(1047, 1047, 0.6, "sine", 0.3), tone(1319, 1319, 0.6, "sine", 0.28), tone(1568, 1568, 0.6, "sine", 0.22)),
    delay(tone(2093, 2093, 0.35, "tri", 0.18), 0.28),
))
save("gameover", mix(tone(440, 110, 1.3, "saw", 0.3), tone(220, 55, 1.3, "saw", 0.22)))

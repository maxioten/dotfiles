#!/usr/bin/env python3
"""Burrow's little sounds: soft, short, quiet pixel notes (same style as overview/sounds). Rerun to rebuild."""
import math, os, random, struct, wave
HERE = os.path.dirname(os.path.abspath(__file__)); SR = 48000
def note(f, ms, vol=1.0, f2=None):
    """triangle wave, edge filtered off, quick fade in, smooth fade out; f2 = glide to"""
    n = int(SR * ms / 1000); out = []; lp = 0.0; a = math.exp(-2 * math.pi * 1500 / SR); ph = 0.0
    for i in range(n):
        ff = f if f2 is None else f + (f2 - f) * (i / n)
        ph = (ph + ff / SR) % 1; v = 4 * abs(ph - 0.5) - 1
        lp = (1 - a) * v + a * lp
        out.append(lp * vol * min(1, i / (SR * 0.004)) * (1 - i / n) ** 2.2)
    return out
def noise(ms, vol=1.0, cut=900, seed=3):
    """soft filtered noise burst: crumple / dirt"""
    random.seed(seed); n = int(SR * ms / 1000); out = []; lp = 0.0; a = math.exp(-2 * math.pi * cut / SR)
    for i in range(n):
        lp = (1 - a) * (random.random() * 2 - 1) + a * lp
        crackle = 1.0 if random.random() > 0.02 else 2.5
        out.append(lp * vol * crackle * min(1, i / (SR * 0.003)) * (1 - i / n) ** 1.6)
    return out
def seq(*notes, gap=55):
    k = int(SR * gap / 1000); buf = [0.0] * (k * (len(notes) - 1) + max(map(len, notes)))
    for j, n in enumerate(notes):
        for i, v in enumerate(n): buf[j * k + i] += v
    return buf
def save(name, s, peak):
    g = peak / max(map(abs, s))
    with wave.open(f"{HERE}/{name}.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(v * g * 32767)) for v in s + [0.0] * 960))
save("dig", seq(note(330, 50, 1, 220), noise(60, 0.5, 600)), 0.16)          # into a folder: a little scoop of dirt
save("up", note(262, 60, 1, 392), 0.12)                                      # up a level
save("trash", seq(noise(70, 1, 1800, 5), noise(90, 0.8, 1200, 9), gap=60), 0.18)   # crumple
save("ding", seq(note(784, 120), note(1047, 220), gap=90), 0.17)             # copies finished
save("pop", note(523, 70, 1, 784), 0.14)                                     # a friend pops up / poke
save("sweep", seq(*[noise(50, 0.7, 2500 - 300 * k, k) for k in range(5)], gap=70), 0.15)   # broom
save("bad", seq(note(330, 80), note(247, 140), gap=80), 0.15)

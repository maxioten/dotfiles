#!/usr/bin/env python3
"""Tiny sounds for my panels: one soft, round game-boy-like note each, short and quiet. Rerun to rebuild."""
import math, os, struct, wave
HERE = os.path.dirname(os.path.abspath(__file__)); SR = 48000
def note(f, ms, vol=1.0):
    """triangle wave with the edge filtered off, quick fade in, smooth fade out"""
    n = int(SR * ms / 1000); out = []; lp = 0.0; a = math.exp(-2 * math.pi * 1500 / SR)
    for i in range(n):
        p = (f * i / SR) % 1; v = 4 * abs(p - 0.5) - 1
        lp = (1 - a) * v + a * lp
        out.append(lp * vol * min(1, i / (SR * 0.004)) * (1 - i / n) ** 2.2)
    return out
def seq(*notes, gap=55):
    k = int(SR * gap / 1000); buf = [0.0] * (k * (len(notes) - 1) + max(map(len, notes)))
    for j, n in enumerate(notes):
        for i, v in enumerate(n): buf[j * k + i] += v
    return buf
def save(name, s, peak):
    g = 1.4 * peak / max(map(abs, s))
    with wave.open(f"{HERE}/{name}.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(b"".join(struct.pack("<h", int(v * g * 32767)) for v in s + [0.0] * 960))
C, D, E, G, A, C2 = 523.25, 587.33, 659.26, 783.99, 440.0, 1046.5
save("tap", note(D, 55), 0.20)
save("tick", note(G, 22), 0.07)
save("open", seq(note(A, 60, .7), note(D, 90)), 0.16)
save("on", seq(note(C, 55, .8), note(G, 95)), 0.20)
save("off", seq(note(G, 55, .8), note(C, 95)), 0.18)
save("ok", seq(note(C, 70, .8), note(E, 70, .9), note(G, 150), gap=70), 0.22)
save("bad", seq(note(A, 80), note(349.23, 130), gap=80), 0.20)
import random; random.seed(3)
def click(ms, vol):      # camera shutter: two short soft bits of noise
    out = []; lp = 0.0
    for i in range(int(SR * ms / 1000)): lp += 0.35 * (random.uniform(-1, 1) - lp); out.append(lp * vol * (1 - i / (SR * ms / 1000)) ** 3)
    return out
save("snap", seq(click(45, 1), click(70, .7), gap=85), 0.20)

#!/usr/bin/env python3
"""OLD kit (the current one comes from ~/.config/quickshell/overview/sounds/make.py; only notification/bloop.wav is still from here). Muted UI sound kit for Serpantinum: low-mid water-drop bloops (rising sine, low-passed).
Writes ./kit/<asset path>.wav (48 kHz mono 16-bit). Rerun to rebuild."""
import math, os, struct, wave
HERE = os.path.dirname(os.path.abspath(__file__))
SR = 48000

def tone(f0, f1, dur, vol=0.35, attack=0.004, decay=None, shimmer=0.18, h2=0.12):
    """sine glide f0->f1 with a soft attack, exponential decay, a little bell overtone"""
    n = int(SR * dur); out = []; ph = ph2 = 0.0
    decay = decay or dur / 4.5
    for i in range(n):
        t = i / SR
        f = f0 + (f1 - f0) * min(1.0, t / dur) ** 0.6
        ph += 2 * math.pi * f / SR; ph2 += 2 * math.pi * f * 2.01 / SR
        env = min(1.0, t / attack) * math.exp(-t / decay)
        s = math.sin(ph) + h2 * math.sin(ph2) * math.exp(-t / (decay * 0.5))
        s += shimmer * math.sin(ph * 3.0) * math.exp(-t / (decay * 0.25))
        out.append(s * env * vol)
    return out

def mix(*parts):
    """parts: (offset_seconds, samples)"""
    n = max(int(o * SR) + len(p) for o, p in parts)
    buf = [0.0] * n
    for o, p in parts:
        k = int(o * SR)
        for i, v in enumerate(p): buf[k + i] += v
    return buf

def save(rel, samples):
    path = os.path.join(HERE, "kit", rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    peak = max(1e-9, max(abs(v) for v in samples))
    g = min(1.0, 0.5 / peak)
    fade = int(SR * 0.004)
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        fr = bytearray()
        for i, v in enumerate(samples):
            if i >= len(samples) - fade: v *= (len(samples) - i) / fade
            fr += struct.pack("<h", int(max(-1, min(1, v * g)) * 32767))
        w.writeframes(bytes(fr))

def bloop(f0, f1, dur, vol=0.4, decay=None, warmth=0.9):
    """muted water-drop bloop: plain sine sliding f0->f1 fast, soft low-pass, no bell overtones"""
    n = int(SR * dur); decay = decay or dur / 4.0
    out = []; ph = 0.0; lp = 0.0
    a = math.exp(-2 * math.pi * 1800 * warmth / SR)   # one-pole low-pass ~1.6 kHz
    for i in range(n):
        t = i / SR
        k = 1 - math.exp(-t / (dur * 0.18))            # quick glide, then settles
        f = f0 + (f1 - f0) * k
        ph += 2 * math.pi * f / SR
        env = min(1.0, t / 0.003) * math.exp(-t / decay)
        v = (math.sin(ph) + 0.08 * math.sin(2 * ph)) * env * vol
        lp = (1 - a) * v + a * lp
        out.append(lp)
    return out

# muted bloops, pitched low-mid like Serpantinum's own (rising = "on/open", falling = "off/close")
save("reusables/clickbutton/click.wav",  bloop(520, 860, 0.075, decay=0.02))
save("reusables/clickbutton/click2.wav", bloop(460, 760, 0.08, decay=0.022))
save("reusables/iconbutton/click.wav",   bloop(560, 900, 0.07, decay=0.018))
save("system/quick_click.wav",           bloop(600, 950, 0.06, decay=0.014, vol=0.32))
save("reusables/toggle/sfx.wav",         mix((0, bloop(420, 640, 0.07, decay=0.02)),
                                             (0.05, bloop(560, 900, 0.10, decay=0.028))))
save("reusables/switch/sfx.wav",         mix((0, bloop(480, 720, 0.07, decay=0.02)),
                                             (0.045, bloop(620, 980, 0.09, decay=0.025, vol=0.32))))
save("reusables/dropdown/click.wav",     bloop(440, 700, 0.08, decay=0.022))
save("reusables/dropdown/list.wav",      mix((0, bloop(400, 600, 0.06, decay=0.018, vol=0.3)),
                                             (0.045, bloop(480, 720, 0.06, decay=0.018, vol=0.3)),
                                             (0.09, bloop(560, 860, 0.09, decay=0.026, vol=0.3))))
save("reusables/draggable/tick.wav",     bloop(700, 900, 0.03, decay=0.008, vol=0.25))
# notification: the same bloops as a little rising "bl-bl-bloop" (D-F#-A), last one rings a bit longer
save("../notification/bloop.wav",        mix((0, bloop(430, 587, 0.12, decay=0.034, vol=0.36)),
                                             (0.085, bloop(540, 740, 0.12, decay=0.036, vol=0.38)),
                                             (0.18, bloop(640, 880, 0.34, decay=0.075, vol=0.46, warmth=0.8))))
print("kit built:", sum(len(f) for _, _, f in os.walk(os.path.join(HERE, "kit"))), "sounds")

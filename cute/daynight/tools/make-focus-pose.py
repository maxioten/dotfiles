#!/usr/bin/env python3
"""Builds assets/dn-focus.png: the girl in the pixel room with her phone put down, hand on the desk (focus mode).
400x2250 RGBA = ten 400x225 frames stacked: 0 rest, 1/2 finger taps, 3 hover, 4 reach, 5 stretch, 6-9 putting the phone down.
Alpha 255 = replace the video's pixel. Made from one frame of the video: python3 make-focus-pose.py VIDEO"""
import subprocess, sys, os, numpy as np
from PIL import Image
here = os.path.dirname(os.path.abspath(__file__))
vid = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser("~/Pictures/Wallpapers/wallpaper-wallsflow-com.mp4")
tmp = "/tmp/dn-focus-frame.png"
subprocess.run(["ffmpeg", "-nostdin", "-y", "-v", "error", "-ss", "0", "-i", vid, "-frames:v", "1", "-vf", "scale=400:225:flags=neighbor", tmp], check=True)
src = np.array(Image.open(tmp).convert("RGB"))
os.remove(tmp)

def C(h): return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], dtype=np.uint8)
img = src.copy()
touched = np.zeros(src.shape[:2], bool)
def put(x, y, h):
    img[y, x] = C(h); touched[y, x] = True

# 1. take away the raised forearm, the hand and the phone: rebuild what is behind them
X0, X1, Y0, Y1 = 290, 316, 118, 147          # box (x1, y1 exclusive)
for y in range(Y0, Y1):
    for x in range(X0, X1):
        if x <= 295 and y >= 141: continue      # the mug stays
        if x <= 297:   h = "251416"             # dark curtain
        elif x == 298: h = "28120c"
        elif x <= 301: h = "422a22"             # window frame wood
        elif x <= 303: h = "0a0809"
        else:                                   # the picture frame, then the shelf under it
            if y <= 140:
                h = "0f0800" if x == 304 else ("5e524b" if x <= 307 else ("312814" if x <= 313 else "312717"))
                if y < 123: h = "090909"
            elif y <= 142: h = "261917"
            elif y == 143: h = "1b1a23"
            else:          h = "462e26"
        put(x, y, h)

# 2. the forearm now lies along the desk: tidy its top edge with a soft highlight
for x in range(300, 316):
    put(x, 147, "2a2c50")
    put(x, 148, "4a4a7c" if x <= 310 else "3a3a67")
    for y in (149, 150, 151):
        put(x, y, "3a3a67")
for y in range(149, 154): put(300, y, "69658f")   # cuff
put(300, 148, "2a2c50"); put(301, 148, "2a2c50")

# 3. her hand resting on the desk (pointing left, toward the keyboard): six frames
#    0 rest, 1 first finger taps, 2 second finger taps, 3 hand lifted (hovering, thinking), 4 reaching left, 5 fingers stretched
PAL = {"a": "76505f", "b": "906276", "c": "a06a80", "d": "a87888", "o": "5e3a48", "s": "4a1a2e", "k": "69658f", "v": "3a3a67"}
REST = ["...abb",
        ".acdcb",
        "bcdcba",
        "oaaaoo",
        ".ssss."]
def sprite(fr):
    g = [list(r) for r in REST]; dx = dy = 0; extra = {}
    if fr == 1:                                    # first finger down
        g[2][0] = "o"; g[3][0] = "b"; g[4][0] = "s"
    elif fr == 2:                                  # second finger down
        g[1][2] = "c"; g[2][2] = "d"; g[3][1] = "b"; g[3][2] = "c"; g[4][1] = "o"
    elif fr == 3:                                  # lifted: the hand floats 1 px, its shadow gets small
        dy = -1; g[4] = list("......")
        extra = {(295, 153): "s", (296, 153): "s", (297, 153): "s"}
    elif fr == 4:                                  # reaching: the hand slides 1 px left, the sleeve follows
        dx = -1
        extra = {(299, y): "k" for y in range(149, 154)}
        extra.update({(300, y): "v" for y in range(149, 152)})
    elif fr == 5:                                  # stretch: fingertips up and apart
        g[0][2] = "a"; g[1][0] = "b"; g[1][1] = "c"; g[2][0] = "o"; g[3][0] = "."; g[4][0] = "."
    px = {}
    for j, row in enumerate(g):
        for i, ch in enumerate(row):
            if ch != ".": px[(294 + i + dx, 149 + j + dy)] = ch
    px.update(extra)
    return px

# the space the hand moves in gets a clean background in every frame (curtain above the desk, then the desk)
def hand_ground(f, t):
    for y in range(147, 156):
        for x in range(293, 300):
            if x <= 295 and y <= 153: h = None             # the mug: keep it
            elif y <= 151: h = "251416" if x <= 297 else ("28120c" if x == 298 else "422a22")
            elif y <= 153: h = "6f172e"
            else: h = "a54c68"
            if h: f[y, x] = C(h)
            t[y, x] = True

# 4. the phone, put down face-first on the desk, left of the mug
PHONE = {}
for x in range(277, 286):
    PHONE[(x, 154)] = "2b2842" if x > 277 else "4a4a7a"
    PHONE[(x, 155)] = "16141f"
for p in PHONE: touched[p[1], p[0]] = True        # these pixels always come from the patch (desk, or the phone on it)

import math
def seg(px, py, ax, ay, bx, by):
    vx, vy = bx - ax, by - ay; L = vx * vx + vy * vy
    u = max(0.0, min(1.0, ((px - ax) * vx + (py - ay) * vy) / L))
    cx, cy = ax + u * vx, ay + u * vy
    side = ((px - ax) * vy - (py - ay) * vx) / math.sqrt(L)     # which side of the arm (light top, dark bottom)
    return math.hypot(px - cx, py - cy), u, side

ELBOW = (311.0, 151.0)
def arm(f, wrist, hold=None):
    """the forearm from the elbow to the wrist, a cuff, her hand; hold = "up" | "flat" | None: the phone in her hand"""
    wx, wy = wrist
    dx, dy = wx - ELBOW[0], wy - ELBOW[1]; n = math.hypot(dx, dy); ux, uy = dx / n, dy / n
    for y in range(115, 160):
        for x in range(280, 318):
            d, u, side = seg(x + 0.5, y + 0.5, *ELBOW, wx, wy)
            if d > 3.9: continue
            if u > 0.86: h = "69658f"                                     # cuff
            elif side < -2.6: h = "4a4a7c"                               # lit top edge
            elif side > 2.4: h = "2a2c50"                                # shadow underneath
            else: h = "3a3a67"
            f[y, x] = C(h)
    hx, hy = wx + ux * 2.6, wy + uy * 2.6                                # the hand, just past the cuff
    for y in range(int(hy) - 3, int(hy) + 4):
        for x in range(int(hx) - 3, int(hx) + 4):
            r = math.hypot(x + 0.5 - hx, y + 0.5 - hy)
            if r < 2.8:
                h = "a87888" if (x + 0.5 - hx) + (y + 0.5 - hy) < -1.2 else ("a06a80" if r < 1.4 else "76505f")
                f[y, x] = C(h)
    if hold == "up":                                                     # phone upright in her fingers, screen toward us
        for y in range(int(hy) - 10, int(hy) + 1):
            for x in range(int(hx) - 6, int(hx) - 1):
                f[y, x] = C("5373be" if x > int(hx) - 6 else "062570")
    elif hold == "flat":                                                 # phone tipped over, almost flat
        for x in range(int(hx) - 9, int(hx) - 1):
            f[int(hy) - 2, x] = C("5373be"); f[int(hy) - 1, x] = C("5373be"); f[int(hy), x] = C("2b2842")

# frames 0-5: working hand (above). frames 6-9: putting the phone down (played backwards to pick it up)
PUT = [((301, 139), "up", False),      # 6: lowering, phone still up
       ((298, 145), "flat", False),    # 7: phone tipping flat
       ((289, 149), None, True),       # 8: reached over the mug, phone set on the desk
       ((294, 150), None, True)]       # 9: coming back
frames = []
for fr in range(10):
    f = img.copy(); t = touched.copy()
    if fr < 6 or PUT[fr - 6][2]:
        for (x, y), h in PHONE.items(): f[y, x] = C(h)
    if fr < 6:
        hand_ground(f, t)
        for (x, y), ch in sprite(fr).items():
            f[y, x] = C(PAL[ch]); t[y, x] = True
    else:
        hand_ground(f, t)
        for y in range(147, 154):                                        # lift the resting forearm off the desk
            for x in range(296, 311):
                if y <= 151: f[y, x] = C("251416" if x <= 297 else ("28120c" if x == 298 else ("422a22" if x <= 301 else ("0a0809" if x <= 303 else "462e26" if y <= 146 else "0a0809"))))
                else: f[y, x] = C("6f172e" if y <= 153 else "a54c68") if x <= 303 else f[y, x]
                t[y, x] = True
        w, hold, _ = PUT[fr - 6]
        arm(f, w, hold)
        for y in range(115, 160):
            for x in range(280, 318):
                if (f[y, x] != img[y, x]).any(): t[y, x] = True
    a = np.where(t, 255, 0).astype(np.uint8)[..., None]
    frames.append(np.concatenate([f, a], 2))
out = os.path.join(here, "..", "assets", "dn-focus.png")
Image.fromarray(np.concatenate(frames, 0), "RGBA").save(out)
# a preview of both frames, big
prev = np.concatenate([fr[114:162, 272:322, :3] for fr in frames[6:] + frames[:1]], 1)
Image.fromarray(prev).resize((prev.shape[1] * 4, prev.shape[0] * 4), Image.NEAREST).save("/tmp/dn-focus-preview.png")
print("wrote", os.path.normpath(out))

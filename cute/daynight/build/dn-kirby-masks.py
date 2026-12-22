#!/usr/bin/env python3
"""Day/night masks for the lock screen video kirby-1-wallsflow-com.mp4 (1920x1080).

kirby/mask.png (1920x1080, NEAREST)
    R = star window (sky + treeline)      G = sky tone of the clean plate: 0 upper teal, ~0.45 lower blue, 0.8-1 trees
    B = 255 moon/stars (hidden by day), 128 lights in the room (TV, claw machine, lightbox, wand)
kirby/light.png (960x540, LINEAR)
    R = daylight through the star window   G = warm glow (claw machine, lightbox, wand)   B = TV glow
"""
import io, os, subprocess
import numpy as np
from PIL import Image

D = os.path.dirname(os.path.abspath(__file__)) + "/../kirby/"
VIDEO = os.path.expanduser("~/Pictures/Wallpapers/kirby-1-wallsflow-com.mp4")
png = subprocess.run(["ffmpeg", "-v", "error", "-i", VIDEO, "-frames:v", "1", "-f", "image2pipe", "-vcodec", "png", "-"],
                     capture_output=True, check=True).stdout
a = np.asarray(Image.open(io.BytesIO(png)).convert("RGB")).astype(float)
H, W = a.shape[:2]
r, g, b = a[..., 0], a[..., 1], a[..., 2]
lum = (0.3*r + 0.59*g + 0.11*b) / 255
YY, XX = np.mgrid[0:H, 0:W]

def near(p, t): return (abs(r-p[0]) + abs(g-p[1]) + abs(b-p[2])) < t
def dil(x):
    o = x.copy(); o[1:] |= x[:-1]; o[:-1] |= x[1:]; o[:, 1:] |= x[:, :-1]; o[:, :-1] |= x[:, 1:]; return o
def grow(seed, allowed):
    m = seed & allowed
    while True:
        n = dil(m) & allowed
        if (n == m).all(): return m
        m = n

UP, LO, TL, TD = (0x1b, 0xb8, 0xc3), (0x00, 0x84, 0xac), (0x1c, 0x50, 0x88), (0x2a, 0x36, 0x59)
yel = (r > 180) & (g > 160) & (b < 200)
allowed = near(UP, 60) | near(LO, 60) | near(TL, 50) | near(TD, 40) | yel
seed = np.zeros((H, W), bool); seed[300, 600] = True
win = grow(seed, allowed)
# fill holes (stars, moon outline): everything not reachable from the border through ~win
bord = np.zeros((H, W), bool); bord[0, :] = bord[-1, :] = bord[:, 0] = bord[:, -1] = True
outside = grow(bord, ~win)
win = ~outside

# moon + stars: anything yellow/pale or not a sky/tree colour inside the window
sky_like = near(UP, 60) | near(LO, 60) | near(TL, 50) | near(TD, 40)
moon = win & ~sky_like
moon = dil(dil(moon)) & win

# clean plate tone: nearest reference colour, moon/stars in-painted from their surroundings
refs = np.array([UP, LO, TL, TD], float); tv = np.array([0.0, 0.45, 0.8, 1.0])
d = ((a[:, :, None, :] - refs[None, None]) ** 2).sum(-1)
tone = tv[d.argmin(-1)]
known = win & ~moon
tone = np.where(known, tone, 0.0); k = known.astype(float)
for _ in range(60):
    s = np.zeros_like(tone); c = np.zeros_like(tone)
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        s += np.roll(np.roll(tone * k, dy, 0), dx, 1); c += np.roll(np.roll(k, dy, 0), dx, 1)
    fill = (k == 0) & (c > 0) & win
    tone = np.where(fill, s / np.maximum(c, 1), tone); k = np.where(fill, 1.0, k)

def box(x0, y0, x1, y1): return (XX >= x0) & (XX <= x1) & (YY >= y0) & (YY <= y1)
tvs = box(1410, 352, 1545, 470)
claw = box(8, 534, 232, 812)
lightbox = box(856, 688, 944, 826) & (lum > 0.45)
wand = box(1505, 585, 1600, 660) & (lum > 0.55)
lights = tvs | claw | lightbox | wand

B = np.zeros((H, W), np.uint8); B[lights] = 128; B[moon] = 255
mask = np.dstack([win * 255, np.clip(tone, 0, 1) * 255 * win, B]).astype(np.uint8)
Image.fromarray(mask).save(D + "mask.png")

def blur(m, sig):
    k = np.exp(-0.5 * (np.arange(-3*sig, 3*sig+1) / sig) ** 2); k /= k.sum()
    f = lambda x: np.convolve(np.pad(x, len(k)//2, mode="edge"), k, "valid")
    return np.apply_along_axis(f, 1, np.apply_along_axis(f, 0, m))
h2 = lambda m: m.reshape(H//2, 2, W//2, 2).mean(axis=(1, 3))
wl = h2(win.astype(float)); wl = blur(wl, 30) * 1.6 + blur(wl, 90) * 1.6
wl = np.clip(wl, 0, 1)
warm = blur(h2(claw.astype(float)), 45) * 1.6 + blur(h2((lightbox | box(856, 688, 944, 826)).astype(float)), 25) * 2.2 \
     + blur(h2(wand.astype(float)), 18) * 3.0
tvg = blur(h2(tvs.astype(float)), 35) * 2.2
light = np.dstack([wl, np.clip(warm, 0, 1), np.clip(tvg, 0, 1)])
Image.fromarray((light * 255).round().astype(np.uint8)).save(D + "light.png")
print("window", int(win.sum()), "moon/stars", int(moon.sum()), "lights", int(lights.sum()))

# ---- sunbeam: the star window's light patch thrown into the room (half res) ----
# R = morning (sun on one side), G = afternoon (mirror direction); sheared + stretched copy of the window, soft edges
def throw(m, dx, dy, sy):
    hh, ww = m.shape
    yy, xx = np.mgrid[0:hh, 0:ww]
    cy = 140                                   # top of the star (half res); stretch downward from there
    sy_src = cy + (yy - cy - dy) / sy
    sx_src = xx - dx * np.clip((yy - cy) / (dy + 160), 0, 1.4)
    iy = np.clip(np.round(sy_src).astype(int), 0, hh - 1); ix = np.clip(np.round(sx_src).astype(int), 0, ww - 1)
    ok = (sy_src >= 0) & (sy_src < hh) & (sx_src >= 0) & (sx_src < ww)
    return m[iy, ix] * ok
w2 = h2(win.astype(float))
falloff = lambda p: p * np.clip(1.0 - (np.mgrid[0:H//2, 0:W//2][0] - 200) / 340.0, 0.25, 1.0)
morning = falloff(blur(throw(w2, 150, 190, 1.25), 3)) * (1 - blur(w2, 2))
afternoon = falloff(blur(throw(w2, -150, 190, 1.25), 3)) * (1 - blur(w2, 2))
beam = np.dstack([np.clip(morning, 0, 1), np.clip(afternoon, 0, 1), np.zeros_like(morning)])
Image.fromarray((beam * 255).round().astype(np.uint8)).save(D + "beam.png")
print("beam written")

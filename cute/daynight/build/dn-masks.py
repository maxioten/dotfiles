#!/usr/bin/env python3
"""Builds the day/night masks for wallpaper-wallsflow-com.mp4 (pixel art, 10 video px per art pixel).

assets/dn-mask.png  (400x225, sample NEAREST)
    R = sky (255)            G = outside/city (255)
    B = lights: 255 always-on (signs, beacons, lit windows, monitor, clock, AC display)
                153 phone zone (emissive decided in the shader by colour: the phone moves)
                20..120 window that switches on at night; (B-20)/100 = when (0 early .. 1 late)
assets/dn-light.png (200x113, sample LINEAR)
    R = daylight reaching the room from the window   G = monitor + phone glow   B = city light bloom
"""
import os, subprocess, colorsys, random
import numpy as np
from PIL import Image, ImageDraw

D = os.path.dirname(os.path.abspath(__file__)) + "/../"
VIDEO = os.path.expanduser("~/Pictures/Wallpapers/wallpaper-wallsflow-com.mp4")
H, W = 225, 400

png = subprocess.run(["ffmpeg", "-v", "error", "-i", VIDEO, "-frames:v", "1", "-f", "image2pipe",
                      "-vcodec", "png", "-"], capture_output=True, check=True).stdout
import io
a = np.asarray(Image.open(io.BytesIO(png)).convert("RGB")).astype(float)
n = np.median(a[:H*10, :W*10].reshape(H, 10, W, 10, 3)[:, 3:7, :, 3:7], axis=(1, 3)).round().astype(int)
r, g, b = n[..., 0], n[..., 1], n[..., 2]
lum = (r*3 + g*6 + b) / 10
hsv = np.array([[colorsys.rgb_to_hsv(*(n[y, x]/255)) for x in range(W)] for y in range(H)])
h, s, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]
YY, XX = np.mgrid[0:H, 0:W]

def poly(p):
    m = Image.new("L", (W, H), 0); ImageDraw.Draw(m).polygon(p, fill=255); return np.asarray(m) > 0
def dil(m, k):
    o = m.copy()
    for dy in range(-k, k+1):
        for dx in range(-k, k+1):
            o |= np.roll(np.roll(m, dy, 0), dx, 1)
    return o
def comps(m):
    seen = np.zeros_like(m); out = []
    for y0, x0 in zip(*np.nonzero(m)):
        if seen[y0, x0]: continue
        c = [(y0, x0)]; seen[y0, x0] = 1; i = 0
        while i < len(c):
            y, x = c[i]; i += 1
            for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                yy, xx = y+dy, x+dx
                if 0 <= yy < H and 0 <= xx < W and m[yy, xx] and not seen[yy, xx]:
                    seen[yy, xx] = 1; c.append((yy, xx))
        out.append(c)
    return out
def near(pal, t):
    m = np.zeros((H, W), bool)
    for p in pal:
        m |= (abs(r-p[0]) + abs(g-p[1]) + abs(b-p[2])) < t
    return m

# ---- window opening, frame, things in front of it ----
win = poly([(124, 8), (272, 40), (273, 147), (116, 149)])
mon = poly([(205, 111), (245, 110), (249, 144), (209, 146)])
frame = (lum < 75) & (r > b + 6)
hl = dil(frame, 3) & (near([(224, 140, 150)], 30) | near([(164, 65, 76)], 16))
plant = (g > r + 5) & (g > b) & (XX > 258) & (YY > 118)
plant = dil(plant, 1) & (XX > 258) & (YY > 118)

# ---- sky: palette from the top of the panes, large connected areas ----
band = win & (YY >= 18) & (YY < 42) & (lum > 30) & ~frame
cols, cnt = np.unique(n[band], axis=0, return_counts=True)
pal = [tuple(c) for c, k in zip(cols, cnt) if k >= 3]
bad = [(224, 140, 150), (165, 65, 76), (223, 140, 156)]
pal = [c for c in pal if min(sum(abs(c[i]-q[i]) for i in range(3)) for q in bad) >= 20]
pal = [c for c in pal if min(sum(abs(c[i]-q[i]) for i in range(3)) for q in [(174, 83, 119), (94, 90, 122)]) >= 16]
pal += [(221, 116, 163)]                       # brightest cloud pink
cand = near(pal, 14) & (YY >= 5) & (YY < 150) & (XX >= 110) & (XX < 280)
sky = np.zeros((H, W), bool)
for c in comps(cand):
    if len(c) >= 25:
        for p in c: sky[p] = True
sky &= ~mon
sky[110:150, 203:252] = False

out = win & ~frame & ~hl & ~mon & ~plant
out |= sky
city = out & ~sky

# ---- lights ----
warm = (h > 0.03) & (h < 0.2) & (v > 0.75) & (s > 0.3)
pale = (h > 0.05) & (h < 0.2) & (v > 0.65) & (s < 0.3) & (s > 0.08)
red = ((h < 0.02) | (h > 0.98)) & (s > 0.6) & (v > 0.8)
neon = (s > 0.5) & (v > 0.55) & (((h > 0.25) & (h < 0.55)) | ((h > 0.7) & (h < 0.85)))
E = city & (warm | red | neon)
E |= city & (XX >= 121) & (XX <= 139) & (YY >= 78) & (YY <= 83)          # the red "YKU" sign
P = city & pale & ~E

# interior lights: screens/displays (saturated cyan..blue..violet, bright)
ie = ~out & (v > 0.5) & (s > 0.5) & (h > 0.3) & (h < 0.75)
phone = (XX >= 288) & (XX <= 305) & (YY >= 115) & (YY <= 136)
screen = mon & (lum > 40)                                                 # whole monitor screen incl. icons
ie = (ie & ~phone) | screen

# night windows: dark 1-2 row cells in the buildings + pale (reflective) windows
cand = city & (lum < 52) & (b >= r) & ~E & ~P
wins = []
for c in comps(cand):
    ys = [p[0] for p in c]; xs = [p[1] for p in c]
    hh = max(ys)-min(ys)+1; ww = max(xs)-min(xs)+1
    if 2 <= len(c) <= 12 and hh <= 2 and ww <= 6 and len(c) == hh*ww:
        wins.append(c)
wins += comps(P)
rnd = random.Random(7)

B = np.zeros((H, W), np.uint8)
for c in wins:
    t = rnd.random()
    for p in c: B[p] = 20 + int(round(t*100))
B[E] = 255
B[ie] = 255
B[phone & ~out] = 153

mask = np.dstack([sky*255, out*255, B]).astype(np.uint8)
Image.fromarray(mask).save(D + "assets/dn-mask.png")

# ---- smooth light maps (half res) ----
def blur(m, sig):
    k = np.exp(-0.5*(np.arange(-3*sig, 3*sig+1)/sig)**2); k /= k.sum()
    m = np.apply_along_axis(lambda x: np.convolve(np.pad(x, len(k)//2, mode="edge"), k, "valid"), 0, m)
    return np.apply_along_axis(lambda x: np.convolve(np.pad(x, len(k)//2, mode="edge"), k, "valid"), 1, m)
def half(m):
    return m[:224].reshape(112, 2, 200, 2).mean(axis=(1, 3))
# daylight: the window opening, spread wide, strongest below it (light falls down onto desk/bed/floor)
wl = blur(blur(win.astype(float), 14)[:, :], 1) * 0.6 + blur(win.astype(float), 45) * 1.4
wl = np.clip(wl / np.percentile(wl[win], 60), 0, 1.0)
mg = blur(screen.astype(float), 22) * 3.2 + blur((phone & ie | phone & ~out & (v > 0.5) & (h > 0.45) & (h < 0.75)).astype(float), 6) * 2.5
mg = np.clip(mg, 0, 1)
cb = np.clip(blur(E.astype(float), 3) * 2.2, 0, 1) * win
light = np.dstack([half(wl), half(mg), half(cb)])
Image.fromarray((np.clip(light, 0, 1)*255).round().astype(np.uint8)).save(D + "assets/dn-light.png")
print("sky", sky.sum(), "city", city.sum(), "lights", int(E.sum()), "screens", int(ie.sum()), "night windows", len(wins))

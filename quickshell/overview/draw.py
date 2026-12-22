#!/usr/bin/env python3
"""draw.py save|copy FILE: turns the drawing of Studio.qml into a picture (4x as big, hard pixels). Prints where it went."""
import json, os, struct, subprocess, sys, time, zlib
d = json.load(open(sys.argv[2])); W, H, Z = d["w"], d["h"], 4
col = [bytes(int(c[i:i + 2], 16) for i in (1, 3, 5)) for c in d["table"]]
cells = []
for n, c in zip(d["rle"][::2], d["rle"][1::2]): cells += [c] * n
rows = b"".join((b"\0" + b"".join(col[c] * Z for c in cells[y * W:(y + 1) * W])) * Z for y in range(H))
def part(t, b): return struct.pack(">I", len(b)) + t + b + struct.pack(">I", zlib.crc32(t + b))
png = b"\x89PNG\r\n\x1a\n" + part(b"IHDR", struct.pack(">IIBBBBB", W * Z, H * Z, 8, 2, 0, 0, 0)) + part(b"IDAT", zlib.compress(rows, 9)) + part(b"IEND", b"")
if sys.argv[1] == "copy": subprocess.run(["wl-copy", "--type", "image/png"], input=png, check=True); print("clipboard")
else:
    p = subprocess.run(["xdg-user-dir", "PICTURES"], capture_output=True, text=True).stdout.strip() or os.path.expanduser("~/Pictures")
    p = os.path.join(os.environ.get("CUTE_DRAW_DIR") or p, "Drawings"); os.makedirs(p, exist_ok=True); f = os.path.join(p, time.strftime("drawing %Y-%m-%d %H.%M.%S.png")); open(f, "wb").write(png); print(f)

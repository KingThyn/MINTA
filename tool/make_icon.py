"""Membuat ikon launcher MINTA (adaptif + cadangan untuk Android lama).

Jalankan dari akar proyek:  python3 tool/make_icon.py
Perlu Pillow. Menulis ke android/app/src/main/res/.
"""
import os
from PIL import Image, ImageDraw

RES = "android/app/src/main/res"
MINT = (31, 166, 122, 255)
MINT_DARK = (18, 110, 80, 255)
WHITE = (255, 255, 255, 255)
SS = 4  # supersampling agar tepi halus


def glyph(size, safe):
    """Huruf M putih di dalam zona aman (fraksi `safe` dari sisi), latar transparan."""
    n = size * SS
    img = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    box = n * safe
    left, right = (n - box) / 2, (n + box) / 2
    top, bottom = n * 0.5 - box * 0.36, n * 0.5 + box * 0.36
    w = box * 0.17
    mid_x, mid_y = n / 2, top + (bottom - top) * 0.62
    pts = [(left + w / 2, bottom), (left + w / 2, top + w / 2), (mid_x, mid_y),
           (right - w / 2, top + w / 2), (right - w / 2, bottom)]
    d.line(pts, fill=WHITE, width=int(w), joint="curve")
    for x, y in (pts[0], pts[-1], pts[1], pts[3]):
        d.ellipse([x - w / 2, y - w / 2, x + w / 2, y + w / 2], fill=WHITE)
    return img.resize((size, size), Image.LANCZOS)


def save(img, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path)


# --- ikon adaptif: lapisan depan 108dp, zona aman tengah 66%
fg_sizes = {"mdpi": 108, "hdpi": 162, "xhdpi": 216, "xxhdpi": 324, "xxxhdpi": 432}
for dens, px in fg_sizes.items():
    save(glyph(px, 0.58), f"{RES}/drawable-{dens}/ic_launcher_foreground.png")

os.makedirs(f"{RES}/mipmap-anydpi-v26", exist_ok=True)
with open(f"{RES}/mipmap-anydpi-v26/ic_launcher.xml", "w") as f:
    f.write("""<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@drawable/ic_launcher_foreground"/>
    <monochrome android:drawable="@drawable/ic_launcher_foreground"/>
</adaptive-icon>
""")
with open(f"{RES}/values/ic_launcher_background.xml", "w") as f:
    f.write("""<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#1FA67A</color>
</resources>
""")

# --- ikon lama (Android < 8): kotak membulat penuh
legacy = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
for dens, px in legacy.items():
    n = px * SS
    base = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    ImageDraw.Draw(base).rounded_rectangle([0, 0, n - 1, n - 1], radius=int(n * 0.22), fill=MINT)
    base = base.resize((px, px), Image.LANCZOS)
    base.alpha_composite(glyph(px, 0.58))
    save(base, f"{RES}/mipmap-{dens}/ic_launcher.png")

# --- ikon besar untuk toko (Google Play 512x512)
n = 512 * SS
big = Image.new("RGBA", (n, n), MINT)
big = big.resize((512, 512), Image.LANCZOS)
big.alpha_composite(glyph(512, 0.58))
os.makedirs("tool/out", exist_ok=True)
big.convert("RGB").save("tool/out/ikon-play-store-512.png")
print("ikon selesai")

"""Uygulama ikonlarını üretir (A/B daire kimliği). Çalıştır: python scripts/generate_icons.py"""
import os, json
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RES = os.path.join(ROOT, 'android/app/src/main/res')
CREAM = (245, 242, 236, 255)
A = (242, 84, 45, 255); A2 = (217, 56, 30, 255)
B = (47, 91, 255, 255); B2 = (29, 62, 216, 255)
S = 2048  # çalışma tuvali
FONT = 'C:/Windows/Fonts/arialbd.ttf'

def grad_circle(cx, cy, r, c1, c2):
    layer = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    g = Image.new('RGBA', (S, S))
    px = g.load()
    for y in range(max(0, cy - r), min(S, cy + r)):
        for x in range(max(0, cx - r), min(S, cx + r)):
            t = ((x - (cx - r)) + (y - (cy - r))) / (4 * r)
            px[x, y] = tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(4))
    m = Image.new('L', (S, S), 0)
    ImageDraw.Draw(m).ellipse((cx - r, cy - r, cx + r, cy + r), fill=255)
    layer.paste(g, (0, 0), m)
    return layer

def art(scale, bg=None, mono=False):
    """İki örtüşen daire; scale tuvalin kapladığı genişlik oranı."""
    im = Image.new('RGBA', (S, S), bg or (0, 0, 0, 0))
    span = S * scale
    r = int(span * 0.34)
    off = int(r * 0.66)
    cy = S // 2
    ax, bx = S // 2 - off, S // 2 + off
    ring = int(r * 0.11)
    if mono:
        d = ImageDraw.Draw(im)
        d.ellipse((ax - r, cy - r, ax + r, cy + r), fill=(255, 255, 255, 255))
        d.ellipse((bx - r - ring, cy - r - ring, bx + r + ring, cy + r + ring), fill=(0, 0, 0, 0))
        d2 = Image.new('RGBA', (S, S), (0, 0, 0, 0))
        ImageDraw.Draw(d2).ellipse((bx - r, cy - r, bx + r, cy + r), fill=(255, 255, 255, 255))
        im = Image.alpha_composite(im, d2)
        return im
    im = Image.alpha_composite(im, grad_circle(ax, cy, r, A, A2))
    d = ImageDraw.Draw(im)
    d.ellipse((bx - r - ring, cy - r - ring, bx + r + ring, cy + r + ring), fill=bg or CREAM)
    im = Image.alpha_composite(im, grad_circle(bx, cy, r, B, B2))
    f = ImageFont.truetype(FONT, int(r * 0.95))
    d = ImageDraw.Draw(im)
    for ch, x in (('A', ax - int(r * 0.12)), ('B', bx + int(r * 0.12))):
        d.text((x, cy), ch, font=f, fill=(255, 255, 255, 255), anchor='mm')
    return im

def save(img, path, size):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.resize((size, size), Image.LANCZOS).save(path)

dens = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}
full = art(0.84, CREAM)                      # legacy + store: tam ikon
fg = art(0.58)                                # adaptive ön plan (güvenli alan)
mono = art(0.58, mono=True)                   # tema ikonu
for n, k in dens.items():
    save(full, f'{RES}/mipmap-{n}/ic_launcher.png', int(48 * k))
    save(full, f'{RES}/mipmap-{n}/ic_launcher_round.png', int(48 * k))
    save(fg, f'{RES}/mipmap-{n}/ic_launcher_foreground.png', int(108 * k))
    save(mono, f'{RES}/mipmap-{n}/ic_launcher_monochrome.png', int(108 * k))
    # bildirim: beyaz tek renkli, 24dp
    save(art(0.9, mono=True), f'{RES}/drawable-{n}/ic_stat_notify.png', int(24 * k))

os.makedirs(f'{RES}/mipmap-anydpi-v26', exist_ok=True)
open(f'{RES}/mipmap-anydpi-v26/ic_launcher.xml', 'w', encoding='utf-8').write(
'''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome"/>
</adaptive-icon>
''')
open(f'{RES}/mipmap-anydpi-v26/ic_launcher_round.xml', 'w', encoding='utf-8').write(
open(f'{RES}/mipmap-anydpi-v26/ic_launcher.xml', encoding='utf-8').read())
open(f'{RES}/values/colors.xml', 'w', encoding='utf-8').write(
'''<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#F5F2EC</color>
    <color name="ic_stat_color">#F2542D</color>
</resources>
''')

# Play Store 512 (kenarsız kare, Play köşeyi kendi yuvarlar) ve iOS (alfasız)
os.makedirs(f'{ROOT}/store', exist_ok=True)
save(full, f'{ROOT}/store/play_icon_512.png', 512)
ios = f'{ROOT}/ios/Runner/Assets.xcassets/AppIcon.appiconset'
if os.path.isdir(ios):
    for e in json.load(open(f'{ios}/Contents.json'))['images']:
        w = float(e['size'].split('x')[0]) * int(e['scale'][0])
        p = f"{ios}/{e['filename']}"
        full.convert('RGB').resize((int(w), int(w)), Image.LANCZOS).save(p)
print('ok')

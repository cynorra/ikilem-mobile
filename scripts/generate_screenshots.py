"""Gerçek uygulama ekran görüntülerinden Play Store görselleri üretir.
Girdi: store/raw/*.png (emulatör, 810x1440, İngilizce). Çıktı: store/screenshots/en-US/*.png (1080x1920)."""
import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW, OUT = f'{ROOT}/store/raw', f'{ROOT}/store/screenshots/en-US'
os.makedirs(OUT, exist_ok=True)
W, H = 1080, 1920
CREAM = (245, 242, 236)
H1 = ImageFont.truetype('C:/Windows/Fonts/ariblk.ttf', 96)
H2 = ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', 40)

SHOTS = [  # (ham dosya, başlık satırları, alt başlık); çıktı adı sıraya göre numaralanır
    ('01_today', ['One dilemma.', 'Every day.'], 'Pick A or B in 30 seconds.'),
    ('02_predict', ['Guess the crowd.'], 'How many picked your side?'),
    ('03_lobby', ['Beat your friends.'], 'Private lobbies with a 6-character code.'),
    ('05_profile_top', ['Build your streak.'], 'Play daily. Climb your score.'),
    ('04_profile_axes', ['Discover your', 'persona.'], 'Your choices shape who you are.'),
]

def background():
    bg = Image.new('RGB', (W, H), CREAM)
    for color, cx, cy, r in (((242, 84, 45), 80, 60, 900), ((47, 91, 255), W - 60, H - 40, 1000)):
        glow = Image.new('L', (W, H), 0)
        ImageDraw.Draw(glow).ellipse((cx - r, cy - r, cx + r, cy + r), fill=38)
        glow = glow.filter(ImageFilter.GaussianBlur(260))
        bg.paste(Image.new('RGB', (W, H), color), (0, 0), glow)
    return bg

def phone(shot):
    s = Image.open(f'{RAW}/{shot}.png').convert('RGB')
    s = s.crop((0, 62, s.width, s.height))             # sistem durum çubuğu saatini kırp
    sw = 780
    sh = int(sw * s.height / s.width)
    s = s.resize((sw, sh), Image.LANCZOS)
    bez = 16
    fw, fh = sw + 2 * bez, sh + 2 * bez
    frame = Image.new('RGBA', (fw, fh), (0, 0, 0, 0))
    d = ImageDraw.Draw(frame)
    d.rounded_rectangle((0, 0, fw - 1, fh - 1), 70, fill=(22, 24, 28, 255))
    d.rounded_rectangle((2, 2, fw - 3, fh - 3), 68, outline=(90, 94, 102, 255), width=2)
    mask = Image.new('L', (sw, sh), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, sw - 1, sh - 1), 56, fill=255)
    frame.paste(s, (bez, bez), mask)
    return frame

for n, (shot, head, sub) in enumerate(SHOTS, 1):
    img = background()
    d = ImageDraw.Draw(img)
    y = 110
    for line in head:
        d.text((W // 2, y), line, font=H1, fill=(20, 22, 26), anchor='mt')
        y += 112
    d.text((W // 2, y + 22), sub, font=H2, fill=(107, 112, 122), anchor='mt')
    ph = phone(shot)
    px, py = (W - ph.width) // 2, 560
    shadow = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle((px, py + 30, px + ph.width, py + ph.height + 30), 70, fill=(20, 22, 26, 70))
    shadow = shadow.filter(ImageFilter.GaussianBlur(40))
    img = Image.alpha_composite(img.convert('RGBA'), shadow)
    img.alpha_composite(ph, (px, py))
    img.convert('RGB').save(f'{OUT}/{n:02d}_{shot.split("_", 1)[1]}.png')
print('ok')

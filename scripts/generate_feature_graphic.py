"""Play Store feature graphic 1024x500 -> store/feature_graphic_1024x500.png"""
import os, importlib.util
from PIL import Image, ImageDraw, ImageFont
here = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(here, 'generate_icons.py'), encoding='utf-8').read().split("dens = {")[0]
ns = {'__file__': os.path.join(here, 'generate_icons.py')}
exec(src, ns)
art, CREAM, FONT, ROOT = ns['art'], ns['CREAM'], ns['FONT'], ns['ROOT']
W, H = 1024, 500
canvas = Image.new('RGB', (W, H), CREAM[:3])
mark = art(0.84, (0, 0, 0, 0)).crop((30, 380, 2018, 1668))
mark = mark.resize((470, int(470 * mark.height / mark.width)), Image.LANCZOS)
canvas.paste(mark, (W - mark.width - 20, (H - mark.height) // 2), mark)
d = ImageDraw.Draw(canvas)
d.text((60, 120), 'Dilemma', font=ImageFont.truetype(FONT, 100), fill=(20, 22, 26))
d.text((64, 250), 'One daily this-or-that.', font=ImageFont.truetype(FONT, 34), fill=(60, 64, 72))
d.text((64, 300), 'Vote. Guess the crowd.', font=ImageFont.truetype(FONT, 28), fill=(110, 115, 125))
d.text((64, 338), 'Beat your friends.', font=ImageFont.truetype(FONT, 28), fill=(110, 115, 125))
os.makedirs(os.path.join(ROOT, 'store'), exist_ok=True)
canvas.save(os.path.join(ROOT, 'store', 'feature_graphic_1024x500.png'))
print('ok')

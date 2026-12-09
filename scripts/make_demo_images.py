"""Draws simple illustrated SAMPLE pictures for demo listings (no real photos)."""
from PIL import Image, ImageDraw, ImageFont
import random, os
W, H = 800, 560
OUT = os.path.join(os.path.dirname(__file__), '..', 'public', 'demo')
try:
    FONT = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 22)
except OSError:
    FONT = ImageFont.load_default()

def sky(d, top, bottom):
    for y in range(H):
        t = y / H
        d.line([(0, y), (W, y)], fill=tuple(int(top[i] * (1 - t) + bottom[i] * t) for i in range(3)))

def label(im):
    d = ImageDraw.Draw(im, 'RGBA')
    d.rounded_rectangle([16, H - 56, 226, H - 16], 12, fill=(15, 23, 42, 170))
    d.text((32, H - 49), 'Sample picture', font=FONT, fill=(255, 255, 255))

def building(name, wall, accent, floors, seed):
    random.seed(seed)
    im = Image.new('RGB', (W, H)); d = ImageDraw.Draw(im, 'RGBA')
    sky(d, (186, 222, 245), (240, 246, 250))
    d.ellipse([620, 50, 700, 130], fill=(255, 214, 120))
    d.rectangle([0, 470, W, H], fill=(196, 180, 150))
    d.rectangle([0, 460, W, 476], fill=(150, 150, 150))
    x0, x1 = 170, 630
    top = 460 - floors * 80
    d.rectangle([x0 + 14, top + 14, x1 + 14, 460], fill=(0, 0, 0, 40))
    d.rectangle([x0, top, x1, 460], fill=wall)
    d.rectangle([x0 - 10, top - 14, x1 + 10, top], fill=accent)
    for f in range(floors):
        y = top + 18 + f * 80
        for k in range(5):
            x = x0 + 24 + k * 88
            d.rectangle([x, y, x + 56, y + 46], fill=(120, 170, 200))
            d.rectangle([x, y, x + 56, y + 46], outline=(255, 255, 255), width=4)
            d.line([(x + 28, y), (x + 28, y + 46)], fill=(255, 255, 255), width=3)
        d.rectangle([x0, y + 56, x1, y + 62], fill=accent)
    d.rectangle([370, 390, 430, 460], fill=(110, 70, 40))
    for tx in (60, 720):
        d.rectangle([tx - 6, 400, tx + 6, 470], fill=(110, 80, 50))
        d.ellipse([tx - 46, 320, tx + 46, 420], fill=(70, 150, 90))
    label(im); im.save(os.path.join(OUT, name + '.webp'), quality=82)

def room(name, wall, floor, beds, extra, seed):
    random.seed(seed)
    im = Image.new('RGB', (W, H)); d = ImageDraw.Draw(im)
    d.rectangle([0, 0, W, 380], fill=wall)
    d.polygon([(0, 380), (W, 380), (W, H), (0, H)], fill=floor)
    d.rectangle([520, 70, 720, 230], fill=(200, 230, 250)); d.rectangle([520, 70, 720, 230], outline=(255, 255, 255), width=8)
    d.line([(620, 70), (620, 230)], fill=(255, 255, 255), width=6)
    for b in range(beds):
        x = 40 + b * 250
        d.rectangle([x, 330, x + 220, 420], fill=(120, 85, 60))
        d.rectangle([x + 6, 300, x + 214, 345], fill=(245, 245, 245))
        d.rectangle([x + 6, 318, x + 214, 345], fill=(70, 110, 170) if b % 2 == 0 else (200, 110, 80))
        d.rounded_rectangle([x + 12, 286, x + 72, 312], 8, fill=(255, 255, 255))
        if extra == 'bunk':
            d.rectangle([x, 170, x + 220, 200], fill=(120, 85, 60)); d.rectangle([x + 6, 150, x + 214, 175], fill=(90, 140, 120))
            d.rectangle([x, 150, x + 8, 420], fill=(90, 60, 40)); d.rectangle([x + 212, 150, x + 220, 420], fill=(90, 60, 40))
    if extra in ('study', 'single'):
        d.rectangle([450, 300, 720, 316], fill=(140, 100, 70)); d.rectangle([460, 316, 474, 420], fill=(120, 85, 60)); d.rectangle([696, 316, 710, 420], fill=(120, 85, 60))
        d.rectangle([600, 250, 640, 300], fill=(240, 200, 90)); d.polygon([(590, 250), (650, 250), (630, 220), (610, 220)], fill=(250, 220, 120))
        d.rectangle([480, 270, 560, 300], fill=(80, 120, 180))
    label(im); im.save(os.path.join(OUT, name + '.webp'), quality=82)

def mess(name):
    im = Image.new('RGB', (W, H)); d = ImageDraw.Draw(im)
    d.rectangle([0, 0, W, H], fill=(250, 240, 225))
    for r in range(2):
        y = 230 + r * 150
        d.rectangle([60, y, 740, y + 20], fill=(150, 105, 70))
        for k in range(5):
            x = 110 + k * 130
            d.ellipse([x, y - 40, x + 80, y + 4], fill=(255, 255, 255)); d.ellipse([x + 16, y - 32, x + 64, y - 6], fill=(230, 160, 60))
    d.rectangle([60, 60, 740, 110], fill=(60, 120, 110))
    d.text((300, 72), 'Mess / dining', font=FONT, fill=(255, 255, 255))
    label(im); im.save(os.path.join(OUT, name + '.webp'), quality=82)

def flat(name, kind):
    im = Image.new('RGB', (W, H)); d = ImageDraw.Draw(im)
    d.rectangle([0, 0, W, 390], fill=(236, 232, 224)); d.rectangle([0, 390, W, H], fill=(190, 160, 120))
    if kind == 'living':
        d.rounded_rectangle([90, 280, 470, 400], 20, fill=(70, 100, 140)); d.rounded_rectangle([90, 240, 470, 300], 20, fill=(90, 120, 160))
        d.rectangle([540, 140, 720, 260], fill=(30, 30, 30)); d.rectangle([600, 260, 660, 400], fill=(150, 110, 80))
    else:
        d.rectangle([60, 250, 740, 400], fill=(250, 250, 250)); d.rectangle([60, 240, 740, 258], fill=(120, 120, 120))
        for k in range(4): d.rectangle([80 + k * 170, 280, 220 + k * 170, 380], outline=(180, 180, 180), width=4)
        d.rectangle([90, 80, 360, 200], fill=(250, 250, 250)); d.ellipse([480, 190, 540, 240], fill=(90, 90, 90)); d.ellipse([570, 190, 630, 240], fill=(90, 90, 90))
    label(im); im.save(os.path.join(OUT, name + '.webp'), quality=82)

building('hostel-1', (236, 220, 200), (200, 90, 60), 4, 1)
building('hostel-2', (220, 232, 240), (30, 60, 110), 4, 2)
building('hostel-3', (245, 236, 210), (20, 130, 120), 3, 3)
building('pg-1', (240, 228, 228), (150, 60, 90), 3, 4)
building('pg-2', (228, 240, 228), (40, 120, 80), 3, 5)
building('building-1', (250, 244, 230), (180, 130, 60), 2, 6)
building('building-2', (232, 232, 240), (90, 90, 140), 5, 7)
building('flat-1', (240, 236, 228), (60, 90, 120), 5, 8)
room('room-bunk', (230, 236, 242), (180, 150, 115), 2, 'bunk', 9)
room('room-double', (243, 236, 222), (170, 135, 100), 2, None, 10)
room('room-single', (226, 238, 232), (175, 145, 110), 1, 'single', 11)
room('room-study', (238, 232, 244), (165, 135, 105), 1, 'study', 12)
mess('mess')
flat('flat-living', 'living')
flat('flat-kitchen', 'kitchen')
print(sorted(os.listdir(OUT)))

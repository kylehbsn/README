"""Draws Cod Almighty's original textures and decals from scratch.

Everything is generated here (noise, shapes and text), so it is all ours.
Run: python3 tools/make_textures.py art/textures FONT_DIR
FONT_DIR holds lucky.ttf (Luckiest Guy) and fredoka.ttf (Fredoka) from Google Fonts.
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = sys.argv[1] if len(sys.argv) > 1 else "."
FONTS = sys.argv[2] if len(sys.argv) > 2 else "."
os.makedirs(OUT, exist_ok=True)
RNG = np.random.default_rng(7)


def font(name, size):
    return ImageFont.truetype(os.path.join(FONTS, name), size)


ONLY = set(os.environ.get("ONLY", "").split(",")) - {""}


def save(img, name):
    if ONLY and name not in ONLY:
        return
    img.save(os.path.join(OUT, name + ".png"))


def noise(w, h, scale, octaves=4, seed=0):
    """Tileable value noise in 0..1."""
    rng = np.random.default_rng(seed)
    out = np.zeros((h, w))
    amp, total = 1.0, 0.0
    for o in range(octaves):
        cells = max(1, int(scale * (2**o)))
        grid = rng.random((cells, cells))
        ys = np.linspace(0, cells, h, endpoint=False)
        xs = np.linspace(0, cells, w, endpoint=False)
        y0 = np.floor(ys).astype(int)
        x0 = np.floor(xs).astype(int)
        fy = (ys - y0)[:, None]
        fx = (xs - x0)[None, :]
        fy = fy * fy * (3 - 2 * fy)
        fx = fx * fx * (3 - 2 * fx)
        y1 = (y0 + 1) % cells
        x1 = (x0 + 1) % cells
        a = grid[y0][:, x0]
        b = grid[y0][:, x1]
        c = grid[y1][:, x0]
        d = grid[y1][:, x1]
        out += amp * ((a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy)
        total += amp
        amp *= 0.5
    return out / total


def tint(arr, colour):
    return np.clip(arr[..., None] * np.array(colour)[None, None, :], 0, 255).astype(np.uint8)


def rgb_img(arr):
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB")


# 1. Walls and paint -----------------------------------------------------------


def brick():
    W = H = 512
    bw, bh, m = 64, 32, 4
    n = noise(W, H, 8, seed=1)
    img = np.zeros((H, W, 3))
    mortar = np.array([214, 205, 190])
    img[:] = mortar * (0.85 + 0.15 * n[..., None])
    rows = H // bh
    for r in range(rows):
        off = (bw // 2) if r % 2 else 0
        for c in range(-1, W // bw + 1):
            x0 = c * bw + off
            base = np.array([178, 74, 52]) * RNG.uniform(0.8, 1.12) + RNG.uniform(-10, 10, 3)
            for x in range(x0 + m // 2, x0 + bw - m // 2):
                xx = x % W
                y0, y1 = r * bh + m // 2, r * bh + bh - m // 2
                shade = n[y0:y1, xx][:, None]
                img[y0:y1, xx] = base * (0.82 + 0.3 * shade)
            # a lighter top edge so each brick reads
            for x in range(x0 + m // 2, x0 + bw - m // 2):
                img[r * bh + m // 2, x % W] = base * 1.15
    speck = RNG.random((H, W)) < 0.02
    img[speck] *= 0.75
    save(rgb_img(img), "brick")


def planks():
    W = H = 512
    n = noise(W, H, 6, seed=2)
    grain = noise(W, H, 24, octaves=2, seed=3)
    img = np.zeros((H, W, 3))
    paint = np.array([246, 244, 236])
    wood = np.array([176, 130, 86])
    img[:] = paint * (0.93 + 0.07 * n[..., None])
    board = 64
    for y in range(0, H, board):
        img[y : y + 3] = paint * 0.62  # groove shadow
        img[y + 3 : y + 5] = paint * 1.0
    # worn spots where the paint has come off
    wear = noise(W, H, 5, seed=4)
    mask = wear > 0.8
    img[mask] = wood * (0.8 + 0.4 * grain[mask][:, None])
    save(rgb_img(img), "planks")


def van_side():
    W, H = 1024, 512
    n = noise(W, H, 6, seed=5)
    img = np.zeros((H, W, 3))
    cream = np.array([250, 238, 205])
    teal = np.array([104, 190, 210])
    img[:] = cream * (0.95 + 0.05 * n[..., None])
    band = int(H * 0.68)
    img[band:] = teal * (0.92 + 0.08 * n[band:, :, None])
    img[band - 10 : band] = [210, 214, 220]  # chrome line
    img[band - 10 : band - 7] = [250, 250, 255]
    # grime towards the bottom
    grime = np.linspace(0, 1, H)[:, None] ** 3 * (0.6 + 0.4 * noise(W, H, 10, seed=6))
    img *= 1 - 0.35 * grime[..., None]
    # rust patches
    rust = noise(W, H, 9, seed=7)
    for cx, cy, r in [(120, 420, 90), (880, 380, 75), (520, 470, 55), (300, 120, 40), (760, 90, 34)]:
        yy, xx = np.mgrid[0:H, 0:W]
        d = np.hypot(xx - cx, (yy - cy) * 1.3) / r
        m = d + (rust - 0.5) * 0.9 < 1
        edge = (d + (rust - 0.5) * 0.9 < 1.15) & ~m
        img[edge] = img[edge] * 0.7 + np.array([120, 70, 40]) * 0.3
        img[m] = np.array([150, 70, 30]) * (0.7 + 0.5 * rust[m][:, None])
    save(rgb_img(img), "van_side")


# 2. Signs and posters -------------------------------------------------------


def chalkboard():
    W, H = 320, 400
    n = noise(W, H, 5, seed=8)
    img = np.zeros((H, W, 3))
    img[:] = np.array([38, 52, 44]) * (0.85 + 0.3 * n[..., None])
    smudge = noise(W, H, 3, seed=9)
    img += np.clip(smudge[..., None] - 0.55, 0, 1) * 40
    pil = rgb_img(img)
    d = ImageDraw.Draw(pil)
    d.rectangle([10, 10, W - 10, H - 10], outline=(150, 105, 60), width=14)
    d.rectangle([22, 22, W - 22, H - 22], outline=(235, 235, 225), width=2)
    save(pil, "chalkboard")


def poster(name, title, lines, bg, fg, accent):
    W, H = 384, 512
    pil = Image.new("RGB", (W, H), bg)
    d = ImageDraw.Draw(pil)
    d.rectangle([12, 12, W - 12, H - 12], outline=accent, width=10)
    tf = font("lucky.ttf", 46)
    tw = d.textlength(title, font=tf)
    d.text(((W - tw) / 2, 40), title, font=tf, fill=fg, stroke_width=4, stroke_fill=(30, 40, 60))
    # a little cod
    cx, cy = W / 2, 200
    d.ellipse([cx - 110, cy - 45, cx + 60, cy + 45], fill=(244, 170, 50), outline=(110, 55, 10), width=5)
    d.polygon([(cx + 50, cy), (cx + 120, cy - 50), (cx + 120, cy + 50)], fill=(244, 170, 50), outline=(110, 55, 10))
    d.ellipse([cx - 85, cy - 20, cx - 61, cy + 4], fill="white", outline=(110, 55, 10), width=3)
    d.ellipse([cx - 79, cy - 13, cx - 67, cy - 1], fill=(20, 20, 30))
    lf = font("fredoka.ttf", 34)
    y = 280
    for line in lines:
        lw = d.textlength(line, font=lf)
        d.text(((W - lw) / 2, y), line, font=lf, fill=(30, 40, 60))
        y += 48
    save(pil, name)


def price_list():
    W, H = 512, 384
    pil = Image.new("RGB", (W, H), (255, 248, 225))
    d = ImageDraw.Draw(pil)
    d.rectangle([8, 8, W - 8, H - 8], outline=(200, 50, 50), width=10)
    tf = font("lucky.ttf", 54)
    t = "PRICES"
    d.text(((W - d.textlength(t, font=tf)) / 2, 22), t, font=tf, fill=(200, 50, 50))
    lf = font("fredoka.ttf", 34)
    items = [("Cod & Chips", "£4.50"), ("Sausage", "£2.20"), ("Mushy Peas", "£1.20"), ("Curry Sauce", "£1.50"), ("Pickled Egg", "£0.90")]
    y = 100
    for item, price in items:
        d.text((40, y), item, font=lf, fill=(30, 40, 60))
        d.text((W - 40 - d.textlength(price, font=lf), y), price, font=lf, fill=(30, 40, 60))
        d.line([(40 + d.textlength(item, font=lf) + 10, y + 30), (W - 50 - d.textlength(price, font=lf), y + 30)], fill=(180, 170, 150), width=2)
        y += 52
    save(pil, "poster_prices")


def shop_sign():
    W, H = 1024, 256
    pil = Image.new("RGB", (W, H), (24, 52, 108))
    d = ImageDraw.Draw(pil)
    n = noise(W, H, 4, seed=10)
    arr = np.array(pil).astype(float) * (0.9 + 0.2 * n[..., None])
    pil = rgb_img(arr)
    d = ImageDraw.Draw(pil)
    d.rectangle([10, 10, W - 10, H - 10], outline=(240, 200, 60), width=8)
    d.rectangle([24, 24, W - 24, H - 24], outline=(240, 200, 60), width=2)
    tf = font("lucky.ttf", 120)
    t = "COD ALMIGHTY"
    d.text(((W - d.textlength(t, font=tf)) / 2, 30), t, font=tf, fill=(255, 214, 70), stroke_width=5, stroke_fill=(90, 50, 0))
    sf = font("fredoka.ttf", 44)
    s = "~ Fish & Chips · Est. by the Sea ~"
    d.text(((W - d.textlength(s, font=sf)) / 2, 172), s, font=sf, fill=(250, 240, 215))
    save(pil, "shop_sign")


# 3. Promenade ---------------------------------------------------------------


def paving():
    W = H = 512
    n = noise(W, H, 8, seed=11)
    img = np.zeros((H, W, 3))
    slab = 128
    for sy in range(0, H, slab):
        for sx in range(0, W, slab):
            base = np.array([196, 192, 182]) * RNG.uniform(0.88, 1.06)
            img[sy : sy + slab, sx : sx + slab] = base * (0.88 + 0.2 * n[sy : sy + slab, sx : sx + slab, None])
    for k in range(0, W, slab):
        img[:, k : k + 3] *= 0.72
        img[k : k + 3, :] *= 0.72
    pil = rgb_img(img)
    d = ImageDraw.Draw(pil)
    for _ in range(6):  # a few cracks
        x, y = RNG.uniform(0, W), RNG.uniform(0, H)
        pts = [(x, y)]
        for _ in range(6):
            x += RNG.uniform(-14, 14)
            y += RNG.uniform(-14, 14)
            pts.append((x, y))
        d.line(pts, fill=(140, 136, 128), width=2)
    for _ in range(14):  # old chewing gum, naturally
        x, y = RNG.uniform(0, W), RNG.uniform(0, H)
        r = RNG.uniform(3, 6)
        d.ellipse([x - r, y - r, x + r, y + r], fill=(160, 156, 150))
    save(pil, "paving")


def bike():
    W = H = 256
    pil = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(pil)
    white = (255, 255, 255, 235)
    d.ellipse([20, 120, 110, 210], outline=white, width=12)
    d.ellipse([146, 120, 236, 210], outline=white, width=12)
    d.line([(65, 165), (110, 95), (175, 95), (191, 165)], fill=white, width=12)
    d.line([(110, 95), (128, 165), (65, 165)], fill=white, width=12)
    d.line([(128, 165), (175, 95)], fill=white, width=12)
    d.line([(100, 75), (125, 75)], fill=white, width=12)
    d.line([(175, 95), (170, 65), (190, 60)], fill=white, width=12)
    # worn paint
    a = np.array(pil)
    wear = noise(W, H, 10, seed=12)
    a[..., 3] = (a[..., 3] * np.clip((wear - 0.2) * 2, 0, 1)).astype(np.uint8)
    save(Image.fromarray(a, "RGBA"), "bike")


def drain():
    W = H = 256
    n = noise(W, H, 8, seed=13)
    img = np.zeros((H, W, 3))
    img[:] = np.array([80, 82, 88]) * (0.8 + 0.4 * n[..., None])
    pil = rgb_img(img)
    d = ImageDraw.Draw(pil)
    d.rectangle([6, 6, W - 6, H - 6], outline=(55, 56, 60), width=12)
    for x in range(36, W - 30, 26):
        d.rectangle([x, 30, x + 12, H - 30], fill=(22, 22, 26))
    save(pil, "drain")


# 4. Beach -------------------------------------------------------------------


def sand():
    W = H = 512
    n = noise(W, H, 6, seed=14)
    yy, xx = np.mgrid[0:H, 0:W]
    ripple = np.sin((yy / H * 2 * math.pi * 10) + n * 6) * 0.5 + 0.5
    base = np.array([240, 214, 156])
    img = base * (0.9 + 0.08 * ripple[..., None] + 0.06 * n[..., None])
    speck = RNG.random((H, W))
    img[speck < 0.015] *= 0.8
    img[speck > 0.99] = [255, 250, 240]
    save(rgb_img(img), "sand")


def shell():
    W = H = 256
    pil = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(pil)
    cx, cy = 128, 150
    d.pieslice([30, 50, 226, 246], 180, 360, fill=(255, 214, 196, 255), outline=(190, 120, 100, 255), width=6)
    for a in range(200, 360, 22):
        r = math.radians(a)
        d.line([(cx, cy), (cx + math.cos(r) * 96, cy + math.sin(r) * 96)], fill=(220, 150, 130, 255), width=5)
    d.rectangle([100, 150, 156, 178], fill=(255, 214, 196, 255), outline=(190, 120, 100, 255), width=5)
    save(pil, "shell")


def seaweed():
    W = H = 256
    pil = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(pil)
    for k in range(5):
        x = 40 + k * 44
        pts = [(x + math.sin(t / 8 + k) * 18, 230 - t * 2) for t in range(0, 100, 4)]
        d.line(pts, fill=(60, 120 + k * 10, 60, 255), width=14, joint="curve")
    save(pil, "seaweed")


def footprints():
    W, H = 256, 512
    pil = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(pil)
    col = (170, 140, 90, 150)
    for i in range(5):
        x = 80 if i % 2 == 0 else 170
        y = 440 - i * 100
        d.ellipse([x - 22, y - 40, x + 22, y + 20], fill=col)
        d.ellipse([x - 16, y + 26, x + 16, y + 56], fill=col)
        for t in range(5):
            d.ellipse([x - 22 + t * 10, y - 58, x - 14 + t * 10, y - 46], fill=col)
    save(pil, "footprints")


# 5. Kitchen ---------------------------------------------------------------


def steel():
    W = H = 256
    streak = noise(W, H, 32, octaves=2, seed=15)
    streak = np.repeat(streak[:1], H, axis=0) * 0.5 + noise(W, H, 4, seed=16) * 0.5
    img = tint(0.82 + 0.18 * streak, (220, 224, 230))
    save(Image.fromarray(img, "RGB"), "steel")


def tiles():
    W = H = 256
    t = 64
    img = np.zeros((H, W, 3))
    n = noise(W, H, 6, seed=17)
    for y in range(0, H, t):
        for x in range(0, W, t):
            white = ((x // t) + (y // t)) % 2 == 0
            c = np.array([244, 244, 240]) if white else np.array([30, 110, 160])
            img[y : y + t, x : x + t] = c * (0.94 + 0.08 * n[y : y + t, x : x + t, None])
            img[y : y + 6, x : x + t] *= 1.04  # glossy top edge
    for k in range(0, W, t):
        img[:, k : k + 3] = [200, 198, 190]
        img[k : k + 3, :] = [200, 198, 190]
    save(rgb_img(img), "tiles")


def chip_paper():
    W = H = 256
    n = noise(W, H, 6, seed=18)
    img = np.array([236, 232, 220]) * (0.9 + 0.1 * n[..., None])
    pil = rgb_img(img)
    d = ImageDraw.Draw(pil)
    # pretend newspaper columns (squiggles, not real words)
    for col in range(3):
        x0 = 12 + col * 82
        d.rectangle([x0, 12, x0 + 70, 30], fill=(60, 60, 65))
        for row in range(14):
            y = 42 + row * 15
            length = RNG.uniform(40, 70)
            d.line([(x0, y), (x0 + length, y)], fill=(120, 120, 125), width=4)
    arr = np.array(pil).astype(float)
    grease = noise(W, H, 4, seed=19)
    arr[grease > 0.72] *= np.array([0.94, 0.88, 0.72])
    save(rgb_img(arr), "chip_paper")


# 6. Shirts (light patterns, tinted in game) ---------------------------------


def shirt_stripes():
    W = H = 256
    img = np.full((H, W, 3), 255.0)
    for y in range(0, H, 48):
        img[y : y + 24] = 150
    save(rgb_img(img), "shirt_stripes")


def shirt_hawaiian():
    W = H = 256
    pil = Image.new("RGB", (W, H), (255, 255, 255))
    d = ImageDraw.Draw(pil)
    for _ in range(9):
        x, y = RNG.uniform(10, 246), RNG.uniform(10, 246)
        # leaf
        a = RNG.uniform(0, math.pi)
        d.polygon([(x + math.cos(a) * 36, y + math.sin(a) * 36), (x + math.cos(a + 1.7) * 10, y + math.sin(a + 1.7) * 10), (x - math.cos(a) * 36, y - math.sin(a) * 36), (x + math.cos(a - 1.7) * 10, y + math.sin(a - 1.7) * 10)], fill=(150, 150, 150))
    for _ in range(8):
        x, y = RNG.uniform(10, 246), RNG.uniform(10, 246)
        for p in range(5):
            a = p / 5 * 2 * math.pi
            d.ellipse([x + math.cos(a) * 12 - 9, y + math.sin(a) * 12 - 9, x + math.cos(a) * 12 + 9, y + math.sin(a) * 12 + 9], fill=(110, 110, 110))
        d.ellipse([x - 6, y - 6, x + 6, y + 6], fill=(255, 255, 255))
    save(pil, "shirt_hawaiian")


def shirt_hoodie():
    W = H = 256
    pil = Image.new("RGB", (W, H), (255, 255, 255))
    d = ImageDraw.Draw(pil)
    d.rounded_rectangle([48, 150, 208, 230], radius=16, outline=(150, 150, 150), width=6)
    d.line([(92, 0), (92, 70)], fill=(120, 120, 120), width=6)
    d.line([(164, 0), (164, 70)], fill=(120, 120, 120), width=6)
    d.ellipse([86, 66, 98, 78], fill=(120, 120, 120))
    d.ellipse([158, 66, 170, 78], fill=(120, 120, 120))
    d.rectangle([0, 238, 255, 255], fill=(180, 180, 180))
    save(pil, "shirt_hoodie")


def shirt_football():
    W = H = 256
    pil = Image.new("RGB", (W, H), (255, 255, 255))
    d = ImageDraw.Draw(pil)
    d.rectangle([0, 0, 40, 255], fill=(150, 150, 150))
    d.rectangle([216, 0, 255, 255], fill=(150, 150, 150))
    d.polygon([(96, 0), (128, 34), (160, 0)], fill=(120, 120, 120))
    nf = font("fredoka.ttf", 120)
    d.text((128 - d.textlength("7", font=nf) / 2, 70), "7", font=nf, fill=(130, 130, 130))
    save(pil, "shirt_football")


for fn in [brick, planks, van_side, chalkboard, price_list, shop_sign, paving, bike, drain, sand, shell, seaweed, footprints, steel, tiles, chip_paper, shirt_stripes, shirt_hawaiian, shirt_hoodie, shirt_football]:
    fn()
poster("poster_fresh", "FRESH TODAY!", ["Caught this morning*", "*probably"], (255, 246, 220), (255, 200, 40), (40, 120, 200))

# 4. Town and seafront (the visual upgrade) ---------------------------------------


def roof_tiles():
    """Clay pantiles, light so they can be tinted (red, brown, grey)."""
    W = H = 512
    n = noise(W, H, 10, seed=31)
    img = np.zeros((H, W, 3))
    row, col = 32, 32
    for r in range(H // row):
        off = (col // 2) if r % 2 else 0
        for c in range(-1, W // col + 1):
            shade = RNG.uniform(0.82, 1.08)
            x0 = c * col + off
            for x in range(x0, x0 + col):
                xx = x % W
                # each tile is a curved roll: bright in the middle, dark at the edges
                t = (x - x0) / col
                curve = 0.72 + 0.32 * math.sin(t * math.pi)
                y0, y1 = r * row, r * row + row
                img[y0:y1, xx] = 235 * shade * curve * (0.9 + 0.12 * n[y0:y1, xx][:, None])
        # shadow under the overlap of the row above
        img[r * row : r * row + 4] *= 0.6
    moss = noise(W, H, 6, seed=32) > 0.78
    img[moss] = img[moss] * np.array([0.75, 0.85, 0.6])
    save(rgb_img(img), "roof_tiles")


def slate():
    W = H = 512
    n = noise(W, H, 16, seed=33)
    img = np.zeros((H, W, 3))
    row, col = 32, 48
    for r in range(H // row):
        off = (col // 2) if r % 2 else 0
        for c in range(-1, W // col + 1):
            base = np.array([230, 232, 238]) * RNG.uniform(0.8, 1.0)
            x0 = c * col + off
            for x in range(x0 + 1, x0 + col - 1):
                xx = x % W
                img[r * row : r * row + row, xx] = base * (0.86 + 0.16 * n[r * row : r * row + row, xx][:, None])
        img[r * row : r * row + 3] *= 0.55
    save(rgb_img(img), "slate")


def render():
    """Painted render on a house wall: nearly flat, a little weathering."""
    W = H = 512
    n = noise(W, H, 12, seed=34)
    streak = noise(W, H, 3, octaves=2, seed=35)
    img = np.ones((H, W, 3)) * 242
    img *= (0.93 + 0.07 * n)[..., None]
    img *= (0.96 + 0.04 * streak)[..., None]
    speck = RNG.random((H, W)) < 0.01
    img[speck] *= 0.9
    save(rgb_img(img), "render")


def asphalt():
    W = H = 512
    n = noise(W, H, 32, octaves=3, seed=36)
    img = np.zeros((H, W, 3))
    img[:] = np.array([92, 92, 100])[None, None, :] * (0.85 + 0.25 * n[..., None])
    grit = RNG.random((H, W))
    img[grit < 0.05] *= 1.25
    img[grit > 0.97] *= 0.7
    patch = noise(W, H, 3, octaves=2, seed=37) > 0.72  # old repairs
    img[patch] *= 0.88
    pil = rgb_img(img)
    d = ImageDraw.Draw(pil)
    for _ in range(4):
        x, y = RNG.uniform(0, W), RNG.uniform(0, H)
        pts = [(x, y)]
        for _ in range(8):
            x += RNG.uniform(-20, 20)
            y += RNG.uniform(-6, 6)
            pts.append((x, y))
        d.line(pts, fill=(60, 60, 66), width=2)
    save(pil, "asphalt")


def grass():
    W = H = 512
    n = noise(W, H, 8, seed=38)
    fine = noise(W, H, 64, octaves=2, seed=39)
    img = np.zeros((H, W, 3))
    base = np.array([255, 255, 255])
    img[:] = base * (0.78 + 0.12 * n[..., None] + 0.12 * fine[..., None])
    pil = rgb_img(img)
    d = ImageDraw.Draw(pil)
    for _ in range(2600):  # blades
        x, y = RNG.uniform(0, W), RNG.uniform(0, H)
        ln = RNG.uniform(4, 9)
        lean = RNG.uniform(-3, 3)
        v = int(RNG.uniform(170, 255))
        d.line([(x, y), (x + lean, y - ln)], fill=(v, v, v), width=1)
    for _ in range(40):  # daisies
        x, y = RNG.uniform(0, W), RNG.uniform(0, H)
        d.ellipse([x - 2, y - 2, x + 2, y + 2], fill=(255, 255, 255))
    save(pil, "grass")


def stone():
    """Sea wall / garden wall: big stone blocks."""
    W = H = 512
    n = noise(W, H, 10, seed=40)
    img = np.ones((H, W, 3)) * np.array([150, 146, 138])
    row = 64
    for r in range(H // row):
        x = -RNG.uniform(0, 60)
        while x < W:
            w = RNG.uniform(70, 140)
            base = np.array([214, 208, 196]) * RNG.uniform(0.82, 1.05)
            x0, x1 = int(x) + 3, int(x + w) - 3
            for xx in range(max(0, x0), min(W, x1)):
                img[r * row + 3 : r * row + row - 3, xx] = base * (0.84 + 0.2 * n[r * row + 3 : r * row + row - 3, xx][:, None])
            x += w
    save(rgb_img(img), "stone")


def sash_window():
    """A white sash window with six panes, sky reflections and curtains."""
    W, H = 256, 384
    pil = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(pil)
    d.rectangle([0, 0, W - 1, H - 1], fill=(248, 248, 244, 255))
    gx0, gy0, gx1, gy1 = 18, 18, W - 18, H - 30
    # glass: sky reflection at the top fading to dark room
    for y in range(gy0, gy1):
        t = (y - gy0) / (gy1 - gy0)
        c = (int(150 - 90 * t), int(190 - 110 * t), int(220 - 120 * t), 255)
        d.line([(gx0, y), (gx1, y)], fill=c)
    # curtains
    d.polygon([(gx0, gy0), (gx0 + 46, gy0), (gx0 + 30, gy1), (gx0, gy1)], fill=(214, 120, 120, 255))
    d.polygon([(gx1, gy0), (gx1 - 46, gy0), (gx1 - 30, gy1), (gx1, gy1)], fill=(214, 120, 120, 255))
    # a diagonal glint (blended over the glass)
    glint = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(glint).polygon([(gx0 + 60, gy0), (gx0 + 90, gy0), (gx0 + 40, gy0 + 120), (gx0 + 10, gy0 + 120)], fill=(255, 255, 255, 70))
    pil.alpha_composite(glint)
    d = ImageDraw.Draw(pil)
    # glazing bars and the meeting rail
    midy = (gy0 + gy1) // 2
    d.rectangle([gx0, midy - 6, gx1, midy + 6], fill=(248, 248, 244, 255))
    for k in (1, 2):
        x = gx0 + (gx1 - gx0) * k // 3
        d.rectangle([x - 3, gy0, x + 3, gy1], fill=(248, 248, 244, 255))
    for yy in (gy0 + (midy - gy0) // 2, midy + (gy1 - midy) // 2):
        d.rectangle([gx0, yy - 3, gx1, yy + 3], fill=(248, 248, 244, 255))
    d.rectangle([0, H - 30, W, H], fill=(230, 230, 226, 255))  # sill
    d.rectangle([0, H - 30, W, H - 26], fill=(200, 200, 196, 255))
    save(pil, "sash_window")


def front_door():
    """A panelled front door with a fanlight, knocker and letterbox (tint it)."""
    W, H = 192, 384
    pil = Image.new("RGB", (W, H), (255, 255, 255))
    d = ImageDraw.Draw(pil)
    d.rectangle([0, 0, W, 70], fill=(200, 225, 240))  # fanlight
    for k in range(1, 6):
        a = math.pi * k / 6
        d.line([(W / 2, 70), (W / 2 - math.cos(a) * 90, 70 - math.sin(a) * 60)], fill=(255, 255, 255), width=4)
    d.rectangle([0, 66, W, 76], fill=(255, 255, 255))
    for (x0, y0, x1, y1) in [(24, 96, 88, 200), (104, 96, 168, 200), (24, 230, 88, 360), (104, 230, 168, 360)]:
        d.rectangle([x0, y0, x1, y1], outline=(170, 170, 170), width=5)
        d.rectangle([x0 + 8, y0 + 8, x1 - 8, y1 - 8], outline=(225, 225, 225), width=3)
    d.ellipse([88, 140, 104, 156], fill=(212, 175, 55))  # knocker
    d.rectangle([66, 210, 126, 222], fill=(212, 175, 55))  # letterbox
    d.ellipse([150, 250, 162, 262], fill=(212, 175, 55))  # handle
    save(pil, "front_door")


def hedge():
    W = H = 256
    n = noise(W, H, 16, seed=41)
    img = np.zeros((H, W, 3))
    img[:] = 255 * (0.55 + 0.4 * n[..., None])
    pil = rgb_img(img)
    d = ImageDraw.Draw(pil)
    for _ in range(900):
        x, y = RNG.uniform(0, W), RNG.uniform(0, H)
        r = RNG.uniform(2, 5)
        v = int(RNG.uniform(120, 255))
        d.ellipse([x - r, y - r * 0.6, x + r, y + r * 0.6], fill=(v, v, v))
    save(pil, "hedge")


def wet_sand():
    W = H = 512
    n = noise(W, H, 6, seed=42)
    rip = np.sin(np.linspace(0, 40 * math.pi, H))[:, None] * np.ones((1, W))
    img = np.ones((H, W, 3)) * 255
    img *= (0.82 + 0.1 * n + 0.05 * rip)[..., None]
    save(rgb_img(img), "wet_sand")


def railing():
    """One bay of a Victorian seaside railing: bars with a band of iron
    circles, on a see-through background (tint it)."""
    W, H = 256, 256
    pil = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(pil)
    c = (255, 255, 255, 255)
    for x in range(16, W, 32):
        d.rectangle([x - 4, 0, x + 4, H], fill=c)  # bars
    d.rectangle([0, 60, W, 70], fill=c)  # rails across
    d.rectangle([0, 186, W, 196], fill=c)
    for x in range(0, W + 1, 32):
        d.ellipse([x - 16, 98, x + 16, 158], outline=c, width=6)  # circles between the rails
    for x in range(16, W, 32):
        d.polygon([(x - 8, 0), (x + 8, 0), (x, 14)], fill=c)  # little spear tips at the top
    save(pil, "railing")


for fn in [roof_tiles, slate, render, asphalt, grass, stone, sash_window, front_door, hedge, wet_sand, railing]:
    fn()

# 4. Weathering and fields --------------------------------------------------------

def grime():
    """See-through dirt for walls: rain streaks running down from the top,
    darker splashback along the bottom, and faint blotches. Laid over a
    wall as a second texture, one tile tall, so walls don't look brand new."""
    W, H = 256, 512
    alpha = np.zeros((H, W))
    n = noise(W, H, 6, seed=60)
    alpha += np.clip(n - 0.55, 0, 1) * 0.5  # blotches
    ys = np.linspace(0, 1, H)[:, None]
    alpha += np.exp(-ys / 0.05) * 0.55  # under the eaves
    alpha += np.exp(-(1 - ys) / 0.06) * 0.6  # splashback
    for _ in range(26):  # streaks
        x = int(RNG.uniform(0, W))
        w = int(RNG.uniform(2, 7))
        length = RNG.uniform(0.15, 0.7)
        strength = RNG.uniform(0.15, 0.4)
        fade = np.clip(1 - ys / length, 0, 1) ** 1.5 * strength
        for xx in range(x - w, x + w + 1):
            alpha[:, xx % W] += fade[:, 0] * (1 - abs(xx - x) / (w + 1))
    alpha = np.clip(alpha, 0, 0.85)
    img = np.zeros((H, W, 4), dtype=np.uint8)
    img[..., 0:3] = 255
    img[..., 3] = (alpha * 255).astype(np.uint8)
    save(Image.fromarray(img, "RGBA"), "grime")


def furrows():
    """A ploughed field: rows of earth ridges (tint it brown)."""
    W = H = 256
    n = noise(W, H, 8, seed=61)
    rows = 0.5 + 0.5 * np.sin(np.linspace(0, 16 * math.pi, H))[:, None]
    img = np.ones((H, W, 3)) * 255 * (0.55 + 0.3 * rows + 0.15 * n)[..., None]
    save(rgb_img(img), "furrows")


def wheat():
    """A field of ripe wheat seen from above: a pale ground with dense short
    strokes of stalks and ears (tint it gold)."""
    W = H = 256
    n = noise(W, H, 6, seed=62)
    img = np.ones((H, W, 3)) * 255 * (0.7 + 0.15 * n)[..., None]
    pil = rgb_img(img)
    d = ImageDraw.Draw(pil)
    for _ in range(3500):
        x, y = RNG.uniform(0, W), RNG.uniform(0, H)
        v = int(RNG.uniform(190, 255))
        d.line([(x, y), (x + RNG.uniform(-1.5, 1.5), y - RNG.uniform(3, 6))], fill=(v, v, v), width=1)
    save(pil, "wheat")


def gravel():
    """Small stones (tint it): for path edges and back yards."""
    W = H = 256
    img = np.ones((H, W, 3)) * 150
    pil = rgb_img(img)
    d = ImageDraw.Draw(pil)
    for _ in range(1800):
        x, y = RNG.uniform(0, W), RNG.uniform(0, H)
        r = RNG.uniform(1.5, 4)
        v = int(RNG.uniform(160, 255))
        d.ellipse([x - r, y - r * 0.8, x + r, y + r * 0.8], fill=(v, v, v))
    save(pil, "gravel")


for fn in [grime, furrows, wheat, gravel]:
    fn()
print("textures written to", OUT)

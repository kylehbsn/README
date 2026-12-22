"""Draws the interface icons: plain white shapes on a clear background, so
the game can tint them any colour. The coin is the one coloured icon.

Run: python3 tools/make_icons.py art/ui
"""
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFont

S = 512  # drawn big, then shrunk for smooth edges
OUT = 128
W = (255, 255, 255, 255)
CLEAR = (0, 0, 0, 0)


def canvas():
    img = Image.new("RGBA", (S, S), CLEAR)
    return img, ImageDraw.Draw(img)


def font(size):
    for path in (
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
        "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf",
    ):
        if os.path.exists(path):
            return ImageFont.truetype(path, size)
    return ImageFont.load_default()


def centred_text(d, text, size, fill, dy=0):
    f = font(size)
    box = d.textbbox((0, 0), text, font=f)
    w, h = box[2] - box[0], box[3] - box[1]
    d.text(((S - w) / 2 - box[0], (S - h) / 2 - box[1] + dy), text, font=f, fill=fill)


def cart():
    img, d = canvas()
    d.line([(60, 120), (130, 120), (180, 340), (400, 340)], fill=W, width=36, joint="curve")
    d.polygon([(150, 170), (450, 170), (410, 300), (175, 300)], fill=W)
    d.ellipse((180, 370, 250, 440), fill=W)
    d.ellipse((340, 370, 410, 440), fill=W)
    return img


def target():
    img, d = canvas()
    for r, fill in ((210, W), (160, CLEAR), (110, W), (60, CLEAR)):
        d.ellipse((256 - r, 256 - r, 256 + r, 256 + r), fill=fill)
    d.ellipse((226, 226, 286, 286), fill=W)
    return img


def gear():
    img, d = canvas()
    for i in range(8):
        a = i * math.pi / 4
        cx, cy = 256 + math.cos(a) * 170, 256 + math.sin(a) * 170
        pts = []
        for k in (-1, 1):
            for r in (0, 1):
                ang = a + k * 0.22 * (1 - 0.35 * r)
                rad = 150 + 70 * r
                pts.append((256 + math.cos(ang) * rad, 256 + math.sin(ang) * rad))
        d.polygon([pts[0], pts[1], pts[3], pts[2]], fill=W)
        del cx, cy
    d.ellipse((96, 96, 416, 416), fill=W)
    d.ellipse((186, 186, 326, 326), fill=CLEAR)
    return img


def flask():
    img, d = canvas()
    d.rectangle((206, 60, 306, 200), fill=W)
    d.rounded_rectangle((180, 50, 332, 90), radius=16, fill=W)
    d.polygon([(206, 190), (306, 190), (440, 420), (72, 420)], fill=W)
    d.rounded_rectangle((72, 380, 440, 450), radius=30, fill=W)
    d.ellipse((190, 320, 240, 370), fill=CLEAR)
    d.ellipse((270, 280, 300, 310), fill=CLEAR)
    return img


def close():
    img, d = canvas()
    d.line([(130, 130), (382, 382)], fill=W, width=70)
    d.line([(382, 130), (130, 382)], fill=W, width=70)
    for x, y in ((130, 130), (382, 382), (382, 130), (130, 382)):
        d.ellipse((x - 35, y - 35, x + 35, y + 35), fill=W)
    return img


def coin():
    img, d = canvas()
    d.ellipse((24, 24, 488, 488), fill=(176, 112, 10, 255))
    d.ellipse((24, 10, 488, 470), fill=(255, 205, 60, 255))
    d.ellipse((76, 56, 436, 416), fill=(255, 224, 110, 255))
    d.ellipse((100, 80, 412, 392), fill=(250, 196, 45, 255))
    centred_text(d, "£", 250, (170, 105, 5, 255), dy=-14)
    return img


def till():
    img, d = canvas()
    d.rounded_rectangle((80, 200, 432, 440), radius=40, fill=W)
    d.rounded_rectangle((150, 80, 362, 190), radius=24, fill=W)
    d.rectangle((180, 110, 332, 160), fill=CLEAR)
    d.rectangle((60, 380, 452, 440), fill=W)
    for x in (140, 220, 300):
        for y in (240, 300):
            d.rounded_rectangle((x, y, x + 60, y + 36), radius=8, fill=CLEAR)
    return img


def bolt():
    img, d = canvas()
    d.polygon([(300, 30), (110, 290), (240, 290), (200, 482), (400, 210), (270, 210), (330, 30)], fill=W)
    return img


def clock():
    img, d = canvas()
    d.ellipse((50, 50, 462, 462), fill=W)
    d.ellipse((100, 100, 412, 412), fill=CLEAR)
    d.line([(256, 256), (256, 140)], fill=W, width=40)
    d.line([(256, 256), (340, 300)], fill=W, width=40)
    d.ellipse((230, 230, 282, 282), fill=W)
    return img


def star():
    img, d = canvas()
    pts = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        r = 230 if i % 2 == 0 else 100
        pts.append((256 + math.cos(a) * r, 270 + math.sin(a) * r))
    d.polygon(pts, fill=W)
    return img


def gull():
    img, d = canvas()
    # two swept wings meeting at a small body
    d.chord((20, 150, 276, 400), 200, 340, fill=W)
    d.chord((236, 150, 492, 400), 200, 340, fill=W)
    d.chord((60, 200, 256, 420), 200, 340, fill=CLEAR)
    d.chord((256, 200, 452, 420), 200, 340, fill=CLEAR)
    d.ellipse((216, 220, 296, 300), fill=W)
    d.polygon([(296, 250), (340, 262), (296, 274)], fill=W)
    return img


def trophy():
    img, d = canvas()
    d.chord((130, 30, 382, 330), 0, 180, fill=W)
    d.rectangle((130, 60, 382, 180), fill=W)
    d.arc((40, 80, 180, 240), 90, 270, fill=W, width=34)
    d.arc((332, 80, 472, 240), 270, 90, fill=W, width=34)
    d.rectangle((226, 320, 286, 400), fill=W)
    d.rounded_rectangle((150, 400, 362, 470), radius=16, fill=W)
    return img


def music():
    img, d = canvas()
    d.ellipse((70, 330, 210, 450), fill=W)
    d.ellipse((290, 290, 430, 410), fill=W)
    d.rectangle((176, 100, 210, 390), fill=W)
    d.rectangle((396, 60, 430, 350), fill=W)
    d.polygon([(176, 100), (430, 50), (430, 130), (176, 180)], fill=W)
    return img


def sound():
    img, d = canvas()
    d.rectangle((60, 190, 170, 322), fill=W)
    d.polygon([(150, 190), (290, 70), (290, 442), (150, 322)], fill=W)
    d.arc((250, 150, 400, 362), -55, 55, fill=W, width=34)
    d.arc((270, 80, 470, 432), -55, 55, fill=W, width=34)
    return img


def check():
    img, d = canvas()
    d.line([(90, 270), (210, 390), (430, 140)], fill=W, width=80, joint="curve")
    for x, y in ((90, 270), (210, 390), (430, 140)):
        d.ellipse((x - 40, y - 40, x + 40, y + 40), fill=W)
    return img


def chart():
    img, d = canvas()
    for i, h in enumerate((150, 250, 200, 340)):
        x = 70 + i * 100
        d.rounded_rectangle((x, 440 - h, x + 72, 440), radius=14, fill=W)
    d.rectangle((50, 440, 462, 466), fill=W)
    return img


def shop():
    img, d = canvas()
    d.rectangle((90, 220, 422, 450), fill=W)
    d.polygon([(60, 230), (110, 80), (402, 80), (452, 230)], fill=W)
    for i in range(4):
        x = 60 + i * 98
        d.chord((x, 180, x + 98, 280), 0, 180, fill=W)
    d.rectangle((210, 310, 300, 450), fill=CLEAR)
    d.rectangle((90, 230, 422, 250), fill=CLEAR)
    return img


def gift():
    img, d = canvas()
    d.rectangle((80, 200, 432, 280), fill=W)
    d.rectangle((110, 290, 402, 460), fill=W)
    d.rectangle((236, 200, 276, 460), fill=CLEAR)
    d.ellipse((140, 90, 256, 200), outline=W, width=34)
    d.ellipse((256, 90, 372, 200), outline=W, width=34)
    return img


def shield():
    img, d = canvas()
    d.polygon([(256, 40), (440, 110), (420, 300), (256, 470), (92, 300), (72, 110)], fill=W)
    d.polygon([(256, 110), (370, 155), (356, 290), (256, 395)], fill=CLEAR)
    return img


def crown():
    img, d = canvas()
    d.polygon([(60, 400), (40, 150), (160, 260), (256, 100), (352, 260), (472, 150), (452, 400)], fill=W)
    d.rounded_rectangle((60, 410, 452, 460), radius=14, fill=W)
    return img


def flame():
    img, d = canvas()
    pts = []
    for i in range(61):
        t = i / 60 * 2 * math.pi
        # teardrop with a flicked tip
        r = 170 * (1 - 0.55 * math.sin(t / 2) ** 8)
        x = 256 + r * math.sin(t) * (0.8 + 0.2 * math.cos(t))
        y = 330 - 150 * math.cos(t) * (1.3 if math.cos(t) > 0 else 0.85)
        pts.append((x, y))
    d.polygon(pts, fill=W)
    d.polygon([(256, 20), (330, 190), (190, 190)], fill=W)
    d.ellipse((196, 320, 316, 440), fill=CLEAR)
    d.polygon([(256, 250), (300, 360), (212, 360)], fill=CLEAR)
    return img


def home():
    img, d = canvas()
    d.polygon([(256, 60), (470, 250), (42, 250)], fill=W)
    d.rectangle((100, 240, 412, 450), fill=W)
    d.rounded_rectangle((216, 320, 296, 450), radius=10, fill=CLEAR)
    return img


def brush():
    img, d = canvas()
    # a chunky paintbrush on a slant: handle, metal band, wide bristles
    d.line((420, 70, 290, 220), fill=W, width=80)
    d.ellipse((380, 30, 460, 110), fill=W)
    d.polygon([(230, 180), (330, 280), (280, 330), (180, 230)], fill=W)
    d.polygon([(170, 220), (290, 340), (200, 450), (60, 480), (90, 330)], fill=W)
    return img


def heart():
    img, d = canvas()
    d.ellipse((60, 90, 270, 300), fill=W)
    d.ellipse((242, 90, 452, 300), fill=W)
    d.polygon([(70, 240), (442, 240), (256, 450)], fill=W)
    return img


def lock():
    img, d = canvas()
    d.rounded_rectangle((96, 220, 416, 460), radius=36, fill=W)
    d.arc((146, 60, 366, 300), start=180, end=360, fill=W, width=48)
    d.line((170, 180, 170, 230), fill=W, width=48)
    d.line((342, 180, 342, 230), fill=W, width=48)
    d.ellipse((226, 300, 286, 360), fill=CLEAR)
    d.rectangle((244, 340, 268, 400), fill=CLEAR)
    return img


def sun():
    img, d = canvas()
    d.ellipse((146, 146, 366, 366), fill=W)
    for i in range(8):
        a = i * math.pi / 4
        x1, y1 = 256 + math.cos(a) * 150, 256 + math.sin(a) * 150
        x2, y2 = 256 + math.cos(a) * 235, 256 + math.sin(a) * 235
        d.line([(x1, y1), (x2, y2)], fill=W, width=44)
        d.ellipse((x2 - 22, y2 - 22, x2 + 22, y2 + 22), fill=W)
    return img


def cloud_shape(d, dy=0):
    d.ellipse((60, 200 + dy, 220, 360 + dy), fill=W)
    d.ellipse((150, 120 + dy, 350, 320 + dy), fill=W)
    d.ellipse((290, 190 + dy, 450, 350 + dy), fill=W)
    d.rounded_rectangle((110, 260 + dy, 410, 360 + dy), radius=50, fill=W)


def cloud():
    img, d = canvas()
    cloud_shape(d, 10)
    return img


def rain():
    img, d = canvas()
    cloud_shape(d, -70)
    for x in (150, 250, 350):
        d.line([(x + 20, 330), (x - 10, 440)], fill=W, width=34)
        d.ellipse((x - 27, 423, x + 7, 457), fill=W)
    return img


def storm():
    img, d = canvas()
    cloud_shape(d, -80)
    d.polygon([(270, 250), (170, 380), (250, 380), (210, 490), (340, 330), (260, 330), (310, 250)], fill=W)
    return img


def van():
    img, d = canvas()
    d.rounded_rectangle((30, 140, 400, 390), radius=40, fill=W)
    d.rounded_rectangle((380, 220, 490, 390), radius=30, fill=W)
    d.rectangle((90, 190, 300, 270), fill=CLEAR)
    d.ellipse((90, 340, 190, 440), fill=CLEAR)
    d.ellipse((110, 360, 170, 420), fill=W)
    d.ellipse((330, 340, 430, 440), fill=CLEAR)
    d.ellipse((350, 360, 410, 420), fill=W)
    return img


def bike():
    img, d = canvas()
    d.ellipse((20, 250, 210, 440), outline=W, width=36)
    d.ellipse((302, 250, 492, 440), outline=W, width=36)
    d.line([(115, 345), (220, 200), (330, 200), (397, 345)], fill=W, width=34, joint="curve")
    d.line([(220, 200), (260, 345), (115, 345)], fill=W, width=34, joint="curve")
    d.line([(330, 200), (300, 120), (370, 110)], fill=W, width=30, joint="curve")
    d.line([(190, 160), (260, 160)], fill=W, width=34)
    d.line([(220, 200), (215, 165)], fill=W, width=30)
    return img


ICONS = {
    "cart": cart,
    "target": target,
    "gear": gear,
    "flask": flask,
    "close": close,
    "coin": coin,
    "till": till,
    "bolt": bolt,
    "clock": clock,
    "star": star,
    "gull": gull,
    "trophy": trophy,
    "music": music,
    "sound": sound,
    "check": check,
    "chart": chart,
    "shop": shop,
    "gift": gift,
    "shield": shield,
    "crown": crown,
    "flame": flame,
    "home": home,
    "brush": brush,
    "heart": heart,
    "lock": lock,
    "sun": sun,
    "cloud": cloud,
    "rain": rain,
    "storm": storm,
    "van": van,
    "bike": bike,
}


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    for name, draw in ICONS.items():
        draw().resize((OUT, OUT), Image.LANCZOS).save(os.path.join(out, name + ".png"))
    # contact sheet for checking by eye
    sheet = Image.new("RGBA", (OUT * 6, OUT * ((len(ICONS) + 5) // 6)), (40, 60, 100, 255))
    for i, name in enumerate(ICONS):
        sheet.alpha_composite(Image.open(os.path.join(out, name + ".png")), ((i % 6) * OUT, (i // 6) * OUT))
    sheet.save("/tmp/claude-0/s/265481711185/scratchpad/icons_sheet.png")


main()

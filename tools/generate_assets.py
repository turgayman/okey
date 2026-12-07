#!/usr/bin/env python3
"""Okey Salonu görsel varlık üreticisi.

Tüm arayüz görselleri bu betikle prosedürel olarak üretilir (harici/lisanslı görsel yok).
Kullanım:  python3 tools/generate_assets.py
Gereken:   pip install pillow numpy
"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "ui")
FONT_BLACK = os.path.join(ROOT, "assets", "fonts", "InterDisplay-Black.otf")
FONT_XBOLD = os.path.join(ROOT, "assets", "fonts", "InterDisplay-ExtraBold.otf")
os.makedirs(OUT, exist_ok=True)
RNG = np.random.default_rng(7)


# ----------------------------------------------------------------------------- yardımcılar
def hexc(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def noise(h, w, scale, seed=None):
    """Yumuşak değer gürültüsü (0..1)."""
    rng = np.random.default_rng(seed) if seed is not None else RNG
    sh = max(2, int(h / scale)) + 1
    sw = max(2, int(w / scale)) + 1
    small = (rng.random((sh, sw)) * 255).astype(np.uint8)
    img = Image.fromarray(small, "L").resize((w, h), Image.BICUBIC)
    return np.asarray(img).astype(np.float32) / 255.0


def fbm(h, w, base=64, octaves=4, seed=1):
    acc = np.zeros((h, w), np.float32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        acc += noise(h, w, max(1.5, base / (2 ** o)), seed + o) * amp
        tot += amp
        amp *= 0.5
    return acc / tot


def lerp_color(c1, c2, t):
    t = np.clip(t, 0, 1)[..., None]
    return np.array(c1[:3], np.float32) * (1 - t) + np.array(c2[:3], np.float32) * t


def rounded_mask(w, h, r, ss=4):
    m = Image.new("L", (w * ss, h * ss), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, w * ss - 1, h * ss - 1), r * ss, fill=255)
    return m.resize((w, h), Image.LANCZOS)


def vgrad(w, h, stops):
    """Dikey renk geçişi. stops: [(t, '#hex'), ...]"""
    ys = np.linspace(0, 1, h, dtype=np.float32)
    out = np.zeros((h, w, 3), np.float32)
    for i in range(len(stops) - 1):
        t0, c0 = stops[i]
        t1, c1 = stops[i + 1]
        sel = (ys >= t0) & (ys <= t1)
        tt = (ys[sel] - t0) / max(1e-6, t1 - t0)
        col = lerp_color(hexc(c0), hexc(c1), tt)
        out[sel, :, :] = col[:, None, :]
    return out


def to_img(rgb, alpha=None):
    rgb = np.clip(rgb, 0, 255).astype(np.uint8)
    img = Image.fromarray(rgb, "RGB").convert("RGBA")
    if alpha is not None:
        img.putalpha(alpha)
    return img


def save(img, name):
    path = os.path.join(OUT, name)
    img.save(path, optimize=True)
    print("yazıldı:", os.path.relpath(path, ROOT), img.size)


def font(path, size):
    return ImageFont.truetype(path, size)


def wood(w, h, base="#8a5328", dark="#5a3214", light="#b07440", seed=3, stretch=10.0):
    """Ahşap doku (yatay damarlı)."""
    n = fbm(h, int(w / stretch) + 2, base=8, octaves=4, seed=seed)
    n = np.asarray(Image.fromarray((n * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)) / 255.0
    ys = np.linspace(0, 1, h)[:, None]
    rings = 0.5 + 0.5 * np.sin((ys * 22.0 + n * 6.0) * math.pi)
    fine = fbm(h, w, base=3, octaves=2, seed=seed + 10)
    t = 0.55 * rings + 0.3 * n + 0.15 * fine
    col = lerp_color(hexc(dark), hexc(base), np.clip(t * 1.3, 0, 1))
    hi = np.clip((t - 0.7) * 3.0, 0, 1)
    col = col * (1 - hi[..., None] * 0.5) + np.array(hexc(light)[:3]) * hi[..., None] * 0.5
    return col


# ----------------------------------------------------------------------------- masa
def table_bg():
    W, H = 1920, 1080
    ys, xs = np.mgrid[0:H, 0:W].astype(np.float32)
    # oda (koyu)
    d = np.sqrt(((xs - W / 2) / W) ** 2 + ((ys - H / 2) / H) ** 2)
    room = lerp_color(hexc("#1d3b2c"), hexc("#06140d"), d * 1.6)
    img = to_img(room)
    # ahşap kenar
    rim = 46
    x0, y0, x1, y1 = 34, 22, W - 34, H + 200
    wood_rgb = wood(W, H, base="#7a4520", dark="#3e200b", light="#a8683a", seed=11, stretch=14)
    rim_mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(rim_mask).rounded_rectangle((x0, y0, x1, y1), 140, fill=255)
    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle((x0 - 6, y0 + 10, x1 + 6, y1 + 10), 150, fill=(0, 0, 0, 200))
    shadow = shadow.filter(ImageFilter.GaussianBlur(22))
    img.alpha_composite(shadow)
    wood_img = to_img(wood_rgb)
    # kenar ışık/gölge (bombe)
    bevel = np.zeros((H, W), np.float32)
    img.paste(wood_img, (0, 0), rim_mask)
    # keçe
    fx0, fy0, fx1, fy1 = x0 + rim, y0 + rim, x1 - rim, y1 - rim
    felt_mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(felt_mask).rounded_rectangle((fx0, fy0, fx1, fy1), 100, fill=255)
    cx, cy = W / 2, H * 0.42
    r = np.sqrt(((xs - cx) / (W * 0.62)) ** 2 + ((ys - cy) / (H * 0.75)) ** 2)
    felt = lerp_color(hexc("#1f9a5a"), hexc("#0b4d2a"), r)
    grain = fbm(H, W, base=2.0, octaves=2, seed=21) - 0.5
    weave = (np.sin(xs * 1.7) * np.sin(ys * 1.7)) * 0.5
    felt = felt * (1 + grain[..., None] * 0.10 + weave[..., None] * 0.015)
    felt_img = to_img(felt)
    # keçe iç gölgesi
    inner = Image.new("L", (W, H), 0)
    ImageDraw.Draw(inner).rounded_rectangle((fx0, fy0, fx1, fy1), 100, outline=255, width=26)
    inner = inner.filter(ImageFilter.GaussianBlur(18))
    felt_img = Image.composite(Image.new("RGBA", (W, H), (0, 25, 10, 255)), felt_img,
                               inner.point(lambda v: int(v * 0.55)))
    img.paste(felt_img, (0, 0), felt_mask)
    # kenar parlaması
    ring = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    dr = ImageDraw.Draw(ring)
    dr.rounded_rectangle((x0 + 4, y0 + 4, x1 - 4, y1 - 4), 136, outline=(255, 220, 170, 70), width=4)
    dr.rounded_rectangle((fx0 - 2, fy0 - 2, fx1 + 2, fy1 + 2), 102, outline=(30, 12, 0, 160), width=5)
    dr.rounded_rectangle((x0, y0, x1, y1), 140, outline=(25, 10, 0, 220), width=3)
    img.alpha_composite(ring.filter(ImageFilter.GaussianBlur(1.2)))
    # ortadaki filigran
    wm = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    wd = ImageDraw.Draw(wm)
    f = font(FONT_BLACK, 150)
    txt = "OKEY SALONU"
    tw = wd.textlength(txt, font=f)
    wd.text(((W - tw) / 2, H * 0.40 - 75), txt, font=f, fill=(255, 255, 255, 16))
    ox, oy = W / 2, H * 0.40
    wd.ellipse((ox - 420, oy - 220, ox + 420, oy + 220), outline=(255, 255, 255, 14), width=6)
    img.alpha_composite(wm)
    save(img.convert("RGB"), "table_bg.jpg")


def menu_bg():
    W, H = 1920, 1080
    ys, xs = np.mgrid[0:H, 0:W].astype(np.float32)
    d = np.sqrt(((xs - W * 0.5) / W) ** 2 + ((ys - H * 0.35) / H) ** 2)
    base = lerp_color(hexc("#1c8a55"), hexc("#062a19"), d * 1.5)
    # ışık hüzmeleri
    ang = np.arctan2(ys - H * 0.30, xs - W * 0.5)
    rays = (np.sin(ang * 14) * 0.5 + 0.5) ** 6 * np.clip(1.2 - d * 1.6, 0, 1)
    base = base + rays[..., None] * 18
    grain = fbm(H, W, base=2.5, octaves=2, seed=31) - 0.5
    base = base * (1 + grain[..., None] * 0.06)
    img = to_img(base)
    # dekoratif dağınık taş silüetleri
    deco = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    dd = ImageDraw.Draw(deco)
    rng = np.random.default_rng(5)
    for _ in range(26):
        cx, cy = rng.integers(0, W), rng.integers(0, H)
        s = rng.uniform(0.6, 1.4)
        w, h = 70 * s, 96 * s
        tile = Image.new("RGBA", (int(w) + 4, int(h) + 4), (0, 0, 0, 0))
        ImageDraw.Draw(tile).rounded_rectangle((2, 2, w, h), 12 * s, fill=(255, 255, 255, 14))
        tile = tile.rotate(rng.uniform(-40, 40), expand=True, resample=Image.BICUBIC)
        deco.alpha_composite(tile, (int(cx), int(cy)))
    img.alpha_composite(deco)
    vign = Image.new("L", (W, H), 0)
    ImageDraw.Draw(vign).rectangle((0, 0, W, H), outline=255, width=200)
    vign = vign.filter(ImageFilter.GaussianBlur(160))
    img = Image.composite(Image.new("RGBA", (W, H), (0, 10, 5, 255)), img, vign.point(lambda v: int(v * 0.7)))
    save(img.convert("RGB"), "menu_bg.jpg")


# ----------------------------------------------------------------------------- ıstaka
def rack():
    W, H = 1800, 300
    ss = 2
    w2, h2 = W * ss, H * ss
    wood_rgb = wood(w2, h2, base="#a8662f", dark="#6a3a14", light="#d09455", seed=41, stretch=18)
    img = to_img(wood_rgb)
    mask = rounded_mask(w2, h2, 44 * ss, ss=1)
    # iki raf: üst ve alt sıra için çıkıntılar
    shade = Image.new("RGBA", (w2, h2), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shade)
    for row in range(2):
        ly = int(h2 * (0.47 if row == 0 else 0.93))
        # rafın gölgeli oyuğu
        sd.rectangle((30 * ss, ly - 24 * ss, w2 - 30 * ss, ly), fill=(40, 18, 4, 120))
        # rafın üst kenarı (ışıklı)
        sd.rectangle((24 * ss, ly, w2 - 24 * ss, ly + 6 * ss), fill=(255, 214, 160, 90))
        sd.rectangle((24 * ss, ly + 6 * ss, w2 - 24 * ss, ly + 14 * ss), fill=(60, 28, 6, 150))
    shade = shade.filter(ImageFilter.GaussianBlur(2 * ss))
    img.alpha_composite(shade)
    # üst kenar parlaması, alt kenar gölgesi
    hl = Image.new("RGBA", (w2, h2), (0, 0, 0, 0))
    hd = ImageDraw.Draw(hl)
    hd.rounded_rectangle((6 * ss, 6 * ss, w2 - 6 * ss, h2 - 6 * ss), 40 * ss, outline=(255, 225, 180, 110), width=4 * ss)
    hd.rounded_rectangle((0, 0, w2 - 1, h2 - 1), 44 * ss, outline=(45, 20, 4, 255), width=5 * ss)
    img.alpha_composite(hl.filter(ImageFilter.GaussianBlur(1)))
    img.putalpha(ImageChops.multiply(img.getchannel("A"), mask))
    save(img.resize((W, H), Image.LANCZOS), "rack.png")


# ----------------------------------------------------------------------------- taşlar
def tile_face():
    W, H = 128, 176
    ss = 4
    w2, h2 = W * ss, H * ss
    r = 16 * ss
    thick = 12 * ss
    img = Image.new("RGBA", (w2, h2), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # alt kalınlık (3B)
    d.rounded_rectangle((0, thick, w2 - 1, h2 - 1), r, fill=hexc("#c9b483"))
    d.rounded_rectangle((0, thick // 2, w2 - 1, h2 - 1 - thick // 3), r, fill=hexc("#dccb9f"))
    # yüz
    face_h = h2 - thick
    face = to_img(vgrad(w2, face_h, [(0, "#fffef8"), (0.6, "#fbf3df"), (1, "#efe3c2")]))
    fm = rounded_mask(w2, face_h, r, ss=1)
    img.paste(face, (0, 0), fm)
    # çerçeve
    d.rounded_rectangle((1, 1, w2 - 2, face_h - 1), r, outline=hexc("#bba878"), width=2 * ss)
    d.rounded_rectangle((3 * ss, 3 * ss, w2 - 3 * ss, face_h - 3 * ss), r - 2 * ss,
                        outline=(255, 255, 255, 170), width=2 * ss)
    save(img.resize((W, H), Image.LANCZOS), "tile_face.png")


def tile_back():
    W, H = 128, 176
    ss = 4
    w2, h2 = W * ss, H * ss
    r = 16 * ss
    thick = 12 * ss
    img = Image.new("RGBA", (w2, h2), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((0, thick, w2 - 1, h2 - 1), r, fill=hexc("#0b4a36"))
    face_h = h2 - thick
    face = to_img(vgrad(w2, face_h, [(0, "#2fae84"), (1, "#167556")]))
    img.paste(face, (0, 0), rounded_mask(w2, face_h, r, ss=1))
    d.rounded_rectangle((1, 1, w2 - 2, face_h - 1), r, outline=hexc("#0c4f39"), width=2 * ss)
    d.rounded_rectangle((14 * ss, 14 * ss, w2 - 14 * ss, face_h - 14 * ss), r - 6 * ss,
                        outline=(255, 255, 255, 110), width=3 * ss)
    # ortada yıldız
    cx, cy, rr = w2 / 2, face_h / 2, 26 * ss
    pts = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        rad = rr if i % 2 == 0 else rr * 0.45
        pts.append((cx + math.cos(a) * rad, cy + math.sin(a) * rad))
    d.polygon(pts, fill=(255, 255, 255, 120))
    save(img.resize((W, H), Image.LANCZOS), "tile_back.png")


# ----------------------------------------------------------------------------- düğmeler
BUTTONS = {
    "green": ("#7ee06d", "#2f9e3a", "#1d6b25"),
    "orange": ("#ffc35a", "#f07c12", "#a94c05"),
    "blue": ("#79b8ff", "#2c6fdc", "#183f8f"),
    "red": ("#ff8a7a", "#d93a2b", "#8c1f15"),
    "purple": ("#c79bff", "#7d45d9", "#4b2391"),
    "gray": ("#a9b6b0", "#5e6d66", "#36413c"),
    "gold": ("#fff09a", "#f2b21c", "#a36d05"),
    "wood": ("#d7a065", "#9b5e2a", "#5e3410"),
    "teal": ("#7ee8dc", "#1f9c94", "#0f5e59"),
}


def button(name, top, mid, bottom):
    W, H = 128, 128
    ss = 4
    w2, h2 = W * ss, H * ss
    r = 30 * ss
    edge = 9 * ss
    img = Image.new("RGBA", (w2, h2), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((0, edge, w2 - 1, h2 - 1), r, fill=hexc(bottom))
    face_h = h2 - edge
    face = to_img(vgrad(w2, face_h, [(0, top), (0.55, mid), (1, mid)]))
    img.paste(face, (0, 0), rounded_mask(w2, face_h, r, ss=1))
    # parlaklık
    gl = Image.new("RGBA", (w2, h2), (0, 0, 0, 0))
    gd = ImageDraw.Draw(gl)
    gd.rounded_rectangle((8 * ss, 6 * ss, w2 - 8 * ss, face_h * 0.48), r - 8 * ss, fill=(255, 255, 255, 60))
    img.alpha_composite(gl.filter(ImageFilter.GaussianBlur(2 * ss)))
    d.rounded_rectangle((1, 1, w2 - 2, h2 - 2), r, outline=hexc(bottom), width=3 * ss)
    save(img.resize((W, H), Image.LANCZOS), "btn_%s.png" % name)


def panel():
    W, H = 160, 160
    ss = 4
    w2, h2 = W * ss, H * ss
    r = 30 * ss
    img = Image.new("RGBA", (w2, h2), (0, 0, 0, 0))
    gold = to_img(vgrad(w2, h2, [(0, "#fff0a6"), (0.5, "#e9b23a"), (1, "#9a6408")]))
    img.paste(gold, (0, 0), rounded_mask(w2, h2, r, ss=1))
    b = 6 * ss
    inner = to_img(vgrad(w2 - 2 * b, h2 - 2 * b, [(0, "#1d5c43"), (1, "#0d3325")]))
    img.paste(inner, (b, b), rounded_mask(w2 - 2 * b, h2 - 2 * b, r - b, ss=1))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((b, b, w2 - b, h2 - b), r - b, outline=(0, 0, 0, 120), width=2 * ss)
    save(img.resize((W, H), Image.LANCZOS), "panel.png")


def panel_dark():
    W, H = 96, 96
    ss = 4
    w2, h2 = W * ss, H * ss
    r = 24 * ss
    img = Image.new("RGBA", (w2, h2), (0, 0, 0, 0))
    inner = to_img(vgrad(w2, h2, [(0, "#0f2b20"), (1, "#07160f")]), rounded_mask(w2, h2, r, ss=1).point(lambda v: int(v * 0.86)))
    img.alpha_composite(inner)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((1, 1, w2 - 2, h2 - 2), r, outline=(255, 230, 160, 70), width=2 * ss)
    save(img.resize((W, H), Image.LANCZOS), "panel_dark.png")


def ribbon():
    W, H = 640, 120
    ss = 3
    w2, h2 = W * ss, H * ss
    img = Image.new("RGBA", (w2, h2), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # kuyruklar
    tail = 70 * ss
    for side in (0, 1):
        if side == 0:
            pts = [(0, 30 * ss), (tail + 20 * ss, 30 * ss), (tail + 20 * ss, h2 - 6 * ss), (0, h2 - 6 * ss), (30 * ss, (h2 + 24 * ss) / 2)]
        else:
            pts = [(w2, 30 * ss), (w2 - tail - 20 * ss, 30 * ss), (w2 - tail - 20 * ss, h2 - 6 * ss), (w2, h2 - 6 * ss), (w2 - 30 * ss, (h2 + 24 * ss) / 2)]
        d.polygon(pts, fill=hexc("#8f1d14"))
    body = to_img(vgrad(w2 - 2 * tail, h2 - 24 * ss, [(0, "#ff6b4a"), (0.5, "#e23b22"), (1, "#a8200f")]))
    img.paste(body, (tail, 0), rounded_mask(w2 - 2 * tail, h2 - 24 * ss, 14 * ss, ss=1))
    d.rounded_rectangle((tail, 0, w2 - tail, h2 - 24 * ss), 14 * ss, outline=hexc("#ffd36b"), width=4 * ss)
    save(img.resize((W, H), Image.LANCZOS), "ribbon.png")


# ----------------------------------------------------------------------------- logo
def logo():
    W, H = 1000, 380
    ss = 2
    w2, h2 = W * ss, H * ss
    img = Image.new("RGBA", (w2, h2), (0, 0, 0, 0))
    # arkadaki taşlar
    tf = Image.open(os.path.join(OUT, "tile_face.png")).resize((150 * ss // 1, 206 * ss // 1), Image.LANCZOS)
    cols = ["#d0202a", "#e89400", "#1b5fc9", "#1d1d1d"]
    fn = font(FONT_BLACK, 120 * ss)
    for i, (dx, rot) in enumerate([(-420, 16), (-275, 7), (275, -7), (420, -16)]):
        t = tf.copy()
        td = ImageDraw.Draw(t)
        s = "7"
        tw = td.textlength(s, font=fn)
        td.text(((t.width - tw) / 2, 18 * ss), s, font=fn, fill=hexc(cols[i]))
        td.ellipse((t.width / 2 - 12 * ss, 160 * ss, t.width / 2 + 12 * ss, 184 * ss), fill=hexc(cols[i]))
        t = t.rotate(rot, expand=True, resample=Image.BICUBIC)
        sh = Image.new("RGBA", t.size, (0, 0, 0, 0))
        sh.putalpha(t.getchannel("A").point(lambda v: int(v * 0.5)))
        x = int(w2 / 2 + dx * ss - t.width / 2)
        y = int(-4 * ss + abs(dx) * 0.10 * ss)
        img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(8)), (x + 8, y + 14))
        img.alpha_composite(t, (x, y))
    # OKEY yazısı
    f = font(FONT_BLACK, 210 * ss)
    txt = "OKEY"
    tmp = Image.new("L", (w2, h2), 0)
    td = ImageDraw.Draw(tmp)
    tw = td.textlength(txt, font=f)
    tx, ty = (w2 - tw) / 2, 60 * ss
    td.text((tx, ty), txt, font=f, fill=255)
    stroke = Image.new("L", (w2, h2), 0)
    ImageDraw.Draw(stroke).text((tx, ty), txt, font=f, fill=255, stroke_width=16 * ss, stroke_fill=255)
    shadow = stroke.filter(ImageFilter.GaussianBlur(10 * ss))
    sh_img = Image.new("RGBA", (w2, h2), (0, 0, 0, 255))
    sh_img.putalpha(shadow.point(lambda v: int(v * 0.6)))
    img.alpha_composite(sh_img, (0, 10 * ss))
    st_img = Image.new("RGBA", (w2, h2), hexc("#4a2300"))
    st_img.putalpha(stroke)
    img.alpha_composite(st_img)
    goldg = to_img(vgrad(w2, h2, [(0, "#fff8c4"), (0.33, "#ffd84a"), (0.5, "#f2a900"), (0.62, "#ffcc33"), (1, "#b86e00")]))
    goldg.putalpha(tmp)
    img.alpha_composite(goldg)
    # üst parlaklık
    hl = Image.new("L", (w2, h2), 0)
    ImageDraw.Draw(hl).text((tx, ty - 4 * ss), txt, font=f, fill=255)
    hl = ImageChops.subtract(tmp, hl.transform(hl.size, Image.AFFINE, (1, 0, 0, 0, 1, 6 * ss)))
    hl_img = Image.new("RGBA", (w2, h2), (255, 255, 255, 255))
    hl_img.putalpha(hl.point(lambda v: int(v * 0.7)))
    img.alpha_composite(hl_img)
    # SALONU kurdelesi
    rb = Image.open(os.path.join(OUT, "ribbon.png")).resize((620 * ss, 116 * ss), Image.LANCZOS)
    rx, ry = int((w2 - rb.width) / 2), int(262 * ss)
    img.alpha_composite(rb, (rx, ry))
    f2 = font(FONT_BLACK, 62 * ss)
    d = ImageDraw.Draw(img)
    t2 = "SALONU"
    tw2 = d.textlength(t2, font=f2)
    d.text(((w2 - tw2) / 2, ry + 12 * ss), t2, font=f2, fill=(255, 255, 255, 255),
           stroke_width=4 * ss, stroke_fill=hexc("#6e1208"))
    save(img.resize((W, H), Image.LANCZOS), "logo.png")


# ----------------------------------------------------------------------------- ikonlar
def icon_canvas(s=128, ss=4):
    return Image.new("RGBA", (s * ss, s * ss), (0, 0, 0, 0)), ss


def finish_icon(img, name, s=128, shadow=True):
    out = img.resize((s, s), Image.LANCZOS)
    if shadow:
        sh = Image.new("RGBA", out.size, (0, 0, 0, 0))
        sh.putalpha(out.getchannel("A").point(lambda v: int(v * 0.45)))
        base = Image.new("RGBA", out.size, (0, 0, 0, 0))
        base.alpha_composite(sh.filter(ImageFilter.GaussianBlur(3)), (0, 4))
        base.alpha_composite(out)
        out = base
    save(out, "ic_%s.png" % name)


def icon_coin():
    img, ss = icon_canvas()
    d = ImageDraw.Draw(img)
    S = 128 * ss
    d.ellipse((6 * ss, 10 * ss, S - 6 * ss, S - 2 * ss), fill=hexc("#a8650a"))
    d.ellipse((6 * ss, 4 * ss, S - 6 * ss, S - 10 * ss), fill=hexc("#f6b81c"))
    d.ellipse((20 * ss, 18 * ss, S - 20 * ss, S - 24 * ss), fill=hexc("#ffd659"), outline=hexc("#d08a06"), width=4 * ss)
    cx, cy, rr = S / 2, (S - 6 * ss) / 2, 26 * ss
    pts = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        rad = rr if i % 2 == 0 else rr * 0.45
        pts.append((cx + math.cos(a) * rad, cy + math.sin(a) * rad))
    d.polygon(pts, fill=hexc("#e39a07"))
    finish_icon(img, "coin")


def white_icon(name, draw_fn):
    img, ss = icon_canvas()
    d = ImageDraw.Draw(img)
    draw_fn(d, ss, 128 * ss)
    finish_icon(img, name)


def draw_gear(d, ss, S):
    cx, cy = S / 2, S / 2
    for i in range(8):
        a = i * math.pi / 4
        x, y = cx + math.cos(a) * 44 * ss, cy + math.sin(a) * 44 * ss
        pts = []
        for j in range(4):
            aa = a + math.pi / 4 * j + math.pi / 8
            pts.append((x + math.cos(aa) * 14 * ss, y + math.sin(aa) * 14 * ss))
        d.polygon(pts, fill="white")
    d.ellipse((cx - 44 * ss, cy - 44 * ss, cx + 44 * ss, cy + 44 * ss), fill="white")
    d.ellipse((cx - 18 * ss, cy - 18 * ss, cx + 18 * ss, cy + 18 * ss), fill=(0, 0, 0, 0))


def draw_chat(d, ss, S):
    d.rounded_rectangle((12 * ss, 18 * ss, S - 12 * ss, S - 34 * ss), 26 * ss, fill="white")
    d.polygon([(34 * ss, S - 40 * ss), (30 * ss, S - 10 * ss), (62 * ss, S - 38 * ss)], fill="white")
    for i in range(3):
        x = S / 2 + (i - 1) * 26 * ss
        d.ellipse((x - 8 * ss, 50 * ss, x + 8 * ss, 66 * ss), fill=(0, 0, 0, 0))


def draw_menu(d, ss, S):
    for i in range(3):
        y = 30 * ss + i * 30 * ss
        d.rounded_rectangle((18 * ss, y, S - 18 * ss, y + 16 * ss), 8 * ss, fill="white")


def draw_back(d, ss, S):
    d.polygon([(20 * ss, S / 2), (64 * ss, 20 * ss), (64 * ss, 46 * ss), (108 * ss, 46 * ss), (108 * ss, 82 * ss),
               (64 * ss, 82 * ss), (64 * ss, 108 * ss)], fill="white")


def draw_plus(d, ss, S):
    d.rounded_rectangle((S / 2 - 12 * ss, 18 * ss, S / 2 + 12 * ss, S - 18 * ss), 8 * ss, fill="white")
    d.rounded_rectangle((18 * ss, S / 2 - 12 * ss, S - 18 * ss, S / 2 + 12 * ss), 8 * ss, fill="white")


def draw_trophy(d, ss, S):
    d.pieslice((26 * ss, -10 * ss, S - 26 * ss, 82 * ss), 0, 180, fill="white")
    d.rectangle((26 * ss, 14 * ss, S - 26 * ss, 36 * ss), fill="white")
    d.arc((8 * ss, 18 * ss, 46 * ss, 62 * ss), 90, 270, fill="white", width=9 * ss)
    d.arc((S - 46 * ss, 18 * ss, S - 8 * ss, 62 * ss), 270, 90, fill="white", width=9 * ss)
    d.rectangle((S / 2 - 9 * ss, 76 * ss, S / 2 + 9 * ss, 96 * ss), fill="white")
    d.rounded_rectangle((34 * ss, 94 * ss, S - 34 * ss, 112 * ss), 6 * ss, fill="white")


def draw_users(d, ss, S):
    for (cx, sc, a) in [(44, 0.8, 170), (80, 1.0, 255)]:
        c = (255, 255, 255, a)
        r = 18 * sc * ss
        d.ellipse((cx * ss - r, 26 * ss, cx * ss + r, 26 * ss + 2 * r), fill=c)
        d.pieslice((cx * ss - 34 * sc * ss, 66 * ss, cx * ss + 34 * sc * ss, 138 * ss), 180, 360, fill=c)


def draw_globe(d, ss, S):
    d.ellipse((14 * ss, 14 * ss, S - 14 * ss, S - 14 * ss), outline="white", width=10 * ss)
    d.ellipse((42 * ss, 14 * ss, S - 42 * ss, S - 14 * ss), outline="white", width=8 * ss)
    d.line((14 * ss, S / 2, S - 14 * ss, S / 2), fill="white", width=8 * ss)
    d.line((S / 2, 14 * ss, S / 2, S - 14 * ss), fill="white", width=8 * ss)
    d.arc((14 * ss, -30 * ss, S - 14 * ss, 64 * ss), 30, 150, fill="white", width=7 * ss)
    d.arc((14 * ss, 64 * ss, S - 14 * ss, 158 * ss), 210, 330, fill="white", width=7 * ss)


def draw_book(d, ss, S):
    d.polygon([(10 * ss, 24 * ss), (60 * ss, 34 * ss), (60 * ss, 110 * ss), (10 * ss, 100 * ss)], fill="white")
    d.polygon([(S - 10 * ss, 24 * ss), (68 * ss, 34 * ss), (68 * ss, 110 * ss), (S - 10 * ss, 100 * ss)], fill="white")


def draw_chart(d, ss, S):
    for i, h in enumerate([40, 70, 54, 92]):
        x = 16 * ss + i * 26 * ss
        d.rounded_rectangle((x, S - 16 * ss - h * ss, x + 18 * ss, S - 16 * ss), 5 * ss, fill="white")


def draw_wheel(d, ss, S):
    cols = ["#ff5a4f", "#ffc533", "#4fb3ff", "#62d26f"]
    for i in range(8):
        d.pieslice((10 * ss, 10 * ss, S - 10 * ss, S - 10 * ss), i * 45, (i + 1) * 45, fill=cols[i % 4])
    d.ellipse((10 * ss, 10 * ss, S - 10 * ss, S - 10 * ss), outline="white", width=8 * ss)
    d.ellipse((S / 2 - 14 * ss, S / 2 - 14 * ss, S / 2 + 14 * ss, S / 2 + 14 * ss), fill="white")


def draw_gift(d, ss, S):
    d.rectangle((16 * ss, 44 * ss, S - 16 * ss, 64 * ss), fill="white")
    d.rectangle((24 * ss, 68 * ss, S - 24 * ss, S - 12 * ss), fill="white")
    d.rectangle((S / 2 - 9 * ss, 44 * ss, S / 2 + 9 * ss, S - 12 * ss), fill=(0, 0, 0, 0))
    d.ellipse((30 * ss, 14 * ss, 62 * ss, 44 * ss), outline="white", width=8 * ss)
    d.ellipse((66 * ss, 14 * ss, 98 * ss, 44 * ss), outline="white", width=8 * ss)


def draw_lock(d, ss, S):
    d.arc((34 * ss, 12 * ss, S - 34 * ss, 76 * ss), 180, 360, fill="white", width=12 * ss)
    d.line((40 * ss, 44 * ss, 40 * ss, 60 * ss), fill="white", width=12 * ss)
    d.line((S - 40 * ss, 44 * ss, S - 40 * ss, 60 * ss), fill="white", width=12 * ss)
    d.rounded_rectangle((22 * ss, 56 * ss, S - 22 * ss, S - 12 * ss), 12 * ss, fill="white")


def draw_video(d, ss, S):
    d.rounded_rectangle((10 * ss, 28 * ss, 88 * ss, 100 * ss), 14 * ss, fill="white")
    d.polygon([(92 * ss, 52 * ss), (120 * ss, 34 * ss), (120 * ss, 94 * ss), (92 * ss, 76 * ss)], fill="white")


def draw_play(d, ss, S):
    d.polygon([(36 * ss, 20 * ss), (108 * ss, S / 2), (36 * ss, S - 20 * ss)], fill="white")


def draw_exit(d, ss, S):
    d.rounded_rectangle((14 * ss, 14 * ss, 70 * ss, S - 14 * ss), 10 * ss, outline="white", width=10 * ss)
    d.polygon([(54 * ss, 54 * ss), (86 * ss, 54 * ss), (86 * ss, 36 * ss), (118 * ss, S / 2), (86 * ss, 92 * ss),
               (86 * ss, 74 * ss), (54 * ss, 74 * ss)], fill="white")


def draw_sound(d, ss, S):
    d.polygon([(14 * ss, 46 * ss), (40 * ss, 46 * ss), (70 * ss, 18 * ss), (70 * ss, 110 * ss), (40 * ss, 82 * ss),
               (14 * ss, 82 * ss)], fill="white")
    d.arc((60 * ss, 34 * ss, 100 * ss, 94 * ss), 300, 60, fill="white", width=9 * ss)
    d.arc((64 * ss, 18 * ss, 122 * ss, 110 * ss), 300, 60, fill="white", width=9 * ss)


def avatar_frame():
    S = 160
    ss = 4
    s2 = S * ss
    img = Image.new("RGBA", (s2, s2), (0, 0, 0, 0))
    ring = to_img(vgrad(s2, s2, [(0, "#fff3a8"), (0.45, "#f0b625"), (0.55, "#c98a0c"), (1, "#ffdf6b")]))
    mask = Image.new("L", (s2, s2), 0)
    md = ImageDraw.Draw(mask)
    md.ellipse((0, 0, s2 - 1, s2 - 1), fill=255)
    md.ellipse((12 * ss, 12 * ss, s2 - 12 * ss, s2 - 12 * ss), fill=0)
    img.paste(ring, (0, 0), mask)
    d = ImageDraw.Draw(img)
    d.ellipse((0, 0, s2 - 1, s2 - 1), outline=hexc("#6b3f00"), width=2 * ss)
    d.ellipse((12 * ss, 12 * ss, s2 - 12 * ss, s2 - 12 * ss), outline=hexc("#6b3f00"), width=2 * ss)
    save(img.resize((S, S), Image.LANCZOS), "avatar_frame.png")


def salon_card(name, c1, c2, c3):
    W, H = 360, 460
    ss = 2
    w2, h2 = W * ss, H * ss
    r = 34 * ss
    img = Image.new("RGBA", (w2, h2), (0, 0, 0, 0))
    gold = to_img(vgrad(w2, h2, [(0, "#fff0a6"), (0.5, "#e9b23a"), (1, "#9a6408")]))
    img.paste(gold, (0, 0), rounded_mask(w2, h2, r, ss=1))
    b = 7 * ss
    ys, xs = np.mgrid[0:h2 - 2 * b, 0:w2 - 2 * b].astype(np.float32)
    dd = np.sqrt(((xs - (w2 - 2 * b) / 2) / w2) ** 2 + ((ys - h2 * 0.35) / h2) ** 2)
    body = lerp_color(hexc(c1), hexc(c2), dd * 1.8)
    ang = np.arctan2(ys - h2 * 0.32, xs - (w2 - 2 * b) / 2)
    rays = (np.sin(ang * 10) * 0.5 + 0.5) ** 4 * np.clip(1 - dd * 1.5, 0, 1)
    body = body + rays[..., None] * 30
    inner = to_img(body)
    img.paste(inner, (b, b), rounded_mask(w2 - 2 * b, h2 - 2 * b, r - b, ss=1))
    # alt bant
    band = Image.new("RGBA", (w2, h2), (0, 0, 0, 0))
    bd = ImageDraw.Draw(band)
    bd.rounded_rectangle((b, h2 * 0.70, w2 - b, h2 - b), r - b, fill=hexc(c3, 235))
    bd.rectangle((b, h2 * 0.70, w2 - b, h2 * 0.78), fill=hexc(c3, 235))
    img.alpha_composite(band)
    # yelpaze taşlar
    tf = Image.open(os.path.join(OUT, "tile_face.png")).resize((78 * ss, 107 * ss), Image.LANCZOS)
    fn = font(FONT_BLACK, 62 * ss)
    cols = ["#d0202a", "#e89400", "#1b5fc9"]
    for i, rot in enumerate([16, 0, -16]):
        t = tf.copy()
        td = ImageDraw.Draw(t)
        n = str(11 + i)
        tw = td.textlength(n, font=fn)
        td.text(((t.width - tw) / 2, 10 * ss), n, font=fn, fill=hexc(cols[i]))
        t = t.rotate(rot, expand=True, resample=Image.BICUBIC)
        x = int(w2 / 2 + (i - 1) * 62 * ss - t.width / 2)
        y = int(h2 * 0.17 + abs(i - 1) * 14 * ss)
        sh = Image.new("RGBA", t.size, (0, 0, 0, 0))
        sh.putalpha(t.getchannel("A").point(lambda v: int(v * 0.45)))
        img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(6)), (x + 6, y + 10))
        img.alpha_composite(t, (x, y))
    save(img.resize((W, H), Image.LANCZOS), "salon_%s.png" % name)


def wheel():
    S = 640
    ss = 2
    s2 = S * ss
    img = Image.new("RGBA", (s2, s2), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cols = ["#e8463a", "#f6b21c", "#2c8fe0", "#3fb85a", "#9c5ce0", "#f07c12", "#16a7a0", "#e0479c"]
    m = 26 * ss
    d.ellipse((0, 0, s2 - 1, s2 - 1), fill=hexc("#7a4a06"))
    goldring = to_img(vgrad(s2, s2, [(0, "#fff0a6"), (0.5, "#e9b23a"), (1, "#9a6408")]))
    rm = Image.new("L", (s2, s2), 0)
    ImageDraw.Draw(rm).ellipse((4 * ss, 4 * ss, s2 - 4 * ss, s2 - 4 * ss), fill=255)
    img.paste(goldring, (0, 0), rm)
    for i in range(8):
        a0 = -90 - 22.5 + i * 45
        d.pieslice((m, m, s2 - m, s2 - m), a0, a0 + 45, fill=hexc(cols[i]), outline=(255, 255, 255, 200), width=3 * ss)
    # ışıklar
    for i in range(24):
        a = i * math.pi * 2 / 24
        x = s2 / 2 + math.cos(a) * (s2 / 2 - 13 * ss)
        y = s2 / 2 + math.sin(a) * (s2 / 2 - 13 * ss)
        d.ellipse((x - 6 * ss, y - 6 * ss, x + 6 * ss, y + 6 * ss), fill=(255, 255, 230, 255))
    d.ellipse((s2 / 2 - 44 * ss, s2 / 2 - 44 * ss, s2 / 2 + 44 * ss, s2 / 2 + 44 * ss), fill=hexc("#f2b21c"),
              outline=hexc("#7a4a06"), width=4 * ss)
    save(img.resize((S, S), Image.LANCZOS), "wheel.png")


def wheel_pointer():
    W, H = 80, 100
    ss = 4
    img = Image.new("RGBA", (W * ss, H * ss), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(4 * ss, 4 * ss), (W * ss - 4 * ss, 4 * ss), (W * ss / 2, H * ss - 4 * ss)], fill=hexc("#7a1208"))
    d.polygon([(12 * ss, 10 * ss), (W * ss - 12 * ss, 10 * ss), (W * ss / 2, H * ss - 18 * ss)], fill=hexc("#ff4d3a"))
    save(img.resize((W, H), Image.LANCZOS), "wheel_pointer.png")


def slot():
    """Atılan taş yeri (oyuk)."""
    W, H = 128, 176
    ss = 4
    w2, h2 = W * ss, H * ss
    img = Image.new("RGBA", (w2, h2), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((0, 0, w2 - 1, h2 - 1), 18 * ss, fill=(0, 30, 12, 90), outline=(255, 255, 255, 70), width=3 * ss)
    inner = Image.new("L", (w2, h2), 0)
    ImageDraw.Draw(inner).rounded_rectangle((0, 0, w2 - 1, h2 - 1), 18 * ss, outline=255, width=14 * ss)
    inner = inner.filter(ImageFilter.GaussianBlur(8 * ss))
    sh = Image.new("RGBA", (w2, h2), (0, 0, 0, 255))
    sh.putalpha(ImageChops.multiply(inner.point(lambda v: int(v * 0.35)), rounded_mask(w2, h2, 18 * ss, ss=1)))
    img.alpha_composite(sh)
    save(img.resize((W, H), Image.LANCZOS), "slot.png")


# ----------------------------------------------------------------------------- uygulama ikonu
def app_icon():
    """assets/icon/: icon.png (512, tam), icon_fg.png ve icon_bg.png (432, Android uyarlanabilir)."""
    d_out = os.path.join(ROOT, "assets", "icon")
    os.makedirs(d_out, exist_ok=True)
    S = 1024
    ys, xs = np.mgrid[0:S, 0:S].astype(np.float32)
    dd = np.sqrt((xs - S / 2) ** 2 + (ys - S * 0.42) ** 2) / S
    bg = lerp_color(hexc("#2fbf6a"), hexc("#073d20"), np.clip(dd * 1.6, 0, 1))
    ang = np.arctan2(ys - S * 0.42, xs - S / 2)
    rays = (np.sin(ang * 12) * 0.5 + 0.5) ** 3 * np.clip(1 - dd * 1.4, 0, 1)
    bg = bg + rays[..., None] * 22
    bg_img = to_img(bg)
    # ön plan: üç taş yelpaze + OKEY yazısı (uyarlanabilir ikon güvenli alanı: ortadaki %66)
    fg = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    tf = Image.open(os.path.join(OUT, "tile_face.png")).resize((250, 344), Image.LANCZOS)
    fnum = font(FONT_BLACK, 200)
    cols = ["#d0202a", "#1b5fc9", "#e89400"]
    nums = ["7", "7", "7"]
    for i, rot in [(0, 18), (2, -18), (1, 0)]:
        t = tf.copy()
        td = ImageDraw.Draw(t)
        tw = td.textlength(nums[i], font=fnum)
        td.text(((t.width - tw) / 2, 20), nums[i], font=fnum, fill=hexc(cols[i]))
        td.ellipse((t.width / 2 - 20, 262, t.width / 2 + 20, 302), fill=hexc(cols[i]))
        t = t.rotate(rot, expand=True, resample=Image.BICUBIC)
        x = int(S / 2 + (i - 1) * 150 - t.width / 2)
        y = int(250 + abs(i - 1) * 30)
        sh = Image.new("RGBA", t.size, (0, 0, 0, 0))
        sh.putalpha(t.getchannel("A").point(lambda v: int(v * 0.5)))
        fg.alpha_composite(sh.filter(ImageFilter.GaussianBlur(10)), (x + 10, y + 16))
        fg.alpha_composite(t, (x, y))
    f = font(FONT_BLACK, 190)
    txt = "OKEY"
    m = Image.new("L", (S, S), 0)
    md = ImageDraw.Draw(m)
    tw = md.textlength(txt, font=f)
    tx, ty = (S - tw) / 2, 560
    md.text((tx, ty), txt, font=f, fill=255)
    st = Image.new("L", (S, S), 0)
    ImageDraw.Draw(st).text((tx, ty), txt, font=f, fill=255, stroke_width=16, stroke_fill=255)
    sh = Image.new("RGBA", (S, S), (0, 0, 0, 255))
    sh.putalpha(st.filter(ImageFilter.GaussianBlur(10)).point(lambda v: int(v * 0.6)))
    fg.alpha_composite(sh, (0, 10))
    sti = Image.new("RGBA", (S, S), hexc("#4a2300"))
    sti.putalpha(st)
    fg.alpha_composite(sti)
    g = to_img(vgrad(S, S, [(0, "#fff8c4"), (0.58, "#ffd84a"), (0.66, "#f2a900"), (0.72, "#ffcc33"), (1, "#b86e00")]))
    g.putalpha(m)
    fg.alpha_composite(g)
    # Android uyarlanabilir: 432x432 (108dp), içerik ortadaki 72dp'de
    def adaptive(img, scale):
        canvas = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        small = img.resize((int(S * scale), int(S * scale)), Image.LANCZOS)
        canvas.alpha_composite(small, ((S - small.width) // 2, (S - small.height) // 2))
        return canvas.resize((432, 432), Image.LANCZOS)
    adaptive(fg, 0.88).save(os.path.join(d_out, "icon_fg.png"))
    bg_img.convert("RGBA").resize((432, 432), Image.LANCZOS).save(os.path.join(d_out, "icon_bg.png"))
    full = bg_img.convert("RGBA")
    full.alpha_composite(fg)
    mask = rounded_mask(S, S, 200, ss=1)
    full.putalpha(mask)
    full.resize((512, 512), Image.LANCZOS).save(os.path.join(d_out, "icon.png"))
    full.resize((192, 192), Image.LANCZOS).save(os.path.join(d_out, "icon_192.png"))


def main():
    table_bg()
    menu_bg()
    rack()
    tile_face()
    tile_back()
    for k, v in BUTTONS.items():
        button(k, *v)
    panel()
    panel_dark()
    ribbon()
    logo()
    icon_coin()
    for name, fn in [("gear", draw_gear), ("chat", draw_chat), ("menu", draw_menu), ("back", draw_back),
                     ("plus", draw_plus), ("trophy", draw_trophy), ("users", draw_users), ("globe", draw_globe),
                     ("book", draw_book), ("chart", draw_chart), ("wheel", draw_wheel), ("gift", draw_gift),
                     ("lock", draw_lock), ("video", draw_video), ("play", draw_play), ("exit", draw_exit),
                     ("sound", draw_sound)]:
        white_icon(name, fn)
    avatar_frame()
    salon_card("acemi", "#4cd17a", "#0f6b37", "#0b4a26")
    salon_card("amator", "#4fa8ff", "#13428f", "#0d2c63")
    salon_card("usta", "#b17cff", "#4a1f8f", "#321463")
    salon_card("pro", "#ff7a5c", "#8f1d12", "#62130b")
    salon_card("vip", "#ffd65c", "#7a4a06", "#3d2402")
    wheel()
    wheel_pointer()
    slot()
    app_icon()


if __name__ == "__main__":
    main()

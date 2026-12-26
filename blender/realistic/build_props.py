"""Paints the labels of everything the hawkers sell, all names made up, onto one sheet:
  python3 build_props.py     (needs Pillow and numpy)
CELLS tells the models where each picture is: column, row of a grid of four by four."""
from pathlib import Path

CELLS = {k: (i % 4, i // 4) for i, k in enumerate((
    'kacang', 'kuaci', 'permen', 'tisu', 'tisu2', 'qua', 'mizon', 'kopi',
    'keripik', 'sign', 'carton', 'plain', 'mie', 'basah', 'nuts', 'sign2'))}
# plain colours inside the cell 'plain', four by four
SWATCHES = {k: (i % 4, i // 4) for i, k in enumerate((
    'purple', 'black', 'red', 'blue', 'white', 'orange', 'green', 'yellow', 'steel', 'brown', 'sky', 'pink', 'cream', 'grey', 'navy', 'lime'))}


def uv(cell, x=0., y=0.):
    """Texture place of a point of a cell, x to the right and y up, both 0 to 1."""
    c, r = CELLS[cell]
    return (c + .03 + .94 * x) / 4, 1 - (r + 1 - .03 - .94 * y) / 4


def swatch(color):
    c, r = SWATCHES[color]
    return uv('plain', (c + .5) / 4, 1 - (r + .5) / 4)


if __name__ == '__main__':
    import numpy as np
    from PIL import Image, ImageDraw, ImageFont, ImageFilter
    S = 512
    out = Path(__file__).resolve().parents[2] / 'game/textures'
    fonts = '/usr/share/fonts/truetype/'
    font = lambda size, name='dejavu/DejaVuSans-Bold.ttf': ImageFont.truetype(fonts + name, size)
    slanted = 'liberation/LiberationSans-BoldItalic.ttf'
    rnd = np.random.default_rng(4)

    def grain(size, blur, lo, hi):
        a = Image.fromarray((rnd.random((size, size)) * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(blur))
        a = np.asarray(a, 'f')
        a = (a - a.min()) / (a.max() - a.min())
        return lo + (hi - lo) * a

    def shade(im, amount=.35, blur=26):
        """Creases of a filled bag."""
        a = np.asarray(im, 'f') * grain(S, blur, 1 - amount, 1 + amount * .6)[..., None] * grain(S, 7, .9, 1.1)[..., None]
        return Image.fromarray(np.clip(a, 0, 255).astype('uint8'))

    def cell(bg):
        im = Image.new('RGB', (S, S), bg)
        return im, ImageDraw.Draw(im)

    def word(d, text, y, size, fill, name='dejavu/DejaVuSans-Bold.ttf', edge=None, x=S // 2):
        d.text((x, y), text, fill, font(size, name), anchor='mm', stroke_width=size // 12 if edge else 0, stroke_fill=edge)

    def nuts(w, h):
        im = Image.new('RGB', (w, h), (92, 52, 24))
        d = ImageDraw.Draw(im)
        for _ in range(w * h // 420):
            x, y, r = rnd.integers(0, w), rnd.integers(0, h), rnd.integers(13, 20)
            k = rnd.uniform(.75, 1.15)
            d.ellipse((x - r - 2, y - r * .8 - 1, x + r + 2, y + r * .8 + 4), fill=(60, 30, 14))
            d.ellipse((x - r, y - r * .8, x + r, y + r * .8), fill=tuple(int(c * k) for c in (196, 134, 74)))
            d.ellipse((x - r * .5, y - r * .5, x, y - r * .2), fill=tuple(int(min(255, c * k)) for c in (232, 184, 128)))
        return im

    def seal(d, color):
        for y in (0, S - 34):
            d.rectangle((0, y, S, y + 34), fill=color)
            for x in range(0, S, 12):
                d.line((x, y, x, y + 34), fill=tuple(int(c * .7) for c in color), width=3)
    pics = {}
    im, d = cell((190, 32, 22))
    im.paste(nuts(S - 90, 210), (45, 255))
    d.rounded_rectangle((40, 250, S - 40, 470), 30, outline=(250, 214, 60), width=9)
    word(d, 'KACANG', 120, 98, (255, 226, 70), slanted, (110, 10, 8))
    word(d, 'GURIH', 205, 56, (255, 255, 255), slanted)
    seal(d, (160, 24, 18))
    pics['kacang'] = shade(im)
    im, d = cell((236, 186, 32))
    d.ellipse((96, 210, 416, 470), fill=(40, 30, 26))
    for _ in range(90):
        x, y = rnd.integers(130, 380), rnd.integers(250, 430)
        d.ellipse((x - 9, y - 22, x + 9, y + 22), fill=(28, 24, 22), outline=(214, 208, 196), width=3)
    word(d, 'KUACI', 125, 118, (178, 20, 24), slanted, (255, 246, 210))
    seal(d, (200, 150, 20))
    pics['kuaci'] = shade(im)
    im, d = cell((22, 120, 78))
    d.polygon([(0, 330), (S, 200), (S, 400), (0, 500)], fill=(230, 244, 236))
    word(d, 'PERMEN', 110, 92, (255, 255, 255), slanted)
    word(d, 'MINT', 345, 110, (12, 92, 62), slanted)
    seal(d, (16, 92, 60))
    pics['permen'] = shade(im)
    for key, a, b in (('tisu', (34, 104, 186), (240, 246, 250)), ('tisu2', (222, 92, 140), (252, 240, 244))):
        im, d = cell(b)
        d.rectangle((0, 0, S, 170), fill=a)
        d.ellipse((130, 210, 382, 450), fill=(255, 255, 255), outline=a, width=8)
        for i in range(5):
            d.arc((170 + i * 12, 250 + i * 18, 340 - i * 12, 420), 180, 360, fill=a, width=4)
        word(d, 'TISU', 88, 120, (255, 255, 255), slanted)
        word(d, 'lembut', 482, 36, a, slanted)
        pics[key] = shade(im, .22)
    im, d = cell((228, 240, 246))
    d.rectangle((0, 90, S, 420), fill=(20, 92, 178))
    d.polygon([(0, 420), (150, 300), (260, 400), (390, 280), (S, 420)], fill=(120, 190, 232))
    word(d, 'QUA', 215, 170, (255, 255, 255), slanted, (10, 50, 110))
    word(d, 'air minum 600 ml', 470, 38, (20, 80, 150))
    pics['qua'] = im
    im, d = cell((18, 60, 150))
    d.polygon([(0, 330), (S, 130), (S, 380), (0, S)], fill=(246, 130, 22))
    word(d, 'MIZON', 190, 124, (255, 255, 255), slanted, (10, 30, 90))
    word(d, 'rasa jeruk', 445, 48, (255, 255, 255), slanted)
    pics['mizon'] = im
    im, d = cell((64, 34, 20))
    d.rectangle((0, 300, S, S), fill=(172, 24, 22))
    d.ellipse((150, 170, 362, 330), fill=(244, 234, 214))
    d.ellipse((172, 185, 340, 280), fill=(52, 26, 14))
    word(d, 'KOPI', 100, 126, (250, 214, 130), slanted)
    word(d, 'SUSU', 410, 104, (255, 255, 255), slanted)
    seal(d, (44, 24, 14))
    pics['kopi'] = shade(im)
    im, d = cell((244, 118, 20))
    for _ in range(26):
        x, y, r = rnd.integers(60, 450), rnd.integers(270, 450), rnd.integers(30, 52)
        d.ellipse((x - r, y - r * .7, x + r, y + r * .7), fill=(240, 196, 92), outline=(196, 138, 44), width=5)
    word(d, 'KERIPIK', 110, 98, (255, 246, 214), slanted, (150, 30, 10))
    word(d, 'PEDAS', 205, 66, (170, 18, 14), slanted)
    seal(d, (208, 90, 12))
    pics['keripik'] = shade(im)

    def carton():
        a = np.ones((S, S, 3), 'f') * (176, 136, 92)
        a *= grain(S, 1.2, .9, 1.08)[..., None] * grain(S, 40, .85, 1.08)[..., None]
        a *= (1 + .035 * np.sin(np.arange(S) / S * 2 * np.pi * 60))[None, :, None]
        return Image.fromarray(np.clip(a, 0, 255).astype('uint8'))
    pics['carton'] = carton()
    for key, lines in (('sign', ('CANG', 'CI', 'MEN')), ('sign2', ('QUA', 'MIZON'))):
        im = carton()
        d = ImageDraw.Draw(im)
        for i, t in enumerate(lines):       # felt-tip pen, a little crooked
            f = font(150 if len(t) < 5 else 128)
            layer = Image.new('L', (S, S), 0)
            ImageDraw.Draw(layer).text((S // 2 + rnd.integers(-12, 12), (i + .5) * S / len(lines)), t, 255, f, anchor='mm')
            layer = layer.rotate(rnd.uniform(-3, 3))
            ink = np.asarray(layer, 'f') * grain(S, 1.5, .72, 1.0)
            im.paste((24, 24, 30) if key == 'sign' else (18, 48, 130), mask=Image.fromarray(ink.astype('uint8')))
        pics[key] = im
    im, d = cell((0, 0, 0))
    colors = dict(purple=(86, 44, 140), black=(24, 24, 26), red=(178, 26, 22), blue=(24, 78, 160), white=(226, 224, 216), orange=(232, 112, 20), green=(22, 118, 62), yellow=(236, 190, 40),
                  steel=(140, 142, 146), brown=(98, 62, 36), sky=(150, 196, 220), pink=(214, 96, 140), cream=(222, 204, 164), grey=(96, 96, 98), navy=(20, 30, 62), lime=(140, 190, 50))
    q = S // 4
    for k, (c, r) in SWATCHES.items():
        d.rectangle((c * q, r * q, c * q + q, r * q + q), fill=colors[k])
    pics['plain'] = im
    im, d = cell((240, 236, 226))
    d.rectangle((0, 0, S, 200), fill=(196, 28, 24))
    d.rectangle((0, 420, S, S), fill=(246, 190, 30))
    word(d, 'MI CUP', 105, 116, (255, 232, 90), slanted, (120, 8, 8))
    word(d, 'ayam bawang', 310, 58, (150, 24, 20), slanted)
    pics['mie'] = im
    im, d = cell((120, 196, 214))
    d.ellipse((120, 180, 392, 430), fill=(236, 250, 252))
    word(d, 'TISU', 110, 96, (255, 255, 255), slanted, (30, 110, 140))
    word(d, 'BASAH', 305, 66, (30, 110, 140), slanted)
    seal(d, (90, 166, 186))
    pics['basah'] = shade(im, .25)
    pics['nuts'] = nuts(S, S)
    sheet = Image.new('RGB', (4 * S, 4 * S))
    for k, (c, r) in CELLS.items():
        sheet.paste(pics[k], (c * S, r * S))
    sheet.resize((1024, 1024), Image.LANCZOS).save(out / 'Props.jpg', quality=90)

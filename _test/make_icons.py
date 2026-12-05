# encoding: UTF-8
"""Ikon toolbar Chiisa Pillow Block (24 + 32 px), gambar murni PIL."""
import os

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', 'chiisa_pillowblock', 'icons')

BODY = (74, 105, 133, 255)
DARK = (40, 62, 82, 255)
LIGHT = (214, 226, 235, 255)


def draw(size):
    ss = 8
    S = size * ss
    im = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    dr = ImageDraw.Draw(im)

    # alas
    x0, x1 = 0.10 * S, 0.90 * S
    y0, y1 = 0.70 * S, 0.84 * S
    dr.rounded_rectangle([x0, y0, x1, y1], radius=0.03 * S, fill=DARK)

    # pad kiri/kanan (slot)
    dr.rounded_rectangle([0.10 * S, 0.66 * S, 0.28 * S, 0.80 * S],
                         radius=0.02 * S, fill=BODY)
    dr.rounded_rectangle([0.72 * S, 0.66 * S, 0.90 * S, 0.80 * S],
                         radius=0.02 * S, fill=BODY)

    # arch
    cx, cy = 0.50 * S, 0.50 * S
    r = 0.30 * S
    dr.pieslice([cx - r, cy - r, cx + r, cy + r], 180, 360, fill=BODY)
    dr.rectangle([cx - r, cy, cx + r, 0.72 * S], fill=BODY)

    # bore
    rb = 0.155 * S
    dr.ellipse([cx - rb, cy - rb, cx + rb, cy + rb], fill=LIGHT)
    rb2 = 0.085 * S
    dr.ellipse([cx - rb2, cy - rb2, cx + rb2, cy + rb2], fill=DARK)

    return im.resize((size, size), Image.LANCZOS)


def main():
    os.makedirs(OUT, exist_ok=True)
    for size in (24, 32):
        im = draw(size)
        path = os.path.join(OUT, 'pillowblock%d.png' % size)
        im.save(path)
        print('tulis %s' % path)
    return 0


if __name__ == '__main__':
    raise SystemExit(main())

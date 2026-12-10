#!/usr/bin/env python3
"""Render the loading-screen text ("NOW PRACTICING...") as 4bpp pixels.

This is how the rows in assets/practice/loading_text.txt were drawn. It is only needed if you
want to change the text; the normal build uses assets/practice/loading_text.txt directly.
Needs Pillow and numpy, and the FreeSans Bold Oblique font (fonts-freefont-ttf).

The text is 11 pixels high (rows 442-452 of the game's 4bpp loading texture),
right-aligned so it ends at x = 123, max 122 pixels wide. Each texture row is 128 pixels
= 64 bytes, low nibble first. Usage:
    python3 tools/render_loading_text.py "NOW PRACTICING..."   -> preview PNG + rows as hex
"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont

FONT = '/usr/share/fonts/truetype/freefont/FreeSansBoldOblique.ttf'

def render(text, font=FONT, cap=11, maxw=122, S=8):
    f = ImageFont.truetype(font, 100)
    bb = f.getbbox('H'); caph = bb[3] - bb[1]
    f = ImageFont.truetype(font, int(round(100 * cap * S / caph)))
    bb = f.getbbox(text)
    W = bb[2] - bb[0] + 4 * S; top = f.getbbox('H')[1]
    im = Image.new('L', (W, cap * S), 0)
    ImageDraw.Draw(im).text((-bb[0] + S, -top), text, font=f, fill=255)
    w = min(int(np.ceil(W / S)), maxw)
    a = np.asarray(im.resize((w, cap), Image.LANCZOS)).astype(float) / 255
    q = np.clip(np.round(a * 15), 0, 15).astype(np.uint8)
    cols = np.where(q.max(0) > 0)[0]
    return q[:, cols[0]:cols[-1] + 1]

def rows(text):
    q = render(text); h, w = q.shape
    assert h == 11 and w <= 123, q.shape
    new = np.zeros((11, 128), np.uint8); new[:, 123 - w:123] = q
    return [bytes(int(r[k]) | (int(r[k + 1]) << 4) for k in range(0, 128, 2)) for r in new]

if __name__ == '__main__':
    text = sys.argv[1] if len(sys.argv) > 1 else 'NOW PRACTICING...'
    q = render(text)
    Image.fromarray(q * 17).resize((q.shape[1] * 6, q.shape[0] * 6), Image.NEAREST).save('loading_text_preview.png')
    for i, r in enumerate(rows(text)):
        print('row %d %s' % (442 + i, r.hex()))

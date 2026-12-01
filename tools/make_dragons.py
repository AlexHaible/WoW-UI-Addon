#!/usr/bin/env python3
"""Make the rare/elite dragon textures (Target.lua) from their painted sources.

    python3 tools/make_dragons.py <folder with elite.png, rare.png, rareelite.png>

Each source is a dragon on a transparent background, painted around an empty
portrait window: its front claws grip the window's top edge, its body runs
down just outside the window's right edge and a hind claw grips the right
end of the health bar under it. The sources are big and not in the repo;
this writes art/other/dragon_<kind>.tga, 512x512, where every dragon stands
in the same place around the window (Layout.DRAGON says where that is):

* the window spans 0-1 in both directions, from its bottom-left corner;
* the texture spans DRAGON.left to DRAGON.left + DRAGON.size across and
  DRAGON.bottom to DRAGON.bottom + DRAGON.size up, in window sizes.

Each source is fitted by three marks found in its alpha: the lowest pixel of
the left front claw (the window's top edge), the inner edge of the body at
mid height (the window's right edge) and the lowest pixel of the hind claw
(just under the window's bottom edge). A soft shadow is baked in under the
dragon so it sits on the frame art. The output is deterministic.
"""
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "ReforgedUI", "art", "other")
SIZE = 512
# Keep in step with Layout.DRAGON (ReforgedUI/Layout.lua).
LEFT, BOTTOM, SPAN = -0.30, -0.30, 1.96  # Layout.DRAGON: left, bottom, size
# Where the marks go, in window sizes.
CLAW_Y = 0.988   # the front claws dip just into the window
INNER_X = 1.015  # the body starts just outside the window's right edge
HIND_Y = -0.023  # the hind claw grips the top of the health bar
KINDS = ("elite", "rare", "rareelite")


def marks(alpha):
    a = alpha > 128
    h, w = a.shape
    # inner edge of the body: leftmost pixel right of the middle, over the
    # middle third of the height (the window's right side)
    rows = range(int(h * 0.42), int(h * 0.58))
    inner = np.median([np.argmax(a[y, w // 2:]) + w // 2 for y in rows if a[y, w // 2:].any()])
    # the left front claw: the lowest pixel of the left half above the middle
    cols = a[: h // 2 + h // 10, int(w * 0.25):int(w * 0.38)]
    claw = np.where(cols.any(1))[0].max()
    # the hind claw: the lowest pixel in the column band just left of the body
    band = a[h // 2:, int(inner - w * 0.13):int(inner - w * 0.06)]
    hind = np.where(band.any(1))[0].max() + h // 2
    return float(inner), float(claw), float(hind)


def make(src, dst):
    im = Image.open(src).convert("RGBA")
    inner, claw, hind = marks(np.array(im)[..., 3])
    per = (hind - claw) / (CLAW_Y - HIND_Y)  # source pixels per window size
    k = SIZE / SPAN / per                     # texture pixels per source pixel
    small = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    ox = (INNER_X - LEFT) * SIZE / SPAN - inner * k
    oy = (BOTTOM + SPAN - CLAW_Y) * SIZE / SPAN - claw * k
    dragon = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    dragon.paste(small, (round(ox), round(oy)))
    # baked shadow: down and to the right, soft
    a = dragon.split()[3].filter(ImageFilter.GaussianBlur(SIZE / 200)).point(lambda v: int(v * 0.55))
    shadow = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    black = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 255))
    black.putalpha(a)
    shadow.alpha_composite(black, (round(SIZE / 180), round(SIZE / 120)))
    out = Image.alpha_composite(shadow, dragon)
    out.save(dst, compression="tga_rle")
    print("wrote", os.path.relpath(dst), "marks", (round(inner), round(claw), round(hind)))


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    for kind in KINDS:
        make(os.path.join(sys.argv[1], kind + ".png"), os.path.join(OUT, "dragon_%s.tga" % kind))


if __name__ == "__main__":
    main()

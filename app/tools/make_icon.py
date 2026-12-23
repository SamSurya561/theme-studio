"""Draws the app's icon: three colour cards, fanned out."""
from pathlib import Path
from PIL import Image, ImageDraw

APP = Path(__file__).parent.parent
RES = APP / "android/app/src/main/res"
S = 1080  # drawn large, then made smaller
VIOLET = (91, 61, 245, 255)
CARDS = [(28, (255, 92, 141, 255)), (0, (255, 199, 64, 255)), (-28, (255, 255, 255, 255))]


def mark(size, scale, one_colour=None):
    """The cards alone. With [one_colour], in that colour with thin gaps."""
    im = Image.new("RGBA", (S, S))
    w, h, r = S * .30 * scale, S * .60 * scale, S * .075 * scale
    foot = (S * .5, S * .5 + h * .32)  # they turn around this point
    for i, (angle, colour) in enumerate(CARDS):
        card = Image.new("RGBA", (S, S))
        d = ImageDraw.Draw(card)
        box = [foot[0] - w / 2, foot[1] - h * .80, foot[0] + w / 2, foot[1]]
        round_ = [foot[0] - w / 2, foot[1] - w / 2, foot[0] + w / 2, foot[1] + w / 2]  # all feet are the same circle
        d.rounded_rectangle(box, r, fill=one_colour or colour, corners=(True, True, False, False))
        d.ellipse(round_, fill=one_colour or colour)
        dot = S * .035 * scale
        d.ellipse([foot[0] - dot, foot[1] - dot, foot[0] + dot, foot[1] + dot], fill=(0, 0, 0, 0) if one_colour else VIOLET)
        card = card.rotate(angle, Image.BICUBIC, center=foot)
        if one_colour and i:  # cut a gap out of the cards below
            gap = Image.new("L", (S, S), 255)
            g = S * .022 * scale
            cut = ImageDraw.Draw(gap)
            cut.rounded_rectangle([box[0] - g, box[1] - g, box[2] + g, box[3]], r + g, fill=0)
            cut.ellipse([round_[0] - g, round_[1] - g, round_[2] + g, round_[3] + g], fill=0)
            gap = gap.rotate(angle, Image.BICUBIC, center=foot, fillcolor=255)
            im = Image.composite(im, Image.new("RGBA", (S, S)), gap)
        im.alpha_composite(card)
    return im.resize((size, size), Image.LANCZOS)


for name, k in dict(mdpi=1, hdpi=1.5, xhdpi=2, xxhdpi=3, xxxhdpi=4).items():
    folder = RES / f"mipmap-{name}"
    px = int(48 * k)
    base = Image.new("RGBA", (S, S))
    ImageDraw.Draw(base).rounded_rectangle([0, 0, S - 1, S - 1], S * .22, fill=VIOLET)
    base = base.resize((px, px), Image.LANCZOS)
    base.alpha_composite(mark(px, 1.0))
    base.save(folder / "ic_launcher.png")
    mark(int(108 * k), .62).save(folder / "ic_launcher_foreground.png")
    mark(int(108 * k), .62, (255, 255, 255, 255)).save(folder / "ic_launcher_monochrome.png")

(RES / "mipmap-anydpi-v26").mkdir(exist_ok=True)
(RES / "mipmap-anydpi-v26/ic_launcher.xml").write_text("""<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome"/>
</adaptive-icon>
""")
(RES / "values/colors.xml").write_text("""<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#5B3DF5</color>
</resources>
""")
# One colour, for inside the app (it is recoloured to the theme).
(APP / "assets").mkdir(exist_ok=True)
mark(512, 1.2, (255, 255, 255, 255)).save(APP / "assets/logo.png")

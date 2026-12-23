"""Makes every launcher icon a person can pick in Theme Studio.

    python tool/make_icons.py <app folder> <icons.json>

icons.json:
{
  "label": "Blue Cafe",
  "logo": "assets/brand/logo_white.png",      one colour, transparent background
  "logo_full": "assets/brand/logo_full.png",  optional: the logo in its own shading
  "colors": {"Cafe Blue": "#123456"},          each also becomes an "accent" icon
  "ways": [{"id": "white_blue", "name": "White on Cafe Blue", "fg": "#FFFFFF", "bg": "#123456", "full": false}]
}
The first of "ways" is the icon the app is installed with. Writes the pictures,
lib/icon_ways.dart (for StudioBrand.logoWays) and icon_aliases.xml (paste it in
AndroidManifest.xml in place of the launcher <intent-filter>). Needs: pip install pillow
"""
import json, os, re, sys
from PIL import Image

app, cfg = sys.argv[1], json.load(open(sys.argv[2], encoding='utf-8'))
res = os.path.join(app, 'android', 'app', 'src', 'main', 'res')
rgb = lambda h: tuple(int(h.lstrip('#')[i:i + 2], 16) for i in (0, 2, 4))
hexa = lambda c: '%02X%02X%02X' % c


def square(path):
    im = Image.open(os.path.join(app, path)).convert('RGBA')
    im = im.crop(im.getchannel('A').getbbox())
    side = max(im.size)
    out = Image.new('RGBA', (side, side), (0, 0, 0, 0))
    out.paste(im, ((side - im.width) // 2, (side - im.height) // 2))
    return out


logo, full = square(cfg['logo']), square(cfg['logo_full']) if cfg.get('logo_full') else None


def mark(way, size):
    src = full if way.get('full') and full else logo
    im = src.resize((size, size), Image.LANCZOS)
    if src is full:
        return im
    out = Image.new('RGBA', (size, size), rgb(way['fg']) + (255,))
    out.putalpha(im.getchannel('A'))
    return out


def luminance(c):
    ch = [v / 255 / 12.92 if v / 255 <= .03928 else ((v / 255 + .055) / 1.055) ** 2.4 for v in c]
    return .2126 * ch[0] + .7152 * ch[1] + .0722 * ch[2]


ways = [dict(w, accent=False) for w in cfg['ways']]
for name, h in cfg.get('colors', {}).items():
    ways.append({'id': 'a_' + re.sub('[^a-z0-9]', '', name.lower()), 'name': name, 'bg': h,
                 'fg': '#FFFFFF' if luminance(rgb(h)) < .32 else '#16181B', 'accent': True})


def save(im, folder, name):
    os.makedirs(os.path.join(res, folder), exist_ok=True)
    im.save(os.path.join(res, folder, name))


aliases, dart = [], []
os.makedirs(os.path.join(res, 'drawable-anydpi-v26'), exist_ok=True)
for i, w in enumerate(ways):
    n = 'ic_ts_' + w['id']
    for d, px in {'mdpi': 108, 'hdpi': 162, 'xhdpi': 216, 'xxhdpi': 324, 'xxxhdpi': 432}.items():
        # The middle 66 of 108 is always visible, whatever shape the phone cuts.
        fg = Image.new('RGBA', (px, px), (0, 0, 0, 0))
        m = mark(w, int(px * .58))
        fg.alpha_composite(m, ((px - m.width) // 2,) * 2)
        save(fg, 'drawable-' + d, n + '_fg.png')
        old = Image.new('RGBA', (px, px), rgb(w['bg']) + (255,))
        old.alpha_composite(fg)
        save(old.resize((px * 48 // 108,) * 2, Image.LANCZOS), 'drawable-' + d, n + '.png')
    save(Image.new('RGBA', (108, 108), rgb(w['bg']) + (255,)), 'drawable-nodpi', n + '_bg.png')
    with open(os.path.join(res, 'drawable-anydpi-v26', n + '.xml'), 'w', encoding='utf-8') as f:
        f.write('<?xml version="1.0" encoding="utf-8"?>\n<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
                f'    <background android:drawable="@drawable/{n}_bg"/>\n    <foreground android:drawable="@drawable/{n}_fg"/>\n</adaptive-icon>\n')
    alias = '.MainActivity' if i == 0 else '.Icon_' + w['id']
    aliases.append(f'''        <activity-alias android:name="{alias}" android:targetActivity=".AppActivity" android:enabled="{'true' if i == 0 else 'false'}" android:exported="true" android:icon="@drawable/{n}" android:label="{cfg['label']}">
            <intent-filter><action android:name="android.intent.action.MAIN"/><category android:name="android.intent.category.LAUNCHER"/></intent-filter>
        </activity-alias>''')
    flags = (', realGold: true' if w.get('full') else '') + (', accent: true' if w['accent'] else '')
    dart.append("  LogoWay(%s, %s, 0xFF%s, 0xFF%s%s)," % (json.dumps(w['id']), json.dumps(w['name'], ensure_ascii=False), hexa(rgb(w['fg'])), hexa(rgb(w['bg'])), flags))

open(os.path.join(app, 'icon_aliases.xml'), 'w', encoding='utf-8').write('\n'.join(aliases) + '\n')
open(os.path.join(app, 'lib', 'icon_ways.dart'), 'w', encoding='utf-8').write(
    "// Made by theme_studio/tool/make_icons.py. Do not edit.\nimport 'package:theme_studio/theme_studio.dart';\n\nconst iconWays = <LogoWay>[\n" + '\n'.join(dart) + '\n];\n')
print(len(ways), 'icons made')

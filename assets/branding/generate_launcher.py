from pathlib import Path
import struct, zlib, binascii, json, math

ROOT = Path(__file__).resolve().parent.parent.parent
BG = '#0F172A'
INK = '#5EEAD4'
WEIGHT = 5.6
# The unfinished right edge of the page leaves clear room for the check.
PATHS = (
    ((54, 82), (33, 82), (30, 79), (30, 29), (33, 26), (59, 26), (75, 42), (75, 51)),
    ((59, 26), (59, 40), (61, 42), (75, 42)),
    ((41, 51), (60, 51)),
    ((41, 62), (50, 62)),
    ((58, 68), (67, 77), (86, 58)),
)

def path_data(points):
    return ' '.join(('M' if i == 0 else 'L') + f'{x},{y}' for i, (x, y) in enumerate(points))

def svg(background):
    bg = f'  <path fill="{BG}" d="M0 0h108v108H0z"/>\n' if background else ''
    lines = '\n'.join(f'    <path d="{path_data(p)}"/>' for p in PATHS)
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 108 108" role="img" aria-labelledby="title">
  <title id="title">Craft My CV</title>
{bg}  <g fill="none" stroke="{INK}" stroke-width="{WEIGHT}" stroke-linecap="round" stroke-linejoin="round">
{lines}
  </g>
</svg>
'''

def png(n):
    # 4x coverage antialiasing and round line caps, without external dependencies.
    factor = n / 108
    radius = factor * WEIGHT / 2
    high = n * 4
    canvas = bytearray(high * high)
    for points in PATHS:
        for (x1, y1), (x2, y2) in zip(points, points[1:]):
            ax, ay, bx, by = (v * factor for v in (x1, y1, x2, y2))
            dx, dy = bx - ax, by - ay
            den = dx * dx + dy * dy
            for j in range(max(0, math.floor((min(ay, by)-radius)*4)), min(high, math.ceil((max(ay, by)+radius)*4))):
                y = (j + 0.5) / 4 - ay
                for i in range(max(0, math.floor((min(ax, bx)-radius)*4)), min(high, math.ceil((max(ax, bx)+radius)*4))):
                    x = (i + 0.5) / 4 - ax
                    t = min(1, max(0, (x * dx + y * dy) / den))
                    if (x - t * dx)**2 + (y - t * dy)**2 <= radius**2:
                        canvas[j * high + i] = 1
    rgb = lambda c: bytes.fromhex(c[1:])
    table = [bytes(round(a + (b - a) * k / 16) for a, b in zip(rgb(BG), rgb(INK))) for k in range(17)]
    out = bytearray()
    for y in range(0, high, 4):
        out.append(0)
        for x in range(0, high, 4):
            out.extend(table[sum(sum(canvas[(y + dy) * high + x:(y + dy) * high + x + 4]) for dy in range(4))])
    def chunk(typ, dat):
        return struct.pack('>I', len(dat)) + typ + dat + struct.pack('>I', binascii.crc32(typ + dat))
    return b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', n, n, 8, 2, 0, 0, 0)) + chunk(b'sRGB', b'\0') + chunk(b'IDAT', zlib.compress(out, 9)) + chunk(b'IEND', b'')

def text_file(relative, data):
    path = ROOT / relative
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(data)

text_file('assets/branding/craftmycv-icon.svg', svg(True))
text_file('assets/branding/craftmycv-mark.svg', svg(False))
ios = ROOT / 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
for entry in json.loads((ios / 'Contents.json').read_text())['images']:
    pixels = round(float(entry['size'].split('x')[0]) * int(entry['scale'][:-1]))
    (ios / entry['filename']).write_bytes(png(pixels))

# Match the 160-point mark on the first Flutter frame.
launch = ROOT / 'ios/Runner/Assets.xcassets/LaunchImage.imageset'
for entry in json.loads((launch / 'Contents.json').read_text())['images']:
    (launch / entry['filename']).write_bytes(png(160 * int(entry['scale'][:-1])))

res = 'android/app/src/main/res'
for bucket, pixels in zip(('mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi'), (48, 72, 96, 144, 192)):
    (ROOT / f'{res}/mipmap-{bucket}/ic_launcher.png').write_bytes(png(pixels))

paths = '\n'.join(f'        <path android:pathData="{path_data(p)}" android:strokeColor="{INK}" android:strokeWidth="{WEIGHT}" android:strokeLineCap="round" android:strokeLineJoin="round"/>' for p in PATHS)
# Android masks the 108dp canvas. Shrink around its center to keep the mark
# entirely inside the 66dp safe area, including on a circular launcher mask.
text_file(f'{res}/drawable/ic_launcher_craft_mark.xml', f'''<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp" android:height="108dp"
    android:viewportWidth="108" android:viewportHeight="108">
    <group android:pivotX="54" android:pivotY="54" android:scaleX="0.84" android:scaleY="0.84">
{paths}
    </group>
</vector>
''')
text_file(f'{res}/values/craft_launcher.xml', f'''<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="craft_launcher_background">{BG}</color>
</resources>
''')
for version in (26, 33):
    monochrome = '    <monochrome android:drawable="@drawable/ic_launcher_craft_mark" />\n' if version >= 33 else ''
    text_file(f'{res}/mipmap-anydpi-v{version}/ic_launcher.xml', f'''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/craft_launcher_background" />
    <foreground android:drawable="@drawable/ic_launcher_craft_mark" />
{monochrome}</adaptive-icon>
''')

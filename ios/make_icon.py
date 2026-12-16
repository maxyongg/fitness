"""Draws the app icon: the page's pitch mark (header logo) in lime on its dark ground.

python3 make_icon.py  ->  Matchday/Assets.xcassets/AppIcon.appiconset/icon-1024.png
App Store icons must be 1024 px, RGB with no alpha; iOS rounds the corners.
"""
from PIL import Image, ImageDraw

GROUND, LIME = (11, 16, 15), (180, 240, 90)  # --ground, --accent
SIZE, SS = 1024, 4                            # drawn 4x, then scaled down for smooth edges
UNIT = 34 * SS                                # one unit of the logo's 24-unit viewBox
STROKE = round(1.9 * UNIT)

img = Image.new("RGB", (SIZE * SS, SIZE * SS), GROUND)
d = ImageDraw.Draw(img)
c = SIZE * SS / 2
def at(x, y): return (c + (x - 12) * UNIT, c + (y - 12) * UNIT)

# <rect x="2" y="5" width="20" height="14" rx="2"/>, <line x1="12" y1="5" x2="12" y2="19"/>,
# <circle cx="12" cy="12" r="3"/>, drawn with the stroke centred on the outline as in SVG.
h = STROKE / 2
(x0, y0), (x1, y1) = at(2, 5), at(22, 19)
d.rounded_rectangle((x0 - h, y0 - h, x1 + h, y1 + h), radius=2 * UNIT + h, outline=LIME, width=STROKE)
d.line((at(12, 5), at(12, 19)), fill=LIME, width=STROKE)
(cx, cy), r = at(12, 12), 3 * UNIT
d.ellipse((cx - r - h, cy - r - h, cx + r + h, cy + r + h), outline=LIME, width=STROKE)

img.resize((SIZE, SIZE), Image.LANCZOS).save("Matchday/Assets.xcassets/AppIcon.appiconset/icon-1024.png", optimize=True)

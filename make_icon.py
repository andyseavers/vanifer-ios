#!/usr/bin/env python3
"""
Vanifer app icon generator.

Produces a 1024x1024 PNG:
  - Saturated aurora gradient background (magenta -> pink -> coral with violet undertones)
  - Soft glow blobs for depth
  - Crisp bold V in pure white
  - Tilde mark above the V (Spanish ñ accent)
  - Inverted exclamation marks (¡) flanking the V as a subtle Spanish flourish

Run:
  python3 make_icon.py
"""

from PIL import Image, ImageDraw, ImageFilter
import math
import os

SIZE = 1024
out_dir = os.path.join(os.path.dirname(__file__), "Vanifer", "Assets.xcassets", "AppIcon.appiconset")
os.makedirs(out_dir, exist_ok=True)
out_path = os.path.join(out_dir, "icon-1024.png")


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def four_stop_gradient(size, stops):
    """stops = list of (t, (r,g,b)) where t in [0,1]. Diagonal TL->BR."""
    img = Image.new("RGB", (size, size))
    px = img.load()
    stops = sorted(stops, key=lambda s: s[0])
    for y in range(size):
        for x in range(size):
            t = (x + y) / (2 * (size - 1))
            # Find segment
            color = stops[-1][1]
            for i in range(len(stops) - 1):
                t0, c0 = stops[i]
                t1, c1 = stops[i + 1]
                if t0 <= t <= t1:
                    span = t1 - t0
                    local = 0 if span == 0 else (t - t0) / span
                    color = lerp(c0, c1, local)
                    break
            px[x, y] = color
    return img


def soft_blob(size, center, radius, color, alpha):
    layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    x, y = center
    d.ellipse((x - radius, y - radius, x + radius, y + radius), fill=color + (alpha,))
    return layer.filter(ImageFilter.GaussianBlur(radius * 0.5))


def thick_line(d, p1, p2, width, fill):
    x1, y1 = p1
    x2, y2 = p2
    dx, dy = x2 - x1, y2 - y1
    length = math.hypot(dx, dy)
    if length == 0:
        return
    ux, uy = -dy / length, dx / length
    w = width / 2
    poly = [
        (x1 + ux * w, y1 + uy * w),
        (x2 + ux * w, y2 + uy * w),
        (x2 - ux * w, y2 - uy * w),
        (x1 - ux * w, y1 - uy * w),
    ]
    d.polygon(poly, fill=fill)
    d.ellipse((x1 - w, y1 - w, x1 + w, y1 + w), fill=fill)
    d.ellipse((x2 - w, y2 - w, x2 + w, y2 + w), fill=fill)


def draw_marks(size):
    layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    white = (255, 255, 255, 255)

    # --- Big V ---
    stroke = 130
    top_y = 420
    bot_y = 820
    cx = 512
    half_top = 240

    thick_line(d, (cx - half_top, top_y), (cx, bot_y), stroke, white)
    thick_line(d, (cx + half_top, top_y), (cx, bot_y), stroke, white)

    # --- Tilde above the V ---
    pts = []
    tx0, tx1 = 372, 652
    tcy = 290
    tamp = 30
    samples = 60
    for i in range(samples + 1):
        t = i / samples
        x = tx0 + (tx1 - tx0) * t
        y = tcy - math.sin(t * math.pi * 2) * tamp
        pts.append((x, y))
    for i in range(len(pts) - 1):
        thick_line(d, pts[i], pts[i + 1], 36, white)

    return layer


def draw_inv_exclamations(size):
    """Inverted exclamation marks (¡) flanking the V — subtle Spanish flourish."""
    layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    soft_white = (255, 255, 255, 180)

    # Left ¡
    # Dot (top), stem hanging below
    cx = 180
    d.ellipse((cx - 16, 530, cx + 16, 562), fill=soft_white)
    d.rounded_rectangle((cx - 11, 580, cx + 11, 720), radius=11, fill=soft_white)

    # Right ¡
    cx = 844
    d.ellipse((cx - 16, 530, cx + 16, 562), fill=soft_white)
    d.rounded_rectangle((cx - 11, 580, cx + 11, 720), radius=11, fill=soft_white)

    return layer


# ---- Compose ----

# Vibrant aurora-style background — deep violet -> magenta -> hot pink -> coral
bg = four_stop_gradient(
    SIZE,
    [
        (0.00, (62, 22, 130)),    # deep violet (top-left)
        (0.40, (160, 38, 178)),   # magenta
        (0.70, (235, 60, 150)),   # hot pink
        (1.00, (255, 130, 110)),  # coral (bottom-right)
    ],
)

base = bg.convert("RGBA")

# Glow blobs
base.alpha_composite(soft_blob(SIZE, (180, 220), 340, (255, 120, 230), 150))
base.alpha_composite(soft_blob(SIZE, (820, 220), 260, (255, 200, 130), 130))
base.alpha_composite(soft_blob(SIZE, (820, 820), 320, (120, 90, 255),  150))
base.alpha_composite(soft_blob(SIZE, (200, 820), 280, (255, 90, 170),  140))

# Marks layer
marks = draw_marks(SIZE)

# Soft drop shadow under marks (depth)
mask = marks.split()[3]
shadow_rgba = Image.new("RGBA", (SIZE, SIZE), (30, 10, 70, 0))
shadow_rgba.putalpha(Image.eval(mask, lambda a: int(a * 0.65)))
shadow_rgba = shadow_rgba.filter(ImageFilter.GaussianBlur(22))
shadow_offset = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
shadow_offset.paste(shadow_rgba, (0, 16), shadow_rgba)
base.alpha_composite(shadow_offset)

# Spanish flair: inverted exclamation marks flanking the V
base.alpha_composite(draw_inv_exclamations(SIZE))

# V + tilde on top
base.alpha_composite(marks)

# Save as RGB (no transparency on iOS app icons)
final = base.convert("RGB")
final.save(out_path, "PNG", optimize=True)

print(f"Wrote {out_path} ({SIZE}x{SIZE})")

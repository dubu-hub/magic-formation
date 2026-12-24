"""Build the original art used by the Forbidden Forest trial screens.

The art is deterministic so the trial UI can be rebuilt without external tools.
Run from the Godot project root: python tools/build_trial_assets.py
"""
from __future__ import annotations

import math
import sys
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageOps


ROOT = Path(__file__).resolve().parents[1]
UI = ROOT / "assets" / "ui"
WIDE = UI / "wide"
BACKGROUNDS = ROOT / "assets" / "backgrounds"
RNG = np.random.default_rng(241224)
random.seed(241224)


# ---------------------------------------------------------------------------
# Shared painting helpers
# ---------------------------------------------------------------------------

def rgb(hex_value: str) -> tuple[int, int, int]:
    value = hex_value.lstrip("#")
    return tuple(int(value[i:i + 2], 16) for i in (0, 2, 4))


def gradient(w: int, h: int, stops: list[tuple[float, str]]) -> np.ndarray:
    ys = np.linspace(0.0, 1.0, h, dtype=np.float32)
    colors = np.zeros((h, 3), dtype=np.float32)
    for i in range(len(stops) - 1):
        p0, c0 = stops[i]
        p1, c1 = stops[i + 1]
        band = (ys >= p0) & (ys <= p1)
        t = np.clip((ys[band] - p0) / max(1e-5, p1 - p0), 0, 1)[:, None]
        colors[band] = np.array(rgb(c0), dtype=np.float32) / 255 * (1 - t) + np.array(rgb(c1), dtype=np.float32) / 255 * t
    return np.repeat(colors[:, None, :], w, axis=1)


def noise_field(w: int, h: int, cells: int, seed: int) -> np.ndarray:
    """Smooth 0..1 noise built by stretching a tiny random image."""
    rng = np.random.default_rng(seed)
    small_w = max(2, cells)
    small_h = max(2, int(cells * h / w))
    small = rng.random((small_h, small_w), dtype=np.float32)
    small_img = Image.fromarray(np.uint8(small * 255), "L").resize((w, h), Image.Resampling.BICUBIC)
    return np.asarray(small_img, dtype=np.float32) / 255.0


def add_light(arr: np.ndarray, cx: float, cy: float, rx: float, ry: float, color: str | tuple[int, int, int],
              strength: float, power: float = 2.0) -> None:
    h, w = arr.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    g = np.clip(1.0 - np.sqrt(((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2), 0, 1) ** power
    c = np.array(rgb(color) if isinstance(color, str) else color, dtype=np.float32) / 255.0
    arr[..., :3] += c[None, None, :] * (g * strength)[..., None]
    np.clip(arr, 0, 1, out=arr)


def to_image(arr: np.ndarray) -> Image.Image:
    return Image.fromarray(np.uint8(np.clip(arr, 0, 1) * 255), "RGB").convert("RGBA")


def composite(base: Image.Image, layer: Image.Image) -> Image.Image:
    return Image.alpha_composite(base.convert("RGBA"), layer.convert("RGBA"))


def finish(img: Image.Image, path: Path, lossless: bool = True, quality: int = 92) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    if path.suffix.lower() == ".webp":
        img.save(path, "WEBP", quality=quality, method=6, lossless=lossless)
    else:
        img.save(path)
    print("wrote", path.relative_to(ROOT), img.size)


def vignette(arr: np.ndarray, strength: float = 0.7, radius: float = 0.95) -> None:
    h, w = arr.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    nx = (xx / (w - 1) - 0.5) * 2
    ny = (yy / (h - 1) - 0.5) * 2
    r = np.sqrt(nx * nx + ny * ny)
    shade = np.clip((r - radius * 0.45) / (radius * 0.75), 0, 1) ** 1.5
    arr *= (1.0 - strength * shade)[..., None]
    np.clip(arr, 0, 1, out=arr)


def grain(arr: np.ndarray, amount: float, seed: int) -> None:
    rng = np.random.default_rng(seed)
    arr += rng.normal(0.0, amount, arr.shape[:2]).astype(np.float32)[..., None]
    np.clip(arr, 0, 1, out=arr)


def bezier(points: list[tuple[float, float]], steps: int = 28) -> list[tuple[float, float]]:
    """De Casteljau for cubic/quadratic curves."""
    n = len(points) - 1
    out = []
    for i in range(steps + 1):
        t = i / steps
        cur = [np.array(p, dtype=float) for p in points]
        for level in range(n):
            for j in range(n - level):
                cur[j] = cur[j] * (1 - t) + cur[j + 1] * t
        out.append((float(cur[0][0]), float(cur[0][1])))
    return out


def catmull_rom(points: list[tuple[float, float]], samples: int = 26) -> list[tuple[float, float]]:
    pts = [points[0]] + points + [points[-1]]
    out = []
    for i in range(1, len(pts) - 2):
        p0, p1, p2, p3 = [np.array(p, dtype=float) for p in pts[i - 1:i + 3]]
        for j in range(samples):
            t = j / samples
            t2, t3 = t * t, t * t * t
            q = 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2
                       + (-p0 + 3 * p1 - 3 * p2 + p3) * t3)
            out.append((float(q[0]), float(q[1])))
    out.append(points[-1])
    return out


def resample_polyline(points: list[tuple[float, float]], spacing: float) -> list[tuple[float, float, float]]:
    """Return (x, y, angle) samples every `spacing` pixels along a polyline."""
    res = []
    accum = 0.0
    next_at = 0.0
    for i in range(1, len(points)):
        a, b = np.array(points[i - 1]), np.array(points[i])
        seg = float(np.linalg.norm(b - a))
        if seg <= 1e-6:
            continue
        while accum + seg >= next_at:
            t = (next_at - accum) / seg
            p = a + (b - a) * t
            res.append((float(p[0]), float(p[1]), math.atan2(b[1] - a[1], b[0] - a[0])))
            next_at += spacing
        accum += seg
    return res


# ---------------------------------------------------------------------------
# Parchment map
# ---------------------------------------------------------------------------

NODE_LOCAL = [(224, 503), (528, 335), (826, 495), (1123, 320), (1422, 445)]


def make_parchment(w: int, h: int, seed: int = 1) -> Image.Image:
    """Warm, softly mottled parchment RGBA with a deckled edge."""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    nx, ny = xx / (w - 1), yy / (h - 1)
    edge = np.minimum.reduce([nx, 1 - nx, ny, 1 - ny])
    edge_t = np.clip(edge / 0.16, 0, 1)
    light = 0.91 - 0.20 * (1 - edge_t) ** 1.6
    light += (noise_field(w, h, 5, seed) - 0.5) * 0.10
    light += (noise_field(w, h, 17, seed + 1) - 0.5) * 0.05
    light += (RNG.normal(0, 0.012, (h, w))).astype(np.float32)
    # Warm paper palette, darker in the folds and near the edges.
    dark = np.array(rgb("#b88450"), dtype=np.float32) / 255
    mid = np.array(rgb("#dfbf8c"), dtype=np.float32) / 255
    bright = np.array(rgb("#f2dbad"), dtype=np.float32) / 255
    l = np.clip(light, 0, 1.05)[..., None]
    c = np.where(l < 0.72, dark + (mid - dark) * (l / 0.72), mid + (bright - mid) * ((l - 0.72) / 0.33))
    c = np.clip(c, 0, 1).astype(np.float32)
    # A few translucent tea stains.
    for _ in range(13):
        cx, cy = random.randint(20, w - 20), random.randint(20, h - 20)
        rx, ry = random.randint(w // 24, w // 9), random.randint(h // 30, h // 9)
        d = np.sqrt(((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2)
        ring = np.exp(-((d - 0.86) / 0.06) ** 2) * 0.055 + np.exp(-(d ** 2) * 2.2) * 0.025
        c *= (1 - ring)[..., None]
        c += np.array(rgb("#8b562b"), dtype=np.float32)[None, None, :] / 255 * (ring * 0.25)[..., None]
    # Subtle horizontal fibres.
    fibers = Image.new("L", (w, h), 0)
    fd = ImageDraw.Draw(fibers)
    for _ in range(1200):
        x0, y0 = random.randint(0, w), random.randint(0, h)
        ln = random.randint(4, 24)
        fd.line((x0, y0, x0 + ln, y0 + random.choice([-1, 0, 0, 1])), fill=random.randint(8, 26), width=1)
    f = np.asarray(fibers.filter(ImageFilter.GaussianBlur(0.45)), dtype=np.float32) / 255
    c *= (1 - f * 0.42)[..., None]
    rgba = np.dstack([np.uint8(np.clip(c, 0, 1) * 255), np.full((h, w), 255, dtype=np.uint8)])
    img = Image.fromarray(rgba, "RGBA")

    # Deckled alpha mask: rounded rectangle + waviness from smooth noise.
    margin = 8
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).rounded_rectangle((margin, margin, w - margin - 1, h - margin - 1), radius=26, fill=255)
    m = np.asarray(mask.filter(ImageFilter.GaussianBlur(5)), dtype=np.float32) / 255
    wav = (noise_field(w, h, 82, seed + 3) - 0.5) * 0.42 + (noise_field(w, h, 29, seed + 4) - 0.5) * 0.25
    alpha = np.clip((m + wav - 0.45) * 18, 0, 1)
    # Always keep the interior opaque.
    alpha = np.maximum(alpha, np.where((xx > 40) & (xx < w - 40) & (yy > 40) & (yy < h - 40), 1, 0))
    arr = np.array(img)
    arr[..., 3] = np.uint8(alpha * 255)
    return Image.fromarray(arr, "RGBA")


def draw_pine_ink(d: ImageDraw.ImageDraw, x: float, y: float, h: float, color, width: int = 2, s: float = 1.0):
    """A tiny hand-inked conifer used as map dressing."""
    d.line((x, y, x, y - h * 0.22), fill=color, width=max(1, width))
    for tier in range(3):
        ty = y - h * (0.19 + tier * 0.23)
        half = h * (0.13 + tier * 0.06)
        d.polygon([(x, ty - h * 0.30), (x - half, ty), (x - half * 0.35, ty + h * 0.03),
                   (x - half * 0.75, ty + h * 0.10), (x + half * 0.75, ty + h * 0.10),
                   (x + half * 0.35, ty + h * 0.03), (x + half, ty)], fill=color)


def draw_compass(d: ImageDraw.ImageDraw, cx: float, cy: float, r: float, ink: tuple[int, ...], gold: tuple[int, ...]):
    for k in range(32):
        a = k * math.tau / 32
        inner = r * (0.84 if k % 4 else 0.79)
        d.line((cx + math.cos(a) * inner, cy + math.sin(a) * inner,
                cx + math.cos(a) * r * 0.95, cy + math.sin(a) * r * 0.95), fill=(*ink[:3], 145), width=2)
    d.ellipse((cx - r, cy - r, cx + r, cy + r), outline=(*ink[:3], 190), width=3)
    d.ellipse((cx - r * 0.72, cy - r * 0.72, cx + r * 0.72, cy + r * 0.72), outline=(*ink[:3], 150), width=2)
    for i in range(8):
        a = i * math.tau / 8 - math.pi / 2
        length = r * (0.92 if i % 2 == 0 else 0.60)
        half = r * (0.16 if i % 2 == 0 else 0.11)
        tip = (cx + math.cos(a) * length, cy + math.sin(a) * length)
        l = (cx + math.cos(a - math.pi / 2) * half, cy + math.sin(a - math.pi / 2) * half)
        rr = (cx + math.cos(a + math.pi / 2) * half, cy + math.sin(a + math.pi / 2) * half)
        c = (*gold[:3], 225) if i % 2 == 0 else (*ink[:3], 200)
        d.polygon([tip, l, (cx, cy), rr], fill=c)
        d.line((tip, l, rr, tip), fill=(*ink[:3], 220), width=2)
    d.ellipse((cx - 7, cy - 7, cx + 7, cy + 7), fill=(*gold[:3], 240), outline=(*ink[:3], 230), width=2)


def make_trial_map(atlas=None) -> None:
    W, H, S = 1680, 820, 2
    w, h = W * S, H * S
    # Reuse the actual folio stock. Illustrations are printed into the paper
    # rather than pasted on top as hard-edged symbols.
    paper = Image.open(UI / "paper.webp").convert("RGBA").crop((36,36,964,736))
    paper = paper.resize((w, h), Image.Resampling.LANCZOS)
    def wash(art, cx, cy, aw, ah, opacity):
        pic = Image.open(art).convert("RGB").resize((aw*S, ah*S), Image.Resampling.LANCZOS)
        value = ImageOps.autocontrast(ImageOps.grayscale(pic), cutoff=2)
        ink = ImageOps.colorize(value, "#573421", "#ffedbe")
        tinted = Image.blend(ink, pic, 0.33).convert("RGBA")
        yy, xx = np.ogrid[-1:1:complex(ah*S), -1:1:complex(aw*S)]
        mask = np.clip((1 - xx**2 - yy**2)*2.05, 0, 1)
        mask *= np.clip(1.30 - np.array(value)/255, 0, 1)
        tinted.putalpha(Image.fromarray(np.uint8(mask * (255*opacity))))
        paper.alpha_composite(tinted, ((cx-aw//2)*S, (cy-ah//2)*S))
    if atlas:
        wash(atlas, 830, 404, 1690, 746, 0.58)
    wash(BACKGROUNDS / 'map.webp', 238, 320, 470, 441, 0.59)
    wash(BACKGROUNDS / 'castle.webp', 1152, 583, 826, 302, 0.48)
    ink = (76, 42, 24, 190)
    faint = (97, 60, 33, 93)
    gold = (170, 119, 53, 210)
    teal = (30, 82, 74, 205)
    wine = (121, 42, 34, 205)
    layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)

    def P(x: float, y: float) -> tuple[float, float]:
        return (x * S, y * S)

    # Double border and corner flourishes.
    for inset, width, col in [(24, 3, (*ink[:3], 150)), (34, 1, (*ink[:3], 105)), (40, 1, (*gold[:3], 110))]:
        d.rounded_rectangle((inset * S, inset * S, (W - inset) * S, (H - inset) * S), radius=(20 if inset == 24 else 15) * S,
                            outline=col, width=max(1, width * S // 2))
    for cx, cy, sx, sy in [(24, 24, 1, 1), (W - 24, 24, -1, 1), (24, H - 24, 1, -1), (W - 24, H - 24, -1, -1)]:
        # curled ink flourish
        curl = bezier([(cx + sx * 8, cy + sy * 55), (cx + sx * 15, cy + sy * 20), (cx + sx * 52, cy + sy * 8),
                       (cx + sx * 90, cy + sy * 20)], 30)
        d.line([(x * S, y * S) for x, y in curl], fill=(*ink[:3], 170), width=3 * S // 2 + 1)
        curl2 = bezier([(cx + sx * 9, cy + sy * 37), (cx + sx * 25, cy + sy * 15), (cx + sx * 35, cy + sy * 30),
                        (cx + sx * 16, cy + sy * 39)], 24)
        d.line([(x * S, y * S) for x, y in curl2], fill=(*gold[:3], 200), width=2 * S // 2 + 1)
        d.ellipse((P(cx + sx * 30 - 3, cy + sy * 25 - 3) + P(cx + sx * 30 + 3, cy + sy * 25 + 3)), fill=(*gold[:3], 220))
    # border ornaments at the middle of the top and bottom edges
    for by in (24, H - 24):
        for dx in (-30, 0, 30):
            if dx == 0:
                pts = [P(W / 2, by - 6), P(W / 2 + 9, by), P(W / 2, by + 6), P(W / 2 - 9, by)]
                d.polygon(pts, fill=(*gold[:3], 225), outline=(*ink[:3], 210))
            else:
                d.line((P(W / 2 + dx - 12, by), P(W / 2 + dx + 12, by)), fill=(*ink[:3], 160), width=3)

    # Keep the central illustration unlabelled; interactive seals sit on the route.
    # A dotted trail through the five nodes, with a broad warm halo underneath.
    trail = catmull_rom(NODE_LOCAL, 34)
    # extend a little in front of the first node and beyond the last one
    trail = [(trail[0][0] - 110, trail[0][1] + 44), (trail[0][0] - 55, trail[0][1] + 20)] + trail
    trail = trail + [(trail[-1][0] + 76, trail[-1][1] - 18), (trail[-1][0] + 126, trail[-1][1] - 54)]
    scaled_trail = [(x * S, y * S) for x, y in trail]
    d.line(scaled_trail, fill=(255, 235, 188, 135), width=19 * S, joint="curve")
    d.line(scaled_trail, fill=(88, 55, 31, 155), width=11 * S, joint="curve")
    d.line(scaled_trail, fill=(232, 199, 135, 235), width=5 * S, joint="curve")
    # dark stepping dots and a warm pocket at every bend
    for x, y, angle in resample_polyline(trail, 42):
        dx, dy = math.cos(angle) * 12, math.sin(angle) * 12
        d.line((P(x - dx, y - dy), P(x + dx, y + dy)), fill=(79, 45, 25, 185), width=3 * S)
    for i in range(len(NODE_LOCAL) - 1):
        a, b = NODE_LOCAL[i], NODE_LOCAL[i + 1]
        mx, my = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
        # little diamond mark midway between trials
        for ox, oy in [(0, 0)]:
            cx, cy = mx + ox, my + oy
            d.polygon([P(cx, cy - 9), P(cx + 9, cy), P(cx, cy + 9), P(cx - 9, cy)], fill=(*gold[:3], 235), outline=(*ink[:3], 220))
    # start marker and final starburst
    sx, sy = trail[0]
    d.ellipse((P(sx - 10, sy - 10) + P(sx + 10, sy + 10)), fill=(*teal[:3], 225), outline=(*ink[:3], 180), width=3)
    ex, ey = trail[-1]
    for k in range(8):
        ang = k * math.tau / 8
        d.line((P(ex + math.cos(ang) * 8, ey + math.sin(ang) * 8), P(ex + math.cos(ang) * 20, ey + math.sin(ang) * 20)),
               fill=(*gold[:3], 225), width=3 * S)
    d.ellipse((P(ex - 5, ey - 5) + P(ex + 5, ey + 5)), fill=(*gold[:3], 240), outline=(*ink[:3], 180), width=2 * S)

    draw_compass(d, 1490 * S, 227 * S, 88 * S, ink, gold)

    layer = layer.resize((W, H), Image.Resampling.LANCZOS)
    out = composite(paper.resize((W, H), Image.Resampling.LANCZOS), layer)

    # Add a soft drop shadow and the warm ridge of a rolled sheet.
    out_arr = np.array(out)
    shadow = Image.new("RGBA", (W + 40, H + 40), (0, 0, 0, 0))
    shadow_alpha = out_arr[..., 3]
    sa = Image.fromarray(shadow_alpha, "L").filter(ImageFilter.GaussianBlur(12))
    shadow_layer = Image.new("RGBA", (W + 40, H + 40), (3, 8, 7, 0))
    sa_full = Image.new("L", (W + 40, H + 40), 0)
    sa_full.paste(sa, (14, 19))
    shadow_layer.putalpha(sa_full.point(lambda p: int(p * 0.62)))
    shadow_layer.alpha_composite(out, (14, 19))
    finish(shadow_layer, UI / "trial_map.webp", lossless=False, quality=93)

    # Painted miniatures cut from the existing illustrations, independent of progress.
    for index, name in enumerate(("C04", "C06", "M03", "S01", "S14"), 1):
        a = Image.open(ROOT / "assets/cards" / f"{name}.webp").convert("RGB")
        k = a.width
        a = a.crop((.12*k,.14*k,.88*k,.90*k)).resize((480,480),Image.Resampling.LANCZOS)
        ring = Image.new("L",a.size,0)
        ImageDraw.Draw(ring).ellipse((1,1,478,478),fill=255)
        a.putalpha(ring)
        finish(a.resize((208,208),Image.Resampling.LANCZOS), UI/f"trial_inset_{index}.webp",False,93)


# ---------------------------------------------------------------------------
# Wax-seal node medallions
# ---------------------------------------------------------------------------

def scalloped_points(cx: float, cy: float, r: float, lobes: int = 14, amplitude: float = 2.8, phase: float = 0.0,
                     steps: int = 240) -> list[tuple[float, float]]:
    pts = []
    for i in range(steps):
        a = i * math.tau / steps
        rr = r + amplitude * math.sin(lobes * a + phase) + 0.6 * math.sin(3 * a + phase)
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    return pts


def radial_circle(center: tuple[float, float], rx: float, ry: float | None = None):
    return (center[0] - rx, center[1] - (rx if ry is None else ry), center[0] + rx, center[1] + (rx if ry is None else ry))


def make_node(kind: str) -> None:
    size, S = 192, 4
    n = size * S
    layer = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    cx = cy = n / 2
    rr = 57 * S
    palettes = {
        "available": {"wax": "#872921", "wax_dark": "#521410", "wax_light": "#bd4630", "gold": "#f0cb7a", "gold_dark": "#9b6a2c", "glow": "#f8cf72"},
        "cleared": {"wax": "#1d5149", "wax_dark": "#0c2d29", "wax_light": "#337b6e", "gold": "#e6cb88", "gold_dark": "#8c6933", "glow": "#81d9c0"},
        "locked": {"wax": "#544e47", "wax_dark": "#292622", "wax_light": "#777066", "gold": "#a69a83", "gold_dark": "#635a4c", "glow": "#9ba1a0"},
    }
    pal = palettes[kind]
    # Soft coloured halo, only for the two live states.
    if kind != "locked":
        glow = Image.new("RGBA", (n, n), (0, 0, 0, 0))
        gd = ImageDraw.Draw(glow)
        gc = rgb(pal["glow"])
        gd.ellipse(radial_circle((cx, cy), rr * 1.42), fill=(*gc, 75 if kind == "available" else 46))
        glow = glow.filter(ImageFilter.GaussianBlur(12 * S))
        layer = composite(glow, layer)
        d = ImageDraw.Draw(layer)
    # Drop shadow
    shadow = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).ellipse(radial_circle((cx + 2 * S, cy + 6 * S), rr * 1.13), fill=(3, 5, 5, 120))
    shadow = shadow.filter(ImageFilter.GaussianBlur(5 * S))
    layer = composite(shadow, layer)

    wax = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    wd = ImageDraw.Draw(wax)
    outer = scalloped_points(cx, cy, rr + 12 * S, 16, 2.7 * S, 0.2)
    wd.polygon(outer, fill=(*rgb(pal["wax_dark"]), 255))
    wd.polygon(scalloped_points(cx - 1.5 * S, cy - 2 * S, rr + 8 * S, 16, 2.4 * S, 0.2), fill=(*rgb(pal["wax"]), 255))
    # wax sheen: lighter scalloped crescent toward the upper-left
    sheen = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sheen)
    sd.ellipse(radial_circle((cx - 19 * S, cy - 22 * S), rr * 0.96), fill=(*rgb(pal["wax_light"]), 160))
    sheen_mask = Image.new("L", (n, n), 0)
    ImageDraw.Draw(sheen_mask).polygon(scalloped_points(cx, cy, rr + 6 * S, 16, 2.3 * S, 0.2), fill=255)
    sheen.putalpha(ImageChops.multiply(sheen.getchannel("A"), sheen_mask))
    wax = composite(wax, sheen.filter(ImageFilter.GaussianBlur(4 * S)))
    layer = composite(layer, wax)
    d = ImageDraw.Draw(layer)
    # Gold rings and bead ornaments.
    d.ellipse(radial_circle((cx, cy), 66 * S), outline=(*rgb(pal["gold_dark"]), 255), width=7 * S)
    d.ellipse(radial_circle((cx, cy), 66 * S), outline=(*rgb(pal["gold"]), 255), width=4 * S)
    d.ellipse(radial_circle((cx, cy), 56 * S), outline=(*rgb(pal["gold_dark"]), 230), width=3 * S)
    d.ellipse(radial_circle((cx, cy), 52 * S), fill=(*rgb(pal["wax_dark"]), 135))
    for i in range(16):
        a = i * math.tau / 16 + math.pi / 16
        px, py = cx + math.cos(a) * 61 * S, cy + math.sin(a) * 61 * S
        if i % 2 == 0:
            d.ellipse(radial_circle((px, py), 2.3 * S), fill=(*rgb(pal["gold"]), 255))
        else:
            d.ellipse(radial_circle((px, py), 1.6 * S), fill=(*rgb(pal["gold_dark"]), 255))

    gold = rgb(pal["gold"])
    gold_dark = rgb(pal["gold_dark"])
    if kind == "available":
        # four-point wish star + tiny companion
        def star(sx: float, sy: float, r1: float, r2: float, fill):
            pts = []
            for k in range(8):
                a = -math.pi / 2 + k * math.tau / 8
                rad = r1 if k % 2 == 0 else r2
                pts.append((sx + math.cos(a) * rad, sy + math.sin(a) * rad))
            d.polygon(pts, fill=fill)
        # shadow pass, main pass
        star(cx + 2 * S, cy + 3 * S, 26 * S, 7 * S, (*gold_dark, 255))
        star(cx, cy, 25 * S, 6.5 * S, (*gold, 255))
        star(cx + 22 * S, cy - 21 * S, 10 * S, 2.8 * S, (*gold, 245))
        star(cx - 24 * S, cy + 18 * S, 7 * S, 2 * S, (*gold, 235))
        d.ellipse(radial_circle((cx, cy), 3.6 * S), fill=(*rgb("#fff4c6"), 255))
        # a small sparkle line flanking each side
        for side in (-1, 1):
            d.arc((cx + side * 35 * S - 12 * S, cy - 30 * S, cx + side * 35 * S + 12 * S, cy + 30 * S),
                  100 if side > 0 else 260, 260 if side > 0 else 100, fill=(*gold_dark, 175), width=3 * S)
    elif kind == "cleared":
        # bold success tick with a leafy flourish
        check = [(cx - 27 * S, cy + 1 * S), (cx - 7 * S, cy + 22 * S), (cx + 31 * S, cy - 22 * S)]
        d.line(check, fill=(*gold_dark, 255), width=14 * S, joint="curve")
        d.line(check, fill=(*gold, 255), width=9 * S, joint="curve")
        d.line([(x - 1 * S, y - 2 * S) for x, y in check], fill=(*rgb("#fff2c9"), 210), width=3 * S, joint="curve")
        for side in (-1, 1):
            for j in range(3):
                ang = (-0.55 - j * 0.46) if side > 0 else (math.pi + 0.55 + j * 0.46)
                bx, by = cx + math.cos(ang) * 43 * S, cy + 30 * S + math.sin(ang) * 16 * S
                leaf = [(bx, by), (bx + math.cos(ang + 0.5) * 12 * S, by + math.sin(ang + 0.5) * 8 * S),
                        (bx + math.cos(ang) * 18 * S, by + math.sin(ang) * 8 * S),
                        (bx + math.cos(ang - 0.5) * 8 * S, by + math.sin(ang - 0.5) * 6 * S)]
                d.polygon(leaf, fill=(*gold, 215))
    else:
        # Padlock silhouette.
        body = (cx - 23 * S, cy - 4 * S, cx + 23 * S, cy + 30 * S)
        d.rounded_rectangle(body, radius=6 * S, fill=(*gold_dark, 255))
        d.rounded_rectangle((body[0] + 3 * S, body[1] + 2 * S, body[2] - 2 * S, body[3] - 3 * S), radius=5 * S, fill=(*gold, 220))
        d.arc((cx - 17 * S, cy - 31 * S, cx + 17 * S, cy + 8 * S), 180, 360, fill=(*gold, 240), width=8 * S)
        d.line((cx - 17 * S, cy - 12 * S, cx - 17 * S, cy - 2 * S), fill=(*gold, 240), width=8 * S)
        d.line((cx + 17 * S, cy - 12 * S, cx + 17 * S, cy - 2 * S), fill=(*gold, 240), width=8 * S)
        d.ellipse(radial_circle((cx, cy + 10 * S), 5 * S), fill=(*rgb(pal["wax_dark"]), 240))
        d.polygon([(cx - 3 * S, cy + 12 * S), (cx + 3 * S, cy + 12 * S), (cx + 4.5 * S, cy + 22 * S), (cx - 4.5 * S, cy + 22 * S)],
                  fill=(*rgb(pal["wax_dark"]), 240))
    out = layer.resize((size, size), Image.Resampling.LANCZOS)
    finish(out, UI / f"trial_node_{kind}.webp", lossless=True)


# ---------------------------------------------------------------------------
# House badge and menu entry icon
# ---------------------------------------------------------------------------

def make_house_badge(house_id: str, color: str) -> None:
    size, S = 160, 3
    n = size * S
    cx = cy = n / 2
    layer = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    c = rgb(color)
    shadow = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).ellipse(radial_circle((cx + 2 * S, cy + 4 * S), 64 * S), fill=(5, 4, 4, 140))
    layer = composite(shadow.filter(ImageFilter.GaussianBlur(4 * S)), layer)
    d = ImageDraw.Draw(layer)
    d.polygon(scalloped_points(cx, cy, 64 * S, 14, 2.2 * S), fill=(*tuple(int(v * 0.55) for v in c), 255))
    d.polygon(scalloped_points(cx - 1 * S, cy - 2 * S, 60 * S, 14, 2.0 * S), fill=(*c, 255))
    d.ellipse(radial_circle((cx, cy), 60 * S), outline=(*rgb("#b88a48"), 255), width=5 * S)
    d.ellipse(radial_circle((cx, cy), 54 * S), outline=(*rgb("#f2d390"), 255), width=2 * S)
    # inner darker medallion and four studs
    d.ellipse(radial_circle((cx, cy + 2 * S), 43 * S), fill=(*tuple(int(v * 0.6) for v in c), 150))
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        px, py = cx + math.cos(a) * 50 * S, cy + math.sin(a) * 50 * S
        d.polygon([(px, py - 4 * S), (px + 4 * S, py), (px, py + 4 * S), (px - 4 * S, py)], fill=(*rgb("#f3d596"), 240))
    # top crown / tiny jewel
    d.polygon([(cx - 12 * S, cy - 64 * S), (cx - 6 * S, cy - 75 * S), (cx, cy - 67 * S), (cx + 6 * S, cy - 75 * S),
               (cx + 12 * S, cy - 64 * S)], fill=(*rgb("#e1b964"), 255), outline=(*rgb("#7d5729"), 255))
    out = layer.resize((size, size), Image.Resampling.LANCZOS)
    finish(out, UI / f"trial_house_{house_id}.webp", lossless=True)


def make_entry_icon() -> None:
    W, S = 512, 2
    n = W * S
    canvas = Image.new("RGBA", (n, n), (0, 0, 0, 0))

    # Map sheet, drawn on its own layer so it can sit at a jaunty angle.
    mw, mh = 390, 272
    ms = 2
    sheet = make_parchment(mw * ms, mh * ms, 233)
    sheet = sheet.resize((mw, mh), Image.Resampling.LANCZOS)
    md = ImageDraw.Draw(sheet)
    # inner border
    md.rounded_rectangle((15, 15, mw - 15, mh - 15), radius=12, outline=(98, 62, 34, 155), width=2)
    # tiny map contents: ridge, lake, forest and dotted route
    ridge = [(45, 178), (79, 139), (111, 157), (151, 116), (193, 153), (236, 125), (279, 158), (318, 128), (352, 164)]
    md.line(ridge, fill=(83, 51, 30, 190), width=3)
    for i in range(1, len(ridge) - 1, 2):
        md.line((ridge[i][0] - 12, ridge[i][1] + 15, ridge[i][0], ridge[i][1], ridge[i][0] + 10, ridge[i][1] + 13),
                fill=(93, 58, 32, 130), width=2)
    md.ellipse((273, 171, 345, 206), fill=(69, 118, 112, 115), outline=(66, 77, 56, 180), width=2)
    md.line((281, 188, 307, 181, 329, 190), fill=(226, 214, 175, 130), width=2)
    for tx, ty, th in [(58, 226, 35), (86, 232, 43), (39, 232, 28), (326, 122, 30), (299, 103, 24)]:
        draw_pine_ink(md, tx, ty, th, (50, 85, 75, 200), 2)
    route = catmull_rom([(42, 225), (108, 200), (158, 221), (224, 181), (278, 202), (322, 156)], 20)
    md.line(route, fill=(114, 66, 30, 185), width=7, joint="curve")
    md.line(route, fill=(238, 203, 132, 250), width=3, joint="curve")
    for x, y, _ in resample_polyline(route, 31):
        md.ellipse((x - 3, y - 3, x + 3, y + 3), fill=(91, 48, 28, 240))
    # compass
    ccx, ccy, cr = 329, 67, 26
    md.ellipse((ccx - cr, ccy - cr, ccx + cr, ccy + cr), outline=(90, 54, 30, 210), width=2)
    for k in range(4):
        a = k * math.pi / 2 - math.pi / 2
        tip = (ccx + math.cos(a) * 21, ccy + math.sin(a) * 21)
        l = (ccx + math.cos(a - math.pi / 2) * 6, ccy + math.sin(a - math.pi / 2) * 6)
        r = (ccx + math.cos(a + math.pi / 2) * 6, ccy + math.sin(a + math.pi / 2) * 6)
        md.polygon([tip, l, (ccx, ccy), r], fill=(144, 92, 39, 235))
    md.ellipse((ccx - 4, ccy - 4, ccx + 4, ccy + 4), fill=(241, 208, 140, 255))
    # star marked destination
    md.ellipse((316, 150, 332, 166), fill=(140, 42, 32, 235), outline=(78, 40, 22, 235), width=2)
    md.line((324, 138, 324, 178), fill=(145, 88, 38, 230), width=2)
    md.line((304, 158, 344, 158), fill=(145, 88, 38, 230), width=2)
    rotated = sheet.rotate(7, resample=Image.Resampling.BICUBIC, expand=True)
    # soft shadow beneath the sheet
    shadow = Image.new("RGBA", rotated.size, (0, 0, 0, 0))
    shadow.putalpha(rotated.getchannel("A").filter(ImageFilter.GaussianBlur(9)))
    shadow = Image.composite(Image.new("RGBA", rotated.size, (4, 10, 8, 160)), Image.new("RGBA", rotated.size, (0, 0, 0, 0)),
                             shadow.getchannel("A"))
    mx = (n - rotated.width) // 2 - 14
    my = 54 * S
    canvas.alpha_composite(shadow, (mx + 10 * S, my + 16 * S))
    canvas.alpha_composite(rotated, (mx, my))
    d = ImageDraw.Draw(canvas)

    # Forbidden Forest silhouette rising in front, clipped by a subtle golden rim.
    def icon_pine(x: float, base: float, h: float, color, rim=None) -> None:
        trunk_w = h * 0.036
        d.rectangle((x - trunk_w, base - h * 0.20, x + trunk_w, base + 12), fill=(*color, 255))
        tiers = 6
        for tier in range(tiers):
            ty = base - h + h * 0.18 * tier
            top = ty
            bottom = ty + h * (0.27 + tier * 0.025)
            halfw = h * (0.12 + tier * 0.052)
            pts = [(x, top), (x + halfw * 0.36, ty + (bottom - top) * 0.32), (x + halfw * 0.18, ty + (bottom - top) * 0.38),
                   (x + halfw * 0.68, ty + (bottom - top) * 0.68), (x + halfw * 0.46, ty + (bottom - top) * 0.70),
                   (x + halfw, bottom), (x + halfw * 0.42, bottom - 2), (x + halfw * 0.32, bottom + 5),
                   (x, bottom - 3), (x - halfw * 0.38, bottom + 6), (x - halfw * 0.5, bottom - 2), (x - halfw, bottom),
                   (x - halfw * 0.46, ty + (bottom - top) * 0.70), (x - halfw * 0.68, ty + (bottom - top) * 0.68),
                   (x - halfw * 0.18, ty + (bottom - top) * 0.38), (x - halfw * 0.36, ty + (bottom - top) * 0.32)]
            d.polygon(pts, fill=(*color, 255))
            if rim is not None:
                rim_line = [pts[0], pts[1], pts[2], pts[3], pts[4], pts[5]]
                d.line(rim_line, fill=(*rim, 190), width=max(2, S * 2), joint="curve")
        # a few hanging needles for a hand-cut silhouette
        for k in range(3):
            yy = base - h * (0.15 + k * 0.17)
            x1 = x + h * (0.11 + k * 0.025)
            d.line((x1, yy, x1 + h * 0.045, yy + h * 0.025), fill=(*color, 255), width=3 * S)
    icy = (8, 25, 22)
    rim = (143, 128, 73)
    icon_pine(420 * S, 490 * S, 330 * S, icy, rim)
    icon_pine(350 * S, 497 * S, 252 * S, icy, rim)
    icon_pine(468 * S, 500 * S, 230 * S, icy, rim)
    icon_pine(300 * S, 502 * S, 165 * S, (8, 29, 24), None)
    # ground tufts along the bottom of the silhouette
    for k in range(11):
        gx = (278 + k * 19) * S
        gh = (12 + (k * 7) % 18) * S
        d.polygon([(gx - 11 * S, 504 * S), (gx + 2 * S, 504 * S - gh), (gx + 4 * S, 504 * S), (gx + 10 * S, 504 * S - gh * 0.55),
                   (gx + 15 * S, 504 * S)], fill=(8, 25, 22, 255))
    # A tiny golden lantern on a crooked staff in the trees.
    sx, sy = 378 * S, 380 * S
    d.line((sx, sy, sx - 4 * S, 486 * S), fill=(12, 30, 26, 255), width=5 * S)
    d.line((sx, sy + 4 * S, sx + 25 * S, sy - 3 * S), fill=(12, 30, 26, 255), width=5 * S)
    lx, ly = sx + 26 * S, sy + 6 * S
    halo = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    ImageDraw.Draw(halo).ellipse(radial_circle((lx, ly + 8 * S), 32 * S), fill=(248, 190, 84, 135))
    canvas = composite(halo.filter(ImageFilter.GaussianBlur(13 * S)), canvas)
    d = ImageDraw.Draw(canvas)
    d.line((lx, sy - 3 * S, lx, ly - 8 * S), fill=(215, 173, 94, 255), width=3 * S)
    d.rounded_rectangle((lx - 8 * S, ly - 7 * S, lx + 8 * S, ly + 21 * S), radius=4 * S, fill=(247, 195, 91, 255),
                        outline=(110, 65, 27, 255), width=3 * S)
    d.line((lx - 7 * S, ly + 7 * S, lx + 7 * S, ly + 7 * S), fill=(131, 77, 31, 255), width=2 * S)
    d.ellipse((lx - 4 * S, ly, lx + 4 * S, ly + 9 * S), fill=(255, 243, 186, 255))
    # Three drifting firefly sparks tie the parchment and the forest together.
    for fx, fy, rr in [(298, 340, 4), (404, 305, 3), (332, 403, 3), (453, 362, 2)]:
        d.ellipse((fx * S - rr * S * 2.2, fy * S - rr * S * 2.2, fx * S + rr * S * 2.2, fy * S + rr * S * 2.2),
                  fill=(250, 205, 112, 65))
        d.ellipse((fx * S - rr * S, fy * S - rr * S, fx * S + rr * S, fy * S + rr * S), fill=(255, 235, 166, 255))
    out = canvas.resize((256, 256), Image.Resampling.LANCZOS)
    finish(out, UI / "trial_entry.webp", lossless=True)


# ---------------------------------------------------------------------------
# Environment illustrations
# ---------------------------------------------------------------------------

def pine(draw: ImageDraw.ImageDraw, x: float, base: float, height: float, color: tuple[int, ...], seed: int = 0,
         width_factor: float = 0.32) -> None:
    """Layered conifer silhouette in final-pixel coordinates."""
    rng = random.Random(seed)
    trunk_w = height * 0.038
    draw.rectangle((x - trunk_w, base - height * 0.22, x + trunk_w, base), fill=color)
    tiers = 6
    for tier in range(tiers):
        ty = base - height + height * 0.155 * tier
        bottom = ty + height * (0.27 + tier * 0.032)
        half = height * width_factor * (0.22 + tier * 0.135)
        pts = [(x + rng.uniform(-1.5, 1.5), ty),
               (x + half * 0.40, ty + (bottom - ty) * 0.32), (x + half * 0.18, ty + (bottom - ty) * 0.36),
               (x + half * 0.80, bottom - (bottom - ty) * 0.20), (x + half * 0.53, bottom - (bottom - ty) * 0.14),
               (x + half * (1.0 + rng.uniform(-.12, .09)), bottom - rng.uniform(0, 4)),
               (x + half * 0.36, bottom + 1), (x + half * 0.27, bottom + 7 + rng.uniform(0, 5)),
               (x - half * 0.43, bottom + 3), (x - half * 0.55, bottom + 7),
               (x - half * (1.0 + rng.uniform(-.11, .10)), bottom - rng.uniform(0, 4)),
               (x - half * 0.52, bottom - (bottom - ty) * 0.15), (x - half * 0.78, bottom - (bottom - ty) * 0.20),
               (x - half * 0.18, ty + (bottom - ty) * 0.36), (x - half * 0.40, ty + (bottom - ty) * 0.32)]
        draw.polygon(pts, fill=color)


def forest_band(base: Image.Image, s: int, colors: list[tuple[int, tuple[int, int, int]]], base_y: float,
                height_range: tuple[float, float], x_margin: int = 20, density: int = 15, gap_center: float = 0.0,
                seed: int = 0) -> Image.Image:
    """Composite one depth band of trees. Coordinates are in final pixels * s."""
    W, H = base.size
    fw, fh = W // s, H // s
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    rng = random.Random(seed)
    for count, color in colors:
        for i in range(count):
            fx = (i + 0.5 + rng.uniform(-0.38, 0.38)) / count
            if gap_center > 0 and abs(fx - 0.5) < gap_center * (0.55 + 0.25 * rng.random()):
                fx = 0.5 + math.copysign(gap_center * (0.75 + 0.5 * rng.random()), fx - 0.5)
            x = fx * fw
            h = rng.uniform(*height_range) * fh
            by = base_y * fh + rng.uniform(-.026, .06) * fh
            pine(d, x * s, by * s, h * s, color, seed=seed * 1000 + i, width_factor=rng.uniform(.25, .34))
        # a few dark bushes at the feet
    # soften a little so the layers feel atmospheric
    layer = layer.filter(ImageFilter.GaussianBlur(0.5 * s))
    return composite(base, layer)


def make_forest_scene() -> None:
    W, H, S = 960, 600, 2
    w, h = W * S, H * S
    arr = gradient(w, h, [(0, "#041313"), (0.4, "#0d302b"), (0.62, "#2c4c39"), (0.76, "#5c5736"), (1, "#071713")])
    add_light(arr, 0.53 * w, 0.55 * h, 0.45 * w, 0.28 * h, "#e2b26c", 0.42, 1.8)
    add_light(arr, 0.5 * w, 0.2 * h, 0.32 * w, 0.3 * h, "#67b7a2", 0.10, 2.0)
    base = to_image(arr)
    # distant misty ridge
    ridge = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    rd = ImageDraw.Draw(ridge)
    pts = [(0, int(.67 * h))]
    for x in range(0, w + 20, 20):
        y = .65 * h + math.sin(x / 170) * .022 * h + math.sin(x / 67) * .011 * h
        pts.append((x, y))
    pts += [(w, h), (0, h)]
    rd.polygon(pts, fill=(20, 51, 46, 180))
    base = composite(base, ridge.filter(ImageFilter.GaussianBlur(4 * S)))
    # far trees
    far_layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    fd = ImageDraw.Draw(far_layer)
    rng = random.Random(92)
    for i in range(34):
        x = rng.uniform(0, W)
        height = rng.uniform(.19, .32)
        pine(fd, x * S, (.705 + rng.uniform(-.015, .02)) * h, height * h, (17, 52, 47, 223), seed=100 + i, width_factor=.25)
    base = composite(base, far_layer.filter(ImageFilter.GaussianBlur(1.5 * S)))
    # luminous valley path
    path_layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    pd = ImageDraw.Draw(path_layer)
    trail = bezier([(0.67 * w, 1.0 * h), (0.64 * w, 0.79 * h), (0.47 * w, 0.67 * h), (0.535 * w, 0.57 * h)], 32)
    pd.line(trail, fill=(232, 211, 153, 80), width=27 * S, joint="curve")
    pd.line(trail, fill=(238, 225, 178, 105), width=12 * S, joint="curve")
    base = composite(base, path_layer.filter(ImageFilter.GaussianBlur(8 * S)))
    # mist bands
    mist = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    md = ImageDraw.Draw(mist)
    for cy, rx, ry, alpha in [(.60, .32, .035, 80), (.68, .45, .045, 75), (.775, .50, .05, 55), (.48, .3, .025, 35)]:
        md.ellipse((.52 * w - rx * w, cy * h - ry * h, .52 * w + rx * w, cy * h + ry * w * W / H), fill=(157, 190, 155, alpha))
    base = composite(base, mist.filter(ImageFilter.GaussianBlur(24 * S)))

    # mid and foreground trees, leaving a gap over the path
    base = forest_band(base, S, [(7, (13, 43, 38))], .81, (.41, .66), density=11, gap_center=.22, seed=6)
    base = forest_band(base, S, [(10, (7, 26, 24))], .94, (.63, .97), density=12, gap_center=.20, seed=7)
    # low foreground foliage in the corners
    fg = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    fd = ImageDraw.Draw(fg)
    rng = random.Random(82)
    for side in (-1, 1):
        for i in range(14):
            bx = (W / 2 + side * (W / 2 - rng.uniform(0, 95) + i * 2)) * S
            by = (H + 12) * S
            bh = rng.uniform(28, 78) * S
            bw = rng.uniform(20, 50) * S
            fd.polygon([(bx - bw, by), (bx + rng.uniform(-15, 10) * S, by - bh), (bx + bw * .3, by - bh * .55),
                        (bx + bw, by)], fill=(4, 18, 16, 255))
    base = composite(base, fg)
    # lantern on a crooked pole to the left of the path
    gl = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(gl).ellipse(radial_circle((.31 * w, .54 * h), .045 * w, .055 * h), fill=(255, 186, 83, 120))
    ImageDraw.Draw(gl).ellipse(radial_circle((.31 * w, .54 * h), .015 * w, .02 * h), fill=(255, 225, 151, 220))
    base = composite(base, gl.filter(ImageFilter.GaussianBlur(13 * S)))
    d = ImageDraw.Draw(base)
    d.line((.292 * w, .70 * h, .295 * w, .48 * h, .330 * w, .475 * h), fill=(9, 23, 20, 255), width=3 * S)
    d.line((.315 * w, .478 * h, .315 * w, .505 * h), fill=(40, 37, 23, 255), width=2 * S)
    d.rounded_rectangle((.307 * w, .505 * h, .324 * w, .557 * h), radius=3 * S, fill=(243, 178, 73, 255), outline=(62, 39, 20, 255), width=2 * S)
    d.rectangle((.309 * w, .514 * h, .322 * w, .547 * h), fill=(255, 229, 150, 225))
    # fireflies
    flies = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    fd = ImageDraw.Draw(flies)
    rng = random.Random(55)
    for _ in range(42):
        fx, fy = rng.uniform(.1, .9) * w, rng.uniform(.36, .84) * h
        r = rng.uniform(1.2, 2.8) * S
        fd.ellipse(radial_circle((fx, fy), r * 3.2), fill=(255, 213, 119, 48))
        fd.ellipse(radial_circle((fx, fy), r), fill=(255, 235, 169, 240))
    base = composite(base, flies.filter(ImageFilter.GaussianBlur(.7 * S)))

    arr = np.asarray(base.convert("RGB"), dtype=np.float32) / 255.0
    vignette(arr, 0.74, 0.96)
    grain(arr, 0.016, 301)
    finish(to_image(arr).convert("RGB").resize((W, H), Image.Resampling.LANCZOS), UI / "trial_env_1.webp", lossless=False, quality=92)


def make_moon_scene() -> None:
    W, H, S = 960, 600, 2
    w, h = W * S, H * S
    arr = gradient(w, h, [(0, "#040b20"), (0.35, "#122a52"), (0.62, "#31476e"), (0.74, "#5c5670"), (1, "#071524")])
    add_light(arr, 0.63 * w, 0.27 * h, 0.34 * w, 0.35 * h, "#a6c7ff", 0.28, 2.2)
    add_light(arr, 0.63 * w, 0.3 * h, 0.08 * w, 0.16 * h, "#fff3c9", 0.42, 2.5)
    # stars
    rng = np.random.default_rng(19)
    for _ in range(210):
        x, y = int(rng.uniform(0, w)), int(rng.uniform(0, .65 * h))
        bright = rng.uniform(0.28, 0.95) * (1 - y / (.8 * h))
        r = 1 if rng.random() < .85 else 2
        arr[max(0, y):y + r, max(0, x):x + r] += bright * .65
    base = to_image(np.clip(arr, 0, 1))
    d = ImageDraw.Draw(base)
    # the full moon
    mcx, mcy, mr = .625 * w, .27 * h, 72 * S
    d.ellipse(radial_circle((mcx, mcy), mr * 1.035), fill=(247, 234, 196, 255))
    d.ellipse(radial_circle((mcx - mr * .15, mcy - mr * .17), mr * .78), fill=(255, 246, 215, 255))
    for ox, oy, rr in [(-.27, -.20, .15), (.18, -.30, .09), (.28, .12, .17), (-.12, .29, .11), (-.38, .17, .07), (.05, -.05, .06)]:
        bx, by = mcx + ox * mr, mcy + oy * mr
        d.ellipse(radial_circle((bx, by), rr * mr * 1.08), fill=(229, 214, 175, 90))
        d.ellipse(radial_circle((bx - 1 * S, by - 1.5 * S), rr * mr), fill=(222, 206, 164, 95))
    # thin cloud wisps crossing the bottom of the moon
    cloud = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    cd = ImageDraw.Draw(cloud)
    for cx, cy, rx, ry, a in [(.60, .33, .23, .035, 90), (.72, .38, .28, .032, 85), (.5, .39, .17, .028, 65), (.84, .29, .18, .03, 55)]:
        cd.ellipse((cx * w - rx * w, cy * h - ry * h, cx * w + rx * w, cy * h + ry * h), fill=(17, 34, 66, a))
    base = composite(base, cloud.filter(ImageFilter.GaussianBlur(16 * S)))
    # distant misty mountains
    ridge = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    rd = ImageDraw.Draw(ridge)
    pts = [(0, .73 * h)]
    for x in range(0, w + 20, 18):
        y = .69 * h + math.sin(x / 210 + 1.1) * .026 * h + math.sin(x / 77) * .012 * h
        pts.append((x, y))
    pts += [(w, h), (0, h)]
    rd.polygon(pts, fill=(17, 34, 57, 230))
    base = composite(base, ridge.filter(ImageFilter.GaussianBlur(2 * S)))
    # tree layers, coloured blue by the moonlight
    fl = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    fd = ImageDraw.Draw(fl)
    rng = random.Random(31)
    for i in range(23):
        x = rng.uniform(0, W)
        hh = rng.uniform(.21, .38)
        pine(fd, x * S, (.75 + rng.uniform(-.01, .035)) * h, hh * h, (15, 35, 61, 242), seed=200 + i, width_factor=.27)
    base = composite(base, fl.filter(ImageFilter.GaussianBlur(1.2 * S)))
    # frost mist
    mist = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    md = ImageDraw.Draw(mist)
    for cy, rx, ry, alpha in [(.73, .43, .035, 85), (.79, .55, .045, 70), (.68, .3, .022, 45)]:
        md.ellipse((.5 * w - rx * w, cy * h - ry * h, .5 * w + rx * w, cy * h + ry * h), fill=(143, 174, 213, alpha))
    base = composite(base, mist.filter(ImageFilter.GaussianBlur(23 * S)))
    base = forest_band(base, S, [(8, (12, 31, 52))], .84, (.40, .62), density=9, gap_center=.22, seed=33)
    base = forest_band(base, S, [(8, (5, 17, 31))], .98, (.57, .86), density=11, gap_center=.23, seed=34)
    # Mooncalves on a moonlit bluff (simple round-eared silhouettes).
    d = ImageDraw.Draw(base)
    hill = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    hd = ImageDraw.Draw(hill)
    hd.ellipse((.43 * w, .85 * h, 1.08 * w, 1.11 * h), fill=(7, 21, 34, 255))
    base = composite(base, hill.filter(ImageFilter.GaussianBlur(1.2 * S)))
    d = ImageDraw.Draw(base)
    for cx0, cy0, sc in [(.67, .855, 1.0), (.77, .885, .73), (.595, .893, .58)]:
        cx, cy = cx0 * w, cy0 * h
        body = (cx - 21 * sc * S, cy - 17 * sc * S, cx + 23 * sc * S, cy + 5 * sc * S)
        d.ellipse(body, fill=(5, 16, 27, 255))
        d.ellipse((cx - 29 * sc * S, cy - 38 * sc * S, cx - 12 * sc * S, cy - 9 * sc * S), fill=(5, 16, 27, 255))
        d.ellipse((cx + 11 * sc * S, cy - 39 * sc * S, cx + 28 * sc * S, cy - 10 * sc * S), fill=(5, 16, 27, 255))
        d.ellipse((cx - 5 * sc * S, cy - 21 * sc * S, cx + 7 * sc * S, cy - 8 * sc * S), fill=(5, 16, 27, 255))
        for lx in (-13, 9, 22):
            d.line((cx + lx * sc * S, cy - 1 * sc * S, cx + (lx + 1) * sc * S, cy + 22 * sc * S), fill=(5, 16, 27, 255), width=int(3 * sc * S))
        d.line((cx - 20 * sc * S, cy - 2 * sc * S, cx - 32 * sc * S, cy + 13 * sc * S), fill=(5, 16, 27, 255), width=int(3 * sc * S))
        # a faint blue rim on the back
        d.arc(body, 183, 286, fill=(111, 147, 191, 120), width=2 * S)
    # moonlit grass and drifting specks
    flies = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    fd = ImageDraw.Draw(flies)
    rng = random.Random(32)
    for _ in range(32):
        fx, fy = rng.uniform(.05, .95) * w, rng.uniform(.38, .86) * h
        r = rng.uniform(1.1, 2.5) * S
        fd.ellipse(radial_circle((fx, fy), r * 3.5), fill=(178, 212, 255, 55))
        fd.ellipse(radial_circle((fx, fy), r), fill=(236, 242, 255, 235))
    base = composite(base, flies.filter(ImageFilter.GaussianBlur(.7 * S)))
    arr = np.asarray(base.convert("RGB"), dtype=np.float32) / 255.0
    vignette(arr, .76, .96)
    grain(arr, .014, 302)
    finish(to_image(arr).convert("RGB").resize((W, H), Image.Resampling.LANCZOS), UI / "trial_env_2.webp", lossless=False, quality=92)


def make_potions_scene() -> None:
    W, H, S = 960, 600, 2
    src = Image.open(BACKGROUNDS / "counter.webp").convert("RGB")
    # Cover-crop the 920x520 source to a 16:10 illustration.
    target_ratio = W / H
    sw, sh = src.size
    if sw / sh > target_ratio:
        cw = int(sh * target_ratio)
        src = src.crop(((sw - cw) // 2, 0, (sw - cw) // 2 + cw, sh))
    else:
        ch = int(sw / target_ratio)
        src = src.crop((0, (sh - ch) // 2, sw, (sh - ch) // 2 + ch))
    src = src.resize((W * S, H * S), Image.Resampling.LANCZOS)
    src = ImageEnhance.Contrast(src).enhance(1.05)
    src = ImageEnhance.Sharpness(src).enhance(1.12)
    arr = np.asarray(src, dtype=np.float32) / 255.0
    # cinematic warm glow at the work bench and darken the top for labels
    add_light(arr, .5 * W * S, .5 * H * S, .56 * W * S, .48 * H * S, "#ffc06a", 0.11, 1.8)
    yy = np.linspace(0, 1, H * S, dtype=np.float32)
    top_band = np.clip((.24 - yy) / .24, 0, 1) * .20
    arr -= top_band[:, None, None]
    vignette(arr, .72, .95)
    grain(arr, .012, 303)
    finish(to_image(np.clip(arr, 0, 1)).convert("RGB").resize((W, H), Image.Resampling.LANCZOS),
           UI / "trial_env_3.webp", lossless=False, quality=92)


def gothic_window(d: ImageDraw.ImageDraw, cx: float, top: float, w: float, bottom: float, S: int) -> None:
    half = w / 2
    arch_cy = top + half * 1.15
    pts = [(cx - half, bottom), (cx - half, arch_cy)]
    for i in range(1, 14):
        a = math.pi + i * math.pi / 14
        pts.append((cx + math.cos(a) * half, arch_cy + math.sin(a) * half * 1.2))
    pts += [(cx + half, bottom)]
    # outer stone
    d.line([(x * S, y * S) for x, y in pts + [pts[0]]], fill=(37, 20, 17, 255), width=8 * S, joint="curve")
    # amber glass
    d.polygon([(x * S, y * S) for x, y in pts], fill=(193, 128, 60, 255))
    # subtle gradient panes and mullions
    for k in range(1, 4):
        x = cx - half + 2 * half * k / 4
        d.line((x * S, (top + half * 0.8) * S, x * S, bottom * S), fill=(51, 27, 18, 235), width=3 * S)
    for k in range(1, 8):
        y = top + (bottom - top) * k / 8
        d.line(((cx - half) * S, y * S, (cx + half) * S, y * S), fill=(51, 27, 18, 225), width=2 * S)
    # diamond motif in the arch top
    d.line([((cx - 16) * S, (top + 44) * S), (cx * S, (top + 21) * S), ((cx + 16) * S, (top + 44) * S),
            (cx * S, (top + 67) * S), ((cx - 16) * S, (top + 44) * S)], fill=(72, 37, 20, 235), width=2 * S)


def make_duel_scene() -> None:
    W, H, S = 960, 600, 2
    w, h = W * S, H * S
    arr = gradient(w, h, [(0, "#100910"), (0.45, "#351812"), (0.62, "#4b2115"), (1, "#160a0c")])
    # windows and their warm halo
    glow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    for cx, ww in [(.5, .15), (.27, .105), (.73, .105)]:
        gd.ellipse((cx * w - ww * 1.3 * w / 2, .03 * h, cx * w + ww * 1.3 * w / 2, .62 * h), fill=(236, 155, 71, 95))
    base = composite(to_image(arr), glow.filter(ImageFilter.GaussianBlur(26 * S)))
    windows = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    wd = ImageDraw.Draw(windows)
    gothic_window(wd, .27 * W, .09 * H, .105 * W, .52 * H, S)
    gothic_window(wd, .73 * W, .09 * H, .105 * W, .52 * H, S)
    gothic_window(wd, .5 * W, .045 * H, .155 * W, .55 * H, S)
    base = composite(base, windows)
    d = ImageDraw.Draw(base)
    # warm panes brighter in the center
    for cx, top, ww, bottom in [(.27, .12, .078, .51), (.73, .12, .078, .51), (.5, .075, .12, .54)]:
        d.ellipse(((cx - ww * .55) * w, (top + .03) * h, (cx + ww * .55) * w, (top + .28) * h), fill=(241, 181, 98, 45))
    # deep crimson banners flanking the middle window
    for side in (-1, 1):
        bx = .5 + side * .163
        bw = .024
        d.rectangle(((bx - bw) * w, .16 * h, (bx + bw) * w, .53 * h), fill=(96, 25, 23, 245))
        d.rectangle(((bx - bw) * w, .16 * h, (bx + bw) * w, .18 * h), fill=(198, 145, 73, 240))
        d.polygon([((bx - bw) * w, .53 * h), ((bx + bw) * w, .53 * h), (bx * w, .575 * h)], fill=(96, 25, 23, 245))
        d.line(((bx - 3) * w, .2 * h, (bx + 3) * w, .47 * h), fill=(192, 138, 68, 205), width=3 * S)
        d.line(((bx - 6) * w, .27 * h, (bx + 6) * w, .27 * h), fill=(192, 138, 68, 205), width=3 * S)
        d.ellipse(((bx - 5) * w / 100 - 13 * S, .41 * h - 13 * S, (bx - 5) * w / 100 + 13 * S, .41 * h + 13 * S) if False else (bx * w - 8 * S, .34 * h - 8 * S, bx * w + 8 * S, .34 * h + 8 * S), fill=(198, 145, 73, 215))
    # stone columns and side darkening
    for x in (.085, .915):
        d.rectangle(((x - .045) * w, .02 * h, (x + .045) * w, .63 * h), fill=(28, 15, 15, 235))
        d.rectangle(((x - .028) * w, .08 * h, (x - .024) * w, .6 * h), fill=(79, 42, 31, 210))
        d.rectangle(((x - .05) * w, .055 * h, (x + .05) * w, .095 * h), fill=(64, 34, 26, 255))
        d.rectangle(((x - .035) * w, .585 * h, (x + .035) * w, .63 * h), fill=(66, 36, 25, 255))
    # floor with perspective seams
    floor = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    fd = ImageDraw.Draw(floor)
    fd.polygon([(0, .58 * h), (w, .58 * h), (w, h), (0, h)], fill=(37, 18, 14, 250))
    vanish = (.5 * w, .565 * h)
    for bx in [-.25, -.09, .06, .22, .39, .56, .72, .88, 1.04, 1.2]:
        fd.line((vanish[0], vanish[1], bx * w, h), fill=(20, 9, 10, 190), width=3 * S)
    for k in range(1, 9):
        t = (k / 9) ** 1.7
        y = (.575 + .4 * t) * h
        fd.line((0, y, w, y), fill=(19, 9, 10, 150), width=2 + (1 if k > 3 else 0) * S)
    # warm reflection under the middle window
    add_light_arr = np.asarray(composite(to_image(np.asarray(base.convert("RGB"), dtype=np.float32) / 255), floor.filter(ImageFilter.GaussianBlur(1 * S))).convert("RGB"), dtype=np.float32) / 255
    add_light(add_light_arr, .5 * w, .62 * h, .29 * w, .25 * h, "#ffb467", .20, 1.8)
    base = to_image(add_light_arr)
    # dueling dais
    dais = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    dd = ImageDraw.Draw(dais)
    dd.ellipse((.19 * w, .676 * h, .81 * w, .94 * h), fill=(20, 10, 10, 150))
    dd.ellipse((.205 * w, .658 * h, .795 * w, .902 * h), fill=(66, 34, 24, 255), outline=(166, 114, 57, 255), width=5 * S)
    dd.ellipse((.247 * w, .679 * h, .753 * w, .876 * h), outline=(208, 156, 85, 220), width=3 * S)
    dd.ellipse((.29 * w, .70 * h, .71 * w, .853 * h), outline=(103, 59, 35, 215), width=2 * S)
    base = composite(base, dais)
    # gold sparks and crossed wand glint at the center of the dais
    gl = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gd = ImageDraw.Draw(gl)
    gd.ellipse(radial_circle((.5 * w, .755 * h), .11 * w, .075 * h), fill=(255, 186, 85, 80))
    gd.ellipse(radial_circle((.5 * w, .752 * h), .025 * w, .04 * h), fill=(255, 225, 143, 130))
    base = composite(base, gl.filter(ImageFilter.GaussianBlur(12 * S)))
    d = ImageDraw.Draw(base)
    for side in (-1, 1):
        d.line(((.5 - side * .048) * w, .802 * h, (.5 + side * .045) * w, .716 * h), fill=(225, 175, 96, 235), width=5 * S)
    for k in range(12):
        a = k * math.tau / 12
        inner, outer = .027 * w, (.043 + .008 * (k % 2)) * w
        d.line((.5 * w + math.cos(a) * inner, .755 * h + math.sin(a) * inner * h / w,
                .5 * w + math.cos(a) * outer, .755 * h + math.sin(a) * outer * h / w), fill=(240, 196, 114, 220), width=3 * S)
    # floating candle bokeh in the upper corners
    bokeh = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    bd = ImageDraw.Draw(bokeh)
    rng = random.Random(77)
    for _ in range(18):
        fx, fy = rng.uniform(.03, .97), rng.uniform(.05, .48)
        if .25 < fx < .75 and fy > .12:
            continue
        r = rng.uniform(2.5, 6.5) * S
        bd.ellipse(radial_circle((fx * w, fy * h), r * 1.9), fill=(255, 197, 103, 45))
        bd.ellipse(radial_circle((fx * w, fy * h), r * .5), fill=(255, 231, 169, 150))
    base = composite(base, bokeh.filter(ImageFilter.GaussianBlur(5 * S)))
    arr = np.asarray(base.convert("RGB"), dtype=np.float32) / 255.0
    vignette(arr, .76, .94)
    grain(arr, .015, 304)
    finish(to_image(arr).convert("RGB").resize((W, H), Image.Resampling.LANCZOS), UI / "trial_env_4.webp", lossless=False, quality=92)


def make_chamber_scene() -> None:
    W, H, S = 960, 600, 2
    w, h = W * S, H * S
    arr = gradient(w, h, [(0, "#020d0c"), (0.42, "#0a2b26"), (0.66, "#16443b"), (1, "#03110e")])
    add_light(arr, .5 * w, .48 * h, .38 * w, .42 * h, "#59d0aa", .17, 2.0)
    add_light(arr, .5 * w, .82 * h, .36 * w, .15 * h, "#67d3ae", .24, 1.8)
    base = to_image(arr)
    layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)

    # Nested stone arches drawing the eye toward the chamber's dark heart.
    def arch(cx: float, top: float, halfw: float, bottom: float, thickness: float, fill, stroke) -> None:
        # outer contour
        pts = [(cx - halfw, bottom)]
        arch_cy = top + halfw * 1.0
        pts.append((cx - halfw, arch_cy))
        for i in range(1, 22):
            a = math.pi + i * math.pi / 22
            pts.append((cx + math.cos(a) * halfw, arch_cy + math.sin(a) * halfw * 1.15))
        pts.append((cx + halfw, bottom))
        d.line([(x * w, y * h) for x, y in pts], fill=stroke, width=int(thickness * w), joint="curve")
        # inner opening as a dark mask on its own layer, then composite into this layer
        inner_w = halfw - thickness * .5
        inner = [(cx - inner_w, bottom - .01)]
        cy2 = top + halfw + thickness * .28
        inner.append((cx - inner_w, cy2))
        for i in range(1, 22):
            a = math.pi + i * math.pi / 22
            inner.append((cx + math.cos(a) * inner_w, cy2 + math.sin(a) * inner_w * 1.15))
        inner.append((cx + inner_w, bottom - .01))
        d.polygon([(x * w, y * h) for x, y in inner], fill=fill)

    # floor
    d.polygon([(0, .67 * h), (w, .67 * h), (w, h), (0, h)], fill=(4, 21, 18, 255))
    # innermost darkness
    arch(.5, .105, .215, .72, .044, (3, 17, 14, 255), (18, 55, 47, 255))
    # a massive carved serpent face dimly lit inside the inner arch
    face = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    fd = ImageDraw.Draw(face)
    fd.ellipse((.392 * w, .205 * h, .608 * w, .505 * h), fill=(20, 57, 48, 255))
    fd.ellipse((.419 * w, .235 * h, .581 * w, .483 * h), fill=(10, 36, 31, 255))
    for side in (-1, 1):
        ex = .5 + side * .041
        fd.polygon([((ex - .018) * w, .335 * h), (ex * w, .315 * h), ((ex + .018) * w, .335 * h), (ex * w, .352 * h)],
                   fill=(122, 213, 157, 245))
        fd.ellipse((ex * w - 3 * S, .338 * h - 2 * S, ex * w + 3 * S, .338 * h + 5 * S), fill=(12, 34, 24, 255))
        fd.arc(((ex - .03) * w, .292 * h, (ex + .03) * w, .35 * h), 190 if side < 0 else 290, 320 if side < 0 else 360,
               fill=(80, 140, 107, 160), width=3 * S)
    for iy in range(3):
        yy = (.424 + iy * .018) * h
        fd.arc((.446 * w, yy - .022 * h, .554 * w, yy + .022 * h), 15, 165, fill=(82, 142, 110, 150), width=2 * S)
    base = composite(base, face.filter(ImageFilter.GaussianBlur(1.4 * S)))
    base = composite(base, layer)

    # Now add carved pillars wrapped by serpent coils and arch rings around the sides.
    stone = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    sd = ImageDraw.Draw(stone)
    for side in (-1, 1):
        for idx, fx in enumerate((.20, .33)):
            x = .5 + side * fx
            top, bottom, halfw = .10 + idx * .025, .72, .036 - idx * .006
            sd.rectangle(((x - halfw) * w, top * h, (x + halfw) * w, bottom * h), fill=(14, 40, 35, 255))
            sd.rectangle(((x - halfw) * w, top * h, (x - halfw + .011) * w, bottom * h), fill=(45, 90, 76, 220))
            sd.rectangle(((x - halfw - .013) * w, (.10 + idx * .025) * h, (x + halfw + .013) * w, (.135 + idx * .025) * h),
                         fill=(30, 68, 58, 255))
            sd.rectangle(((x - halfw - .016) * w, (.68) * h, (x + halfw + .016) * w, (.725) * h), fill=(24, 56, 48, 255))
            # carved serpent coil
            coil = []
            for k in range(48):
                t = k / 47
                cyy = (.20 + t * .39) * h
                cxx = (x + side * math.sin(t * math.tau * 2.2 + idx) * halfw * 0.8) * w
                coil.append((cxx, cyy))
            sd.line(coil, fill=(37, 107, 86, 235), width=8 * S, joint="curve")
            sd.line(coil, fill=(76, 151, 124, 130), width=2 * S, joint="curve")
        # arch ring over the whole chamber
        cx, top, halfw = .5, .075, .37
        cy = top + halfw * 1.0
        pts = [(cx - halfw, .7)]
        pts.append((cx - halfw, cy))
        for i in range(1, 31):
            a = math.pi + i * math.pi / 30
            pts.append((cx + math.cos(a) * halfw, cy + math.sin(a) * halfw * 1.15))
        pts.append((cx + halfw, .7))
        sd.line([(x * w, y * h) for x, y in pts], fill=(20, 55, 47, 255), width=22 * S, joint="curve")
        sd.line([(x * w, y * h) for x, y in pts], fill=(42, 92, 77, 155), width=4 * S, joint="curve")
    base = composite(base, stone)

    # Floating water / glowing pool in the foreground.
    pool_glow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    pg = ImageDraw.Draw(pool_glow)
    pg.ellipse((.29 * w, .785 * h, .71 * w, .935 * h), fill=(99, 220, 178, 70))
    base = composite(base, pool_glow.filter(ImageFilter.GaussianBlur(17 * S)))
    pool = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    pd = ImageDraw.Draw(pool)
    pd.ellipse((.315 * w, .786 * h, .685 * w, .913 * h), fill=(28, 93, 77, 230), outline=(84, 157, 129, 225), width=3 * S)
    pd.ellipse((.365 * w, .803 * h, .635 * w, .896 * h), outline=(124, 207, 171, 130), width=2 * S)
    for i in range(3):
        yy = (.825 + i * .024) * h
        pd.arc(((.40 - i * .022) * w, yy - .012 * h, (.60 + i * .022) * w, yy + .014 * h), 18, 162,
               fill=(124, 211, 172, 130), width=2 * S)
    base = composite(base, pool)
    # floor perspective lines on either side of the pool
    d = ImageDraw.Draw(base)
    vanish = (.5 * w, .61 * h)
    for bx in [-.3, -.12, .08, .28, .50, .72, .92, 1.12, 1.3]:
        d.line((vanish[0], vanish[1], bx * w, h), fill=(8, 33, 27, 150), width=2 * S)
    for ky in (.72, .78, .87, .97):
        d.line((0, ky * h, w, ky * h), fill=(8, 33, 27, 135), width=2 * S)
    # green mist and drifting light
    mist = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    md = ImageDraw.Draw(mist)
    for cy, rx, ry, a in [(.69, .35, .035, 55), (.77, .47, .035, 50), (.58, .19, .022, 35)]:
        md.ellipse((.5 * w - rx * w, cy * h - ry * h, .5 * w + rx * w, cy * h + ry * h), fill=(83, 174, 143, a))
    base = composite(base, mist.filter(ImageFilter.GaussianBlur(18 * S)))
    specks = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    sd = ImageDraw.Draw(specks)
    rng = random.Random(38)
    for _ in range(36):
        fx, fy = rng.uniform(.08, .92) * w, rng.uniform(.16, .86) * h
        r = rng.uniform(1.2, 3.2) * S
        sd.ellipse(radial_circle((fx, fy), r * 3.2), fill=(113, 230, 186, 55))
        sd.ellipse(radial_circle((fx, fy), r), fill=(190, 248, 216, 220))
    base = composite(base, specks.filter(ImageFilter.GaussianBlur(.8 * S)))
    arr = np.asarray(base.convert("RGB"), dtype=np.float32) / 255.0
    vignette(arr, .82, .93)
    grain(arr, .014, 305)
    finish(to_image(arr).convert("RGB").resize((W, H), Image.Resampling.LANCZOS), UI / "trial_env_5.webp", lossless=False, quality=92)


def make_trials_background() -> None:
    W, H, S = 1920, 1080, 1
    arr = gradient(W, H, [(0, "#040c16"), (0.32, "#0b222d"), (0.62, "#13372f"), (1, "#071713")])
    # Cool veils and a warm forest glow behind the parchment.
    add_light(arr, .5 * W, .46 * H, .60 * W, .48 * H, "#e6b86b", .095, 2.0)
    add_light(arr, .15 * W, .18 * H, .42 * W, .48 * H, "#4a9a94", .13, 2.2)
    add_light(arr, .86 * W, .22 * H, .38 * W, .42 * H, "#97774b", .11, 2.2)
    # faint aurora ribbons
    for i in range(7):
        yy = (.07 + i * .04) * H
        pts = [(x, yy + math.sin(x / (190 + i * 13) + i * 1.3) * (22 + i * 5)) for x in range(0, W + 30, 30)]
        layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ImageDraw.Draw(layer).line(pts, fill=(93, 167, 145, 25 + i * 3), width=20 + i * 4)
        arr = np.asarray(composite(to_image(arr), layer.filter(ImageFilter.GaussianBlur(24))).convert("RGB"), dtype=np.float32) / 255.0
    # stars, mostly in the top corners
    rng = np.random.default_rng(92)
    for _ in range(240):
        x, y = int(rng.uniform(0, W)), int(rng.uniform(0, H * .5))
        bright = rng.uniform(.18, .75) * (1 - y / (H * .6))
        arr[y:y + 2, x:x + 2] += bright * .42
    np.clip(arr, 0, 1, out=arr)
    base = to_image(arr)
    # forest silhouettes framing the screen; the center stays darker for the map.
    fg = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(fg)
    rng = random.Random(4)
    for side in (-1, 1):
        for i in range(16):
            fx = side * (0.44 + i * .037 + rng.uniform(-.012, .012))
            x = (0.5 + fx) * W
            hh = rng.uniform(.30, .64) * H
            base_y = H + 22
            pine(d, x, base_y, hh, (6, 25, 23, 255), seed=400 + i + (side + 1) * 40, width_factor=.30)
        # low fern bushes
        for i in range(18):
            x = (0.5 + side * (0.26 + i * .014)) * W
            ww = rng.uniform(45, 100)
            hh = rng.uniform(45, 110)
            d.polygon([(x - ww, H + 10), (x, H - hh), (x + ww * .35, H - hh * .4), (x + ww, H + 10)], fill=(5, 22, 20, 255))
    base = composite(base, fg.filter(ImageFilter.GaussianBlur(.6)))
    # low fog and scattered fireflies at the edges
    mist = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    md = ImageDraw.Draw(mist)
    md.ellipse((.07 * W, .78 * H, .58 * W, 1.08 * H), fill=(81, 132, 104, 42))
    md.ellipse((.51 * W, .82 * H, 1.04 * W, 1.1 * H), fill=(86, 127, 99, 34))
    base = composite(base, mist.filter(ImageFilter.GaussianBlur(50)))
    flies = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    fd = ImageDraw.Draw(flies)
    for _ in range(70):
        if rng.random() < .7:
            fx = rng.choice([rng.uniform(.015, .16), rng.uniform(.84, .985)])
        else:
            fx = rng.uniform(.02, .98)
        fy = rng.uniform(.22, .97)
        r = rng.uniform(1.5, 4.0)
        fd.ellipse(radial_circle((fx * W, fy * H), r * 4), fill=(255, 210, 120, 38))
        fd.ellipse(radial_circle((fx * W, fy * H), r), fill=(255, 232, 162, 210))
    base = composite(base, flies.filter(ImageFilter.GaussianBlur(1.1)))
    arr = np.asarray(base.convert("RGB"), dtype=np.float32) / 255.0
    vignette(arr, .82, .94)
    grain(arr, .017, 306)
    finish(to_image(arr).convert("RGB"), WIDE / "trials_bg.webp", lossless=False, quality=90)


def main() -> None:
    for kind in ("available", "cleared", "locked"):
        make_node(kind)
    for house_id, color in [("gryffindor", "#8b2a22"), ("slytherin", "#215640"), ("ravenclaw", "#304d78"), ("hufflepuff", "#8a661f")]:
        make_house_badge(house_id, color)
    make_entry_icon()
    if len(sys.argv) > 1:
        import_paintings(Path(sys.argv[1]))
    else:
        # The distributed game already ships the finished illustrations.
        # Fall back to the procedural set only for a build from an empty UI folder.
        if not (UI / "trial_env_1.webp").exists():
            make_forest_scene()
            make_moon_scene()
            make_potions_scene()
            make_duel_scene()
            make_chamber_scene()
            make_trial_map()
            make_trials_background()


def import_paintings(source: Path) -> None:
    """Install the seven originals made by 本地生图/text_trials.py."""
    for i, name in enumerate(("forest", "moon", "potions", "arena", "vault"), 1):
        painting = Image.open(source / (name + ".png")).convert("RGB")
        finish(ImageOps.fit(painting, (832, 520), Image.Resampling.LANCZOS),
               UI / f"trial_env_{i}.webp", False, 94)
    make_trial_map(source / "atlas.png")
    for name, stem in [("honors", "honors_bg"), ("forest", "trials_bg")]:
        scene = Image.open(source / (name + ".png")).convert("RGB")
        scene = ImageOps.fit(scene,(1920,1080),Image.Resampling.LANCZOS)
        veil = Image.new("RGB",scene.size,"#160b19" if name=="honors" else "#08131b")
        finish(Image.blend(scene,veil,0.57), WIDE/(stem+".webp"), False, 90)


if __name__ == "__main__":
    main()

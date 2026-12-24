"""Finish P13: keep the selected wizard/Niffler render and add two translucent spirit companions."""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageOps
from scipy import ndimage as ndi

WORK = Path(r'E:\学家多酒\哈利波特')
SRC = WORK / 'output/imagegen'
OUT = WORK / '本地生图/新卡构图实验'
(OUT / 'ghost_layers').mkdir(exist_ok=True)


def mooncalf_layer():
    src = Image.open(SRC / '04-神奇动物衍生池/无字插画/C06-月痴兽.png').convert('RGB')
    a = np.asarray(src).astype(np.float32) / 255
    lum = a @ np.array([.299, .587, .114])
    h, w = lum.shape
    Y, X = np.mgrid[0:h, 0:w]
    roi = (X > 120) & (X < 500) & (Y > 75) & (Y < 608)
    moon = (X - 416) ** 2 + (Y - 73) ** 2 < 68 ** 2
    raw = (lum > 0.32) & roi & (~moon)
    lab, _ = ndi.label(raw)
    m = lab == lab[320, 345]
    m = ndi.binary_closing(m, iterations=5)
    m = ndi.binary_fill_holes(m)
    lab, _ = ndi.label(m)
    sizes = np.bincount(lab.ravel()); sizes[0] = 0
    m = lab == sizes.argmax()
    # The bright moonlit grass touches the legs in luminance space. Fill the chest notch,
    # then keep only the three actual leg strips below the torso (hand-traced from the art).
    notch = Image.new('L', (w, h), 0)
    ImageDraw.Draw(notch).polygon(
        [(195, 245), (270, 245), (285, 360), (260, 425), (220, 395), (195, 310)], fill=255)
    m |= np.asarray(notch) > 0
    legs_im = Image.new('L', (w, h), 0)
    ld = ImageDraw.Draw(legs_im)
    ld.polygon([(235, 390), (310, 390), (305, 470), (290, 540), (292, 585), (314, 603),
                (225, 603), (245, 570), (250, 520), (247, 465)], fill=255)
    ld.polygon([(315, 385), (380, 385), (400, 422), (394, 470), (388, 500), (393, 540),
                (382, 566), (340, 566), (343, 520), (344, 480), (328, 435)], fill=255)
    ld.polygon([(395, 385), (450, 365), (463, 370), (464, 420), (456, 470), (452, 500),
                (461, 535), (482, 578), (488, 598), (452, 605), (410, 599), (420, 570),
                (422, 540), (420, 500), (415, 465), (405, 420)], fill=255)
    legs = np.asarray(legs_im) > 0
    m = m & ((Y <= 410) | legs)
    m = ndi.binary_closing(m, iterations=1)
    m = ndi.binary_fill_holes(m)
    lab, _ = ndi.label(m)
    sizes = np.bincount(lab.ravel()); sizes[0] = 0
    m = lab == sizes.argmax()
    # crop tightly around the creature
    ys, xs = np.where(m)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    mm = m[y0:y1, x0:x1]
    rgb = src.crop((x0, y0, x1, y1))
    # spectral pale-blue version: preserves the creature's silhouette and inner markings
    gray = ImageOps.grayscale(rgb)
    tinted = ImageOps.colorize(gray, black=(16, 35, 49), white=(224, 241, 248), mid=(106, 163, 183))
    rgb = Image.blend(rgb, tinted, 0.72)
    hh, ww = mm.shape
    yy = np.linspace(0, 1, hh)[:, None]
    alpha = ndi.gaussian_filter(mm.astype(np.float32), 1.2)
    alpha *= (0.56 - 0.30 * yy)  # fade toward the feet
    # outer aura
    glow = ndi.gaussian_filter(mm.astype(np.float32), 8.0) * 0.32
    glow *= (1.0 - 0.5 * yy)
    layer = Image.new('RGBA', rgb.size)
    aura = Image.new('RGBA', rgb.size, (166, 218, 232, 0)); aura.putalpha(Image.fromarray(np.uint8(np.clip(glow * 255, 0, 255))))
    fg = rgb.convert('RGBA'); fg.putalpha(Image.fromarray(np.uint8(np.clip(alpha * 255, 0, 255))))
    layer = Image.alpha_composite(aura, fg)
    return layer


def bowtruckle_layer():
    src = Image.open(SRC / '04-神奇动物衍生池/无字插画/C02-护树罗锅.png').convert('RGB')
    a = np.asarray(src).astype(np.float32) / 255
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    lum = a @ np.array([.299, .587, .114])
    h, w = lum.shape
    Y, X = np.mgrid[0:h, 0:w]
    roi = (X > 175) & (X < 430) & (Y > 115) & (Y < 480)
    raw = (((r - g) > -0.015) | (lum < 0.25)) & (lum < 0.78) & roi
    raw = ndi.binary_opening(raw, iterations=1)
    raw = ndi.binary_closing(raw, iterations=2)
    raw = ndi.binary_fill_holes(raw)
    lab, _ = ndi.label(raw)
    m = lab == lab[260, 260]
    m = ndi.binary_dilation(m, iterations=1)
    ys, xs = np.where(m)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    mm = m[y0:y1, x0:x1]
    rgb_src = src.crop((x0, y0, x1, y1))
    gray = ImageOps.grayscale(rgb_src)
    tinted = ImageOps.colorize(gray, black=(14, 40, 32), white=(218, 238, 191), mid=(102, 170, 125))
    rgb = Image.blend(rgb_src, tinted, 0.55)
    hh, ww = mm.shape
    yy = np.linspace(0, 1, hh)[:, None]
    alpha = ndi.gaussian_filter(mm.astype(np.float32), 0.9)
    alpha *= (0.72 - 0.36 * yy)
    glow = ndi.gaussian_filter(mm.astype(np.float32), 6.0) * 0.30
    glow *= (1.0 - 0.5 * yy)
    aura = Image.new('RGBA', rgb.size, (185, 224, 166, 0)); aura.putalpha(Image.fromarray(np.uint8(np.clip(glow * 255, 0, 255))))
    fg = rgb.convert('RGBA'); fg.putalpha(Image.fromarray(np.uint8(np.clip(alpha * 255, 0, 255))))
    return Image.alpha_composite(aura, fg)


def main():
    base = Image.open(SRC / '新卡局部试稿-03/P13-niffler-d3.png').convert('RGBA')
    moon = mooncalf_layer()
    bow = bowtruckle_layer()
    # save layers for inspection
    moon.save(OUT / 'ghost_layers/mooncalf-ghost-layer.png')
    bow.save(OUT / 'ghost_layers/bowtruckle-ghost-layer.png')
    # Mooncalf at lower right: target height 164px, placed by the wizard's side
    mh = 162
    moon_s = moon.resize((round(moon.width * mh / moon.height), mh), Image.Resampling.LANCZOS)
    # Bowtruckle at lower left: target height 126px
    bh = 126
    bow_s = bow.resize((round(bow.width * bh / bow.height), bh), Image.Resampling.LANCZOS)
    canvas = base.copy()
    canvas.alpha_composite(moon_s, (574, 578))
    canvas.alpha_composite(bow_s, (16, 607))
    canvas.convert('RGB').save(OUT / 'P13-composed-v1.png')
    print('moon', moon_s.size, 'bow', bow_s.size)


if __name__ == '__main__':
    main()

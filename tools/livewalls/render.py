#!/usr/bin/env python3
"""
NightDots live wallpaper generator — original, seamless Catppuccin loops.

Every motion is periodic over the loop length (integer cycles per loop), so the
last frame flows straight into the first: no visible jump when mpv loops it.

    python3 render.py --list
    python3 render.py mocha-nightsky out.mp4            # 2560x1440, 12 s, 30 fps
    python3 render.py latte-waves frame.png --preview 0.3   # one still at 30% of the loop

Needs: numpy, pillow, ffmpeg (libx264).
"""
import argparse
import math
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

TAU = 2 * math.pi
W, H = 2560, 1440          # output size
RW, RH = 1280, 720         # internal size for soft layers (upscaled smoothly)

LATTE = dict(rosewater="dc8a78", flamingo="dd7878", pink="ea76cb", mauve="8839ef", red="d20f39",
             peach="fe640b", yellow="df8e1d", green="40a02b", teal="179299", sky="04a5e5",
             sapphire="209fb5", blue="1e66f5", lavender="7287fd", text="4c4f69", overlay0="9ca0b0",
             surface0="ccd0da", base="eff1f5", mantle="e6e9ef", crust="dce0e8")
MOCHA = dict(rosewater="f5e0dc", flamingo="f2cdcd", pink="f5c2e7", mauve="cba6f7", red="f38ba8",
             peach="fab387", yellow="f9e2af", green="a6e3a1", teal="94e2d5", sky="89dceb",
             sapphire="74c7ec", blue="89b4fa", lavender="b4befe", text="cdd6f4", overlay0="6c7086",
             surface0="313244", base="1e1e2e", mantle="181825", crust="11111b")


def rgb(hexstr):
    return np.array([int(hexstr[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255.0


# ── helpers ──────────────────────────────────────────────────────────────────

def vgrad(h, w, stops):
    """Vertical gradient. stops: [(pos 0..1, rgb), ...]"""
    y = np.linspace(0, 1, h, dtype=np.float32)
    out = np.zeros((h, 3), np.float32)
    for c in range(3):
        out[:, c] = np.interp(y, [p for p, _ in stops], [col[c] for _, col in stops])
    return np.repeat(out[:, None, :], w, axis=1)


def grid(h, w):
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32)
    return xs / w, ys / h          # 0..1 coordinates


def up(img_small):
    """Smooth float upscale RW x RH -> W x H, per channel (keeps precision, no banding)."""
    chans = [Image.fromarray(np.ascontiguousarray(img_small[..., c]), mode="F").resize((W, H), Image.BICUBIC)
             for c in range(3)]
    return np.stack([np.asarray(ch, np.float32) for ch in chans], axis=-1)


def sprite(radius, sharp=2.0):
    """Soft round glow, values 0..1."""
    r = int(math.ceil(radius * 3))
    yy, xx = np.mgrid[-r:r + 1, -r:r + 1].astype(np.float32)
    return np.exp(-((xx ** 2 + yy ** 2) / (radius ** 2)) ** (sharp / 2))


def splat(img, x, y, spr, color, weight=1.0):
    """Additively draw sprite spr centred at (x, y) with colour * weight (clipped at edges)."""
    h, w = img.shape[:2]
    r = spr.shape[0] // 2
    x0, y0 = int(round(x)) - r, int(round(y)) - r
    xa, ya = max(0, x0), max(0, y0)
    xb, yb = min(w, x0 + spr.shape[1]), min(h, y0 + spr.shape[0])
    if xa >= xb or ya >= yb:
        return
    s = spr[ya - y0:yb - y0, xa - x0:xb - x0, None]
    img[ya:yb, xa:xb] += s * color * weight


def points(img, xs, ys, cols, ws):
    """Additively plot many single-pixel points (with 1px soft neighbours)."""
    h, w = img.shape[:2]
    xi, yi = np.round(xs).astype(int), np.round(ys).astype(int)
    for dx, dy, f in ((0, 0, 1.0), (1, 0, .25), (-1, 0, .25), (0, 1, .25), (0, -1, .25)):
        xx, yy = xi + dx, yi + dy
        ok = (xx >= 0) & (xx < w) & (yy >= 0) & (yy < h)
        np.add.at(img, (yy[ok], xx[ok]), cols[ok] * (ws[ok] * f)[:, None])


def blur(img, radius):
    """Gaussian blur of a float image via PIL (per channel, float precision)."""
    out = np.empty_like(img)
    for c in range(img.shape[2]):
        im = Image.fromarray(np.ascontiguousarray(img[..., c]), mode="F")
        out[..., c] = np.asarray(im.filter(ImageFilter.GaussianBlur(radius)), np.float32)
    return out


def wave_field(X, Y, t, terms):
    """Periodic organic field: sum of travelling sines with integer cycles per loop."""
    f = np.zeros_like(X)
    for amp, kx, ky, cycles, phase in terms:
        f += amp * np.sin(TAU * (kx * X + ky * Y) + TAU * cycles * t + phase)
    return f


def stars(rng, n, w, h, y_max=1.0):
    return dict(x=rng.uniform(0, w, n), y=rng.uniform(0, h * y_max, n) ** 1.0,
                b=rng.uniform(0.25, 1.0, n) ** 2, f=rng.integers(1, 4, n),
                p=rng.uniform(0, TAU, n),
                c=np.array([rgb(c) for c in rng.choice(["ffffff", "cdd6f4", "f5e0dc", "b4befe"], n)]))


def draw_stars(img, s, t, gain=1.0):
    tw = 0.65 + 0.35 * np.sin(TAU * s["f"] * t + s["p"])
    points(img, s["x"], s["y"], s["c"], s["b"] * tw * gain * 1.4)


def lines(img, ycurves, color, width, alpha):
    """Thin anti-aliased curves at full res. ycurves: list of arrays (len W) of y positions."""
    offs = np.arange(-int(width * 3), int(width * 3) + 1, dtype=np.float32)
    xs = np.arange(img.shape[1])
    for yc in ycurves:
        rows = np.floor(yc)[None, :] + offs[:, None]
        wgt = np.exp(-((rows - yc[None, :]) / width) ** 2) * alpha
        ri = rows.astype(int)
        ok = (ri >= 0) & (ri < img.shape[0])
        cols = np.broadcast_to(xs[None, :], ri.shape)
        np.add.at(img, (ri[ok], cols[ok]), wgt[ok][:, None] * color)


# ── styles: each returns render(t) -> float image H x W x 3 in 0..1 ─────────

def mocha_nightsky():
    P = MOCHA
    rng = np.random.default_rng(1)
    X, Y = grid(RH, RW)
    sky = vgrad(RH, RW, [(0, rgb("0b0b14")), (0.55, rgb(P["crust"])), (1, rgb("1b1830"))])
    st = stars(rng, 900, W, H, 0.92)
    # crescent moon (static, supersampled once)
    S = 4
    m = Image.new("L", (240 * S, 240 * S), 0)
    d = ImageDraw.Draw(m)
    d.ellipse([40 * S, 40 * S, 200 * S, 200 * S], fill=255)
    d.ellipse([88 * S, 18 * S, 248 * S, 178 * S], fill=0)
    moon = np.asarray(m.resize((240, 240), Image.LANCZOS), np.float32)[..., None] / 255
    moon_glow = sprite(90, 1.4)
    mx, my = int(W * 0.78), int(H * 0.2)

    def render(t):
        neb = wave_field(X, Y, t, [(1.0, 1.2, 0.6, 1, 0.3), (0.7, -0.8, 1.4, 1, 1.9), (0.5, 2.1, -0.5, 2, 4.1)])
        neb = np.clip((neb + 1.2) / 2.6, 0, 1) ** 3
        band = np.exp(-((Y - (0.35 + 0.25 * X)) / 0.22) ** 2)       # diagonal milky band
        small = sky + (neb * band)[..., None] * (0.55 * rgb(P["mauve"]) * 0.35 + 0.45 * rgb(P["blue"]) * 0.3)
        img = up(small)
        draw_stars(img, st, t)
        # shooting star between 25% and 33% of the loop
        if 0.25 <= t <= 0.33:
            k = (t - 0.25) / 0.08
            hx, hy = W * (0.15 + 0.35 * k), H * (0.12 + 0.18 * k)
            n = 160
            tail = np.linspace(0, 1, n)
            xs, ys = hx - tail * 260, hy - tail * 134
            fade = math.sin(math.pi * k)
            points(img, xs, ys, np.tile(rgb("ffffff"), (n, 1)), (1 - tail) ** 2 * 1.4 * fade)
        splat(img, mx + 40, my + 40, moon_glow, rgb(P["lavender"]), 0.10)
        y0, x0 = my - 80, mx - 80
        reg = img[y0:y0 + 240, x0:x0 + 240]
        reg[:] = reg * (1 - moon) + moon * rgb("fff4e6")
        return img
    return render


def aurora(P, dark):
    rng = np.random.default_rng(2 if dark else 3)
    X, Y = grid(RH, RW)
    if dark:
        sky = vgrad(RH, RW, [(0, rgb("07070f")), (0.6, rgb(P["crust"])), (1, rgb(P["base"]))])
        st = stars(rng, 600, W, H, 0.7)
        cols = [rgb(P["teal"]), rgb(P["green"]), rgb(P["mauve"])]
        gain = 0.9
    else:
        sky = vgrad(RH, RW, [(0, rgb("dfe3ee")), (0.55, rgb(P["base"])), (1, rgb("f4f0f7"))])
        st = None
        cols = [rgb("74c7ec"), rgb("b4befe"), rgb("f5c2e7")]   # softer pastel versions
        gain = 0.8
    ribbons = [  # base y, amplitude, wavelength, cycles, phase, colour index, thickness
        (0.42, 0.06, 0.9, 1, 0.0, 0, 0.05), (0.50, 0.05, 0.6, 1, 2.0, 1, 0.04),
        (0.36, 0.04, 1.3, 2, 4.0, 2, 0.035)]

    def render(t):
        img = sky.copy()
        for y0, amp, lam, cyc, ph, ci, th in ribbons:
            yc = (y0 + amp * np.sin(TAU * X / lam + TAU * cyc * t + ph)
                  + amp * 0.5 * np.sin(TAU * X / (lam * 0.37) - TAU * t + ph * 1.7))
            dy = Y - yc
            curtain = np.where(dy < 0, np.exp(dy / 0.10), np.exp(-(dy / th) ** 2))
            # irregular vertical rays: several incommensurate frequencies, gentle contrast
            rays = (np.sin(TAU * X * 17 + TAU * 2 * t + ph) * 0.5 + np.sin(TAU * X * 41 - TAU * t + ph * 2) * 0.3
                    + np.sin(TAU * X * 7.3 + TAU * t) * 0.2)
            inten = curtain * (0.8 + 0.2 * rays) * gain
            mix = np.clip(-dy / 0.25, 0, 1)[..., None]   # colour shifts towards the next one upwards
            col = cols[ci] * (1 - mix) + cols[(ci + 1) % 3] * mix
            if dark:
                img += inten[..., None] * col * 0.28
            else:
                a = np.clip(inten[..., None] * 0.6, 0, 0.7)
                img = img * (1 - a) + col * a
        big = up(img)
        if st is not None:
            draw_stars(big, st, t, 0.9)
        return big
    return render


def lofi_rain():
    P = MOCHA
    rng = np.random.default_rng(4)
    sky = vgrad(RH, RW, [(0, rgb("0d0b1a")), (0.6, rgb("1b1631")), (1, rgb("2a1f3d"))])
    # skyline silhouette with windows (static), some windows flicker
    city = np.zeros((RH, RW), np.float32)
    wins = []
    x = 0
    while x < RW:
        bw = int(rng.integers(50, 130))
        bh = int(rng.integers(120, 360))
        top = RH - bh
        city[top:, x:x + bw] = 1
        for wy in range(top + 14, RH - 10, 22):
            for wx in range(x + 10, x + bw - 12, 18):
                if rng.random() < 0.28:
                    wins.append((wx, wy, rng.choice([P["yellow"], P["peach"], P["rosewater"], P["sky"]]),
                                 rng.random() < 0.2, rng.integers(1, 3), rng.uniform(0, TAU)))
        x += bw + int(rng.integers(0, 12))
    city_col = rgb("120f1e")
    bokeh = [(rng.uniform(0, RW), rng.uniform(RH * 0.35, RH * 0.9), rng.uniform(14, 42),
              rgb(rng.choice([P["peach"], P["yellow"], P["pink"], P["sky"], P["mauve"]])),
              rng.integers(1, 3), rng.uniform(0, TAU)) for _ in range(45)]
    bokeh_spr = {r: sprite(r, 6.0) for r in range(14, 43)}
    n = 900
    drops = dict(x=rng.uniform(0, RW * 1.2, n), y=rng.uniform(0, RH, n), m=rng.integers(5, 9, n),
                 l=rng.uniform(10, 26, n), a=rng.uniform(0.05, 0.16, n))
    seg = np.linspace(0, 1, 14)

    def render(t):
        img = sky.copy()
        img = img * (1 - city[..., None]) + city[..., None] * city_col
        for wx, wy, c, flick, f, ph in wins:
            on = 1.0 if not flick else 0.5 + 0.5 * math.sin(TAU * f * t + ph)
            img[wy:wy + 8, wx:wx + 6] += rgb(c) * 0.55 * on
        layer = np.zeros_like(img)
        for bx, by, r, c, f, ph in bokeh:
            splat(layer, bx, by, bokeh_spr[int(r)], c, 0.16 + 0.08 * math.sin(TAU * f * t + ph))
        img += layer
        # rain: each drop falls m screen-heights per loop (periodic), slanted by wind
        yy = (drops["y"] + drops["m"] * (RH + 40) * t) % (RH + 40) - 20   # whole laps per loop
        xx = (drops["x"] - 0.18 * yy) % RW
        for s in seg:
            points(img, xx - 0.18 * drops["l"] * s, yy - drops["l"] * s,
                   np.tile(rgb("c9d4f2"), (n, 1)), drops["a"] * (1 - s * 0.7))
        img = img * (1 - 0.25 * np.clip(grid(RH, RW)[1] - 0.6, 0, 1)[..., None])  # gentle bottom vignette
        return up(img)
    return render


def particles(P, dark):
    rng = np.random.default_rng(5 if dark else 6)
    if dark:
        bg = vgrad(RH, RW, [(0, rgb(P["crust"])), (1, rgb("221c35"))])
        palette = [P["mauve"], P["blue"], P["pink"], P["lavender"]]
        w = 0.55
    else:
        bg = vgrad(RH, RW, [(0, rgb("f2f0f8")), (1, rgb(P["crust"]))])
        palette = [P["mauve"], P["blue"], P["pink"], P["sky"]]
        w = 0.35
    n = 170
    pr = dict(x=rng.uniform(0, RW, n), y=rng.uniform(0, RH, n), m=rng.integers(1, 3, n),
              a=rng.uniform(8, 30, n), f=rng.integers(1, 3, n), p=rng.uniform(0, TAU, n),
              r=rng.integers(3, 11, n), c=[rgb(rng.choice(palette)) for _ in range(n)])
    sprs = {r: sprite(r, 1.6) for r in range(3, 11)}

    def render(t):
        img = bg.copy()
        for i in range(n):
            y = (pr["y"][i] - pr["m"][i] * (RH + 60) * t) % (RH + 60) - 30
            x = pr["x"][i] + pr["a"][i] * math.sin(TAU * pr["f"][i] * t + pr["p"][i])
            tw = 0.7 + 0.3 * math.sin(TAU * 2 * t + pr["p"][i])
            if dark:
                splat(img, x, y, sprs[int(pr["r"][i])], pr["c"][i], w * tw)
            else:
                s = sprs[int(pr["r"][i])]
                r = s.shape[0] // 2
                x0, y0 = int(x) - r, int(y) - r
                if 0 <= x0 and 0 <= y0 and x0 + s.shape[1] < RW and y0 + s.shape[0] < RH:
                    reg = img[y0:y0 + s.shape[0], x0:x0 + s.shape[1]]
                    a = s[..., None] * w * tw
                    reg[:] = reg * (1 - a) + pr["c"][i] * a
        return up(img)
    return render


def blobs(P, dark):
    rng = np.random.default_rng(7 if dark else 8)
    sw, sh = 640, 360
    X, Y = grid(sh, sw)
    if dark:
        base = vgrad(sh, sw, [(0, rgb(P["crust"])), (1, rgb(P["base"]))])
        cols = [P["mauve"], P["blue"], P["pink"], P["teal"], P["lavender"]]
        k = 0.42
    else:
        base = vgrad(sh, sw, [(0, rgb(P["base"])), (1, rgb(P["mantle"]))])
        cols = [P["mauve"], P["sky"], P["pink"], P["peach"], P["lavender"]]
        k = 0.30
    bl = [(rgb(c), rng.uniform(0.25, 0.75), rng.uniform(0.25, 0.75), rng.uniform(0.15, 0.3),
           rng.uniform(0.12, 0.3), int(rng.integers(1, 3)), int(rng.integers(1, 3)),
           rng.uniform(0, TAU), rng.uniform(0, TAU), rng.uniform(0.18, 0.3)) for c in cols]

    def render(t):
        img = base.copy()
        for col, cx, cy, ax, ay, fx, fy, px, py, r in bl:
            x = cx + ax * math.sin(TAU * fx * t + px)
            y = cy + ay * math.sin(TAU * fy * t + py)
            rr = r * (1 + 0.12 * math.sin(TAU * t + px))
            f = np.exp(-(((X - x) * 16 / 9) ** 2 + (Y - y) ** 2) / rr ** 2)[..., None]
            if dark:
                img = img + f * col * k
            else:
                img = img * (1 - f * k) + col * f * k
        chans = [Image.fromarray(np.ascontiguousarray(img[..., c]), mode="F").resize((W, H), Image.BICUBIC)
                 for c in range(3)]
        return np.stack([np.asarray(ch, np.float32) for ch in chans], axis=-1)
    return render


def minimal_orbit():
    P = MOCHA
    bg = up(vgrad(RH, RW, [(0, rgb(P["crust"])), (1, rgb(P["base"]))]))
    cx, cy, R = W * 0.5, H * 0.5, H * 0.3
    # static rings, supersampled for clean edges
    S = 2
    ring = Image.new("L", (W * S // 2, H * S // 2), 0)
    d = ImageDraw.Draw(ring)
    for k, rr in enumerate((0.6, 0.8, 1.0, 1.25)):
        r = R * rr * S / 2
        d.ellipse([cx * S / 2 - r, cy * S / 2 - r, cx * S / 2 + r, cy * S / 2 + r],
                  outline=90 if rr == 1.0 else 38, width=2 if rr == 1.0 else 1)
    rings = np.asarray(ring.resize((W, H), Image.BICUBIC), np.float32)[..., None] / 255
    base = bg + rings * rgb(P["lavender"]) * 0.5
    dot = sprite(10, 2.4)
    glow = sprite(70, 1.3)

    def render(t):
        img = base.copy()
        breathe = 0.5 + 0.5 * math.sin(TAU * t)
        splat(img, cx, cy, glow, rgb(P["mauve"]), 0.05 + 0.04 * breathe)
        for k in range(40):  # fading trail
            a = TAU * (t - k * 0.004)
            splat(img, cx + R * math.cos(a), cy + R * math.sin(a), dot, rgb(P["mauve"]), 0.9 * (1 - k / 40) ** 2)
        a2 = -TAU * 2 * t
        splat(img, cx + R * 0.6 * math.cos(a2), cy + R * 0.6 * math.sin(a2), dot, rgb(P["blue"]), 0.5)
        return img
    return render


def latte_waves():
    P = LATTE
    sw, sh = 640, 360
    X, Y = grid(sh, sw)
    base = vgrad(sh, sw, [(0, rgb("f3f2f8")), (1, rgb(P["crust"]))])
    xs = np.arange(W, dtype=np.float32) / W

    def render(t):
        img = base.copy()
        for col, cx, cy, r, f, ph in ((rgb("cba6f7"), 0.82, 0.25, 0.35, 1, 0.0),
                                      (rgb("99d1db"), 0.12, 0.8, 0.35, 1, 2.0),
                                      (rgb("ea76cb"), 0.5, 1.0, 0.3, 1, 4.0)):
            x = cx + 0.05 * math.sin(TAU * f * t + ph)
            y = cy + 0.04 * math.cos(TAU * f * t + ph)
            g = np.exp(-(((X - x) * 16 / 9) ** 2 + (Y - y) ** 2) / r ** 2)[..., None]
            img = img * (1 - g * 0.32) + col * g * 0.32
        chans = [Image.fromarray(np.ascontiguousarray(img[..., c]), mode="F").resize((W, H), Image.BICUBIC)
                 for c in range(3)]
        big = np.stack([np.asarray(ch, np.float32) for ch in chans], axis=-1)
        curves = []
        for k in range(7):
            yc = (H * (0.6 + k * 0.032)
                  + H * 0.045 * np.sin(TAU * xs * 0.9 + TAU * t + k * 0.55)
                  + H * 0.02 * np.sin(TAU * xs * 2.3 - TAU * 2 * t + k))
            curves.append(yc)
        tint = rgb(P["mauve"]) - big[H // 2, W // 2]  # pull towards mauve
        lines(big, curves, tint, 1.1, 0.16)
        return big
    return render


def latte_sun():
    sw, sh = 640, 360
    X, Y = grid(sh, sw)
    sky = vgrad(sh, sw, [(0, rgb("eceffa")), (0.62, rgb("f6efef")), (0.62001, rgb("e9e3ef")), (1, rgb("e3e6ef"))])
    clouds = ((0.1, 0.25, 0.2, 1), (0.55, 0.18, 0.25, 1), (0.8, 0.33, 0.16, 2))  # x, y, width, laps per loop

    def render(t):
        img = sky.copy()
        br = 1 + 0.04 * math.sin(TAU * t)
        d = np.sqrt(((X - 0.5) * 16 / 9) ** 2 + (Y - 0.5) ** 2)
        sun = np.clip((0.16 * br - d) / 0.004, 0, 1)[..., None]
        halo = np.exp(-(d / (0.32 * br)) ** 2)[..., None]
        img = img * (1 - halo * 0.25) + rgb("f9c6b9") * halo * 0.25
        k = np.clip((Y - 0.34) / 0.32, 0, 1)[..., None]                       # top -> bottom of the sun
        sun_col = rgb("fbd3a8") * (1 - k) + rgb("f5a3a8") * k                     # peach -> soft rose
        img = img * (1 - sun) + sun_col * sun
        horizon = (Y > 0.62).astype(np.float32)[..., None]
        shimmer = 0.5 + 0.5 * np.sin(TAU * (Y * 22 - 2 * t) + 2.0 * np.sin(TAU * (X * 3 + t)))
        refl = np.exp(-(((X - 0.5) * 7) ** 2)) * (Y > 0.62) * np.exp(-(Y - 0.62) * 3) * (0.55 + 0.45 * shimmer)
        img = img * (1 - horizon) + horizon * (img * 0.97 + rgb("f5a97f") * refl[..., None] * 0.12)
        for cx, cy, w, f in clouds:
            x = (cx + 1.4 * f * t) % 1.4 - 0.2       # wraps exactly once per lap
            c = np.exp(-(((X - x) / w) ** 2 + ((Y - cy) / (w * 0.18)) ** 2))[..., None]
            img = img * (1 - c * 0.5) + rgb("ffffff") * c * 0.5
        chans = [Image.fromarray(np.ascontiguousarray(img[..., c]), mode="F").resize((W, H), Image.BICUBIC)
                 for c in range(3)]
        return np.stack([np.asarray(ch, np.float32) for ch in chans], axis=-1)
    return render


STYLES = {
    "mocha-nightsky":   (mocha_nightsky, "Night sky: twinkling stars, nebula, shooting star, crescent moon"),
    "mocha-aurora":     (lambda: aurora(MOCHA, True), "Aurora ribbons over a starry sky"),
    "mocha-lofi-rain":  (lofi_rain, "Lofi rain over a night city with bokeh lights"),
    "mocha-particles":  (lambda: particles(MOCHA, True), "Glowing particles drifting upward"),
    "mocha-blobs":      (lambda: blobs(MOCHA, True), "Slow morphing gradient blobs (dark)"),
    "mocha-orbit":      (minimal_orbit, "Minimal: a dot orbiting faint rings"),
    "latte-waves":      (latte_waves, "Minimal silky lines over pastel glows (light default)"),
    "latte-aurora":     (lambda: aurora(LATTE, False), "Pastel aurora ribbons (light)"),
    "latte-blobs":      (lambda: blobs(LATTE, False), "Slow morphing pastel blobs (light)"),
    "latte-particles":  (lambda: particles(LATTE, False), "Floating pastel particles (light)"),
    "latte-sun":        (latte_sun, "Minimal: breathing sun over still water, drifting clouds"),
}

# Fixed triangular dither (±1.5 levels, identical every frame so it costs almost
# nothing to encode) hides 8-bit banding in dark gradients.
_DITHER = None


def to_u8(img):
    global _DITHER
    if _DITHER is None:
        rng = np.random.default_rng(0)
        _DITHER = ((rng.uniform(-0.75, 0.75, (H, W, 1)) + rng.uniform(-0.75, 0.75, (H, W, 1))) / 255).astype(np.float32)
    return np.clip((img + _DITHER) * 255 + 0.5, 0, 255).astype(np.uint8)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("style", nargs="?")
    ap.add_argument("out", nargs="?")
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--seconds", type=float, default=12)
    ap.add_argument("--fps", type=int, default=30)
    ap.add_argument("--crf", type=int, default=20)
    ap.add_argument("--preview", type=float, help="write a single PNG at this point of the loop (0..1)")
    a = ap.parse_args()

    if a.list or not a.style:
        for k, (_, d) in STYLES.items():
            print(f"{k:18} {d}")
        return
    render = STYLES[a.style][0]()

    if a.preview is not None:
        Image.fromarray(to_u8(render(a.preview))).save(a.out)
        return

    n = int(a.seconds * a.fps)
    ff = subprocess.Popen([
        "ffmpeg", "-loglevel", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24",
        "-s", f"{W}x{H}", "-r", str(a.fps), "-i", "-",
        # Full-range colour + "grain" tuning keep the dither, so dark gradients stay smooth.
        # One keyframe per loop: the static dither is stored once.
        "-vf", "scale=out_range=pc", "-color_range", "pc",
        "-c:v", "libx264", "-preset", "slow", "-crf", str(a.crf), "-tune", "grain",
        "-pix_fmt", "yuv420p", "-profile:v", "high", "-g", str(n),
        "-movflags", "+faststart", "-an", a.out], stdin=subprocess.PIPE)
    for i in range(n):
        ff.stdin.write(to_u8(render(i / n)).tobytes())
        if i % 30 == 0:
            print(f"\r{a.style}: {i}/{n}", end="", file=sys.stderr, flush=True)
    ff.stdin.close()
    ff.wait()
    print(f"\r{a.style}: done      ", file=sys.stderr)


if __name__ == "__main__":
    main()

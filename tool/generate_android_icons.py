#!/usr/bin/env python3
"""Generate Nasab's Android launcher icons from the owner's source icon.

The owner's source icon (assets/icon.png when present, otherwise the single
assets/icon.jpg) is a square artwork with a purple gradient background and a
bright green/cream/yellow emblem. This script keeps the source untouched and
writes:

* legacy mipmap-*/ic_launcher.png (API 24-25, 48dp base),
* adaptive icon layers in drawable-* (mdpi..xxxhdpi, 108dp canvas):
  - ic_launcher_background.png: smooth full-bleed background reconstructed
    from the source background with a degree-8 2D polynomial fit,
  - ic_launcher_foreground.png: the emblem with an alpha matte, placed inside
    the 66dp circular safe zone,
  - ic_launcher_monochrome.png: the same emblem silhouette for themed icons,
* mipmap-anydpi-v26/ic_launcher.xml wiring the adaptive layers,
* docs/icon-previews/adaptive-{circle,square,rounded-square}.png mask previews
  rendered from the generated xxxhdpi resources.

Requirements (already available in the project environment):
  Python 3.10+, Pillow, numpy.

Usage (from any directory):
  python tool/generate_android_icons.py
"""

from __future__ import annotations

import hashlib
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"
RES = ROOT / "android" / "app" / "src" / "main" / "res"
PREVIEWS = ROOT / "docs" / "icon-previews"

DENSITIES = {
    "mdpi": 1.0,
    "hdpi": 1.5,
    "xhdpi": 2.0,
    "xxhdpi": 3.0,
    "xxxhdpi": 4.0,
}
LEGACY_DP = 48
ADAPTIVE_DP = 108
SAFE_RADIUS_DP = 33.0  # 66dp diameter safe zone inside the 108dp canvas

# The source background is purple: G/B stays around 0.41-0.52 including the
# soft drop shadow, while every emblem colour (cream, green, mint, yellow,
# orange) has G/B >= 1.0. The ratio separates the emblem from both the
# background and its shadow, and ramps linearly across antialiased edges.
BG_SAMPLE_MIN_R = 96.0
BG_SAMPLE_MIN_G = 80.0
BG_CHROMA_MAX = 0.57
FG_CHROMA_MIN = 1.0
ALPHA_FLOOR = 0.035
BG_POLY_DEGREE = 8

PREVIEW_SIZE = 512
PREVIEW_ICON_SIZE = 384
PREVIEW_BG = (236, 233, 225, 255)


def poly_terms(degree: int) -> list[tuple[int, int]]:
    return [
        (i, j)
        for i in range(degree + 1)
        for j in range(degree + 1 - i)
    ]


def design_matrix(u: np.ndarray, v: np.ndarray, terms: list[tuple[int, int]]) -> np.ndarray:
    return np.stack([(u ** i) * (v ** j) for i, j in terms], axis=1)


def find_source() -> Path:
    """Prefer assets/icon.png, otherwise accept the single obvious replacement."""
    preferred = ASSETS / "icon.png"
    if preferred.is_file():
        return preferred
    alternatives = sorted(
        p for p in ASSETS.iterdir() if p.is_file() and p.suffix.lower() in {".jpg", ".jpeg"}
    )
    if len(alternatives) == 1:
        return alternatives[0]
    raise SystemExit(
        "expected assets/icon.png or a single assets/icon.jpg; "
        f"found {[str(p.relative_to(ROOT)) for p in alternatives] or 'nothing'}"
    )


def emerald_ratio(rgb: np.ndarray) -> np.ndarray:
    """Green/blue ratio: ~0.45 on purple background, >=1 on the emblem."""
    green = rgb[:, :, 1]
    blue = np.maximum(rgb[:, :, 2], 1.0)
    return green / blue


def background_sample_mask(rgb: np.ndarray) -> np.ndarray:
    red = rgb[:, :, 0]
    green = rgb[:, :, 1]
    ratio = emerald_ratio(rgb)
    pure = (
        (red > BG_SAMPLE_MIN_R)
        & (green > BG_SAMPLE_MIN_G)
        & (ratio < BG_CHROMA_MAX)
    )
    eroded = Image.fromarray((pure * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(15))
    return np.asarray(eroded) > 0


def fit_background(rgb: np.ndarray) -> tuple[np.ndarray, list[tuple[int, int]]]:
    """Fit a smooth background model from pixels far from the emblem and shadow."""
    h, w, _ = rgb.shape
    mask = background_sample_mask(rgb)
    ys, xs = np.where(mask)
    if len(xs) < 1000:
        raise SystemExit("could not find enough clean background samples")
    step = max(1, len(xs) // 160_000)
    xs_s, ys_s = xs[::step], ys[::step]
    u = xs_s / (w - 1) * 2.0 - 1.0
    v = ys_s / (h - 1) * 2.0 - 1.0
    terms = poly_terms(BG_POLY_DEGREE)
    matrix = design_matrix(u, v, terms)
    values = rgb[ys_s, xs_s].astype(np.float64)
    coef, *_ = np.linalg.lstsq(matrix, values, rcond=None)
    residual = np.abs(matrix @ coef - values)
    print(
        f"background fit: degree {BG_POLY_DEGREE}, {len(xs_s)} samples, "
        f"mean abs error {residual.mean(axis=0).round(3)}"
    )
    return coef, terms


def eval_background(
    coef: np.ndarray,
    terms: list[tuple[int, int]],
    width: int,
    height: int,
) -> np.ndarray:
    u = np.linspace(-1.0, 1.0, width)
    v = np.linspace(-1.0, 1.0, height)
    uu, vv = np.meshgrid(u, v)
    out = np.zeros((height, width, 3), dtype=np.float64)
    for (i, j), channel_coef in zip(terms, coef):
        out += ((uu ** i) * (vv ** j))[:, :, None] * channel_coef
    return np.clip(out, 0.0, 255.0)


def extract_foreground(
    rgb: np.ndarray,
    bg_fit: np.ndarray,
) -> tuple[np.ndarray, np.ndarray]:
    """Return un-premultiplied emblem colours and alpha matte on the full source."""
    ratio = emerald_ratio(rgb)
    bg_ratio = emerald_ratio(bg_fit)
    interior_ratio = np.where(ratio >= FG_CHROMA_MIN, ratio, 0.0).astype(np.float32)
    local_fg_ratio = (
        np.asarray(
            Image.fromarray(interior_ratio).filter(ImageFilter.MaxFilter(9)),
            dtype=np.float64,
        )
    )
    denom = local_fg_ratio - bg_ratio
    alpha = np.zeros_like(ratio)
    valid = denom > 0.1
    alpha[valid] = (ratio[valid] - bg_ratio[valid]) / denom[valid]
    alpha = np.clip(alpha, 0.0, 1.0)
    alpha[ratio >= FG_CHROMA_MIN] = 1.0
    alpha[alpha < ALPHA_FLOOR] = 0.0

    fg_rgb = rgb.astype(np.float64).copy()
    partial = (alpha > 0.0) & (alpha < 1.0)
    estimate = (
        rgb.astype(np.float64) - (1.0 - alpha[:, :, None]) * bg_fit
    ) / np.maximum(alpha[:, :, None], 1e-6)
    reliable = partial & (alpha >= 0.2)
    fg_rgb[reliable] = np.clip(estimate[reliable], 0.0, 255.0)

    # Low-alpha edge pixels borrow the nearest interior colour instead of
    # amplifying noise by dividing by a tiny alpha value.
    known = alpha >= 1.0
    known_rgb = rgb.astype(np.float64).copy()
    remaining = partial & ~reliable
    for _ in range(12):
        if not remaining.any():
            break
        acc = np.zeros_like(known_rgb)
        count = np.zeros(known.shape, dtype=np.float64)
        source_rgb = np.where(known[:, :, None], known_rgb, 0.0)
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                if dx == 0 and dy == 0:
                    continue
                shifted_rgb = np.roll(np.roll(source_rgb, dy, axis=0), dx, axis=1)
                shifted_known = np.roll(np.roll(known, dy, axis=0), dx, axis=1)
                acc += shifted_rgb * shifted_known[:, :, None]
                count += shifted_known
        can_fill = remaining & (count > 0)
        fg_rgb[can_fill] = acc[can_fill] / count[can_fill, None]
        known_rgb[can_fill] = fg_rgb[can_fill]
        known = known | can_fill
        remaining = remaining & ~can_fill
    leftover = partial & ~known
    if leftover.any():
        fg_rgb[leftover] = np.clip(estimate[leftover], 0.0, 255.0)
    fg_rgb[alpha == 0.0] = 0.0
    return fg_rgb, alpha


def convex_hull(points: np.ndarray) -> np.ndarray:
    pts = sorted(map(tuple, points))

    def cross(o: tuple[float, float], a: tuple[float, float], b: tuple[float, float]) -> float:
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])

    lower: list[tuple[float, float]] = []
    for p in pts:
        while len(lower) >= 2 and cross(lower[-2], lower[-1], p) <= 0:
            lower.pop()
        lower.append(p)
    upper: list[tuple[float, float]] = []
    for p in reversed(pts):
        while len(upper) >= 2 and cross(upper[-2], upper[-1], p) <= 0:
            upper.pop()
        upper.append(p)
    return np.array(lower[:-1] + upper[:-1], dtype=np.float64)


def _circle_from_two(a: np.ndarray, b: np.ndarray) -> tuple[np.ndarray, float]:
    center = (a + b) / 2.0
    return center, float(np.linalg.norm(a - center))


def _circle_from_three(a: np.ndarray, b: np.ndarray, c: np.ndarray) -> tuple[np.ndarray, float]:
    ax, ay = a
    bx, by = b
    cx, cy = c
    d = 2.0 * (ax * (by - cy) + bx * (cy - ay) + cx * (ay - by))
    if abs(d) < 1e-12:
        return max(
            [_circle_from_two(a, b), _circle_from_two(a, c), _circle_from_two(b, c)],
            key=lambda item: item[1],
        )
    ux = (
        (ax * ax + ay * ay) * (by - cy)
        + (bx * bx + by * by) * (cy - ay)
        + (cx * cx + cy * cy) * (ay - by)
    ) / d
    uy = (
        (ax * ax + ay * ay) * (cx - bx)
        + (bx * bx + by * by) * (ax - cx)
        + (cx * cx + cy * cy) * (bx - ax)
    ) / d
    center = np.array([ux, uy])
    return center, float(np.linalg.norm(a - center))


def minimum_enclosing_circle(points: np.ndarray) -> tuple[np.ndarray, float]:
    rng = random.Random(1)
    pts = [np.array(p, dtype=np.float64) for p in points]
    rng.shuffle(pts)
    center = pts[0].copy()
    radius = 0.0
    for i, p in enumerate(pts):
        if np.linalg.norm(p - center) <= radius + 1e-9:
            continue
        center = p.copy()
        radius = 0.0
        for j in range(i):
            q = pts[j]
            if np.linalg.norm(q - center) <= radius + 1e-9:
                continue
            center, radius = _circle_from_two(p, q)
            for k in range(j):
                s = pts[k]
                if np.linalg.norm(s - center) <= radius + 1e-9:
                    continue
                center, radius = _circle_from_three(p, q, s)
    return center, radius


def foreground_geometry(alpha: np.ndarray) -> dict[str, object]:
    """Compute the optical centre and radius used for the 66dp safe zone."""
    mask = alpha > 0.5
    ys, xs = np.where(mask)
    pts: list[tuple[int, int]] = []
    for y in range(0, mask.shape[0], 2):
        row = np.where(mask[y])[0]
        if len(row):
            pts.extend([(int(row[0]), y), (int(row[-1]), y)])
    for x in range(0, mask.shape[1], 2):
        col = np.where(mask[:, x])[0]
        if len(col):
            pts.extend([(x, int(col[0])), (x, int(col[-1]))])
    points = np.unique(np.array(pts, dtype=np.float64), axis=0)
    hull = convex_hull(points)
    mec_center, mec_radius = minimum_enclosing_circle(hull)
    bbox_cx = (float(xs.min()) + float(xs.max())) / 2.0
    bbox_cy = (float(ys.min()) + float(ys.max())) / 2.0
    # Midway between the bounding-box centre and the enclosing-circle centre
    # keeps the artwork balanced under both circular and square launcher masks.
    optical = np.array([bbox_cx, (bbox_cy + float(mec_center[1])) / 2.0])
    radius = float(np.sqrt(((hull - optical) ** 2).sum(axis=1)).max())
    return {
        "optical": optical,
        "radius": radius,
        "mec_center": mec_center,
        "mec_radius": mec_radius,
        "bbox": (int(xs.min()), int(xs.max()), int(ys.min()), int(ys.max())),
    }


def transform_layer(
    fg_rgb: np.ndarray,
    alpha: np.ndarray,
    optical: np.ndarray,
    safe_radius_src: float,
    out_size: int,
) -> tuple[np.ndarray, np.ndarray]:
    """Scale the emblem around the optical centre into an out_size square layer."""
    h, w = alpha.shape
    cx, cy = float(optical[0]), float(optical[1])
    radius_px = SAFE_RADIUS_DP * (out_size / ADAPTIVE_DP)
    scale = radius_px / safe_radius_src
    half = (out_size / 2.0) / scale

    rx, ry = round(cx), round(cy)
    shift_x, shift_y = cx - rx, cy - ry
    pad = int(math.ceil(max(half, cx, cy, w - cx, h - cy))) + 4
    ix, iy = pad - rx, pad - ry
    pad_size = pad * 2
    box = (pad + shift_x - half, pad + shift_y - half, pad + shift_x + half, pad + shift_y + half)

    channels = [
        alpha.astype(np.float32),
        (fg_rgb[:, :, 0] * alpha).astype(np.float32),
        (fg_rgb[:, :, 1] * alpha).astype(np.float32),
        (fg_rgb[:, :, 2] * alpha).astype(np.float32),
    ]
    resized: list[np.ndarray] = []
    for channel in channels:
        canvas = np.zeros((pad_size, pad_size), dtype=np.float32)
        canvas[iy : iy + h, ix : ix + w] = channel
        resized.append(
            np.asarray(
                Image.fromarray(canvas).resize(
                    (out_size, out_size), Image.Resampling.LANCZOS, box=box
                ),
                dtype=np.float64,
            )
        )
    out_alpha = np.clip(resized[0], 0.0, 1.0)
    out_alpha[out_alpha < 0.5 / 255.0] = 0.0
    out_rgb = np.zeros((out_size, out_size, 3), dtype=np.float64)
    nonzero = out_alpha > 0.0
    for k in range(3):
        channel = np.zeros_like(out_alpha)
        channel[nonzero] = resized[k + 1][nonzero] / out_alpha[nonzero]
        out_rgb[:, :, k] = np.clip(channel, 0.0, 255.0)
    return out_rgb, out_alpha


def rgba_image(rgb: np.ndarray, alpha: np.ndarray) -> Image.Image:
    arr = np.zeros(rgb.shape[:2] + (4,), dtype=np.uint8)
    arr[:, :, :3] = np.uint8(np.round(np.clip(rgb, 0.0, 255.0)))
    arr[:, :, 3] = np.uint8(np.round(np.clip(alpha, 0.0, 1.0) * 255.0))
    return Image.fromarray(arr)


def save_png(image: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path, format="PNG", optimize=True)


def render_preview(crop: Image.Image, mask_kind: str, path: Path) -> None:
    """Render a launcher-mask preview from the 72dp visible crop (xxxhdpi)."""
    supersample = 4
    size = PREVIEW_SIZE * supersample
    icon_size = PREVIEW_ICON_SIZE * supersample
    canvas = Image.new("RGBA", (size, size), PREVIEW_BG)
    icon = crop.resize((icon_size, icon_size), Image.Resampling.LANCZOS).convert("RGBA")
    mask = Image.new("L", (icon_size, icon_size), 0)
    draw = ImageDraw.Draw(mask)
    if mask_kind == "circle":
        draw.ellipse((0, 0, icon_size - 1, icon_size - 1), fill=255)
    elif mask_kind == "square":
        draw.rectangle((0, 0, icon_size - 1, icon_size - 1), fill=255)
    elif mask_kind == "rounded-square":
        draw.rounded_rectangle(
            (0, 0, icon_size - 1, icon_size - 1),
            radius=int(icon_size * 0.22),
            fill=255,
        )
    else:
        raise ValueError(f"unknown mask kind: {mask_kind}")

    pos = ((size - icon_size) // 2, (size - icon_size) // 2)
    shadow_mask = Image.new("L", (size, size), 0)
    shadow_mask.paste(mask.point(lambda p: int(p * 0.22)), (pos[0], pos[1] + 4 * supersample))
    shadow_mask = shadow_mask.filter(ImageFilter.GaussianBlur(5 * supersample))
    shadow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    shadow.putalpha(shadow_mask)
    canvas = Image.alpha_composite(canvas, shadow)

    layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    layer.paste(icon, pos, mask)
    canvas = Image.alpha_composite(canvas, layer)
    save_png(canvas.resize((PREVIEW_SIZE, PREVIEW_SIZE), Image.Resampling.LANCZOS).convert("RGB"), path)


def main() -> None:
    source = find_source()
    source_bytes = source.read_bytes()
    src = Image.open(source).convert("RGB")
    w, h = src.size
    if w != h:
        raise SystemExit(f"expected a square source icon, got {w}x{h}")
    print(
        f"source: {source.relative_to(ROOT).as_posix()} {w}x{h} "
        f"sha256={hashlib.sha256(source_bytes).hexdigest().upper()}"
    )

    rgb = np.asarray(src).astype(np.float64)
    bg_coef, bg_terms = fit_background(rgb)
    bg_full = eval_background(bg_coef, bg_terms, w, h)
    fg_rgb, alpha = extract_foreground(rgb, bg_full)
    geometry = foreground_geometry(alpha)
    optical = geometry["optical"]
    safe_radius_src = geometry["radius"]
    print(
        f"emblem bbox={geometry['bbox']} mec={geometry['mec_center'].round(2)}"
        f"/{geometry['mec_radius']:.2f}px optical={optical.round(2)} "
        f"safe-radius={safe_radius_src:.2f}px -> {SAFE_RADIUS_DP:.0f}dp"
    )

    # Legacy launcher icons (48dp base) for API 24-25.
    for density, factor in DENSITIES.items():
        px = int(round(LEGACY_DP * factor))
        legacy = src.resize((px, px), Image.Resampling.LANCZOS)
        save_png(legacy, RES / f"mipmap-{density}" / "ic_launcher.png")

    # Adaptive icon layers (108dp canvas) for API 26+.
    for density, factor in DENSITIES.items():
        px = int(round(ADAPTIVE_DP * factor))
        bg = eval_background(bg_coef, bg_terms, px, px)
        bg_img = Image.fromarray(np.uint8(np.round(bg)))
        save_png(bg_img, RES / f"drawable-{density}" / "ic_launcher_background.png")

        out_rgb, out_alpha = transform_layer(
            fg_rgb, alpha, optical, safe_radius_src, px
        )
        fg_img = rgba_image(out_rgb, out_alpha)
        save_png(fg_img, RES / f"drawable-{density}" / "ic_launcher_foreground.png")

        mono_img = rgba_image(np.full_like(out_rgb, 255.0), out_alpha)
        save_png(mono_img, RES / f"drawable-{density}" / "ic_launcher_monochrome.png")

    adaptive_xml = (
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@drawable/ic_launcher_background" />\n'
        '    <foreground android:drawable="@drawable/ic_launcher_foreground" />\n'
        '    <monochrome android:drawable="@drawable/ic_launcher_monochrome" />\n'
        "</adaptive-icon>\n"
    )
    xml_path = RES / "mipmap-anydpi-v26" / "ic_launcher.xml"
    xml_path.parent.mkdir(parents=True, exist_ok=True)
    xml_path.write_text(adaptive_xml, encoding="utf-8")

    # Mask previews use the generated xxxhdpi resources, cropped to the 72dp
    # visible viewport of the adaptive icon (central 288px of 432px).
    bg_xxx = Image.open(RES / "drawable-xxxhdpi" / "ic_launcher_background.png").convert("RGBA")
    fg_xxx = Image.open(RES / "drawable-xxxhdpi" / "ic_launcher_foreground.png").convert("RGBA")
    bg_xxx.alpha_composite(fg_xxx)
    margin = int((ADAPTIVE_DP * DENSITIES["xxxhdpi"] - 72 * DENSITIES["xxxhdpi"]) / 2)
    crop = bg_xxx.crop((margin, margin, bg_xxx.width - margin, bg_xxx.height - margin))
    for kind, name in [
        ("circle", "adaptive-circle.png"),
        ("square", "adaptive-square.png"),
        ("rounded-square", "adaptive-rounded-square.png"),
    ]:
        render_preview(crop, kind, PREVIEWS / name)

    print(
        f"wrote 5 legacy mipmaps, 15 adaptive drawables, {xml_path.relative_to(ROOT)}, "
        f"and 3 previews"
    )


if __name__ == "__main__":
    main()

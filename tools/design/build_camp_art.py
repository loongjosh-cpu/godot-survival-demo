"""Unified pixel-art post-processing pipeline for Survivor Camp assets.

Enforces:
1. Clean #FF00FF chroma-key removal (including interior cutouts under table legs / canopies) + magenta despill.
2. Exact 1:1 logical world-pixel grid alignment (eliminating Mixels alongside the 44px protagonist).
3. Post-apocalyptic color-grading & 16-bit cel-cluster quantization.
4. Consistent 1px visual-hierarchy outlines:
   - Characters (NPC): deep charcoal outline (#141716) matching PixelSprite protagonist.
   - Props / Tents / Stalls: 1px adaptive darkened-local-hue outline (0.36x) so characters pop in front of props,
     and props pop cleanly against dual-grid roads, concrete paving, and grass.
5. Copies raw sources to D-drive workspace with SHA256 manifest before cleaning up temporary C-drive files.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import shutil
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def remove_magenta_chroma(img: Image.Image) -> np.ndarray:
    """Return RGBA uint8 array with #FF00FF background (outer + interior cutouts) removed and despilled."""
    rgba = np.array(img.convert("RGBA"), dtype=np.int16)
    r, g, b = rgba[:, :, 0], rgba[:, :, 1], rgba[:, :, 2]

    # Sample corner color to adapt to slight generator tint around #FF00FF
    corners = np.vstack([rgba[0:8, 0:8].reshape(-1, 4), rgba[-8:, -8:].reshape(-1, 4)])
    bg_r, bg_g, bg_b = np.median(corners[:, :3], axis=0)

    dist_bg = np.sqrt((r - bg_r) ** 2 + (g - bg_g) ** 2 + (b - bg_b) ** 2)
    magenta_dom = np.minimum(r, b) - g

    # Strong chroma mask catches both outer background and enclosed #FF00FF holes
    is_bg = (dist_bg < 88) | ((r > 145) & (b > 135) & (g < 120) & (magenta_dom > 55))
    rgba[is_bg, 3] = 0

    # Strip 1-2px JPEG magenta anti-aliased fringe adjacent to transparent pixels
    for _ in range(2):
        alpha_zero = rgba[:, :, 3] == 0
        padded = np.pad(alpha_zero, 1, mode="constant", constant_values=True)
        near_bg = (
            padded[:-2, 1:-1] | padded[2:, 1:-1] | padded[1:-1, :-2] | padded[1:-1, 2:]
            | padded[:-2, :-2] | padded[:-2, 2:] | padded[2:, :-2] | padded[2:, 2:]
        )
        r, g, b = rgba[:, :, 0], rgba[:, :, 1], rgba[:, :, 2]
        fringe_kill = near_bg & (rgba[:, :, 3] > 0) & ((np.minimum(r, b) - g) > 30) & (b > 95)
        rgba[fringe_kill, 3] = 0

    # Despill any subtle residual magenta cast on remaining boundary pixels
    alpha_zero = rgba[:, :, 3] == 0
    padded = np.pad(alpha_zero, 1, mode="constant", constant_values=True)
    near_bg = (
        padded[:-2, 1:-1] | padded[2:, 1:-1] | padded[1:-1, :-2] | padded[1:-1, 2:]
    ) & (rgba[:, :, 3] > 0)
    r, g, b = rgba[:, :, 0], rgba[:, :, 1], rgba[:, :, 2]
    spill = near_bg & ((np.minimum(r, b) - g) > 12)
    rgba[spill, 2] = np.minimum(b[spill], np.maximum(g[spill] + 8, (r[spill] * 7) // 10))
    rgba[spill, 0] = np.minimum(r[spill], np.maximum(g[spill] + 18, (r[spill] * 8) // 10))

    # Remove tiny disconnected floating dust components (< 16 source pixels)
    fg = rgba[:, :, 3] > 0
    visited = np.zeros_like(fg, dtype=bool)
    h, w = fg.shape
    for y in range(h):
        for x in range(w):
            if fg[y, x] and not visited[y, x]:
                comp = []
                q = deque([(y, x)])
                visited[y, x] = True
                while q:
                    cy, cx = q.popleft()
                    comp.append((cy, cx))
                    for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
                        if 0 <= ny < h and 0 <= nx < w and fg[ny, nx] and not visited[ny, nx]:
                            visited[ny, nx] = True
                            q.append((ny, nx))
                if len(comp) < 18:
                    for cy, cx in comp:
                        rgba[cy, cx, 3] = 0

    rgba[:, :, :3] = np.clip(rgba[:, :, :3], 0, 255)
    return rgba.astype(np.uint8)


def grade_apocalyptic_palette(rgba: np.ndarray, quant_step: int = 10) -> np.ndarray:
    """Harmonize saturation, shadow tint, and cel-cluster quantization while preserving warm fire/lantern glow."""
    out = rgba.copy().astype(np.float32)
    mask = out[:, :, 3] > 127
    if not np.any(mask):
        return rgba

    rgb = out[:, :, :3]
    lum = 0.299 * rgb[:, :, 0] + 0.587 * rgb[:, :, 1] + 0.114 * rgb[:, :, 2]

    # Detect warm emissive pixels (campfire flames, lantern glass, medical red cross)
    warm_glow = (rgb[:, :, 0] > 155) & (rgb[:, :, 0] - rgb[:, :, 2] > 55)

    # Desaturate non-glow pixels slightly (0.86) and nudge dark shadows toward muted olive-slate
    sat = np.where(warm_glow, 0.96, 0.86)[:, :, None]
    rgb = lum[:, :, None] + (rgb - lum[:, :, None]) * sat

    shadow_weight = np.clip((95.0 - lum) / 95.0, 0.0, 1.0)
    rgb[:, :, 1] += shadow_weight * 2.5
    rgb[:, :, 2] += shadow_weight * 1.5

    # Crisp 16-bit cel-cluster quantization
    rgb = np.round(rgb / quant_step) * quant_step

    # Post-downsample magenta despill: clamp any purple/pink boundary tint (R>G and B>G) to neutral warm wood/iron
    purple_cast = mask & (rgb[:, :, 2] > rgb[:, :, 1] + 8) & (rgb[:, :, 0] > rgb[:, :, 1] + 10)
    rgb[purple_cast, 2] = rgb[purple_cast, 1]
    rgb[purple_cast, 0] = np.minimum(rgb[purple_cast, 0], rgb[purple_cast, 1] + 24)

    out[:, :, :3] = np.clip(rgb, 0, 255)
    out[:, :, 3] = np.where(mask, 255, 0)
    return out.astype(np.uint8)


def crop_tight(rgba: np.ndarray) -> np.ndarray:
    ys, xs = np.where(rgba[:, :, 3] > 127)
    if len(xs) == 0:
        return rgba
    return rgba[ys.min() : ys.max() + 1, xs.min() : xs.max() + 1]


def downsample_crisp(rgba: np.ndarray, max_w: int, max_h: int) -> np.ndarray:
    """Proportional downsample preserving crisp pixel edges and non-premultiplied RGB."""
    cropped = crop_tight(rgba)
    sh, sw = cropped.shape[:2]
    scale = min(max_w / sw, max_h / sh)
    tw = max(1, int(round(sw * scale)))
    th = max(1, int(round(sh * scale)))

    # Premultiply RGB before Box/Bilinear downsampling so transparent pixels never bleed color
    f = cropped.astype(np.float32)
    a = f[:, :, 3:4] / 255.0
    premul = np.concatenate([f[:, :, :3] * a, f[:, :, 3:4]], axis=2).astype(np.uint8)
    pil_pre = Image.fromarray(premul, mode="RGBA").resize((tw, th), Image.Resampling.BOX)
    arr = np.array(pil_pre, dtype=np.float32)

    alpha = arr[:, :, 3]
    fg = alpha >= 112.0
    out = np.zeros((th, tw, 4), dtype=np.uint8)
    safe_a = np.maximum(alpha[fg], 1.0)[:, None]
    rgb_unpre = np.clip(arr[fg, :3] * (255.0 / safe_a), 0, 255)
    out[fg, :3] = rgb_unpre.astype(np.uint8)
    out[fg, 3] = 255
    return out


def add_pixel_outline(rgba: np.ndarray, mode: str = "prop") -> np.ndarray:
    """Wrap 4-connected exterior silhouette in a 1px crisp pixel outline.

    mode == 'character': deep charcoal (#151817) matching PixelSprite protagonist.
    mode == 'prop': adaptive darkened local color (0.34x neighbor RGB), establishing clear hierarchy.
    """
    h, w = rgba.shape[:2]
    canvas = np.zeros((h + 2, w + 2, 4), dtype=np.uint8)
    canvas[1 : h + 1, 1 : w + 1] = rgba
    fg = canvas[:, :, 3] > 127

    # Also darken existing outermost interior pixels if they are too bright, preventing double-thick outlines
    out = canvas.copy()
    dirs = [(-1, 0), (1, 0), (0, -1), (0, 1)]
    for y in range(1, h + 1):
        for x in range(1, w + 1):
            if fg[y, x]:
                continue
            neighbors = []
            for dy, dx in dirs:
                if fg[y + dy, x + dx]:
                    neighbors.append(canvas[y + dy, x + dx, :3].astype(np.float32))
            if not neighbors:
                continue
            avg = np.mean(neighbors, axis=0)
            # Check if neighbor is ALREADY a dark outline pixel (lum < 48)
            lum = 0.299 * avg[0] + 0.587 * avg[1] + 0.114 * avg[2]
            if lum < 52:
                continue
            if mode == "character":
                out[y, x] = [21, 24, 23, 255]
            else:
                dark = np.clip(avg * 0.34, 18, 72).astype(np.uint8)
                out[y, x] = [dark[0], dark[1], dark[2], 255]
    return crop_tight(out)


def pad_bottom_center(rgba: np.ndarray, pad: int = 2) -> np.ndarray:
    h, w = rgba.shape[:2]
    out = np.zeros((h + pad * 2, w + pad * 2, 4), dtype=np.uint8)
    out[pad : pad + h, pad : pad + w] = rgba
    return out


def build_prop(src_path: Path, dst_path: Path, max_w: int, max_h: int) -> dict:
    raw = Image.open(src_path)
    matted = remove_magenta_chroma(raw)
    small = downsample_crisp(matted, max_w, max_h)
    graded = grade_apocalyptic_palette(small, quant_step=9)
    outlined = add_pixel_outline(graded, mode="prop")
    final = pad_bottom_center(outlined, pad=2)
    Image.fromarray(final, mode="RGBA").save(dst_path)
    body = crop_tight(final)
    return {
        "file": dst_path.name,
        "canvas": [int(final.shape[1]), int(final.shape[0])],
        "body": [int(body.shape[1]), int(body.shape[0])],
        "sha256": sha256_file(dst_path),
    }


def build_campfire_frames(src_path: Path, out_dir: Path, max_w: int = 68, max_h: int = 52) -> list[dict]:
    """Generate 3 subtle pixel-art campfire flicker frames from the stone-ring base."""
    raw = Image.open(src_path)
    matted = remove_magenta_chroma(raw)
    small = downsample_crisp(matted, max_w, max_h)
    graded = grade_apocalyptic_palette(small, quant_step=8)
    base = pad_bottom_center(add_pixel_outline(graded, mode="prop"), pad=3)

    h, w = base.shape[:2]
    records = []
    for idx in range(3):
        frame = base.copy()
        r, g, b, a = frame[:, :, 0], frame[:, :, 1], frame[:, :, 2], frame[:, :, 3]
        flame = (a > 0) & (r > 165) & (g > 75) & ((r.astype(np.int16) - b.astype(np.int16)) > 70)
        ys, xs = np.where(flame)
        if len(xs) > 0:
            top_y = ys.min()
            mid_y = int(np.percentile(ys, 55))
            if idx == 1:
                # Upper flame tip rises 1px and shifts 1px right with brighter core
                upper = flame & (np.arange(h)[:, None] <= mid_y)
                u_ys, u_xs = np.where(upper)
                for y, x in sorted(zip(u_ys, u_xs)):
                    if y - 1 >= 1 and x + (1 if y < top_y + 4 else 0) < w - 1:
                        nx = x + (1 if y < top_y + 4 else 0)
                        frame[y - 1, nx] = np.clip(
                            frame[y, x].astype(np.int16) + np.array([12, 16, 0, 0]), 0, 255
                        ).astype(np.uint8)
            elif idx == 2:
                # Upper flame leans 1px left and embers pulse subtly
                upper = flame & (np.arange(h)[:, None] <= mid_y)
                u_ys, u_xs = np.where(upper)
                for y, x in sorted(zip(u_ys, u_xs)):
                    nx = max(1, x - (1 if y < top_y + 5 else 0))
                    frame[y, nx] = np.clip(
                        frame[y, x].astype(np.int16) + np.array([6, -8, 0, 0]), 0, 255
                    ).astype(np.uint8)
        dst = out_dir / f"campfire-{idx}.png"
        Image.fromarray(frame, mode="RGBA").save(dst)
        records.append({"file": dst.name, "canvas": [w, h], "sha256": sha256_file(dst)})
    return records


def build_npc_frames(src_path: Path, out_dir: Path) -> list[dict]:
    """Place NPC on exact protagonist 96x88 canvas with feet at (48, 80) and 45px body height (4-frame idle)."""
    raw = Image.open(src_path)
    matted = remove_magenta_chroma(raw)
    small = downsample_crisp(matted, max_w=30, max_h=44)
    graded = grade_apocalyptic_palette(small, quant_step=8)
    sprite = crop_tight(add_pixel_outline(graded, mode="character"))

    sh, sw = sprite.shape[:2]
    # Protagonist spec: 96x88 canvas, feet anchor at (48, 80)
    cw, ch = 96, 88
    ax, ay = 48, 80
    x0 = ax - sw // 2
    y0 = ay - sh

    # Split line at waist (~60% down body) so boots/legs stay 100% locked while upper torso breathes
    waist_row = int(sh * 0.58)
    records = []
    # 4-frame gentle idle cycle: neutral -> inhale (-1y upper torso) -> micro-tend (+1x arm/bottle) -> neutral-exhale
    offsets = [(0, 0), (0, -1), (0, -1), (0, 0)]
    for idx, (dx, dy) in enumerate(offsets):
        canvas = np.zeros((ch, cw, 4), dtype=np.uint8)
        # Lower body anchored
        canvas[y0 + waist_row : y0 + sh, x0 : x0 + sw] = sprite[waist_row:sh, :]
        # Upper body with breathing offset
        uy = y0 + dy
        ux = x0 + dx
        upper = sprite[:waist_row + 1, :]
        uh = upper.shape[0]
        mask = upper[:, :, 3] > 0
        sub = canvas[uy : uy + uh, ux : ux + sw]
        sub[mask] = upper[mask]
        canvas[uy : uy + uh, ux : ux + sw] = sub

        if idx == 2:
            # Subtle 1px bottle-hand raise on right side (viewer's right) so idle feels alive
            hand_y0 = int(sh * 0.48)
            hand_y1 = int(sh * 0.78)
            hx0 = int(sw * 0.62)
            hand = sprite[hand_y0:hand_y1, hx0:sw].copy()
            hmask = hand[:, :, 3] > 0
            target_slice = canvas[y0 + hand_y0 - 1 : y0 + hand_y1 - 1, x0 + hx0 : x0 + sw]
            target_slice[hmask] = hand[hmask]

        dst = out_dir / f"npc-medic-idle-{idx}.png"
        Image.fromarray(canvas, mode="RGBA").save(dst)
        records.append({"file": dst.name, "canvas": [cw, ch], "feet": [ax, ay], "body": [sw, sh], "sha256": sha256_file(dst)})
    return records


def build_portrait(src_path: Path, dst_path: Path, size: int = 72) -> dict:
    raw = Image.open(src_path).convert("RGBA")
    arr = np.array(raw)
    h, w = arr.shape[:2]
    side = min(h, w)
    y0 = (h - side) // 2
    x0 = (w - side) // 2
    sq = Image.fromarray(arr[y0 : y0 + side, x0 : x0 + side], mode="RGBA").resize(
        (size, size), Image.Resampling.NEAREST
    )
    graded = grade_apocalyptic_palette(np.array(sq), quant_step=8)
    graded[:, :, 3] = 255
    # Crisp 1px inner dark border + muted olive-brass frame border
    graded[0, :] = [74, 82, 68, 255]
    graded[-1, :] = [42, 48, 40, 255]
    graded[:, 0] = [74, 82, 68, 255]
    graded[:, -1] = [42, 48, 40, 255]
    Image.fromarray(graded, mode="RGBA").save(dst_path)
    return {"file": dst_path.name, "canvas": [size, size], "sha256": sha256_file(dst_path)}


def repair_hospital_tree(hospital_tree: Path, dst_path: Path) -> dict:
    """Fix the white/light-gray background gap near the trunk in existing hospital/v1/tree.png."""
    arr = np.array(Image.open(hospital_tree).convert("RGBA"))
    r, g, b, a = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2], arr[:, :, 3]
    # Remove bright neutral white/gray unmasked background pixels (foliage is olive G >> B, trunk is dark brown R > B)
    neutral_light = (a > 0) & (r > 145) & (g > 145) & (b > 138) & (np.abs(r.astype(np.int16) - b.astype(np.int16)) < 22)
    arr[neutral_light, 3] = 0
    Image.fromarray(arr, mode="RGBA").save(dst_path)
    return {"file": dst_path.name, "canvas": [int(arr.shape[1]), int(arr.shape[0])], "sha256": sha256_file(dst_path)}


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--tent", required=True)
    parser.add_argument("--counter", required=True)
    parser.add_argument("--fire", required=True)
    parser.add_argument("--canopy", required=True)
    parser.add_argument("--npc", required=True)
    parser.add_argument("--portrait", required=True)
    parser.add_argument("--workspace", required=True)
    parser.add_argument("--cleanup-c-sources", action="store_true")
    args = parser.parse_args()

    ws = Path(args.workspace)
    out_dir = ws / "art-tests" / "expedition" / "art" / "camp"
    src_dir = out_dir / "source"
    src_dir.mkdir(parents=True, exist_ok=True)

    inputs = {
        "medical-tent-source": Path(args.tent),
        "medical-counter-source": Path(args.counter),
        "campfire-source": Path(args.fire),
        "salvage-canopy-source": Path(args.canopy),
        "npc-medic-world-source": Path(args.npc),
        "npc-medic-portrait-source": Path(args.portrait),
    }

    copied_sources = {}
    for key, c_path in inputs.items():
        d_copy = src_dir / f"{key}{c_path.suffix.lower()}"
        shutil.copy2(c_path, d_copy)
        c_hash = sha256_file(c_path)
        d_hash = sha256_file(d_copy)
        assert c_hash == d_hash, f"SHA256 mismatch copying {c_path}"
        copied_sources[key] = {"file": f"source/{d_copy.name}", "sha256": d_hash}
        if args.cleanup_c_sources and str(c_path).upper().startswith("C:"):
            os.remove(c_path)

    manifest = {
        "pipeline": "build_camp_art.py (1:1 world texel grid + adaptive 1px outline + apocalyptic LUT)",
        "sources": copied_sources,
        "assets": {},
    }

    # Export props at exact 1:1 world logical pixel dimensions
    manifest["assets"]["medical_tent"] = build_prop(
        src_dir / Path(copied_sources["medical-tent-source"]["file"]).name,
        out_dir / "medical-tent.png",
        max_w=172,
        max_h=124,
    )
    manifest["assets"]["medical_counter"] = build_prop(
        src_dir / Path(copied_sources["medical-counter-source"]["file"]).name,
        out_dir / "medical-counter.png",
        max_w=96,
        max_h=52,
    )
    manifest["assets"]["salvage_canopy"] = build_prop(
        src_dir / Path(copied_sources["salvage-canopy-source"]["file"]).name,
        out_dir / "salvage-canopy.png",
        max_w=156,
        max_h=122,
    )
    manifest["assets"]["campfire"] = build_campfire_frames(
        src_dir / Path(copied_sources["campfire-source"]["file"]).name,
        out_dir,
        max_w=64,
        max_h=48,
    )
    manifest["assets"]["npc_medic_idle"] = build_npc_frames(
        src_dir / Path(copied_sources["npc-medic-world-source"]["file"]).name,
        out_dir,
    )
    manifest["assets"]["npc_medic_portrait"] = build_portrait(
        src_dir / Path(copied_sources["npc-medic-portrait-source"]["file"]).name,
        out_dir / "npc-medic-portrait.png",
        size=72,
    )

    hosp_tree = ws / "art-tests" / "expedition" / "art" / "hospital" / "v1" / "tree.png"
    if hosp_tree.exists():
        manifest["assets"]["camp_tree"] = repair_hospital_tree(hosp_tree, out_dir / "camp-tree.png")

    (out_dir / "manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")
    print("Camp art build complete:", json.dumps(manifest["assets"], ensure_ascii=False))


if __name__ == "__main__":
    main()

"""Thread art build: key magenta masters to real alpha, scale by 320/740, crop to bbox.
Run: python3 tools/build_thread_art.py  (needs PIL + numpy). Reads docs/concept_art/threads/masters, writes assets/ui/thread.
"""
import json, os, sys
import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
MASTERS = os.path.normpath(os.path.join(HERE, "../docs/concept_art/threads/masters"))
OUT = os.path.normpath(os.path.join(HERE, "../assets/ui/thread"))
S = 320.0 / 740.0

PIECES = {
    "bubble": "thread_bubble_empty_slot_master_v02_no_hole.png",
    "glass": "thread_bubble_glass_highlights_master_v02_inset.png",
    "tassel": "thread_tassel_master_v01.png",
    "tie": "thread_tie_mark_master_v01.png",
    "rope": "thread_rope_segment_master_v01.png",
}
for st in ("loose", "ready", "undone"):
    for t in ("clean", "compromised", "broken"):
        v = "v02" if (st, t) == ("loose", "clean") else "v01"
        PIECES[f"ball_{st}_{t}"] = f"thread_ball_{st}_{t}_master_{v}.png"


def key(path):
    a = np.array(Image.open(path).convert("RGB")).astype(np.int32)
    mag = (np.abs(a[..., 0] - 255) < 16) & (a[..., 1] < 16) & (np.abs(a[..., 2] - 255) < 16)
    # pixels that lean magenta but are not keyed: would show as a halo
    lean = ((a[..., 0] - a[..., 1]) > 24) & ((a[..., 2] - a[..., 1]) > 24) & ~mag
    return a, ~mag, int(lean.sum())


def save_piece(name, grey, mask, bbox):
    x0, y0, w0, h0 = bbox
    g = grey[y0:y0 + h0, x0:x0 + w0].astype(np.float32)
    m = mask[y0:y0 + h0, x0:x0 + w0].astype(np.float32)
    pw, ph = max(1, round(w0 * S)), max(1, round(h0 * S))
    # resize premultiplied, then un-premultiply
    gp = Image.fromarray((g * m).astype(np.float32), mode="F").resize((pw, ph), Image.LANCZOS)
    ma = Image.fromarray(m, mode="F").resize((pw, ph), Image.LANCZOS)
    gp, ma = np.array(gp), np.clip(np.array(ma), 0, 1)
    gv = np.where(ma > 1e-4, gp / np.maximum(ma, 1e-4), 0)
    gv = np.clip(gv, 0, 255).astype(np.uint8)
    rgba = np.dstack([gv, gv, gv, (ma * 255 + 0.5).astype(np.uint8)])
    Image.fromarray(rgba, "RGBA").save(os.path.join(OUT, name + ".png"))
    return pw, ph


layout = {"S": S, "pieces": {}}
bubble_mask = None
for name, f in PIECES.items():
    a, mask, lean = key(os.path.join(MASTERS, f))
    ys, xs = np.where(mask)
    bbox = (int(xs.min()), int(ys.min()), int(xs.max() - xs.min() + 1), int(ys.max() - ys.min() + 1))
    grey = a[..., 1]  # masters are neutral grey; G is the channel least touched by magenta
    pw, ph = save_piece(name, grey, mask, bbox)
    layout["pieces"][name] = {"bbox": bbox, "px": [pw, ph], "lean_magenta_px": lean}
    if name == "bubble":
        bubble_mask, bubble_bbox = mask, bbox

# Interior mask: everything the outline encloses (flood fill the outside, invert).
# The outline ring itself is included; it is drawn over the tint.
img = Image.fromarray((bubble_mask * 255).astype(np.uint8), "L")
img = img.point(lambda v: 255 if v else 1)  # 255 = ink, 1 = background
ImageDraw.floodfill(img, (0, 0), 0)         # outside -> 0
inside = np.array(img) != 0
x0, y0, w0, h0 = bubble_bbox
grey = np.full(inside.shape, 255, np.uint8)
pw, ph = save_piece("interior", grey, inside, bubble_bbox)
layout["pieces"]["interior"] = {"bbox": list(bubble_bbox), "px": [pw, ph],
                                "area_native": int(inside.sum()), "ink_native": int(bubble_mask.sum())}

# Anchors from the preview page (native 1254 px canvas)
layout["bubble"] = {"cx": 626.5, "cy": 604.0, "icx": 625.5, "icy": 600.0,
                    "holeX": 626, "holeTop": 225.5, "holeBot": 977.0}
ys, xs = np.where(inside)
layout["bubble"]["interior_bbox_centre_measured"] = [float((xs.min() + xs.max()) / 2), float((ys.min() + ys.max()) / 2)]
json.dump(layout, open(os.path.join(OUT, "thread_layout.json"), "w"), indent=1)
print(json.dumps({k: v for k, v in layout["pieces"].items()}, indent=0)[:3000])
print(layout["bubble"])

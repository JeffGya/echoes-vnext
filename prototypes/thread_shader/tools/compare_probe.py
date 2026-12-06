"""Compare a probe screenshot with the preview page LUT. Usage: compare_probe.py shot.png lut.json"""
import sys, json, numpy as np
from PIL import Image
HERE = __import__("os").path.dirname(__import__("os").path.abspath(__file__))
ART = HERE + "/../art/"
shot = np.array(Image.open(sys.argv[1]).convert("RGB")).astype(int)
lut = json.load(open(sys.argv[2]))
cells = [("wisdom/clean", "ball_ready_clean", 10, 10), ("forgiveness/compromised", "ball_ready_compromised", 310, 10),
         ("humility/broken", "ball_ready_broken", 610, 10), ("grey(bubble outline cut)", "bubble", 10, 300)]
for name, art, ox, oy in cells:
    tex = np.array(Image.open(ART + art + ".png")).astype(int)
    h, w = tex.shape[:2]
    L = np.array(lut["grey" if name.startswith("grey") else name]).reshape(256, 3)
    exp = L[tex[..., 0]]
    got = shot[oy:oy + h, ox:ox + w]
    m = tex[..., 3] == 255
    d = np.abs(got - exp)[m]
    print(f"{name:28s} texels={m.sum():6d} maxdiff={d.max()} mean={d.mean():.3f} "
          f"share_diff>0={(d.max(axis=1) > 0).mean()*100:.2f}% share_diff>1={(d.max(axis=1) > 1).mean()*100:.2f}%")
    # fixed sample points: first texel of each stop value region
    for v in (10, 60, 133, 230):  # below cut, near shadow, mid, highlight
        idx = np.argwhere(m & (tex[..., 0] == v))
        if len(idx):
            y, x = idx[0]
            print(f"    value {v:3d} at ({x},{y}): godot={tuple(got[y,x])} preview={tuple(exp[y,x])}")

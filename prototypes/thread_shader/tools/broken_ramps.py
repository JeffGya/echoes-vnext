"""Band structure check: texture-level L* spread of each Ready ball after the ramp (outline excluded)."""
import json, sys, numpy as np
from PIL import Image
HERE = __import__("os").path.dirname(__import__("os").path.abspath(__file__))
pal = json.load(open(HERE + "/round2_palette_from_preview.json"))
def lin(c): c = c / 255.0; return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
def lstar(rgb):
    y = lin(rgb[..., 0]) * 0.2126 + lin(rgb[..., 1]) * 0.7152 + lin(rgb[..., 2]) * 0.0722
    return np.where(y > 0.008856, 116 * np.cbrt(y) - 16, 903.3 * y)
def hexrgb(h): return np.array([int(h[i:i+2], 16) for i in (1, 3, 5)], float)
def ramp(r, v):
    x = v / 255.0; a, b, c = r
    out = np.where(x[..., None] <= .12, a, np.where(x[..., None] <= .52, a + (b - a) * ((x[..., None] - .12) / .40), np.where(x[..., None] <= .90, b + (c - b) * ((x[..., None] - .52) / .38), c)))
    return out
tex = {t: np.array(Image.open(f"{HERE}/../art/ball_ready_{t}.png")).astype(int) for t in pal["tiers"]}
print("virtue       tier         ramp L*(shadow,mid,high)   ball L* p10  p50  p90   spread(p90-p10)  std")
for v in pal["virt"]:
    for t in pal["tiers"]:
        r = [hexrgb(h) for h in pal["new"][v][t]]
        T = tex[t]; m = (T[..., 3] == 255) & (T[..., 0] > 40)   # drop the outline
        L = lstar(ramp(r, T[..., 0][m]))
        rl = [lstar(c[None, :])[0] for c in r]
        p = np.percentile(L, [10, 50, 90])
        print(f"{v:12s} {t:12s} {rl[0]:5.1f} {rl[1]:5.1f} {rl[2]:5.1f}   {p[0]:5.1f} {p[1]:5.1f} {p[2]:5.1f}   {p[2]-p[0]:5.1f}   {L.std():5.1f}")

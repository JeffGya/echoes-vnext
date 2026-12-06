"""Texture-level damage of GPU formats (decoded by Godot's own compressors) after the gradient map."""
import json, os, sys, numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); ART = HERE + "/../art/"; C = sys.argv[1]
lut = json.load(open(sys.argv[2]))
pairs = [("ball_ready_clean", "wisdom/clean"), ("ball_ready_compromised", "forgiveness/compromised"), ("ball_ready_broken", "humility/broken")]
for fmt in ["s3tc", "etc2", "bptc", "astc4", "astc8"]:
    for art, ramp in pairs + [("bubble", "grey"), ("glass", "grey")]:
        f = f"{C}/{fmt}/{art}.png"
        if not os.path.exists(f):
            print(f"{fmt:6s} {art:24s} (no decode)"); continue
        a = np.array(Image.open(ART + art + ".png")).astype(int); b = np.array(Image.open(f).convert("RGBA")).astype(int)
        m = (a[..., 3] == 255) & (b[..., 3] == 255)
        L = np.array(lut[ramp]).reshape(256, 3)
        dv = np.abs(a[..., 0] - b[..., 0])[m]
        dc = np.abs(L[a[..., 0]] - L[b[..., 0]]).max(axis=2)[m]
        edge = (a[..., 3] > 0) & (a[..., 3] < 255)
        da = np.abs(a[..., 3] - b[..., 3])[edge | (b[..., 3] > 0) & (b[..., 3] < 255)]
        print(f"{fmt:6s} {art:24s} value: mean {dv.mean():.2f} p99 {np.percentile(dv,99):.0f} max {dv.max()} | ramp colour: mean {dc.mean():.2f} p99 {np.percentile(dc,99):.0f} max {dc.max()} | alpha edge mean err {da.mean():.2f} max {da.max()}")

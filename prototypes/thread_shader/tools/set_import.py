"""Rewrite art/*.png.import for an import variant. Usage: set_import.py V0|V1|V2|V3
V0 lossless, no mipmaps | V1 lossless + mipmaps | V2 VRAM compressed + mipmaps | V3 VRAM compressed high quality + mipmaps"""
import glob, os, re, sys
v = sys.argv[1]
cfg = {"V0": (0, 0, "false"), "V1": (0, 1, "false"), "V2": (2, 1, "false"), "V3": (2, 1, "true")}[v]
for f in glob.glob(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "*.png.import")):
    s = open(f).read()
    s = re.sub(r"compress/mode=\d", "compress/mode=%d" % cfg[0], s)
    s = re.sub(r"mipmaps/generate=\w+", "mipmaps/generate=%s" % ("true" if cfg[1] else "false"), s)
    s = re.sub(r"compress/high_quality=\w+", "compress/high_quality=%s" % cfg[2], s)
    open(f, "w").write(s)

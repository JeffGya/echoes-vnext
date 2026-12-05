"""Spike: write thread_palette_round2.tres from the preview page palette data (30 cells)."""
import json, os
HERE = os.path.dirname(os.path.abspath(__file__))
pal = json.load(open(os.path.join(HERE, "round2_palette_from_preview.json")))

def col(h):
    h = h.lstrip("#")
    return ", ".join(repr(round(int(h[i:i + 2], 16) / 255.0, 6)) for i in (0, 2, 4)) + ", 1"

lines = ['[gd_resource type="Resource" format=3]', '',
         '[ext_resource type="Script" path="res://prototypes/thread_shader/thread_palette.gd" id="1"]', '',
         '[resource]', 'script = ExtResource("1")',
         'virtues = PackedStringArray(%s)' % ", ".join('"%s"' % v for v in pal["virt"]),
         'tiers = PackedStringArray(%s)' % ", ".join('"%s"' % t for t in pal["tiers"]),
         'cotton = PackedColorArray(%s)' % ", ".join(col(h) for h in ("#6B4A2A", "#C9A878", "#F3E6C8")),
         'ramps = {']
items = []
for v in pal["virt"]:
    for t in pal["tiers"]:
        items.append('"%s/%s": PackedColorArray(%s)' % (v, t, ", ".join(col(h) for h in pal["new"][v][t])))
lines.append(",\n".join(items))
lines.append('}')
open(os.path.join(HERE, "..", "thread_palette_round2.tres"), "w").write("\n".join(lines) + "\n")

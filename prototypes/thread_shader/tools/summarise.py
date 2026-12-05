import json, sys
for l in sys.stdin:
    try: d = json.loads(l)
    except Exception: print(l.rstrip()[:300]); continue
    print(f"{d['label'] or d['scene']:18s} size={d['size']:>3s} {d['mode']:3s} lay={d['layered']} filt={d['filter']:7s} calls={d['draw_calls_p50']:5.0f} objs={d['objects']:4.0f} ms mean={d['ms_mean']:.3f} p50={d['ms_p50']:.3f} p95={d['ms_p95']:.3f} texmem={d['tex_mem_mb']} vmem={d['video_mem_mb']}")

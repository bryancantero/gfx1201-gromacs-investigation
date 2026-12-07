#!/usr/bin/env python3
"""Resume la carpeta de sk_run.sh: tablas de latencia, huecos en GPU y energía."""
import csv, glob, os, statistics as st, sys
from collections import defaultdict

out = sys.argv[1]

# ---------------- latencia
lat = []
for f in sorted(glob.glob(os.path.join(out, "lat_*.txt"))):
    for line in open(f, errors="replace"):
        if line.startswith("LAT,"):
            p = line.strip().split(",")
            lat.append(dict(tag=p[1], shape=p[2], iters=int(p[3]), S=int(p[4]), m=p[5], n=int(p[6]),
                            d1=float(p[7]), host=float(p[8]), gpu=float(p[9]), gap=float(p[10]),
                            gap90=float(p[11]), occ=float(p[12])))

def tele(path):
    rows = []
    with open(path) as fh:
        for r in csv.DictReader(fh):
            try:
                rows.append({k: float(v) if v else 0.0 for k, v in r.items()})
            except ValueError:
                pass
    return rows

def mean_busy(rows, key):
    v = [r[key] for r in rows if r["busy"] > 0]
    return st.mean(v) if v else float("nan")

tags = sorted({r["tag"] for r in lat})
print("# Kernels pequeños — resumen\n")
print("## 1) Kernel vacío (forma tiny, iters=0): µs por kernel medido en el host / en la GPU\n")
print("| estado_variante | S=1 stream | S=1 graph | S=2 stream | S=3 stream | S=4 stream | S=4 graph | S=8 stream | hueco GPU med S=1 | hueco GPU med S=4 | P media (W) |")
print("|---|---|---|---|---|---|---|---|---|---|---|")
for t in tags:
    d = {(r["S"], r["m"]): r for r in lat if r["tag"] == t and r["shape"] == "tiny" and r["iters"] == 0}
    g = lambda S, m, k="host": f'{d[(S, m)][k]:.2f}' if (S, m) in d else "-"
    tp = os.path.join(out, f"tele_lat_{t}.csv")
    pw = mean_busy(tele(tp), "power_w") if os.path.exists(tp) else float("nan")
    print(f"| {t} | {g(1,'stream')} | {g(1,'graph')} | {g(2,'stream')} | {g(3,'stream')} | {g(4,'stream')} | {g(4,'graph')} | {g(8,'stream')} | {g(1,'stream','gap')} | {g(4,'stream','gap')} | {pw:.0f} |")

print("\n## 2) Sobrecosto por kernel según su duración (forma full, 4096×256), S=4 stream vs S=1\n")
print("| estado_variante | iters | 1 kernel (µs) | S=1 host µs/k | S=4 host µs/k | S=4 graph µs/k | sobrecosto S=4 (µs) |")
print("|---|---|---|---|---|---|---|")
for t in tags:
    for it in sorted({r["iters"] for r in lat}):
        d = {(r["S"], r["m"]): r for r in lat if r["tag"] == t and r["shape"] == "full" and r["iters"] == it}
        if (1, "stream") not in d or (4, "stream") not in d:
            continue
        a, b = d[(1, "stream")], d[(4, "stream")]
        gr = d.get((4, "graph"))
        print(f"| {t} | {it} | {a['d1']:.1f} | {a['host']:.2f} | {b['host']:.2f} | {gr['host'] if gr else float('nan'):.2f} | {b['host'] - a['d1']:.2f} |")

# ---------------- carga / energía
print("\n## 3) Carga vs potencia (kernel FMA largo, 256 hilos por bloque, 3 s por punto)\n")
print("| estado | bloques | GFLOPS | sclk MHz | mclk MHz | fclk MHz | P (W) | GFLOPS/W |")
print("|---|---|---|---|---|---|---|---|")
for f in sorted(glob.glob(os.path.join(out, "load_*.txt"))):
    tag = os.path.basename(f)[5:-4]
    tp = os.path.join(out, f"tele_load_{tag}.csv")
    rows = tele(tp) if os.path.exists(tp) else []
    for line in open(f, errors="replace"):
        if not line.startswith("LOAD,"):
            continue
        p = line.strip().split(",")
        B, e0, e1, gf = int(p[2]), float(p[3]), float(p[4]), float(p[5])
        seg = [r for r in rows if e0 + 0.8 <= r["epoch"] <= e1]  # descarta la subida inicial
        m = lambda k: st.mean(r[k] for r in seg) if seg else float("nan")
        P = m("power_w")
        print(f"| {tag} | {B} | {gf:.0f} | {m('sclk'):.0f} | {m('mclk'):.0f} | {m('fclk'):.0f} | {P:.0f} | {gf / P if P == P and P > 0 else float('nan'):.1f} |")

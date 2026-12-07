#!/usr/bin/env python3
"""Resume gromacs_runs.csv: mediana, min, max y CV por configuración,
efecto de GPU_MAX_HW_QUEUES, mejor modo por sistema y comparación entre GPUs."""
import csv
import statistics as st
import sys
from collections import defaultdict
from pathlib import Path

csv_path = Path(sys.argv[1])
out_dir = Path(sys.argv[2])
rows = list(csv.DictReader(csv_path.open()))
ok = [r for r in rows if r["status"] == "ok" and r["ns_day"]]
_rk = lambda r: (r["gpu"], r["build"], r["system"], r["mode"], r["hwq"], r["ntomp"], r["rep"])
_ok_keys = {_rk(r) for r in ok}
# Una falla que después se repitió con éxito ya no cuenta como falla
fails = [r for r in rows if r["status"] != "ok" and _rk(r) not in _ok_keys]


def f(x):
    try:
        return float(x)
    except (TypeError, ValueError):
        return None


def sys_key(s):
    # Ordena por tamaño: agua por número de miles de átomos, luego Kutzner
    if s.startswith("water_"):
        _, scheme, size = s.split("_")
        return (0 if scheme == "pme" else 1, float(size), s)
    order = {"benchSNC": 0, "benchBNC": 1, "benchMEM": 2, "benchRIB": 3, "benchPEP-h": 4}
    return (2, order.get(s, 9), s)


groups = defaultdict(list)
natoms = {}
for r in ok:
    k = (r["gpu"], r["build"], r["system"], r["mode"], r["hwq"], r["ntomp"])
    groups[k].append(r)
    if r["natoms"]:
        natoms[r["system"]] = r["natoms"]

summ = []
for k, rs in groups.items():
    v = [float(r["ns_day"]) for r in rs]
    med = st.median(v)
    cv = (st.stdev(v) / st.mean(v) * 100) if len(v) > 1 else 0.0
    pw = [f(r["avg_power_w"]) for r in rs if f(r["avg_power_w"])]
    tj = [f(r["max_junction_c"]) for r in rs if f(r["max_junction_c"]) is not None]
    sc = [f(r["avg_sclk_mhz"]) for r in rs if f(r["avg_sclk_mhz"])]
    p = st.median(pw) if pw else None
    summ.append(dict(gpu=k[0], build=k[1], system=k[2], natoms=natoms.get(k[2], ""),
                     mode=k[3], hwq=k[4], ntomp=k[5], n=len(v), median=med,
                     min=min(v), max=max(v), cv_pct=cv, power_w=p,
                     ns_day_per_100W=(med / p * 100) if p else None,
                     max_junction_c=max(tj) if tj else None,
                     sclk_mhz=st.median(sc) if sc else None,
                     notunepme=sum(1 for r in rs if "notunepme" in r.get("note", ""))))

summ.sort(key=lambda d: (d["gpu"], d["build"], sys_key(d["system"]), d["mode"], d["hwq"], d["ntomp"]))
fields = list(summ[0].keys()) if summ else []
with (out_dir / "summary_gromacs.csv").open("w", newline="") as fh:
    w = csv.DictWriter(fh, fieldnames=fields)
    w.writeheader()
    for d in summ:
        w.writerow({k: (f"{v:.2f}" if isinstance(v, float) else v) for k, v in d.items()})

idx = {(d["gpu"], d["build"], d["system"], d["mode"], d["hwq"], d["ntomp"]): d for d in summ}
fmt = lambda x, n=1: "—" if x is None else f"{x:.{n}f}"
md = ["# Resumen GROMACS\n",
      f"Corridas OK: {len(ok)} | fallidas: {len(fails)}\n"]

# 1) Mejor configuración por sistema
md.append("\n## 1. Mejor configuración por sistema (mediana ns/día)\n")
md.append("| GPU | build | sistema | átomos | modo | HWQ | hilos | ns/día | CV % | W | ns/día por 100 W | Tj máx °C |")
md.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
best = {}
for d in summ:
    k = (d["gpu"], d["build"], d["system"])
    if k not in best or d["median"] > best[k]["median"]:
        best[k] = d
for k in sorted(best, key=lambda k: (k[0], k[1], sys_key(k[2]))):
    d = best[k]
    md.append(f"| {d['gpu']} | {d['build']} | {d['system']} | {d['natoms']} | {d['mode']} | {d['hwq']} | {d['ntomp']} | "
              f"{d['median']:.1f} | {d['cv_pct']:.1f} | {fmt(d['power_w'],0)} | {fmt(d['ns_day_per_100W'])} | {fmt(d['max_junction_c'],0)} |")

# 2) Efecto de GPU_MAX_HW_QUEUES respecto al valor por defecto
md.append("\n## 2. Efecto de GPU_MAX_HW_QUEUES (% vs por defecto)\n")
hwqs = sorted({d["hwq"] for d in summ if d["hwq"] != "default"}, key=lambda x: int(x))
if hwqs:
    md.append("| GPU | build | sistema | modo | hilos | default ns/día | " + " | ".join(f"HWQ={h}" for h in hwqs) + " |")
    md.append("|---|---|---|---|---|---|" + "---|" * len(hwqs))
    for d in summ:
        if d["hwq"] != "default":
            continue
        cells = []
        for h in hwqs:
            o = idx.get((d["gpu"], d["build"], d["system"], d["mode"], h, d["ntomp"]))
            cells.append("—" if not o else f"{(o['median'] / d['median'] - 1) * 100:+.1f}%")
        md.append(f"| {d['gpu']} | {d['build']} | {d['system']} | {d['mode']} | {d['ntomp']} | {d['median']:.1f} | " + " | ".join(cells) + " |")

# 3) Modos de offload (HWQ por defecto, menor número de hilos)
md.append("\n## 3. Modos de offload (HWQ por defecto)\n")
modes = ["all_gpu", "upd_cpu", "bonded_cpu", "nb_only", "pmefft_cpu", "sep_pme"]
md.append("| GPU | build | sistema | hilos | " + " | ".join(modes) + " |")
md.append("|---|---|---|---|" + "---|" * len(modes))
seen = set()
for d in summ:
    k = (d["gpu"], d["build"], d["system"], d["ntomp"])
    if d["hwq"] != "default" or k in seen:
        continue
    seen.add(k)
    cells = [fmt(idx[(k[0], k[1], k[2], m, "default", k[3])]["median"]) if (k[0], k[1], k[2], m, "default", k[3]) in idx else "—" for m in modes]
    md.append(f"| {k[0]} | {k[1]} | {k[2]} | {k[3]} | " + " | ".join(cells) + " |")

# 4) Comparación entre GPUs (cuando haya datos de más de una)
gpus = sorted({d["gpu"] for d in summ})
if len(gpus) > 1:
    a, b = gpus[0], gpus[1]
    md.append(f"\n## 4. Comparación {b} vs {a} (misma configuración)\n")
    md.append(f"| build | sistema | modo | HWQ | hilos | {a} | {b} | {b}/{a} |")
    md.append("|---|---|---|---|---|---|---|---|")
    for d in summ:
        if d["gpu"] != a:
            continue
        o = idx.get((b, d["build"], d["system"], d["mode"], d["hwq"], d["ntomp"]))
        if o:
            md.append(f"| {d['build']} | {d['system']} | {d['mode']} | {d['hwq']} | {d['ntomp']} | "
                      f"{d['median']:.1f} | {o['median']:.1f} | {o['median'] / d['median']:.2f}x |")

# 4b) Configuraciones medidas sin ajuste de PME
nt = [d for d in summ if d.get("notunepme")]
if nt:
    md.append("\n## Nota: configuraciones medidas con -notunepme\n")
    md.append("El ajuste automático de PME no terminaba a tiempo; se midieron sin él (puede subestimar algo el rendimiento).\n")
    for d in nt:
        md.append(f"- {d['gpu']} {d['system']} {d['mode']} HWQ={d['hwq']} hilos={d['ntomp']} ({d['notunepme']}/{d['n']} corridas)")

# 5) Corridas ruidosas y fallidas
noisy = [d for d in summ if d["cv_pct"] > 5]
if noisy:
    md.append("\n## 5. Configuraciones con mucha variación (CV > 5 %)\n")
    for d in noisy:
        md.append(f"- {d['gpu']} {d['system']} {d['mode']} HWQ={d['hwq']} hilos={d['ntomp']}: CV {d['cv_pct']:.1f} %")
if fails:
    md.append("\n## 6. Corridas fallidas\n")
    seen_f = set()
    for r in fails:
        k = (r["gpu"], r["system"], r["mode"])
        if k in seen_f:
            continue
        seen_f.add(k)
        md.append(f"- {r['gpu']} {r['system']} {r['mode']}: {r['note'][:160]}")

(out_dir / "summary_gromacs.md").write_text("\n".join(md) + "\n")
print(f"OK: {len(summ)} configuraciones -> {out_dir/'summary_gromacs.md'} y summary_gromacs.csv")

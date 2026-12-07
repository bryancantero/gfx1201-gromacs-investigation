#!/usr/bin/env python3
"""Lee las trazas de correlacion.sh y separa el tiempo ocioso de la GPU en:
   - 'host': la GPU esperaba a que el CPU pidiera el siguiente kernel
   - 'gpu' : el kernel ya estaba pedido y la GPU tardó en empezarlo (despacho: hallazgos A/B)"""
import glob, os, sys
import numpy as np, pandas as pd

out = sys.argv[1]
print("# Correlación con GROMACS\n")
print("## 1) Tiempo ocioso de la GPU: ¿espera al host o retraso de despacho?\n")
print("| traza | ns/día | pasos | GPU ocupada | ocioso total | ocioso por host | ocioso por GPU (kernel ya pedido) | huecos GPU 5–30 µs | huecos GPU 60–130 µs |")
print("|---|---|---|---|---|---|---|---|---|")
detail = []
for wd in sorted(glob.glob(os.path.join(out, "traza_*"))):
    kt = glob.glob(os.path.join(wd, "trace", "**", "*kernel_trace.csv"), recursive=True)
    ht = glob.glob(os.path.join(wd, "trace", "**", "*hip_api_trace.csv"), recursive=True)
    if not kt or not ht:
        print(f"| {os.path.basename(wd)} | (sin traza) |"); continue
    k = pd.read_csv(kt[0]); h = pd.read_csv(ht[0])
    h = h[h.Function.str.contains("Launch", case=False)][["Correlation_Id", "End_Timestamp"]].rename(columns={"End_Timestamp": "api_end"})
    k = k.merge(h, on="Correlation_Id", how="left").sort_values("Start_Timestamp").reset_index(drop=True)
    k = k.iloc[len(k) // 10:].reset_index(drop=True)      # descarta el arranque
    s = k.Start_Timestamp.values.astype(np.int64); e = k.End_Timestamp.values.astype(np.int64)
    api = k.api_end.values
    cur = e[0]; idle_host = idle_gpu = 0.0; gpu_gaps = []
    for i in range(1, len(s)):
        if s[i] > cur:
            gap = s[i] - cur
            a = api[i]
            if np.isnan(a) or a <= cur:          # ya estaba pedido cuando la GPU quedó libre
                g = gap; hst = 0
            else:
                hst = min(gap, a - cur); g = gap - hst
            idle_host += hst; idle_gpu += g
            if g > 0: gpu_gaps.append(g / 1e3)
        cur = max(cur, e[i])
    span = e.max() - s.min(); idle = idle_host + idle_gpu
    gg = np.array(gpu_gaps) if gpu_gaps else np.array([0.0])
    ns = ""
    try: ns = [l.split()[1] for l in open(os.path.join(wd, "md.log")) if l.startswith("Performance:")][0]
    except Exception: pass
    steps = int(k.Kernel_Name.str.contains("leapFrog").sum())
    a = ((gg >= 5) & (gg < 30)); b = ((gg >= 60) & (gg < 130))
    print(f"| {os.path.basename(wd)[6:]} | {ns} | {steps} | {100*(1-idle/span):.0f} % | {idle/1e6:.1f} ms | {idle_host/1e6:.1f} ms | "
          f"**{idle_gpu/1e6:.1f} ms** | {a.sum()} ({gg[a].sum()/1e3:.1f} ms) | {b.sum()} ({gg[b].sum()/1e3:.1f} ms) |")
    detail.append((os.path.basename(wd), gg))

print("\n## 2) Distribución de los retrasos de despacho en la GPU (µs, percentiles 50/90/99)\n")
for name, gg in detail:
    if len(gg) > 1:
        print(f"- {name[6:]}: n={len(gg)}, p50 {np.percentile(gg,50):.1f}, p90 {np.percentile(gg,90):.1f}, p99 {np.percentile(gg,99):.1f}")

ef = os.path.join(out, "energia_nsdia.csv")
if os.path.exists(ef):
    print("\n## 3) Energía vs ns/día (HWQ=2, sin profiler)\n")
    d = pd.read_csv(ef)
    t = d.pivot(index="sistema", columns="energia", values="ns_dia")
    m = d.pivot(index="sistema", columns="energia", values="mclk_mediana")
    print("| sistema | auto | memoria fija | COMPUTE | mem fija / auto | mclk mediana (auto / fija / COMPUTE) |")
    print("|---|---|---|---|---|---|")
    for sname in t.index:
        r = t.loc[sname]; mm = m.loc[sname]
        ratio = r.get("mem_fija") / r.get("auto") if r.get("auto") else float("nan")
        print(f"| {sname} | {r.get('auto')} | {r.get('mem_fija')} | {r.get('compute')} | {ratio:.2f}× | "
              f"{mm.get('auto')} / {mm.get('mem_fija')} / {mm.get('compute')} |")

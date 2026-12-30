"""Compare v0.6.4 completed seeded runs to recorded v0.6.3 release metrics."""
import csv,re,pathlib
root=pathlib.Path(__file__).resolve().parent
p=root/'npc_v066/regression'
base={(r['mode'],int(r['level'])):r for r in csv.DictReader((root/'matrix_v063_release.csv').open())}
out=[]
for f in sorted(p.glob('mission_*.log')):
 s=f.read_text()
 m=re.search(r'DEST_RUN (\w+) L(\d+) result (\w+) station ([\d.]+) lateral ([-\d.]+) speed ([\d.]+) traveled ([\d.]+) target ([\d.]+) t ([\d.]+)/([\d.]+) safety ([\d.]+) condition ([\d.]+) branch (true|false) arrived (true|false).*?passed (\d+) medal (\d+) ticks (\d+)',s)
 assert m, f
 key=(m[1],int(m[2])); b=base[key]
 v=re.search(r'MATRIX_INVARIANTS incidents=(\d+) comfort=([-\d.]+) npc_overlap_samples=(\d+).*?pause=(true|false) saved=(true|false) unlock=(\d+)',s)
 assert v, f
 row={"mode":key[0],"level":key[1],"result":m[3],"distance":float(m[7]),"seconds":float(m[9]),"safety":float(m[11]),"condition":float(m[12]),"medal":int(m[16]),"ticks":int(m[17]),"npc_overlap":int(v[3]),"identical_baseline":all(abs(float(x)-float(b[k]))<1e-9 for x,k in [(m[4],"station"),(m[6],"speed"),(m[7],"distance"),(m[9],"seconds"),(m[11],"safety"),(m[12],"condition"),(m[15],"passed"),(m[16],"medal"),(m[17],"ticks")])}
 out.append(row)
out.sort(key=lambda x:(x["mode"],x["level"]))
with (p/'matrix_comparison.csv').open('w') as f:
 w=csv.DictWriter(f,fieldnames=list(out[0]));w.writeheader();w.writerows(out)
print("NPC MISSION MATRIX",len(out),"completed",sum(r["result"]=="completed" for r in out),"baseline identical",sum(r["identical_baseline"] for r in out),"physics ticks",sum(r["ticks"] for r in out),"NPC overlap",sum(r["npc_overlap"] for r in out))
assert len(out)==40 and all(r["identical_baseline"] and r["result"]=="completed" and r["npc_overlap"]==0 for r in out)

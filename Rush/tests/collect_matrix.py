"""Summarize real Godot runtime logs without fabricating missing values."""
import sys,re,csv
from pathlib import Path
src=Path(sys.argv[1]);dest=Path(sys.argv[2]);rows=[]
for f in sorted(src.glob('*.txt')):
 s=f.read_text()
 m=re.search(r'DEST_RUN (\w+) L(\d+) result (\w+) station ([\d.]+) lateral ([-\d.]+) speed ([\d.]+) traveled ([\d.]+) target ([\d.]+) t ([\d.]+)/([\d.]+) safety ([\d.]+) condition ([\d.]+) branch (true|false) arrived (true|false).*?passed (\d+) medal (\d+) ticks (\d+)(?: best_time ([\d.]+) traffic (\d+))?',s)
 if not m:continue
 v=re.search(r'MATRIX_INVARIANTS incidents=(\d+) comfort=([-\d.]+) npc_overlap_samples=(\d+).*?pause=(true|false) saved=(true|false) unlock=(\d+)',s)
 row=dict(mode=m[1],level=int(m[2]),result=m[3],station=float(m[4]),speed=float(m[6]),distance=float(m[7]),target=float(m[8]),seconds=float(m[9]),budget=float(m[10]),safety=float(m[11]),condition=float(m[12]),branch=m[13],arrived=m[14],passed=int(m[15]),medal=int(m[16]),ticks=int(m[17]),traffic=int(m[19]) if m[19] else None,incidents=int(v[1]) if v else None,comfort=float(v[2]) if v else None,npc_overlap_samples=int(v[3]) if v else None,pause=v[4] if v else None,saved=v[5] if v else None,unlocked=int(v[6]) if v else None,full_ok='DESTINATION_FULL_OK' in s)
 rows.append(row)
rows.sort(key=lambda r:(r['mode'],r['level']))
if rows:
 with dest.open('w',newline='') as f:
  w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
print('rows',len(rows),'success',sum(r['full_ok'] for r in rows),'failed',[f"{r['mode']} L{r['level']}" for r in rows if not r['full_ok']], 'physics_ticks',sum(r['ticks'] for r in rows),'NPC overlap samples',sum(r['npc_overlap_samples'] or 0 for r in rows))

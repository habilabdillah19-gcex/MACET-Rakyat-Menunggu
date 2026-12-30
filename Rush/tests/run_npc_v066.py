"""Run scene-based automation in each game mode and all crowd densities."""
import concurrent.futures, pathlib, tempfile, subprocess, os, re, json
root=pathlib.Path(__file__).resolve().parents[1]
out=root/'tests/npc_v066';out.mkdir(exist_ok=True)
def run(spec):
 mode,level=spec
 tag=f'{mode}_{level}'
 with tempfile.TemporaryDirectory(prefix='rush_npc_'+tag) as d:
  env=os.environ.copy()
  for key in ('DATA','CONFIG','CACHE'):
   path=pathlib.Path(d)/key;path.mkdir()
   env['XDG_'+key+'_HOME']=str(path)
  try:
   proc=subprocess.run(['godot','--headless','--path',str(root),'--','--level-audit','--destination-audit','--npc-audit','--'+mode,f'--level={level}'],env=env,capture_output=True,text=True,timeout=70)
   log=proc.stdout+proc.stderr
   valid=proc.returncode==0 and 'NPC_AUDIT_OK' in log and 'SCRIPT ERROR' not in log
  except subprocess.TimeoutExpired as e:
   log=str(e.stdout); valid=False
  (out/(tag+'.log')).write_text(log)
  print(tag,'PASS' if valid else 'FAIL',flush=True)
  return valid
with concurrent.futures.ThreadPoolExecutor(max_workers=3) as pool:
 result=list(pool.map(run,[(m,l) for m in ('ambulans','patwal') for l in (1,10,20)]))
print('NPC suite',sum(result),'/',len(result))
assert all(result)

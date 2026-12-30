import os,subprocess,concurrent.futures,pathlib,tempfile
root=pathlib.Path(__file__).resolve().parents[1]
out=root/'tests/npc_v066/regression';out.mkdir(parents=True,exist_ok=True)
work=pathlib.Path(tempfile.mkdtemp(prefix='rush_fx_audit_'))
def run(spec):
    name,args=spec
    p=work/name
    p.mkdir(parents=True,exist_ok=True)
    env=os.environ.copy()
    for k,d in [('XDG_DATA_HOME','data'),('XDG_CACHE_HOME','cache'),('XDG_CONFIG_HOME','config')]:
        dest=p/d;dest.mkdir(exist_ok=True);env[k]=str(dest)
    r=subprocess.run(['godot','--headless','--path',str(root),'--',*args],stdout=subprocess.PIPE,stderr=subprocess.STDOUT,env=env,timeout=90)
    txt=r.stdout.decode(errors='replace')
    (out/(name+'.log')).write_text(txt)
    print(name,'rc='+str(r.returncode),'errors='+str(txt.count('SCRIPT ERROR')),'leaks='+str(txt.count('leaked at exit')),flush=True)
    return (name,r.returncode,txt.count('SCRIPT ERROR'))
spec=[]
for role in ['ambulans','patwal']:
    for lev in [1,20]:
        spec.append((f'fx_{role}_{lev}',['--level-audit','--destination-audit','--fx-audit','--'+role,f'--level={lev}']))
    spec.append((f'fx_reduced_{role}',['--level-audit','--destination-audit','--fx-audit','--'+role,'--level=1','--reduced-motion']))
    for lev in range(1,21):
        spec.append((f'mission_{role}_{lev}',['--level-audit','--destination-audit','--matrix-audit','--'+role,f'--level={lev}']))
    for probe in ['--fail','--collision','--wrong-route','--overshoot']:
        spec.append((f'{role}_{probe[2:]}',['--level-audit','--destination-audit','--'+role,'--level=1',probe]))
for role in ['ambulans','patwal']:
    for lev in [1,20]:
        spec.append((f'deep_{role}_{lev}',['--level-audit','--destination-audit','--deep-fx-audit','--'+role,f'--level={lev}']))
spec += [('legacy_smoke',['--smoke']),('legacy_hud_warga',['--hud-audit','--warga']),('legacy_hud_patwal',['--hud-audit','--patwal']),('legacy_camera_warga',['--camera-audit','--warga']),('legacy_camera_patwal',['--camera-audit','--patwal']),('menu',['--rush-menu-audit']),('legacy_gameplay',['--gameplay-audit'])]
with concurrent.futures.ThreadPoolExecutor(max_workers=min(8,os.cpu_count() or 4)) as pool:
    results=list(pool.map(run,spec))
print('TOTAL',len(results),'PASS',sum(r==0 and n==0 for _,r,n in results),'FAIL',[a for a,r,n in results if r!=0 or n!=0])

if any(r!=0 or n!=0 for _,r,n in results):raise SystemExit(1)

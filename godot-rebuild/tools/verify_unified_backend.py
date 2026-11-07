#!/usr/bin/env python3
"""Verify the unified backend only. Frontend/native-window/package gates are separate."""
import argparse,hashlib,json,os,re,subprocess
from pathlib import Path
p=argparse.ArgumentParser();p.add_argument('--engine',type=Path,required=True);p.add_argument('--build',type=Path,required=True);p.add_argument('--output',type=Path,required=True);p.add_argument('--pasture',action='store_true');a=p.parse_args()
r=Path(__file__).resolve().parents[2];out=a.output.resolve();build=a.build.resolve();engine=a.engine.resolve()
if out.exists() and any(out.iterdir()):raise SystemExit('Output directory must be empty')
out.mkdir(parents=True,exist_ok=True)
files=[f for folder in ['src','tests','godot-rebuild/bridge','godot-rebuild/tests','godot-rebuild/tools'] for f in (r/folder).rglob('*') if f.is_file() and '__pycache__' not in f.parts]
files += [r/'godot-rebuild/project/bin/libtide_game.dylib',build/'libtide_core.a',r/'CMakeLists.txt']
def hashes():return {str(f.relative_to(r)) if f.is_relative_to(r) else str(f):hashlib.sha256(f.read_bytes()).hexdigest() for f in files}
if a.pasture:
 files += [r/'godot-rebuild/project/Art.gd',r/'godot-rebuild/project/WorldView.gd']
 files += [f for f in (r/'godot-rebuild/project/assets/art/livestock-motion-v1').rglob('*') if f.is_file()]
before=hashes();results={};env=dict(os.environ)
def run(name,cmd,clean=True):
 with (out/(name+'.log')).open('w') as f:x=subprocess.run([str(v) for v in cmd],cwd=r,env=env,stdout=f,stderr=subprocess.STDOUT,timeout=180)
 text=(out/(name+'.log')).read_text(errors='replace');errors=[s for s in text.splitlines() if re.search(r'SCRIPT ERROR|ERROR:|WARNING:|_FAIL|FAIL:',s)] if clean else []
 results[name]={'exit':x.returncode,'errors':errors,'tail':text.splitlines()[-3:]}
 (out/'partial.json').write_text(json.dumps(results,ensure_ascii=False,indent=2))
 if x.returncode or errors:raise RuntimeError(name+' failed: '+text[-2500:])
 print(name,x.returncode,flush=True)
try:
 for name,source,args in [
 ('s11','tests/tools/gen_save11_fixtures.cpp',[out/'s11-fixtures',r/'tests/fixtures/save11']),
 ('sale','tests/test_sale_feedback.cpp',[out/'sale-fixtures']),
 ('social-player','tests/native_social_player_fixtures.cpp',[out/'social-player-fixtures']),
 ('social-route','tests/native_social_route_fixtures.cpp',[out/'social-route-fixtures'])]:
  exe=out/('gen-'+name);run('compile-'+name,['c++','-std=c++17','-O0','-g','-I'+str(r/'src'),'-I'+str(r/'tests'),r/source,build/'libtide_core.a','-o',exe]);run('generate-'+name,[exe,*args])
 if a.pasture:
  exe=out/'gen-pasture';folder=out/'pasture';folder.mkdir()
  run('compile-pasture',['c++','-std=c++17','-O0','-g','-I'+str(r/'src'),'-I'+str(r/'tests'),r/'tests/test_pasture.cpp',build/'libtide_core.a','-o',exe])
  run('native-pasture',[exe]);run('generate-pasture',[exe,'--fixture',folder/'8192.txt']);run('generate-products',[exe,'--products',folder/'products.txt'])
  env['MOC_PASTURE_TEST_DIR']=str(folder);env['MOC_LABEL_CASES']=str(r/'godot-rebuild/tests/fixtures/animal-labels.json')
 run('import',[engine,'--headless','--path',r/'godot-rebuild/project','--editor','--quit'])
 env.update(MOC_SAVE11_FIXTURE_DIR=str(out/'s11-fixtures'),MOC_SAVE11_LEGACY_DIR=str(r/'tests/fixtures/save11'),MOC_SAVE11_TEST_DIR=str(out/'s11-first'),MOC_UNIFIED_DIR=str(out/'unified-state'),MOC_ORCHARD_SAVE_TEST_DIR=str(out/'orchard'),MOC_FARM_TEST_DIR=str(out/'farm'),MOC_SALE_FIXTURE_DIR=str(out/'sale-fixtures'),MOC_SOCIAL_PLAYER_FIXTURES=str(out/'social-player-fixtures'),MOC_SOCIAL_FIXTURES=str(out/'social-route-fixtures'),MOC_PROGRESS_DIR=str(out/'progress'),MOC_PROGRESS_PHASE='suite')
 for name,script in [('s11-first','test_save11.gd'),('s11-second','test_save11.gd'),('delivery','test_unified_delivery.gd'),('orchard','test_save11_orchard.gd'),('sale','test_sale_feedback.gd'),('farm','test_sleep_farm.gd'),('social-player','test_social_player.gd'),('social-route','test_social_bridge.gd'),('sleep','test_sleep_preview.gd'),('progress','test_progress_safety.gd')]:
  if name=='s11-second':env['MOC_SAVE11_FIXTURE_DIR']=str(out/'s11-first');env['MOC_SAVE11_TEST_DIR']=str(out/'s11-second')
  if name=='delivery':env['MOC_SAVE11_FIXTURE_DIR']=str(out/'s11-fixtures')
  run(name,[engine,'--headless','--path',r/'godot-rebuild/project','--script',r/'godot-rebuild/tests'/script])
 if a.pasture:
  for name,script in [('pasture-bridge','test_pasture_bridge.gd'),('chicken-reader','test_chicken_motion_reader.gd'),('pasture-motion','test_pasture_motion.gd'),('animal-labels','test_animal_labels.gd')]:
   run(name,[engine,'--headless','--path',r/'godot-rebuild/project','--script',r/'godot-rebuild/tests'/script])
 for phase in ['save_process','reopen_process','startup_close_process']:
  env['MOC_PROGRESS_PHASE']=phase;env['MOC_PROGRESS_DIR']=str(out/'progress-processes');run('progress-'+phase,[engine,'--headless','--path',r/'godot-rebuild/project','--script',r/'godot-rebuild/tests/test_progress_safety.gd'])
finally:
 after=hashes();(out/'result.json').write_text(json.dumps({'results':results,'before':before,'after':after,'stable':before==after,'scope':'Unified backend only; public Bridge plus explicit Core-generated fixtures. Main/UI integration, native windows, App/PCK and human playtest are not covered.'},ensure_ascii=False,indent=2)+'\n')
if before!=after:raise SystemExit('Inputs drifted')
print('UNIFIED_BACKEND_VERIFIED',out)

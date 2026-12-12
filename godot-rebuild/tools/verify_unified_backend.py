#!/usr/bin/env python3
"""Verify the unified backend only. Frontend/native-window/package gates are separate."""
import argparse,hashlib,json,os,re,subprocess,sys
from pathlib import Path
IS_DARWIN=sys.platform=='darwin';IS_LINUX=sys.platform.startswith('linux')
if IS_DARWIN:LIB_NAME='libtide_game.dylib'
elif IS_LINUX:LIB_NAME='libtide_game.so'
else:raise SystemExit(f'Unsupported platform: {sys.platform}')
CXX=os.environ.get('CXX','c++');CXX_FLAGS=['-std=c++17','-O0','-g']
if IS_DARWIN:CXX_FLAGS+=['-arch','arm64','-isysroot',subprocess.check_output(['xcrun','--sdk','macosx','--show-sdk-path'],text=True).strip()]
def cxx_cmd(*extra):return [CXX,*CXX_FLAGS,*extra]
p=argparse.ArgumentParser();p.add_argument('--engine',type=Path,required=True);p.add_argument('--build',type=Path,required=True);p.add_argument('--output',type=Path,required=True);p.add_argument('--pasture',action='store_true');p.add_argument('--museum-only',action='store_true');p.add_argument('--lost-books-only',action='store_true');a=p.parse_args()
if sum([a.pasture,a.museum_only,a.lost_books_only])>1:raise SystemExit('--pasture, --museum-only and --lost-books-only are mutually exclusive')
r=Path(__file__).resolve().parents[2];out=a.output.resolve();build=a.build.resolve();engine=a.engine.resolve()
if not (build/'CMakeCache.txt').is_file() or f'CMAKE_HOME_DIRECTORY:INTERNAL={r / "godot-rebuild"}' not in (build/'CMakeCache.txt').read_text():raise SystemExit('Build directory must be configured for this exact source tree')
if out.exists() and any(out.iterdir()):raise SystemExit('Output directory must be empty')
out.mkdir(parents=True,exist_ok=True)
files=[f for folder in ['src','tests','godot-rebuild/bridge','godot-rebuild/tests','godot-rebuild/tools'] for f in (r/folder).rglob('*') if f.is_file() and '__pycache__' not in f.parts and f.suffix!='.pyc']
files += [r/'godot-rebuild/project/bin'/LIB_NAME,build/'libtide_core.a',r/'CMakeLists.txt']
def godot_headless(*extra):return [engine,'--headless','--audio-driver','Dummy','--path',r/'godot-rebuild/project',*extra]
def hashes():return {str(f.relative_to(r)) if f.is_relative_to(r) else str(f):hashlib.sha256(f.read_bytes()).hexdigest() for f in files}
if a.pasture:
 files += [r/'godot-rebuild/project/Art.gd',r/'godot-rebuild/project/WorldView.gd']
 files += [f for f in (r/'godot-rebuild/project/assets/art/livestock-motion-v1').rglob('*') if f.is_file()]
before=hashes();results={};env=dict(os.environ);completed=False
def run(name,cmd,clean=True):
 with (out/(name+'.log')).open('w') as f:x=subprocess.run([str(v) for v in cmd],cwd=r,env=env,stdout=f,stderr=subprocess.STDOUT,timeout=180)
 text=(out/(name+'.log')).read_text(errors='replace');errors=[s for s in text.splitlines() if re.search(r'SCRIPT ERROR|ERROR:|WARNING:|_FAIL|FAIL:',s)] if clean else []
 results[name]={'exit':x.returncode,'errors':errors,'tail':text.splitlines()[-3:]}
 (out/'partial.json').write_text(json.dumps(results,ensure_ascii=False,indent=2))
 if x.returncode or errors:raise RuntimeError(name+' failed: '+text[-2500:])
 print(name,x.returncode,flush=True)
 return text
def museum_checks():
 exe=out/'gen-museum'; fixtures=out/'museum-fixtures'; dto=out/'museum-dto';dto.mkdir()
 run('compile-museum',cxx_cmd('-I'+str(r/'src'),r/'tests/native_museum_bridge_fixtures.cpp',build/'libtide_core.a','-o',exe))
 generated=run('generate-museum',[exe,fixtures])
 if not re.search(r'^MUSEUM_FIXTURES count=6 save_load_valid=1$',generated,re.M):raise RuntimeError('Missing museum fixture marker')
 env['MOC_MUSEUM_FIXTURES']=str(fixtures);env['MOC_MUSEUM_DTO_OUT']=str(dto)
 tested=run('museum-bridge',godot_headless('--script',r/'godot-rebuild/tests/test_museum_bridge.gd'))
 marker=re.search(r'^MUSEUM_BRIDGE checks=(\d+) failures=0$',tested,re.M)
 if not marker or int(marker[1])<=0:raise RuntimeError('Missing museum success marker')
 env['MOC_MUSEUM_NATURAL_DIR']=str(out/'museum-natural')
 natural=run('museum-natural',godot_headless('--script',r/'godot-rebuild/tests/test_museum_natural_route.gd'))
 natural_marker=re.search(r'^MUSEUM_NATURAL checks=(\d+) failures=0',natural,re.M)
 if not natural_marker or int(natural_marker[1])<=0:raise RuntimeError('Missing natural route success marker')
 geom=out/'museum-geometry-fixtures'; geom_exe=out/'gen-museum-geometry'
 run('compile-museum-geometry',cxx_cmd('-I'+str(r/'src'),r/'tests/native_museum_geometry_fixtures.cpp',build/'libtide_core.a','-o',geom_exe))
 geometry_gen=run('generate-museum-geometry',[geom_exe,geom])
 if not re.search(r'^MUSEUM_GEOMETRY_FIXTURES count=6 save_load_valid=1$',geometry_gen,re.M):raise RuntimeError('Missing geometry fixture marker')
 env['MOC_MUSEUM_GEOMETRY_FIXTURES']=str(geom);env['MOC_MUSEUM_GEOMETRY_DIR']=str(out/'museum-geometry-runtime')
 geometry=run('museum-geometry',godot_headless('--script',r/'godot-rebuild/tests/test_museum_geometry.gd'))
 gm=re.search(r'^MUSEUM_GEOMETRY checks=(\d+) failures=0$',geometry,re.M)
 if not gm or int(gm[1])<=0:raise RuntimeError('Missing geometry success marker')
 artifacts={str(x.relative_to(out)):hashlib.sha256(x.read_bytes()).hexdigest() for folder in [fixtures,dto,out/'museum-natural',geom] for x in sorted(folder.rglob('*')) if x.is_file()}
 expected=['museum-ready.json','museum-donated.json','museum-already-donated.json','museum-not-owned.json','museum-wrong-cabinet.json','museum-reward-full.json','museum-stale.json','museum-context-closed.json','geode-preview.json','geode-opened.json','geode-not_owned.json','geode-inventory_full.json','mineral-ready.json']
 if any(not (dto/name).is_file() for name in expected):raise RuntimeError('Missing required actual DTO sample')
 (out/'museum-artifacts.json').write_text(json.dumps(artifacts,ensure_ascii=False,indent=2)+'\n')
def lost_books_checks():
 exe=out/'gen-lost-books'; fixtures=out/'lost-books'
 run('compile-lost-books',cxx_cmd('-I'+str(r/'src'),r/'tests/native_museum_bridge_fixtures.cpp',build/'libtide_core.a','-o',exe))
 generated=run('generate-lost-books',[exe,fixtures])
 if not re.search(r'^MUSEUM_FIXTURES count=6 save_load_valid=1$',generated,re.M):raise RuntimeError('Missing lost books fixture marker')
 env['MOC_LOST_BOOKS_DIR']=str(fixtures)
 tested=run('lost-books-bridge',godot_headless('--script',r/'godot-rebuild/tests/test_lost_books_bridge.gd'))
 marker=re.search(r'^LOST_BOOKS checks=(\d+) failures=0$',tested,re.M)
 if not marker or int(marker[1])<=0:raise RuntimeError('Missing lost books success marker')
 artifacts={str(x.relative_to(out)):hashlib.sha256(x.read_bytes()).hexdigest() for x in sorted(fixtures.rglob('*')) if x.is_file()}
 if any(not (fixtures/name).is_file() for name in ['locked.json','all-books.json','fifth-donation.json']):raise RuntimeError('Missing actual lost book DTO')
 (out/'lost-books-artifacts.json').write_text(json.dumps(artifacts,ensure_ascii=False,indent=2)+'\n')

try:
 if not a.museum_only and not a.lost_books_only:
  for name,source,args in [
  ('s11','tests/tools/gen_save11_fixtures.cpp',[out/'s11-fixtures',r/'tests/fixtures/save11']),
  ('sale','tests/test_sale_feedback.cpp',[out/'sale-fixtures']),
  ('social-player','tests/native_social_player_fixtures.cpp',[out/'social-player-fixtures']),
  ('social-route','tests/native_social_route_fixtures.cpp',[out/'social-route-fixtures'])]:
   exe=out/('gen-'+name);run('compile-'+name,cxx_cmd('-I'+str(r/'src'),'-I'+str(r/'tests'),r/source,build/'libtide_core.a','-o',exe));run('generate-'+name,[exe,*args])
  if a.pasture:
   exe=out/'gen-pasture';folder=out/'pasture';folder.mkdir()
   run('compile-pasture',cxx_cmd('-I'+str(r/'src'),'-I'+str(r/'tests'),r/'tests/test_pasture.cpp',build/'libtide_core.a','-o',exe))
   run('native-pasture',[exe]);run('generate-pasture',[exe,'--fixture',folder/'8192.txt']);run('generate-products',[exe,'--products',folder/'products.txt'])
   env['MOC_PASTURE_TEST_DIR']=str(folder);env['MOC_LABEL_CASES']=str(r/'godot-rebuild/tests/fixtures/animal-labels.json')
  run('import',godot_headless('--editor','--quit'))
  env.update(MOC_SAVE11_FIXTURE_DIR=str(out/'s11-fixtures'),MOC_SAVE11_LEGACY_DIR=str(r/'tests/fixtures/save11'),MOC_SAVE11_TEST_DIR=str(out/'s11-first'),MOC_UNIFIED_DIR=str(out/'unified-state'),MOC_ORCHARD_SAVE_TEST_DIR=str(out/'orchard'),MOC_FARM_TEST_DIR=str(out/'farm'),MOC_SALE_FIXTURE_DIR=str(out/'sale-fixtures'),MOC_SOCIAL_PLAYER_FIXTURES=str(out/'social-player-fixtures'),MOC_SOCIAL_FIXTURES=str(out/'social-route-fixtures'),MOC_PROGRESS_DIR=str(out/'progress'),MOC_PROGRESS_PHASE='suite')
  for name,script in [('s11-first','test_save11.gd'),('s11-second','test_save11.gd'),('delivery','test_unified_delivery.gd'),('orchard','test_save11_orchard.gd'),('sale','test_sale_feedback.gd'),('farm','test_sleep_farm.gd'),('social-player','test_social_player.gd'),('social-route','test_social_bridge.gd'),('sleep','test_sleep_preview.gd'),('progress','test_progress_safety.gd')]:
   if name=='s11-second':env['MOC_SAVE11_FIXTURE_DIR']=str(out/'s11-first');env['MOC_SAVE11_TEST_DIR']=str(out/'s11-second')
   if name=='delivery':env['MOC_SAVE11_FIXTURE_DIR']=str(out/'s11-fixtures')
   run(name,godot_headless('--script',r/'godot-rebuild/tests'/script))
  if a.pasture:
   for name,script in [('pasture-bridge','test_pasture_bridge.gd'),('chicken-reader','test_chicken_motion_reader.gd'),('pasture-motion','test_pasture_motion.gd'),('animal-labels','test_animal_labels.gd')]:
    run(name,godot_headless('--script',r/'godot-rebuild/tests'/script))
  for phase in ['save_process','reopen_process','startup_close_process']:
   env['MOC_PROGRESS_PHASE']=phase;env['MOC_PROGRESS_DIR']=str(out/'progress-processes');run('progress-'+phase,godot_headless('--script',r/'godot-rebuild/tests/test_progress_safety.gd'))
 else:
  run('import',godot_headless('--editor','--import','--quit'))
 if not a.lost_books_only:museum_checks()
 if not a.museum_only:lost_books_checks()
 completed=True
finally:
 after=hashes();(out/'result.json').write_text(json.dumps({'mode':'museum_partial' if a.museum_only else ('lost_books_partial' if a.lost_books_only else 'unified_backend'), 'ok':completed and before==after, 'results':results,'before':before,'after':after,'stable':before==after,'scope':'Lost books Bridge with Core-generated fixture and modified save copies; excludes Main/UI, native windows, package and human play.' if a.lost_books_only else 'Museum affected public Bridge and same-build Core-generated fixtures, plus focused Main synthetic-direction geometry; other Main/UI, native windows, App/PCK and human play are not covered.' if a.museum_only else 'Unified backend only; public Bridge plus explicit Core-generated fixtures. Main/UI integration, native windows, App/PCK and human playtest are not covered.'},ensure_ascii=False,indent=2)+'\n')
if before!=after:raise SystemExit('Inputs drifted')
print('MUSEUM_PARTIAL_VERIFIED' if a.museum_only else ('LOST_BOOKS_PARTIAL_VERIFIED' if a.lost_books_only else 'UNIFIED_BACKEND_VERIFIED'),out)

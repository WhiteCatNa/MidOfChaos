#!/usr/bin/env python3
"""Reconstruct real version-specific grammar and verify it with a matching old reader.
The v10 files come from the unchanged baseline writer. v9 removes the required
v10 combat records; v1..8 use explicit pre-quality/pre-heartSeen field widths.
These reconstructed older fixtures are not claimed to be historical player files.
Only writes the supplied output/evidence directories, never player records.
"""
import argparse,hashlib,json,subprocess
from pathlib import Path
p=argparse.ArgumentParser();p.add_argument('--oracle',required=True,type=Path);p.add_argument('--output',required=True,type=Path);args=p.parse_args()
args.output.mkdir(parents=True,exist_ok=True);oracle=args.oracle.resolve();manifest={}
def check(path,kind):
 subprocess.run([str(oracle),'load',str(path)],check=True)
 manifest[path.name]={'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'provenance':kind,'unchanged_baseline_reader_exit':0}
v10=args.output/'legacy-v10.txt';subprocess.run([str(oracle),'save',str(v10)],check=True);check(v10,'unchanged baseline952956e v10 writer')
s=v10.read_text();v9=args.output/'legacy-v9.txt';v9.write_text(''.join(('CHAOjian 9\n' if line.startswith('CHAOjian ') else line) for line in s.splitlines(keepends=True) if not line.startswith(('mineai10 ','minestory10 '))));check(v9,'v9 complete schema reconstructed from v10 by removing v10-only records')
for v in range(1,9):
 npc='npc 6 40 1 -1'+(' 0' if v>=3 else '')+(' 3' if v>=7 else '')
 inv='inv 1 6 0'+(' 2' if v>=8 else '')
 # ItemId::Bait numeric1 must be obtained from the baseline writer, not guessed.
 bait=next(line for line in s.splitlines() if line.startswith('inv ')).split();inv=' '.join(bait[:5] if v>=8 else bait[:4])
 farm='farm 0 0 0 0 0 0 0'+(' 0 0 0' if v>=8 else '')
 text=f'CHAOjian {v}\nseed 110011\nyear 1 day 1 minute 360\nmoney 86 eco 0 ecology 0.72 flags 0\n{inv}\n{npc}\n{farm}\n'
 path=args.output/f'legacy-v{v}.txt';path.write_text(text);check(path,'reconstructed actual legacy grammar; old inv/npc/farm widths, newer fields absent and safely defaulted')
for i in range(4):
 path=args.output/f'pending-pair-{i}.txt';cmd=[str(oracle),'save',str(path)]+([str(i)] if i else []);subprocess.run(cmd,check=True);check(path,'unchanged baseline writer: original pending text/NPC pair')
(args.output/'manifest.json').write_text(json.dumps({'baseline':'952956e','scope':'All fixtures loaded by unchanged baseline reader; v1..9 reconstructed, not original historical files','files':manifest},indent=2)+'\n')
print('Legacy fixtures validated:',len(manifest))

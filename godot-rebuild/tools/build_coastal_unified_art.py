#!/usr/bin/env python3
"""Deterministic, non-destructive palette harmonization for coastal art."""
from pathlib import Path
import hashlib,json
from PIL import Image
import numpy as np
ROOT=Path(__file__).resolve().parents[1]/'project/assets/art'
OUT=ROOT/'coastal-unified-v1'
# Reference: existing reviewed home and boat shed, before any transform.
# Alpha>=200, fixed 4px sampling, then deterministic Pillow median cut.
REFERENCES=[('coastal-village-v1/home-v2.png',None),('coastal-style-v1/buildings-warm-v1.png',(0,0,627,627))]
def reference_palette():
 samples=[]
 for rel,rect in REFERENCES:
  image=Image.open(ROOT/rel).convert('RGBA')
  if rect: image=image.crop(rect)
  array=np.asarray(image)[::4,::4,:].reshape(-1,4)
  samples.append(array[array[:,3]>=200,:3])
 colors=np.concatenate(samples,axis=0)
 reference=Image.fromarray(colors.reshape(1,-1,3).astype('uint8'))
 quant=reference.quantize(colors=40,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE)
 values=quant.getpalette()[:120]
 palette=[]
 for i in range(0,120,3):
  r,g,b=values[i:i+3]
  # Converge the lime-tinted plaster and bright orange reference accents to
  # warm limestone and wood while retaining each sampled shade's brightness.
  if g>=r and b<g*0.8 and g>140:
   r,g,b=min(255,int(r*1.02)),int(g*0.96),min(255,int(b*1.13)+10)
  elif r>170 and r>g*1.35 and g>b*1.2:
   r,g,b=int(r*0.78),int(g*0.88),min(255,int(b*0.95)+25)
  elif r>100 and r>g*1.45 and g<100:
   r,g,b=int(r*0.86),min(255,int(g*1.18)+5),min(255,int(b*1.1)+12)
  palette.append('%02x%02x%02x'%(r,g,b))
 return palette

SOURCES={'home.png':'coastal-village-v1/home-v2.png','shop.png':'coastal-village-v1/shop-v3.png','saloon.png':'coastal-village-v1/saloon-v2.png','buildings-warm.png':'coastal-style-v1/buildings-warm-v1.png','museum.png':'museum-smith-v1/museum.png','smith.png':'museum-smith-v1/smith.png','landmarks.png':'coastal-v2/landmarks-v3.png','livestock-buildings.png':'livestock-v1/buildings-v1.png'}
def sha(path): return hashlib.sha256(path.read_bytes()).hexdigest()
def main():
 OUT.mkdir(parents=True,exist_ok=True)
 PALETTE=reference_palette()
 pal=Image.new('P',(1,1)); flat=[int(c[i:i+2],16) for c in PALETTE for i in (0,2,4)]; pal.putpalette(flat+flat[:3]*((768-len(flat))//3))
 records={}
 for name,src in SOURCES.items():
  source=ROOT/src; image=Image.open(source).convert('RGBA'); alpha=image.getchannel('A')
  # Exact source geometry and alpha; quantization is deterministic and no dither
  # is introduced. Existing runtime supplies nearest native-pixel sampling.
  color_image=image.convert('RGB')
  if name in ('home.png','shop.png','saloon.png'):
   # The three newer illustrations contain much finer grain than the older
   # sprites. Snap their colors to a consistent coarse grid without changing
   # alpha or the source canvas; the game still performs its native sampling.
   coarse=(max(1,image.width//5),max(1,image.height//5))
   color_image=color_image.resize(coarse,Image.Resampling.NEAREST).resize(image.size,Image.Resampling.NEAREST)
  pixels=np.array(color_image)
  # Re-map orange roof materials in the upper part of the known building
  # cells only. Keep wood, doors, lower facades, alpha and geometry intact.
  if name in ('buildings-warm.png','museum.png','smith.png','livestock-buildings.png'):
   row_count=2 if name=='buildings-warm.png' else 1
   cell_h=image.height/row_count
   for row in range(row_count):
    top=int(row*cell_h); bottom=int((row+0.50)*cell_h)
    view=pixels[top:bottom]; rr=view[:,:,0].astype('int16'); gg=view[:,:,1].astype('int16'); bb=view[:,:,2].astype('int16')
    roof=(rr>70)&(rr>gg*1.30)&(gg>bb*1.12)&(gg>20)
    level=(rr+gg+bb)//3
    for threshold,color in [(0,(49,55,73)),(95,(75,83,100)),(135,(101,117,138)),(175,(143,156,169))]:
     select=roof & (level>=threshold); view[select]=color
  rgb=Image.fromarray(pixels,'RGB').quantize(palette=pal,dither=Image.Dither.NONE).convert('RGBA')
  rgb.putalpha(alpha); target=OUT/name; rgb.save(target,optimize=False)
  assert rgb.size==image.size and rgb.getchannel('A').tobytes()==alpha.tobytes()
  records[name]={'source':src,'source_sha256':sha(source),'output_sha256':sha(target),'size':list(image.size),'alpha_sha256':hashlib.sha256(alpha.tobytes()).hexdigest()}
 (OUT/'manifest.json').write_text(json.dumps({'palette':PALETTE,'palette_method':'alpha>=200; fixed stride 4; PIL median cut 40; warm-limestone and wood convergence; no dither','palette_references':[{'path':r,'crop':c,'sha256':sha(ROOT/r)} for r,c in REFERENCES],'files':records,'scope':'source colors only; alpha and source geometry unchanged; native sampling performed at runtime'},indent=2)+'\n')
 print('UNIFIED_ASSETS',len(records),'palette',len(PALETTE),'alpha_exact',len(records))
if __name__=='__main__': main()

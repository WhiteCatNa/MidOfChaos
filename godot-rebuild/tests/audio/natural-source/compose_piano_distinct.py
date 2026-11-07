from pathlib import Path
import math, re, subprocess, wave
import numpy as np
p=Path(__file__).parent; sr=44100
name={48:'C3',52:'E3',53:'F3',55:'G3',57:'A3',59:'B3',60:'C4',62:'D4',64:'E4',65:'F4',67:'G4',69:'A4',71:'B4',72:'C5',74:'D5',76:'E5',77:'F5',79:'G5',81:'A5'}
chords=[[48, 52, 55], [52, 55, 59], [57, 60, 64], [53, 57, 60], [48, 52, 55], [55, 59, 62], [53, 57, 60], [48, 52, 55], [57, 60, 64], [52, 55, 59], [53, 57, 60], [48, 52, 55], [57, 60, 64], [53, 57, 60], [55, 59, 62], [48, 52, 55]]
theme=[(0, 79), (1.5, 76), (3, 72), (4, 74), (5.5, 76), (7, 79), (8.5, 81), (10, 79), (11, 76), (12.5, 72), (14, 69), (16, 76), (17, 74), (18.5, 72), (20, 69), (21.5, 72), (23, 74), (24, 76), (25.5, 79), (27, 76), (28, 74), (30, 72), (32, 72), (33, 76), (34.5, 79), (36, 81), (37.5, 79), (39, 76), (40, 74), (41.5, 72), (43, 69), (44, 72), (46, 74), (48, 76), (49.5, 81), (51, 79), (52, 76), (53.5, 74), (55, 72), (56, 69), (57.5, 72), (59, 74), (60, 76), (61.5, 74), (63, 72)]
for cat in ('piano',):
 beat=60/(84 if cat=='nylon' else 74); total=round(128*beat*sr); out=np.zeros((total,2),np.float64)
 samples={}
 for n,label in name.items():
  f=next(x for x in (p/cat).glob('*.ogg') if re.search('_'+label+'_01.ogg$',x.name))
  raw=subprocess.check_output(['ffmpeg','-v','error','-i',str(f),'-f','f32le','-ac','2','-ar',str(sr),'-'])
  samples[n]=np.frombuffer(raw,dtype='<f4').reshape(-1,2).astype(np.float64)
 def put(n,t,length,amp,pan):
  data=samples[n];count=min(len(data),round(length*sr));start=round(t*sr)
  if count<=0:return
  x=data[:count].copy();fade=min(count,round(.18*sr));x[-fade:]*=np.linspace(1,0,fade)[:,None]
  x[:,0]*=math.sqrt((1-pan)/2);x[:,1]*=math.sqrt((1+pan)/2)
  indexes=(start+np.arange(count))%total;out[indexes]+=amp*x
 for bar in range(32):
  ch=chords[bar%16];section=bar//8
  if cat=='nylon':
   pattern=[0,1,2,1,0,1,2,1] if section%2==0 else [0,2,1,2,0,2,1,2]
   for k,idx in enumerate(pattern):
    if (bar%4==3 and k in (5,7)) or (section==2 and k in (1,3,5,7)):continue
    put(ch[idx],(bar*4+k*.5)*beat+(k%2)*.012,.72*beat,.42,-.2)
  else:
   if section!=2 or bar%2==0:
    for k,n in enumerate(ch):put(n,(bar*4)*beat+k*.018,3.2*beat,.22,-.12+k*.12)
   if bar%2==1:put(ch[2],(bar*4+2.5)*beat,1.3*beat,.16,.15)
 for t,n in theme:
  if not(cat=='piano' and int(t)%8 in (3,7)):put(n,t*beat,1.2*beat,.5 if cat=='nylon' else .34,.14)
  if int(t)%8 not in (2,3,6,7):put(n-12,(t+64)*beat,1.4*beat,.42 if cat=='nylon' else .29,-.08)
 peak=float(np.max(np.abs(out)));out*=min(1,.45/peak)
 dst=p/'piano_distinct_raw.wav'
 with wave.open(str(dst),'wb') as w:w.setparams((2,2,sr,total,'NONE','not compressed'));w.writeframes((np.clip(out,-1,1)*32767).astype('<i2').tobytes())
 print(cat,'seconds',total/sr,'peak',float(np.max(np.abs(out))))

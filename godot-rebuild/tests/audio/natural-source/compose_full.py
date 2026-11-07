from pathlib import Path
import math, re, subprocess, wave
import numpy as np
p=Path(__file__).parent; sr=44100
name={48:'C3',52:'E3',53:'F3',55:'G3',57:'A3',59:'B3',60:'C4',62:'D4',64:'E4',65:'F4',67:'G4',69:'A4',71:'B4',72:'C5',74:'D5',76:'E5',77:'F5',79:'G5',81:'A5'}
chords=[[53, 57, 60], [48, 52, 55], [55, 59, 62], [57, 60, 64], [53, 57, 60], [48, 52, 55], [53, 57, 60], [55, 59, 62], [57, 60, 64], [53, 57, 60], [48, 52, 55], [55, 59, 62], [53, 57, 60], [48, 52, 55], [55, 59, 62], [48, 52, 55]]
theme=[(0, 72), (0.75, 76), (2, 77), (3, 79), (4.5, 76), (6, 74), (7, 72), (8, 74), (9.5, 79), (11, 81), (12, 79), (13, 76), (14.5, 74), (16, 72), (17, 76), (18.5, 81), (20, 79), (21.5, 76), (23, 72), (24, 77), (25, 76), (26.5, 74), (28, 72), (30, 74), (32, 81), (33, 79), (34.5, 76), (36, 77), (37.5, 76), (39, 72), (40, 74), (41.5, 76), (43, 79), (44, 76), (46, 74), (48, 77), (49, 79), (50.5, 81), (52, 79), (53.5, 76), (55, 74), (56, 72), (57.5, 74), (59, 76), (60.5, 74), (62, 72)]
for cat in ('nylon','piano'):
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
 dst=p/f'{cat}_full_raw.wav'
 with wave.open(str(dst),'wb') as w:w.setparams((2,2,sr,total,'NONE','not compressed'));w.writeframes((np.clip(out,-1,1)*32767).astype('<i2').tobytes())
 print(cat,'seconds',total/sr,'peak',float(np.max(np.abs(out))))

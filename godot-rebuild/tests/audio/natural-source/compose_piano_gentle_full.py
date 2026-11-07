from pathlib import Path
import math, re, subprocess, wave
import numpy as np
p=Path(__file__).parent; sr=44100
name={48:'C3',52:'E3',53:'F3',55:'G3',57:'A3',59:'B3',60:'C4',62:'D4',64:'E4',65:'F4',67:'G4',69:'A4',71:'B4',72:'C5',74:'D5',76:'E5',77:'F5',79:'G5',81:'A5'}
chords=[[48, 52, 55], [52, 55, 59], [57, 60, 64], [53, 57, 60], [48, 52, 55], [55, 59, 62], [53, 57, 60], [48, 52, 55], [57, 60, 64], [52, 55, 59], [53, 57, 60], [48, 52, 55], [57, 60, 64], [53, 57, 60], [55, 59, 62], [48, 52, 55]]
theme=[(0, 72), (1, 76), (2.5, 79), (4, 76), (5.5, 74), (7, 72), (8, 69), (9.5, 72), (11, 76), (12.5, 74), (14, 72), (16, 72), (17.5, 76), (19, 81), (20, 79), (21.5, 76), (23, 74), (24, 72), (25.5, 74), (27, 76), (28.5, 74), (30, 72)]
for cat in ('piano',):
 beat=60/80; total=round(128*beat*sr); out=np.zeros((total,2),np.float64)
 samples={}
 for n,label in name.items():
  f=next(x for x in (p/cat).glob('*.ogg') if re.search('_'+label+'_01.ogg$',x.name))
  raw=subprocess.check_output(['ffmpeg','-v','error','-i',str(f),'-f','f32le','-ac','2','-ar',str(sr),'-'])
  samples[n]=np.frombuffer(raw,dtype='<f4').reshape(-1,2).astype(np.float64)
 def put(n,t,length,amp,pan):
  data=samples[n];count=min(len(data),round(length*sr));start=round(t*sr)
  if count<=0:return
  x=data[:count].copy(); attack=min(count,round(.035*sr)); x[:attack]*=np.linspace(0,1,attack)[:,None]; fade=min(count,round(.28*sr));x[-fade:]*=np.linspace(1,0,fade)[:,None]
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
    for k in (0,): put(ch[k],(bar*4+k)*beat,2.2*beat,.11,-.10+k*.10)
   if bar%2==1:put(ch[2],(bar*4+2.5)*beat,1.8*beat,.09,.15)
 for section in range(4):
  for t,n in theme:
   if t in (1, 5.5, 9.5, 17.5, 21.5, 25.5): continue
   if section==1 and t in (4, 14, 24): continue
   if section==2 and t in (2.5, 12.5, 19, 28.5): continue
   note = n-12 if section==2 else n
   put(note,(t+32*section)*beat,1.65*beat,.17 if section==2 else .19,.14 if section!=2 else -.08)

 peak=float(np.max(np.abs(out)));out*=min(1,.45/peak)
 dst=p/'piano_gentle_full_raw.wav'
 with wave.open(str(dst),'wb') as w:w.setparams((2,2,sr,total,'NONE','not compressed'));w.writeframes((np.clip(out,-1,1)*32767).astype('<i2').tobytes())
 print(cat,'seconds',total/sr,'peak',float(np.max(np.abs(out))))

from pathlib import Path
import hashlib,json,subprocess,wave,sys
import numpy as np
from scipy.signal import butter,sosfiltfilt
if len(sys.argv) != 4:
 raise SystemExit('usage: make_candidates.py SEA_OGG NYLON_OGG OUTPUT_DIRECTORY')
sea=Path(sys.argv[1]);guitar=Path(sys.argv[2]);p=Path(sys.argv[3]);p.mkdir(parents=True,exist_ok=True)
sr=44100
def decode(f):
 return np.frombuffer(subprocess.check_output(['ffmpeg','-v','error','-i',str(f),'-ar',str(sr),'-ac','2','-f','f32le','-']),dtype='<f4').reshape(-1,2).astype(np.float64)
s=decode(sea); g=decode(guitar)
def segment(x,start,length,lowpass,attack,release,peak):
 y=x[int(start*sr):int((start+length)*sr)].copy()
 y=sosfiltfilt(butter(3,lowpass,fs=sr,output='sos'),y,axis=0)
 n=len(y); a=max(1,int(attack*sr)); b=max(1,int(release*sr))
 env=np.ones(n);env[:a]=np.sin(np.linspace(0,np.pi/2,a))**2;env[-b:]=np.cos(np.linspace(0,np.pi/2,b))**2
 y*=env[:,None];m=np.max(np.abs(y));return y*(peak/m if m else 0)
def layer(duration,parts):
 out=np.zeros((int(sr*duration),2))
 for offset,data,gain in parts:
  start=int(offset*sr);n=min(len(data),len(out)-start);out[start:start+n]+=data[:n]*gain
 return out
# These are stylised compositions from the identified recordings, not recordings of fishing.
water=segment(s,9.0,.34,4500,.012,.16,.24)
softwater=segment(s,23.0,.27,3200,.015,.16,.17)
pluck=segment(g,0,.34,2800,.008,.20,.20)
notes=segment(g,.02,.36,2300,.018,.22,.13)
outputs={
 'cast_water':layer(.62,[(0,pluck,.55),(.17,water,1)]),
 'caught':layer(.72,[(0,softwater,.8),(.19,notes,.65),(.32,notes,.35)]),
 'escaped':layer(.5,[(0,softwater,.75),(.13,pluck,.28)]),
 'cancel':layer(.42,[(0,pluck,.48)])}
manifest={'sample_rate':sr,'channels':2,'bits':16,'sources':{},'files':{},'description':'Stylistic candidate; sea and guitar excerpts shaped and layered, no actual rod/splash recording.'}
for label,f in [('sea',sea),('nylon',guitar)]:manifest['sources'][label]={'path':str(f),'sha256':hashlib.sha256(f.read_bytes()).hexdigest()}
for name,y in outputs.items():
 assert np.max(np.abs(y))<.6
 out=p/(name+'.wav'); pcm=np.clip(np.rint(y*32767),-32768,32767).astype('<i2')
 with wave.open(str(out),'wb') as w:w.setparams((2,2,sr,len(pcm),'NONE','not compressed'));w.writeframes(pcm.tobytes())
 manifest['files'][out.name]={'seconds':len(y)/sr,'sample_peak':float(np.max(np.abs(y))),'sha256':hashlib.sha256(out.read_bytes()).hexdigest()}
(p/'manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n')
print(json.dumps(manifest,ensure_ascii=False,indent=2))

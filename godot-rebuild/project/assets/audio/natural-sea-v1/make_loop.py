from pathlib import Path
import numpy as np,subprocess,wave
p=Path(__file__).parent;sr=44100
raw=subprocess.check_output(['ffmpeg','-v','error','-i',str(p/'denis_source.ogg'),'-ar',str(sr),'-ac','2','-f','f32le','-'])
x=np.frombuffer(raw,dtype='<f4').reshape(-1,2).astype(np.float64); n=4*sr
fade=np.linspace(0,1,n,endpoint=False)[:,None]
y=np.concatenate((x[n:-n],x[-n:]*(1-fade)+x[:n]*fade))
peak=np.max(np.abs(y)); y*=min(1,.45/peak)
with wave.open(str(p/'shore_real_loop.wav'),'wb') as w:w.setparams((2,2,sr,len(y),'NONE','not compressed'));w.writeframes((np.clip(y,-1,1)*32767).astype('<i2').tobytes())
print('seconds',len(y)/sr,'input_peak',float(peak),'boundary_delta',np.abs(y[0]-y[-1]).tolist())

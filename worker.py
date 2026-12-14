from pathlib import Path
import sys, subprocess, tempfile, json
import numpy as np
import soundfile as sf
from praatio import textgrid
class Worker:
 def __init__(self): self.q=self
 def put(self,event):
  kind,val=event
  if kind=="done": val=[str(val[0]),val[1],val[2]]
  print(json.dumps([kind,val]),flush=True)
 def process(self,src,txt,model,p,g,r,f):
  try:
   with tempfile.TemporaryDirectory(prefix='superko-') as tmp:
    t=Path(tmp); inp=t/'input'; out=t/'output'; inp.mkdir(); out.mkdir()
    def run(args):
     proc=subprocess.run(args,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True)
     if proc.returncode: raise RuntimeError(proc.stdout[-3500:])
    self.q.put(('status','Preparing audio…'))
    run(['ffmpeg','-v','error','-y','-i',str(src),'-ar','16000','-ac','1','-c:a','pcm_s16le',str(inp/'audio.wav')]); (inp/'audio.lab').write_text(txt,encoding='utf-8')
    self.q.put(('status','Aligning speech and transcript…'))
    mfa=Path(sys.executable).parent/'mfa'
    config=t/'alignment.yaml'
    config.write_text('beam: 100\nretry_beam: 400\n',encoding='utf-8')
    run([str(mfa),'align',str(inp),model,model,str(out),'--clean','--num_jobs','2','--config_path',str(config)])
    grid=out/'audio.TextGrid'; tg=textgrid.openTextgrid(str(grid),includeEmptyIntervals=True); words=tg.getTier('words')
    self.q.put(('status','Reducing pauses and protecting speech…'))
    run(['ffmpeg','-v','error','-y','-i',str(src),'-c:a','pcm_f32le',str(t/'original.wav')]); audio,sr=sf.read(t/'original.wav',always_2d=True,dtype='float32')
    if abs(len(audio)/sr-tg.maxTimestamp)>0.15: raise ValueError('Alignment duration does not match audio.')
    gain=10**(-r/20); count=0; total=0
    for start,end,label in words.entries:
     if label.strip() or end-start<g: continue
     a=max(0,int((start+p)*sr)); b=min(len(audio),int((end-p)*sr)); n=b-a
     if n<=0:continue
     env=np.full(n,gain,dtype=np.float32); fade=min(int(f*sr),n//2)
     if fade: env[:fade]=np.linspace(1,gain,fade); env[-fade:]=np.linspace(gain,1,fade)
     audio[a:b]*=env[:,None]; count+=1; total+=n/sr
    dest=Path(sys.argv[8]); sf.write(dest,audio,sr,subtype='FLOAT'); self.q.put(('done',(dest,count,total)))
  except Exception as e:self.q.put(('error',str(e)))

if __name__=="__main__":
 Worker().process(Path(sys.argv[1]),Path(sys.argv[2]).read_text(),sys.argv[3],*map(float,sys.argv[4:8]))

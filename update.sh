#!/bin/bash
set -euo pipefail
umask 077
share="$HOME/.local/share"
old="$share/superko-audio-cleaner-v5"
new="$share/superko-audio-cleaner-v5-repair"
base="$HOME/Superko-Audio-Cleaner"
desktop="$share/applications/superko-audio-cleaner-v5-repair.desktop"
export MAMBA_ROOT_PREFIX="$HOME/micromamba"
mm="$HOME/.local/bin/micromamba"
die(){ echo "$*" >&2; exit 1; }
[[ -x "$mm" ]] || die 'Run bash install.sh first.'
for util in ffmpeg ffprobe ffplay; do command -v "$util" >/dev/null || die "Missing $util"; done
if pgrep -u "$UID" -f '^(/[^ ]*/)?python[^ ]* .*[/]superko-audio-cleaner-v5(-repair)?/app[.]py' >/dev/null; then die 'Close Superko Audio Cleaner and try again.'; fi
backup=$(mktemp -d "$HOME/Superko-backup-$(date +%Y%m%d-%H%M%S)-XXXXXX")
echo "Backup: $backup"
if [[ -d "$old" ]]; then cp -a "$old" "$backup/"; fi
for path in "$new" "$desktop" "$base"/settings_v5*.json "$share"/applications/superko-audio-cleaner-v5.desktop; do
 if [[ -e "$path" ]]; then cp -a "$path" "$backup/"; fi
done
mkdir -p "$old" "$HOME/.local/bin" "$base/logs" "$share/applications"
stage=$(mktemp -d "$share/.superko-stage-XXXXXX")
trap 'if [[ -n "${stage:-}" && "$stage" == "$share"/.superko-stage-* ]]; then rm -rf -- "$stage"; fi' EXIT
cd -- "$(dirname -- "$0")"
cp app.py worker.py test_audio.py icon.svg run-worker start "$stage/"
chmod 700 "$stage/run-worker" "$stage/start"
if [[ -f "$old/icon.svg" ]]; then cp "$old/icon.svg" "$stage/icon.svg"; fi
/usr/bin/python3 -m py_compile "$stage/app.py" "$stage/worker.py"
export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1
"$mm" run -n superko-v4 python "$stage/test_audio.py"
"$mm" run -n superko-v4 python - <<'PY' | tee "$backup/components.txt"
import json,sys,os,zipfile,hashlib
from pathlib import Path
from importlib.metadata import version
print(sys.version)
import kalpy, numpy, soundfile, praatio
v=version('montreal-forced-aligner')
print('MFA',v)
if not v.startswith('3.4.'):raise SystemExit('MFA 3.4.x required.')
for path in (Path(sys.prefix)/'conda-meta').glob('*.json'):
 if path.name.startswith(('kalpy-','kaldi-','praatio-','numpy-','pysoundfile-')):print(path.stem)
models=Path(os.getenv('MFA_ROOT_DIR','~/Documents/MFA')).expanduser()/'pretrained_models'
for lang in ['czech_mfa','english_mfa']:
 for folder,ext in [('dictionary','.dict'),('acoustic','.zip')]:
  p=models/folder/(lang+ext)
  if not p.is_file():
   if lang=='english_mfa':print('Missing English model:',p); continue
   raise SystemExit('Missing '+str(p))
  if ext=='.zip':
   with zipfile.ZipFile(p) as z:
    if z.testzip():raise SystemExit('Damaged model '+str(p))
  h=hashlib.sha256()
  with p.open('rb') as f:
   for block in iter(lambda:f.read(1048576),b''):h.update(block)
  print(p,h.hexdigest())
PY
if [[ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]]; then
 (cd "$stage" && /usr/bin/python3 - <<'PY'
from app import App,Gtk
a=App()
a.show_all()
assert a.seconds.get_adjustment().get_upper()==10
assert a.seconds.get_adjustment().get_lower()==1
assert a.profile.get_active_text() in ('Custom','Standard','Gentle','Aggressive')
a.tmp.cleanup()
a.destroy()
PY
 )
fi
/usr/bin/python3 - "$stage" "$backup" "$old" "$base" <<'PY'
import json,os,sys,shutil,tempfile,subprocess
from pathlib import Path
stage,backup,old,base=map(Path,sys.argv[1:])
home=Path.home()
apps=old.parent/'applications'
main=apps/(old.name+'.desktop')
repair=old.with_name(old.name+'-repair')
changes={}
for name in ['worker.py','test_audio.py','run-worker','start','icon.svg','app.py']:
 changes[old/name]=((stage/name).read_bytes(),0o700 if name in ('start','run-worker') else 0o600)
cfg=base/'settings_v5.json'
alt=base/'settings_v5_repair.json'
data={}
for file in sorted([p for p in (cfg,alt) if p.exists()],key=lambda p:p.stat().st_mtime):
 obj=json.loads(file.read_text())
 if not isinstance(obj,dict):raise SystemExit('Invalid settings '+str(file))
 data.update(obj)
if data:changes[cfg]=(json.dumps(data,ensure_ascii=False).encode(),0o600)
dirs={apps,home/'Desktop',home/'Plocha'}
if shutil.which('xdg-user-dir'):
 path=subprocess.run(['xdg-user-dir','DESKTOP'],capture_output=True,text=True).stdout.strip()
 if path and Path(path).is_absolute():dirs.add(Path(path))
targets={main}
for folder in dirs:
 if not folder.is_dir():continue
 for p in folder.glob('*.desktop'):
  if p.is_symlink() or not p.is_file() or p.stat().st_size>131072:continue
  text=p.read_text(errors='replace')
  if any(l.startswith('Exec=') and (str(old)+'/' in l or str(repair)+'/' in l) for l in text.splitlines()):targets.add(p)
for p in targets:
 if not p.resolve().is_relative_to(home.resolve()): raise SystemExit('Launcher outside home directory: '+str(p))
 hidden='NoDisplay=true' if p==apps/(repair.name+'.desktop') else ''
 entry=f"""[Desktop Entry]
Type=Application
Name=Superko Audio Cleaner
Exec="{old}/start"
Icon={old}/icon.svg
Terminal=false
Categories=AudioVideo;Audio;
StartupWMClass=superko-audio-cleaner-v5
{hidden}
"""
 changes[p]=(entry.encode(),0o644 if p.parent==apps else 0o755)
changes[home/'.local/bin'/old.name]=(b'#!/bin/bash\nexec "$HOME/.local/share/superko-audio-cleaner-v5/start" "$@"\n',0o700)
manifest=[]
for p in changes:
 if p.is_symlink():raise SystemExit('Cannot replace symlink: '+str(p))
 rel=p.relative_to(home)
 dest=backup/'restore'/rel
 if p.exists():
  dest.parent.mkdir(parents=True,exist_ok=True)
  shutil.copy2(p,dest)
 manifest.append(str(rel))
(backup/'files.json').write_text(json.dumps(manifest))
rollback=backup/'restore.py'
rollback.write_text("""from pathlib import Path
import json,shutil,os,tempfile
root=Path(__file__).resolve().parent
for rel in json.loads((root/'files.json').read_text()):
 p=Path.home()/rel
 src=root/'restore'/rel
 if src.exists():
  with tempfile.NamedTemporaryFile(dir=p.parent,delete=False) as f:name=f.name
  shutil.copy2(src,name)
  os.replace(name,p)
 else:p.unlink(missing_ok=True)
print('Previous installation restored.')
""")
try:
 for p,(content,mode) in changes.items():
  with tempfile.NamedTemporaryFile(dir=p.parent,delete=False) as f:
   f.write(content)
   os.fchmod(f.fileno(),mode)
  os.replace(f.name,p)
  if p.read_bytes()!=content:raise IOError(p)
except BaseException:
 subprocess.run([sys.executable,str(rollback)],check=True)
 raise
for p in targets:print('Launcher:',p)
print('Restore after closing the app: python3 "'+str(rollback)+'"')
PY
if command -v update-desktop-database >/dev/null; then update-desktop-database "$share/applications" || true; fi
echo "Superko Audio Cleaner 5.3.0 installed."

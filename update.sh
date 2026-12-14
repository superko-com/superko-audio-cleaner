#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
sudo apt-get install -y python3-gi gir1.2-gtk-3.0
export PATH="$HOME/.local/bin:$PATH"
MM="$(command -v micromamba)"
export MAMBA_ROOT_PREFIX="${MAMBA_ROOT_PREFIX:-$HOME/micromamba}"
"$MM" run -n superko-v4 python -c 'import soundfile,numpy,praatio'
DEST="$HOME/.local/share/superko-audio-cleaner-v5"
mkdir -p "$DEST" "$HOME/.local/bin" "$HOME/.local/share/applications"
if [ -f "$DEST/app.py" ]; then cp "$DEST/app.py" "$DEST/app.py.bak"; fi
cp app.py worker.py icon.svg "$DEST/"
printf '#!/usr/bin/env bash\nexport MAMBA_ROOT_PREFIX=%q\nexec %q run -n superko-v4 python %q "$@"\n' "$MAMBA_ROOT_PREFIX" "$MM" "$DEST/worker.py" > "$DEST/run-worker"
chmod +x "$DEST/run-worker"
printf '#!/usr/bin/env bash\nexec /usr/bin/python3 %q\n' "$DEST/app.py" > "$HOME/.local/bin/superko-audio-cleaner-v5"
chmod +x "$HOME/.local/bin/superko-audio-cleaner-v5"
cat > "$HOME/.local/share/applications/superko-audio-cleaner-v5.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Superko Audio Cleaner
Exec="$HOME/.local/bin/superko-audio-cleaner-v5"
Icon=$DEST/icon.svg
StartupWMClass=superko-audio-cleaner-v5
Terminal=false
Categories=AudioVideo;Audio;
EOF
echo 'Installed Superko Audio Cleaner v5.2.0. Previous version retained.'

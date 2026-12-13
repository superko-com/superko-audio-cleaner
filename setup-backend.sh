#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
SRC="$PWD"
DEST="$HOME/.local/share/superko-audio-cleaner"
mkdir -p "$DEST" "$HOME/.local/bin" "$HOME/.local/share/applications"
sudo apt-get update
sudo apt-get install -y ffmpeg curl bzip2 fontconfig fonts-dejavu-core fonts-ubuntu fonts-noto-core zenity
export PATH="$HOME/.local/bin:$PATH"
if ! command -v micromamba >/dev/null; then
 curl -fsSL https://micro.mamba.pm/api/micromamba/linux-64/latest | tar -xj -C "$HOME/.local" bin/micromamba
fi
MM="$(command -v micromamba)"
export MAMBA_ROOT_PREFIX="${MAMBA_ROOT_PREFIX:-$HOME/micromamba}"
# Separate environment: never modify the existing V2/V3 environment.
"$MM" create -y -n superko-v4 -c conda-forge montreal-forced-aligner numpy pysoundfile praatio tk pip
"$MM" run -n superko-v4 python -m pip install tkinterdnd2 || echo 'Drag and drop unavailable; file picker remains usable.'
for lang in czech_mfa english_mfa; do
 "$MM" run -n superko-v4 mfa model download acoustic "$lang"
 "$MM" run -n superko-v4 mfa model download dictionary "$lang"
done
"$MM" run -n superko-v4 python -c 'import tkinter, soundfile, numpy, praatio'

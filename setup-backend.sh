#!/usr/bin/env bash
set -euo pipefail
export MAMBA_ROOT_PREFIX="$HOME/micromamba"
mm="$HOME/.local/bin/micromamba"
sudo apt-get update
sudo apt-get install -y ffmpeg curl bzip2 ca-certificates python3-gi gir1.2-gtk-3.0 xdg-utils
mkdir -p "$HOME/.local/bin"
if [[ ! -x "$mm" ]]; then
  curl -fsSL https://micro.mamba.pm/api/micromamba/linux-64/latest | tar -xj -C "$HOME/.local" bin/micromamba
fi
if [[ ! -d "$MAMBA_ROOT_PREFIX/envs/superko-v4" ]]; then
  "$mm" create -y -n superko-v4 -c conda-forge montreal-forced-aligner=3.4.5 kalpy=0.10.6 numpy pysoundfile praatio
fi
models="${MFA_ROOT_DIR:-$HOME/Documents/MFA}/pretrained_models"
for lang in czech_mfa english_mfa; do
  for kind in acoustic dictionary; do
    ext=zip
    if [[ $kind == dictionary ]]; then ext=dict; fi
    if [[ ! -s "$models/$kind/$lang.$ext" ]]; then
      "$mm" run -n superko-v4 mfa model download "$kind" "$lang"
    fi
  done
done

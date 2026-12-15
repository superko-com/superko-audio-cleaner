#!/usr/bin/env bash
set -euo pipefail
rm -f -- "$HOME/.local/share/applications/superko-audio-cleaner-v54-preview.desktop" "$HOME/.local/share/applications/superko-audio-cleaner-v5-repair.desktop" "$HOME/.local/share/applications/superko-audio-cleaner-v5.desktop" "$HOME/.local/bin/superko-audio-cleaner-v5"
echo 'Launcher removed. Application files, shared backend, settings and audio retained.'

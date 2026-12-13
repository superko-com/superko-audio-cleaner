#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
bash setup-backend.sh
bash update.sh

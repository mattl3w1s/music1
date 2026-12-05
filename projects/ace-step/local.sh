#!/usr/bin/env bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
[[ "$(uname -s)-$(uname -m)" == Darwin-arm64 ]] || { echo "Local mode requires Apple Silicon"; exit 1; }
sysctl -n hw.memsize | awk '{printf "Unified memory: %.1f GiB\n",$1/1073741824}'
mkdir -p .vendor inputs outputs
[[ -d .vendor/ace-step/.git ]] || git clone https://github.com/ACE-Step/ACE-Step-1.5.git .vendor/ace-step
cd .vendor/ace-step
exec bash start_gradio_ui_macos.sh

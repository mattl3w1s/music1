#!/usr/bin/env bash
set -euo pipefail
cd /workspace
command -v uv >/dev/null || { curl -LsSf https://astral.sh/uv/install.sh | sh; export PATH="$HOME/.local/bin:$PATH"; }
[[ -d ace-step/.git ]] || git clone https://github.com/ACE-Step/ACE-Step-1.5.git ace-step
cd ace-step
uv sync
# Keep UI on loopback; access via SSH forward.
echo 'ACE-Step installed. Run mise ui ace to launch.'

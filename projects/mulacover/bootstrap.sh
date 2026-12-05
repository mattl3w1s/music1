#!/usr/bin/env bash
set -euo pipefail
cd /workspace
command -v nvidia-smi >/dev/null
nvidia-smi
apt-get update && apt-get install -y git curl ffmpeg libsndfile1
command -v uv >/dev/null || { curl -LsSf https://astral.sh/uv/install.sh | sh; export PATH="$HOME/.local/bin:$PATH"; }
[[ -d MuLaCover/.git ]] || git clone https://github.com/HeartMuLa/MuLaCover.git
cd MuLaCover
uv venv --python 3.10
uv pip install --python .venv/bin/python torch==2.10.0 torchvision==0.25.0 torchaudio==2.10.0 --index-url https://download.pytorch.org/whl/cu130
uv pip install --python .venv/bin/python -e '.[audio]' huggingface_hub
HF=.venv/bin/hf
"$HF" download HeartMuLa/MuLaCover --local-dir ckpt/MuLaCover
(cd ckpt/MuLaCover && sha256sum -c SHA256SUMS)
"$HF" download Qwen/Qwen3-Embedding-0.6B --local-dir ckpt/Qwen3-Embedding-0.6B
"$HF" download HeartMuLa/HeartCodec-oss-20260123 --local-dir ckpt/HeartCodec-oss
mkdir -p ckpt/SymbolicTranscriptor/{yourmt3,chord}
curl -fL --retry 3 'https://huggingface.co/spaces/mimbres/YourMT3/resolve/main/amt/logs/2024/mc13_256_g4_all_v7_mt3f_sqr_rms_moe_wf4_n8k2_silu_rope_rp_b36_nops/checkpoints/last.ckpt' -o ckpt/SymbolicTranscriptor/yourmt3/last.ckpt
for fold in 0 1 2 3 4; do
 f="joint_chord_net_ismir_naive_v1.0_reweight(0.0,10.0)_s${fold}.best.sdict"
 curl -fL --retry 3 "https://raw.githubusercontent.com/music-x-lab/ISMIR2019-Large-Vocabulary-Chord-Recognition/master/cache_data/$f" -o "ckpt/SymbolicTranscriptor/chord/$f"
done
env -u LD_LIBRARY_PATH .venv/bin/python -c 'import torch; from mulacover import MuLaCoverGenPipeline; assert torch.cuda.is_available()'

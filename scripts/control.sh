#!/usr/bin/env bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
cmd="${1:-status}"; model="${2:-ace}"; shift $(( $# >= 2 ? 2 : $# ))
case "$model" in ace) id="${ACE_POD_ID:-}"; host="${ACE_SSH_HOST:-}"; port="${ACE_SSH_PORT:-22}";; mula) id="${MULA_POD_ID:-}"; host="${MULA_SSH_HOST:-}"; port="${MULA_SSH_PORT:-22}";; *) echo "Use ace or mula"; exit 2;; esac
api() { : "${RUNPOD_API_KEY:?Set RUNPOD_API_KEY in .env}"; : "${id:?Set pod ID in .env}"; curl --fail-with-body -sS -H "Authorization: Bearer $RUNPOD_API_KEY" "$@"; }
sshargs=(-p "$port" -o StrictHostKeyChecking=ask)
scpargs=(-P "$port" -o StrictHostKeyChecking=ask)
if [[ -n "${SSH_IDENTITY:-}" ]]; then sshargs+=(-i "$SSH_IDENTITY"); scpargs+=(-i "$SSH_IDENTITY"); fi
remote() { : "${host:?Set direct SSH host in .env}"; ssh "${sshargs[@]}" "$host" "$@"; }
case "$cmd" in
 status) api "https://rest.runpod.io/v1/pods/$id"; echo;;
 start) api -X POST "https://rest.runpod.io/v1/pods/$id/start"; echo; echo "Pod start requested. Check status and update SSH endpoint if changed.";;
 stop) api -X POST "https://rest.runpod.io/v1/pods/$id/stop"; echo;;
 bootstrap) if [[ "$model" == ace ]]; then remote bash -s < projects/ace-step/remote.sh; else remote bash -s < projects/mulacover/bootstrap.sh; fi;;
 tunnel) [[ "$model" == ace ]]; : "${host:?Set SSH host}"; ssh "${sshargs[@]}" -N -L 7860:127.0.0.1:7860 "$host";;
 ui) [[ "$model" == ace ]]; remote 'cd /workspace/ace-step && export PATH="$HOME/.local/bin:$PATH" && bash start_gradio_ui.sh';;
 cover)
 [[ "$model" == mula && $# == 5 ]] || { echo "Usage: mise cover mula INPUT LYRICS TAGS OUTPUT SEED"; exit 2; }
 input="$1"; lyrics="$2"; tags="$3"; output="$4"; seed="$5"
 [[ -f "$input" && -f "$lyrics" && -f "$tags" && "$seed" =~ ^[0-9]+$ && ! -e "$output" ]] || exit 2
 : "${host:?Set SSH host}"
 ext="${input##*.}"; [[ "$ext" =~ ^(wav|mp3|flac|m4a|ogg)$ ]] || exit 2
 job="$(date -u +%Y%m%dT%H%M%S)-$RANDOM"; dir="/workspace/music1/$job"
 remote "umask 077; mkdir -p '$dir'"
 scp "${scpargs[@]}" "$input" "$host:$dir/reference.$ext"
 scp "${scpargs[@]}" "$lyrics" "$host:$dir/lyrics.txt"
 scp "${scpargs[@]}" "$tags" "$host:$dir/tags.txt"
 # Restrict filename extension before building remote command.
 ext="${input##*.}"; [[ "$ext" =~ ^(wav|mp3|flac|m4a|ogg)$ ]] || exit 2
 remote "cd /workspace/MuLaCover && env -u LD_LIBRARY_PATH CUDA_VISIBLE_DEVICES=0 .venv/bin/mulacover --model_path ckpt --ref_audio '$dir/reference.$ext' --lyrics '$dir/lyrics.txt' --tags '$dir/tags.txt' --symbolic_save_dir '$dir/transcribed' --save_path '$dir/cover.wav' --device cuda:0 --seed $seed"
 mkdir -p "$(dirname "$output")"
 scp "${scpargs[@]}" "$host:$dir/cover.wav" "$output"
 echo "Saved $output; remote job $job";;
 pull) mkdir -p outputs; : "${host:?Set SSH host}"; scp "${scpargs[@]}" -r "$host:/workspace/music1" outputs/;;
 *) echo "Commands: start stop status bootstrap ui tunnel cover pull"; exit 2;;
esac

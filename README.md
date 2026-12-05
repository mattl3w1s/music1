# music1

Local-first AI music workshop. Pi is the producer agent; ACE-Step and MuLaCover are separate inference engines. This is an initial integration, not yet validated on live GPU hardware.

## Quick start

```sh
git clone https://github.com/mattl3w1s/music1.git
cd music1
cp .env.example .env
mise trust
mise install
mise setup
mkdir -p inputs outputs
mise pi
```

Use Pi's /login to select a supported provider. Do not send recordings or lyrics to the LLM unless you explicitly intend to share them. Pi can invoke local mise commands.

## Local ACE-Step on Apple Silicon

`mise local` launches the upstream MLX web UI. Open http://localhost:7860. Check your unified memory first: 16 GB is a cautious starting point for smaller models; 24–32 GB or more is preferable for XL, but exact performance depends on settings. Select cover mode, source audio, model, and prompt in the UI. Download results to outputs/. First launch may download large checkpoints.

## RunPod

Initial deployment intentionally uses existing pods rather than silently renting GPUs. In the RunPod console create an SSH-enabled NVIDIA pod with a recent PyTorch image, direct TCP SSH, your public SSH key, and at least 100 GB persistent storage mounted at /workspace. Start with a 24 GB GPU for ACE-Step; try 48 GB for MuLaCover (driver must support CUDA 13.0 for the provided install). Use one pod per project or configure both entries to the same pod if running sequentially. Set the pod IDs and direct SSH endpoints in .env from the Connect tab. Configure RUNPOD_API_KEY locally. Never commit credentials.

```sh
mise start ace       # resume an existing pod, billed compute
mise status ace
mise bootstrap ace   # after SSH becomes available
mise ui ace          # foreground, separate terminal
mise tunnel ace      # separate terminal; open localhost:7860
mise stop ace        # only after downloading your results
```

Use the native Gradio interface to submit source audio and download generated audio locally. Do not expose the UI publicly. If a restart changes the SSH mapping, update .env. Stopped pods may incur storage charges; restart can fail if the GPU was reassigned. Network volumes can retain weights across replacement pods. This version does not create or terminate pods, or automatically discover SSH endpoints.

## MuLaCover

```sh
mise start mula
mise bootstrap mula
mise cover mula inputs/song.mp3 inputs/lyrics.txt inputs/tags.txt outputs/cover.wav 42
mise stop mula
```

Use UTF-8 lyrics with [Verse], [Chorus], etc. on their own lines. Example tags:
`topic:[Nostalgia]; genre:[jazz rock]; instrument:[Piano,bass,drums,guitar]; mood:[warm]`

MuLaCover saves generated audio and transcribed symbolic MIDI on the pod; `mise pull mula` retrieves the job folders. The cover task copies the WAV back immediately. Use only authorized source material; MuLaCover weights and outputs are noncommercial. No native macOS MuLaCover backend is provided upstream.

## Sources and limitations

- https://github.com/ACE-Step/ACE-Step-1.5 — MLX and CUDA, native Gradio UI.
- https://github.com/HeartMuLa/MuLaCover — audio/MIDI-conditioned cover generation.
- https://github.com/badlogic/pi-mono — local agent harness.
- https://docs.runpod.io/ — pod setup and billing.

Bootstrap scripts follow upstream main and can change as dependencies evolve. Pin verified commits and package versions after the first successful end-to-end test. Neither model has been executed in this integration yet. Never leave a GPU running unattended; stop explicitly after saving output. The repo is public: keep all personal audio and lyrics in ignored inputs/ and outputs/ directories.

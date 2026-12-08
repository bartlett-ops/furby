---
name: furby-say
description: Use when asked to speak, say, read aloud, or voice some text out loud (with the furby voice or any S2-Pro voice), to save spoken audio to a file, or to start, check, switch models on, or troubleshoot the local Fish Audio S2-Pro TTS server in this repo.
---

# furby-say

Text to speech through the local Fish Audio S2-Pro server (s2.cpp, CUDA), streamed to the speakers.
All commands run from the repo root.

## 1. Make sure the server is up
```bash
curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:3030/   # 404 = up (only POST /generate exists), 000 = down
```
If it's down: `docker compose up -d`, then wait for the model to load (about 10–30 s). Poll
`docker compose logs s2 | tail` until it prints `Server starting on http://0.0.0.0:3030`.

Then check that the audio codec landed on the GPU:
```bash
docker compose logs s2 | grep "selected codec"      # must say CUDA0
```
If it says CPU, the GPU was busy at startup. Speech will be 6–20× slower. Stop other GPU users
and run `docker compose restart s2`.

## 2. Speak
```bash
VOICE=furby ./say "Text to speak."
echo "Text from a pipe." | VOICE=furby ./say
VOICE=furby ./say --save output/clip.wav "Speak it and keep a copy."   # .mp3/.flac work too
```
- Omit `VOICE` for the model's default voice. `VOICE=<name>` needs `voices/<name>/reference.wav`
  plus its transcript in `voices/<name>/reference.txt`.
- An intro hum (`intro/hmm-furby.wav`, played at half speed) masks the ~1 s generation delay.
  Turn it off with `INTRO=`, or change its speed with `INTRO_SPEED`.
- Tuning: `BUFFER_MS` (default 1000) is the audio queued before playback starts. `MAX_CHARS`
  (default 60) is the longest text segment. Lower values start sooner but may stutter.
- `say` blocks until playback ends, so run it in the background if the user should not wait.
- Write output files under `output/`, which is gitignored.

## 3. Switch model
```bash
MODEL=q8_0 docker compose up -d     # q4_k_m (default) | q6_k | q8_0 | f16
```
On this machine (RTX 30-series, old CPU), only q4_k_m is faster than real time. The others stutter.

## Troubleshooting
| Symptom | Cause / fix |
|---|---|
| `say` hangs, no audio | Codec fell back to CPU (see step 1), or the server is still loading |
| Long silence before speech | First sentence is long; split text into shorter sentences |
| `connection refused` | Server not running: `docker compose up -d` |
| Choppy audio | A model other than q4_k_m, or something else is using the GPU |
| Changed `src/` or `patches/` | `docker compose build && docker compose up -d` |

The S2-Pro weights are under the Fish Audio Research License: non-commercial use only.

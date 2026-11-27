# Desanta-VI: results on a 16 GB PC

Self-reported and self-measured, on one PC. Frame times are the medians of the
layer's own frame line (`VICTORY_LOG=info`) over world frames (more than 1000
draws a frame), from the diagnostics build `Play-Profile.cmd` runs. No external
overlay was used.

## The PC

- Intel Core i7-10700 (8 cores, 16 threads), Lenovo Legion T5 28IMB05
- **16 GB DDR4-2933** (2 x 8 GB, dual channel), page file 32-48 GB on an NVMe SSD
- NVIDIA GeForce RTX 3060 12 GB, no Resizable BAR (256 MiB BAR)
- Windows 11 Home
- The title's Xbox Series build, **Series S profile**, in-game 1080p lowest, ray tracing off

## Where it stands (2026-11-27)

| | |
|---|---|
| Normal gameplay in the prologue | **about 10 fps** (median 98 ms a frame, best tenth 79 ms) |
| Loading new areas | drops to 2-4 fps for some seconds |
| Story | the prologue only: past the first cutscenes and the first gun scene |
| Longest run without a crash | about 20 minutes (before the shared-memory guard below; with it, runs ended by choice) |
| Picture | ray-traced light replaced by the fork's ambient estimate: shadowed areas are dark; 720p display mode is softer |

Before any of this, the same PC ran the unmodified cool_fox launcher at
about 5 fps, with a black screen at first and a crash when the gun was drawn.

## What was changed, and what each step measured

Each row is one change, measured on the same PC against the row above it.

| Change | Median frame | Other effect |
|---|---|---|
| unmodified codec-d/cool_fox `f4b48ad` (the base) with its launcher | ~200 ms (5 fps) | crash at the first gun scene |
| shaders and recorded pipelines built ahead (`Play-WithShaders.cmd`), pipeline wait 24 ms, 1 GB card buffers | ~193 ms | no black screen at the start |
| texture staging capped at 24 ms a frame | 169-193 ms | |
| held levels instead of levels on demand | 155 -> 137 ms | card memory 10.6 -> 8.1 GB |
| 1 MiB window grid (`VICTORY_WINDOW_KB=1024`) | 137 -> 129 ms | windows 4.5 -> 2.3 GB, shared memory 7.4 -> 5.1 GB |
| window tails (`VICTORY_WINDOW_TAILS=1`) | | got past the cutscene that crashed (shared memory over budget) |
| 720p display mode, 256 MB windows on the card | unchanged | card memory 8.8 -> 7.7 GB, peak shared 6.5 -> 5.7 GB |
| windows in place (`VICTORY_INPLACE=1`) | 134 -> 119 ms | |
| RAM moved from one channel to two (hardware, not code) | 116 -> 98 ms | copies 38 -> 23 ms, copy-back 40 -> 28 ms |

Fixes in the code (each with its own commit):

- texture upload pieces outside a texture's levels or size are left out (the
  crash in the driver's `CopyTextureRegion` when the gun is drawn);
- a depth-twin `CopyResource` between textures of different shape is left out
  (a crash two minutes in);
- the budget of PC memory shared with the card (half the RAM: 7.4 GB here) is
  counted as headroom, so staging buffers and windows are let go sooner;
- with less than 384 MB of that budget left, no new windows of title memory are
  made (`VICTORY_SHARED_RESERVE_MB`), instead of the driver failing to close a
  command list 20 minutes in.

## Tried here and left out

- `VICTORY_INPLACE=2`: no title buffer qualified (they are all view memory).
- The heap-records switches of trustno1-coder/VIctory-NVIDIA (`HEAP_SYNC_FIRST`,
  `SYNC_IN_PLACE`, `SPANS_QUICK`, `SYNC_FINE`, `HEAP_SYNC_AT_SUBMIT`), ported:
  the heaps' wait went 9 -> 2 ms but frames went to 130-170 ms on 8 cores.
- `VICTORY_WIDE_THREADS=8`, `CARD_BUFFERS_MB=512` (black faces), 256 KiB windows: slower or no gain.

## What is known to be wrong

- Only one PC, a handful of runs of 4-20 minutes each; nothing after the prologue was played.
- The frame rate is the CPU's copying of title memory, not the card: the card is idle most of the frame.
- 16 GB is below what the title wants: the process holds 19-26 GB, and Windows pages the rest.
- No ray-traced light; dark shadowed areas; some pop-in.

## How to run it

1. Build: `cargo build --release --locked -p victory`.
2. Put your own paths in `local-settings.cmd` beside the launcher (not committed):
   `set "VICTORY_GAME_DIR=X:\path\to\your\own\dump"`.
3. Start `Play-WithShaders.cmd`. The first start translates every shader (several minutes).

This repository contains no game files. You need your own legally obtained copy.

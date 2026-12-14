# shinen

A machine-tuned, self-hosted runtime archive of [larpcity/larp](https://github.com/larpcity/larp)
(the AMD build), configured for exactly one machine:

- CPU: Intel Core i5-12600KF (16 logical processors)
- GPU: AMD Radeon RX 6750 GRE 10 GB (RDNA2)
- RAM: 32 GB + large page file
- OS: Windows 10 (build 19045), AMD driver 32.0.21045

This is a personal backup, not a fork. It does not target any other GPU or CPU,
and nothing here is tuned for anything but the machine above. If that is also
your machine, it works out of the box; otherwise expect to re-tune everything.

## What is in the archive

```
shinen.cmd              launcher (Series S profile) - the only entry point
shinen-start.vbs        runs shinen.cmd with no console window
deploy-shinen.bat       one-click deploy: checks files, asks for the game folder
                        once, creates the desktop shortcut
configure-title.ps1     the game-folder prompt behind the deploy (relative paths)
bin\larp.exe            the tuned runtime (see "Build" below)
bin\larp.exe.bak-*      rollback anchors (see "Rollback" below)
bin\fsr\                AMD FidelityFX runtime (open source)
bin\xess\               Intel XeSS runtime (open source)
bin\launch.ps1          option parser, env mapping, fail-closed key checks
options.ini             the whole machine-tuned config, commented inline
controls.ini            gamepad profile
patches\                local source patches (part of the build)
```

Not included, on purpose:

- the game itself, and `game-dir.txt` - the deploy asks for your game folder
  once and stores the path in `game-dir.txt`, which stays local and is never
  uploaded.
- `dlss\` - NVIDIA proprietary DLLs, not redistributed here. The shipped config
  uses FSR and never loads them; only needed if you switch to DLSS yourself.
- `data\` - savegames stay out of the archive.
- `cache\` - the pipeline cache is rebuilt automatically on first launch.

## Deploy (no configuration needed)

1. Put this folder anywhere (all paths are relative; drive letter does not matter).
2. Double-click `deploy-shinen.bat`. It checks the files, asks once for the
   folder that holds the game exe (drag the folder into the window or paste the
   path; it is saved locally as `game-dir.txt`), and creates the desktop
   shortcut `shinen.lnk` (hidden console, same launch chain as upstream).
3. Start the game from the desktop shortcut.

The first launch compiles its pipeline cache (background; the config hides the
progress panel). Later launches are warm.

Note: `bin\launch.ps1` also refuses to start a second instance while the game
or the layer is already running.

## Machine-tuned configuration (summary)

All of it lives in `options.ini` with inline comments explaining every decision;
the short version:

| key | value | why |
|---|---|---|
| stream_budget | 3500 | 10 GB card; below 2000 crashes, higher wastes VRAM headroom |
| pipeline_wait | 8 | budgeted pipeline wait (ms) |
| pipeline_wait_drops | 1 | one budgeted wait drop per distinct frame |
| compile_threads | 16 | full logical core count |
| frame_generation | 2x | frame generation on (FG 2x) |
| upscaler / upscaler_mode | fsr / quality | FSR 4.1.2 (SDK default), quality scale |
| pipeline_progress | off | hide the pipeline progress panel (local patch) |
| hitch_ms / hitch_stacks_ms / hitch_stacks_from | 45 / 150 / 15 | built-in frame-hitch recorder and thread-stack dumps (local patch) |
| keep_world_load | off | tested on a 10 GB card: squeezes texture streaming; keep off |
| fsr_version | off | tested: forcing 3.1 looks worse than the SDK default 4.1.2 |

Do not turn the last two on unless your card has more VRAM than this one.

## Build

`bin\larp.exe` is built from upstream [larpcity/larp](https://github.com/larpcity/larp)
(GPL-3.0), plus the local patches in `patches\` and the runtime additions on the
`source` branch of this repository (the exact tree the shipped exe was built
from, provided to comply with the GPL). Build recipe: apply the patch onto the
source branch, then `cargo build --release -p larp` (a pinned Rust toolchain on
a separate drive; any Rust ≥ the branch's toolchain works).

## Rollback anchors

`bin\larp.exe.bak-*` are earlier shipped runtimes, kept by sha256:

| file | sha256 (first 16) |
|---|---|
| larp.exe (current) | `b40c84f3f7e1a722` |
| larp.exe.bak-1214-pre-hitch | `f25cb99edebb5d30` |
| larp.exe.bak-1214-pre-hideprogress / -1211-pre-backport | `d98627b8ca72016b` |
| larp.exe.bak-1211-3pr | `f702791771ddf9e6` |
| larp.exe.bak-1210-pre-backport | `aa9b34fa46e4cf2a` |

Restore by copying the backup over `bin\larp.exe`.

## Credits

- [larpcity/larp](https://github.com/larpcity/larp) - the runtime itself (GPL-3.0).
- The hitch recorder in `bin\larp.exe` follows the approach of LARPSLOP 0.5.0
  (wizard369op) via ZonX, reimplemented for this tree.
- AMD FidelityFX / Intel XeSS runtimes by their respective vendors.

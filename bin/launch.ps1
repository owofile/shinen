# Starts the game with the program in this folder, in its window, and waits for it to end.
# Started by series-x.cmd (the game sees an Xbox Series X) and series-s.cmd (Series S).
# This is the shinen (amd-test) launch script: it sets the environment variables the
# amd-test build reads (LARP_CACHE_DIR / LARP_DATA_DIR / LARP_DLSS_PATH / LARP_FSR_PATH
# and the tuning ones), then runs `larp.exe run <title> --execute`.
param([switch]$Intro, [switch]$SeriesS, [string]$RecordPriority = 'off', [string]$FrameGen = 'ini')
$ErrorActionPreference = 'Stop'

# Guard: refuse to start a second instance (double-launch protection).
# Every entry (series-s.cmd / series-x.cmd / the desktop shortcut) comes through here,
# so detecting larp (the layer) or game_scarlett_master (the title) stops a re-click
# before it can spawn a competing instance that fights over cache / save / GPU.
$already = @(Get-Process -Name 'larp', 'game_scarlett_master' -ErrorAction SilentlyContinue)
if ($already.Count -gt 0) {
    $ids = ($already.Id -join ', ')
    $wsh = New-Object -ComObject WScript.Shell
    $wsh.Popup("The game is already running (pid $ids).`r`nClose it first - refusing to start a second instance.", 8, 'shinen-amd: already running', 64) | Out-Null
    exit 1
}
$bin = $PSScriptRoot
$here = Split-Path -Parent $bin

$gameFile = Join-Path $here 'game-dir.txt'
if (-not (Test-Path $gameFile)) { throw 'no game-dir.txt: run configure.cmd first' }
$gameDir = (Get-Content $gameFile -TotalCount 1).Trim()
$title = Join-Path $gameDir 'game_scarlett_master.exe'
if (-not (Test-Path $title)) { throw "no game at ${title}: run configure.cmd again" }

# options.ini: `key = value` lines, `;` starts a comment. A key left out keeps the default.
# This is our fork's tuning surface for the amd-test build (the keys map to LARP_* env vars).
$ini = Join-Path $here 'options.ini'
$opt = @{ frame_rate = '60'; stream_budget = 'default'; wave_lanes = 'default';
          pipeline_wait = 'full'; cores = 'fast'; memory_orphans = 'off'; resolution = 'default';
          dred = 'off'; gbv = 'off'; frame_generation = 'default'; upscaler = 'default';
          upscaler_mode = 'default'; controls = 'auto'; compile_threads = 'default'; frame_generator = 'default';
          heap_spares = 'default'; card_times = 'default'; defer_lists = 'default';
          feed_direct = 'off'; skip_copy_wait = 'off'; pipeline_wait_drops = 'default';
          pipeline_progress = 'off'; hitch_ms = '45'; hitch_stacks_ms = '150'; hitch_stacks_from = '15';
          keep_world_load = 'off'; fsr_version = 'off' }
if (Test-Path $ini) {
    foreach ($line in Get-Content $ini) {
        $t = ($line -replace '[;#].*$', '').Trim()
        if (-not $t) { continue }
        $k, $v = $t -split '=', 2 | ForEach-Object { $_.Trim().ToLowerInvariant() }
        if ($null -eq $v -or -not $opt.ContainsKey($k)) { throw "${ini}: not an option: $line" }
        $opt[$k] = $v
    }
}
if ($opt['frame_rate'] -notin '30', '40', '60') { throw "${ini}: frame_rate is 30, 40 or 60, not $($opt['frame_rate'])" }
if ($opt['stream_budget'] -notmatch '^(default|[1-9][0-9]{0,6})$') { throw "${ini}: stream_budget is default or a number of MB (as 2000), not $($opt['stream_budget'])" }
if ($opt['wave_lanes'] -notin 'default', '32', '64') { throw "${ini}: wave_lanes is default, 32 or 64, not $($opt['wave_lanes'])" }
if ($opt['pipeline_wait'] -notmatch '^(full|[1-9][0-9]?)$') { throw "${ini}: pipeline_wait is full or a number of milliseconds (as 8), not $($opt['pipeline_wait'])" }
if ($opt['pipeline_wait_drops'] -notmatch '^(default|[1-9][0-9]?)$') { throw "${ini}: pipeline_wait_drops is default or 1-99, not $($opt['pipeline_wait_drops'])" }
if ($opt['cores'] -notin 'fast', 'free', 'title') { throw "${ini}: cores is fast, free or title, not $($opt['cores'])" }
if ($opt['memory_orphans'] -notin 'on', 'off') { throw "${ini}: memory_orphans is on or off, not $($opt['memory_orphans'])" }
if ($opt['compile_threads'] -notmatch '^(default|max|low|medium|high|[1-9]|[12][0-9]|3[0-2])$') { throw "${ini}: compile_threads is default, max or a number of threads from 1 to 32, not $($opt['compile_threads'])" }
if ($opt['resolution'] -ne 'default' -and $opt['resolution'] -notmatch '^[0-9]{3,4}x[0-9]{3,4}$') { throw "${ini}: resolution is default or WxH (as 1920x1080), not $($opt['resolution'])" }
if ($opt['dred'] -notin 'on', 'off') { throw "${ini}: dred is on or off, not $($opt['dred'])" }
if ($opt['gbv'] -notin 'on', 'off') { throw "${ini}: gbv is on or off, not $($opt['gbv'])" }
if ($opt['frame_generation'] -notin 'default', 'off', '2x', '3x', '4x', '5x', '6x') { throw "${ini}: frame_generation is default, off, 2x, 3x, 4x, 5x or 6x, not $($opt['frame_generation'])" }
if ($opt['frame_generator'] -notin 'default', 'dlss', 'fsr', 'mvfg', 'ditto') { throw "${ini}: frame_generator is default, dlss, fsr, mvfg or ditto, not $($opt['frame_generator'])" }
if ($opt['upscaler'] -notin 'default', 'off', 'dlss', 'fsr', 'dittosr') { throw "${ini}: upscaler is default, off, dlss, fsr or dittosr, not $($opt['upscaler'])" }
if ($opt['upscaler_mode'] -notin 'default', 'native', 'ultra quality', 'quality', 'balanced', 'performance', 'ultra performance') { throw "${ini}: upscaler_mode is default, native, ultra quality, quality, balanced, performance or ultra performance, not $($opt['upscaler_mode'])" }
if ($opt['controls'] -notin 'auto', 'mnk', 'pad') { throw "${ini}: controls is auto, mnk or pad, not $($opt['controls'])" }
if ($opt['heap_spares'] -notmatch '^(default|[1-9]|1[0-6])$') { throw "${ini}: heap_spares is default or a number from 1 to 16, not $($opt['heap_spares'])" }
if ($opt['card_times'] -notin 'default', 'on', 'off') { throw "${ini}: card_times is default, on or off, not $($opt['card_times'])" }
if ($opt['defer_lists'] -notin 'default', '0', '1', 'auto') { throw "${ini}: defer_lists is default, 0, 1 or auto, not $($opt['defer_lists'])" }
if ($opt['feed_direct'] -notin 'on', 'off') { throw "${ini}: feed_direct is on or off, not $($opt['feed_direct'])" }
if ($opt['skip_copy_wait'] -notin 'on', 'off') { throw "${ini}: skip_copy_wait is on or off, not $($opt['skip_copy_wait'])" }
if ($opt['pipeline_progress'] -notin 'on', 'off') { throw "${ini}: pipeline_progress is on or off, not $($opt['pipeline_progress'])" }
foreach ($k in 'hitch_ms', 'hitch_stacks_ms', 'hitch_stacks_from') {
    if ($opt[$k] -ne 'off' -and $opt[$k] -notmatch '^\d+$') { throw "${ini}: $k is off or a number, not $($opt[$k])" }
}
if ($opt['keep_world_load'] -notin 'on', 'off') { throw "${ini}: keep_world_load is on or off, not $($opt['keep_world_load'])" }
if ($opt['fsr_version'] -ne 'off' -and $opt['fsr_version'] -notmatch '^[0-9]+(\.[0-9]+)?$') { throw "${ini}: fsr_version is off or a version number (as 3.1), not $($opt['fsr_version'])" }

# Only these switches: nothing taken over from the shell this is started in.
Get-ChildItem env:LARP_* | ForEach-Object { Remove-Item "env:$($_.Name)" }
$env:LARP_CACHE_DIR = Join-Path $here 'cache'
$env:LARP_DATA_DIR = Join-Path $here 'data'
$env:LARP_FRAME_RATE = $opt['frame_rate']
$env:LARP_DLSS_PATH = Join-Path $bin 'dlss'
$env:LARP_FSR_PATH = Join-Path $bin 'fsr'
# Frame generation pacing switches, pinned explicitly (both default to on in the docs). They are set
# here, after the LARP_* wipe above, so series-s cannot clear them. Neither is part of the shader
# cache key, so this costs no rebuild - see TUNING.md sections 4 and 9.
$env:LARP_FG_PACE_MADE = '1'
$env:LARP_FG_HUDLESS = '1'
# #1959 (async strict-FIFO queue submission worker) is NOT in this build: the
# v1.3.0 migration dropped it (v1.3.0 reworks submission/retirement to
# SUBMIT_WINDOW and ships #3986 submit work instead). No LARP_ASYNC_SUBMIT /
# LARP_EARLY_COPY_FLUSH flags exist here.
# #3751 (upstream): raise the title's recording threads to THREAD_PRIORITY_HIGHEST.
# Opt-in, unlike the other perf flags - unset leaves the title's threads as it made
# them. '1' raises them for the run; 'ab' flips the setting at every frame-rate
# line of the log for an A/B in one run (list.rs recording_priority, whose own
# note measures 2.3 ms less a frame on an RTX 3080). Set it here, after the
# LARP_* wipe above, because a shell variable can never reach the game.
if ($RecordPriority -ne 'off') {
    $env:LARP_OPT_RECORD_PRIORITY = $RecordPriority
    Write-Host "record priority = $RecordPriority (#3751)"
}
if ($opt['wave_lanes'] -ne 'default') { $env:LARP_HOST_WAVE = $opt['wave_lanes'] }
if ($opt['compile_threads'] -ne 'default') { $env:LARP_PRELOAD_THREADS = $opt['compile_threads'] }
if ($opt['pipeline_wait'] -ne 'full') { $env:LARP_PIPELINE_WAIT_MS = $opt['pipeline_wait'] }
# #4597 backport: how many budgeted timeouts before a draw waits in full.
# The wipe above removes any shell-set value, so it must be mapped here.
if ($opt['pipeline_wait_drops'] -ne 'default') { $env:LARP_PIPELINE_WAIT_DROPS = $opt['pipeline_wait_drops'] }
if ($opt['cores'] -ne 'fast') { $env:LARP_CORES = $opt['cores'] }
if ($opt['memory_orphans'] -eq 'on') { $env:LARP_MEMORY_ORPHANS = '1' }
if ($opt['resolution'] -ne 'default') { $env:LARP_RESOLUTION = $opt['resolution'] }
if ($opt['dred'] -eq 'on') { $env:LARP_D3D12_DRED = '1' }
if ($opt['gbv'] -eq 'on') { $env:LARP_D3D12_DEBUG = '1'; $env:LARP_D3D12_GBV = '1' }
if ($opt['frame_generation'] -ne 'default') { $env:LARP_FRAME_GENERATION = $opt['frame_generation'] }
# Ceiling diagnostic: -FrameGen off turns frame generation off for this run, to
# measure the native rate with no FG queue in the way. The FG present wait has
# been the single biggest CPU cost (about 29.9 ms a frame of a 38.6 ms frame), so
# whether there is any headroom left for submission or draw work depends on what
# the native rate is with FG out of the picture. 'ini' keeps options.ini.
if ($FrameGen -ne 'ini') {
    $env:LARP_FRAME_GENERATION = $FrameGen
    Write-Host "frame generation forced = $FrameGen (ceiling diagnostic)"
}
if ($opt['frame_generator'] -ne 'default') { $env:LARP_FRAME_GENERATOR = $opt['frame_generator'] }
if ($opt['upscaler'] -ne 'default') { $env:LARP_UPSCALER = $opt['upscaler'] }
if ($opt['upscaler_mode'] -ne 'default') {
    # larp reads LARP_UPSCALER_SCALE as a number (0.33..=1.0), not a mode word:
    # turn the options.ini mode into the scale it means. FSR's quality is 2/3.
    $scale = @{ 'native' = '1.0'; 'ultra quality' = '0.77'; 'quality' = '0.667';
                'balanced' = '0.58'; 'performance' = '0.5'; 'ultra performance' = '0.333' }
    $env:LARP_UPSCALER_SCALE = $scale[$opt['upscaler_mode']]
}
if ($opt['controls'] -ne 'auto') { $env:LARP_CONTROLS = $opt['controls'] }
if ($opt['heap_spares'] -ne 'default') { $env:LARP_HEAP_SPARES = $opt['heap_spares'] }
if ($opt['card_times'] -eq 'on') { $env:LARP_CARD_TIMES = '1' }
if ($opt['defer_lists'] -ne 'default') { $env:LARP_DEFER_LISTS = $opt['defer_lists'] }
if ($opt['feed_direct'] -eq 'on') { $env:LARP_FEED_DIRECT = '1' }
if ($opt['skip_copy_wait'] -eq 'on') { $env:LARP_OPT_SKIP_COPY_WAIT = '1' }
# The pipelines' progress panel ("loading cached pipelines N / M" across the
# top): 'off' (the default) starts every run with it hidden, but the title
# still waits at its menu and the pipelines are still made behind it. 'on'
# keeps larp's own behaviour (the panel shows while pipelines are made).
if ($opt['pipeline_progress'] -eq 'off') { $env:LARP_PIPELINE_PROGRESS = '0' }
# The hitch line (ported from ZonX/LARPSLOP): any frame at or over these
# milliseconds is logged with what the layer did in it; a frame running
# longer than hitch_stacks_ms prints every thread's stack. Both observe
# only (manifest RUNTIME_ONLY); 'off' disables either.
if ($opt['hitch_ms'] -ne 'off') { $env:LARP_HITCH_MS = $opt['hitch_ms'] }
if ($opt['hitch_stacks_ms'] -ne 'off') { $env:LARP_HITCH_STACKS_MS = $opt['hitch_stacks_ms'] }
if ($opt['hitch_stacks_from'] -ne 'off') { $env:LARP_HITCH_STACKS_FROM = $opt['hitch_stacks_from'] }
if ($opt['keep_world_load'] -eq 'on') { $env:LARP_KEEP_WORLD_LOAD = '1' }
if ($opt['fsr_version'] -ne 'off') { $env:LARP_FSR_VERSION = $opt['fsr_version'] }
$logs = Join-Path $here 'logs'
New-Item -ItemType Directory -Force $env:LARP_CACHE_DIR, $env:LARP_DATA_DIR, $logs | Out-Null
$log = Join-Path $logs 'play.log'

Set-Location $here
$args_ = @('run', "`"$title`"", '--execute')
if ($SeriesS) { $args_ += @('--console', 'series-s') }
if ($opt['stream_budget'] -ne 'default') { $args_ += @('--stream-budget', $opt['stream_budget']) }
$args_ += '--'
if (-not $Intro) { $args_ += '-skipToIIS' }
Write-Host "game: $title, as an Xbox Series $(if ($SeriesS) { 'S' } else { 'X' })"
Write-Host "options: frame_rate=$($opt['frame_rate']) stream_budget=$($opt['stream_budget']) wave_lanes=$($opt['wave_lanes']) compile_threads=$($opt['compile_threads']) pipeline_wait=$($opt['pipeline_wait']) cores=$($opt['cores']) memory_orphans=$($opt['memory_orphans']) resolution=$($opt['resolution']) dred=$($opt['dred']) gbv=$($opt['gbv']) frame_generation=$($opt['frame_generation']) upscaler=$($opt['upscaler']) upscaler_mode=$($opt['upscaler_mode']) controls=$($opt['controls']) heap_spares=$($opt['heap_spares']) card_times=$($opt['card_times']) pipeline_progress=$($opt['pipeline_progress']) hitch_ms=$($opt['hitch_ms']) hitch_stacks_ms=$($opt['hitch_stacks_ms']) hitch_stacks_from=$($opt['hitch_stacks_from']) keep_world_load=$($opt['keep_world_load']) fsr_version=$($opt['fsr_version'])"
Write-Host "log:  $log"
$p = Start-Process -FilePath (Join-Path $bin 'larp.exe') -ArgumentList $args_ -NoNewWindow -PassThru `
    -RedirectStandardOutput $log -RedirectStandardError "$log.err"
$null = $p.Handle
$p.WaitForExit()
if (Test-Path "$log.err") { Get-Content "$log.err" | Add-Content $log; Remove-Item -LiteralPath "$log.err" }
Write-Host "exit $($p.ExitCode)"
exit $p.ExitCode

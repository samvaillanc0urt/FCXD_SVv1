# fcxd_job.ps1 -- FCXD_SVv1 background video job (one recorded session).
#
# Started by fcxd_start_encode.m at BelowNormal priority, so it never slows
# down a session that is recording. Jobs run one at a time (named mutex).
# Steps:
#   1. ffmpeg: raw .avi -> <video>_preprocessed.mp4 (same output as
#      preprocess_pma_videos_SVv4.m)
#   2. check the .mp4 has exactly as many frames as the raw .avi
#   3. move the raw .avi to the og_large_vids folder (only after step 2 passes)
#      (SV, November 19, 2026: v1.6.9, the experiment's og_raw_vids folder, archiveDir)
#   4. copy .mp4 + .mat + .txt (+ raw if asked) to the Box folder
#      (SV, November 19, 2026: v1.6.9, + the session's quicktrack\ folder, after the map step)
#   5. (SV, November 19, 2026: v1.6.9) the experiment's activity-map PDF, fcxd_activity_maps.ps1, here and in Box
# Progress goes to the status .json file, which the FCXD_SVv1 app shows.
# Nothing is ever deleted except ffmpeg's own temporary .partial file.
#
# SV, November 12, 2026: I added
# Pause / auto-pause (v1.5.5). ffmpeg is suspended (not stopped) while:
# SV, November 12, 2026: I changed
#   - <controlDir>\pause.flag exists (the app's Pause button, or "Compress right
#     after each session" unticked)                        -> "Paused by you"
# to this:
#   - <controlDir>\pause.flag exists (the app's Pause button)  -> "Paused by you"
#     (v1.5.10: "Compress / Upload ... right after each session" unticked no longer pauses;
#     the job waits as "waiting to compress" / "waiting to upload", see below)
#
#   - other programs use > 70% of the CPU (3-s average)     -> "Auto-paused: PC busy"
#   - the camera is > 100 frames behind (recording.json,
#     written by the app every second while it records)  -> "Auto-paused: camera falling behind"
# It resumes after 10 s with other programs < 50% CPU and the camera < 75 frames behind
# (SV, November 13, 2026: was < 25; on the rig the camera can sit ~50 frames behind for a whole session).
# SV, November 13, 2026: I added
# (v1.6.4, rig bug Fib.PMA_02: 41 frames never written while PMA_01's job read its 50-GB .avi from the same
# disk during the whole session.) Now jobs WAIT FOR THE WHOLE RECORDING: while recording.json is fresh
# and says recording, compressing and uploading are suspended -> "Auto: waits while recording"; they go
# on 10 s after the session ends (recording.json says recording:false, or is older than 5 s).
# The job writes <controlDir>\cpu.json every second for the app's CPU meter.
#

param([Parameter(Mandatory = $true)][string]$JobFile)

$ErrorActionPreference = 'Stop'
$job = Get-Content -Raw -LiteralPath $JobFile | ConvertFrom-Json

function Set-Status([string]$state, [string]$msg, [hashtable]$extra) {
    $o = [ordered]@{
        state   = $state
        message = $msg
        updated = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
        prefix  = $job.prefix
        outPath = $job.outPath
        rawPath = $script:rawNow
    }
    if ($extra) { foreach ($k in $extra.Keys) { $o[$k] = $extra[$k] } }
    $tmp = $job.statusPath + '.tmp'
    ($o | ConvertTo-Json -Compress) | Set-Content -LiteralPath $tmp -Encoding UTF8
    # SV, November 12, 2026: I changed
    # Move-Item -LiteralPath $tmp -Destination $job.statusPath -Force
    # to this:
    # (v1.5.10: the app reads the status file every second; if it has the file open at the moment
    # of the swap, Windows refuses it ("Cannot create a file when that file already exists") and the
    # job died with its row stuck. Seen once in self-test T19. Retry for up to 2 s, then write in place.)
    for ($i = 0; $i -lt 50; $i++) {
        try { Move-Item -LiteralPath $tmp -Destination $job.statusPath -Force -ErrorAction Stop; return }
        catch { Start-Sleep -Milliseconds 40 }
    }
    try { ($o | ConvertTo-Json -Compress) | Set-Content -LiteralPath $job.statusPath -Encoding UTF8 -ErrorAction Stop } catch { }
    try { Remove-Item -LiteralPath $tmp -Force -ErrorAction Stop } catch { }
    #
}

function Format-Arg([string]$a) {
    if ($a -eq '') { return '""' }
    if ($a -notmatch '[\s"]') { return $a }
    $a = $a -replace '(\\*)"', '$1$1\"'
    $a = $a -replace '(\\+)$', '$1$1'
    return '"' + $a + '"'
}

function Invoke-Exe([string]$exe, [string[]]$argList) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $exe
    $psi.Arguments = ($argList | ForEach-Object { Format-Arg $_ }) -join ' '
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $p = [System.Diagnostics.Process]::Start($psi)
    try { $p.PriorityClass = [System.Diagnostics.ProcessPriorityClass]::BelowNormal } catch { }
    $outTask = $p.StandardOutput.ReadToEndAsync()
    $errTask = $p.StandardError.ReadToEndAsync()
    $p.WaitForExit()
    return @{ code = $p.ExitCode; out = $outTask.Result; err = $errTask.Result }
}

function Copy-Verified([string]$src, [string]$destDir) {
    $dest = Join-Path $destDir (Split-Path $src -Leaf)
    Copy-Item -LiteralPath $src -Destination $dest -Force
    $a = (Get-Item -LiteralPath $src).Length
    $b = (Get-Item -LiteralPath $dest).Length
    if ($a -ne $b) { throw "Copy of $(Split-Path $src -Leaf) is incomplete ($b of $a bytes)." }
}

# SV, November 12, 2026: I added  (pause / auto-pause, see the header)
$script:ctlDir = $job.controlDir
if (-not $script:ctlDir) { $script:ctlDir = Join-Path $env:LOCALAPPDATA 'FCXD_SVv1' }
try { New-Item -ItemType Directory -Force -Path $script:ctlDir | Out-Null } catch { }
$script:pauseFlag = Join-Path $script:ctlDir 'pause.flag'
# SV, November 16, 2026: I added
# (v1.6.6, Sam's Video jobs panel pick A1 + R1a: Compress [Run | Hold] and Upload to Box [Run | Hold]. Hold = new videos wait at that step (as before) AND a running one pauses: the app writes hold_compress.flag / hold_upload.flag in the control folder)
$script:holdCompress = Join-Path $script:ctlDir 'hold_compress.flag'
$script:holdUpload = Join-Path $script:ctlDir 'hold_upload.flag'
#
$script:recFile   = Join-Path $script:ctlDir 'recording.json'
$script:cpuFile   = Join-Path $script:ctlDir 'cpu.json'
$script:native = $true
try {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class FcxdNative {
    [DllImport("ntdll.dll")] public static extern int NtSuspendProcess(IntPtr h);
    [DllImport("ntdll.dll")] public static extern int NtResumeProcess(IntPtr h);
    [DllImport("kernel32.dll")] static extern bool GetSystemTimes(out long idle, out long kernel, out long user);
    public static long[] SystemTimes() { long i, k, u; GetSystemTimes(out i, out k, out u); return new long[] { i, k, u }; }
}
'@
} catch { $script:native = $false }
$script:mon = @{ last = $null; ffLast = 0L; hist = (New-Object System.Collections.Generic.List[double]);
                 calm = 0; auto = ''; other = -1; total = -1; backlog = -1; lastMsg = '' }

function Reset-Monitor {
    $script:mon.last = $null; $script:mon.ffLast = 0L; $script:mon.hist.Clear()
}

function Get-OtherCpu($p) {
    # % of the whole PC used by everything except ffmpeg, since the last call (-1 = not known yet)
    if (-not $script:native) { return -1 }
    $t = [FcxdNative]::SystemTimes()
    $ff = 0L
    if ($p) { try { $p.Refresh(); $ff = $p.TotalProcessorTime.Ticks } catch { } }
    $r = -1
    if ($script:mon.last) {
        $dIdle = $t[0] - $script:mon.last[0]
        $dAll  = ($t[1] - $script:mon.last[1]) + ($t[2] - $script:mon.last[2])   # kernel time includes idle
        if ($dAll -gt 0) {
            $busy = 100.0 * ($dAll - $dIdle) / $dAll
            $ffPct = 100.0 * [math]::Max(0, $ff - $script:mon.ffLast) / $dAll
            $script:mon.total = $busy
            $r = [math]::Max(0, $busy - $ffPct)
        }
    }
    $script:mon.last = $t; $script:mon.ffLast = $ff
    return $r
}

function Get-Backlog {
    # camera frames not yet written (-1 = the app is not recording)
    try {
        $f = Get-Item -LiteralPath $script:recFile -ErrorAction Stop
        if (((Get-Date) - $f.LastWriteTime).TotalSeconds -gt 5) { return -1 }
        $o = Get-Content -Raw -LiteralPath $script:recFile | ConvertFrom-Json
        # SV, November 13, 2026: I added  (v1.6.4: the app writes recording:false when a session ends)
        if ($o.recording -eq $false) { return -1 }
        #
        return [int]$o.backlog
    } catch { return -1 }
}

function Get-PauseReason($p) {
    # '' = run; otherwise why the job waits
    $other = Get-OtherCpu $p
    if ($other -ge 0) {
        $script:mon.hist.Add($other)
        while ($script:mon.hist.Count -gt 3) { $script:mon.hist.RemoveAt(0) }
    }
    $avg = -1
    if ($script:mon.hist.Count -gt 0) { $avg = ($script:mon.hist | Measure-Object -Average).Average }
    $backlog = Get-Backlog
    $script:mon.other = $avg; $script:mon.backlog = $backlog
    if (Test-Path -LiteralPath $script:pauseFlag) { $script:mon.auto = ''; $script:mon.calm = 0; return 'Paused by you' }
    # SV, November 16, 2026: I added  (v1.6.6: the Hold switch of the step this job is on)
    if (($script:stage -eq 'compress') -and (Test-Path -LiteralPath $script:holdCompress)) { return 'Compress on Hold' }
    if (($script:stage -eq 'upload') -and (Test-Path -LiteralPath $script:holdUpload)) { return 'Upload on Hold' }
    #
    # SV, November 13, 2026: I added  (v1.6.4: wait for the whole recording, see the header)
    $rec = $backlog -ge 0
    if ($rec -and $script:mon.auto -ne 'rec') { $script:mon.auto = 'rec'; $script:mon.calm = 0 }
    if ($script:mon.auto -eq 'rec') {
        if ((-not $rec) -and ($avg -lt 50)) { $script:mon.calm++ } else { $script:mon.calm = 0 }
        if ($script:mon.calm -ge 10) { $script:mon.auto = ''; $script:mon.calm = 0 }
        if ($script:mon.auto -eq 'rec') {
            if ($rec) { return 'Auto: waits while recording' } else { return 'Auto: session ended, going on in 10 s' }
        }
        return ''
    }
    #
    if ($script:mon.auto) {
        # SV, November 13, 2026: I changed
        # if (($avg -lt 50) -and ($backlog -lt 25)) { $script:mon.calm++ } else { $script:mon.calm = 0 }
        # to this:
        # (v1.6.4, Sam on the rig: "the CPU has been around 30% for the entire session and its still paused".
        # Pop out put the camera 113 frames behind; afterwards it stayed ~50 frames behind (the writer keeping
        # up, ~1 s late), never under 25, so the job never resumed. Resume under 75 for 10 s; pause stays > 100)
        if (($avg -lt 50) -and ($backlog -lt 75)) { $script:mon.calm++ } else { $script:mon.calm = 0 }
        #
        if ($script:mon.calm -ge 10) { $script:mon.auto = ''; $script:mon.calm = 0 }
    } elseif ($avg -gt 70) {
        $script:mon.auto = 'busy'
    } elseif ($backlog -gt 100) {
        $script:mon.auto = 'camera'
    }
    # SV, November 13, 2026: I changed
    # if ($script:mon.auto -eq 'busy')   { return ('Auto-paused: PC busy (CPU {0:N0}%)' -f [math]::Max(0, $avg)) }
    # if ($script:mon.auto -eq 'camera') { return "Auto-paused: camera falling behind ($backlog frames)" }
    # to this:
    # (v1.6.4, Sam: "the message is cutoff" in the Video jobs table; the State column already says paused)
    if ($script:mon.auto -eq 'busy')   { return ('Auto: PC busy, CPU {0:N0}%' -f [math]::Max(0, $avg)) }
    if ($script:mon.auto -eq 'camera') { return "Auto: camera $backlog frames behind" }
    #
    return ''
}

function Write-Cpu([string]$state, [string]$reason) {
    $o = [ordered]@{
        other   = [math]::Round($script:mon.other)
        total   = [math]::Round($script:mon.total)
        backlog = $script:mon.backlog
        state   = $state
        reason  = $reason
        prefix  = $job.prefix
        updated = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    }
    try {
        $tmp = $script:cpuFile + '.' + $PID + '.tmp'
        ($o | ConvertTo-Json -Compress) | Set-Content -LiteralPath $tmp -Encoding UTF8
        Move-Item -LiteralPath $tmp -Destination $script:cpuFile -Force
    } catch { }
}

function Show-Paused([string]$why) {
    if ($why -ne $script:mon.lastMsg) { Set-Status 'paused' $why $null; $script:mon.lastMsg = $why }
    Write-Cpu 'paused' $why
}

function Wait-WhilePaused([string]$resumeState, [string]$resumeMsg) {
    # before a step starts (no ffmpeg running yet)
    Reset-Monitor
    $null = Get-PauseReason $null      # first CPU sample
    Start-Sleep -Seconds 1
    $waited = $false
    while ($true) {
        $why = Get-PauseReason $null
        if (-not $why) { break }
        Show-Paused $why; $waited = $true
        Start-Sleep -Seconds 1
    }
    if ($waited) { Set-Status $resumeState $resumeMsg $null; $script:mon.lastMsg = '' }
}

function Invoke-Encode([string]$exe, [string[]]$argList) {
    # like Invoke-Exe, but checks every second whether ffmpeg should pause
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $exe
    $psi.Arguments = ($argList | ForEach-Object { Format-Arg $_ }) -join ' '
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $p = [System.Diagnostics.Process]::Start($psi)
    try { $p.PriorityClass = [System.Diagnostics.ProcessPriorityClass]::BelowNormal } catch { }
    $outTask = $p.StandardOutput.ReadToEndAsync()
    $errTask = $p.StandardError.ReadToEndAsync()
    Reset-Monitor
    $suspended = $false
    try {
        while (-not $p.WaitForExit(1000)) {
            $why = Get-PauseReason $p
            if ($why -and -not $suspended -and $script:native) {
                [void][FcxdNative]::NtSuspendProcess($p.Handle); $suspended = $true
            } elseif ((-not $why) -and $suspended) {
                [void][FcxdNative]::NtResumeProcess($p.Handle); $suspended = $false
                Set-Status 'compressing' $script:cmsg $null; $script:mon.lastMsg = ''
            }
            if ($suspended) { Show-Paused $why } else { Write-Cpu 'running' '' }
        }
    }
    finally {
        if ($suspended -and -not $p.HasExited) { try { [void][FcxdNative]::NtResumeProcess($p.Handle) } catch { } }
    }
    $p.WaitForExit()
    Write-Cpu 'idle' ''
    return @{ code = $p.ExitCode; out = $outTask.Result; err = $errTask.Result }
}
#

# SV, November 12, 2026: I added  (v1.5.7)
# compress message (says whether the info bar is added) + upload progress
$script:cmsg = $job.compressMsg
if (-not $script:cmsg) { $script:cmsg = 'Compressing video' }      # jobs written before v1.5.7
$script:up = @{ done = 0L; total = 0L; i = 0; n = 0; raw = $false; last = (Get-Date) }

function Show-Upload {
    $what = 'Uploading to Box'
    if ($script:up.raw) { $what = 'Uploading to Box (raw .avi, large)' }
    $msg = '{0}: {1} of {2} files ({3:N0} / {4:N0} MB)' -f $what, $script:up.i, $script:up.n,
        ($script:up.done / 1MB), ($script:up.total / 1MB)
    Set-Status 'uploading' $msg @{ copiedBytes = $script:up.done; totalBytes = $script:up.total }
}

# SV, November 13, 2026: I added
# (v1.6.2: Upload now and Pause work during a session. The upload waits while Pause is on or while the
# camera is > 100 frames behind (recording.json), like compressing: the recording comes first)
function Wait-UploadOk {
    $shown = $false
    while ($true) {
        $why = ''
        if (Test-Path -LiteralPath $script:pauseFlag) { $why = 'Paused by you' }
        # SV, November 16, 2026: I added  (v1.6.6: Upload to Box on Hold pauses a running upload)
        elseif (Test-Path -LiteralPath $script:holdUpload) { $why = 'Upload on Hold' }
        #
        else {
            $b = Get-Backlog
            # SV, November 13, 2026: I changed
            # if ($b -gt 100) { $why = "Auto-paused: camera falling behind ($b frames)" }
            # to this:  (v1.6.4: shorter, fits the Video jobs table)
            if ($b -gt 100) { $why = "Auto: camera $b frames behind" }
            #
            # SV, November 13, 2026: I added  (v1.6.4: no upload while a session records, see the header)
            elseif ($b -ge 0) { $why = 'Auto: waits while recording' }
            #
        }
        if (-not $why) { break }
        if (-not $shown) { Set-Status 'paused' $why $null; Write-Cpu 'paused' $why; $shown = $true }
        Start-Sleep -Milliseconds 500
    }
    if ($shown) { Show-Upload }
}
#

function Copy-Progress([string]$src, [string]$destDir) {
    # like Copy-Verified, but in 4-MB pieces so the app can show the %
    $dest = Join-Path $destDir (Split-Path $src -Leaf)
    $in = [System.IO.File]::OpenRead($src)
    try {
        $out = [System.IO.File]::Create($dest)
        try {
            $buf = New-Object byte[] (4MB)
            while (($n = $in.Read($buf, 0, $buf.Length)) -gt 0) {
                $out.Write($buf, 0, $n)
                $script:up.done += $n
                # SV, November 13, 2026: I changed
                # if (((Get-Date) - $script:up.last).TotalSeconds -ge 1) { Show-Upload; $script:up.last = Get-Date }
                # to this:
                if (((Get-Date) - $script:up.last).TotalSeconds -ge 1) { Wait-UploadOk; Show-Upload; $script:up.last = Get-Date }
                #
            }
        } finally { $out.Dispose() }
    } finally { $in.Dispose() }
    try { [System.IO.File]::SetLastWriteTime($dest, (Get-Item -LiteralPath $src).LastWriteTime) } catch { }
    $a = (Get-Item -LiteralPath $src).Length
    $b = (Get-Item -LiteralPath $dest).Length
    if ($a -ne $b) { throw "Copy of $(Split-Path $src -Leaf) is incomplete ($b of $a bytes)." }
    Show-Upload; $script:up.last = Get-Date
}
#

$script:rawNow = $job.rawPath
$script:pdfNote = ''   # SV, November 19, 2026: I added (v1.6.9, the activity-map PDF's note for the done message)
$mutex = New-Object System.Threading.Mutex($false, 'FCXD_SVv1_VideoJobQueue')
$owned = $false
# SV, November 12, 2026: I added
# (v1.5.10, Sam's pick A) "Compress right after each session" / "Upload to Box right after each
# session" unticked: the job waits, without holding the queue, until the app's Compress now /
# Upload now writes <id>_compress.go / <id>_upload.go next to this job's status file.
$goCompress = $job.statusPath -replace '_status\.json$', '_compress.go'
$goUpload   = $job.statusPath -replace '_status\.json$', '_upload.go'
#
# SV, November 16, 2026: I added
# (v1.6.6, Sam: "incorperate more descriptive fail messages so i know exactly whats wrong": which step failed and what still worked, why in plain words (the raw error kept as detail), what to do next)
$script:stage = 'compress'
$script:okParts = @()
function Get-FailMessage([string]$stage, [string]$raw) {
    # SV, November 25, 2026: I changed
    # $names = @{ compress = 'Compressing failed'; check = 'The frame check failed'; archive = 'Moving the raw video failed';
    #             upload = 'The Box upload failed' }
    # to this:  (v1.7.4: + mp4, an upload-only job whose .mp4 is gone)
    $names = @{ compress = 'Compressing failed'; check = 'The frame check failed'; archive = 'Moving the raw video failed';
                upload = 'The Box upload failed'; mp4 = 'Upload again failed' }
    #
    $next = @{ compress = 'The raw video is untouched. Press Retry failed jobs.';
               check = 'The raw video was left where it is. Press Retry failed jobs.';
               archive = 'The .mp4 is fine. Press Retry failed jobs, or move the raw .avi into og_large_vids\<experiment>_og_large_vids\<Day> by hand.';   # SV, November 21, 2026: I changed og_raw_vids (v1.6.9; before og_large_vids) to this (v1.7.3)
               upload = 'The .mp4 is fine on this PC. Check Box Drive (signed in, not paused, room left), then press Retry failed jobs.';   # SV, November 25, 2026: I changed the closing } to ; (v1.7.4, mp4 below)
               mp4 = 'Put the .mp4 back in the session folder (or bring the raw .avi back and use Compress again), then press Retry failed jobs.' }   # SV, November 25, 2026: I added (v1.7.4)
    $why = $raw
    if ($raw -match 'being used by another process') { $why = 'a file is open in another program (or Box Drive is busy with it)' }
    elseif ($raw -match 'denied|UnauthorizedAccess') { $why = 'Windows refused access (a file is open or read-only, or Box Drive is signed out)' }
    elseif ($raw -match 'not enough space|disk is full') { $why = 'the disk is full' }
    elseif ($raw -match 'Could not find a part of the path|Cannot find path|does not exist|network path') {
        $why = 'a folder is not there (is Box Drive running and signed in?)' }
    elseif ($raw -match '^ffmpeg failed') {
        $last = (($raw -split "`r?`n") | Where-Object { $_.Trim() } | Select-Object -Last 1)
        $why = 'ffmpeg could not compress the video (' + $last.Trim() + ')' }
    $n = $names[$stage]; if (-not $n) { $n = 'The video job failed' }
    $x = $next[$stage]; if (-not $x) { $x = 'Press Retry failed jobs.' }
    $done = ''
    if ($script:okParts.Count -gt 0) { $done = ' Done: ' + ($script:okParts -join ', ') + '.' }
    return ($n + ': ' + $why.TrimEnd('.') + '.' + $done + ' ' + $x)
}
#

try {
    # SV, November 12, 2026: I added
    if ($job.waitCompress -and -not (Test-Path -LiteralPath $job.outPath) -and -not (Test-Path -LiteralPath $goCompress)) {
        # SV, November 13, 2026: I changed
        # Set-Status 'waiting to compress' 'Press Compress now (Video jobs)' $null
        # to this:  (v1.6.4: the app's Resume jobs releases waiting videos; Compress now is gone)
        # SV, November 16, 2026: I changed
        # Set-Status 'waiting to compress' 'Press Resume jobs (Video jobs)' $null
        # to this:  (v1.6.6: Resume jobs is gone; the Compress switch lets it go)
        # SV, November 19, 2026: I changed
        # Set-Status 'waiting to compress' 'Compress is on Hold: switch it to Run' $null
        # #
        # #
        # while (-not (Test-Path -LiteralPath $goCompress)) { Start-Sleep -Seconds 1 }
        # to this:
        # (v1.6.9, Sam: after a Stop, "an option to discard what was just created". A stopped run's job waits here
        # (holdMsg) until Keep run (the go file) or Discard this run (<id>_discard.flag: the job ends 'discarded' and
        # touches nothing; the app moves the session to Proposed Trash))
        $hm = 'Compress is on Hold: switch it to Run'
        if ($job.PSObject.Properties['holdMsg'] -and $job.holdMsg) { $hm = [string]$job.holdMsg }
        Set-Status 'waiting to compress' $hm $null
        $discardFlag = $job.statusPath -replace '_status\.json$', '_discard.flag'
        $keepFlag = $job.statusPath -replace '_status\.json$', '_keep.flag'
        $kept = $false
        while (-not (Test-Path -LiteralPath $goCompress)) {
            if (Test-Path -LiteralPath $discardFlag) {
                Set-Status 'discarded' 'Discarded (Stop, then Discard this run): nothing was made' $null
                exit 0
            }
            # Keep run with Compress on Hold: from here it waits like any held video
            if (-not $kept -and (Test-Path -LiteralPath $keepFlag)) {
                Set-Status 'waiting to compress' 'Compress is on Hold: switch it to Run' $null
                $kept = $true
            }
            Start-Sleep -Seconds 1
        }
        #
    }
    #
    Set-Status 'queued' 'Waiting for earlier videos to finish' $null
    try { $owned = $mutex.WaitOne() } catch [System.Threading.AbandonedMutexException] { $owned = $true }

    # SV, November 25, 2026: I added
    # (v1.7.4) an upload-only job ("Upload again" with no raw .avi on this PC, fcxd_start_encode) has nothing to compress
    # from: if its .mp4 has gone since it was queued, it stops here and says so, and never runs ffmpeg without arguments
    $uploadOnly = [bool]($job.PSObject.Properties['uploadOnly'] -and $job.uploadOnly)
    if ($uploadOnly -and -not (Test-Path -LiteralPath $job.outPath)) {
        $script:stage = 'mp4'
        throw "the .mp4 ($(Split-Path $job.outPath -Leaf)) is not there any more, and there is no raw .avi to make it from"
    }
    #
    # 1. Encode (skipped if a finished .mp4 is already there, e.g. a re-run)
    if (-not (Test-Path -LiteralPath $job.outPath)) {
        # SV, November 12, 2026: I changed
        # Set-Status 'encoding' 'Compressing video' $null
        # if (Test-Path -LiteralPath $job.tmpPath) { Remove-Item -LiteralPath $job.tmpPath -Force }
        # $r = Invoke-Exe $job.ffmpeg ([string[]]$job.args)
        # to this:
        # SV, November 12, 2026: I changed
        # Wait-WhilePaused 'encoding' 'Compressing video'
        # Set-Status 'encoding' 'Compressing video' $null
        # to this:
        # (v1.5.7, Sam: states "compressing" / "uploading"; the message says whether the info bar is added)
        Wait-WhilePaused 'compressing' $script:cmsg
        Set-Status 'compressing' $script:cmsg $null
        #
        if (Test-Path -LiteralPath $job.tmpPath) { Remove-Item -LiteralPath $job.tmpPath -Force }
        $r = Invoke-Encode $job.ffmpeg ([string[]]$job.args)
        #
        if ($r.err) { $r.err | Set-Content -LiteralPath $job.logPath -Encoding UTF8 }
        if ($r.code -ne 0) {
            if (Test-Path -LiteralPath $job.tmpPath) { Remove-Item -LiteralPath $job.tmpPath -Force }
            $e = $r.err; if ($e.Length -gt 400) { $e = '...' + $e.Substring($e.Length - 400) }
            throw "ffmpeg failed (exit $($r.code)): $e"
        }
        Move-Item -LiteralPath $job.tmpPath -Destination $job.outPath -Force
    }

    # 2. Frame-count check
    $script:stage = 'check'   # SV, November 16, 2026: I added (v1.6.6, see Get-FailMessage)
    Set-Status 'verifying' 'Counting frames in the .mp4' $null
    $r = Invoke-Exe $job.ffprobe @('-v', 'error', '-select_streams', 'v:0', '-count_packets',
        '-show_entries', 'stream=nb_read_packets', '-of', 'csv=p=0', $job.outPath)
    $n = [int64]0
    if (-not [int64]::TryParse(($r.out.Trim() -split "`r?`n")[0], [ref]$n)) { throw "ffprobe could not count frames: $($r.err)" }
    $expected = [int64]$job.expectedFrames
    if ($n -ne $expected) {
        # SV, November 25, 2026: I changed
        # throw "Frame count mismatch: .mp4 has $n frames, raw video has $expected. Raw video left where it is."
        # to this:  (v1.7.4: an upload-only job has no raw video; the count it expects is the session file's)
        if ($uploadOnly) { throw "Frame count mismatch: .mp4 has $n frames, the session file logged $expected." }
        throw "Frame count mismatch: .mp4 has $n frames, raw video has $expected. Raw video left where it is."
        #
    }
    $script:okParts += ('video ' + [char]0x2713 + ' ' + $n + ' frames')   # SV, November 16, 2026: I added (v1.6.6)

    # SV, November 18, 2026: I added
    # (v1.6.8, Sam: "for the quicktrack image that is saved, you can add the completed experiment info bars at top and
    # bottom"; picks A + "when the video is made") the finished video's last-frame bars above and below the map
    # without its pill (mapClean, fcxd_map_bars_filter), written over the quicktrack\ map. If anything here fails, the
    # map stays as it was and the job carries on.
    if ($job.PSObject.Properties['mapFilter'] -and $job.mapFilter -and $job.mapClean -and $job.mapOut -and
        (Test-Path -LiteralPath $job.mapClean) -and (Test-Path -LiteralPath $job.mapOut)) {
        try {
            Set-Status 'verifying' 'Adding the info bars to the QuickTrack map' $null
            $mapTmp = $job.mapOut -replace '\.png$', '.bars_tmp.png'
            $r = Invoke-Exe $job.ffmpeg @('-v', 'error', '-y', '-sseof', '-0.5', '-i', $job.outPath, '-loop', '1',
                '-i', $job.mapClean, '-filter_complex', $job.mapFilter, '-map', '[out]', '-update', '1', $mapTmp)
            if ($r.code -eq 0 -and (Test-Path -LiteralPath $mapTmp)) {
                Move-Item -LiteralPath $mapTmp -Destination $job.mapOut -Force
                $script:okParts += ('map ' + [char]0x2713 + ' info bars')
            } elseif (Test-Path -LiteralPath $mapTmp) {
                Remove-Item -LiteralPath $mapTmp -Force
            }
        } catch { }
    }
    #

    # 3. Move the raw video to the archive folder (raw is kept, never deleted)
    # SV, November 12, 2026: I added
    # (v1.5.9, Sam's pick B: the finished row lists each step, so the status says if raw was moved)
    $archived = $false
    #
    if ($job.archiveDir -and (Test-Path -LiteralPath $job.rawPath)) {
        $script:stage = 'archive'   # SV, November 16, 2026: I added (v1.6.6)
        # SV, November 19, 2026: I changed
        # Set-Status 'archiving' 'Moving raw video to og_large_vids' $null
        # New-Item -ItemType Directory -Force -Path $job.archiveDir | Out-Null
        # $dest = Join-Path $job.archiveDir (Split-Path $job.rawPath -Leaf)
        # if (Test-Path -LiteralPath $dest) { throw "A file named $(Split-Path $dest -Leaf) is already in og_large_vids. Raw video left where it is." }
        # to this:  (v1.6.9: the folder's own name, og_raw_vids for new sessions (one per experiment))
        $rawLeaf = Split-Path $job.archiveDir -Leaf
        # SV, November 21, 2026: I added
        # (v1.7.3: <...>\og_large_vids\<experiment>_og_large_vids\<Day>: the leaf is only the Day, so name the folder)
        if ($job.archiveDir -match '\\og_large_vids\\[^\\]+_og_large_vids(\\[^\\]+)?$') { $rawLeaf = 'og_large_vids' }
        #
        Set-Status 'archiving' "Moving raw video to $rawLeaf" $null
        New-Item -ItemType Directory -Force -Path $job.archiveDir | Out-Null
        $dest = Join-Path $job.archiveDir (Split-Path $job.rawPath -Leaf)
        if (Test-Path -LiteralPath $dest) { throw "A file named $(Split-Path $dest -Leaf) is already in $rawLeaf. Raw video left where it is." }
        #
        Move-Item -LiteralPath $job.rawPath -Destination $dest
        $script:rawNow = $dest
        # SV, November 12, 2026: I added
        $archived = $true
        #
        # SV, November 19, 2026: I changed
        # $script:okParts += ('raw ' + [char]0x2713 + ' og_large_vids')   # SV, November 16, 2026: I added (v1.6.6)
        # to this:
        $script:okParts += ('raw ' + [char]0x2713 + ' ' + $rawLeaf)
        #
    }

    # 4. Copy to Box
    $copied = $false
    # SV, November 12, 2026: I added
    # (v1.5.10) wait for Upload now; the queue is let go meanwhile so the next video can compress
    if ($job.copyTo -and $job.waitUpload -and -not (Test-Path -LiteralPath $goUpload)) {
        if ($owned) { try { $mutex.ReleaseMutex() } catch { }; $owned = $false }
        # SV, November 13, 2026: I changed
        # Set-Status 'waiting to upload' 'Press Upload now (Video jobs)' @{ framesOut = $n; framesExpected = $expected; archived = $archived }
        # to this:  (v1.6.4: Resume jobs; Upload now is gone)
        # SV, November 16, 2026: I changed
        # Set-Status 'waiting to upload' 'Press Resume jobs (Video jobs)' @{ framesOut = $n; framesExpected = $expected; archived = $archived }
        # to this:  (v1.6.6: Resume jobs is gone; the Upload switch lets it go)
        Set-Status 'waiting to upload' 'Upload to Box is on Hold: switch it to Run' @{ framesOut = $n; framesExpected = $expected; archived = $archived }
        #
        #
        while (-not (Test-Path -LiteralPath $goUpload)) { Start-Sleep -Seconds 1 }
        Set-Status 'queued' 'Waiting for earlier videos to finish' $null
        try { $owned = $mutex.WaitOne() } catch [System.Threading.AbandonedMutexException] { $owned = $true }
    }
    #
    if ($job.copyTo) {
        $script:stage = 'upload'   # SV, November 16, 2026: I added (v1.6.6)
        # SV, November 12, 2026: I changed
        # Set-Status 'copying' 'Copying files to Box' $null
        # New-Item -ItemType Directory -Force -Path $job.copyTo | Out-Null
        # $files = @($job.outPath) + @($job.copyFiles)
        # foreach ($f in $files) {
        #     if ($f -and (Test-Path -LiteralPath $f)) { Copy-Verified $f $job.copyTo }
        # }
        # if ($job.copyRaw -and (Test-Path -LiteralPath $script:rawNow)) {
        #     Set-Status 'copying' 'Copying raw video to Box (large)' $null
        #     Copy-Verified $script:rawNow $job.copyTo
        # }
        # to this:
        # (v1.5.7, Sam's pick C1: state "uploading", % = bytes copied of all files,
        #  message "Uploading to Box: 3 of 6 files (310 / 490 MB)")
        Wait-WhilePaused 'uploading' 'Uploading to Box'
        New-Item -ItemType Directory -Force -Path $job.copyTo | Out-Null
        $files = @(@($job.outPath) + @($job.copyFiles) | Where-Object { $_ -and (Test-Path -LiteralPath $_) })
        if ($job.copyRaw -and (Test-Path -LiteralPath $script:rawNow)) { $files += $script:rawNow }
        # SV, November 19, 2026: I added
        # (v1.6.9, Sam: "make sure the quicktrack gets to box as well": the session's quicktrack\ files go to
        # <copyTo>\quicktrack\, after the map step above, so the map with its info bars is the one copied)
        $qtDir = ''
        if ($job.PSObject.Properties['quicktrackDir'] -and $job.quicktrackDir -and (Test-Path -LiteralPath $job.quicktrackDir)) {
            $qtDir = [System.IO.Path]::GetFullPath([string]$job.quicktrackDir).TrimEnd('\')
            $files += @(Get-ChildItem -LiteralPath $qtDir -File | Where-Object { $_.Name -notlike '*.bars_tmp.png' } |
                ForEach-Object { $_.FullName })
        }
        #
        $script:up.n = $files.Count
        foreach ($f in $files) { $script:up.total += (Get-Item -LiteralPath $f).Length }
        # SV, November 13, 2026: I changed
        # foreach ($f in $files) {
        #     $script:up.i++
        #     $script:up.raw = ($f -eq $script:rawNow)
        #     Copy-Progress $f $job.copyTo
        # }
        # to this:
        # (v1.6.2, Sam: Box mirrors the rig. The raw .avi goes to <Box>\<group>_<Day>\og_large_vids\
        #  (copyRawTo), like <Record to>\<group>_<Day>\og_large_vids on the rig; the rest to the session)
        $rawTo = $job.copyTo
        if ($job.PSObject.Properties['copyRawTo'] -and $job.copyRawTo) { $rawTo = $job.copyRawTo }
        foreach ($f in $files) {
            $script:up.i++
            $script:up.raw = ($f -eq $script:rawNow)
            # SV, November 19, 2026: I changed
            # if ($script:up.raw) {
            #     New-Item -ItemType Directory -Force -Path $rawTo | Out-Null
            #     Copy-Progress $f $rawTo
            # } else {
            #     Copy-Progress $f $job.copyTo
            # }
            # to this:  (v1.6.9: quicktrack\ files to <copyTo>\quicktrack\)
            if ($script:up.raw) {
                New-Item -ItemType Directory -Force -Path $rawTo | Out-Null
                Copy-Progress $f $rawTo
            } elseif ($qtDir -and ([System.IO.Path]::GetDirectoryName($f).TrimEnd('\') -ieq $qtDir)) {
                # SV, November 20, 2026: I changed
                # $qtTo = Join-Path $job.copyTo 'quicktrack'
                # to this:  (v1.7.1, Sam: "can the quicktrack folder be called QuickTrack"; an old lowercase Box folder of
                # the same session is the same folder to Windows, so files still land in it)
                $qtTo = Join-Path $job.copyTo 'QuickTrack'
                #
                New-Item -ItemType Directory -Force -Path $qtTo | Out-Null
                Copy-Progress $f $qtTo
            } else {
                Copy-Progress $f $job.copyTo
            }
            #
        }
        #
        Show-Upload
        #
        $copied = $true
        if ($qtDir) { $script:okParts += ('quicktrack ' + [char]0x2713 + ' Box') }   # SV, November 19, 2026: I added (v1.6.9)
    }

    # SV, November 19, 2026: I added
    # (v1.6.9, Sam: "the activity map .pdf document ... put it in the experiment folder ... each row was a different
    # experiment day and each column is an animal ... keep updating the same pdf document"; picks: the map with its info
    # bars, a portrait letter page, full resolution, the latest of two runs + a note, in the experiment folder and in
    # Box) after the map step and the Box copy. A failure here never fails the job: the status says the PDF was not
    # made and why.
    if ($job.PSObject.Properties['expDir'] -and $job.expDir -and (Test-Path -LiteralPath $job.expDir)) {
        try {
            Set-Status 'verifying' 'Updating the activity-map PDF' $null
            $nm = [string]$job.expName; if (-not $nm) { $nm = Split-Path $job.expDir -Leaf }
            $pdf = Join-Path $job.expDir ($nm + ' activity maps.pdf')
            $am = & (Join-Path $PSScriptRoot 'fcxd_activity_maps.ps1') -ExpDir $job.expDir -OutPdf $pdf -Title ($nm + ' activity maps') -Ffmpeg $job.ffmpeg
            if ($am.ok) {
                $script:okParts += ('maps PDF ' + [char]0x2713 + ' ' + $am.nMaps)
                if ($job.PSObject.Properties['boxExpDir'] -and $job.boxExpDir -and $copied) {
                    New-Item -ItemType Directory -Force -Path $job.boxExpDir | Out-Null
                    Copy-Item -LiteralPath $pdf -Destination (Join-Path $job.boxExpDir (Split-Path $pdf -Leaf)) -Force
                    $script:okParts += ('maps PDF ' + [char]0x2713 + ' Box')
                }
            } else {
                $script:okParts += ('maps PDF not updated: ' + $am.why)
                $script:pdfNote = ' (activity-map PDF not updated: ' + $am.why + ')'
            }
        } catch {
            $script:okParts += ('maps PDF not updated: ' + $_.Exception.Message)
            $script:pdfNote = ' (activity-map PDF not updated: ' + $_.Exception.Message + ')'
        }
    }
    #

    # SV, November 12, 2026: I changed
    # Set-Status 'done' "Done: $n frames" @{ framesOut = $n; framesExpected = $expected; copied = $copied }
    # to this:
    # SV, November 19, 2026: I changed
    # Set-Status 'done' "Done: $n frames" @{ framesOut = $n; framesExpected = $expected; copied = $copied; archived = $archived }
    # to this:  (v1.6.9: says when the activity-map PDF could not be updated)
    Set-Status 'done' ("Done: $n frames" + $script:pdfNote) @{ framesOut = $n; framesExpected = $expected; copied = $copied; archived = $archived }
    #
    #
    # SV, November 13, 2026: I added
    # (v1.6.1, Sam: the scratch files are "not necessary". This job's own scratch folder, inside
    # <controlDir>\work\, goes once the job is done; its job/status notes stay for the Video jobs table.
    # Only a folder inside <controlDir>\work\ is ever removed.)
    if ($job.PSObject.Properties['scratchDir'] -and $job.scratchDir -and $script:ctlDir) {
        try {
            $sd = [System.IO.Path]::GetFullPath([string]$job.scratchDir).TrimEnd('\')
            $wk = [System.IO.Path]::GetFullPath((Join-Path $script:ctlDir 'work')).TrimEnd('\') + '\'
            if ($sd.StartsWith($wk, [System.StringComparison]::OrdinalIgnoreCase) -and $sd.Length -gt $wk.Length -and
                (Test-Path -LiteralPath $sd)) {
                Remove-Item -LiteralPath $sd -Recurse -Force -ErrorAction Stop
            }
        } catch { }
    }
    #
}
catch {
    # SV, November 16, 2026: I changed
    # Set-Status 'failed' $_.Exception.Message $null
    # to this:
    # (v1.6.6, Sam: "incorperate more descriptive fail messages so i know exactly whats wrong": which step failed and what still worked, why in plain words (the raw error kept as detail), what to do next)
    $raw = $_.Exception.Message
    Set-Status 'failed' (Get-FailMessage $script:stage $raw) @{ step = $script:stage; detail = $raw }
    #
    exit 1
}
finally {
    if ($owned) { try { $mutex.ReleaseMutex() } catch { } }
    $mutex.Dispose()
}

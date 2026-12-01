# FCXD_SVv1 — guide for Claude: keeping the app self-contained and shareable

Read this before changing what FCXD_SVv1 depends on, updating a bundled tool, building
the installer, or preparing the app for someone else. Written 2026-11-11 (v1.3).

Where this guide lives: this file is the master copy. Pointers to it are in
`Admin\Memory\fcxd-svv1-sharing-guide.md`, `My Projects\FCXD Pipeline\FCXD_SVv1\HANDOFF.md`,
`Admin\SETUP.md` §6b and `README.txt`. Helper scripts used below:
`My Projects\FCXD Pipeline\FCXD_SVv1\dev\self_contained\`.

## The rule (Sam, 2026-11-11)

"Everything this app needs should be fully contained in that folder", so Sam can send
`Box\Claude Projects\PMA_Software\FCXD_SVv1` (or only `FCXD_SVv1.mlappinstall`) to a lab
member. MathWorks products (MATLAB itself, toolboxes, hardware support packages) can't go
in the folder: they come with each person's license. For those the app must say, in plain
words, what is missing and how to get it, with a working link ("EXTREMELY user friendly").
If it needs a newer MATLAB, it must say so when it starts.
Sam: "nothing we're doing is for the public": never check or mention licences.

## What FCXD_SVv1 needs (checked 2026-11-11, R2020b)

| id (fcxd_requirements) | What | Used for | Where |
|---|---|---|---|
| matlab | MATLAB R2020b+ | everything | `fcxd_check_matlab` (launcher + constructor) |
| imaq | Image Acquisition Toolbox | camera | MathWorks |
| pointgrey | IMAQ Support Package for Point Grey Hardware (+ FlyCapture2 driver) | camera | MathWorks hardware support |
| arduino | MATLAB Support Package for Arduino Hardware | control Arduino | MathWorks hardware support |
| signal | Signal Processing Toolbox | white-noise cue (`kaiserord`/`fir1`/`filtfilt` in FcxdAudio) (v1.7.0: +pma left with the Analyze tab) | MathWorks |
| images | Image Processing Toolbox | ROI drawing (`drawrectangle`...), QuickTrack (`bwconncomp`, `imfill`, `strel`, `imdilate`) | MathWorks |
| stats | Statistics and ML Toolbox | QuickTrack live tracking (`prctile`, `mad` in FcxdLiveTracker, fcxd_quick_track) (v1.7.0: the old Plot tab's statistics left) | MathWorks |
| parallel | Parallel Computing Toolbox (optional) | QuickTrack parfor; without it one core | MathWorks |
| psychtoolbox | Psychtoolbox 3.0.19.16, sound part | tones (`PsychPortAudio`, WASAPI) | `third_party\Psychtoolbox` |
| ffmpeg | ffmpeg 8.1.1 essentials | video job (.mp4 + info bar) | `third_party\ffmpeg\bin` |
| tdt | TDT MATLAB SDK | photometry (`TDTbin2mat`); v1.7.0: nothing in the app reads photometry now, kept until Sam decides | `third_party\TDTMatlabSDK` |
| arduinoide | Arduino IDE 2.3.6 (optional; the app never runs it) | uploading the reward sketch (once per Arduino) | `third_party\ArduinoIDE\Arduino IDE 2.3.6.zip`, folder only (not in the installer); the installed copy looks for an installed IDE |
| (not checked) | reward Arduino sketches | uploaded once with the Arduino IDE | `reward_sketches\` |
| (v1.5-v1.6.9 only) | Microsoft Excel, Python 3 + PyMuPDF | the old Plot tab's Export (gone in v1.7.0; the Plot add-on lists its own needs) | the PC |

Not needed: GStreamer (only Psychtoolbox's Screen/video), the rest of Psychtoolbox,
BehaviorDEPOT, DLC itself (the app only reads DLC csvs), Instrument Control Toolbox
(`serialport` is in MATLAB since R2019b), Curve Fitting (`smooth(` appears only in a comment).

Gotchas found while checking:
- R2020b ships a stub `toolbox\matlab\hardware\stubs\arduino.m`: `which arduino` is not
  proof. Use `matlabshared.supportpkg.getInstalled` (names contain "arduino" / "point grey").
- A toolbox can be licensed but not installed (R2026a on wd2la: imaq). `fcxd_requirements`
  says "not installed (your license includes it)".
- `imaqhwinfo` warns when no adaptors are installed: silence warnings around it.
- MathWorks pages refuse scripted requests (403). Check links in a real browser. Checked
  2026-11-11: /products/signal.html, /image-processing.html, /statistics.html,
  /image-acquisition.html, /parallel-computing.html, /hardware-support/arduino.html,
  /hardware-support/point-grey-camera.html, /downloads/ (goes to the sign-in).

## How the app uses this

- `fcxd_add_analysis_paths`: QuickTrack (v1.7.0: PMA_Analysis and PMA_Extraction left), plus
  `third_party\Psychtoolbox` (mex folder FIRST) and `third_party\TDTMatlabSDK`, but only if
  this MATLAB has no PsychPortAudio / TDTbin2mat of its own. `addpath(a,b,c)` keeps a on top.
  The TDT SDK goes at the END (v1.5): its own `rms.m` must not hide MATLAB's `rms`.
- Plot tab (v1.7.0): the separate add-on FCXD_Plot_SVv1 (own folder `PMA_Software\FCXD_Plot_SVv1`, own VERSION,
  installer and GUID; hand-off `My Projects\FCXD Pipeline\FCXD_Plot_SVv1\HANDOFF.md`). The core only has the hook:
  `fcxd_find_addon` at start-up (on the path / installed app / folder next to the app), a Plot tab only when found,
  `FCXD_Plot_SVv1.attach(panel, info)` the first time it is opened, `FCXD_SVv1.PLOT_API` must equal the add-on's `API`
  (else the tab shows one line). Never put add-on code into this folder. The old Plot tab (PMA_Extraction, v1.5-v1.6.9)
  and the Analyze tab are archived in `My Projects\FCXD Pipeline\FCXD_SVv1\archive\Analyze + Plot tabs (v1.6.8, 2026-11-19)\`.
- `fcxd_find_tools`: settings hint, then `third_party\ffmpeg\bin`, then nearby/known folders, then PATH.
- `branding\wilke_denardo_labs_logo.png` (v1.6.8): the lab logo under the Rig box (`buildLabLogo`). Made from
  `Claude Projects\Graphics\WD2 Branding` (see `branding\README.txt`). The installer packs it like every file in
  the app folder; a missing file only leaves that space empty.
- v1.6.9 (2026-11-19):
  - `fcxd_bar_layout.m`: the timeline's geometry in ONE place for the live bar (`FcxdLiveBar`) and the video's
    sleek top bar (`fcxd_build_encode_job` sleekLayout); the map copies the video's bars. Sam: the two must always
    match. Rows: PUMP, POKE above the event timeline; PLAT / REW, FREEZING below; colour-coded labels on the left.
    The video's top bar is 88 px for every new sleek video (76 before); with live tracking the bottom bar is the 70-px
    tiles only (108 with its strips before). Readers: `FCXD_SVv1.topBarH`, `pma.rois_for_video`, `fcxd_quick_track`
    (88 + 70 = 158 rows outside the picture; no older layout has 158 or 88).
  - Raw videos (v1.7.3, Sam 2026-11-21: "one og_large_vids folder for all my experiments, and within that a folder for
    the experiment with suffix "_og_large_vids" which has them all in folders seperated by the day"; "on box and on the
    videos recorded to the computers drive"): `<folder holding the experiment>\og_large_vids\<experiment>_og_large_vids\
    <group>_<Day>\` (`FCXD_SVv1.largeVidDir(root, day)`; Box the same, next to the Box experiment folder).
    `FCXD_SVv1.sessionFiles` looks there first, then `<Record to>\og_raw_vids` (`RawDir`, v1.6.9-v1.7.2), then the
    day's `og_large_vids` (`OldRawDir`, before v1.6.9). Old videos are moved with
    `My Projects\FCXD Pipeline\rig_data_moves\move_raw_videos_to_og_large_vids.ps1 -Root <experiment> -WhatIf`
    (Sam's OK on the list; on Box, `-Max 1` first). Every data change also gets a line in the experiment's
    `CHANGE_LOG.md` on the lab Box (`Admin\Memory\experiment-change-log.md`).
  - Version name (v1.7.3, Sam's naming): the window title and the start-up window show `FCXD_SVv1.<minor>.<patch>`
    (`FCXD_SVv1.versionName`), the Session label `FCXD_SVv1.7.3 (21Nov2026)` (`versionLabel`). `VERSION` keeps its
    form ('1.7.3 (2026-11-21)'): the installer and the release scripts read it.
  - Re-track starts at 400 px (v1.7.3, Sam: "make the video jobs window smaller and the rerun quicktrack window
    bigger"); a height saved before v1.7.3 is replaced once (`P.layout.retrackV173`), a later drag is kept.
    Run starts at 190 px and its log is newest-first ("make the most recent event always populate at the top").
  - Re-track Watch (v1.7.3, spec `design\v173 Re-track Watch mode (Sam 2026-11-21).md`, pick A): `FcxdWatch` is the
    engine (timer ticks; `fcxd_retrack_prep` / `fcxd_retrack_save`, shared with the background worker
    `fcxd_retrack_session`, so both track and save the same way; a tracker checkpoint every 50 frames,
    `FcxdLiveTracker.checkpoint` / `rewind`, so going back re-tracks at most 50 frames; `fcxd_avi_reader` has
    `seek` / `pos`). The app borrows: `app.Live` = the watched tracker, `LiveTones` / `LiveShocks`, the camera's
    ROI overlay (the session's ROIs) and Badge (WATCHING label), the live bar (`FcxdWatch.barStatus`); all given
    back by `watchClose`. "Settings from here" = Tracking setup on a PREVIEW tracker with the segment's settings in
    `app.P.trk` (NoSave on); `watchSetupClosed` (called from `showTrackingSetup(false)` before `saveSettings`) puts
    the rig's settings back and makes the new segment. Run tab rows: bar | camera | Watch strip (0 high) | tiles |
    ROI bar. Tests: T34 (`fcxd_selftest_v173`).
  - The job copies the session's `quicktrack\` to `<Box session>\quicktrack\` after its map step, then runs
    `fcxd_activity_maps.ps1`: `<Record to>\<experiment> activity maps.pdf` (and in Box), a row per day, a column per
    animal, each map's PNG data passed into the PDF unchanged. It never fails the job.
  - Retrieval: `FcxdLiveTracker.pretendShocks / pretendWindows`: the shocks-avoided count uses the last 2 s of each
    tone; only the count (no SHOCK pill, no shock mark).
  - Stop -> the end window's Discard this run: the held job ends 'discarded' (`<id>_discard.flag`), the session moves
    to `<drive>\Proposed Trash\<date> discarded run <ID>\` with a MANIFEST.md entry (`FCXD_SVv1.moveToProposedTrash`;
    tests set `app.TrashRoot`). Keep run writes `<id>_keep.flag` (+ the go file when Compress is on Run).
    In Quiet (tests) the app never shows the end window: a test calls `app.winDone(...)` itself before
    `finishAnswer('keep'/'save')`, or the answer lands in another mode.
  - The empty-box photo `<ID>_empty_box.png` is saved in `<session>\quicktrack\` (Sam); older sessions have it in the
    session folder, so a reader looks in both (`fcxd_analyze_session`). It reaches Box with the quicktrack\ copy.
- `fcxd_requirements`: one row per item (fields id, name, usedFor, group, optional,
  included, ok, detail, steps, url). Typed alone it prints the list with links.
- The three ways the app tells the user (Sam picked all three, 2026-11-11):
  - A: the Setup check window (`fcxd_setup_check`). It opens by itself once per new set of
    missing items (`P.setupSeen`), and from the "Setup check" button in the Rig panel.
  - B: a yellow banner at the top: "Missing to record: ... Live tracking works." (v1.7.0; was "The Analyze tab works.")
  - C: Rig panel lamps turn amber and the button becomes "Fix..." (Arduino, speaker, camera).
- Before Launch, `needSoftware(ids, what)` gives a plain-language
  "To record, this computer still needs: ..." with "Show me how".
- Camera errors are translated by `FCXD_SVv1.friendlyCamera`.

## Finding what the app uses (after code changes)

1. MathWorks products: `dev\self_contained\deps_map.m` (R2020b batch) calls
   `matlab.codetools.requiredFilesAndProducts(file,'toponly')` per file. Ignore "MATLAB
   Parallel Server" and "Polyspace Bug Finder"; they are false hits from parfor.
2. Outside software: grep for calls MATLAB doesn't provide (PsychPortAudio, TDTbin2mat,
   ffmpeg, arduino, videoinput...).
3. A third-party MATLAB library: put the full library on the path, run
   `requiredFilesAndProducts` on the functions the app calls (`dev\self_contained\ptb_deps.m`),
   and copy only those files, keeping the library's folder layout.
4. Add a row to `fcxd_requirements`. If the item can't be bundled, add plain "How to get it"
   steps and a link checked in a browser. Add a T13 check in `fcxd_selftest`.

## Updating a bundled tool

- Psychtoolbox: stay on 3.0.19.16, the rig's version. 3.0.20+ stops working on Windows
  after a 14-day trial unless the PC is activated.
  - Source: the unchanged release file is kept at
    `Box\Claude Projects\PMA_Software\Psychtoolbox-3.0.19.16\3.0.19.16.zip`, with INSTALL.txt
    (full-install steps). It came from github.com/Psychtoolbox-3/Psychtoolbox-3/releases/tag/3.0.19.16
    (76.7 MB, SHA256 5F6135EB5ECA30FF165CB2F787465F61E8C2BE99ACC83C7B04313421CEBB00C9).
    Use the Box copy; ask Sam before downloading anything new.
  - Kept, under `third_party\Psychtoolbox\`: License.txt, Contents.m,
    PsychBasic\{psychlasterror.m, PsychtoolboxVersion.m, MatlabWindowsFilesR2007a\PsychPortAudio.mexw64},
    PsychOneliners\{AssertMex, Is64Bit, IsARM, IsLinux, IsOSX, IsOctave, IsWin, PsychtoolboxRoot, streq}.m,
    PsychSound\{InitializePsychSound.m, psychwavread.m, portaudio_x64.dll}.
  - Never include `PsychBasic\PsychPortAudio.m`. It is a placeholder that hides the .mexw64
    whenever PsychBasic is earlier on the path.
  - Test with `dev\self_contained\ptb_subset_test.m`: `restoredefaultpath`, the subset only,
    list WASAPI speakers, open, play silence, close. Passed in R2020b and R2026a with no
    GStreamer installed.
  - Full Psychtoolbox, only if someone needs Screen/video (steps from the 5th Flr session):
    1. Install the VC++ 2015-2022 x64 redistributable.
    2. Install the GStreamer 1.22.x 64-bit MSVC runtime ("Complete").
    3. Unzip to a path without spaces (C:\toolbox\Psychtoolbox).
    4. `cd` there and run `SetupPsychtoolbox`.
    5. Test with `PsychPortAudio('GetDevices')`.
  - Rig: `C:\Users\wilke\Downloads\3.0.19.16\Psychtoolbox` is on the path (pathdef). Sound is
    WASAPI device 6 (Sound Blaster, 48 kHz). Don't move that folder.
- ffmpeg: copy `bin\ffmpeg.exe`, `bin\ffprobe.exe`, `LICENSE`, `README.txt` from
  `PMA_Software\ffmpeg-*` (or the identical `E:\PMA_Software\ffmpeg-*`; reading from E: is
  fine). The job needs libx265, which the essentials build has.
- TDT SDK: copy all files of `PMA_Software\TDTMatlabSDK-master` to `third_party\TDTMatlabSDK`,
  **except `rms.m`**.
  - The installed app adds `genpath` of the whole app folder ahead of MATLAB's toolboxes, so
    the SDK's `rms.m` hid MATLAB's `rms` (found in v1.5).
  - Only `TDTfft` uses it. The app needs just `TDTbin2mat`, `SEV2mat` and `time2sample`.
  - Rule for any bundled file: it must not have the name of a MATLAB function. T13 checks this.
- Arduino IDE (added v1.4.1, Sam: "make sure its available in box's claude projects and SVv1"):
  - Source: `PMA_Software\Arduino IDE` = `E:\PMA_Software\Arduino IDE` (2.3.6, 6,381 files,
    526 MB; box.com copy checked file-by-file against E: on 2026-11-11, 0 differences).
  - Run `dev\self_contained\make_arduino_ide_zip.ps1`. It writes `Arduino IDE 2.3.6.zip` on D:,
    leaves out the uninstaller, puts the files under one top folder `Arduino IDE`, and checks
    every file by SHA256. Then copy the zip to `third_party\ArduinoIDE\` and update
    `third_party\ArduinoIDE\README.txt` (version, SHA256). A new version needs a new zip name.
  - Keep it ONE zip, never unzipped in the app folder. Unzipped it is 6,379 files with paths
    up to 187 characters, past Windows' 260 limit inside this folder, and Box Drive would
    upload every file (Box was rate-limiting Box Drive on 2026-11-11).
  - `build_mlappinstall` skips `third_party\ArduinoIDE\` (202 MB the app never uses).
  - `fcxd_requirements` row `arduinoide` (optional, group record): ✓ "included" when the zip
    is there, else ✓ for an installed IDE (Program Files / %LOCALAPPDATA%\Programs), else ○.
    T13 checks the zip whenever the folder exists.
- Reward sketches: `reward_sketches\<name>\<name>.ino` (the folder name must match the file
  name). The two old ones are also in `My Projects\FCXD Pipeline\FCXD_SVv1\Reward Protocols`.
  From v1.4 the rig runs `reward_fcxd` (both schedules, the app sends the one picked in the
  Design tab and refuses to start without the Arduino's reply). Its master copy, protocol
  (SPEC.md) and PC tests are in `My Projects\FCXD Pipeline\FCXD_SVv1\dev\reward_schedule\`.

## Version, test, build, install (each release)

**Where to test (Sam, 2026-11-12):** test on the other PC (wd2la) through a Remote Control
session, not on the rig PC, and copy into the lab PC's installed app only after a pass.
Steps: `Admin\Memory\fcxd-svv1-test-on-other-pc.md`.
- Sam turns Remote Control on, on both PCs. Then `ListAgents` shows the wd2la session.
- The lab-PC session sends it the test request with `SendMessage`.
- **Since 2026-11-12 (Sam):** the wd2la session ("FCXD_SVv1 Cajal") does ALL fix work, tests
  and builds. The lab PC is only for Sam's real-subject testing; its session coordinates and
  runs `sync_to_installed.ps1` after a pass, nothing else.

**Releases (Sam, 2026-11-13: "figure out a system for avoiding in progress versions so you and the
other PC don't get confused on whats happening when"; spec `design\release_system (Sam 2026-11-13).md`).**
The app folder is Cajal's workbench and may be half-built; the rig never reads it. The rig syncs only
from `PMA_Software\FCXD_SVv1 releases\v<x.y.z>\`, next to the app folder (not inside it, so builds
never pack old installers).
- `releases\STATUS.txt` is written only by Cajal, with
  `My Projects\FCXD Pipeline\FCXD_SVv1\dev\release\set_status.ps1 -InProgress '<version + what> . started HH:MM'`
  when work starts, and by `make_release.ps1` at release. `releases\LAB_PC.txt` is written only
  by the lab-PC session after each sync. One writer per file, so Box makes no conflict copies.
- Keep the newest 3 release folders. Older ones move to `FCXD_SVv1 releases\outdated\` (Sam 2026-11-16: keep old copies of the app; the rig's sync only reads `releases\v*`).

1. Bump `FCXD_SVv1.VERSION` to the in-progress form, e.g. `'1.6.4 (in progress)'` (the app's label
   then shows it if an unfinished copy is ever opened). Run `set_status.ps1 -InProgress ...`.
   For the release build only, set the date form, e.g. `'1.6.4 (2026-11-13)'`, then run steps 2-4.
2. Self-test in R2020b: `dev\self_contained\run_selftest.m`, i.e.
   `fcxd_selftest('dir', D:\FCXD_SVv1_selftest\run_*, 'encode', true, 'ui', true)`. All must
   pass. Keep Box quiet meanwhile: no greps or crawls. A busy Box once froze T1 for 24 s.
   - Since v1.7.4 (Sam 2026-11-21: "sure ... incorperate this info future tests"): the run starts
     with a **preflight** that refuses with the reason (free space on the test folder's drive below
     `needGB`, default 22 for a full run since wd2la's D: loses about 2x what the tests write; C:
     under 3 GB; the drive too slow right after a big delete; unfinished test jobs in
     `%TEMP%\FCXD_SVv1_ctl_test\work\jobs`; another MATLAB, job PowerShell or ffmpeg). Fix the
     reason; don't switch it off (`'preflight','warn'|'off'`) to get a run going.
   - `'only', {'T27','T29'}` runs just those groups (T1-T15 are one block and run together). Use it
     for reruns of failures and for level 3 (the neighbours), never a hand-cut driver script.
   - Each group prints a `[time]` line (minutes, checks, GB written, drive change), and
     `selftest_groups.csv` lands in the run folder.
   - The run stops after the first group whose Launch was refused (the simulated app notes each
     "Cannot launch yet") and whose checks failed, with the app's reason in the STOPPED line. A test
     that refuses a Launch on purpose calls `fcxd_selftest_expected_refusal()` right after (T15, T26).
3. Build in R2020b: `addpath(dev); build_mlappinstall`. It copies the app to
   `D:\FCXD_SVv1_build\FCXD_SVv1`, writes the entry file `FCXD_SVv1_AppsTab.m` and
   `FCXD_SVv1.prj` there, packages, and copies `FCXD_SVv1.mlappinstall` into the app folder.
   - Never put an entry file (`FCXD_SVv1_AppsTab.m`, or the old `FCXD_SVv1_launch.m`) in the
     app folder: when MATLAB's current folder is the app folder, it "shadows the app entry
     point" and APPS > FCXD_SVv1 refuses to start (lab PC, 2026-11-12). The build stops if
     one is there.
   - The GUID `95649fc6-31e0-448b-afcc-6a9f6fbc7815` must never change.
   - The file appears a few seconds after the call returns.
   - The installer includes `third_party` (~90 MB), except `third_party\ArduinoIDE`.
4. Unpacked-install test: `dev\self_contained\installed_check.m`.
   - It extracts `fsroot/` to `D:\FCXD_SVv1_selftest\install_check\code` and uses a sandbox
     `MATLAB_PREFDIR`.
   - It runs `genpath(code)`, checks from inside the app folder (the lab-PC case) that the
     entry `FCXD_SVv1_AppsTab` resolves to the unpacked copy, then `cd`s to a neutral folder
     and launches it (so the unpacked code runs, not the Box copy), then checks ffmpeg,
     presets, QuickTrack and pma paths.
   - Run it in R2020b and R2026a.
   - To see the banner, lamps and setup window: `dev\self_contained\setup_ui_check.m` (screenshots).
4b. Release (last step, only after 2-4 all passed):
   `make_release.ps1 -Selftest 'n/n R2020b (<log>)' -InstalledCheck 'pass R2020b, R2026a' -New '<change>','<change>' -InProgress none`
   with `-WhatIf` first. It reads VERSION from inside the installer and stops on "in progress" or a
   missing date, refuses a folder that already has a RELEASE.txt (a release is never edited; a fix =
   a new version number), copies the installer, checks the copy's SHA256, writes RELEASE.txt last,
   then STATUS.txt. The RESULT message names `releases\v<x>` and the SHA256; the lab-PC session acts
   on it only once that RELEASE.txt is on the lab PC with that hash.
5. The app folder is pinned (always downloaded on wd2la). New files inherit the pin. Check:
   attribute bit 0x80000 set and 0x400000 clear on every item.
6. Tell Sam: double-click the new release's installer (`releases\v<x>\FCXD_SVv1.mlappinstall`, never the one in
   the app folder: every build overwrites that one, tested or not). It replaces the old version; presets in
   `Documents\MATLAB\FCXD_SVv1\presets` are kept.
   - **Install by opening the `.mlappinstall` file** (double-click it in File Explorer; MATLAB opens and asks to
     install). **No code typed into MATLAB's Command Window, and never `matlab -batch`** (Sam, 2026-11-20: "i dont
     really like that you open matlab and have to write code into it. you didn't used to do this";
     `Admin\Memory\install-apps-by-opening-the-file.md`). On the rig, a `-batch` install copied the files but did not
     register the app (`matlab.addons.installedAddons`), so it could not be opened ("Unable to find add-on with
     specified identifier"). On wd2la a `-batch` install did register; why the two differ is not known.
   - Updates to an app that is already installed stay file copies (`sync_to_installed.ps1`), as before.
   - Tell him to close MATLAB completely first. On 2026-11-12, MATLAB was still open and
     held the old `PsychPortAudio.mexw64`. The v1.5.6 install then went into
     `Apps\FCXD_SVv1 - 1` and left a partial `Apps\FCXD_SVv1` (third_party only).
     `sync_to_installed.ps1` now finds the newest `Apps\FCXD_SVv1*` folder that has the app.
   - Since v1.5.7 the app cleans this up itself (Sam: "when i install a new version, it
     should get rid of the old version"):
     - On close, it closes and unloads PsychPortAudio, so an install made with MATLAB
       still open can remove the old version.
     - On start, an installed copy calls `FCXD_SVv1.cleanOldInstalls`. That takes every
       other `Apps\FCXD_SVv1*` folder off the path and deletes the ones that hold only
       leftovers (no `FCXD_SVv1.m`). The result is logged; selftest T6b covers it.
   - From 2026-11-12 Sam wants edits in the installed app too, so he doesn't reinstall every
     time. After the tests pass, on each PC that has the app installed (app closed, not
     recording), run `My Projects\FCXD Pipeline\FCXD_SVv1\dev\sync_installed\sync_to_installed.ps1`
     with `-WhatIf` first, then without. On the lab PC, first check CPU and MATLAB/ffmpeg use:
     other people run their own MATLAB tasks there (`Admin\Memory\fcxd-svv1-edit-installed-too.md`).
     Since 2026-11-13 it copies from the newest release (size + SHA256 checked against
     RELEASE.txt, the installer unpacked to a temp folder, VERSION checked), not from the app
     folder; `-Source <folder>` is a deliberate override with a red warning on "in progress".
     It copies new/changed files into
     `%APPDATA%\MathWorks\MATLAB Add-Ons\Apps\FCXD_SVv1` (SHA256), never deletes, and stops on
     installs older than v1.5.2. How-to: README.md next to it. Say the installed version in
     the reply. Entry-point or packaging changes still need one double-click of the installer.
   - wd2la has no installed copy (2026-11-12), so there is nothing to sync there.

## Re-track (v1.7.1): background MATLABs

- `FcxdRetrack` (the panel) starts one `MATLAB.exe -batch` per session (`start /MIN /BELOWNORMAL`,
  `matlabroot\bin\<arch>\MATLAB.exe`), running `fcxd_retrack_session(<session>, <job.json>)` with the app folder
  added to its path. So the installed copy must hold every file the worker needs: `fcxd_retrack_session.m`,
  `fcxd_avi_reader.m`, `fcxd_track_map.m`, `FcxdLiveTracker.m`, `QuickTrack\`, `FCXD_SVv1.m` (its static helpers:
  `sessionFiles`, `windowsSec`, `trkDefaults`, `QtDir`). Each MATLAB uses a licence seat on the same PC; fine on
  wd2la (R2020b), not yet tried on the rig.
- Its files: `<CtlDir>\retrack\` (`%LOCALAPPDATA%\FCXD_SVv1\retrack`; tests: `%TEMP%\FCXD_SVv1_ctl_test\retrack`):
  `<key>.json` (the job), `<key>_progress.json` (the worker's state, written whole then renamed), `<key>.item.json`
  (the queue, so it survives an app restart), `<key>.cancel`, `hold.flag` (Hold, or a session recording).
- Workers wait between 100-frame chunks while `hold.flag` exists; the app makes it at Launch (`app.Retrack.syncHold`
  right after `app.Running = true`) and the 2-s tick removes it after the session.
- A self-test that starts a worker needs ~10-20 s for that MATLAB to start; don't run the full suite while workers
  from a manual test are still going (they load the PC).
- Folder name: `FCXD_SVv1.QtDir = 'QuickTrack'`. Old sessions have `quicktrack\`: never compare session paths
  case-sensitively (`strcmp` on paths); `isfile` / `dir` are fine.

## Sharing (what Sam does)

- Send the FCXD_SVv1 folder (Box share or zip), or only `FCXD_SVv1.mlappinstall`.
- The colleague needs MATLAB R2020b+. They double-click the installer, then APPS → FCXD_SVv1.
  The banner and Setup check list anything missing, with "How to get it".
- Only for a rig: the Point Grey package (installs the driver), the Arduino package, and the
  reward sketch uploaded with the Arduino IDE (in `third_party\ArduinoIDE`, unzip it outside
  Box; steps in `reward_sketches\README.txt`). Send the folder, not only the installer, if
  they need the IDE.

## Don'ts

- Never edit the old FCXD (`PMA_Software\outdated\FCXD`).
- E: (SamV_WD2_5TB) is read-only for Claude.
- C: on wd2la is nearly full: test data goes on D:.
- Don't run MATLAB, ffmpeg or the hardware on the rig PC while Sam records.
- Claude may not write `Documents\MATLAB\startup.m` (blocked); the installer replaced it.
- Visual changes (new controls, windows): show Sam 2–4 mock-ups first.

**[Download the app (latest release)](https://github.com/samvaillanc0urt/FCXD_SVv1/releases/latest).** Get `FCXD_SVv1.mlappinstall`, and `FCXD_Plot_SVv1.mlappinstall` for the Plot tab, then double-click each one to install. The green **Code** button gives the source only, without ffmpeg.

# FCXD_SVv1

MATLAB app for **platform-mediated avoidance (PMA) with reward** in mice. It designs the session, runs it on the rig with live mouse tracking, and plots the behavior and the fiber photometry across days. It replaces the lab's older FCXD_Reward_PMA app and was built for the Behavior Room C rig (Point Grey camera, two Arduinos, a shocker, a speaker, and a reward port).

It has three tabs, in two apps.

| Tab | What it does | App | Version |
|---|---|---|---|
| **Design** | session timing, tones, shock, and reward schedule, from presets | `FCXD_SVv1/` | 1.7.6 (2026-12-07) |
| **Run** | camera, zones (ROIs), live tracking, Launch, and the video jobs | `FCXD_SVv1/` | 1.7.6 (2026-12-07) |
| **Plot** | behavior plots from the live tracking data (or DeepLabCut) and fiber photometry plots (TMS days too), one Calculate at a time | `FCXD_Plot_SVv1/` (add-on) | 1.3.2 (2026-12-07) |

The Plot tab is a separate add-on with its own installer. Without it, FCXD_SVv1 shows Design and Run only.

## Pipeline

```mermaid
flowchart TD
    D["1 · Design tab<br/>preset · tones · shock · reward schedule"] --> R["2 · Run tab<br/>ROIs · empty box photo · Launch"]
    RIG["Rig<br/>camera · control + reward Arduinos · speaker · TDT"] --> R
    R --> L["Live tracking<br/>QuickTrack, every frame"]
    R --> V["3 · Video jobs<br/>.mp4 with an info bar · copy to Box"]
    L --> S["Session folder<br/>.mat · .mp4 · reward .txt · QuickTrack data"]
    V --> S
    S --> P["4 · Plot tab<br/>FCXD_Plot_SVv1"]
    S --> A["Further analysis<br/>PMA_Analysis_MATLAB_Scripts"]
```

Run the steps in order for each session. Every step is a button in the app, so you don't need to type code or edit the scripts. For DeepLabCut, BehaviorDEPOT, and photometry, the session folders also work with [PMA_Analysis_MATLAB_Scripts](https://github.com/samvaillanc0urt/PMA_Analysis_MATLAB_Scripts).

| Design | Run | Plot |
|---|---|---|
| ![Design tab](docs/images/design_tab.png) | ![Run tab](docs/images/run_tab.png) | ![Plot tab](docs/images/plot_tab.png) |

## Install

1. From this repo's **Releases**, download `FCXD_SVv1.mlappinstall` and, for the Plot tab, `FCXD_Plot_SVv1.mlappinstall`.
2. Double-click each one. MATLAB opens and asks to install.
3. Start it from MATLAB's **APPS** tab with **FCXD_SVv1**. `FCXD_SVv1('simulate')` runs it with no hardware. The MATLAB window is minimized while FCXD_SVv1 is open (R2020b to R2024b) and comes back when it closes.
4. To plot only, start **FCXD_Plot_SVv1** from the APPS tab. It opens FCXD_SVv1 on the Plot tab without starting the rig (no Arduinos, speaker, camera, disk test, or video jobs). Clicking Design or Run asks before the rig starts.

To update an installed app, install the new release the same way, with MATLAB otherwise idle. Saved presets live in `Documents\MATLAB\FCXD_SVv1\presets` and the Plot tab's colors in `Documents\MATLAB\FCXD_Plot_SVv1`, so a reinstall keeps them.

To run from this code instead of an installer, see [Setup from the code](#setup-from-the-code).

## Requirements

| Requirement | Needed for |
|---|---|
| Windows | all |
| MATLAB R2020b or newer (older ones get a message and stop) | all |
| Image Acquisition Toolbox | recording on a rig |
| Image Acquisition Toolbox Support Package for Point Grey Hardware (installs the camera driver) | recording on a rig |
| Image Processing Toolbox | all |
| MATLAB Support Package for Arduino Hardware | recording on a rig |
| Parallel Computing Toolbox | optional, faster re-tracking |
| Signal Processing Toolbox | all |
| Statistics and Machine Learning Toolbox | all |
| [ffmpeg](https://www.gyan.dev/ffmpeg/builds/) 7+ (`ffmpeg.exe` and `ffprobe.exe`) | video jobs. The installer has it. The code here doesn't (see below) |
| [Arduino IDE](https://www.arduino.cc/en/software) | uploading the reward sketch to the reward Arduino |

You don't have to remember this. FCXD_SVv1 checks on start, a yellow banner says what's missing, and **Setup check** (Rig panel) lists everything with how to get it. `fcxd_requirements` prints the same list in the Command Window.

## Setup from the code

```matlab
addpath('C:\path\to\FCXD_SVv1\FCXD_SVv1')          % Design + Run
addpath('C:\path\to\FCXD_SVv1\FCXD_Plot_SVv1')     % Plot tab (optional)
FCXD_SVv1                                          % or FCXD_SVv1('simulate')
```

ffmpeg is not in this repo because the two programs are about 97 MB each. Put `ffmpeg.exe` and `ffprobe.exe` from the essentials build in `FCXD_SVv1\third_party\ffmpeg\bin\`, and the app finds them there.

## Data layout

Each session gets its own folder, made by the app from the Experiment ID.

```
<Record to>\                                    the experiment folder, e.g. D:\FCXD_data\09-11-2026_Fiber.PMA
├── TrainD2\                                    <group>_<Day>, or <Day> when the IDs have no group
│   ├── Fib.PMA_01_TrainD2_SV_Nov16\            one mouse, one day (the Experiment ID)
│   │   ├── <ID>_<date>_<time>.mat                       session file: settings, tone/shock/TTL times
│   │   ├── <ID>_camera_<time>_preprocessed.mp4          ← video job, with the info bar
│   │   ├── <ID>_reward_data_<time>.txt                  reward Arduino log: pokes and pumps
│   │   ├── <ID>_csp_cue_frames.csv · _us_cue_frames.csv tone and shock frames
│   │   ├── <ID>_empty_box.png                           the empty box photo (tracking background)
│   │   ├── csp.wav                                      the tone played
│   │   └── QuickTrack\                                  ← live tracking
│   │       ├── <video>_live_quicktrack.mat · _live_QuickTrack.csv
│   │       └── <video>_track_freezing_map.png
│   └── Fib.PMA_02_TrainD2_SV_Nov16\
├── TrainD3\ · TrainD4\ · Retr\ · HabD1\ …
├── <group>_<Day>\og_large_vids\                raw .avi files, moved here after compression
├── TMS day\                                    added by hand, TMS anywhere in its name (photometry)
│   └── Tms1\ · Sham1\ · Tms10\ · Sham10\        optional, each recording's group and session
└── DLC Data\                                   added by hand, DeepLabCut .csv files (optional)
```

**Rules that matter**
- The Experiment ID is `Subject_group_Day_Initials_MonDD`, for example `PVFP_01_tms_TrainD1_SV_Nov10`. The group (`sham` or `tms`) is optional. Without one, every mouse is plotted as one group, "All mice".
- Each mouse keeps one group on every day. It comes from the TMS day (its `Tms` and `Sham` folders, or the mice ticked as TMS), else from the first Day folder that names a group. A Day folder that names a different group is a mismatch. The status line turns red and Notes lists each one.
- Day names are `HabD1`, `HabD2`, …, `TrainD1`, …, and `Retr`. The Plot tab groups days by these names.
- Test runs with no data are named `test1`, `test2`, … and go to `<Record to>\test_runs\`.
- For photometry, drop each day's TDT recordings (the block folders, any name) into its Day folder, next to the session folders. A TMS day's recordings go in a folder with `TMS` anywhere in its name, next to the Day folders, either straight in or in `Tms1`, `Tms10`, `Sham1`, and `Sham10` folders.
- For DeepLabCut, put each session's DLC `.csv` in its session folder or in one `DLC Data` folder next to the Day folders.

## Steps

### 1 · Design tab
- **Presets** set the whole session. Each has an 80-s baseline, 9 × 30-s tones at 4000 Hz, ITIs of 80 to 150 s, and an 80-s hold at the end.

| Preset | Tone sound | Shock | Reward schedule |
|---|---|---|---|
| Habituation | off (silent tones still mark the timeline and TTLs) | none | every poke |
| Training | on | 2 s, in the last 2 s of every tone | variable interval (1 to 99 s, 600-ms pump, 5-s timeout) |
| Retrieval | on | none | variable interval |
| Test run | on (36-s rig check) | 2 s in each of 2 tones | every poke |

- **Save as preset** stores your own, including the sound switch. **Save protocol** and **Load protocol** keep an event list.
- The plot under the presets shows the session with the ITIs at their average, and the table lists every event.

### 2 · Run tab
- The **Session** panel has the Experiment ID on top, then **Record to**, the experiment folder, and **Copy to Box**, where a copy of each session goes (empty = no copy). A folder graphic shows the template and where this session will go, and every path shows in full on hover.
- **Edit ROIs** draws the zones (Platform, Reward, and Port, as rectangles, ovals, or point by point). They carry over to the next session. Then **Confirm ROIs**, which also takes the empty box photo. The photo follows the Experiment ID until a session uses it.
- **QuickTrack setup** sets the tracking (threshold, animal filter, size, tracking area, and mask) and calibrates the 7-cm platform edge to pixels per cm.
- **Launch Experiment** starts it, and **STOP** ends it safely at any time. During the session the tiles under the camera show time and entries per zone, track length, speed, freezing, and shocks avoided.
- The **Run log** keeps every event since start-up, newest on top, and **Full log** opens all of it.

### 3 · Video jobs (right column, in the background)
- **Compress** turns the raw `.avi` into a 640-wide `.mp4` with a timeline bar on top and the live tracking boxes under the picture. The raw `.avi` then moves to `og_large_vids\`.
- **Upload to Box** copies the session to **Copy to Box**. Jobs wait while a session records, and pause when the camera falls behind.
- **Re-track** (bottom right) runs the tracker again on finished sessions, one worker per session, and plays each one in the Run tab while it works.

### 4 · Plot tab (FCXD_Plot_SVv1)
- **Open folder** lists the experiment's days, mice, and groups. Nothing is read or calculated until you click **Calculate**.
- **Tracking** switches between QuickTrack and DeepLabCut (Mid-Back point, the saved zone outlines, and QuickTrack's own speed and freezing rule), kept for each experiment. Sessions from the older FCXD_Reward_PMA app are read through BehaviorDEPOT.
- Pick a behavior, tick the days, and pick the bins (each tone, 3 tones, or all tones) and the zone.
- Rows are Tone ON (during each tone) and Tone OFF (the ITI after it). The time course is on the left and the per-day bars on the right, with each mouse, the mean, and the SEM.

| Section | Behaviors | Zones |
|---|---|---|
| Freezing | Freezing (%), Freezing bouts (#, #/min), Bout length (s) | Platform, Reward, or All zones |
| | Freezing where (%) | Platform or Reward |
| | Time to first freeze (s) | All zones |
| Place | Time in zone (%), In zone at tone start (%), Entries (#, #/min), Time to zone (s) | Platform or Reward |
| Movement | Speed (cm/s), Distance (m) | All zones |
| Reward | Pokes (#, #/min), Rewards (#, #/min) | All zones (from the reward port's own log) |
| Shock | Shocks avoided (%) | All zones (always the platform rule) |
| Preference | Platform vs reward (%) · Place preference (%) · Reward, tone vs ITI (%) · Tone preference (%) · Platform, tone vs ITI (%) | All zones |

- **Habituation** days can pool each silent tone with its ITI ("Silent tones during habituation"), and a **Hab baseline band** shows the habituation mean behind the other days.
- The **Preference** pages compare two windows for each mouse. The three paired pages show both percents as bars with a line joining each mouse's two. Place preference is the reward zone % minus the platform %, and Tone preference is the reward zone % in each tone minus in the ITI after it, so their axis runs below 0.
- **Show numbers** gives the table, **Copy numbers** copies every table, **Save figure** writes a vector PDF or a 300-dpi PNG, and **How it's calculated** explains the plots shown in plain words.

#### Photometry
- The **Behavior | Photometry** switch at the top shows the fiber photometry for the same days and mice. Each TDT recording is paired with its session by mouse and start time, and nothing is moved or renamed.
- Pick an event (tone onset on or off the platform, shocked or avoided, zone entries and exits, reward given, pokes, freezing onset and end, or a whole session), set the windows (trace, baseline, and AUC), and click **Calculate**. Each row is one side of the event and each column a day, with the group mean ± SEM and each mouse's AUC across days. Drag the baseline and AUC strips to move them. Each strip has its name written inside, and AUC 2 has its own lane, so overlapping windows stay readable.
- The maths follow PMA_photometry_complete_SVv1 (415 nm fit, z-score to the baseline, and AUC). The first 3 s of each recording are never used.

#### TMS days
- Pick **TMS train** or **Whole session** in the TMS section of the Event menu. With `Tms1` and `Sham1` folders the groups come from them. Otherwise tick the TMS mice in the TMS day panel, and the other mice are plotted as sham.
- **TMS train** plots each train from 2 s before to 8 s after its start, z-scored to −1.5 to −0.5 s, with the AUC over 0 to 8 s and AUC 2 over 0 to 4 s. Session 1 and Session 10 sit side by side, each followed by its own AUC panel.
- **Whole session** z-scores each recording to a baseline you set, by default 70 to 10 s before the first train. A second baseline segment (600 to 660 s by default) can be ticked on, and the two are pooled. It gives the AUC of the baseline and of each 2-min bin, and the x axis runs to 11 min.
- The maths follow Photometry_Analysis_TMS_SVv8, except that the first 3 s are never used and the 415 nm fit is done in double precision.

## Reward Arduino
`FCXD_SVv1\reward_sketches\reward_fcxd\reward_fcxd.ino` is the reward Arduino's program. Upload it once with the Arduino IDE. After that the Design tab's **Reward schedule** picks every poke or variable interval for each session, and the reward log goes into the session folder. **Help & pins** (Session panel) shows the wiring.

## Checks
`FCXD_SVv1\fcxd_selftest.m` is the core's self-test (`fcxd_selftest_v1*.m` are the checks for each version). It runs on simulated hardware. The Plot add-on's checks need test data and are not in this repo.

## Versions
| App | Version | Installer SHA256 |
|---|---|---|
| FCXD_SVv1 | 1.7.6 (2026-12-07) | `7799d85f…ad1bf4` |
| FCXD_Plot_SVv1 | 1.3.2 (2026-12-07) | `ee4ec27d…e9474a` |

What changed in each version is in [docs/RELEASES.md](docs/RELEASES.md). Both apps check each other's version (API 1).

The code here is the released code with two small differences. Two self-tests and two READMEs use example folder paths instead of the lab's, and the developer notes (`*_GUIDE_FOR_CLAUDE.md`) are left out. The installers in Releases are unchanged.

## Credits
- [Psychtoolbox](http://psychtoolbox.org/) (sound) and the [TDT MATLAB SDK](https://github.com/tdtneuro/TDTMatlabSDK) are separate projects. The small parts the app uses are in `FCXD_SVv1\third_party\`. [ffmpeg](https://ffmpeg.org/) is in the installer only.
- The Plot tab's behavior definitions follow BK's PMA Lab app and the pma_extractor report in [PMA_Analysis_MATLAB_Scripts](https://github.com/samvaillanc0urt/PMA_Analysis_MATLAB_Scripts).

<!-- TODO before going public, credit BK by name for the PMA Lab behavior definitions, and the authors of the original FCXD_Reward_PMA app. -->

## License
[MIT](LICENSE) © 2026 Sam Vaillancourt

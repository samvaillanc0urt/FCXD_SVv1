# QuickTrack: fast mouse position tracking without DLC

BIOBSERVE-style background subtraction in MATLAB (R2020b + Image Processing Toolbox; Parallel Computing Toolbox optional; Image Acquisition Toolbox for the live camera).

## Slider window (like BIOBSERVE "Filters and Objects")
```matlab
addpath('C:\Users\wilke\Desktop\Claude Projects\MATLAB Software\QuickTrack')
qt_tuner                                   % then "Add videos..." / "Add folder..."
qt_tuner('D:\data\M1_TrainD1_preprocessed.mp4')
```
- Left column: source (video files or live camera), sliders, buttons, list of videos.
- Right: raw frame and filter view (small), result (large), frame slider, timeline.
- Drag the gaps between panels to resize them. Arrow keys step through frames.
- Result picture: green = body used for the centre; grey dashed = parts ignored (fibre cable, tail); orange = other dark blobs; pink + = saved track.
- **Quick test** (about 1 s): checks the ~240 background frames spread over the video. In the timeline, green = found, amber = doubtful, red = lost; click the timeline to jump there.
- **Run this video** / **Run all**: full tracking. Videos run one after another, each using all CPU cores.
- **Save settings**: writes a `.json` file (e.g. `QuickTrack\settings\my_rig.json`). Reuse it in a batch run:
  ```matlab
  qt_batch('D:\data', 'Settings', 'C:\...\QuickTrack\settings\my_rig.json')
  ```
- **Live camera** (tested 2026-11-10 on the rig's Chameleon3 with an empty box: 50 fps, 100% of frames processed live, CSV + video saved; not yet tested with a mouse): tracks the rig camera live with the same settings as FCXD_SVv1. `qt_tuner({}, 'LiveFolder', 'D:\live')` saves runs there without asking. Draw a tracking area around the floor, or moving tape and cables on the walls can show up as blobs. Only one program can use the camera at a time, so close FCXD_SVv1 first.
  1. Click **Connect camera**.
  2. Take a background: **empty arena** (best) or **learn 60 s**.
  3. Click **Start tracking**.
  4. Click **Stop**. This writes `<name>_QuickTrack.csv`, plus the video if that box is ticked.

## Slider = BIOBSERVE control = fcxd_quick_track option
| Slider | BIOBSERVE | Option |
|---|---|---|
| Threshold (noise SD) | Background filter sensitivity | `K` |
| Min contrast | Background filter sensitivity | `MinContrast` |
| Animal filter | Animal filter | `RelContrast` |
| Very dark (centre) | - | `StrictContrast` |
| Min size | min. animal size | `MinArea` |
| Max velocity | Reflection filter: max. velocity | `MaxJump` |
| Max gap filled | - | `MaxGap` |
| Smoothing | track correction | `SmoothWin` |
| Draw tracking area | Tracking area | `Mask` |
| Dark / bright animal | Tracking mode | `Mode` |

## Track from code
```matlab
QT = fcxd_quick_track('D:\data\M1_TrainD1_preprocessed.mp4');   % or the raw *_camera_*.avi
R  = qt_batch({'a.mp4', 'b.mp4'});                              % many videos
R  = qt_batch('D:\data', 'Skip', true);                         % whole folder; skip ones that already have a csv
```
Each run writes two files. Pass `'OutDir'` to choose where; it refuses to write into Box.
- `<video>_QuickTrack.csv` next to the video. It has the DLC csv layout with one point, `Mid_Back`. Coordinates are 0-based px; likelihood is 1 = tracked, 0.5 = gap-filled, 0 = missing. `pma_analyze` reads it when there is no DLC csv, or with `'Tracker','quicktrack'`.
- `quicktrack\<video>_quicktrack.mat` holds the full `QT` struct. It sits in a subfolder because the session folder must not get an extra top-level `.mat`.

What is in `QT`:
- `QT.MidBack` (2 x N): body centre. Drop-in for `Tracking.Smooth.MidBack`.
- `QT.Head`, `QT.Tailbase`: the two ends of the body axis (head end and tail base). Experimental: they are not pointed the right way often enough yet. Results saved before 2026-11-11 call it `QT.Tail`; `qt_qc_frames` and `qt_compare_dlc` read both names.
- Coordinates are `_preprocessed.mp4` pixels, MATLAB 1-based, bar included. This is the same frame as `Params.roi` and `rois.mp4`.

## Check it
```matlab
qt_qc_frames(QT, 'qc.png')                 % 12 random frames with the points drawn
R = qt_compare_dlc('<session folder>');     % vs DLC MidBack + time in ROI
```

## Speed (this PC, 6 workers)
- 640x592 mp4: about 3.7 min per 25-min session (330 fps overall; background 16 s).
- 12 workers is no faster.
- Raw 1024x768 MJPEG avi: about 240 fps.
- Starting the parallel pool takes about 12 s, once per MATLAB session.
- In the slider window, a video opens in about 30 s while its background is built (once per video).
- Repeated runs can differ by about 1 px in roughly 1 frame per 1000. This comes from video decoding.

## vs DLC (5 PVFP sessions, old rig, 2026-11-09)
- Per-tone % on platform: within 1.4-4.5 points of DLC in 4 of 5 sessions, but 11.7 points in PVFP_33.
- Position: median 8.5-35 px from DLC MidBack, and about 7-9 px when the mouse is tracked correctly.
- Head/Tailbase: 50-76% correctly oriented, so not usable yet. Sam (2026-11-11): only the head will be added to the csv. The tail base isn't needed, since DLC's Tailbase covers freezing.
- Full numbers are in the shared notes (`biobserve_tracking.md`).

## Known limits
- Old rig: a black mouse next to the dark side walls is almost invisible to background subtraction. QuickTrack may lock onto the tail or cable for up to about 40 s. Use the timeline to find these stretches.
- The mouse must be darker than the floor, or use "Bright animal".
- If the mouse never leaves one spot, the background is wrong there. The live mode's "empty arena" background avoids this.
- Live tracking: if MATLAB falls behind, frames are thinned out and then filled in. Save the video too if you need every frame; you can re-track it offline.

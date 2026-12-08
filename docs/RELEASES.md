# Releases

The installers are attached to this repo's GitHub Releases. Each one below is the release note written when it was
released (never edited afterwards). Older versions are kept with the lab.

## FCXD_SVv1 1.7.6 (2026-12-07)

```
version:   1.7.6 (2026-12-07)
released:  2026-12-07 15:55
selftest:  652 checks R2020b full run (run_v176c_20261207_151617), 650 pass. The 2 failures were T36 counting timers left by earlier groups, fixed in the test. T36 23/23 with leftover timers planted, T35+T36 38/38
installed_check: pass R2020b, R2026a
sha256:    7799d85f51fcf921bc43e99b3fad6a5d308dfb6c0fbfa241c5be9b2cedad1bf4
bytes:     81789731
new:
  - Plot-only start. APPS > FCXD_Plot_SVv1 (FCXD_SVv1.openPlot) opens FCXD on the Plot tab without starting the rig (no Arduinos, speaker, camera, disk test, or video jobs). Design or Run asks "Start the rig?"
  - The MATLAB window is minimized while FCXD runs (R2020b to R2024b) and comes back on close
  - The empty box photo follows the Experiment ID until a session uses it (the morning HabD2/HabD3 mix-up on the 5th Flr rig)
  - Session panel with the Experiment ID on top, then Record to and Copy to Box, a folder graphic (template and this session, D2) with a "?". The whole path shows on hover for every path
  - Run log is never cleared at Launch, newest on top, 1,000 lines in the box, every line in %LOCALAPPDATA%\FCXD_SVv1\logs, and a Full log button
  - Re-track panel 200 px
  - From v1.7.5 (never released) re-tracks play in the Run tab (Show in Run tab, on by default), Max mode about 2.2x live, Whole track ticked by default

This folder is never edited. A fix = a new version number.
The rig syncs from here: Materials & Methods\PMA Software\FCXD Pipeline (FCXD development on some PCs)\FCXD_SVv1\dev\sync_installed\sync_to_installed.ps1
```

## FCXD_Plot_SVv1 1.3.2 (2026-12-07)

```
version:   1.3.2 (2026-12-07)
released:  2026-12-07 13:51
checks:    383/383 R2020b (release_1.3.2_2020b.log, check_tms_view 44/44) + check_phot_conflict 8/8; after the red status line check_tms_view + check_shell 49/49; checkcode 0
installed_check: R2020b: 7/7 beside core v1.7.4 and v1.7.5, in-core Photometry 4/4 each (release_132)
sha256:    ee4ec27d242c489761cf2c875d0ce9cb4d436431c5ff4c6aeac9343e3fe9474a
bytes:     3642450
new:
  - One group per mouse in every view: its TMS day group (Tms / Sham folders or the TMS ticks), else its first conflict day naming one; habituation days split by group too
  - A Day folder naming another group is a mismatch: red bold status line, each one in Notes, plotted in the TMS-day group
  - Groups follow new TMS ticks, another TMS day, or Check again at once (Calculate lights)

This folder is never edited. A fix = a new version number.
Install: double-click FCXD_Plot_SVv1.mlappinstall (MATLAB R2020b or later). FCXD_SVv1 v1.7.0+ then shows a Plot tab.
```


# Releases

The installers are attached to this repo's GitHub Releases. Each one below is the release note written when it was
released (never edited afterwards). Older versions are kept with the lab.

## FCXD_SVv1 1.7.4 (2026-11-26)

```
version:   1.7.4 (2026-11-26)
released:  2026-11-26 21:20
selftest:  556 R2020b full run (run_v174_20261126_204321: T21 live frames under load and T31 two Plot versions in one session, both pass fresh) + reruns 76/76 (T21, T31-T35) and 57/57 (T30, T32)
installed_check: pass R2020b, R2026a
sha256:    79f6369faed2d062e54426d5a6f239794d6b05a04cdcc48fd703ffd3afa758e7
bytes:     81759281
new:
  - QuickTrack tracker rules from the Fib.PMA re-track: blobs thinner than 0.25 cm are never the mouse, the learned width stays 1.4-2.4 cm, far jumps only to a clear compact mouse, a plausible mouse restarts the track after 1 s lost
  - A mouse split into pieces by the port glare or a dark platform is tracked at the centre of its pieces
  - Tracking check after every session and every re-track: long straight lines and the spot they end in, circled on the map, one line in the log (Sam's pick A)
  - Re-track makes its own empty-box background from the video when the photo does not match, and borrows the Day neighbour's when the mouse sat still
  - Re-track settings for one re-track only (job.settings), frames with no position (job.blank), broken frame times rebuilt
  - Retrieval: the last 2 s of each tone counted from the tone start (same as the Plot tab and the shocks in training)
  - Upload again without the raw .avi; Re-track one worker per session
  - Tracking setup help: tracking area on the floor only, Animal filter set with the mouse on the platform
  - Self-test speed-ups: preflight, only, group times

This folder is never edited. A fix = a new version number.
The rig syncs from here: My Projects\FCXD Pipeline\FCXD_SVv1\dev\sync_installed\sync_to_installed.ps1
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


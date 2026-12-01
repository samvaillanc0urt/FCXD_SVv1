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

## FCXD_Plot_SVv1 1.0.4 (2026-11-30)

```
version:   1.0.4 (2026-11-30)
released:  2026-11-30 16:57
checks:    174/174 R2020b (release_1.0.4_2020b.log), checkcode 0
installed_check: pass R2020b, R2026a (plot_install_check 7/7 each, beside core v1.7.4)
sha256:    8d174b074b08a4b8da17ec120c81b2582fea6fb7e5fccfd234bff363dbe66f22
bytes:     900096
new:
  - Zone buttons per behavior (Sam picked look A, greyed out): Time to first freeze, Speed, Distance, Pokes and Rewards (# and #/min), and Shocks avoided are All zones only, with Platform and Reward greyed
  - The tab keeps the zone you last picked and shows it again on the next behavior that allows it
  - How it is calculated says why the buttons are greyed
  - Dev checks follow the D: move to D:\FCXD_App_Development; new check_zone_rules

This folder is never edited. A fix = a new version number.
Install: double-click FCXD_Plot_SVv1.mlappinstall (MATLAB R2020b or later). FCXD_SVv1 v1.7.0+ then shows a Plot tab.
```


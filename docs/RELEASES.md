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

## FCXD_Plot_SVv1 1.1.4 (2026-12-05)

```
version:   1.1.4 (2026-12-05)
released:  2026-12-05 13:55
checks:    329/329 R2020b (release_1.1.4_2020b.log, now with check_preference 16/16); check_phot_conflict 8/8; checkcode 0
installed_check: plot_install_check 7/7 R2020b (core 1.7.4, 1.7.5); phot_in_core_check 4/4 R2020b (1.7.4, 1.7.5); R2026a not run (its -batch in-core check stalls on Cajal since 12-04)
sha256:    eb975f7cccddca88acc61c8abe97b998bff71d2897038d6f12231e0b5e8c7299
bytes:     3778570
new:
  - Behavior: a PREFERENCE section, five pages. Platform vs reward (%) and Place preference (%), the reward zone minus the platform (Gongwer et al. 2026 Cell Fig 1K-L, Sam's pma_extractor_SVv12 Reward Preference)
  - Behavior: Reward, tone vs ITI (%), Tone preference (%) (reward zone in each tone minus in its ITI), and Platform, tone vs ITI (%)
  - Behavior: the paired pages show two bars per day and group with a line per mouse, and Show numbers lists both numbers; the preferences have a y axis below 0 with a 0 line, Y max caps both ends

This folder is never edited. A fix = a new version number.
Install: double-click FCXD_Plot_SVv1.mlappinstall (MATLAB R2020b or later). FCXD_SVv1 v1.7.0+ then shows a Plot tab.
```


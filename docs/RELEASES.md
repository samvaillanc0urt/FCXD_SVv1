# Releases

The installers are attached to this repo's GitHub Releases. Each one below is the release note written when it was
released (never edited afterwards). Older versions are kept with the lab.

## FCXD_SVv1 1.7.9 (2026-12-17)

```
version:   1.7.9 (2026-12-17)
released:  2026-12-17 15:48
selftest:  827/827 R2020b in three parts, same app code: T1-T30 550/550 (v179_full), T31 8/8 (v179_t31), T32-T52 269/269 (v179_tail), D:\FCXD_App_Development\FCXD_SVv1_selftest
installed_check: pass R2020b, R2026a
sha256:    284b3c7adac08b90797178e8c9ed0c318240308fa7ac883895ae2b78786a882e
bytes:     81880754
new:
  - Camera Reconnect keeps looking for the camera for up to 10 s, and says "no camera found" instead of "package missing"
  - The Camera light turns red when no live picture comes in for 2 s, and green again when it returns
  - The ID folders checkbox sits to the right of the Experiment ID hint
  - The QuickTrack "too small for Min size" label holds still in the top-left corner, shown only after 1 s with no mouse tracked
  - Test runs (test1_<ID>) stay out of the activity-maps PDF

This folder is never edited. A fix = a new version number.
The rig syncs from here: Materials & Methods\PMA Software\FCXD Pipeline (FCXD development on some PCs)\FCXD_SVv1\dev\sync_installed\sync_to_installed.ps1
```

## FCXD_Plot_SVv1 1.5.4 (2026-12-17)

```
version:   1.5.4 (2026-12-17)
released:  2026-12-17 16:25
checks:    full suite R2020b 496/496 in 18 checks, 0 errors (release_154_20261217.log); checkcode 0; the suite ran on this tree before the version line was set to its release form, nothing else changed
installed_check: pass R2020b 7/7 and R2026a 7/7, beside core v1.7.8
sha256:    739a4e3d6e12ee595084ae4df5d0785dc71c0a2c115cb2540cbd0b0f70c65ecc
bytes:     3723524
new:
  - Preference: the Bins cell on Platform vs reward and Tone vs ITI picks WHICH tones go into every number, buttons 1-3 / 4-6 / 7-9 that toggle, several at once, default 1-3 (the published comparison's tones); it used to change nothing there
  - Preference: each tab keeps its own bins, and both of a tab's plots use them; bins stop at tone 9, and with every bin on nothing is filtered
  - Preference: Place preference and Tone preference are renamed "... timecourse", and their Bins cell is cut to Each tone and 3 tones (3 tones default), the rest greyed
  - Fixed: the top toolbar, where moving Show each mouse into the Days panel in 1.5.3 had slid every later control one column left, so Avoidance vs reward's Compare, X and Y menus landed on Show numbers
  - Fixed: a toggle button with a ValueChangedFcn, which R2020b does not have and which stopped the Plot tab opening there (never in a released version; check_plot_tab now fails on it)

This folder is never edited. A fix = a new version number.
Install: double-click FCXD_Plot_SVv1.mlappinstall (MATLAB R2020b or later). FCXD_SVv1 v1.7.0+ then shows a Plot tab.
```


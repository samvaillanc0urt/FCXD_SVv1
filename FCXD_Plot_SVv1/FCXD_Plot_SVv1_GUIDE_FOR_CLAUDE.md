# FCXD_Plot_SVv1: guide for Claude (read before changing the add-on)

The Plot tab of FCXD_SVv1, as a separate app with its own VERSION, installer and GUID (Sam, 2026-11-19: "unless you
install this feature, you won't have it on FCXD_SVv1"). Hand-off and history:
`Materials & Methods\PMA Software\FCXD Pipeline\FCXD_Plot_SVv1\HANDOFF.md` (was `My Projects\FCXD Pipeline\...` until
Sam moved it on 2026-11-29). Master code: this folder (`Claude Projects\Materials & Methods\PMA Software\FCXD_Plot_SVv1`;
until 2026-11-29 `Claude Projects\PMA_Software\FCXD_Plot_SVv1`).

## Contract with FCXD_SVv1 (API 1)
- The core (v1.7.0+) calls `fcxd_find_addon('FCXD_Plot_SVv1', FCXD_SVv1.PLOT_API)`: on the path, else installed as a
  MATLAB app (its folder is added with genpath), else the folder next to the core's (`Apps\FCXD_Plot_SVv1` beside
  `Apps\FCXD_SVv1`, or `Materials & Methods\PMA Software\FCXD_Plot_SVv1` in dev). Found + same API -> a Plot tab.
- `FCXD_Plot_SVv1.attach(host, info)`: info.dataDir, coreVersion, isBusy (recording), say (core log).
  `onShown`, `onHidden`, `openRoot`, `delete`. Bump `API` only when this contract changes (then the core too).
- GUID `b3fe1eac-fed7-4e68-affd-ac3a27337189`: never change (MATLAB replaces the installed app by it).

## Sam's rules for this tab (all 2026-11-20)
- **Calculate only on click** ("protect cpu usage for the ongoing experiment"): Open folder lists only
  (`fplot.load_experiment(root, [], 'none')`); a change of behavior/day/bins/zone/mice only lights Calculate;
  Calculate reads the days that view needs (`load_experiment(root, [], days)`) and computes one view. Visual changes
  (colours, each mouse, numbers) redraw from `obj.V`. Never compute on open, on show, live, or while recording.
- From FCXD_Plot_SVv1.0.2 (Sam, 2026-11-26): a view calculated since the folder was read comes back with no Calculate
  when its choices are picked again (`obj.Views` by `viewKey`; forgotten on a re-read or new sessions; not while
  recording). "How it's calculated ↗" (Sam's pick A, its own window) explains the plots shown with `fplot.explain`:
  every sentence restates a rule in the code, so a rule change means a text change there too (its header lists where
  each rule lives). Sam's writing rules apply to that text (no colons, semicolons or dashes; Oxford comma).
- Zones: Platform | Reward | All zones (= whole box). Day: each day or All days (the Days panel's boxes since 1.0.3).
  Numbers hidden behind a button.
- From FCXD_Plot_SVv1.0.4 (Sam, 2026-11-30: "think about each behavior and whether it is possible to separate the plots
  by reward and platform ROIs, or whether they should only be All zones"; his look A, greyed out, and "this looks good"
  on the per-behavior table, `Graphics\Explainers - FCXD Plot\zone_rules_mockup_1_per_behavior (2026-11-30).png`):
  `fplot.metric_list` field `allZonesOnly` = Time to first freeze, Speed, Distance, Pokes and Rewards (# and #/min),
  Shocks avoided. For those `zoneRule` shows All zones, `syncControls` greys Platform and Reward, `view_data` gives one
  All zones row whatever is asked, and `fplot.explain` says why. `needsZone` items (Freezing where, the PLACE items)
  grey All zones as before. The tab keeps the zone Sam clicked (`ZonePick`, and `ZonePlace` = his last Platform or
  Reward) and shows it again on the next behavior that allows it. Check: `dev\check_zone_rules.m`.
- From FCXD_Plot_SVv1.0.1 (Sam, 2026-11-21): Day also offers "All habituation days" (Hab*) and "All conflict days"
  (Train* + Retr*, not Test/Ext), after the single days, All days last; a group with no day is left out
  (`FCXD_Plot_SVv1.dayGroups`). Calculate shows a progress line in the status line: bar, percent, Stop, then
  "Step k of 4 · what" (1 look for new sessions, 2 read session folders by day and mouse, 3 calculate per tone by
  day, 4 draw). Stop or a recording starting ends it at the next folder/panel; the old plots and numbers stay
  (`obj.V` is replaced only after step 4 starts); the line then says where it stopped. Choices changed during
  Calculate snap back; `ProgressLog` keeps every step line of the last run.
- From FCXD_Plot_SVv1.0.3 (Sam, 2026-11-29: "i want the day dropdown menu to be check boxes to i can select as many or
  as few as i want to plot"; his pick A of three mock-ups): the Day menu is gone; a **Days panel** on the left,
  between Behavior and Mice, has a box per day (habituation days | the others) and Hab / Conflict / All / None
  buttons that tick the old menu's groups. `obj.Sel.days` = the ticked days; `obj.Sel.day` = their name (All days, a
  group, one day, or "TrainD1, TrainD4, and Retr"), used by `viewKey`, the numbers' title and `fplot.explain`.
  `setView('day', name)` still works (ticks the name's days); `setView('days', {...})` ticks a list. Days are always
  in experiment order, whatever order they were ticked in. Every day is ticked when a folder opens; the same folder
  again keeps the ticks. One day = layout A, several = layout C. No day ticked: Calculate says "Tick at least one day."
  A day none of whose sessions can be read (old FCXD app rig files) is left out with a note (`view_data`), and Notes
  gives each session's reason (`read_session`'s second output).
- Also in FCXD_Plot_SVv1.0.3 (Sam, 2026-11-29, one release with everything; pictures in `Graphics\Explainers - FCXD
  Plot\plot_tab_v103_*`):
  - **(#/min) items** under every count (Freezing bouts, Entries, Pokes, Rewards): count / window minutes; a bin and a
    day = events / minutes (`per_tone`'s weights, `bin_mean`), never the mean of rates.
  - **Silent tones during habituation** (Days panel, ticked by default; greyed when no Hab day is ticked): on Hab days
    the %, (#/min) and Speed items pool tone k + ITI k (`windows` kind 'pooled'), the same value in both rows; counts,
    Bout length, Distance and the Time to items stay apart. Hab area shaded with a "silent tones: ..." tag, dashed line
    with hollow dots, hatched bars. Words: "silent tones", never "no tones" or "sound".
  - **Hab baseline band** (Days panel, ticked by default): per mouse the mean of its Hab days, then mean +- SEM per
    group, behind the other days in time course and bars. Calculate reads the Hab days for it even when they are not
    ticked ("not plotted" in the label). Greyed when it would change nothing.
  - **Y max** (Behavior panel): one top for every axis, view only, kept per behavior in `SettingsDir\y_max.json`;
    points above it = brown triangles with their value (`draw_view` capMarks). Empty = automatic.
  - **Mouse names**: `fplot.mouse_name` writes the number at the end with 2 digits (Fib.PMA_1 = Fib.PMA_01), used by
    `parse_id` and `read_session`. No data renamed.
  - **Telling the mice apart**: each mouse its own line style + marker by its place in the Mice panel
    (`fplot.mouse_style`, pma_extractor's order; key pictures in `icons\mouse_styles`, made by
    `dev\make_mouse_style_icons.m`); the Mice panel shows a box and a key button per mouse. A click on the key or on a
    line highlights that mouse (orange #d35400, 1.8 pt, named; others #c4c4c4 0.7 pt in their own styles; its bar dots
    orange); again or the plot background clears. View only; kept across behaviors; cleared by another folder.
  - Checks: `dev\check_hab_features.m` on `D:\FCXD_App_Development\FCXD_Plot_SVv1_dev\testdata_hab` (in
    `run_plot_checks`; the D: dev folders moved into `D:\FCXD_App_Development` on 2026-11-30).
- Groups: control (sham/control/ctrl) first, Control Grey; experimental colours picked from his palette with a
  menu whose names sit on their own colours; kept by group name (`Documents\MATLAB\FCXD_Plot_SVv1`).
- Row icons = his PMA epoch icons, pairs from his lab meeting slides (`fplot.row_icon`); accent colour pickable.
  Originals and the colour versions are made in `Graphics\Data Graphics\PMA epoch icons\Source\`; `icons\` here holds
  copies. Never redraw them.
- Look = his pma_extractor_SVv12: faint mice, mean '-o' + SEM band 0.14, bars 0.72 with dots, y floor -2.2 %,
  full day names, bolt after Train days. Save figure = vector PDF 11 x 8.5 in (`draw_view(..., 'print')`, printed with
  the page pinned; keep print-page text plain ASCII).

## Data
- Reads `<experiment>\<Day>\<session>\quicktrack\*_live_quicktrack.mat` without recursion (re-tracks from FCXD_SVv1
  v1.7.1 write the same file; old ones sit in `quicktrack\outdated\`, never read). The folder may be called
  `QuickTrack` from v1.7.1 (Windows ignores case). Since 2026-11-21 older sessions are renamed to `QuickTrack` too
  (Sam: "everywhere"; `rig_data_moves\rename_quicktrack_to_QuickTrack.ps1`), the D: test copy included. MATLAB's
  `dir` returns the folder in the pattern's case, so `fplot.data_stamp` is the same before and after a rename (no
  false "new sessions").
- Traps handled in `fplot.read_session`: runs paired by camera stamp; mouse from the folder name; two runs per folder
  (most tones); zones by inpolygon; reward log stamp within 5 s. From 1.0.3: a saved `fps_measured` outside 45-55 fps
  (Fib.PMA_06 TrainD1: 17346.727) or none (converted HabD files) is replaced by 49.972, and a wrong saved rate also
  drops that file's frame times (pokes and rewards then go by the rate); an empty `session_info.started` is NaN; old
  FCXD app rig files (no cueframes / NumFrames) give no run and a reason for Notes.

## Checks (R2020b), in `Materials & Methods\PMA Software\FCXD Pipeline\FCXD_Plot_SVv1\dev\`
(A path with `&` in it never goes inside a `matlab -batch "..."` string: `cd` there first, or build it with fullfile in
a script.)
`check_plot_tab` (pieces + the Calculate flow), `check_engine`, `check_metrics`, `check_experiment`, `check_shell`,
`check_hab_features`, `check_zone_rules`, all through `run_plot_checks` (preflight, a time per check); the core's T31
(`fcxd_selftest_v170`). They read the D: test copy and write only under
D:\FCXD_App_Development\FCXD_Plot_SVv1_dev\checks.

## Build and release
`dev\build_plot_installer.m` (R2020b) -> `FCXD_Plot_SVv1.mlappinstall` here; install check `dev\plot_install_check.m`;
release folder `Materials & Methods\PMA Software\FCXD_Plot_SVv1 releases\v<x.y.z>\` (RELEASE.txt, never edited). A
release needs Sam's OK.
- Version name (Sam, 2026-11-20): written joined to the app name, FCXD_Plot_SVv1.0.0 (never "FCXD_Plot_SVv1 1.0.0"),
  and from the next release the module shows that string (title bar, the tab's version label). App name, folder and
  GUID stay FCXD_Plot_SVv1. `Admin\Memory\version-naming-convention.md`.

## Install
- Install by **opening the installer file** (double-click `FCXD_Plot_SVv1.mlappinstall` in File Explorer; MATLAB
  opens and asks to install). No code typed into MATLAB: Sam, 2026-11-20, "i dont really like that you open matlab
  and have to write code into it. you didn't used to do this". Never `matlab -batch` either: on the rig (2026-11-20)
  a `-batch` install copied the files but did not register the app (`matlab.addons.installedAddons`), so
  `matlab.apputil.run` said "Unable to find add-on"; on wd2la the same `-batch` install did register (difference not
  known). Updates to an app that is already installed can be file copies (FCXD_SVv1's `sync_to_installed.ps1`;
  the add-on has no such script yet). Any update, the add-on's too: only while MATLAB is fully closed (wait, or ask
  Sam to close it; never close it yourself), then Sam opens MATLAB and the app as usual. No reopen step (Sam,
  2026-11-20: "Yes, stop it" to typing into MATLAB; picked "Sync with MATLAB closed").
- When Claude installs: open the installer file with a command (`Start-Process` on the `.mlappinstall`, which
  Windows treats as a double-click). No mouse, no typing into MATLAB (Sam, 2026-11-20: "ok good"). Not tried yet:
  whether MATLAB then shows an Install confirm box; if it does, Sam clicks it.
- After a real install: `dev\plot_real_install_check.m` (fcxd_find_addon step 2 + Calculate from the installed
  folder). Run it with the real prefdir: MATLAB lists installed apps only there (a sandbox `MATLAB_PREFDIR` lists 0),
  so the check writes nothing and never opens the core's window.

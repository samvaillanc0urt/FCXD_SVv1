FCXD_Plot_SVv1 - the Plot tab for FCXD_SVv1
=============================================
Version: FCXD_Plot_SVv1.1.4 (2026-12-05); see FCXD_Plot_SVv1.VERSION.

What it is
  Behaviour plots from the Run tab's live QuickTrack data, in the look of Sam's pma_extractor report.
  A separate app: install it and FCXD_SVv1 (v1.7.0 or later) shows a Plot tab. Without it, FCXD_SVv1 has
  Design and Run only. It also opens on its own: APPS > FCXD_Plot_SVv1.

Using it
  1. Open folder... : pick the experiment folder (<experiment>\<Day>\<session>\quicktrack\). Inside FCXD_SVv1
     it opens the "Record to" folder by itself. Opening only lists the days, mice and groups. The "?" beside it
     says which folder to pick, and the empty plot area shows the folder template. A Day or session folder picked
     by mistake gets a button that opens the experiment folder above it.
  2. Pick a behavior (left), tick the Days to plot (left, as many or as few as you like; Hab, Conflict = training +
     retrieval, All, or None tick a group at once), Bins (each tone / 3 tones / all tones), and the Zone (Platform,
     Reward, All zones). A behavior whose number doesn't depend on where the mouse is (Time to first freeze, Speed,
     Distance, Pokes, Rewards, Shocks avoided) shows All zones only, with Platform and Reward greyed out.
  3. Click Calculate. Only then are the needed days read and that one plot calculated. Changing a choice lights
     Calculate up again; new days are read in by Calculate, never on their own and never while recording.
     While it runs, a bar shows how far it is and which step (1 new sessions, 2 reading, 3 calculating, 4 drawing).
     Stop ends it; the plots shown stay as they were.
  4. Show numbers: the table under the plots (Copy, or Copy numbers for every table).
     Save figure: a vector PDF (edit in Illustrator) or a 300-dpi PNG.
  Habituation: "Silent tones during habituation" (Days panel) pools each silent tone with its ITI for the percent,
  per-minute and speed behaviors; "Hab baseline band" shows the habituation mean behind the other days.
  With only habituation days ticked (and the box ticked), every behavior pools tone k + its ITI in one row, a
  banner says so, and All zones shows the platform and the reward zone as two rows (from 1.1.3).
  Preference (from 1.1.4), five pages, each paired page above its difference:
  - Platform vs reward (%): the percent of each window on the platform (light bar) and in the reward zone (full bar),
    a line joining each mouse's two, Tone ON and Tone OFF rows (Gongwer et al. 2026 Cell Fig 1K-L, left).
  - Place preference (%): reward zone % minus platform %, Tone ON and Tone OFF rows (Cell Fig 1K-L, right, and the
    Reward Preference of pma_extractor_SVv12), timecourse and day bars.
  - Reward, tone vs ITI (%): the percent of the tones in the reward zone (light) and of the ITIs after them (full).
  - Tone preference (%): for each tone, reward zone % in the tone minus in the ITI after it, one row.
  - Platform, tone vs ITI (%): the same as Reward, tone vs ITI, on the platform.
  The two preferences are differences of percents (60% minus 20% = 40), so their y axis runs below 0 too, with a
  dashed 0 line; Y max caps both ends. All five are All zones only. Show numbers lists both numbers per mouse and day
  on the paired pages.
  Y max (Behavior panel): one top for every plot of that behavior, kept for next time; empty = automatic.
  Each mouse has its own line style and marker (the key is beside its name in the Mice panel); click a name or a
  line to show that mouse in orange, again to clear.
  Groups (sham / tms in the session ID or the <group>_<Day> folder): control first in Control Grey; each
  experimental group gets a colour from the palette menu next to it. Icon colour: the accent of the row icons.
  Both are remembered in Documents\MATLAB\FCXD_Plot_SVv1\.

Photometry (from FCXD_Plot_SVv1.1.0)
  The Behavior | Photometry switch at the top shows the fiber photometry instead of the behaviour plots. Days and
  Mice stay as they are; the Behavior panel becomes the Event panel.
  1. Drop the TDT recordings (the block folders, any name) into the Day folders, next to the session folders.
     The view pairs each one with its session: the same mouse (Synapse's Subject) and a start within 15 min.
     Recordings under a minute are false starts and are not used. Nothing is moved or renamed.
  2. Pick an event (tone onset on vs off the platform, shocked vs avoided, platform entry, platform exit, reward
     entry, reward exit, reward given, poke (each with a row during tones and a row between tones), freezing onset
     and end, or one mouse's whole session), the Tones and When menus, and the windows (trace, baseline, AUC; your
     defaults are filled in). Click Calculate.
  3. Each row is one side of the event, with your PMA epoch icon for it on the left (in the Icon colour picked in
     the Behavior view), and each column a day: group mean +- SEM of each mouse's mean trace, then the AUC
     per mouse across days. On Hab days no tone plays: the column says "silent, no tone plays" and a muted speaker
     sits on the tone line. With only habituation days ticked, an entry or exit event pools each silent tone with
     its ITI, and its rows are the platform and the reward area. A mouse clicked in the Mice panel is orange here
     too (its trace and its AUC dot). The baseline (grey) and the AUC (blue) are thin strips along the bottom of
     each panel. Drag a strip (or one of its ends) to move it;
     the plot is calculated again when you let go, and the Windows boxes follow. Each day's panel keeps at least
     about 9.6 px per second of trace (Sam's HabD1-3 size); more days than fit scroll left to right, with the AUC
     column staying put. Show numbers drops a table under the plots (each mouse's AUC and its trials by day, with
     mean, SEM, and n; Copy). The Y axis boxes (min, max) under
     the Windows boxes zoom every trace panel; empty = automatic, and each event keeps its own. Trials opens each mouse's trials
     as heatmaps. How it's calculated says the rules. Copy numbers and Save figure work as in the Behavior view.
  The maths are those of PMA_photometry_complete_SVv1 (415 fit, z-score to the baseline, AUC), and the clocks are
  lined up on the tone marks. Every recording opens with a sharp spike, so its first 3 s are never used. Whole
  session starts after them, and a trial that starts in them, or before the recording started, is left out (Notes
  says how many). The TDT MATLAB SDK comes with FCXD_SVv1. Cleaned signals are kept in
  %LOCALAPPDATA%\FCXD_Plot_SVv1\photometry_cache (never in the data folders).

TMS (from FCXD_Plot_SVv1.1.3, the TMS section of the Photometry event menu)
  1. After the aiTBS or sham sessions, make a folder whose name starts with TMS (TMS, TmsD1 ...) in the experiment
     folder, next to the Day folders, and drop the day's TDT recordings straight into it. A folder with only a TMS
     day opens straight in Photometry, TMS train.
  2. Each mouse's recordings go in time order: two recordings are Session 1 and Session 10, any other number
     Session 1, 2, 3 ... Tick the TMS mice in the TMS day panel under the menu (the rest are Sham); the ticks are
     kept for that experiment and day. A mouse in the Mice panel counts only when ticked there.
  3. TMS train: each train is a trial from 2 s before to 8 s after its start, z-scored to -2 to 0 s, with AUC 0 to
     4 s and AUC 2 4 to 8 s (strips you can drag), one panel per session, the pulses as ticks along the top, and the
     AUC column with both windows and a line joining each mouse's sessions. Whole session: each recording z-scored
     to the 5 s before its first train, the trains as thin lines, and the AUC of that baseline and of each 2-min bin.
  The maths are those of Photometry_Analysis_TMS_SVv8 (the TMS pulses are found on L_Li, or whichever store looks
  like the aiTBS pattern), with two changes: the recording's first 3 s are never used, and the 415 fit is done in
  double precision. Checked against his own v8 run on 8 recordings (2026-12-05): train and pulse times exact, each
  mouse's AUCs within 0.00001.

Files
  FCXD_Plot_SVv1.m   the window / tab        +fplot\          reading, numbers, drawing
  +fphot\            the Photometry view (finding and pairing recordings, clocks, events, trials, AUC, drawing)
  icons\             Sam's PMA epoch icons (and palette\ colour versions)
  colour_palette.json  Sam's palette (copy)   FCXD_Plot_SVv1_GUIDE_FOR_CLAUDE.md  for whoever changes the code

FCXD_Plot_SVv1 - the Plot tab for FCXD_SVv1
=============================================
Version: FCXD_Plot_SVv1.5.4 (2026-12-17); see FCXD_Plot_SVv1.VERSION.

What it is
  Behaviour plots from the Run tab's live QuickTrack data, in the look of Sam's pma_extractor report.
  A separate app: install it and FCXD_SVv1 (v1.7.0 or later) shows a Plot tab. Without it, FCXD_SVv1 has
  Design and Run only. APPS > FCXD_Plot_SVv1 opens FCXD_SVv1 straight on its Plot tab without starting the rig
  (FCXD_SVv1 1.7.6 or later; Design or Run then asks before the rig starts), or switches an open FCXD_SVv1 to
  Plot. With an older FCXD_SVv1 it opens the Plot window on its own (from 1.3.1).

Using it
  1. Open folder... : pick the experiment folder (<experiment>\<Day>\<session>\quicktrack\). Inside FCXD_SVv1
     it opens the "Record to" folder by itself. Opening only lists the days, mice and groups. The "?" beside it
     says which folder to pick, and the empty plot area shows the folder template. A Day or session folder picked
     by mistake gets a button that opens the experiment folder above it.
     While it lists the folder a bar shows how far it is (Day folder by Day folder, the sessions found so far, and
     Stop). A Day folder that takes over 2 s adds a grey line: Box is fetching the folder lists from the cloud, slow
     the first time only. Hover over the folder name (or the TMS day menu) for the whole path (from 1.2.0).
  2. Pick a behavior (left), tick the Days to plot (left, as many or as few as you like; Hab, Conflict = training +
     retrieval, All, or None tick a group at once), Bins (each tone / 3 tones / all tones / Session), and the Zone (Platform,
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
  Preference (from 1.1.4), four pages, each paired page above its difference:
  - Platform vs reward (%): the percent of each window on the platform (light bar) and in the reward zone (full bar),
    Tone ON and Tone OFF rows, a line joining each mouse's two (Gongwer et al. 2026 Cell Fig 1K-L, left).
  - Place preference timecourse (%): reward zone % minus platform %, Tone ON and Tone OFF rows (Cell Fig 1K-L, right, and the
    Reward Preference of pma_extractor_SVv12), timecourse and day bars. Above 0 = more reward, below 0 = more platform
    (its y axis says so, from 1.5.1).
  - Tone vs ITI (%): the percent of the tones in a zone (light) and of the ITIs after them (full), the platform's row
    above the reward zone's (from 1.5.1; from 1.5.2 it replaces the two one-zone pages, Reward, tone vs ITI and
    Platform, tone vs ITI, which are gone from the menu).
  - Tone preference timecourse (%): for each tone, % in the tone minus % in the ITI after it, the platform's row and then the
    reward zone's. Habituation days are left out of it and of Tone vs ITI's right-hand plot (from 1.5.3): no tone
    played then, so there is no tone vs ITI difference and no habituation baseline for them (from 1.5.1, before that the reward zone alone; the rows swapped in 1.5.2 to match Tone vs ITI).
    Above 0 = more during the tone.
  The paired pages name each bar under it, then the group in its color under its two bars, then the day, as
  pma_extractor_SVv12 does (from 1.5.1).
  Which tones (from 1.5.4): on Platform vs reward and Tone vs ITI the Bins cell holds three buttons, 1-3, 4-6 and
  7-9, saying which tones go into every number on that page. Several can be on at once, at least one stays on, and
  the default is 1-3, the tones the published comparison used. Each page keeps its own choice, and both of its plots
  always use it. The bins stop at tone 9, so on a longer day the later tones are in the page only when every bin is
  on. The page and Notes name the tones used. The two timecourse pages keep Bins as Each tone or 3 tones (3 tones by
  default), which is how their x axis is grouped, so they draw every tone.
  The right-hand plot is the same on a paired page and on its difference page (from 1.5.2): the same number per mouse
  and day, the mean of the per-tone differences, on the same axis, drawn as one bar per group per day with a dot per
  mouse, SEM, a line at 0, the group's name under each bar and the day above it. Place preference goes with Platform
  vs reward, and Tone preference with Tone vs ITI, so either page can be read against the other.
  A habituation day keeps its own hatched bar there, on the shaded slot, and the habituation mean runs behind the
  other days as the baseline band (from 1.5.2; before that a pooled day was left off the index).
  On the paired bars themselves a habituation day on a tone vs ITI page has no tones to tell apart, so its two bars
  become one hatched bar of the pooled window, labelled "pooled", and Notes names those days (from 1.5.1). On
  Platform vs reward that day keeps both of its bars, hatched, because the platform's percent and the reward zone's
  still differ over the pooled window (from 1.5.2).
  The two preferences are differences of percents (60% minus 20% = 40), so their y axis runs below 0 too, with a
  dashed 0 line; Y max caps both ends. All four are All zones only. Show numbers lists both numbers per mouse and day
  on the paired pages.
  Learning (from 1.5.1): Avoidance vs reward plots one measure against another, a dot per mouse per day, each day in
  its own panel. The Compare menu holds five ready-made pairs (avoidance against reward seeking, time on the platform,
  how fast it gets there, the tone against the ITI, freezing), and the X and Y menus hold all fourteen measures, so
  any two of them can go on the axes. Every measure is one the Behavior menu already calculates, read over the whole
  day. Your pick is kept for next time.
  Normalize conflict days to habituation (Days panel, from 1.5.3): each mouse's own habituation mean becomes its 0,
  so the days show the change from it, on the timecourse, the day bars, each paired bar against its own part's level,
  and the right-hand plot. It is the same number the Hab baseline band is drawn from. A mouse with no habituation day
  is left out of it and Notes says so. Greyed out where there is no habituation baseline: Tone preference, Tone vs
  ITI, and Avoidance vs reward.
  Show each mouse sits in the Days panel too, under those boxes (it was in the top toolbar until 1.5.3).
  Y max (Behavior panel): one top for every plot of that behavior, kept for next time; empty = automatic.
  Each mouse has its own line style and marker (the key is beside its name in the Mice panel); click a name or a
  line to show that mouse in orange, again to clear.
  Groups (sham / tms in the session ID or the <group>_<Day> folder): control first, in Control Grey until you pick
  another; every group, control groups included, has its own colour menu (from 1.5.3). The menu lists the palette's
  colours and folds every grey into one "Greys" row that opens the family beside it, dark to light. Icon colour: the accent of the row icons.
  From 1.3.2 each mouse has one group for the whole experiment, in every view: its group on the TMS day (the Tms /
  Sham folders there, or the TMS mice ticked), else the group of its first conflict day that names one
  (tms_TrainD1 ...). So the habituation days, which name no group, are split by group too. A Day folder that names
  another group for that mouse is a mismatch: the status line says so, Notes lists each one, and the mouse is
  plotted in its TMS-day (or first) group.
  Both are remembered in Documents\MATLAB\FCXD_Plot_SVv1\.
  Shock review (from 1.4.0, with FCXD_SVv1 1.7.8): a shock you called avoided or shocked yourself in the Run tab's
  Review window (saved in the session's QuickTrack\shock_review.json) counts your way in Shocks avoided and in the
  Photometry view's Shocked / Avoided. Shocks you didn't change keep the computer's call. Open the folder again to
  pick up a review made after it was opened.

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
     Tone onset also has a Shock menu (from 1.5.1): All tones, Shocked, or Avoided. It splits the tones the same way
     Shocked vs avoided does, so the two agree, and habituation days drop out when it is not All tones.
  3. Each row is one side of the event, with your PMA epoch icon for it on the left (in the Icon colour picked in
     the Behavior view), and each column a day: group mean +- SEM of each mouse's mean trace, then the AUC
     per mouse across days. On Hab days no tone plays: the column says "silent, no tone plays" and a muted speaker
     sits on the tone line. On a tone-aligned event the tone's line is named, and the shock is two dashed lines
     named "shock" (from 1.5.1), read from that day's own tone and shock lengths, so a day with no shocks
     (habituation, retrieval) is left unmarked. With only habituation days ticked, an entry or exit event pools each silent tone with
     its ITI, and its rows are the platform and the reward area. A mouse clicked in the Mice panel is orange here
     too (its trace and its AUC dot). The baseline (grey) and the AUC (blue) are thin strips along the bottom of
     each panel, each with its name inside in white (smaller as the strip narrows, left off when it can't fit;
     from 1.3.0). Drag a strip (or one of its ends) to move it;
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
  1. After the aiTBS or sham sessions, make a folder with TMS in its name (TMS, TmsD1, or Sam's
     PVFP_TmsSham_SV_Aug25_photometry) in the experiment folder, next to the Day folders, and drop the day's TDT
     recordings into it, straight in or in folders named Tms1, Tms10, Sham1, Sham10 (from 1.2.0). With those names,
     each mouse's TMS or Sham and Session 1 or 10 come from them, and the TMS mice come ticked. tms_TrainD1 and the
     like are PMA days (the group), never a TMS day. A folder with only a TMS day opens straight in Photometry,
     TMS train.
  2. Each mouse's recordings go in time order: two recordings are Session 1 and Session 10, any other number
     Session 1, 2, 3 ... Tick the TMS mice in the TMS day panel under the menu (the rest are Sham); the ticks are
     kept for that experiment and day. A mouse in the Mice panel counts only when ticked there.
  3. TMS train: each train is a trial from 2 s before to 8 s after its start, z-scored to -1.5 to -0.5 s, with AUC
     0 to 8 s and AUC 2 0 to 4 s (Sam's defaults from 1.3.0; v8 used -2 to 0, 0 to 4 and 4 to 8), all strips you can
     drag. AUC 2 has its own lane just above the others, so the two windows show their span even where they overlap.
     Each session's trace is followed by its own AUC panel (AUC and AUC 2 by group, TMS vs Sham rank-sum above),
     Session 1 then Session 10 (from 1.3.0; before, one AUC column for both). The pulses are ticks along the top.
     Whole session: each recording z-scored to its baseline (from 1.3.1 the default is -70 to -10 s from the first
     train; v8 used the 5 s before it), the trains as thin lines, the x axis to 11 min (from 1.3.1), and the AUC of
     that baseline and of each 2-min bin. From 1.3.0 the Baseline row of the Windows panel sets it, in s from the
     first train; tick the box after it to add a second segment (default 600 to 660 = just after the trains), pooled
     with the first into one mean and SD. A recording without the whole window is left out, and Notes says why (on
     Sam's PVFP day 3 of 8 recordings keep only 66-67 s before the first train, so -70 leaves them out). The
     baseline strips look like the events' (from 1.3.1). The Days panel folds away while a TMS event is shown (the
     TMS day panel picks the recordings).
  4. AUC in Whole session: for each recording, the area under its z trace (not the smoothed one) over each 2-min bin
     from the first train (0-2 ... 8-10 min), in z times s, so a bin's AUC is 120 s times the mean z in it. BL is
     the same area over the baseline window(s); it is about 0 by design, since z has mean 0 there. A bin the
     recording doesn't fully reach is left empty. Bars are the group mean and SEM across mice, dots the mice.
  5. TMS train binned (from 1.4.0, called Binned until 1.5.1): the trains of TMS train (the same trials and windows),
     in bins of 1, 2, or 5 minutes from the first train (the Bins menu, 2 min to start). A lone pulse well before the
     regular trains is left out, as in Whole session. Each session is a row of panels (group mean and SEM of each
     mouse's mean of those trains), then the AUC and AUC 2 windows across the panels on the right, a dot per mouse.
     Show numbers, Copy numbers, and Save figure have each mouse's number in each panel.
     First 10 trains (from 1.4.0) is one trace like Whole session: each recording z-scored once to its own Baseline
     row (-70 to -10 s from the first train to start), from 5 s before the baseline to just after the 10th train.
     Gray bands are the trains, numbered, and blue strips each train's AUC window. The chart on the right (from 1.5.1)
     has a bar for each train, the group mean and SEM in the AUC window, a dot per mouse. Show numbers and Copy numbers
     have each mouse's AUC (0-8 s) and AUC 2 (0-4 s) for each train, measured on that trace.
     Both have the TMS pulses as blue lines along the top of each panel (from 1.5.1), one line per burst, or per
     second or third burst when the lines would run together.
  6. The Measure menu (from 1.4.0; TMS train, TMS train binned, First 10 trains): what every bar and dot shows for
     the AUC and AUC 2 windows. Area (AUC), as before; Peak and Trough, the highest and lowest point of the mouse's
     mean trace in the window (z); Area below 0, that mean trace's area under 0 (z times s, 0 or less). Changing the
     measure or the bins only redraws, no Calculate.
  7. Two recordings of one mouse in the same Tms / Sham folder (a false start, then the session): the longest is
     used and Notes names the other (from 1.4.0; before, both were kept as Session 2 and 3).
  The maths are those of Photometry_Analysis_TMS_SVv8 (the TMS pulses are found on L_Li, or whichever store looks
  like the aiTBS pattern), with two changes: the recording's first 3 s are never used, and the 415 fit is done in
  double precision. Checked against his own v8 run on 8 recordings (2026-12-05): train and pulse times exact, each
  mouse's AUCs within 0.00001.

DeepLabCut instead of QuickTrack (from FCXD_Plot_SVv1.2.0)
  QuickTrack stands in for DeepLabCut because DLC takes so long to run. To use DLC tracks instead, put each
  session's DLC .csv either in its session folder (where DeepLabCut saves it, <video name>DLC_..._filtered.csv) or
  in a "DLC Data" folder in the experiment folder (all of them together; each is paired with its session by the
  camera_YYYY-MM-DD_HH-MM-SS in its name). A Tracking switch (QuickTrack | DeepLabCut) then shows in the top bar,
  kept per experiment. DLC uses the Mid-Back point (likelihood 0.6 or more), the Run tab's saved zone outlines, and
  QuickTrack's own speed and freezing rule (the same numbers as QuickTrack on the same points, checked). A session
  without the track picked uses the other one, and Notes says so. With two DLC files, the _filtered one is used.
Old FCXD app sessions (from FCXD_Plot_SVv1.2.0)
  Sessions recorded with the old FCXD app (rig file without zones, no QuickTrack, e.g. Sam's 2026-08-20 PVcre
  experiment) are read through BehaviorDEPOT's <session>_analyzed folder, as Sam's BehDEPOT_Analysis_SVv5 does:
  Mid-Back from its smoothed track, its zone outlines, its freezing call, and px per cm from Params.mat. Tones,
  shocks, and the reward clock come from the rig file. Checked on 6 PVcre TrainD1 sessions against Sam's own
  Analysis_DT files: each tone's freezing the same, its platform and reward time within 0.4 points.
Your own day tags (from FCXD_Plot_SVv1.5.0, with FCXD_SVv1 1.7.8)
  A Day folder can carry any day tag typed in the Experiment ID, e.g. OFT\Mouse_01_OFT_SV_Dec9\ or
  tms_EZM\Mouse_01_tms_EZM_SV_Dec9\ (letters and digits, starting with a letter, the part just before the
  initials and the date). Such a folder counts as a day when a session inside it carries its tag, so folders like
  outdated\ or videos\ next to the Day folders are left alone. With any such day, the days go in the order their
  first sessions were recorded (the camera start in the file names); FCXD days alone keep Hab, Train, Retr order.
  A day tag gets no FCXD meaning: no yellow bolt, and no Retrieval stand-in shocks (Shocks avoided shows nothing
  on a day without shocks). A day without tones (an open field day, say) is plotted with Bins: Session, the whole
  recording as one window, one point per mouse per day; it works on any other day too. The other Bins go tone by
  tone, so they leave such a day out and say so. Shocks avoided, In zone at tone start, and the tone vs ITI
  behaviors stay tone by tone. Mouse, group, and day come from the ID's parts that FCXD_SVv1 1.7.8 saves in the
  session file, while the folder still has the ID's name; otherwise from the folder name, by the same rule.
  Sessions recorded with "Folders from the ID" turned off sit straight in Record to, so Plot can't read them as
  they are. Picking that folder says so, and the folder template shows the layout to move them into.

Files
  FCXD_Plot_SVv1.m   the window / tab        +fplot\          reading, numbers, drawing
  +fphot\            the Photometry view (finding and pairing recordings, clocks, events, trials, AUC, drawing)
  icons\             Sam's PMA epoch icons (and palette\ colour versions)
  colour_palette.json  Sam's palette (copy)   FCXD_Plot_SVv1_GUIDE_FOR_CLAUDE.md  for whoever changes the code

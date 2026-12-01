FCXD_Plot_SVv1 - the Plot tab for FCXD_SVv1
=============================================
Version: FCXD_Plot_SVv1.0.4 (2026-11-30); see FCXD_Plot_SVv1.VERSION.

What it is
  Behaviour plots from the Run tab's live QuickTrack data, in the look of Sam's pma_extractor report.
  A separate app: install it and FCXD_SVv1 (v1.7.0 or later) shows a Plot tab. Without it, FCXD_SVv1 has
  Design and Run only. It also opens on its own: APPS > FCXD_Plot_SVv1.

Using it
  1. Open folder... : pick the experiment folder (<experiment>\<Day>\<session>\quicktrack\). Inside FCXD_SVv1
     it opens the "Record to" folder by itself. Opening only lists the days, mice and groups.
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
  Y max (Behavior panel): one top for every plot of that behavior, kept for next time; empty = automatic.
  Each mouse has its own line style and marker (the key is beside its name in the Mice panel); click a name or a
  line to show that mouse in orange, again to clear.
  Groups (sham / tms in the session ID or the <group>_<Day> folder): control first in Control Grey; each
  experimental group gets a colour from the palette menu next to it. Icon colour: the accent of the row icons.
  Both are remembered in Documents\MATLAB\FCXD_Plot_SVv1\.

Files
  FCXD_Plot_SVv1.m   the window / tab        +fplot\          reading, numbers, drawing
  icons\             Sam's PMA epoch icons (and palette\ colour versions)
  colour_palette.json  Sam's palette (copy)   FCXD_Plot_SVv1_GUIDE_FOR_CLAUDE.md  for whoever changes the code

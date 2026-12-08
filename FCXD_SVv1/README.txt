FCXD_SVv1 - fear conditioning + reward rig app (rebuild of FCXD_Reward_PMA)
=======================================================================

START
  Install: double-click FCXD_SVv1.mlappinstall (in this folder), once per PC and
  again for each new version (it replaces the old one). Then MATLAB -> APPS tab ->
  FCXD_SVv1. Saved presets live in Documents\MATLAB\FCXD_SVv1\presets, so
  re-installing never deletes them.
  Or straight from a code folder (e.g. Box\Claude Projects\Materials & Methods\PMA Software\FCXD development\source\FCXD_SVv1):
      addpath('<that folder>')
      FCXD_SVv1                  (real rig)
      FCXD_SVv1('simulate')      (no hardware needed)

NEW COMPUTER / SHARING WITH A LAB MEMBER
  Send the whole FCXD_SVv1 folder (or just FCXD_SVv1.mlappinstall: it holds the
  whole folder except the Arduino IDE). Everything else FCXD_SVv1 uses is inside
  it (third_party\: Psychtoolbox sound, ffmpeg, TDT SDK, and the Arduino IDE for
  uploading the reward sketch; reward_sketches\: the reward Arduino programs).
  What the other computer needs, from its own MATLAB license. This is the whole
  list, in the order MATLAB's own installer shows it, so you can tick them off
  while you scroll (SV, December 2, 2026, at Sam's request):
    - MATLAB R2020b or newer (older ones get a clear message and stop)
    - Image Acquisition Toolbox (rig)
    - Image Acquisition Toolbox Support Package for Point Grey Hardware (rig;
      Add-Ons > Get Hardware Support Packages; it installs the camera driver)
    - Image Processing Toolbox
    - MATLAB Support Package for Arduino Hardware (rig; Add-Ons > Get Hardware
      Support Packages)
    - Parallel Computing Toolbox (optional, faster QuickTrack)
    - Signal Processing Toolbox
    - Statistics and Machine Learning Toolbox
  You don't have to remember this: FCXD_SVv1 checks on start. A yellow banner
  says what is missing, the Rig panel shows Fix... next to the part that can't
  work, and "Setup check" (Rig panel) lists everything with "How to get it".
  In the Command Window, fcxd_requirements prints the same list with links.

EACH SESSION
  1. Record to = the experiment folder (e.g. D:\FCXD_data\2026-11-10_Fiber.PMA).
     Copy to Box = where copies go after each session (empty = no copy, v1.5.5).
     "Include raw .avi" also copies the large raw video. Big upload can
     overlap next recording and drop frames or crash.
  2. Type the Experiment ID: Subject_group_Day_Initials_MonDD, e.g.
     PVFP_01_tms_TrainD1_SV_Nov10 (group sham/tms optional: without one, the mice
     are plotted as one group, "All mice"; Launch says so). The line under
     it shows the folder it will use: <root>\<group>_<Day>\<session>\.
  3. Presets (baseline 80 s, 9 x 30-s tones at 4000 Hz, ITI 80-150 s, post 80 s):
       Habituation  tone sound OFF: silent tones (TTLs, timeline, info bar still mark them)
                    reward schedule Every poke
       Training     sound on, 2-s shock in the last 2 s of every tone
                    reward schedule Variable interval
       Retrieval    sound on, no shock, reward schedule Variable interval
       Test run     36 s rig check (v1.5.3): baseline 10 s, 2 x 10-s tones, sound on,
                    2-s shock in the last 2 s of each, 1 s between tones, post 5 s;
                    reward schedule Every poke
     Test runs without data: name the ID test1, test2, ... (v1.5.4). They need no
     subject or day, go to <data folder>\test_runs\test1\ and are never copied to Box.
     "Reward schedule" (under "Tone sound on", v1.4) is what the reward Arduino
     does: Every poke (600 ms pump at each new beam break) or Variable interval
     (the original VI sketch: 1 to 99 s intervals, 600 ms pump, 5 s timeout).
     The presets set it. See REWARD ARDUINO below.
     "Tone sound on" (under the presets) is the switch the presets set; the
     Volume slider (Rig panel) is the loudness when sound is on. Both control
     only this app's sound, not the Windows volume. "Test 1 s" always plays at
     the slider's volume. The Launch check says SOUND IS OFF when it is.
     Silent tones (sound off or volume 0, v1.5.6): the .mp4 info bar and the
     live bar draw them hollow on the timeline, and the tone pill shows an
     amber outline that says SILENT instead of lighting up TONE.
     "Save as preset" stores your own (including the sound switch).
  4. Run tab: check the ROIs (pre-drawn from last session). Add ROI opens a
     menu (v1.5.9): Platform / Reward / Port, each with Rectangle / Oval /
     Point by point (drawing starts right away), or "Other (type a name)...".
     Confirm ROIs. (If you forget, Launch shows a check window.)
     Empty box photo (v1.5.11; was "Snapshot"): press it with the box empty, before
     the mouse goes in. The view flashes and shows "Empty box <check> 18:52" until
     the next Launch, which saves <ID>_empty_box.png (full camera resolution) in the
     session's quicktrack\ folder (v1.6.9; before that, the session folder), copied
     to Box with quicktrack\, and session_info.empty_box in the .mat.
     Not required; the start box says yes (time) / no. It is the background that
     live tracking will use (next).
  5. Launch Experiment -> confirm. STOP ends it safely at any time.
  6. When it says "Experiment complete", start the next one right away.
     The video is compressed in the background ("Video jobs" box).

ANALYZE TAB: removed in v1.7.0 (Sam, 2026-11-19: "get rid of the analyze tab and start working fresh on
the plot tab")
  Live tracking in the Run tab now gives every session its QuickTrack data, and the Plot add-on (below)
  works from that. The old Analyze tab (offline QuickTrack / DLC -> pma_analyze, Sort into folders, Draw
  ROIs for old sessions) and its code (PMA_Analysis\ and the fcxd_* helpers) are archived, unchanged, in
  Materials & Methods\PMA Software\FCXD development\FCXD_SVv1\archive\Analyze + Plot tabs (v1.6.8, 2026-11-19)\, and v1.6.9 (the
  last version with it) is in Materials & Methods\PMA Software\FCXD development\releases\FCXD_SVv1 releases\v1.6.9\.

LIVE TRACKING (v1.6.0, BIOBSERVE-style, built on QuickTrack)
  Before Launch, on the live picture (Run tab > Tracking setup):
    1. Empty box photo with the box empty (a 0.5-s burst = the tracking background).
    2. Put the mouse in. Move the sliders until only the mouse is red in the filter
       view: Threshold, Animal filter, Min size, Max speed, Smoothing.
    3. Optional: Draw tracking area (click around the floor); paint areas black
       with the Square / Circle brush (any size; Erase, Clear) so they are never
       tracked; Calibrate = click both ends of the 7-cm platform edge -> px/cm
       (saved as rois.px2cm for the analysis). Test 10 s = mouse found %.
    Settings stay for the next session, like the ROIs.
  During the session: MidBack (green) + head (white) dots on the live picture, the
  last 10 s as a trail, and tiles under the camera: time in each ROI (platform by
  MidBack, reward/port by head), track length, speed, freezing (where + per tone).
  "Whole track" (ROI bar): the whole session so far in the freezing-map style
  (blue = start, red = end, squares = freezing); it stays after the session.
  Freezing = PMA_Analysis's centroid rule (speed < 0.52 cm/s, bouts >= 0.9 s). The
  head direction and live freezing are previews; the final numbers come from the
  analysis. Saved: quicktrack\<video>_live_QuickTrack.csv (+ .mat), the exclusion
  mask <ID>_exclude_mask.png, session_info.live_tracking.
  Analyze tab (removed in v1.7.0): QuickTrack used the session's <ID>_empty_box.png as the background and
  <ID>_exclude_mask.png when they were in the session folder (older sessions: as before).

v1.6.1 (2026-11-13, Sam's rig findings on v1.6.0)
  - Tracking setup: press Square or Circle and the large view shows the Empty box
    photo (a still). The brush outline, at the brush size, is the cursor; drag to
    paint black (never tracked), Erase to take paint off. Press the shape again for
    the live picture. Draw tracking area and Calibrate also draw on the photo;
    Calibrate also works BIOBSERVE's way: drag along the 7-cm edge and let go.
    The line under the views shows the pointer position over the picture. (v1.6.0's
    brush did nothing on the rig; the picture is now an axes, like the ROI view.)
  - ROI editing: the camera view keeps every pixel (it went half size).
  - Pop out works while recording. If the camera falls more than 2 s behind
    (100 frames not yet written), the Pop out window closes itself and the log
    says so: the recording comes first.
  - The CPU line says "nothing compressing" (was "no video running", which read as
    "not recording"), and "recording" during a session.
  - While recording, the camera picture is never faded: full resolution, full
    contrast. (v1.6.0 greyed it with the other controls, and a greyed picture is
    drawn see-through, so the ROI-edit view under it showed: its last still, often
    the empty-box photo, and the filled ROI shapes.) ROIs while recording: thin
    outlines and small name labels, no fills. Whole track while recording: the
    track is see-through and the picture is not washed; the 10-s trail is thin
    and see-through; the MidBack / head dots are bigger with a dark ring. After
    the session, Whole track is the freezing-map style, as before.
  - No more flicker or "photo at Start" in the Run view: the ROI-edit view under
    the sharp view now shows ROI shapes only as outlines and gets the same finished picture
    (track, outlines, labels; every 10th frame, quarter size), so when the busy PC
    misses a paint of the sharp view, the same picture shows (v1.6.0 showed the
    frame from the moment of Start or the end, with filled ROIs, before Start,
    during and after a session).
  - Live bar end time: the planned length (exact, the ITIs are drawn at Start);
    only if the session runs past it does the end move, to the time so far. v1.6.0
    stretched it to +15% at 98% of the plan (22:43 planned showed as 25:36).
  - Preview (Rig panel) during a recording only shows the Run tab. In v1.6.0 it
    restarted the camera, which stopped writing the video to disk.
  - Live tiles: % of time can't go over 100 any more (v1.6.0 showed 3085% after the
    camera's clock restarted near the end of a session).
  - Video jobs line: "Background jobs pause by themselves if the PC gets busy or
    the camera falls behind."
  - Video jobs: the blank button is "Clear jobs..." (new experiment). It asks first,
    then removes only the finished rows; no files are deleted. Failed and waiting
    jobs stay. Their notes move to work\jobs\cleared, so they stay gone.
  - The raw .avi goes to <Record to>\<group>_<Day>\og_large_vids (test runs:
    test_runs\og_large_vids), next to that day's sessions.
  - No more _preprocess_work in the data folders: video-job scratch files go to
    %LOCALAPPDATA%\FCXD_SVv1\work\<job> on this PC and are deleted when the job is
    done (kept if it failed, for Retry). The Video jobs list is read from
    %LOCALAPPDATA%\FCXD_SVv1\work\jobs, whichever Record-to folder the videos came
    from. Old _preprocess_work folders are left as they are.

v1.6.2 (2026-11-13, Sam's picks and requests from the rig)
  - Live tiles (pick A), 7 under the camera: PLATFORM (MidBack), REWARD (HEAD) and
    PORT (HEAD): time and % . entries . "n tone . n ITI" (an entry counts where it
    starts; tone = inside a CS window, CS+ or CS-; ITI = all other time, baseline
    and post hold too); TRACK in cm . mouse tracked % ("found" before); SPEED now
    . average; FREEZING as before (places with no freezing are left out); SHOCKS
    AVOIDED k/n: a finished shock counts as avoided if the MidBack is in the
    platform ROI on every tracked frame from shock on to shock off; if tracking
    lost the mouse during it, it shows as "?" and counts neither way. Each zone
    tile's title is in the colour of the ROI drawn for it. The live track .mat and
    session_info.live_tracking also get trackCm and shocksAvoided.
  - Tracking setup (pick C, BIOBSERVE's way): 3. TRACKING AREA: Rectangle or
    Ellipse, press, drag and let go on the empty-box photo; Full picture = none.
    4. MASK: the Square / Circle brush (paint black = never tracked). 5. SCALE:
    Calibrate (drag along the 7-cm edge).
  - Whole track while recording (pick B): 2-px line, half see-through, picture at
    full contrast; after the session the freezing-map style, as before.
  - Session panel: Record to + Disk line, Experiment ID + its hints, Copy to Box +
    its hint each sit close together; the tone box is as tall as its tab needs
    (Tone 1 field, Pulse 2, FM 3); the Session box ends at its content and Rig
    sits right under it.
  - The raw .avi checkbox moved to Video jobs, under "Upload to Box right after
    each session": "Also upload the raw .avi to Box (large, ~50 GB per session)".
    In Box the raw .avi goes to <Copy to Box>\<group>_<Day>\og_large_vids, like
    <Record to>\<group>_<Day>\og_large_vids on the rig; the rest to the session.
  - During a session: Compress now, Upload now, Pause and the CPU bar stay active.
    Uploads now also wait while Pause is on or the camera is > 100 frames behind
    (compressing already did).
  - Version label: "FCXD_SVv1.6.2 (13Nov2026)".

v1.6.3 (2026-11-13, Sam: "it would be great if the panels could be resized manually")
  - Four grey drag bars: between the left column and the tabs, between the tabs and
    the right column, between Session and Rig, and between Run and Video jobs.
    Press, drag, let go; the pointer turns into a resize arrow while dragging.
    Double-click a bar for its default size (left 390 px, right 500 px, Session as
    tall as its content, Run 290 px). Sizes are kept on this PC for the next start.
    Limits: the tabs keep at least ~600 px; no panel can be dragged to nothing.
    A Session box dragged shorter than its content scrolls.
  - The Plot tab still uses the whole window (the side columns and bars fold away)
    and the dragged widths come back when you leave it.
  - The bars work while recording (it only changes the screen).

v1.6.4 (2026-11-13, Sam's requests and two rig bugs)
  Recording safety
  - Video jobs (compressing and uploading) wait for the WHOLE recording ("Auto: waits
    while recording") and go on 10 s after the session ends. Rig bug Fib.PMA_02: 41
    frames were never written while the last session's job read its 50-GB .avi from the
    same disk. The app writes recording:false when a session ends.
  - "Finishing the session" box (Sam's pick C) from the camera stop to the finished box:
    bar, steps (done / now / next), "Waiting m:ss of up to 2:00". No new frame for 15 s:
    says what would be lost, Keep waiting (default) / Save now without them. Also after
    STOP. The finished box says plainly how many frames are missing and that the cue
    frames are the 50-fps estimate (PMA_Analysis corrects them).
  - Camera view no longer flips to the blocky copy under it when the PC is busy: a
    second sharp view sits under the first; the two never get a new picture at the same
    moment (the visible view shows 3 of 4 pictures).
  - No reward during a shock (Sam: "do not count pokes or pumps (or run the pump) when a
    shock is happening. that is likely the mouse jumping into the area in surprise"): the
    reward Arduino's start line (D10 -> its pin 10) goes LOW just before each shock and
    HIGH right after, so reward_fcxd.ino neither pumps nor logs the beam during it. No new
    sketch needed. Times: session_info.reward_hold. A mouse still in the port when the
    shock ends is logged as in the port at that moment.
  Video
  - Live tracking bar UNDER the picture in _preprocessed.mp4 (Sam's pick A + C, same
    file): the 7 Run-tab tiles as they were at each moment, plus platform time and
    freezing along the session. Video jobs box "Live tracking bar under the video" (on).
    Only for sessions tracked live. 640 x 664 = 76 + 480 + 108; QuickTrack and
    pma.rois_for_video know the new height.
  - Top timeline like live: planned tones/shocks dim until they happen, pokes and pumps
    appear as they happen.
  Live tracking
  - quicktrack\<video>_track_freezing_map.png: the track + freezing on the empty-box
    photo, freezing-map style, with the ROIs and the session's numbers.
  - Track length: a step counts once the MidBack is > 0.5 cm from the last counted point
    (a still mouse's wobble no longer adds length; ~96-98% of walking kept, 2 real videos).
  - Speed and freezing use the distance over the last 0.25 s (PMA_Analysis's 13-frame
    average): live freezing now within 0.3 points of PMA_Analysis's on 2 real videos.
  - No head point (Sam: "wrong almost the entire time"): every zone is scored by the
    MidBack; the tiles read REWARD / PORT. Draw reward/port ROIs to cover the body.
  - Shocks avoided: tracking lost during a shock = shocked ("1 lost = shocked");
    "?" only if the mouse was never tracked around it.
  - Live track line 30% (was 50%), 10-s trail 35%.
  - Confirm ROIs also takes the empty box photo (the bar's Empty box photo button is
    gone; Tracking setup keeps its own). If something mouse-sized is in the box it asks:
    keep the earlier photo (default) / take it anyway / cancel.
  Video jobs panel
  - Pause jobs + Resume jobs (Resume also starts videos waiting to compress or upload;
    Compress now / Upload now are gone).
  - CPU bar = the whole computer, Task Manager's counter. Jobs still pause only for the
    OTHER programs' CPU (> 70%), and resume after 10 s calm.
  - Shorter pause messages ("Auto: camera 52 frames behind"), and auto-paused jobs
    resume when the camera is < 75 frames behind (was < 25, never reached on the rig).
  - VERSION reads "x.y.z (in progress)" while being built (release system).

v1.6.5 (2026-11-13, Sam's pick B for the Tracking setup sliders; camera write rate)
  - Each FILTER slider: a "?" that opens what it does under it (one at a time, the "?"
    turns blue), an Auto button, and its value in real units: grey levels, % of floor,
    cm2, cm/s, s (px "(not calibrated)" before Calibrate).
  - Auto: Max speed (100 cm/s) and Smoothing (0.1 s) at once from the scale and frame
    rate. Threshold, Animal filter and Min size watch 10 s of the live picture with the
    mouse in ("10 s..." on the button) and set the slider from the mouse: Threshold =
    30% of how much darker the mouse is than the floor (at least 3 x camera noise + 2),
    Animal filter = half the mouse's drop as a share of the floor, Min size = a quarter
    of the mouse. No mouse seen: says so and changes nothing. Autos pressed within a
    minute share one look. Dragging a slider afterwards overrides it.
  - Threshold now moves the real threshold, in grey levels. Before, it set K (x the
    camera noise, ~1 on the rig), and the fixed 10 grey levels always won, so the slider
    did nothing. The value shown is the one used.
  - "Setup | Confirm" (was Setup | Run); the hint says "Then Confirm".
  - The Analyze tab's QuickTrack (removed in v1.7.0) used the session's own slider settings, so offline
    and live tracking matched (sessions tracked live; others as before).
  - Rig panel, Camera row: the disk speed the raw video needs (37 MB/s at 1024 x 768,
    49.97 frames/s, MB = 2^20 bytes like the disk Test); while recording the speed it is
    really written at, red if slower.
  - "Starting the experiment" box (Sam's pick A), from OK in the Start box until the
    session clock runs: bar and steps (Tones ready, Reward Arduino, Camera with the video
    file open, Live tracking ready, Starting together). The camera is started and sending
    pictures BEFORE the session clock, so the clock, the TTLs, the sync pulses and the
    timeline start together (Sam's Fib.PMA_04 start: the bar showed the old session's
    9/9 50 10, went blank, showed 22:30, then 21:10 with the old 50/10, then 0/0, and
    the clock ran while the camera restarted). The bar now shows the exact plan with
    zeros at once and 0:00 until everything starts. If a step fails or the camera sends
    no pictures for 10 s: the step in red, why, Retry / Cancel; its files go to
    failed_start_<time>\ in the session folder. STOP during the start cancels it.
  - One empty box photo per experimental day (Sam): Confirm ROIs takes it only if
    today's Day (TrainD1, ...) has none yet, then all that day's sessions use it, also
    after the app is restarted (kept in %LOCALAPPDATA%\FCXD_SVv1\empty_box). A new Day
    needs a new photo; until then live tracking is off. QuickTrack setup's own button
    still retakes it.
  - "Tracking setup" is now "QuickTrack setup" (Sam: distinct from DLC tracking).
  - Tracking area: Rectangle | Ellipse | Edit | Delete. Edit: drag a corner to resize,
    drag inside to move. Delete: no area (whole picture), draw a new one any time.
  - QuickTrack setup also opens while recording, with only the MASK brush (Sam: paint
    the spot the tracking sticks to, on the fly). The tracker uses the new mask from
    the next picture on; the times are in session_info.live_tracking.maskChangedAt.
  Added 2026-11-16 (Sam's Fib.PMA_04: "something is definitely wrong"):
  - The lit corner by the reward port was blind to QuickTrack. The Animal filter asked the
    mouse to be 60% darker than the background at that spot, and under the light the
    background is white (255; the floor is ~83), so only the mouse's unlit back half
    counted and the track never reached the port. The reference is now capped at the
    floor's typical brightness (median background inside the tracking area). Live AND
    offline QuickTrack (Sam: "Live and offline"); 'CapRef', false = the old rule.
  - PORT is "under construction" (Sam: keep the port ROI for analysis once a nose point
    works; for now show "under construction"). The port ROI is still drawn, saved and
    scored by the MidBack as in v1.6.4. Not shown: the Run tab's PORT tile and the video's
    stats bar tile read "under construction"; the port is left out of where the freezing
    happened and "FREEZING now on ..."; the track map's text says "port: under
    construction". Saved: quicktrack\*_live_quicktrack.mat keeps the port's MidBack
    numbers, marked not valid (QT.zoneOff and QT.readouts.notValid = {'port'}).
    FCXD_SVv1.PortNumbers = true brings the numbers back. REWARD is unchanged.
  - Live view while recording: 12-25 pictures/s, evenly spaced. It rises while the
    tracker keeps up (each tick takes few frames out of memory) and drops back when
    frames pile up, never under 12, so the tracker gets every frame (Sam: "ridiculous
    lag frame rate"; ~30 pictures/s asked ~1.2 s of work per second on wd2la). The log
    says the real rate after each session ("Live view while recording: n pictures/s").
    To raise the limits: FcxdCamera.m, LivePicHz (the floor, 12) and LivePicHzMax (25).
  - Auto's 10-s look measured the mouse with its blurred rim and cable (2 x its size on
    the self-test's synthetic mouse): now the body only (within 2%).
  - Reward schedule follows the Experiment ID's Day (Sam: "for habituation, use the every
    poke reward schedule, but for retrieval and training use variable interval. set as
    defaults"): HabD -> Every poke, TrainD / Retr -> Variable interval, test runs -> Every
    poke. Typing the ID sets it (a log line says so); the Reward schedule dropdown or a
    preset can still change it afterwards. The start box shows the schedule.
  - CPU bar: busy time x clock speed, capped at 100 (it sat at 100% on the idle lab PC).
  - Launch needs QuickTrack setup confirmed while live tracking is on (Sam: "you shouldnt be
    able to run without hitting confirm if quicktracking is on. when you confirm for one
    session it should stay confirmed for all sessions after"). Press Confirm once; it is
    saved with the rig settings. Launch also says so while QuickTrack setup is open.
  - Launch stops when Copy to Box is the Record to folder (or inside it): the upload copied
    every file onto itself and the job said "failed" after compressing (rig, 2026-11-16).
    A WARNING line in the start box when Record to or Copy to Box already ends in the ID's
    Day (the app adds that folder itself: ...\TrainD2\TrainD2).
  - Same Experiment ID as a session already in its folder: a question first (Cancel by
    default): recording again replaces its cue frames, empty box photo and sound files.
    It suggests the s2 ID for a second session the same day (e.g. ..._TrainD2s2_...).
  - A "QuickTrack" checkbox before QuickTrack setup (Sam: "for if we want to use quicktrack at
    all. sometimes not"): off = sessions without live tracking, and Launch asks for no
    Confirm or empty box photo. Saved with the settings.
  - ROIs: confirm them once; they stay confirmed for the next sessions (also after a
    restart) until you change them (Sam: "when i confirm it the first time, thats enough").
    "Check the ROIs" at Launch only appears when they are not confirmed.
  - The Day's first empty box photo: with live tracking on and no photo for today's Day,
    Launch asks: Take the photo now (box empty, with the mouse check) / Launch without
    live tracking / Cancel. That photo serves every session of the Day.
  - Rig bug: Launch -> "Check the ROIs" -> "Looks right - start" could lock the app
    (Confirm ROIs asked about the mouse in the main window behind the check window).
    The check window now closes first, then Confirm ROIs asks.

WINDOW (v1.5.10, Sam's pick B)
  Left: Session, with Rig under it (one line per device; Setup check sits next
  to Help & pins). Middle: Design / Run (+ Plot with the add-on, v1.7.0). Right (500 px): Run on
  top, Video jobs below, Re-track under it (v1.7.1). Opens full screen on a 1080-line screen or bigger.
  The camera always records the full picture (old FCXD's crop buttons are gone).
  Run panel (pick C): Launch / STOP, one status line (Ready / Recording /
  Complete / Stopped / Error + "0:12 of ~0:36 . 612 frames . 4 rewards"; camera
  warnings in red), then the log. The reward schedule is logged at the start.

RUN TAB (called "Live" before v1.4)
  Live bar on top of the camera: timeline with the planned tones/shocks
  (dim until they happen; ITIs are drawn at session start), pokes (blue)
  and pumps (green) as they happen, pills that light up (TONE, SHOCK, POKE,
  PUMP), trial / pokes / pumps / time.
  Camera (v1.5.8): full resolution, up to ~30 frames/s, ROI outlines drawn in.
  While you add or edit ROIs it switches to the editable view, and back after
  Confirm ROIs / Done editing. If the camera falls behind while recording, the
  picture slows down for 10 s (the recording comes first). "Pop out" opens
  MATLAB's own camera window (old FCXD's Preview PG, full 50 frames/s).
  v1.5.9: the picture no longer jumps between two heights (frames are padded
  to the view's shape), and it goes back to the live image when a session ends.
  The Video line keeps the final count ("Video: 1822 frames, all written").

RAW VIDEOS (v1.7.3, Sam 2026-11-21: "i want one og_large_vids folder for all my experiments, and within that a
folder for the experiment with suffix "_og_large_vids" which has them all in folders seperated by the day")
  The raw .avi goes to <the folder holding the experiment>\og_large_vids\<experiment>_og_large_vids\<Day>\,
  e.g. D:\Data\og_large_vids\09-11-2026_Fiber.PMA_og_large_vids\sham_TrainD1\. Box the same, next to the
  Box experiment folder ("i want this on box and on the videos recorded to the computers drive"). Older
  places (og_raw_vids in the experiment, v1.6.9-v1.7.2; og_large_vids in a Day folder, before v1.6.9) are
  still looked in, so older sessions keep working. Old videos are moved with
  Materials & Methods\PMA Software\FCXD development\rig_data_moves\move_raw_videos_to_og_large_vids.ps1 (preview first).
  The window title and the start-up window show the version joined to the name: FCXD_SVv1.7.3.

RE-TRACK (v1.7.1, Sam 2026-11-20: "re-runs videos through quicktrack and the ROIs that have already been
recorded, but the quicktracking messed up")
  Run tab, right column, under Video jobs (pick A; drag the bar above it to make it taller; v1.7.3: it starts
  at 400 px and Video jobs takes the rest, Sam: "make the video jobs window smaller and the rerun quicktrack
  window bigger"). Add sessions...
  lists an experiment's sessions with how much was tracked live and how often the mouse was found (red =
  under 90%); pick some (or "Pick the red ones"), Re-track. Each runs in its own MATLAB in the background,
  faster than live, with that session's own ROIs, exclusion mask, tracking settings and the Day's empty box
  background (the live tracker, every frame; fcxd_retrack_session). The old QuickTrack files move to
  QuickTrack\outdated\before re-track <date>\ (nothing deleted); then the session's video job runs again as
  "Upload again" (map with the video's bars, QuickTrack\ to Box, the activity-map PDF).
  How many at once: the top line reads this PC's cores and memory (a guess) until Speed test measures it
  (~2-3 min, on the queued sessions' raw videos, nothing saved): the most at once that each still tracks at
  least 1.5x live. Never while a session records: they wait from Launch until it has ended. Hold does the
  same by hand; Stop stops the selected one (nothing written). Raw .avi when it is on this PC, else the .mp4.
  WATCH (v1.7.3, Sam 2026-11-21: "i want to see these videos being tracked at faster speed in the live view tab
  ... a stop button so i can adjust the tracking settings and run it again"): pick ONE session in the list,
  Watch. It is re-tracked here, in the Run tab: the video plays in the camera view with the track and the
  mouse, the tiles and the bar above follow it. Under the video (pick A): the timeline (click = go there),
  Stop, Play, Speed 1x / 2x / Max, Save track, Discard / Close, "Settings from here..." and "Back to session's
  settings". Settings from here: Stop, click back to where the tracking went wrong, press it, change the
  sliders / mask / area in Tracking setup (on that frame), Back: from that frame on the video is tracked again
  with them (a coloured segment on the timeline; this session only, the rig's settings stay as they were).
  Save track (at the end) = like a background re-track: old files to QuickTrack\outdated\, the new track,
  map and numbers (QT.retrack.how = 'watch', .segments, .settingsList), then Upload again. Not while a
  session records; Launch and Preview wait until Watch is closed.
  Folders: QuickTrack\ (v1.7.1, Sam: "can the quicktrack folder be called QuickTrack"); older sessions keep
  quicktrack\ (Windows ignores the case). QuickTrack\ also holds <ID>_empty_box_frames.mat (v1.7.1), the live
  tracker's own background, so a re-track gives the live track back exactly.

PLOT TAB (v1.7.0: a separate add-on, FCXD_Plot_SVv1)
  Sam, 2026-11-19: "unless you install this feature, you won't have it on FCXD_SVv1 app". The Plot tab is
  the FCXD_Plot_SVv1 add-on, with its own version and installer, so it can be updated or shared on its own.
  - Not installed: no Plot tab (and no message).
  - Installed: a Plot tab after Design and Run. Opening it shows the add-on with the "Record to" folder
    (the experiment folder with the Day folders). Session and Rig fold away while it is open and come back
    on the other tabs (rig and video-job status: top right). Locked while a session is recording.
  - An add-on made for another FCXD_SVv1 version: the tab shows one line saying so, no plots.
  How the app finds it (fcxd_find_addon.m): already on the MATLAB path, installed as a MATLAB app (APPS), or
  in a folder named FCXD_Plot_SVv1 next to this app's folder. The add-on's own README says what it plots.
  The old Plot tab (v1.5-v1.6.9: the Extraction app with Behavior / Photometry / Export) is archived with the
  Analyze tab (see ANALYZE TAB above).

WHAT GETS SAVED (<root>\<group>_<Day>\<session>\)
  <ID>_<date>_<time>.mat                 same variables as FCXD + session_info
                                         + rois (ROIs in camera and .mp4 pixels)
                                         + cueframes, NumFrames
                                         session_info.frame_times = time of every
                                         video frame; session_info.sync = TDT sync
                                         pulses (see TDT SYNC)
  <ID>_reward_data_<date>_<time>.txt     same format as the old Data Logger
  <session>_csp_cue_frames.csv (+us/csm/laser)  same files as calcCueFrames,
                                         but from the real frame times (the camera
                                         runs ~49.973 fps, not 50: frame/50 drifts
                                         ~0.7 s late by the end of a session)
  <ID>_camera_<date>_<time>.avi          raw video (uncompressed, ~50 GB per 25 min)
  <video>_preprocessed.mp4               made by the background job: 640x480 +
                                         76-px info bar on top (style A2)
  csp.wav / csm.wav                      the sounds that were played
  Background job, in order: compress -> check every frame is in the .mp4 ->
  move the raw .avi to <root>\<group>_<Day>\og_large_vids (kept, never deleted;
  test runs: <root>\test_runs\og_large_vids; v1.6.1, before that <root>\og_large_vids) -> copy
  _preprocessed.mp4 .mat .txt .csv .wav (+ raw .avi if ticked) to
  <Copy to Box>\<group>_<Day>\<session>\.

VIDEO JOBS PANEL (v1.5.5)
  Compress right after each session  on (default): the .mp4 is made as soon
                     as a session ends. Off (v1.5.10): the row says "waiting to
                     compress" until you press Compress now.
  Upload to Box right after each session (v1.5.10)  on (default): the copy to
                     Box follows the compression. Off: the row says "waiting to
                     upload" (mp4 made, frames checked, raw moved) until you press
                     Upload now. Greyed out until Copy to Box is set. Test runs
                     are never uploaded.
  Compress now / Upload now  start every video waiting for that step.
  Pause / Resume     pauses or restarts running jobs at any time (next to the CPU
                     meter). The recording itself is never affected.
  Auto-pause         the job also pauses by itself while other programs use
                     more than 70% CPU, or while the camera is more than 100
                     frames behind; it resumes after 10 calm seconds.
  CPU meter          CPU used by everything except the video job.
  Video look         Info bar on top (default) or Camera only (no bar). The
                     raw .avi never gets a bar: it stays the original recording.
  More video options size, codec, quality (CRF), speed (preset), read limit.
                     Reset to defaults = 640x480, H.265, CRF 24, veryfast, 1.5.
                     Quality and read limit (v1.5.9): pick a preset or type a
                     number (CRF 0-51, read limit 0-20, 0 = no limit).
  Done rows (v1.5.9) the message lists the steps: check mark = done, dash =
                     skipped, e.g. "mp4, 1822/1822, raw, - Box" for a test run.
  Job states (v1.5.7) queued -> compressing (message says "+ adding info bar"
                     or "camera only, no info bar") -> verifying -> archiving ->
                     uploading (% = bytes copied into the Box folder; Box Drive
                     then uploads to box.com on its own) -> done.
  Browse buttons     always open on the Desktop (v1.5.7).

WHY RAW VIDEO
  It gives the most margin. FCXD's Motion JPEG recording does keep up at
  50 fps on this PC when it writes to D: with nothing else loading the PC
  (tested Nov 9 2026). The Nov 9 frame loss (mice 4 and 5, from trial 9 on)
  came from recording into the Box folder while Box was uploading ~140 GB,
  plus a stuck MATLAB using a full CPU core. Raw writing needs almost no
  CPU, so it tolerates that kind of load better, and stopping is instant
  (no "saving video" wait).
  The data folder must write at 45+ MB/s. The app tests this (Disk line).
  Recording straight into Box works only if Box keeps up; better: record to
  D: or an external USB 3 drive and let the job copy results to Box.

TDT SYNC
  Wire control Arduino D8 + GND -> TDT iL24 Bit In 2. In Synapse turn Bit In 2
  on with Epoc Store, ID "Sync" (never a PCx name: the photometry code takes
  PC3/PC2/PC0 as the tone). The app pulses D8 1 s after the camera starts
  (0.5 s long), then every 10 s (0.1 s). Pulse k in session_info.sync = onset
  k of the TDT "Sync" epoc. With session_info.frame_times this maps every
  video frame to the TDT clock. Off: P.syncTTL = false.

REWARD ARDUINO
  The logger is built in: no separate "Arduino Data Logger" needed.
  The reward Arduino's COM port is only opened during a session, so you can
  upload sketches in the Arduino IDE between sessions.
  From v1.4 it must run reward_fcxd.ino (reward_sketches\reward_fcxd, upload it
  once, steps in reward_sketches\README.txt; the Arduino IDE for that is in
  third_party\ArduinoIDE). It holds both schedules. At
  Launch the app sends the Reward schedule (Design tab) and the Arduino must
  confirm it, or the session does not start (nothing is recorded). The reward
  .txt then has one extra line after start_ttl, e.g. schedule_vi, and the .mat
  has session_info.reward_schedule. Older sketches no longer work with v1.4.

DISK SPACE (v1.4.2)
  Raw video takes ~39 MB/s, so a Training/Retrieval/Habituation session can need
  up to ~68 GB (every ITI at its maximum, +10% and 2 GB for the .mp4 and other
  files). Right before each Launch the app re-reads the data drive's free space
  and won't start if the session might not fit. The Launch check shows "video up
  to about N GB, D: has M GB free". After each session the Disk line and the log
  show the new free space and how many more sessions like it fit.

SAFETY
  STOP (or any error) turns the shock and all outputs off, stops the camera
  and still saves the .mat (session_info.aborted = true).

PINS (control Arduino, same as FCXD)
  D3 CS+ tone TTL   D5 CS- tone TTL   D4 shock   D6 laser   D7 light
  D9 reward port (on = LOW)   D11 reward light (on = LOW)
  D10 -> reward Arduino pin 10   D13 miniscope trigger
  D8 sync pulses -> TDT iL24 Bit In 2 (epoc "Sync")
  Behavior Room C wiring (pins 3, 4, 10, 5V/GND; TDT inputs): see
  notes\RIG_HARDWARE.md in the hand-off folder
  Tone freq 1 = filtered white noise 5-10 kHz.

DIFFERENCES FROM FCXD (intentional)
  - Raw video + background compression (above).
  - Built-in reward logger.
  - FM sweeps / white noise are made at the speaker's sample rate (FCXD
    played 44.1 kHz sounds on a 48 kHz device: ~9% too high and too short).
  - FM-sweep CS with shock raises its TTL pin (FCXD skipped it).
  - Pulsed light + shock + laser lasts cs_dur (FCXD ran it twice).
  - ITIs are truly random each session (FCXD's first session after starting
    MATLAB always got the same ITI sequence).
  - Reward-log times in the info bar are measured from start_ttl (the old
    preprocessing assumed start_ttl was at time 0; it usually isn't).
  - One reward sketch with both schedules, picked in the app (v1.4). Its pumps
    are exactly 600 ms and its log times are when things happened (the old
    sketches waited for each printed line, so times were up to ~70 ms late).

TEST
  fcxd_selftest                      simulated hardware, ~2 min
  fcxd_selftest('encode', true, 'ui', true)   + background job + app window
  fcxd_selftest(..., 'only', {'T27','T29'})   just those groups (v1.7.4)
  Each run first checks the PC (free space, disk speed, leftover test jobs, another
  MATLAB) and stops with the reason if it isn't ready; each group prints its time.

FILES
  FCXD_SVv1.mlappinstall  installer for the MATLAB APPS tab (double-click)
                          (made by build_mlappinstall.m in the hand-off dev\ folder). What the APPS
                          button runs (FCXD_SVv1_AppsTab.m) is only inside the installer, never in
                          this folder, so the app starts even when MATLAB's current folder is this
                          one (v1.5.2).
  fcxd_check_matlab.m     "needs MATLAB R2020b or newer" message
  fcxd_requirements.m     what this computer has / needs (banner, Fix..., Setup check)
  fcxd_setup_check.m      the Setup check window
  third_party\            Psychtoolbox sound part, ffmpeg, TDT SDK, Arduino IDE (a zip,
                          not in the installer) (see its README)
  reward_sketches\        reward Arduino programs + how to upload them
  FCXD_SVv1_GUIDE_FOR_CLAUDE.md  how this folder is kept self-contained (for Claude)
  FCXD_SVv1.m                  the app window
  fcxd_run_session.m      runs one experiment
  FcxdArduino.m           control Arduino (pins)
  FcxdRewardLogger.m      reward Arduino logger
  FcxdCamera.m            camera (raw recording)
  FcxdAudio.m             sounds (Psychtoolbox)
  fcxd_start_encode.m     queues the background job
  fcxd_job.ps1            the background job
  fcxd_build_encode_job.m ffmpeg command (copied from preprocess_pma_videos_SVv4)
  fcxd_disk_check.m       disk speed / space test
  fcxd_find_tools.m       finds ffmpeg
  fcxd_parse_id.m         experiment ID -> subject / group / day / folder
  fcxd_cue_frames.m       cue-frame csv files (calcCueFrames logic)
  FcxdLiveBar.m           live info bar in the app
  fcxd_palette.m          colours shared by the live bar and the video bar
  presets\                your saved presets (built-ins live in FCXD_SVv1.m)
  QuickTrack\             fast mouse tracking (BIOBSERVE-style), see its README.md
  fcxd_selftest.m         tests (encode + ui = every check, simulated hardware)
  fcxd_add_analysis_paths.m  puts QuickTrack\ (and third_party\ when needed) on the path
  fcxd_find_addon.m       finds the Plot add-on (FCXD_Plot_SVv1); none = no Plot tab (v1.7.0)
  fcxd_selftest_v170.m    T31 of the self-test (no Analyze tab; Plot only with the add-on)
  FcxdRetrack.m           the Re-track panel (v1.7.1): queue, speed test, background MATLABs
  fcxd_retrack_session.m  re-tracks one session (runs in its own MATLAB; v1.7.1)
  fcxd_avi_reader.m       reads the raw .avi's frames straight from the file (4x VideoReader; v1.7.1)
  fcxd_track_map.m        the track + freezing map (the app and the re-track draw the same one; v1.7.1)
  fcxd_selftest_v171.m    T32 of the self-test (labels, drain, Re-track, QuickTrack folder)
  (v1.7.0 removed, with the Analyze and old Plot tabs: PMA_Analysis\, PMA_Extraction\,
  fcxd_analyze_session, fcxd_session_video, fcxd_protected_reason, fcxd_find_photometry,
  fcxd_add_photometry, fcxd_recording_info, fcxd_sort_recordings, fcxd_roi_window, fcxd_save_rois,
  fcxd_live_settings and the T16 / T17 tests. Archived: see ANALYZE TAB.)

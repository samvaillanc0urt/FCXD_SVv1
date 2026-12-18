classdef FCXD_SVv1 < handle
    %FCXD_SVv1  Fear conditioning + reward rig app (rebuild of FCXD_Reward_PMA).
    %
    %   FCXD_SVv1               start the app with the real hardware
    %   FCXD_SVv1('simulate')   start it with simulated hardware (no Arduinos,
    %                       camera or speaker needed) to try things out
    %   SV, December 7, 2026: I added
    %   FCXD_SVv1.openPlot()    the Plot shortcut: an open FCXD_SVv1 on its Plot tab, else
    %                       a new one on Plot without starting the rig (Design or Run asks first)
    %
    %
    %   Same experiments, pins and saved files as FCXD. What changed:
    %     * Video is recorded uncompressed, so frames can't pile up in memory
    %       and stopping is instant (no "saving video" wait).
    %     * After each session a background job makes the compressed
    %       _preprocessed.mp4 with the event info bar (same as
    %       preprocess_pma_videos_SVv4), checks every frame is there, moves the
    %       raw .avi to og_large_vids and copies the results to Box. You can
    %       start the next session right away.
    %     * The reward-Arduino logger is built in (no separate Data Logger).
    %     * STOP button: stops the protocol; shock and all outputs go off (also on any error).
    %     * Settings are remembered; protocols can be saved and loaded.
    %
    %   Files: see README.txt in this folder.

    properties (Constant)
        % SV, November 16, 2026: I added
        % (v1.6.5, Sam 2026-11-16: "i want to keep the port ROI so that we have it and can use it ni analysis posthoc
        % whenever we get the nose point figured out finally. for now, preserve all the code, but in the GUI just put
        % 'under construction' for port for now")
        % The port ROI is still drawn, saved and scored by the MidBack as in v1.6.4; only the numbers are not shown.
        % true brings them back (Run tab tile, stats bar under the video, where-freezing-happened, track map)
        PortNumbers = false
        NewSetupItem = ['New setup' char(8230)]   % SV, December 9, 2026: I added (v1.7.8: the last item of the Setup list)
        %
        % SV, November 11, 2026: I changed
        % VERSION  = '1.3 (2026-11-11)'
        % to this:
        % SV, November 11, 2026: I changed
        % VERSION  = '1.4 (2026-11-11)'
        % to this:
        % SV, November 11, 2026: I changed
        % VERSION  = '1.4.1 (2026-11-11)'
        % to this:
        % SV, November 11, 2026: I changed
        % VERSION  = '1.4.2 (2026-11-11)'
        % to this:
        % SV, November 11, 2026: I changed
        % VERSION  = '1.5 (2026-11-11)'
        % to this:
        % SV, November 12, 2026: I changed
        % VERSION  = '1.5.1 (2026-11-11)'
        % to this:
        % SV, November 12, 2026: I changed
        % VERSION  = '1.5.2 (2026-11-12)'
        % to this:
        % SV, November 12, 2026: I changed
        % VERSION  = '1.5.3 (2026-11-12)'
        % to this:
        % SV, November 12, 2026: I changed
        % VERSION  = '1.5.4 (2026-11-12)'
        % to this:
        % SV, November 12, 2026: I changed
        % VERSION  = '1.5.5 (2026-11-12)'
        % to this:
        % SV, November 12, 2026: I changed
        % VERSION  = '1.5.6 (2026-11-12)'
        % to this:
        % SV, November 12, 2026: I changed
        % VERSION  = '1.5.7 (2026-11-12)'
        % to this:
        % SV, November 12, 2026: I changed
        % VERSION  = '1.5.8 (2026-11-12)'
        % to this:
        % (Run tab camera view no longer jumps between two heights)
        % SV, November 12, 2026: I changed
        % VERSION  = '1.5.9 (2026-11-12)'
        % to this:
        % (Rig under Session, minimal Run panel, upload to Box as its own option, ID hint)
        % SV, November 12, 2026: I changed
        % VERSION  = '1.5.10 (2026-11-12)'
        % to this:
        % (Snapshot -> "Empty box photo")
        % SV, November 13, 2026: I changed
        % VERSION  = '1.5.11 (2026-11-12)'
        % to this:
        % (live tracking: Setup screen, brush, calibration, tiles, whole track)
        % SV, November 13, 2026: I changed
        % VERSION  = '1.6.0 (2026-11-13)'
        % to this:
        % (rig fixes: brush on the empty-box photo, sharp ROI view, Clear jobs, og_large_vids per day,
        % no _preprocess_work in the data folders)
        % SV, November 13, 2026: I changed
        % VERSION  = '1.6.1 (2026-11-13)'
        % to this:
        % (7 tiles, mask tools C, Whole track B, Session panel tightened, Box raw folder, version label)
        % SV, November 13, 2026: I changed
        % VERSION  = '1.6.2 (2026-11-13)'
        % to this:
        % (resizable panels: 4 drag bars)
        % VERSION  = '1.6.3 (2026-11-13)'
        %
        % SV, November 13, 2026: I changed
        % VERSION  = '1.6.3 (2026-11-13)'
        % to this:
        % (release system, design\release_system (Sam 2026-11-13).md: "in progress" while it is being built;
        % the date form only for the release build)
        % VERSION  = '1.6.4 (in progress)'
        %
        % SV, November 13, 2026: I changed
        % VERSION  = '1.6.4 (2026-11-13)'
        % to this:  (v1.6.5 being built: sliders pick B, camera write rate)
        % VERSION  = '1.6.5 (in progress)'
        %
        % SV, November 16, 2026: I changed
        % VERSION  = '1.6.5 (in progress)'
        % to this:  (the release build; full self-test 443/443 on 2026-11-16)
        % VERSION  = '1.6.5 (2026-11-16)'
        %
        % SV, November 16, 2026: I changed
        % VERSION  = '1.6.5 (2026-11-16)'
        % to this:  (v1.6.6 being built: the live bar like the video bar, ...)
        % VERSION  = '1.6.6 (in progress)'
        %
        % SV, November 16, 2026: I changed
        % VERSION  = '1.6.6 (in progress)'
        % to this:  (the release build; full self-test 462 checks, the 4 failures test-only and fixed, re-checked)
        % SV, November 17, 2026: I changed
        % VERSION  = '1.6.6 (2026-11-16)'
        % to this:  (v1.6.7 being built: Clear jobs can clear failed jobs too, camera fixes)
        % SV, November 17, 2026: I changed
        % VERSION  = '1.6.7 (in progress)'
        % to this:  (the release build; full self-test 466 checks, the 3 failures test/load only, all passed on rerun; T28 57/57)
        % SV, November 18, 2026: I changed
        % VERSION  = '1.6.7 (2026-11-17)'
        % to this:  (v1.6.8 being built: the start-up window stays in front, live bar resize, simulated Arduino log)
        % SV, November 19, 2026: I changed
        % VERSION  = '1.6.8 (in progress)'
        % to this:  (the release build; full self-test 584 checks, the 6 failures test/timing only, rerun 5/5 + 61/61; core 328/328)
        % SV, November 19, 2026: I changed
        % VERSION  = '1.6.8 (2026-11-19)'
        % to this:  (v1.6.9 being built: og_raw_vids per experiment, Retrieval shocks avoided, video timelines on top)
        % VERSION  = '1.6.9 (in progress)'
        % SV, November 20, 2026: I changed
        % VERSION  = '1.6.9 (in progress)'
        % to this:  (the release build; full self-test 618 checks, the 6 failures test/timing only, rerun 51/51)
        % SV, November 20, 2026: I changed
        % VERSION  = '1.6.9 (2026-11-20)'
        % to this:
        % VERSION  = '1.7.0 (in progress)'
        % SV, November 20, 2026: I changed
        % VERSION  = '1.7.0 (in progress)'
        % to this:  (the release build; Sam: "Release v1.7.0 now")
        % SV, November 20, 2026: I changed
        % VERSION  = '1.7.0 (2026-11-20)'
        % to this:  (v1.7.1 being built: bigger row labels, clean tone drain, Re-track panel, QuickTrack folder)
        % SV, November 20, 2026: I changed
        % VERSION  = '1.7.1 (in progress)'
        % to this:  (the release build; Sam: "yes" to releasing once the full self-test passes; full run 585 checks,
        % the 3 failures test/load/disk only, reruns T21 + T32 pass, T29 61/61)
        % SV, November 20, 2026: I changed
        % VERSION  = '1.7.1 (2026-11-20)'
        % to this:  (v1.7.2 being built: the rig's start-up stopped at "Connecting the control Arduino")
        % SV, November 20, 2026: I changed
        % VERSION  = '1.7.2 (in progress)'
        % to this:  (the release build; Sam: "Yes, release (Recommended)" and "yes releaase"; T1-T33 all passed, the
        % disk-full / timing failures passed on rerun)
        % SV, November 21, 2026: I changed
        % VERSION  = '1.7.2 (2026-11-20)'
        % to this:  (v1.7.3 being built: the version shown as FCXD_SVv1.7.3 in the window title and the start-up window)
        % SV, November 21, 2026: I changed
        % VERSION  = '1.7.3 (in progress)'
        % to this:  (the release build; Sam: "Yes, release (Recommended)"; full run 615 checks, the 3 failures test /
        % load only, rerun 86/86)
        % SV, November 21, 2026: I changed
        % VERSION  = '1.7.3 (2026-11-21)'
        % to this:  (v1.7.4 being built: the self-test speed-ups Sam OK'd, "sure ... incorperate this info future tests")
        % SV, November 26, 2026: I changed
        % VERSION  = '1.7.4 (in progress)'
        % to this:  (the release build. Sam: "Release v1.7.4 (full self-test, then build) and install it on the rig?"
        % "sure", once QuickTrack had what was learned on Fib.PMA: "yes, as soon as you've gone through and updated the
        % quicktracking to incorperate all the things youve learned"; his picks: auto background, help text, smoothing
        % kept off)
        % SV, December 2, 2026: I changed
        % VERSION  = '1.7.4 (2026-11-26)'
        % to this. Sam, 2026-12-02: "i need this to be ready for use tomorrow". Re-tracking is watched in the Run
        % tab by default and Max mode went from 1.23x to 2.20x live at 11 pictures a second, mostly by not
        % re-reading a frame it already held (104 ms a picture). "Whole track" is ticked by default and its overlay
        % is cheaper than the 10-s trail now. Design note: design\v175 Watching a re-track in the Run tab
        % (Sam 2026-12-02).md. Synced straight into Cajal's installed app, NOT released to the rig.
        % SV, December 3, 2026: I changed
        % VERSION  = '1.7.5 (2026-12-02)'
        % to this. Sam, 2026-12-03: "in the next iteration when i hit FCXD from my favorites bar, can it automatically
        % minimize the matlab window during startup so that the only matlab thing on the screen is my app?"
        % SV, December 7, 2026: I changed
        % VERSION  = '1.7.6 (in progress)'
        % to this:  (the release build. Sam, 2026-12-07 in this thread: "release". Full self-test 652 checks, the 2
        % failures T36's own timer count picking up earlier groups' timers, fixed, T36 23/23 with leftovers planted)
        % SV, December 8, 2026: I changed
        % VERSION  = '1.7.6 (2026-12-07)'
        % to this:  (Sam, 2026-12-08: "Open in Arduino IDE" next to Reward schedule, the app folder in Setup check,
        % and the two old reward sketches moved into reward_sketches\old_sketches)
        % SV, December 8, 2026: I changed
        % VERSION  = '1.7.7 (in progress)'
        % to this:  (the release build. Sam, 2026-12-08 in this thread: "release it". Full self-test 686 checks: T1-T30
        % 554/555, the one failure T26's camera lead 5.26 s against a 5 s limit under load, then T31 crashed on a Plot class
        % an earlier group had loaded (Plot source 1.4.0 in progress). Reruns in fresh MATLABs: T31 8/8, T26 + T30 +
        % T32-T39 196/196)
        % SV, December 8, 2026: I changed
        % VERSION  = '1.7.7 (2026-12-08)'
        % to this:  (Sam: the 1 s every-poke limit back in reward_fcxd.ino, the shock review ("start"), and the idle timers)
        % SV, December 10, 2026: I changed
        % VERSION  = '1.7.8 (in progress)'
        % to this:  (the release build. Sam, 2026-12-10 in FCXD_SVv1 (5th): "Yes, release both", then "put on cajal
        % 5th and rmC". Full self-test T1-T50 after the Auto fix, 823 checks, 0 failed)
        % SV, December 10, 2026: I changed
        % VERSION  = '1.7.8 (2026-12-10)'
        % to this:  (v1.7.9 being built. Sam, 2026-12-10, about the QuickTrack setup label: "the too small for mn size
        % this is a good idea, but it jumps around a lot")
        % SV, December 17, 2026: I changed
        % VERSION  = '1.7.9 (in progress)'
        % to this:  (the release build. Sam, 2026-12-17 in FCXD_Run (Cajal): "release". Camera Reconnect waits 10 s,
        % the Camera light follows the live picture, the ID folders checkbox moved, the "too small for Min size" label
        % holds still, and test runs stay out of the activity-maps PDF)
        VERSION  = '1.7.9 (2026-12-17)'
        %
        %
        %
        %
        %
        %
        %
        %
        %
        % SV, November 20, 2026: I added
        % the Plot add-on contract (FCXD_Plot_SVv1.API): the core shows the add-on only when the numbers match
        PLOT_API = 1
        %
        %
        %
        %
        %
        %
        %
        %
        %
        %
        %
        %
        %
        %
        %
        %
        %
        %
        %
        %
        CS_TYPES = {'Tone1', 'Tone2', 'FM Sweep1', 'FM Sweep2', 'Light', 'Pulsed Light1', 'Pulsed Light2'}
        % SV, November 12, 2026: I added
        MAIN_COLS = {390, '1x', 500}   % left (Session + Rig) | middle tabs | right (Run + Video jobs)
        %
        % SV, November 19, 2026: I added
        % (v1.6.9, Sam: "a single og_raw_vids folder for each experiment ... that all new large videos get moved into";
        % the raw .avi goes to <Record to>\og_raw_vids (Box: <Box experiment>\og_raw_vids). Older sessions' raw videos
        % stay in their day's og_large_vids, so everything that looks for a raw video looks in both)
        RawDir    = 'og_raw_vids'
        OldRawDir = 'og_large_vids'
        % SV, November 21, 2026: I added
        % (v1.7.3, Sam: "i want one og_large_vids folder for all my experiments, and within that a folder for the
        % experiment with suffix "_og_large_vids" which has them all in folders seperated by the day"; "i want this on box
        % and on the videos recorded to the computers drive"; picks: next to the experiment folders, Box the same, old
        % videos moved after a WhatIf). New raw videos: <folder holding the experiment>\og_large_vids\
        % <experiment>_og_large_vids\<group>_<Day>\ (FCXD_SVv1.largeVidDir). RawDir (v1.6.9-v1.7.2) and the day's
        % OldRawDir (before v1.6.9) are still looked in, so older sessions keep working.
        LargeTop    = 'og_large_vids'
        LargeSuffix = '_og_large_vids'
        %
        % SV, November 20, 2026: I added
        % (v1.7.1, Sam: "can the quicktrack folder be called QuickTrack to stay consistent?") a session's live-tracking
        % folder. Sessions made before keep their lowercase quicktrack\: Windows paths ignore case, so both are found
        QtDir     = 'QuickTrack'
        %
        % SV, December 4, 2026: I added
        % (v1.7.6) lines the Run box keeps (newest first). Timed in R2020b: one new line costs 13 ms at 201 lines, 80 ms
        % at 2,000, 0.6 s at 10,000 (the box is rewritten each time), so not every line ever: the rest are in LogFile
        LOG_KEEP  = 1000
        %
    end

    properties
        Simulate  = false
        Fig
        U         = struct()     % UI components
        P                        % settings
        H                        % hardware
        Running   = false
        AbortFlag = false
        CancelStart = false   % SV, November 18, 2026: I added (v1.6.8: the abort came from the loading window's Cancel start)
        Jobs      = struct('statusPath', {}, 'progressPath', {}, 'nFrames', {}, ...
                           'prefix', {}, 'outPath', {}, 'jobFile', {})
        JobTimer  = []
        Retrack   = []          % SV, November 20, 2026: I added (v1.7.1: the Re-track panel, FcxdRetrack)
        % SV, November 21, 2026: I added
        % (v1.7.3, Re-track Watch: the session being watched (FcxdWatch), and what it borrowed from the app (the live
        % tracker, tone and shock windows, the ROI outlines, the top-left label), given back when Watch closes)
        Watch     = []
        WatchSave = struct()
        % SV, December 2, 2026: I added
        % (v1.7.5) true = the Re-track queue opened this one itself (Run with "Watch in the Run tab" on), so it saves
        % itself at the end and the next session follows. A Watch Sam opened himself never saves on its own.
        WatchAuto = false
        %
        %
        % SV, December 4, 2026: I added
        % (v1.7.6, Sam: "i want all the events since the start of the app to populate here in order with time stamps":
        % every log line since start-up is also written here, %LOCALAPPDATA%\FCXD_SVv1\logs\FCXD_log_<start>.txt;
        % the Run box keeps the newest LOG_KEEP lines, the "Full log" button opens this file)
        LogFile   = ''
        %
        Disk      = struct('folder', '', 'ok', false, 'level', '', 'writeMBps', NaN, 'freeGB', NaN, 'message', '')
        Tools     = struct('ffmpeg', '', 'ffprobe', '')
        LastResult = []
        % SV, November 12, 2026: I added
        LastStartMsg  = ''       % text of the last "Start the experiment?" box (tests read it)
        LastFinishMsg = ''       % text of the last "Session finished" box
        %
        % SV, November 12, 2026: I added
        EmptyBox      = []       % v1.5.11: empty-box photo for the next Launch (.img uint8, .time datenum)
        % SV, November 13, 2026: I added  (v1.6.0 live tracking)
        Live          = []       % FcxdLiveTracker
        LiveRec       = false    % tracking the frames of a recording now
        LiveTones     = zeros(0, 2)   % tone windows so far (s since the camera start), for freezing per tone
        % SV, November 13, 2026: I added
        LiveShocks    = zeros(0, 2)   % v1.6.2: shock windows so far (s since the camera start), shocks avoided
        LiveShockPretend = false      % SV, November 19, 2026: I added (v1.6.9: Retrieval, no real shocks: LiveShocks = the last 2 s of each tone)
        StopHold  = struct('statusPath', '', 'sessDir', '', 'id', '')   % SV, November 19, 2026: I added (v1.6.9: a stopped run's held video job, for Keep run / Discard this run)
        TrashRoot = ''        % SV, November 19, 2026: I added (v1.6.9: where Discard's Proposed Trash goes; '' = the top of the session's drive; self-tests set their own)
        %
        LiveT0        = 0        % SV, November 18, 2026: I added (v1.6.8: the session clock's start, s after the camera start; the live bar's lanes)
        TileT         = 0        % last tile update (tic value)
        SetupT        = 0        % last Setup view update
        % SV, November 13, 2026: I changed
        % Brush         = struct('mode', 'circle', 'size', 60, 'erase', false, 'tool', 'brush', 'down', false, ...
        %                        'cursor', [NaN NaN], 'pts', zeros(0, 2))
        % to this:
        % (v1.6.1: tool 'view' = the live result; 'brush' / 'area' / 'calib' draw on the empty-box photo.
        %  ex = the mask being painted, drawT = last paint redraw, p0 = where a drag started)
        Brush         = struct('mode', 'circle', 'size', 60, 'erase', false, 'tool', 'view', 'down', false, ...
                               'cursor', [NaN NaN], 'pts', zeros(0, 2), 'ex', [], 'drawT', uint64(0), ...
                               'p0', [NaN NaN], 'inside', false)
        TrkPhoto      = []       % v1.6.1: the empty-box photo to draw the mask on (kept until the next photo)
        PointerErr    = ''       % v1.6.1: first error in the Setup pointer handling (logged once)
        % SV, November 13, 2026: I added
        Drag          = []       % v1.6.3: a drag bar being dragged (which, start point, start size, saved callbacks)
        %
        %
        TrkTest       = []       % "Test 10 s": .t0, .n, .found
        LastSetupFrame = []      % last picture in the Setup views (redrawn for the brush outline)
        CalibFrame = []          % SV, December 9, 2026: I added (v1.7.8) a fresh picture taken when Calibrate is
                                 % pressed, so a ruler laid in the box can be seen and dragged along. See setTool.
        TrkAutoSetting = false   % SV, December 9, 2026: I added (v1.7.8) true while Auto is setting a slider, so
                                 % the log can say whether a tracking setting came from Auto or was set by hand
        SetupPills = struct()    % SV, December 9, 2026: I added (v1.7.8) the reason labels drawn on the filter view,
                                 % rendered once each (fcxd_overlay_pill is too slow for every picture)
        %
        % SV, December 10, 2026: I added
        % (v1.7.9, Sam: "the too small for mn size this is a good idea, but it jumps around a lot", pick B after 5 min)
        % the reason label shows only once the same reason has held this long, in one fixed corner. SetupWhy = the
        % reason in the last picture and since when (seconds, wall clock). See setupRender.
        SetupWhy = struct('why', '', 'since', NaN)
        SetupWhyHoldSec = 1
        %
        SchedLogged   = false    % reward schedule written to the log for this session (v1.5.10)
        LastStat      = struct('elapsed', 0, 'rewards', 0)   % last live numbers, for the final status line
        %
        Quiet     = false        % tests: no dialogs
        NoSave    = false        % SV, November 16, 2026: I added (v1.6.6: a test that turns Quiet off to see the start window must still never save your settings)
        LiveBar   = []           % FcxdLiveBar in the Live tab
        LiveBarErr = false
        Rois      = struct('name', {}, 'shape', {}, 'h', {})   % ROI shapes on the Live tab
        RoiConfirmed = false     % confirmed for the coming session
        RoiEditing = false
        % SV, November 20, 2026: I changed
        % % Analyze tab
        % Analyzing  = false
        % AnStop     = false
        % AnSessions = struct('cond', {}, 'name', {}, 'dir', {})
        % % SV, November 12, 2026: I added
        % AnInfo     = {}        % fcxd_recording_info per listed session (Video / ROIs columns)
        % AnMulti    = {}        % folders holding several recordings (2B warning)
        % %
        % to this:
        % (v1.7.0: the Analyze tab is gone; Sam 2026-11-19 "get rid of the analyze tab")
        %
        % what this computer has (fcxd_requirements): banner, rig lamps, setup check
        Req        = []
        % SV, November 20, 2026: I changed
        % % SV, November 11, 2026: I added
        % % Plot tab: PMA_Extraction inside the app, built the first time the tab is opened
        % Plot         = []
        % PlotLoadedAt = 0       % datenum the Plot tab last (re)loaded the Analyze folder
        % AnDoneAt     = 0       % datenum the Analyze tab last finished a run
        % %
        % to this:
        % (v1.7.0) Plot tab = the separate FCXD_Plot_SVv1 add-on, only when it is installed (fcxd_find_addon).
        % Sam 2026-11-19: "unless you install this feature, you won't have it on FCXD_SVv1 app"
        Plot         = []      % the add-on's object (FCXD_Plot_SVv1.attach), built the first time Plot is opened
        PlotAddon    = struct('found', false, 'where', '', 'why', '')   % what fcxd_find_addon reported at start
        %
        % SV, November 12, 2026: I added
        CtlDir       = ''      % pause.flag / recording.json / cpu.json, shared with fcxd_job.ps1
        LastRecWrite = 0       % datenum of the last recording.json write
        CpuCounter   = []      % .NET CPU counter for the meter while no video job runs (false = none)
        %
        % SV, November 13, 2026: I added
        % (v1.6.4, Sam's pick C: the "Finishing the session" box, see finishProgress)
        % SV, November 13, 2026: I changed
        % Fin          = struct('ui', [], 'saveNow', false, 'lastW', -1, 'lastT', [], 'asking', false, 'step', 0)
        % to this:  (v1.6.5: the same box also shows the start, mode 'start' / 'finish')
        Fin          = struct('ui', [], 'saveNow', false, 'lastW', -1, 'lastT', [], 'asking', false, 'step', 0, 'mode', '')
        StartRetry   = false    % (v1.6.5) Retry after a failed start: no "Start the experiment?" box again
        WinSum       = struct()   % SV, November 16, 2026: I added (v1.6.6: the session window's left side, see winSummary)
        FailLogged   = {}         % SV, November 16, 2026: I added (v1.6.6: failed video jobs already written to the log)
        JobRendering = false      % SV, November 16, 2026: I added (v1.6.6: a job list redraw is running, see renderJobList)
        JobsShown    = {}         % SV, December 8, 2026: I added (v1.7.8: what the Video jobs list last drew; updateJobs skips an unchanged redraw)
        % SV, December 8, 2026: I added
        % (v1.7.8, Sam: "on the expeiment completed popup window, show a timer so i know how long it has been over for")
        DoneTimer    = []         % the end window's 1-s clock, only while that window shows
        DoneAt       = []         % when the session ended (the .mat's camera_off), datenum
        DoneHint     = ''         % the line's key hint ("Enter = Close" / "Enter = Keep run")
        JobBarCache  = []         % containers.Map: a job's status file -> info bar added (1 / 0 / NaN = not known)
        %
        %
        % SV, November 13, 2026: I added
        % (v1.6.5, Sam's pick B: "?" and Auto on the Tracking setup sliders; the Rig panel's camera write rate)
        AutoLook     = struct('active', false, 't0', [], 'frames', zeros(0, 0, 0, 'uint8'), 'nextT', 0, ...
                              'want', {{}}, 'result', [], 'doneAt', [])
        AutoTimer    = []
        TrkHelpOpen  = ''
        MaskChanges  = zeros(1, 0)   % s into the session when the QuickTrack mask was painted while recording
        RateHist     = zeros(0, 2)     % [s, frames written] while recording, for the camera row's MB/s
        %
        % SV, November 17, 2026: I added
        % (v1.6.7, Sam: "the app takes a while to boot up. can we have another loading screen for that process like we
        % have for start and stop experiment"; S1, built off the start window: bootOpen / bootStep / bootClose)
        Boot         = struct('fig', [])
        BootT0       = uint64(0)
        %
        % SV, November 20, 2026: I added
        % (v1.7.2: pop-ups asked for while the app window is still hidden behind the start-up window; R2020b refuses a
        % dialog on a hidden window, "Figure handle 'Visible' value must be 'on'". showMainWindow shows them, in order.)
        AfterBoot    = {}
        %
        % SV, December 3, 2026: I added
        % (v1.7.6: the MATLAB desktop's window state from before the app minimized it, put back on close.
        % [] = the app did not minimize it)
        DeskState    = []
        %
        % SV, December 7, 2026: I added
        % (v1.7.6, Sam 2026-12-07: the APPS > FCXD_Plot_SVv1 shortcut opens FCXD on its Plot tab without starting the
        % rig. PlotOnly = started that way and the rig not started yet. RigAsking / RigAskWant = the "Start the rig?"
        % question is open, and the tab that was clicked. See openPlot, askStartRig, startRig)
        PlotOnly     = false
        RigAsking    = false
        RigAskWant   = []
        LogEarly     = {}       % log lines from before the Run tab's log box exists (Plot only), oldest first
        %
    end

    % =====================================================================
    methods
        function app = FCXD_SVv1(varargin)
            app.BootT0 = tic;   % SV, November 17, 2026: I added (v1.6.7, the start-up window's times)
            if ~fcxd_check_matlab()        % MATLAB too old: explain, then stop
                error('fcxd:matlabTooOld', 'FCXD_SVv1 needs MATLAB R2020b or newer (this is R%s).', version('-release'));
            end
            app.Simulate = any(strcmpi(varargin, 'simulate'));
            app.Quiet    = any(strcmpi(varargin, 'quiet'));
            app.NoSave   = app.Quiet;   % SV, November 16, 2026: I added (v1.6.6: a test that turns Quiet off to see the start window must still never save your settings)
            % SV, December 7, 2026: I added
            % (v1.7.6, Sam to the FCXD_Plot thread, 2026-12-07: "for this Plot shortcut in apps to lead directly to the
            % plot tab in the app" ... "avoid having to run the whole initiation sequence for the run tab, like
            % connecting Arduinos". Mock-up approved, "Yes, go ahead". 'plotonly' is how openPlot starts it)
            app.PlotOnly = any(strcmpi(varargin, 'plotonly'));
            %
            % SV, December 3, 2026: I added
            % (v1.7.6, Sam: "automatically minimize the matlab window during startup so that the only matlab thing on
            % the screen is my app". First thing, so only the start-up window and the app show. shutdown puts it back.
            % Not in tests unless 'hidedesk'.)
            if ~app.Quiet || any(strcmpi(varargin, 'hidedesk')), app.DeskState = FCXD_SVv1.desktopMinimize(); end
            %
            app.P = FCXD_SVv1.loadSettings();
            % SV, November 12, 2026: I added
            if app.Quiet
                app.CtlDir = fullfile(tempdir, 'FCXD_SVv1_ctl_test');   % tests never pause real video jobs
            else
                app.CtlDir = fullfile(getenv('LOCALAPPDATA'), 'FCXD_SVv1');
            end
            if ~isfolder(app.CtlDir), try mkdir(app.CtlDir); catch, end, end
            %
            % SV, December 4, 2026: I added  (v1.7.6: the whole log since start-up, one file per start; see LogFile)
            try
                ld = fullfile(app.CtlDir, 'logs'); if ~isfolder(ld), mkdir(ld); end
                app.LogFile = fullfile(ld, ['FCXD_log_' datestr(now, 'yyyy-mm-dd_HHMMSS') '.txt']);
            catch
                app.LogFile = '';
            end
            %
            % SV, November 16, 2026: I added
            % (v1.6.5) the self-test's apps start with QuickTrack setup confirmed, so their sessions launch; T26 tests
            % the rule ("Confirm" once before the first Launch while live tracking is on)
            if app.Quiet && isfield(app.P, 'trk') && isstruct(app.P.trk), app.P.trk.confirmed = true; end
            %
            % SV, November 17, 2026: I added
            % (v1.6.7, Sam's pick S1: the start-up window, in the start window's style; not in tests unless 'bootwin')
            app.bootOpen(any(strcmpi(varargin, 'bootwin')));
            %
            % SV, November 12, 2026: I added
            % a new install must leave no old copy behind (Sam): take leftover pieces of
            % older installs off the path and delete them, before the bundled
            % third_party\ is checked (not in tests)
            % SV, December 7, 2026: I changed
            % oldMsgs = {};
            % oldStuck = struct('folder', {}, 'version', {}, 'why', {});
            % if ~app.Quiet
            %     try
            %         [oldMsgs, oldStuck] = FCXD_SVv1.cleanOldInstalls( ...
            %             fullfile(getenv('APPDATA'), 'MathWorks', 'MATLAB Add-Ons', 'Apps'), ...
            %             fileparts(mfilename('fullpath')));
            %     catch
            %     end
            % end
            % to this:  (v1.7.6: the same, in a method, so startRig can do it for an app that opened in Plot only)
            oldMsgs = {};
            oldStuck = struct('folder', {}, 'version', {}, 'why', {});
            if ~app.PlotOnly, [oldMsgs, oldStuck] = app.cleanOld(); end
            %
            %
            app.H = struct('ard', [], 'audio', FcxdAudio(app.Simulate), ...
                'cam', FcxdCamera(app.Simulate), 'logger', FcxdRewardLogger(app.Simulate));
            app.H.logger.BeamBrokenState = app.P.beamBrokenState;
            rng('shuffle');
            fcxd_add_analysis_paths();     % QuickTrack, PMA_Analysis + bundled third_party\
            app.bootStep(2);   % SV, November 17, 2026: I added (v1.6.7, start-up window: Building the window)
            app.buildUI();
            % SV, November 12, 2026: I added
            for k = 1:numel(oldMsgs), app.logMsg(oldMsgs{k}); end
            if ~isempty(oldStuck), app.warnOldCode(oldStuck); end   % pop-up W1
            %
            % SV, December 7, 2026: I changed
            % app.bootStep(3);   % SV, November 17, 2026: I added (v1.6.7: Testing the Record-to disk)
            % app.refreshAll();
            % app.bootStep(4);   % SV, November 17, 2026: I added (v1.6.7: Video jobs + the CPU meter)
            % [app.Tools.ffmpeg, app.Tools.ffprobe] = fcxd_find_tools(app.P.ffmpegPath);
            % app.scanOldJobs();
            % app.JobTimer = timer('ExecutionMode', 'fixedSpacing', 'Period', 2, ...
            %     'BusyMode', 'drop', 'TimerFcn', @(~, ~) app.updateJobs(), 'Name', 'FCXD_SVv1 jobs');
            % start(app.JobTimer);
            % app.bootStep(5);   % SV, November 17, 2026: I added (v1.6.7: Checking this PC)
            % app.Req = fcxd_requirements();   % what this computer has (skips hardware that can't work)
            % app.bootStep(6);   % SV, November 17, 2026: I added (v1.6.7: the speaker; startupConnect goes on to step 7)
            % app.startupConnect();
            % app.bootClose(any(strcmpi(varargin, 'bootkeep')));   % SV, November 17, 2026: I added (v1.6.7, before any setup pop-up)
            % app.applyRequirements(true);     % banner + rig lamps; setup check pops up once per change
            % to this:
            % (v1.7.6, Sam 2026-12-07, on the Plot shortcut's start window: "I guess you need to build the plot
            % window, but not the run or design window. The point of clicking plot was to skip all of these
            % unnecessary steps if all I'm doing is plotting data I've already collected". So Plot only builds the
            % window's frame and the Plot tab and stops there: no Record-to disk test, no video jobs or timers, no
            % rig. startRig does all of it, once, if Design or Run is asked for. No Plot tab (add-on missing) = a
            % normal start.)
            if app.PlotOnly && ~(isfield(app.U, 'plotTab') && isvalid(app.U.plotTab))
                app.PlotOnly = false;
                app.buildRest();
            end
            if app.PlotOnly
                app.bootClose(any(strcmpi(varargin, 'bootkeep')));
                app.showPlotOnly();
            else
                app.bootStep(3);   % SV, November 17, 2026: I added (v1.6.7: Testing the Record-to disk)
                app.refreshAll();
                app.bootStep(4);   % SV, November 17, 2026: I added (v1.6.7: Video jobs + the CPU meter)
                app.startJobs();
                app.bootStep(5);   % SV, November 17, 2026: I added (v1.6.7: Checking this PC)
                app.Req = fcxd_requirements();   % what this computer has (skips hardware that can't work)
                app.bootStep(6);   % SV, November 17, 2026: I added (v1.6.7: the speaker; startupConnect goes on to step 7)
                app.startupConnect();
                app.bootClose(any(strcmpi(varargin, 'bootkeep')));   % SV, November 17, 2026: I added (v1.6.7, before any setup pop-up)
                app.applyRequirements(true);     % banner + rig lamps; setup check pops up once per change
            end
            %
            if nargout == 0, clear app; end
        end

        function delete(app)
            app.shutdown();
        end
    end

    % =====================================================================
    % settings
    methods (Static)
        function P = defaultSettings()
            % Same defaults as FCXD_Reward_PMA startupFcn
            P = struct();
            P.exp_ID        = '';
            P.cs_plus       = 'Tone1';
            P.cs_minus      = 'Tone1';
            P.t_baseline    = 0;
            P.postHoldTime  = 0;
            P.min_trial_int = 30;
            P.max_trial_int = 100;
            P.cs_dur        = 30;
            P.us_dur        = 2;
            P.reward_dur    = 30;
            P.tone_freq1    = 4000;
            P.tone_freq2    = 4000;
            P.start_freq1   = 2000;
            P.start_freq2   = 2000;
            P.end_freq1     = 20000;
            P.end_freq2     = 20000;
            P.sweep_dur     = 1;
            P.flicker_freq1 = 1;
            P.flicker_freq2 = 1;
            P.light_dc1     = 0.5;
            P.light_dc2     = 0.5;
            P.expdesign     = zeros(5, 0);
            P.doMiniscope   = 0;
            P.doReward      = 0;
            P.run_PG        = 0;
            % FCXD_SVv1 additions
            P.dataDir       = 'D:\FCXD_data';
            P.boxDir        = '';
            P.autoCopy      = true;
            P.copyRaw       = false;
            P.controlPort   = 'COM7';
            P.rewardPort    = 'COM8';
            P.beamBrokenState = 0;
            P.audioDevice   = '';      % device name ('' = same rule as FCXD)
            P.resolution    = '640x480';
            P.codec         = 'libx265';
            P.crf           = 24;
            P.preset        = 'veryfast';
            P.readRate      = 1.5;
            P.ffmpegPath    = '';
            P.infoBarStyle  = 'sleek';    % 'sleek' (style A2) or 'classic' (original bar)
            P.rois          = [];         % last confirmed ROIs (names, camera polygons, frameSize)
            P.roisConfirmed = false;      % SV, November 16, 2026: I added (v1.6.5: confirmed once = kept, until the ROIs change)
            P.syncTTL       = true;       % sync pulses on D8 -> TDT iL24 Bit In 2 (epoc "Sync")
            P.syncPeriod    = 10;         % s between sync pulses
            P.anDir         = '';         % Analyze tab: last folder
            P.anTracker     = 'quicktrack';   % 'quicktrack' | 'dlc'
            P.anPx2cm       = 0;          % 0 = from each session
            P.setupSeen     = '';         % missing items the setup check last popped up for
            P.soundOn       = true;       % protocol: false = silent tones (TTLs, timeline, info bar still mark them)
            P.volume        = 100;        % rig: tone loudness in %, the app's own output (not the Windows volume)
            % SV, November 11, 2026: I added
            P.rewardSchedule = 'vi';      % protocol: reward_fcxd.ino schedule, 'vi' (variable interval) | 'every_poke'
            %
            % SV, December 9, 2026: I added
            P.idFolders     = true;       % (v1.7.8) the Experiment ID builds the folders; false = any ID, Record to\ID\
            P.trkSetups     = struct('name', {}, 'saved', {}, 'trk', {}, 'exclude', {});   % (v1.7.8) saved QuickTrack setups
            P.trkSetup      = '';         % (v1.7.8) the one in use
            %
            % SV, November 12, 2026: I added
            P.compressNow   = true;       % false = new videos wait until Resume (Video jobs)
            %
            % SV, November 12, 2026: I added
            % (v1.5.10, Sam's pick A) false = compressed videos wait ("waiting to upload") until
            % Upload now; compressNow false now waits for Compress now instead of Resume
            P.uploadNow     = true;
            %
            % SV, November 13, 2026: I added
            % (v1.6.3, Sam: resizable panels) sizes in px, kept per PC; session NaN = as tall as its content
            P.layout = FCXD_SVv1.layoutDefaults();
            %
            % SV, November 13, 2026: I added
            % (v1.6.4, Sam: "in video jobs background, add a checkbox to make this an option") the live
            % tracking numbers as a second bar under the picture in _preprocessed.mp4 (only for sessions
            % tracked live)
            P.statsBar = true;
            %
            % SV, November 13, 2026: I added
            % (v1.6.0 live tracking, rig settings kept like the ROIs: QuickTrack thresholds, camera px/cm,
            % tracking area, exclusion brush mask; liveOn = track during sessions)
            P.trk = FCXD_SVv1.trkDefaults();
            P.trkExclude = [];              % sparse logical, camera px, true = never tracked
            %
            % SV, November 20, 2026: I added
            % (v1.7.1, the Re-track panel, FcxdRetrack) Run / Hold, and the speed test's result for this PC: how many at
            % once and how fast each (NaN / '' = not tested: a guess from the cores and memory)
            P.rtRun = true;
            % SV, December 2, 2026: I added
            % (v1.7.5) Sam, 2026-12-02: "when I am re-tracking videos I don't want to have to hit watch. When
            % re-tracking, I want to see the tracking happen in real time which should happen in the run tab. I need to
            % check that the tracking is actually working like I wanted to." So Run shows the session in the Run tab
            % instead of starting a hidden background worker, saves it at the end and goes on to the next one. Off =
            % the old behaviour, every session in the background with no picture.
            P.rtWatch = true;
            P.rtWorkers = NaN;
            P.rtSpeedX = NaN;
            P.rtTested = '';
            %
        end

        % SV, November 13, 2026: I added
        % SV, November 13, 2026: I added
        function s = trkHelpText(nm)
            % (v1.6.5, Sam's pick B) what each Tracking setup slider does (spec texts)
            switch nm
                case 'MinContrast'
                    s = ['How much darker than the empty-box photo a spot must be to count as mouse. Lower catches ' ...
                        'faint parts of the mouse, but also shadows. Higher ignores shadows, but can miss parts of the ' ...
                        'mouse. Auto: between the camera noise and how dark the mouse is (mouse in the box, 10 s).'];
                case 'RelContrast'
                    % SV, November 26, 2026: I changed
                    % s = ['Ignores spots only a little darker than the floor (shadows, reflections). Higher: only really ' ...
                    %     'dark things count, like black fur. Lower: lighter parts count too. Auto: halfway between the ' ...
                    %     'floor and the mouse (mouse in the box, 10 s).'];
                    % to this:  (v1.7.4, Sam: put what was learned on Fib.PMA into QuickTrack. At 0.6 a dark mouse
                    % sitting on the grey platform vanished for 10-17 s at a time; 0.45 kept it, QuickTrack guide card G2)
                    s = ['Ignores spots only a little darker than the floor (shadows, reflections). Higher: only really ' ...
                        'dark things count, like black fur. Lower: lighter parts count too. Auto: halfway between the ' ...
                        'floor and the mouse (mouse in the box, 10 s). Set it with the mouse on the darkest part of ' ...
                        'the floor (the platform). There a dark mouse is only about half as dark as the floor, and ' ...
                        'above about 0.5 it can vanish.'];
                    %
                case 'MinArea'
                    s = ['Dark spots smaller than this are ignored (droppings, cable bits). Too high and a mouse curled ' ...
                        'up small can be lost. Auto: a quarter of the mouse''s size (mouse in the box, 10 s).'];
                case 'MaxJump'
                    s = ['The fastest the mouse can move. If the dot would jump further than this in one frame, it''s ' ...
                        'treated as a tracking mistake. Too low and fast runs get lost. Too high and the dot can jump to ' ...
                        'a shadow. Auto: 100 cm/s, from the scale and the frame rate.'];
                case 'SmoothWin'
                    s = ['Averages the dot''s position over the last few frames so it doesn''t jitter. More gives a ' ...
                        'smoother line, but the dot lags a little behind the mouse. Auto: about 0.1 s of frames.'];
                otherwise
                    s = '';
            end
        end
        %

        function T = trkDefaults()
            T = FcxdLiveTracker.defaultOptions();
            T.pxPerCmCam = 28.8;            % 18 mp4 px/cm (old BehaviorDEPOT value) until calibrated
            T.calibrated = false; T.calibratedAt = ''; T.calibCm = 7;
            T.area = zeros(0, 2);
            T.liveOn = true;
            T.bgTime = '';                  % when the empty-box background was taken
            % SV, November 16, 2026: I added
            % (v1.6.5, Sam 2026-11-16: "run should say confirm like i reuqested. and you shouldnt be able to run without hitting
            % confirm if quicktracking is on. when you confirm for one sessionit should stay confirmed for all sessions after")
            T.confirmed = false;            % QuickTrack setup confirmed once (stays for later sessions)
            %
            % SV, November 18, 2026: I added
            % (v1.6.8, Sam: ROI entries/exits only count after at least this long in or out; "Setting, default 1 s")
            T.entryMinSec = 1;
            T.mousePx2 = 0;     % SV, December 9, 2026: I added (v1.7.8: the mouse's size from the last Auto look, mp4 px2, 0 = not
                                % measured; see applyMouseScale. Not NaN: isequal(NaN, NaN) is false, which broke T28/T34's
                                % "settings unchanged" checks in the full run)
            %
        end

        function v = ifelse(c, a, b)
            if c, v = a; else, v = b; end
        end
        %

        function f = settingsFile()
            f = fullfile(prefdir, 'FCXD_SVv1_settings.mat');
        end

        % SV, November 12, 2026: I added
        function d = desktopDir()
            % where Browse buttons start (Sam: "when i hit browse it should open desktop").
            % Windows' own Desktop folder (also right when it's moved to OneDrive).
            d = '';
            try d = char(System.Environment.GetFolderPath(System.Environment.SpecialFolder.Desktop)); catch, end
            if isempty(d) || ~isfolder(d), d = fullfile(getenv('USERPROFILE'), 'Desktop'); end
            if ~isfolder(d), d = pwd; end
        end
        %

        % SV, November 17, 2026: I added
        function s = bootSec(t)
            % (v1.6.7) a start-up step's time: "0.1 s" under 10 s, "12 s" above
            if ~isfinite(t), s = ''; elseif t < 10, s = sprintf('%.1f s', t); else, s = sprintf('%.0f s', t); end
        end
        %

        % SV, November 17, 2026: I added
        function p = gearIcon()
            % (v1.6.7, pick V1) a 16 px gear for the Compress / Upload settings buttons: the gear character draws
            % too small or clipped in R2020b buttons. Drawn once per MATLAB session into tempdir (8 teeth, a hole),
            % 4x supersampled for smooth edges, grey on transparent
            p = fullfile(tempdir, 'FCXD_SVv1_gear16.png');
            if isfile(p), return; end
            s = 4; n = 16 * s; c = (n + 1) / 2;
            [x, y] = meshgrid(1:n, 1:n);
            r = hypot(x - c, y - c) / s; a = atan2(y - c, x - c);
            tooth = mod(a + pi / 8, pi / 4) < pi / 8;
            m = (r <= 5.6) | (tooth & r <= 7.4);
            m = m & r >= 2.3;
            al = imresize(double(m), 1 / s, 'box');
            rgb = repmat(reshape(uint8([85 85 85]), 1, 1, 3), 16, 16);
            imwrite(rgb, p, 'Alpha', al);
        end
        %

        % SV, November 17, 2026: I added
        function [msg, opts] = clearJobsText(nd, nf)
            % (v1.6.7) the Clear jobs question for nd finished + nf failed jobs, and its buttons
            pl = @(x) FCXD_SVv1.ifelse(x == 1, '', 's');
            redo = 'To redo a failed session later: Video jobs > Session tools > Compress + upload again.';
            stay = 'No files are deleted. Videos still compressing, uploading or waiting stay in the list.';
            if nf == 0
                msg = sprintf(['Removes %d finished row%s from this list.\n' ...
                    'No files are deleted.\nVideos still compressing, uploading or waiting stay in the list.\n' ...
                    'Failed jobs stay so you can retry them.'], nd, pl(nd));
                opts = {'Clear list', 'Cancel'};
            elseif nd == 0
                msg = sprintf('No finished jobs. %d failed.\n\nClear failed: removes the %d failed row%s.\n%s\n\n%s', ...
                    nf, nf, pl(nf), redo, stay);
                opts = {'Clear failed', 'Cancel'};
            else
                msg = sprintf(['%d finished, %d failed.\n\nClear finished: removes the %d finished row%s. ' ...
                    'The failed ones stay so you can retry them.\nClear finished + failed: removes all %d.\n%s\n\n%s'], ...
                    nd, nf, nd, pl(nd), nd + nf, redo, stay);
                opts = {'Clear finished', 'Clear finished + failed', 'Cancel'};
            end
        end
        %

        % SV, November 17, 2026: I added
        function d = browseStart(p)
            % (v1.6.7, Sam: Browse opens "that folder its already pointing to") the folder itself; one not made
            % yet: its nearest existing parent; nothing there: the Desktop
            d = char(p);
            while ~isempty(d) && ~isfolder(d)
                up = fileparts(d);
                if strcmp(up, d), d = ''; else, d = up; end
            end
            if isempty(d), d = FCXD_SVv1.desktopDir(); end
        end
        %

        function d = presetDir()
            % Saved presets live outside the app folder, so installing a new
            % FCXD_SVv1.mlappinstall (which replaces the app folder) never deletes
            % them: <userpath>\FCXD_SVv1\presets (Documents\MATLAB), else prefdir.
            % Presets saved by v1.1 or older (in the app folder) are copied over once.
            u = strtok(char(userpath), pathsep);
            if isempty(u) || ~isfolder(u), u = prefdir; end
            d = fullfile(u, 'FCXD_SVv1', 'presets');
            old = fullfile(fileparts(mfilename('fullpath')), 'presets');
            if ~isfolder(d) && ~isempty(dir(fullfile(old, '*.mat')))
                try
                    mkdir(d);
                    copyfile(fullfile(old, '*.mat'), d);
                catch
                end
            end
        end

        function pr = protocolOf(P)
            % the protocol part of the settings (no ID, folders, ports, devices)
            pr = rmfield(P, intersect(fieldnames(P), {'exp_ID', 'dataDir', 'boxDir', ...
                'controlPort', 'rewardPort', 'audioDevice', 'ffmpegPath', 'autoCopy', 'copyRaw', ...
                'resolution', 'codec', 'crf', 'preset', 'readRate', 'infoBarStyle', 'beamBrokenState', ...
                'syncTTL', 'syncPeriod', 'anDir', 'anTracker', 'anPx2cm', 'setupSeen', 'volume', ...
                'compressNow', 'uploadNow', 'trk', 'trkExclude', 'layout', 'statsBar', 'idFolders', 'trkSetups', 'trkSetup'}));   % SV, November 12, 2026: I added 'compressNow' (v1.5.10: and 'uploadNow'; v1.6.0: 'trk', 'trkExclude'; v1.6.3: 'layout'; v1.6.4: 'statsBar'; SV, December 9, 2026, v1.7.8: 'idFolders', a lab setting, not part of a preset)
        end

        function B = builtinPresets()
            % The three PMA days (user, 2026-11-11), each like the Nov 9 2026 HabD1
            % sessions: baseline 80 s, 9 x 30-s CS+ tones (4000 Hz), ITI 80-150 s,
            % post 80 s, camera + reward Arduino.
            %   Habituation: tone sound OFF = silent tones (TTLs, timeline, info bar still mark them)
            %   Training:    sound on, a 2-s shock in the last 2 s of every tone
            %   Retrieval:   sound on, no shock
            % SV, November 12, 2026: I changed
            % "Test run" = ~2 min rig check (sound on, no shock).
            % to this:
            % "Test run" = 36 s rig check (Sam, 2026-11-12): baseline 10 s, 2 x 10-s tones
            % (sound on), each with a 2-s shock in its last 2 s, 1 s between tones, post 5 s.
            %
            base = struct('cs_plus', 'Tone1', 'cs_minus', 'Tone1', 'tone_freq1', 4000, ...
                'cs_dur', 30, 'us_dur', 2, 'reward_dur', 30, 'run_PG', 1, 'doReward', 1, 'doMiniscope', 0, ...
                'soundOn', true);
            day = base;
            day.t_baseline = 80; day.postHoldTime = 80;
            day.min_trial_int = 80; day.max_trial_int = 150;
            hab = day; hab.expdesign = repmat([1; 0; 0; 0; 0], 1, 9); hab.soundOn = false;
            trn = day; trn.expdesign = repmat([1; 0; 1; 0; 0], 1, 9);
            ret = day; ret.expdesign = repmat([1; 0; 0; 0; 0], 1, 9);
            tst = base;
            tst.cs_dur = 10;
            % SV, November 12, 2026: I changed
            % tst.t_baseline = 10; tst.postHoldTime = 10;
            % tst.min_trial_int = 10; tst.max_trial_int = 15;
            % tst.expdesign = repmat([1; 0; 0; 0; 0], 1, 4);
            % to this:
            % Sam: "2 tones with shocks? 10sec BL, 10sec tone, 5sec post period, 1 sec interval,
            % volume on". Shock length not given: base us_dur = 2 s (same as Training).
            tst.t_baseline = 10; tst.postHoldTime = 5;
            tst.min_trial_int = 1; tst.max_trial_int = 1;
            tst.expdesign = repmat([1; 0; 1; 0; 0], 1, 2);
            tst.soundOn = true;
            %
            % SV, November 11, 2026: I added
            % reward schedule (Sam, 2026-11-11): Habituation every poke, Training and
            % Retrieval variable interval. Test run every poke, so a hand poke pumps at once.
            hab.rewardSchedule = 'every_poke';
            trn.rewardSchedule = 'vi';
            ret.rewardSchedule = 'vi';
            tst.rewardSchedule = 'every_poke';
            %
            B = struct('name', {'Test run', 'Habituation', 'Training', 'Retrieval'}, ...
                'protocol', {tst, hab, trn, ret});
        end

        function P = loadSettings()
            P = FCXD_SVv1.defaultSettings();
            f = FCXD_SVv1.settingsFile();
            if isfile(f)
                try
                    s = load(f, 'P');
                    fn = fieldnames(s.P);
                    for k = 1:numel(fn)
                        if isfield(P, fn{k}), P.(fn{k}) = s.P.(fn{k}); end
                    end
                    % SV, November 12, 2026: I added
                    % v1.5.5 has no "Copy to Box" checkbox: an empty Box folder means no copy.
                    % If copying was switched off before, keep it off by emptying the folder.
                    if isfield(s.P, 'autoCopy') && ~s.P.autoCopy, P.boxDir = ''; end
                    P.autoCopy = true;
                    %
                catch
                end
            end
        end
    end

    methods
        function saveSettings(app)
            % SV, November 16, 2026: I changed
            % if app.Quiet, return; end      % tests never overwrite your settings
            % to this:  (v1.6.6: a test that turns Quiet off to see the start window must still never save your settings)
            try app.trkSetupStore(); catch, end   % SV, December 9, 2026: I added (v1.7.8: the setup in use keeps up, see trkSetupStore)
            if app.Quiet || app.NoSave, return; end      % tests never overwrite your settings
            %
            P = app.P; %#ok<PROPLC>
            try save(FCXD_SVv1.settingsFile(), 'P'); catch, end
        end

        function setP(app, name, value)
            app.P.(name) = value;
            switch name
                case {'cs_dur', 'min_trial_int', 'max_trial_int', 't_baseline', ...
                      'postHoldTime', 'reward_dur', 'us_dur'}
                    app.drawDesign();
                % SV, December 9, 2026: I added
                % (v1.7.8) "Folders from the ID": the folder graphic, the ID hint and the photo's Day follow it
                case 'idFolders'
                    app.showIdHint();
                    app.showIdParse();
                %
                case 'dataDir'
                    app.Disk.folder = '';
                    app.checkDisk(false);
                    app.showIdParse();   % SV, December 4, 2026: I added (v1.7.6: the folder graphic follows Record to)
                case 'exp_ID'
                    app.showIdParse(value);
                    app.scheduleForDay(value);   % SV, November 16, 2026: I added (v1.6.5, Sam: the Day sets the reward schedule)
                case 'beamBrokenState'
                    app.H.logger.BeamBrokenState = value;
                case {'soundOn', 'volume'}
                    app.showSound();
                % SV, November 11, 2026: I added
                case {'doReward', 'rewardSchedule'}
                    app.showRewardSchedule();
                %
                % SV, November 12, 2026: I added
                case {'boxDir', 'copyRaw'}
                    app.showBoxCopy();
                    app.showIdParse();   % SV, December 4, 2026: I added (v1.7.6: the folder graphic follows Copy to Box)
                % SV, November 12, 2026: I changed
                % case 'compressNow'
                %     if value && app.isPaused()
                %         app.logMsg('Videos already waiting stay paused: press Resume (Video jobs).');
                %     end
                % to this:
                % (v1.5.10: waiting videos are released with Compress now / Upload now, not Resume)
                case {'compressNow', 'uploadNow'}
                    st = 'compress'; if strcmp(name, 'uploadNow'), st = 'upload'; end
                    try app.syncHoldFlags(); app.showRunHold(); catch, end   % SV, November 16, 2026: I added (v1.6.6, Run | Hold)
                    % SV, November 16, 2026: I changed
                    % if value && app.countJobs(['waiting to ' st]) > 0
                    % to this:  (v1.6.6: the Run | Hold switches let the waiting videos go themselves; no such note then)
                    if value && app.countJobs(['waiting to ' st]) > 0 && ~(isfield(app.U, 'swCompress') && isvalid(app.U.swCompress))
                    %
                        app.logMsg(sprintf('Videos already waiting to %s keep waiting: press %s now (Video jobs).', ...
                            st, [upper(st(1)) st(2:end)]));
                    end
                %
                %
            end
            % SV, November 17, 2026: I added  (v1.6.7, pick V1: the grey lines under Compress / Upload follow the settings)
            if any(strcmp(name, {'infoBarStyle', 'statsBar', 'resolution', 'codec', 'crf', 'preset', 'readRate', ...
                    'copyRaw', 'boxDir'}))
                try app.showVideoSettings(); catch, end
            end
            %
        end

        % SV, November 12, 2026: I added
        % SV, November 13, 2026: I changed
        % function showBoxCopy(app)
        %     % Layout F: copying to Box is on when the "Copy to Box" folder is filled in.
        %     % The raw .avi checkbox only works then; its warning shows only while it is ticked.
        %     if ~isfield(app.U, 'sessionGrid') || ~isvalid(app.U.sessionGrid), return; end
        %     hasBox = ~isempty(strtrim(app.P.boxDir));
        %     app.P.autoCopy = true;      % no checkbox any more (v1.5.5)
        %     if hasBox, app.U.copyRaw.Enable = 'on'; else, app.U.copyRaw.Enable = 'off'; end
        %     % SV, November 12, 2026: I added
        %     % (v1.5.10, Sam's pick A: no Box folder = nothing to upload: greyed with a hint)
        %     if isfield(app.U, 'uploadNow') && isvalid(app.U.uploadNow)
        %         en = 'off'; if hasBox && ~app.Running, en = 'on'; end
        %         app.U.uploadNow.Enable = en;
        %         rh2 = app.U.jobGrid.RowHeight;
        %         if hasBox
        %             rh2{app.U.upHintRow} = 0;  app.U.uploadHint.Visible = 'off';
        %         else
        %             rh2{app.U.upHintRow} = 14; app.U.uploadHint.Visible = 'on';
        %         end
        %         app.U.jobGrid.RowHeight = rh2;
        %     end
        %     %
        %     warnOn = hasBox && logical(app.P.copyRaw);
        %     rh = app.U.sessionGrid.RowHeight;
        %     if warnOn
        %         rh{app.U.rawWarnRow} = 26; app.U.rawWarn.Visible = 'on';
        %     else
        %         rh{app.U.rawWarnRow} = 0;  app.U.rawWarn.Visible = 'off';
        %     end
        %     app.U.sessionGrid.RowHeight = rh;
        % end
        % to this:
        % (v1.6.2: the raw .avi checkbox and its warning are in Video jobs, row 3, with the hint)
        function showBoxCopy(app)
            % copying to Box is on when the "Copy to Box" folder is filled in. Without it: Upload to Box
            % and the raw .avi checkbox are greyed and "Set Copy to Box first" shows; the raw warning
            % shows only while the raw .avi will really be uploaded
            hasBox = ~isempty(strtrim(app.P.boxDir));
            app.P.autoCopy = true;      % no checkbox any more (v1.5.5)
            if isfield(app.U, 'uploadNow') && isvalid(app.U.uploadNow)
                en = 'off'; if hasBox && ~app.Running, en = 'on'; end
                app.U.uploadNow.Enable = en;
            end
            if ~isfield(app.U, 'jobRawGrid') || ~isvalid(app.U.jobRawGrid), return; end
            if hasBox, app.U.copyRaw.Enable = 'on'; else, app.U.copyRaw.Enable = 'off'; end
            % SV, November 17, 2026: I added  (v1.6.7, pick V1: the Upload row's grey line says it all; nothing to size)
            if isfield(app.U, 'videoV1')
                app.U.uploadHint.Visible = 'off';
                app.U.rawWarn.Visible = 'off';
                app.showVideoSettings();
                app.showRunHold();
                return;
            end
            %
            % SV, November 16, 2026: I added  (v1.6.6: the raw box and its warning are in the Session panel now)
            if isfield(app.U, 'videoGrid') && isvalid(app.U.videoGrid)
                warnOn = hasBox && logical(app.P.copyRaw);
                app.U.uploadHint.Visible = FCXD_SVv1.ifelse(hasBox, 'off', 'on');
                app.U.rawWarn.Visible = FCXD_SVv1.ifelse(warnOn, 'on', 'off');
                r = app.U.videoGrid.RowHeight; r{5} = FCXD_SVv1.ifelse(warnOn, 26, 0); app.U.videoGrid.RowHeight = r;
                app.showRunHold();
                app.fitVideoRows();
                return;
            end
            %
            warnOn = hasBox && logical(app.P.copyRaw);
            g3 = app.U.jobRawGrid; r3 = g3.RowHeight;
            r3{1} = FCXD_SVv1.ifelse(hasBox, 0, 14);  app.U.uploadHint.Visible = FCXD_SVv1.ifelse(hasBox, 'off', 'on');
            r3{2} = 20;
            r3{3} = FCXD_SVv1.ifelse(warnOn, 26, 0);  app.U.rawWarn.Visible = FCXD_SVv1.ifelse(warnOn, 'on', 'off');
            g3.RowHeight = r3;
            rh2 = app.U.jobGrid.RowHeight;
            rh2{app.U.upHintRow} = r3{1} + r3{2} + r3{3} + 2 * g3.RowSpacing;
            app.U.jobGrid.RowHeight = rh2;
        end
        %
        %
    end

    % =====================================================================
    % UI
    methods   % UI building, ROIs, presets (public so tests can drive them)
        function buildUI(app)
            % SV, November 21, 2026: I changed
            % ttl = 'FCXD_SVv1 - Fear Conditioning + Reward';
            % to this:
            % (v1.7.3, Sam's version naming, asked "Should the main app's title show "FCXD_SVv1.7.2", matching the Plot
            % add-on's "FCXD_Plot_SVv1.0.0"?": "sure". The version joined to the name: FCXD_SVv1.7.3)
            ttl = [FCXD_SVv1.versionName() ' - Fear Conditioning + Reward'];
            %
            if app.Simulate, ttl = [ttl '   [SIMULATION - no hardware]']; end
            % SV, November 12, 2026: I changed
            % app.Fig = uifigure('Name', ttl, 'Position', [60 60 1320 820], ...
            % to this:
            % (80 px taller for the new Video jobs rows, if the screen has room)
            ss = get(0, 'ScreenSize');
            figH = max(820, min(900, ss(4) - 140));
            % SV, November 18, 2026: I changed
            % app.Fig = uifigure('Name', ttl, 'Position', [60 50 1320 figH], ...
            %     'CloseRequestFcn', @(~, ~) app.onClose());
            % to this:
            % (Sam: "the starting menu at app start up needs to remain at the front of the screen ... the app gui opens
            % on top of it so i can't see the loading progress". While the start-up window is open, the app window is
            % built hidden; bootClose shows it when every step is done.)
            bootOn = isfield(app.Boot, 'fig') && ~isempty(app.Boot.fig) && isvalid(app.Boot.fig);
            app.Fig = uifigure('Name', ttl, 'Position', [60 50 1320 figH], ...
                'Visible', FCXD_SVv1.ifelse(bootOn, 'off', 'on'), ...
                'CloseRequestFcn', @(~, ~) app.onClose());
            %
            % SV, December 7, 2026: I added  (v1.7.6: openPlot finds an open FCXD_SVv1 window by this, see findOpen)
            setappdata(app.Fig, 'FCXD_SVv1', app);
            %
            % SV, November 12, 2026: I added
            % (v1.5.10, Sam's pick B: Session + Rig share the left column, which needs ~950 px;
            % the rig screen is 1920 x 1080, so open full screen there)
            if ss(4) >= 1000, app.Fig.WindowState = 'maximized'; end
            %
            % banner row (hidden unless something this computer needs is missing) + the 3 columns
            outer = uigridlayout(app.Fig, [2 1]);
            outer.RowHeight = {0, '1x'};
            outer.Padding = [0 0 0 0];
            outer.RowSpacing = 0;
            app.U.outer = outer;
            bn = uigridlayout(outer, [1 2]);
            bn.Layout.Row = 1;
            bn.ColumnWidth = {'1x', 120};
            bn.Padding = [10 4 10 4];
            bn.BackgroundColor = [1 0.95 0.8];
            app.U.banner = uilabel(bn, 'Text', '', 'FontColor', [0.5 0.3 0], 'FontWeight', 'bold', 'WordWrap', 'on');
            app.U.bannerBtn = uibutton(bn, 'Text', 'Show me how', 'ButtonPushedFcn', @(~, ~) app.showSetup());
            % SV, November 13, 2026: I changed
            % g = uigridlayout(outer, [1 3]);
            % to this:
            % (v1.6.3, Sam: "it would be great if the panels could be resized manually": 5 columns, the
            % middle-left and middle-right ones are the drag bars (dividers) between the 3 columns)
            g = uigridlayout(outer, [1 5]);
            g.ColumnSpacing = 2;
            %
            g.Layout.Row = 2;
            % SV, November 12, 2026: I changed
            % g.ColumnWidth = {390, '1x', 380};
            % to this:
            % (v1.5.10, Sam's pick: right column 500 px so the Video jobs table shows
            % "waiting to compress" and the finished-row checklist on one line)
            % SV, November 13, 2026: I changed
            % g.ColumnWidth = FCXD_SVv1.MAIN_COLS;
            % to this:
            g.ColumnWidth = app.mainCols();      % (v1.6.3: the widths Sam dragged, else MAIN_COLS)
            %
            %
            g.RowHeight = {'1x'};
            % SV, November 11, 2026: I added
            app.U.mainGrid = g;    % the Plot tab folds the Session + Rig columns away (layout A)
            %
            % SV, December 7, 2026: I added
            % (v1.7.6 Plot only: the tabs, with only Plot to be filled, and nothing else. buildRest builds the Session,
            % Design, Run and Rig parts when the rig is started)
            if app.PlotOnly
                app.buildDesignPanel(g, 'tabs');
                return;
            end
            %

            % SV, November 12, 2026: I changed
            % app.buildSessionPanel(g);
            % to this:
            % (v1.5.10, Sam's pick B: left column = Session, then Rig under it)
            % SV, November 13, 2026: I changed
            % lc = uigridlayout(g, [2 1]);
            % lc.Layout.Row = 1; lc.Layout.Column = 1;
            % lc.Padding = [0 0 0 0]; lc.RowSpacing = 8;
            % lc.RowHeight = {'1x', 186};
            % to this:
            % (v1.6.2, Sam: no empty space at the bottom of the Session box: the box is as tall as its
            % content (fitSessionPanel sets row 1), the Rig box right under it, the rest of the column free)
            % SV, November 13, 2026: I changed
            % lc = uigridlayout(g, [3 1]); lc.Layout.Row = 1; lc.Layout.Column = 1;
            % lc.Padding = [0 0 0 0]; lc.RowSpacing = 8;
            % lc.RowHeight = {600, 186, '1x'};
            % to this:
            % (v1.6.3: a drag bar between Session and Rig, row 2)
            lc = uigridlayout(g, [4 1]); lc.Layout.Row = 1; lc.Layout.Column = 1;
            lc.Padding = [0 0 0 0]; lc.RowSpacing = 2;
            lc.RowHeight = {600, 8, 186, '1x'};
            %
            %
            app.U.leftCol = lc;
            app.buildSessionPanel(lc);
            %
            app.buildDesignPanel(g);
            app.buildRigPanel(g);
            % SV, November 19, 2026: I added
            % (v1.6.8, Sam: the Wilke DeNardo Labs logo "in the open space below the rig window", pick 1
            % (colour, horizontal), "just position it against the bottom of that open space")
            app.buildLabLogo(lc);
            %
            % SV, November 13, 2026: I added
            % (v1.6.3, Sam: resizable panels) the 4 drag bars, and one window listener for the press on
            % them (a listener, so the Plot tab's and Tracking setup's own mouse callbacks stay as they are)
            app.U.divL = app.makeDivider(g, 1, 2, 'left');
            app.U.divR = app.makeDivider(g, 1, 4, 'right');
            app.U.divS = app.makeDivider(lc, 2, 1, 'session');
            app.U.divRun = app.makeDivider(app.U.rightCol, 2, 1, 'run');
            app.U.divRt = app.makeDivider(app.U.rightCol, 4, 1, 'retrack');   % SV, November 20, 2026: I added (v1.7.1: Video jobs / Re-track, Sam)
            app.U.divListen = addlistener(app.Fig, 'WindowMousePress', @(~, e) app.dividerPress(e));
            app.applyLayout();
            %
        end

        % SV, November 19, 2026: I added
        function buildLabLogo(app, lc)
            % (v1.6.8) the lab logo in the left column's free row (row 4, under the Rig box), as wide as the
            % column allows (16 px from each side), against the bottom (8 px up); it shrinks only when the
            % row gets shorter than the logo. Never faded while recording (setEditing's keep list). No file
            % (branding\wilke_denardo_labs_logo.png) = the space stays empty, nothing else changes.
            f = fullfile(fileparts(mfilename('fullpath')), 'branding', 'wilke_denardo_labs_logo.png');
            if ~isfile(f), return; end
            try
                lg = uigridlayout(lc, [1 1]); lg.Layout.Row = 4; lg.Layout.Column = 1;
                lg.Padding = [16 8 16 8];
                app.U.labLogo = uiimage(lg, 'ImageSource', f, 'ScaleMethod', 'fit', ...
                    'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'Tooltip', 'Wilke DeNardo Labs');
            catch err
                try app.logMsg(['Lab logo not shown: ' err.message]); catch, end
            end
        end
        %

        % ----------------------------------------------------- left column
        function buildSessionPanel(app, g)
            p = uipanel(g, 'Title', 'Session', 'FontWeight', 'bold');
            p.Layout.Row = 1; p.Layout.Column = 1;
            % SV, November 12, 2026: I added
            app.U.sessionPanel = p;      % v1.5.10 layout test
            %
            % SV, November 13, 2026: I added  (v1.6.3: dragged shorter than its content, it scrolls)
            try p.Scrollable = 'on'; catch, end
            %
            % SV, November 12, 2026: I changed
            % gl = uigridlayout(p, [21 3]);
            % to this:
            % SV, November 13, 2026: I changed
            % gl = uigridlayout(p, [23 3]);
            % to this:
            % (v1.6.2: Record to, Experiment ID and Copy to Box are one row each, with their lines inside)
            % SV, December 4, 2026: I changed
            % gl = uigridlayout(p, [15 3]);
            % to this:  (v1.7.6: + the folder graphic, row 5)
            gl = uigridlayout(p, [16 3]);
            %
            %
            %
            gl.ColumnWidth = {150, '1x', 70};
            % SV, November 12, 2026: I changed
            % gl.RowHeight = [{22, 22, 22, 40, 28}, repmat({22}, 1, 13), {150}, {22}, {'1x'}];
            % to this:
            % rows 6-9 = Copy to Box folder, its hint, raw .avi checkbox, raw warning (0 = hidden)
            % SV, November 12, 2026: I changed
            % gl.RowHeight = [{22, 22, 22, 40, 28}, {22, 40, 22, 0}, repmat({22}, 1, 10), {132}, {22}, {'1x'}, {0}];   % last row: spare (Reward-only hidden)
            % to this:
            % (v1.5.10: two-line ID hint 30 px; stimulus tabs only as tall as FM needs; Rig fits below)
            % SV, November 13, 2026: I changed
            % gl.RowHeight = [{22, 22, 22, 30, 28}, {22, 40, 22, 0}, repmat({22}, 1, 10), {108}, {24}, {'1x'}, {0}];   % last row: spare (Reward-only hidden)
            % to this:
            % (v1.6.0, Sam: "put setup check and help and pins and the version number at the very top
            % of session panel in that order": that row moves from under the stimulus tabs to row 1)
            % SV, November 13, 2026: I changed
            % gl.RowHeight = [{24}, {22, 22, 22, 30, 28}, {22, 40, 22, 0}, repmat({22}, 1, 10), {108}, {'1x'}, {0}];   % last row: spare (Reward-only hidden)
            % to this:
            % (v1.6.2, Sam: related lines closer, the tone box without empty space, no empty space at the
            % bottom of the panel: the groups' heights (Record to 22+2+20, Experiment ID 22+1+26+1+28,
            % Copy to Box 22+1+28+1+18, +27 with the raw warning), the stimulus tabs as tall as the tab
            % shown needs (fitStimTabs), and the panel as tall as all that (fitSessionPanel))
            % SV, December 4, 2026: I changed
            % gl.RowHeight = [{24}, {44, 78, 51}, repmat({22}, 1, 10), {56}];
            % to this:  (v1.7.6, Sam: Experiment ID first (22+1+26, its read-back line gone), Record to, Copy to Box,
            % then the folder graphic (7 x 15 + 4))
            % SV, December 5, 2026: I changed
            % gl.RowHeight = [{24}, {49, 44, 51, 109}, repmat({22}, 1, 10), {56}];
            % to this:  (Sam 2026-12-05: "D2", "include the ?": the folder graphic back to D2, 4 x 17 + 6)
            gl.RowHeight = [{24}, {49, 44, 51, 74}, repmat({22}, 1, 10), {56}];
            %
            %
            %
            %
            %
            %
            gl.RowSpacing = 5;
            r = 0;
            % SV, November 13, 2026: I added
            % (the top row: Setup check, Help & pins, version, in Sam's order)
            r = r + 1;
            hb = uigridlayout(gl, [1 3]); hb.Padding = [0 0 0 0]; hb.ColumnSpacing = 6;
            hb.ColumnWidth = {'fit', 'fit', '1x'};
            place(hb, r, [1 3]);
            app.U.setupBtn = uibutton(hb, 'Text', 'Setup check', ...
                'Tooltip', 'What this computer needs for FCXD_SVv1, what is missing, and how to get it', ...
                'ButtonPushedFcn', @(~, ~) app.showSetup());
            app.U.help = uibutton(hb, 'Text', 'Help & pins', 'ButtonPushedFcn', @(~, ~) app.showHelp());
            % SV, November 13, 2026: I changed
            % app.U.version = uilabel(hb, 'Text', ['FCXD_SVv1 v' FCXD_SVv1.VERSION], 'FontColor', [0.5 0.5 0.5], ...
            %     'FontSize', 10, 'HorizontalAlignment', 'right');
            % to this:
            % (v1.6.2, Sam: "it should be FCXD_SVv1.6.0 (13Nov2026)")
            app.U.version = uilabel(hb, 'Text', FCXD_SVv1.versionLabel(), 'FontColor', [0.5 0.5 0.5], ...
                'FontSize', 10, 'HorizontalAlignment', 'right');
            %
            %

            % SV, November 13, 2026: I changed
            % % SV, November 12, 2026: I changed
            % % r = r + 1; lab(gl, r, 'Data root');
            % % to this:
            % r = r + 1; lab(gl, r, 'Record to');
            % %
            % app.U.dataDir = uieditfield(gl, 'text', 'Value', app.P.dataDir, ...
            %     'Tooltip', 'Experiment folder, e.g. D:\FCXD_data\2026-11-10_Fiber.PMA. Sessions go in <group>_<Day>\<session>\ inside it.', ...
            %     'ValueChangedFcn', @(s, ~) app.setP('dataDir', strtrim(s.Value)));
            % place(app.U.dataDir, r, 2);
            % app.U.dataBrowse = uibutton(gl, 'Text', 'Browse', 'ButtonPushedFcn', @(~, ~) app.browse('dataDir'));
            % place(app.U.dataBrowse, r, 3);
            % r = r + 1;
            % app.U.diskLabel = uilabel(gl, 'Text', 'Disk: not checked yet', 'WordWrap', 'on', 'FontSize', 11);
            % place(app.U.diskLabel, r, [1 2]);
            % app.U.diskTest = uibutton(gl, 'Text', 'Test', 'ButtonPushedFcn', @(~, ~) app.checkDisk(true));
            % place(app.U.diskTest, r, 3);
            % r = r + 1; lab(gl, r, 'Experiment ID');
            % app.U.expID = uieditfield(gl, 'text', 'Value', app.P.exp_ID, ...
            %     'ValueChangingFcn', @(~, e) app.showIdParse(e.Value), ...
            %     'ValueChangedFcn', @(s, ~) app.setP('exp_ID', strtrim(s.Value)));
            % place(app.U.expID, r, [2 3]);
            % r = r + 1;
            % % SV, November 12, 2026: I changed
            % % app.U.idHint = uilabel(gl, 'FontSize', 10, 'FontColor', [0.45 0.45 0.45], 'WordWrap', 'on', ...
            % %     'Text', ['e.g. PVFP_01_tms_TrainD1_SV_Nov10  or  Fib.PMA_1_HabD1_SV_Nov9' newline ...
            % %              'Subject_group_Day_Initials_MonDD  (group sham/tms optional; Day HabD1-3, TrainD1-3, Retr; +s1/s2)']);
            % % to this:
            % % (v1.5.10, Sam's exact two lines; fcxd_parse_id is unchanged, IDs without a condition still work)
            % app.U.idHint = uilabel(gl, 'FontSize', 10, 'FontColor', [0.45 0.45 0.45], 'WordWrap', 'on', ...
            %     'Text', ['experiment_subject_condition_day_initials_MonDD' newline ...
            %              '(e.g. PVFP_01_tms_TrainD1_SV_Nov12)']);
            % %
            % place(app.U.idHint, r, [1 3]);
            % r = r + 1;
            % app.U.idParse = uilabel(gl, 'Text', '', 'FontSize', 10, 'WordWrap', 'on');
            % place(app.U.idParse, r, [1 3]);
            % % SV, November 12, 2026: I changed
            % % r = r + 1; lab(gl, r, 'Box root (copy to)');
            % % to this:
            % % (layout F, Sam 2026-11-12: no "Copy to Box" checkbox; an empty folder = no copy)
            % r = r + 1; lab(gl, r, 'Copy to Box');
            % %
            % app.U.boxDir = uieditfield(gl, 'text', 'Value', app.P.boxDir, ...
            %     'ValueChangedFcn', @(s, ~) app.setP('boxDir', strtrim(s.Value)));
            % place(app.U.boxDir, r, 2);
            % app.U.boxBrowse = uibutton(gl, 'Text', 'Browse', 'ButtonPushedFcn', @(~, ~) app.browse('boxDir'));
            % place(app.U.boxBrowse, r, 3);
            % % SV, November 12, 2026: I changed
            % % r = r + 1;
            % % app.U.autoCopy = uicheckbox(gl, 'Text', 'Copy .mp4/.mat/.txt to Box', 'Value', app.P.autoCopy, ...
            % %     'ValueChangedFcn', @(s, ~) app.setP('autoCopy', s.Value));
            % % place(app.U.autoCopy, r, [1 2]);
            % % app.U.copyRaw = uicheckbox(gl, 'Text', '+ raw', 'Value', app.P.copyRaw, ...
            % %     'Tooltip', 'Also copy the raw .avi (~50 GB per session) to Box', ...
            % %     'ValueChangedFcn', @(s, ~) app.setP('copyRaw', s.Value));
            % % place(app.U.copyRaw, r, 3);
            % % to this:
            % r = r + 1;
            % app.U.boxHint = uilabel(gl, 'FontSize', 10, 'FontColor', [0.45 0.45 0.45], 'WordWrap', 'on', ...
            %     'Text', ['Empty = no copy. After each session the video is compressed in the background; ' ...
            %              'then _preprocessed.mp4 .mat .txt .csv .wav are copied here.']);
            % place(app.U.boxHint, r, [1 3]);
            % r = r + 1;
            % app.U.copyRaw = uicheckbox(gl, 'Text', 'Include raw .avi (large, multi-GB)', 'Value', app.P.copyRaw, ...
            %     'FontSize', 10, ...
            %     'ValueChangedFcn', @(s, ~) app.setP('copyRaw', s.Value));
            % place(app.U.copyRaw, r, [1 3]);
            % r = r + 1;   % shown only while the raw .avi will really be copied
            % app.U.rawWarn = uilabel(gl, 'FontSize', 9, 'WordWrap', 'on', ...
            %     'FontColor', [0.52 0.33 0.02], 'BackgroundColor', [1 0.94 0.80], ...
            %     'Text', [' Big upload can overlap next recording and drop frames or crash.' ...
            %              ' Raw stays in og_large_vids folder.']);
            % place(app.U.rawWarn, r, [1 3]);
            % app.U.sessionGrid = gl;
            % app.U.rawWarnRow = r;
            % app.showBoxCopy();
            % %
            % to this:
            % (v1.6.2, Sam: "related things should have less space between them (like the record to line and
            % the disk line. or the copy to box and empty=no copy and checkbox include raw avi lines.)". Each
            % group is its own small grid with 1-2 px between its lines; the groups keep the panel's spacing)
            % SV, December 4, 2026: I changed
            % % group 1: Record to + its disk line
            % r = r + 1;
            % ga = uigridlayout(gl, [2 3]); ga.Padding = [0 0 0 0]; ga.ColumnWidth = gl.ColumnWidth;
            % ga.ColumnSpacing = gl.ColumnSpacing; ga.RowSpacing = 2; ga.RowHeight = {22, 20};
            % place(ga, r, [1 3]);
            % lab(ga, 1, 'Record to');
            % app.U.dataDir = uieditfield(ga, 'text', 'Value', app.P.dataDir, ...
            %     'Tooltip', 'Experiment folder, e.g. D:\FCXD_data\2026-11-10_Fiber.PMA. Sessions go in <group>_<Day>\<session>\ inside it.', ...
            %     'ValueChangedFcn', @(s, ~) app.setP('dataDir', strtrim(s.Value)));
            % place(app.U.dataDir, 1, 2);
            % app.U.dataBrowse = uibutton(ga, 'Text', 'Browse', 'ButtonPushedFcn', @(~, ~) app.browse('dataDir'));
            % place(app.U.dataBrowse, 1, 3);
            % app.U.diskLabel = uilabel(ga, 'Text', 'Disk: not checked yet', 'WordWrap', 'on', 'FontSize', 11);
            % place(app.U.diskLabel, 2, [1 2]);
            % app.U.diskTest = uibutton(ga, 'Text', 'Test', 'ButtonPushedFcn', @(~, ~) app.checkDisk(true));
            % place(app.U.diskTest, 2, 3);
            % % group 2: Experiment ID + its two hint lines
            % r = r + 1;
            % gb = uigridlayout(gl, [3 3]); gb.Padding = [0 0 0 0]; gb.ColumnWidth = gl.ColumnWidth;
            % gb.ColumnSpacing = gl.ColumnSpacing; gb.RowSpacing = 1; gb.RowHeight = {22, 26, 28};
            % place(gb, r, [1 3]);
            % lab(gb, 1, 'Experiment ID');
            % app.U.expID = uieditfield(gb, 'text', 'Value', app.P.exp_ID, ...
            %     'ValueChangingFcn', @(~, e) app.showIdParse(e.Value), ...
            %     'ValueChangedFcn', @(s, ~) app.setP('exp_ID', strtrim(s.Value)));
            % place(app.U.expID, 1, [2 3]);
            % app.U.idHint = uilabel(gb, 'FontSize', 10, 'FontColor', [0.45 0.45 0.45], 'WordWrap', 'on', ...
            %     'Text', ['experiment_subject_condition_day_initials_MonDD' newline ...
            %              '(e.g. PVFP_01_tms_TrainD1_SV_Nov12)']);
            % place(app.U.idHint, 2, [1 3]);
            % app.U.idParse = uilabel(gb, 'Text', '', 'FontSize', 10, 'WordWrap', 'on');
            % place(app.U.idParse, 3, [1 3]);
            % to this:  (v1.7.6, Sam: "i think experiment ID should go on top, and record to should go under it. that
            % way the paths will be next to each other, and the path graphic will be relevant to both". The green
            % read-back line is replaced by the folder graphic under Copy to Box (group 4, Sam's pick D2))
            % group 1: Experiment ID + its hint lines
            r = r + 1;
            gb = uigridlayout(gl, [2 3]); gb.Padding = [0 0 0 0]; gb.ColumnWidth = gl.ColumnWidth;
            gb.ColumnSpacing = gl.ColumnSpacing; gb.RowSpacing = 1; gb.RowHeight = {22, 26};
            place(gb, r, [1 3]);
            lab(gb, 1, 'Experiment ID');
            app.U.expID = uieditfield(gb, 'text', 'Value', app.P.exp_ID, ...
                'ValueChangingFcn', @(~, e) app.showIdParse(e.Value), ...
                'ValueChangedFcn', @(s, ~) app.setP('exp_ID', strtrim(s.Value)));
            place(app.U.expID, 1, [2 3]);
            app.U.idHint = uilabel(gb, 'FontSize', 10, 'FontColor', [0.45 0.45 0.45], 'WordWrap', 'on', ...
                'Text', ['experiment_subject_condition_day_initials_MonDD' newline ...
                         '(e.g. PVFP_01_tms_TrainD1_SV_Nov12)']);
            % SV, December 10, 2026: I changed
            % place(app.U.idHint, 2, [1 3]);
            % to this:  (v1.7.9, Sam 2026-12-10: "the ID folders checkbox should go in the empty space here in the bottom
            % right corner", right of the hint lines. Moved here from the Trigger miniscope row, unchanged)
            place(app.U.idHint, 2, [1 2]);
            app.U.idFolders = uicheckbox(gb, 'Text', 'ID folders', 'Value', app.idFoldersOn(), ...
                'Tooltip', ['On: the Experiment ID (Subject_group_Day_Initials_Date) builds the folders, ' ...
                'Record to\group_Day\ID\. Off: any ID, and each session is saved in Record to\ID\. ' ...
                'The Plot tab may not find sessions saved that way.'], ...
                'ValueChangedFcn', @(s, ~) app.setP('idFolders', logical(s.Value)));
            place(app.U.idFolders, 2, 3);
            %
            app.showIdHint();   % SV, December 9, 2026: I added (v1.7.8: the switch may be saved off)
            % group 2: Record to + its disk line
            r = r + 1;
            ga = uigridlayout(gl, [2 3]); ga.Padding = [0 0 0 0]; ga.ColumnWidth = gl.ColumnWidth;
            ga.ColumnSpacing = gl.ColumnSpacing; ga.RowSpacing = 2; ga.RowHeight = {22, 20};
            place(ga, r, [1 3]);
            lab(ga, 1, 'Record to');
            app.U.dataDir = uieditfield(ga, 'text', 'Value', app.P.dataDir, ...
                'Tooltip', ['The experiment folder, named YYYY-MM-DD_experiment (e.g. D:\2026-11-30_SST.hM4Di.IT.CGaMP_PMA_TMS). ' ...
                            'FCXD makes <condition_day>\<Experiment ID>\ inside it for each session.'], ...
                'ValueChangedFcn', @(s, ~) app.setP('dataDir', strtrim(s.Value)));
            place(app.U.dataDir, 1, 2);
            app.U.dataBrowse = uibutton(ga, 'Text', 'Browse', 'ButtonPushedFcn', @(~, ~) app.browse('dataDir'));
            place(app.U.dataBrowse, 1, 3);
            app.U.diskLabel = uilabel(ga, 'Text', 'Disk: not checked yet', 'WordWrap', 'on', 'FontSize', 11);
            place(app.U.diskLabel, 2, [1 2]);
            app.U.diskTest = uibutton(ga, 'Text', 'Test', 'ButtonPushedFcn', @(~, ~) app.checkDisk(true));
            place(app.U.diskTest, 2, 3);
            %
            % group 3: Copy to Box + its hint (Sam: the raw .avi checkbox "is more related to video jobs
            % background": it and its warning moved there, see buildVideoJobsPanel)
            r = r + 1;
            gc = uigridlayout(gl, [2 3]); gc.Padding = [0 0 0 0]; gc.ColumnWidth = gl.ColumnWidth;
            gc.ColumnSpacing = gl.ColumnSpacing; gc.RowSpacing = 1; gc.RowHeight = {22, 28};
            place(gc, r, [1 3]);
            % SV, December 4, 2026: I changed
            % lab(gc, 1, 'Copy to Box');
            % to this:  (v1.7.6, Sam: "the description under box can go into a ? icon popup next to Copy to Box" and
            % "since the description will have its own space, you can fill in more useful info": a "?" button beside
            % the label, its text on hover and in a message box on click; the grey line under it is hidden, below)
            gq = uigridlayout(gc, [1 3]); gq.Padding = [0 0 0 0]; gq.ColumnSpacing = 4;
            gq.ColumnWidth = {'fit', 20, '1x'};
            place(gq, 1, 1);
            uilabel(gq, 'Text', 'Copy to Box');
            app.U.boxHelp = uibutton(gq, 'Text', '?', 'FontSize', 11, 'FontWeight', 'bold', ...
                'Tooltip', FCXD_SVv1.boxHelpText(), 'ButtonPushedFcn', @(~, ~) app.showBoxHelp());
            %
            app.U.boxDir = uieditfield(gc, 'text', 'Value', app.P.boxDir, ...
                'ValueChangedFcn', @(s, ~) app.setP('boxDir', strtrim(s.Value)));
            place(app.U.boxDir, 1, 2);
            app.U.boxBrowse = uibutton(gc, 'Text', 'Browse', 'ButtonPushedFcn', @(~, ~) app.browse('boxDir'));
            place(app.U.boxBrowse, 1, 3);
            app.U.boxHint = uilabel(gc, 'FontSize', 10, 'FontColor', [0.45 0.45 0.45], 'WordWrap', 'on', ...
                'Text', ['Empty = no copy. After each session the video is compressed in the background; ' ...
                         'then _preprocessed.mp4 .mat .txt .csv .wav are copied here.']);
            place(app.U.boxHint, 2, [1 3]);
            app.U.boxHint.Visible = 'off';   % SV, December 4, 2026: I added (v1.7.6: its text is in the "?" now; row 2 is 0 high)
            app.U.sessionOuter = struct('grid', gl, 'boxRow', r);
            % SV, December 4, 2026: I added
            % group 4: the folder graphic (v1.7.6, Sam's pick D2 + the template rules: "its also to show the template
            % for how the folder stucture should look like it so people unfamiliar with it can understand and quickly
            % create it"). Left: this session's folders, filled in as the ID and the paths are typed (showIdParse);
            % (Sam then picked E1, "E1 maybe?", with "instead of this video, .mat, logs say .mp4, .mat, .txt, [anything
            % else]"): left the template, the same for everyone; right this session, filled in as the ID and the paths
            % are typed (showIdParse). Grey = already there, green = FCXD will make it, amber = look, red = problem.
            % SV, December 5, 2026: I changed
            % r = r + 1;
            % gd = uigridlayout(gl, [7 2]); gd.Padding = [6 2 6 2]; gd.RowSpacing = 0; gd.ColumnSpacing = 8;
            % gd.RowHeight = {15, 15, 15, 15, 15, 15, 15}; gd.ColumnWidth = {'1x', '1x'};
            % gd.BackgroundColor = [0.965 0.965 0.965];
            % place(gd, r, [1 3]);
            % hd = {'Folder template', 'This session'};
            % for k = 1:2
            %     h = uilabel(gd, 'Text', hd{k}, 'FontSize', 10, 'FontWeight', 'bold', 'FontColor', [0.45 0.45 0.45]);
            %     place(h, 1, k);
            % end
            % tmpl = {'YYYY-MM-DD_experiment', [char(9492) ' condition_day'], [' ' char(9492) ' Experiment ID'], ...
            %         ['  ' char(9492) ' .mp4, .mat, .txt, .csv,'], ['  ' char(9492) ' .wav, QuickTrack\']};   % (one line was cut off at 390 px)
            % % (Sam: "when i hover over the file names, can it show me the full?": every name has its full text on hover;
            % % this session's rows get their full paths in showIdParse)
            % tips = {'The experiment folder: its date, then its name, e.g. 2026-11-30_SST.hM4Di.IT.CGaMP_PMA_TMS', ...
            %         'condition_day from the Experiment ID, e.g. tms_TrainD1 (HabD2 when the ID has no sham/tms)', ...
            %         'One folder per session, named with the whole Experiment ID', ...
            %         ['Each session folder holds _preprocessed.mp4 (the compressed video), the .mat (events and ' ...
            %          'settings), _reward_data .txt, _cue_frames .csv, and csp.wav (the tone). The raw .avi goes to ' ...
            %          'og_large_vids, next to the experiment folder.'], ...
            %         ['csp.wav (the tone), and QuickTrack\, which holds the live track (.csv, .mat), the track map ' ...
            %          '.png, and the empty box photo']};
            % app.U.fold = gobjects(1, 5);
            % for k = 1:5
            %     h = uilabel(gd, 'Text', tmpl{k}, 'FontName', 'Consolas', 'FontSize', 10, 'FontColor', [0.2 0.2 0.2], ...
            %         'Tooltip', tips{k});
            %     place(h, k + 1, 1);
            %     app.U.fold(k) = uilabel(gd, 'Text', '', 'FontName', 'Consolas', 'FontSize', 10);
            %     place(app.U.fold(k), k + 1, 2);
            % end
            % h = uilabel(gd, 'Text', 'You name the top folder. FCXD makes the rest from the ID.', 'FontSize', 10, ...
            %     'FontColor', [0.45 0.45 0.45]);
            % place(h, 7, [1 2]);
            % app.U.foldGrid = gd;
            % to this:  (Sam 2026-12-05: "D2", "include the ?", "any path name i hover over i want to see the whole path".
            % D2 as built on 12-04: left, this session's folders on this PC and on Box (showIdParse), each with its whole
            % path on hover; right, the naming rule of each level and who makes it, its meaning on hover. The "?"
            % beside Copy to Box stays.)
            r = r + 1;
            gd = uigridlayout(gl, [4 3]); gd.Padding = [6 3 6 3]; gd.RowSpacing = 0; gd.ColumnSpacing = 6;
            gd.RowHeight = {17, 17, 17, 17}; gd.ColumnWidth = {'1x', 'fit', 'fit'};
            gd.BackgroundColor = [0.965 0.965 0.965];
            place(gd, r, [1 3]);
            rules = {'YYYY-MM-DD_experiment', 'same name on Box', 'condition_day', 'Experiment ID'};
            ruleTips = {'The experiment folder: its date, then its name, e.g. 2026-11-30_SST.hM4Di.IT.CGaMP_PMA_TMS', ...
                        'Copy to Box: the experiment folder on Box, with the same name as on this PC', ...
                        'condition_day from the Experiment ID, e.g. tms_TrainD1 (HabD2 when the ID has no sham/tms)', ...
                        ['One folder per session, named with the whole Experiment ID. It holds _preprocessed.mp4, the ' ...
                         '.mat, the _reward_data .txt, the _cue_frames .csv, csp.wav, and QuickTrack\']};
            whoMakes = {'you name it', '', 'FCXD makes', 'FCXD makes'};
            app.U.fold = gobjects(1, 4); app.U.foldRule = gobjects(1, 4); app.U.foldWho = gobjects(1, 4);
            for k = 1:4
                app.U.fold(k) = uilabel(gd, 'Text', '', 'FontName', 'Consolas', 'FontSize', 11);
                place(app.U.fold(k), k, 1);
                app.U.foldRule(k) = uilabel(gd, 'Text', rules{k}, 'FontSize', 10, 'FontColor', [0.45 0.45 0.45], ...
                    'HorizontalAlignment', 'right', 'Tooltip', ruleTips{k});
                place(app.U.foldRule(k), k, 2);
                app.U.foldWho(k) = uilabel(gd, 'Text', '', 'FontSize', 10, 'HorizontalAlignment', 'center');
                place(app.U.foldWho(k), k, 3);
                FCXD_SVv1.foldBadge(app.U.foldWho(k), whoMakes{k});
            end
            app.U.foldGrid = gd;
            %
            %

            r = r + 1; lab(gl, r, 'CS +');
            app.U.csPlus = uidropdown(gl, 'Items', FCXD_SVv1.CS_TYPES, 'Value', app.P.cs_plus, ...
                'ValueChangedFcn', @(s, ~) app.setP('cs_plus', s.Value));
            place(app.U.csPlus, r, [2 3]);

            r = r + 1; lab(gl, r, 'CS -');
            app.U.csMinus = uidropdown(gl, 'Items', FCXD_SVv1.CS_TYPES, 'Value', app.P.cs_minus, ...
                'ValueChangedFcn', @(s, ~) app.setP('cs_minus', s.Value));
            place(app.U.csMinus, r, [2 3]);

            % SV, November 12, 2026: I changed
            % nums = {'cs_dur', 'CS (+ laser) duration (s)'; 'us_dur', 'Shock duration (s)'; ...
            %         't_baseline', 'Baseline (s)'; 'min_trial_int', 'Inter-CS interval min (s)'; ...
            %         'max_trial_int', 'Inter-CS interval max (s)'; 'postHoldTime', 'Post-experiment hold (s)'; ...
            %         'reward_dur', 'Reward-only event (s)'};
            % to this:
            % (Sam: "Reward-only event" is unintuitive, hidden for now; P.reward_dur stays 30 s)
            nums = {'cs_dur', 'CS (+ laser) duration (s)'; 'us_dur', 'Shock duration (s)'; ...
                    't_baseline', 'Baseline (s)'; 'min_trial_int', 'Inter-CS interval min (s)'; ...
                    'max_trial_int', 'Inter-CS interval max (s)'; 'postHoldTime', 'Post-experiment hold (s)'};
            %
            for k = 1:size(nums, 1)
                r = r + 1; lab(gl, r, nums{k, 2});
                f = nums{k, 1};
                app.U.(f) = uieditfield(gl, 'numeric', 'Value', app.P.(f), 'Limits', [0 Inf], ...
                    'ValueChangedFcn', @(s, ~) app.setP(f, s.Value));
                place(app.U.(f), r, 2);
            end

            r = r + 1;
            app.U.runPG = uicheckbox(gl, 'Text', 'Record camera', 'Value', logical(app.P.run_PG), ...
                'ValueChangedFcn', @(s, ~) app.setP('run_PG', double(s.Value)));
            place(app.U.runPG, r, 1);
            app.U.doReward = uicheckbox(gl, 'Text', 'Trigger reward Arduino', 'Value', logical(app.P.doReward), ...
                'ValueChangedFcn', @(s, ~) app.setP('doReward', double(s.Value)));
            place(app.U.doReward, r, [2 3]);

            r = r + 1;
            app.U.doMini = uicheckbox(gl, 'Text', 'Trigger miniscope', 'Value', logical(app.P.doMiniscope), ...
                'ValueChangedFcn', @(s, ~) app.setP('doMiniscope', double(s.Value)));
            place(app.U.doMini, r, [1 2]);
            % SV, December 9, 2026: I added
            % (v1.7.8, Sam 2026-12-09: "the experiment ID creating the folder structure makes a lot of sense to me but is
            % not super intuitive to others. i would like to keep this format for me, but for others ... we could turn
            % this option off". On by default, so nothing changes for him)
            % SV, December 10, 2026: I moved this checkbox up to the Experiment ID hint lines (v1.7.9, Sam)
            % app.U.idFolders = uicheckbox(gl, 'Text', 'ID folders', 'Value', app.idFoldersOn(), ...
            %     'Tooltip', ['On: the Experiment ID (Subject_group_Day_Initials_Date) builds the folders, ' ...
            %     'Record to\group_Day\ID\. Off: any ID, and each session is saved in Record to\ID\. ' ...
            %     'The Plot tab may not find sessions saved that way.'], ...
            %     'ValueChangedFcn', @(s, ~) app.setP('idFolders', logical(s.Value)));
            % place(app.U.idFolders, r, 3);
            %

            % stimulus tabs
            r = r + 1;
            tg = uitabgroup(gl);
            place(tg, r, [1 3]);
            % SV, November 12, 2026: I added
            app.U.stimTabs = tg;         % v1.5.10 layout test
            %
            app.numTab(tg, 'Tone1', {'tone_freq1', 'Tone freq (Hz) (1 = white noise)'});
            app.numTab(tg, 'Tone2', {'tone_freq2', 'Tone freq (Hz) (1 = white noise)'});
            app.numTab(tg, 'FM1', {'start_freq1', 'Sweep start (Hz)'; 'end_freq1', 'Sweep end (Hz)'; 'sweep_dur', 'Sweep dur (s)'});
            app.numTab(tg, 'FM2', {'start_freq2', 'Sweep start (Hz)'; 'end_freq2', 'Sweep end (Hz)'; 'sweep_dur', 'Sweep dur (s)'});
            app.numTab(tg, 'Pulse1', {'flicker_freq1', 'Light pulse freq (Hz)'; 'light_dc1', 'Duty cycle (0-1)'});
            app.numTab(tg, 'Pulse2', {'flicker_freq2', 'Light pulse freq (Hz)'; 'light_dc2', 'Duty cycle (0-1)'});
            % SV, November 13, 2026: I added
            % (v1.6.2, Sam: "the tone freq box still has too much empty space": the box is as tall as the
            % tab shown needs (Tone 1 field, Pulse 2, FM 3), and the panel ends below it)
            app.U.sessionOuter.tabRow = r;
            tg.SelectionChangedFcn = @(~, ~) app.fitStimTabs();
            app.fitStimTabs();
            %

            % SV, November 12, 2026: I changed
            % r = r + 1;
            % app.U.help = uibutton(gl, 'Text', 'Help & pins', 'ButtonPushedFcn', @(~, ~) app.showHelp());
            % place(app.U.help, r, 1);
            % app.U.version = uilabel(gl, 'Text', ['FCXD_SVv1 v' FCXD_SVv1.VERSION], 'FontColor', [0.5 0.5 0.5], 'FontSize', 10);
            % place(app.U.version, r, [2 3]);
            % to this:
            % (v1.5.10, Sam: "the setup check shouldn't get its own line": it sits next to Help & pins)
            % SV, November 13, 2026: I changed
            % r = r + 1;
            % hb = uigridlayout(gl, [1 3]); hb.Padding = [0 0 0 0]; hb.ColumnSpacing = 6;
            % hb.ColumnWidth = {'fit', 'fit', '1x'};
            % place(hb, r, [1 3]);
            % app.U.help = uibutton(hb, 'Text', 'Help & pins', 'ButtonPushedFcn', @(~, ~) app.showHelp());
            % app.U.setupBtn = uibutton(hb, 'Text', 'Setup check', ...
            %     'Tooltip', 'What this computer needs for FCXD_SVv1, what is missing, and how to get it', ...
            %     'ButtonPushedFcn', @(~, ~) app.showSetup());
            % app.U.version = uilabel(hb, 'Text', ['FCXD_SVv1 v' FCXD_SVv1.VERSION], 'FontColor', [0.5 0.5 0.5], ...
            %     'FontSize', 10, 'HorizontalAlignment', 'right');
            % to this:
            % (v1.6.0: that row is now the panel's first row; built at the top of this function)
            %
            %

            function lab(parent, row, txt)
                l = uilabel(parent, 'Text', txt);
                l.Layout.Row = row; l.Layout.Column = 1;
            end
        end

        % SV, November 13, 2026: I added
        function fitStimTabs(app)
            % (v1.6.2) the stimulus tab box as tall as the tab shown needs: Tone 1 field, Pulse 2, FM 3
            if ~isfield(app.U, 'stimTabs') || ~isvalid(app.U.stimTabs) || ~isfield(app.U, 'sessionOuter') || ...
                    ~isfield(app.U.sessionOuter, 'tabRow')
                return;
            end
            n = 1;
            try n = max(1, numel(findobj(app.U.stimTabs.SelectedTab, 'Type', 'uinumericeditfield'))); catch, end
            O = app.U.sessionOuter; rh = O.grid.RowHeight; rh{O.tabRow} = 30 + 26 * n; O.grid.RowHeight = rh;
            app.fitSessionPanel();
        end

        function fitSessionPanel(app)
            % (v1.6.2, Sam: no empty space at the bottom of the Session box) the box as tall as its rows
            if ~isfield(app.U, 'sessionOuter') || ~isfield(app.U, 'leftCol') || ~isvalid(app.U.leftCol), return; end
            gl = app.U.sessionOuter.grid; rh = gl.RowHeight;
            h = 0;
            for k = 1:numel(rh), if isnumeric(rh{k}), h = h + rh{k}; end, end
            h = h + gl.RowSpacing * (numel(rh) - 1) + gl.Padding(2) + gl.Padding(4) + 24;   % + the box's title
            % SV, November 13, 2026: I added  (v1.6.3: a height Sam dragged wins over the fitted one)
            if isfield(app.P, 'layout') && isfield(app.P.layout, 'session') && isfinite(app.P.layout.session)
                h = app.P.layout.session;
            end
            %
            lr = app.U.leftCol.RowHeight; lr{1} = h; app.U.leftCol.RowHeight = lr;
        end

        % SV, November 13, 2026: I added
        % ======================================================= resizable panels (v1.6.3)
        % Sam: "it would be great if the panels could be resized manually ... is there a way to drag each
        % panel bigger or smaller in the app?" Four drag bars: left column | tabs, tabs | right column,
        % Session / Rig, Run / Video jobs. Press (a window listener, so the Plot tab's and Tracking setup's
        % own mouse callbacks stay as they are), drag (the window's motion / release callbacks are borrowed
        % during the drag and given back), double-click = default size. Sizes kept per PC (P.layout).
        function c = mainCols(app)
            L = FCXD_SVv1.layoutDefaults();
            if isfield(app.P, 'layout') && isstruct(app.P.layout), L = app.P.layout; end
            c = {L.left, 8, '1x', 8, L.right};
        end

        function h = makeDivider(app, parent, row, col, which)
            vert = any(strcmp(which, {'left', 'right'}));
            grip = FCXD_SVv1.ifelse(vert, char(8942), char(8943));
            h = uilabel(parent, 'Text', grip, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'center', ...
                'FontSize', 10, 'FontColor', [0.55 0.55 0.55], 'BackgroundColor', [0.86 0.86 0.86], ...
                'Tooltip', 'Drag to make the panels bigger or smaller; double-click for the default size');
            h.Layout.Row = row; h.Layout.Column = col;
            h.UserData = which;
            if ~isfield(app.U, 'dividers'), app.U.dividers = gobjects(0); end
            app.U.dividers(end + 1) = h;
        end

        function which = dividerAt(app, cp, e)
            % which drag bar the pointer is on ('' = none): the event's HitObject, else the window point
            % (cp, px from the bottom left) against the bars' places worked out from the layout
            which = '';
            try
                ho = e.HitObject;
                k = find(app.U.dividers == ho, 1);
                if ~isempty(k), which = app.U.dividers(k).UserData; return; end
            catch
            end
            g = app.U.mainGrid; L = app.P.layout;
            if ~isnumeric(g.ColumnWidth{1}) || g.ColumnWidth{1} == 0, return; end     % Plot: columns folded
            fp = app.Fig.Position; W = fp(3); H = fp(4);
            bh = app.U.outer.RowHeight{1}; if ~isnumeric(bh), bh = 0; end
            top = H - bh - g.Padding(4); bottom = g.Padding(2); s = g.ColumnSpacing; tol = 2;
            x0 = g.Padding(1) + L.left + s; x1 = W - g.Padding(3) - L.right - s;
            x = cp(1); y = cp(2);
            if y < bottom || y > top, return; end
            if x >= x0 - tol && x <= x0 + 8 + tol, which = 'left'; return; end
            if x >= x1 - 8 - tol && x <= x1 + tol, which = 'right'; return; end
            lc = app.U.leftCol; S = lc.RowHeight{1}; ys = top - S - lc.RowSpacing;      % the bar's top
            if x <= g.Padding(1) + L.left && y <= ys + tol && y >= ys - 8 - tol, which = 'session'; return; end
            rc = app.U.rightCol; Rh = rc.RowHeight{1}; yr = top - Rh - rc.RowSpacing;
            if x >= W - g.Padding(3) - L.right && y <= yr + tol && y >= yr - 8 - tol, which = 'run'; end
            % SV, November 20, 2026: I added  (v1.7.1: the bar above Re-track, the right column's row 4)
            if numel(rc.RowHeight) >= 5 && isnumeric(rc.RowHeight{5})
                yt = bottom + rc.RowHeight{5} + rc.RowSpacing;          % the bar's bottom
                if x >= W - g.Padding(3) - L.right && y >= yt - tol && y <= yt + 8 + tol, which = 'retrack'; end
            end
            %
        end

        function dividerPress(app, e)
            if ~isempty(app.Drag) || ~isfield(app.U, 'dividers'), return; end
            try
                which = app.dividerAt(app.Fig.CurrentPoint, e);
                if isempty(which), return; end
                if strcmp(app.Fig.SelectionType, 'open'), app.resetLayout(which); return; end
                v0 = app.layoutNow(which);
                app.Drag = struct('which', which, 'cp0', app.Fig.CurrentPoint, 'v0', v0, ...
                    'oldMove', {app.Fig.WindowButtonMotionFcn}, 'oldUp', {app.Fig.WindowButtonUpFcn}, ...
                    'oldPtr', app.Fig.Pointer);
                app.Fig.WindowButtonMotionFcn = @(~, ~) app.dividerMove();
                app.Fig.WindowButtonUpFcn = @(~, ~) app.dividerUp();
                try app.Fig.Pointer = FCXD_SVv1.ifelse(any(strcmp(which, {'left', 'right'})), 'left', 'top'); catch, end
            catch err
                app.logMsg(['Resizing panels: ' err.message]);
            end
        end

        function dividerMove(app)
            D = app.Drag; if isempty(D), return; end
            d = app.Fig.CurrentPoint - D.cp0;
            switch D.which
                case 'left',    v = D.v0 + d(1);
                case 'right',   v = D.v0 - d(1);
                case 'retrack', v = D.v0 + d(2);      % SV, November 20, 2026: I added (v1.7.1: the panel under its bar: dragging up = taller)
                otherwise,      v = D.v0 - d(2);      % window y grows upwards: dragging down = taller
            end
            app.setLayout(D.which, v);
        end

        function dividerUp(app)
            D = app.Drag; app.Drag = [];
            if isempty(D), return; end
            app.Fig.WindowButtonMotionFcn = D.oldMove; app.Fig.WindowButtonUpFcn = D.oldUp;
            try app.Fig.Pointer = D.oldPtr; catch, end
            app.saveSettings();
        end

        function v = layoutNow(app, which)
            % the size of that panel now (px)
            switch which
                case 'left',    v = app.P.layout.left;
                case 'right',   v = app.P.layout.right;
                case 'session', v = app.U.leftCol.RowHeight{1};
                case 'retrack', v = app.U.rightCol.RowHeight{5};   % SV, November 20, 2026: I added (v1.7.1)
                otherwise,      v = app.U.rightCol.RowHeight{1};
            end
        end

        function setLayout(app, which, v)
            % one size, kept inside limits so nothing collapses: the tabs keep >= 600 px, panels a minimum
            fp = app.Fig.Position; L = app.P.layout;
            switch which
                case 'left',    v = min(max(v, 300), fp(3) - L.right - 640);
                case 'right',   v = min(max(v, 380), fp(3) - L.left - 640);
                case 'session', v = min(max(v, 200), fp(4) - 300);
                % SV, November 20, 2026: I added  (v1.7.1: Re-track from 120 px up to where Video jobs keeps ~180 px)
                case 'retrack', v = min(max(v, 120), fp(4) - app.U.rightCol.RowHeight{1} - 260);
                %
                otherwise,      v = min(max(v, 150), fp(4) - 330);
            end
            app.P.layout.(which) = round(v);
            app.applyLayout();
        end

        function resetLayout(app, which)
            D = FCXD_SVv1.layoutDefaults();
            app.P.layout.(which) = D.(which);
            app.applyLayout();
            app.saveSettings();
        end

        % SV, November 16, 2026: I added
        function sizeLiveBar(app)
            % (v1.6.6, Sam: "basically make the live view info bar look more like the one we add to the recorded vid",
            % then "the recorded video one is better") the live bar's row = 1/8 of the camera view's width, the video
            % bar's shape (640 x 80), so it is drawn at the video bar's proportions (was a fixed 80 px)
            if ~isfield(app.U, 'liveGrid') || ~isvalid(app.U.liveGrid), return; end
            g = app.U.liveGrid;
            try
                w = g.Parent.InnerPosition(3) - sum(g.Padding([1 3]));
                if w > 100
                    % SV, November 18, 2026: I changed
                    % rh = g.RowHeight; h = max(60, min(220, round(w / 8) + 8));
                    % to this:  (v1.6.8: the box is taller with the lanes, 87 instead of 80)
                    hb = 80; try hb = app.LiveBar.boxHeight(); catch, end
                    rh = g.RowHeight; h = max(60, min(220, round(w * hb / 640) + 8));
                    %
                    if ~isequal(rh{1}, h)
                        rh{1} = h; g.RowHeight = rh; drawnow;
                        % the window lays the new row out a moment later: wait (at most 1 s) until the bar's axes has
                        % its new height, so FcxdLiveBar.reset measures the new shape
                        t = tic;
                        while toc(t) < 1 && abs(app.U.liveAx.Position(4) - h) > 3, pause(0.05); end
                    end
                end
            catch
            end
        end
        %

        function applyLayout(app)
            if ~isfield(app.U, 'mainGrid') || ~isvalid(app.U.mainGrid), return; end
            g = app.U.mainGrid;
            if ~(isnumeric(g.ColumnWidth{1}) && g.ColumnWidth{1} == 0), g.ColumnWidth = app.mainCols(); end
            % SV, November 20, 2026: I changed
            % rr = app.U.rightCol.RowHeight; rr{1} = app.P.layout.run; app.U.rightCol.RowHeight = rr;
            % to this:  (v1.7.1: + Re-track's height; settings saved before v1.7.1 have none: the default)
            rr = app.U.rightCol.RowHeight; rr{1} = app.P.layout.run;
            % SV, November 21, 2026: I changed
            % if ~isfield(app.P.layout, 'retrack'), app.P.layout.retrack = FCXD_SVv1.layoutDefaults().retrack; end
            % to this:  (v1.7.3: Re-track's new, bigger default replaces the height saved before it, once; a drag after
            % that is kept as before)
            if ~isfield(app.P.layout, 'retrack') || ~isfield(app.P.layout, 'retrackV173')
                app.P.layout.retrack = FCXD_SVv1.layoutDefaults().retrack;
                % SV, November 21, 2026: I added  (v1.7.3: Run's new, smaller default too, once, with the same mark)
                app.P.layout.run = FCXD_SVv1.layoutDefaults().run;
                rr{1} = app.P.layout.run;
                %
                app.P.layout.retrackV173 = true;
            end
            %
            % SV, December 4, 2026: I added  (v1.7.6, Sam: "make the retrack window half the size": the new 200-px
            % default replaces a height saved before v1.7.6, once; a drag after that is kept)
            if ~isfield(app.P.layout, 'retrackV176')
                app.P.layout.retrack = FCXD_SVv1.layoutDefaults().retrack;
                app.P.layout.retrackV176 = true;
            end
            %
            if numel(rr) >= 5, rr{5} = app.P.layout.retrack; end
            app.U.rightCol.RowHeight = rr;
            %
            app.fitSessionPanel();      % the dragged Session height, else as tall as its content
        end
        %
        %

        function numTab(app, tg, title, fields)
            t = uitab(tg, 'Title', title);
            gl = uigridlayout(t, [size(fields, 1) + 1, 2]);
            gl.ColumnWidth = {190, '1x'};
            gl.RowHeight = [repmat({22}, 1, size(fields, 1)), {'1x'}];
            % SV, November 12, 2026: I added
            % (v1.5.10, Sam: "you can make this smaller too": tighter spacing, so the tab box is
            % only as tall as FM's three fields need)
            gl.RowSpacing = 4; gl.Padding = [8 6 8 4];
            %
            for k = 1:size(fields, 1)
                l = uilabel(gl, 'Text', fields{k, 2});
                place(l, k, 1);
                f = fields{k, 1};
                h = uieditfield(gl, 'numeric', 'Value', app.P.(f), 'Limits', [0 Inf], ...
                    'ValueChangedFcn', @(s, ~) app.onStimField(f, s.Value));
                place(h, k, 2);
                if isfield(app.U, f)
                    app.U.(f)(end+1) = h;
                else
                    app.U.(f) = h;
                end
            end
        end

        function onStimField(app, f, v)
            app.setP(f, v);
            hs = app.U.(f);
            for k = 1:numel(hs)
                if hs(k).Value ~= v, hs(k).Value = v; end   % keep duplicates (sweep_dur) in sync
            end
        end

        % --------------------------------------------------- middle column
        % SV, December 7, 2026: I changed
        % function buildDesignPanel(app, g)
        % to this:
        % (v1.7.6 Plot only: part 'tabs' = the tab group and its tabs, Design and Run left empty; anything else = all,
        % as before)
        function buildDesignPanel(app, g, part)
            if nargin < 3, part = 'all'; end
        %
            tg = uitabgroup(g);
            % SV, November 13, 2026: I changed
            % tg.Layout.Row = 1; tg.Layout.Column = 2;
            % to this:
            tg.Layout.Row = 1; tg.Layout.Column = 3;     % (v1.6.3: columns 2 and 4 are drag bars)
            %
            app.U.midTabs = tg;
            p = uitab(tg, 'Title', 'Design');
            % SV, November 11, 2026: I changed
            % app.U.liveTab = uitab(tg, 'Title', 'Live');
            % to this:
            app.U.liveTab = uitab(tg, 'Title', 'Run');     % renamed from "Live" (Sam, 2026-11-11)
            %
            % SV, December 7, 2026: I changed
            % app.buildLiveTab(app.U.liveTab);
            % to this:  (v1.7.6 Plot only: the Run tab stays empty)
            if ~strcmp(part, 'tabs'), app.buildLiveTab(app.U.liveTab); end
            %
            % SV, November 20, 2026: I changed
            % app.U.anTab = uitab(tg, 'Title', 'Analyze');
            % app.buildAnalyzeTab(app.U.anTab);
            % % SV, November 11, 2026: I added
            % app.U.plotTab = uitab(tg, 'Title', 'Plot');    % filled the first time it is opened (showPlot)
            % tg.SelectionChangedFcn = @(~, ~) app.onMidTab();
            % %
            % to this:
            % (v1.7.0: no Analyze tab; a Plot tab only when the FCXD_Plot_SVv1 add-on is installed. Not installed =
            % no tab and no message. Installed but a different API = the tab shows that one line instead of plots.)
            [app.PlotAddon.found, app.PlotAddon.where, app.PlotAddon.why] = ...
                fcxd_find_addon('FCXD_Plot_SVv1', FCXD_SVv1.PLOT_API);
            if app.PlotAddon.found
                app.U.plotTab = uitab(tg, 'Title', 'Plot');    % filled the first time it is opened (showPlot)
            end
            tg.SelectionChangedFcn = @(~, ~) app.onMidTab();
            %
            % SV, December 7, 2026: I added  (v1.7.6 Plot only: the Design tab stays empty)
            if strcmp(part, 'tabs'), return; end
            %
            % SV, November 11, 2026: I changed
            % gl = uigridlayout(p, [7 1]);
            % gl.RowHeight = {26, 22, 56, 26, '1x', 170, 0};
            % to this:
            gl = uigridlayout(p, [8 1]);
            gl.RowHeight = {26, 22, 22, 56, 26, '1x', 170, 0};   % row 3 = reward schedule
            %

            app.U.presetGrid = uigridlayout(gl, [1 1]);
            app.U.presetGrid.Padding = [0 0 0 0];
            app.buildPresetButtons();

            % tone sound on/off (option A); presets set it (Habituation = off)
            sg = uigridlayout(gl, [1 2]);
            sg.Padding = [0 0 0 0];
            sg.ColumnWidth = {'fit', '1x'};
            app.U.soundOn = uicheckbox(sg, 'Text', 'Tone sound on', 'Value', logical(app.P.soundOn), ...
                'FontWeight', 'bold', ...
                'Tooltip', 'Off = silent tones (e.g. Habituation): the TTLs, timeline and video info bar still mark every tone', ...
                'ValueChangedFcn', @(s, ~) app.setP('soundOn', s.Value));
            uilabel(sg, 'Text', 'off = silent tones: TTLs, timeline and info bar still mark them', ...
                'FontSize', 11, 'FontColor', [0.4 0.4 0.4]);

            % SV, November 11, 2026: I added
            % reward schedule (mock-up A, Sam 2026-11-11). Presets set it.
            % SV, December 8, 2026: I changed
            % rg = uigridlayout(gl, [1 3]);
            % rg.Padding = [0 0 0 0];
            % rg.ColumnWidth = {'fit', 140, '1x'};
            % to this (+ a "?" after the label and an "Open in Arduino IDE" button after the dropdown, Sam 2026-12-08):
            rg = uigridlayout(gl, [1 5]);
            rg.Padding = [0 0 0 0];
            rg.ColumnWidth = {'fit', 20, 140, 'fit', '1x'};
            %
            app.U.rewSchedLabel = uilabel(rg, 'Text', 'Reward schedule', 'FontWeight', 'bold');
            % SV, December 8, 2026: I added  (Sam: "put a ? next to reward schedule explaining exactly how to upload
            % the sketch and to which arduino and all the info a novice would need to set this up". Same "?" as the
            % one beside Copy to Box; its steps open in their own window, showRewardHelp)
            app.U.rewHelp = uibutton(rg, 'Text', '?', 'FontSize', 11, 'FontWeight', 'bold', ...
                'Tooltip', 'Setting up the reward Arduino: which Arduino, and how to upload reward_fcxd.ino to it. Click for the steps.', ...
                'ButtonPushedFcn', @(~, ~) app.showRewardHelp());
            %
            app.U.rewSched = uidropdown(rg, 'Items', {'Every poke', 'Variable interval'}, ...
                'ItemsData', {'every_poke', 'vi'}, 'Value', 'vi', ...
                'Tooltip', ['What the reward Arduino (reward_fcxd.ino) does this session. ' ...
                            'Every poke = 600 ms pump at each new beam break. Variable interval = ' ...
                            'the original VI sketch (1 to 99 s intervals, 600 ms pump, 5 s timeout).'], ...
                'ValueChangedFcn', @(s, ~) app.setP('rewardSchedule', s.Value));
            % SV, December 8, 2026: I added  (Sam: "next to reward schedule in design can we make a button to
            % open the reward_fcxd.ino file ... in the Arduino IDE app?". Never greyed out: the sketch is
            % uploaded once per Arduino, whatever this session does.)
            app.U.rewSketch = uibutton(rg, 'Text', 'Open in Arduino IDE', ...
                'Tooltip', ['Opens reward_fcxd.ino, the sketch the reward Arduino runs, in the Arduino IDE. ' ...
                            'To put it on the reward Arduino: pick its port (COM8 on the rig), then Upload. ' ...
                            'Not during a session: FCXD holds that port while one runs.'], ...
                'ButtonPushedFcn', @(~, ~) app.openRewardSketch());
            %
            app.U.rewSchedHint = uilabel(rg, 'Text', '', 'FontSize', 11, 'FontColor', [0.4 0.4 0.4]);
            app.showRewardSchedule();
            %

            top = uigridlayout(gl, [2 6]);
            top.Padding = [0 0 0 0];
            top.RowHeight = {16, 24};
            top.ColumnWidth = {'1x', '1x', '1x', '1x', 60, 90};
            hdr = {'CS', 'Shock', 'Laser', 'Reward port', 'Repeat', ''};
            for k = 1:6
                l = uilabel(top, 'Text', hdr{k}, 'FontSize', 11);
                place(l, 1, k);
            end
            app.U.evCS = uidropdown(top, 'Items', {'CS+', 'CS-', 'No CS'}); place(app.U.evCS, 2, 1);
            app.U.evShock = uidropdown(top, 'Items', {'No', 'Yes'}); place(app.U.evShock, 2, 2);
            app.U.evLaser = uidropdown(top, 'Items', {'No', 'Yes'}); place(app.U.evLaser, 2, 3);
            app.U.evReward = uidropdown(top, 'Items', {'No', 'Yes'}); place(app.U.evReward, 2, 4);
            app.U.evRepeat = uieditfield(top, 'numeric', 'Value', 1, 'Limits', [1 100], ...
                'RoundFractionalValues', 'on'); place(app.U.evRepeat, 2, 5);
            app.U.addEv = uibutton(top, 'Text', 'Add event', 'FontWeight', 'bold', ...
                'ButtonPushedFcn', @(~, ~) app.addEvent()); place(app.U.addEv, 2, 6);

            row2 = uigridlayout(gl, [1 5]);
            row2.Padding = [0 0 0 0];
            row2.ColumnWidth = {'fit', 'fit', 'fit', 'fit', '1x'};
            app.U.undoEv = uibutton(row2, 'Text', 'Remove last', 'ButtonPushedFcn', @(~, ~) app.removeLast());
            app.U.clearEv = uibutton(row2, 'Text', 'Clear all', 'ButtonPushedFcn', @(~, ~) app.clearEvents());
            app.U.saveProt = uibutton(row2, 'Text', 'Save protocol...', 'ButtonPushedFcn', @(~, ~) app.saveProtocol());
            app.U.loadProt = uibutton(row2, 'Text', 'Load protocol...', 'ButtonPushedFcn', @(~, ~) app.loadProtocol());
            app.U.estLabel = uilabel(row2, 'Text', '', 'HorizontalAlignment', 'right');

            app.U.ax = uiaxes(gl);
            title(app.U.ax, 'Experiment visualization (ITIs shown at their average)');
            xlabel(app.U.ax, 'Time (s)');

            app.U.evTable = uitable(gl, 'ColumnName', {'#', 'CS', 'Shock', 'Laser', 'Reward port'}, ...
                'RowName', {}, 'ColumnWidth', {40, 'auto', 'auto', 'auto', 'auto'});
        end

        function buildLiveTab(app, t)
            % Layout "2 - bar on top" (chosen by the user): live bar above the camera
            C = fcxd_palette();
            % SV, November 13, 2026: I changed
            % gl = uigridlayout(t, [3 1]);
            % gl.RowHeight = {80, '1x', 28};
            % to this:
            % (v1.6.0, Sam's pick A: live-tracking tiles under the camera, row 3; ROI bar row 4)
            % SV, November 21, 2026: I changed
            % gl = uigridlayout(t, [4 1]);
            % gl.RowHeight = {80, '1x', 74, 28};
            % to this:  (v1.7.3, Re-track Watch, Sam's pick A: the player strip right under the video, row 3, 0 high
            % until a session is watched; the tiles move to row 4, the ROI bar to row 5)
            gl = uigridlayout(t, [5 1]);
            gl.RowHeight = {80, '1x', 0, 74, 28};
            %
            app.U.liveGrid = gl;
            %
            gl.Padding = [6 6 6 6];
            gl.RowSpacing = 4;
            gl.BackgroundColor = C.bg / 255;
            app.U.liveAx = uiaxes(gl);
            app.LiveBar = FcxdLiveBar(app.U.liveAx);
            % SV, November 16, 2026: I added  (v1.6.6: the bar's row follows the view's width, see sizeLiveBar)
            % SV, November 18, 2026: I changed
            % try t.SizeChangedFcn = @(~, ~) app.sizeLiveBar(); catch, end
            % to this:  (R2020b: a tab's SizeChangedFcn never runs while AutoResizeChildren is 'on', warning seen on
            % the rig; the tab's only child is a grid layout, which fills the tab either way)
            try t.AutoResizeChildren = 'off'; t.SizeChangedFcn = @(~, ~) app.sizeLiveBar(); catch, end
            %
            app.U.camAx = uiaxes(gl);
            ax = app.U.camAx;
            ax.Color = C.bg / 255;
            try ax.BackgroundColor = C.bg / 255; catch, end
            ax.XColor = 'none'; ax.YColor = 'none'; ax.XTick = []; ax.YTick = [];
            ax.YDir = 'reverse';
            ax.DataAspectRatio = [1 1 1];
            try ax.Toolbar.Visible = 'off'; catch, end
            try disableDefaultInteractivity(ax); catch, end
            colormap(ax, gray(256));
            hold(ax, 'on');
            app.U.camImg = image(ax, 'CData', zeros(384, 512, 'uint8'), 'XData', [1 1024], ...
                'YData', [1 768], 'CDataMapping', 'scaled');
            ax.CLim = [0 255];
            ax.XLim = [0.5 1024.5]; ax.YLim = [0.5 768.5];
            hold(ax, 'off');
            app.H.cam.attachLive(app.U.camImg);
            % SV, November 12, 2026: I added
            % crisp full-resolution live view on top of the axes view (Sam: "crisp and live",
            % "embed the video inside our app gui"); the axes view shows while ROIs are edited
            % SV, November 12, 2026: I changed
            % app.U.camLive = uiimage(gl, 'ScaleMethod', 'fit', 'Visible', 'off');
            % to this:
            % (v1.5.9) 'fit' jumped between 4:3 and stretched on the rig; frames are padded to
            % the view's shape instead (FcxdCamera.padToView), so 'stretch' is exact
            % SV, November 13, 2026: I added
            % (v1.6.4, rig bug "the video frame is still shaking at start and finish": on the rig's screen
            % recording the sharp view was blank on 114 of 258 frames while the PC compressed, and the
            % blocky copy under it showed. A second sharp view sits under it, made first so it is drawn
            % below; the two never get a new picture in the same moment (FcxdCamera.showFrame), so a blank
            % top shows the same picture, at most 3 frames older)
            app.U.camLive2 = uiimage(gl, 'ScaleMethod', 'stretch', 'Visible', 'off');
            app.U.camLive2.Layout.Row = 2;
            app.U.camLive2.Layout.Column = 1;
            %
            app.U.camLive = uiimage(gl, 'ScaleMethod', 'stretch', 'Visible', 'off');
            %
            app.U.camLive.Layout.Row = 2;
            app.U.camLive.Layout.Column = 1;
            % SV, November 12, 2026: I changed
            % app.H.cam.attachFast(app.U.camLive);
            % to this:
            % app.H.cam.attachFast(app.U.camLive, C.bg);
            %
            % SV, November 13, 2026: I changed
            % app.H.cam.attachFast(app.U.camLive, C.bg);
            % to this:  (v1.6.4: + the second sharp view, under it)
            app.H.cam.attachFast(app.U.camLive, C.bg, app.U.camLive2);
            %
            %

            % ROI bar under the camera (ROI option 1/3, chosen by the user)
            % SV, November 12, 2026: I changed
            % rb = uigridlayout(gl, [1 5]);
            % rb.Padding = [0 0 0 0];
            % rb.ColumnWidth = {'fit', 'fit', 'fit', 'fit', '1x'};
            % to this:
            % + "Pop out": MATLAB's own camera window (old FCXD's Preview PG), full 50 fps
            % SV, November 13, 2026: I changed
            % rb = uigridlayout(gl, [1 6]);
            % rb.Padding = [0 0 0 0];
            % rb.ColumnWidth = {'fit', 'fit', 'fit', 'fit', '1x', 'fit'};
            % to this:
            % (v1.6.0: the tiles take row 3; + "Tracking setup" and "Whole track" before Pop out)
            app.buildTiles(gl);
            app.buildWatchStrip(gl);   % SV, November 21, 2026: I added (v1.7.3, Re-track Watch: row 3)
            % SV, November 16, 2026: I changed
            % rb = uigridlayout(gl, [1 8]);
            % rb.Layout.Row = 4; rb.Layout.Column = 1;
            % rb.Padding = [0 0 0 0];
            % rb.ColumnWidth = {'fit', 'fit', 'fit', 'fit', '1x', 'fit', 'fit', 'fit'};
            % to this:  (v1.6.5: + the QuickTrack checkbox before QuickTrack setup)
            rb = uigridlayout(gl, [1 9]);
            % SV, November 21, 2026: I changed
            % rb.Layout.Row = 4; rb.Layout.Column = 1;
            % to this:  (v1.7.3: row 5, the player strip took row 3)
            rb.Layout.Row = 5; rb.Layout.Column = 1;
            %
            rb.Padding = [0 0 0 0];
            rb.ColumnWidth = {'fit', 'fit', 'fit', 'fit', '1x', 'fit', 'fit', 'fit', 'fit'};
            %
            %
            %
            rb.BackgroundColor = C.bg / 255;
            % SV, November 16, 2026: I changed
            % app.U.roiEdit = uibutton(rb, 'Text', 'Edit ROIs', 'ButtonPushedFcn', @(~, ~) app.roiToggleEdit());
            % to this:
            % (v1.6.6, Sam 2026-11-16: "you can also fold the 'add roi' button functionality into the 'edit rois' button functinoality"; pick A, one menu: Move / resize, Add Platform / Reward / Port (each Rectangle / Oval / Point by point), Add other, Delete an ROI)
            app.U.roiEdit = uibutton(rb, 'Text', ['Edit ROIs ' char(9662)], 'ButtonPushedFcn', @(~, ~) app.roiEditMenu());
            %
            % SV, November 12, 2026: I changed
            % app.U.roiAdd = uibutton(rb, 'Text', 'Add ROI', 'ButtonPushedFcn', @(~, ~) app.roiAdd(''));
            % to this:
            % (Sam's pick A, 2026-11-12: Add ROI opens a menu Platform / Reward / Port, each with a
            % side menu Rectangle / Oval / Point by point, then "Other (type a name)...".
            % Spec: design\add_roi_menu_pick_A (Sam 2026-11-12).md)
            % SV, November 16, 2026: I changed
            % app.U.roiAdd = uibutton(rb, 'Text', 'Add ROI', 'ButtonPushedFcn', @(~, ~) app.roiAddMenu());
            % cm = uicontextmenu(ancestor(rb, 'figure'));
            % shapes = {'Rectangle', 'rectangle'; 'Oval', 'ellipse'; 'Point by point', 'polygon'};
            % for nm = {'platform', 'reward', 'port'}
            %     m = uimenu(cm, 'Text', [upper(nm{1}(1)) nm{1}(2:end)], 'Tag', nm{1});
            %     for q = 1:size(shapes, 1)
            %         uimenu(m, 'Text', shapes{q, 1}, 'Tag', shapes{q, 2}, ...
            %             'MenuSelectedFcn', @(~, ~) app.roiAdd(nm{1}, shapes{q, 2}));
            %     end
            % end
            % uimenu(cm, 'Text', 'Other (type a name)...', 'Tag', 'other', 'Separator', 'on', ...
            %     'MenuSelectedFcn', @(~, ~) app.roiAddOther());
            % app.U.roiMenu = cm;
            % to this:
            % (v1.6.6, Sam 2026-11-16: "you can also fold the 'add roi' button functionality into the 'edit rois' button functinoality"; pick A, one menu: Move / resize, Add Platform / Reward / Port (each Rectangle / Oval / Point by point), Add other, Delete an ROI)
            % The Add ROI button stays (hidden, its column 0 wide) so nothing that looks it up breaks.
            app.U.roiAdd = uibutton(rb, 'Text', 'Add ROI', 'Visible', 'off', 'ButtonPushedFcn', @(~, ~) app.roiEditMenu());
            cw = rb.ColumnWidth; cw{2} = 0; rb.ColumnWidth = cw;
            cm = uicontextmenu(ancestor(rb, 'figure'));
            uimenu(cm, 'Text', 'Move / resize shapes', 'Tag', 'move', 'MenuSelectedFcn', @(~, ~) app.roiToggleEdit());
            shapes = {'Rectangle', 'rectangle'; 'Oval', 'ellipse'; 'Point by point', 'polygon'};
            for nm = {'platform', 'reward', 'port'}
                m = uimenu(cm, 'Text', ['Add ' upper(nm{1}(1)) nm{1}(2:end)], 'Tag', nm{1}, ...
                    'Separator', FCXD_SVv1.ifelse(strcmp(nm{1}, 'platform'), 'on', 'off'));
                for q = 1:size(shapes, 1)
                    uimenu(m, 'Text', shapes{q, 1}, 'Tag', shapes{q, 2}, ...
                        'MenuSelectedFcn', @(~, ~) app.roiAdd(nm{1}, shapes{q, 2}));
                end
            end
            uimenu(cm, 'Text', 'Add other (type a name)...', 'Tag', 'other', 'MenuSelectedFcn', @(~, ~) app.roiAddOther());
            app.U.roiDelMenu = uimenu(cm, 'Text', 'Delete an ROI', 'Tag', 'delete', 'Separator', 'on');
            app.U.roiMenu = cm;
            %
            %
            % SV, November 12, 2026: I changed
            % app.U.roiShot = uibutton(rb, 'Text', 'Snapshot', 'Tooltip', 'Grab a camera frame to draw on', ...
            %     'ButtonPushedFcn', @(~, ~) app.roiSnapshot());
            % to this:
            % (v1.5.11, Sam's pick C: the button had no visible effect; it is now the empty-box photo)
            app.U.roiShot = uibutton(rb, 'Text', 'Empty box photo', ...
                'Tooltip', 'Take this with the box empty, before the mouse goes in. Saved with the session for tracking.', ...
                'ButtonPushedFcn', @(~, ~) app.emptyBoxPhoto());
            %
            % SV, November 13, 2026: I added
            % (v1.6.4, Sam: "i think the confirm ROIs button should also take the empty box pic. you can merge
            % into one button"; spec design\confirm_rois_takes_empty_box_photo (Sam 2026-11-13).md. The button
            % leaves the bar (hidden, its column 0 wide; Tracking setup keeps its own for retakes)
            app.U.roiShot.Visible = 'off';
            rb.ColumnWidth{3} = 0;
            %
            % SV, November 13, 2026: I changed
            % app.U.roiConfirm = uibutton(rb, 'Text', 'Confirm ROIs', 'FontWeight', 'bold', ...
            %     'BackgroundColor', [0.18 0.44 0.86], 'FontColor', [1 1 1], ...
            %     'ButtonPushedFcn', @(~, ~) app.roiConfirm());
            % to this:
            app.U.roiConfirm = uibutton(rb, 'Text', 'Confirm ROIs', 'FontWeight', 'bold', ...
                'BackgroundColor', [0.18 0.44 0.86], 'FontColor', [1 1 1], ...
                'Tooltip', 'Confirms the ROIs and takes the empty box photo. Press it with the box empty, before the mouse goes in.', ...
                'ButtonPushedFcn', @(~, ~) app.roiConfirm());
            app.roiConfirmLook();   % SV, November 18, 2026: I added (v1.6.8: grey if the ROIs are already confirmed)
            %
            app.U.roiStatus = uilabel(rb, 'Text', '', 'FontColor', C.muted / 255);
            % SV, November 13, 2026: I added
            % (v1.6.0 live tracking: the setup screen, pick C; BIOBSERVE's "whole track" display option)
            % SV, November 13, 2026: I changed
            % app.U.trkSetupBtn = uibutton(rb, 'Text', 'Tracking setup', ...
            %     'Tooltip', 'Empty box, filter sliders, exclusion brush, calibration: set on the live picture before Launch', ...
            %     'ButtonPushedFcn', @(~, ~) app.showTrackingSetup(true));
            % to this:  (v1.6.5, Sam: "should be QuickTrack setup, since it's distinct from the DLC tracking")
            % SV, November 16, 2026: I added
            % (v1.6.5, Sam 2026-11-16: "next to the tracking etup button there should be a checkbox for if we want to use quicktrack
            % at all. sometimes not")
            trkOn = ~isfield(app.P.trk, 'liveOn') || isequal(app.P.trk.liveOn, true);
            app.U.trkOn = uicheckbox(rb, 'Text', 'QuickTrack', 'Value', trkOn, 'FontColor', C.text / 255, ...
                'Tooltip', ['Track the mouse live during sessions (QuickTrack). Off: no live tracking, and Launch needs ' ...
                'no QuickTrack Confirm or empty box photo'], ...
                'ValueChangedFcn', @(s, ~) app.setLiveOn(s.Value));
            %
            app.U.trkSetupBtn = uibutton(rb, 'Text', 'QuickTrack setup', ...
                'Tooltip', 'QuickTrack (live tracking): empty box, filter sliders, exclusion brush, calibration, on the live picture before Launch', ...
                'ButtonPushedFcn', @(~, ~) app.showTrackingSetup(true));
            % SV, November 16, 2026: I added
            % (v1.6.6, Sam 2026-11-16: "also when quicktrack box isn't checked, its setup box should be greyed out")
            app.U.trkSetupBtn.Enable = FCXD_SVv1.ifelse(trkOn, 'on', 'off');
            %
            %
            % SV, December 2, 2026: I changed
            % app.U.wholeTrack = uicheckbox(rb, 'Text', 'Whole track', 'Value', false, 'FontColor', C.text / 255, ...
            % to this. Sam, 2026-12-02: "for Quicktrack i want the show whole track box default checked".
            % Nothing saves this choice, so the value here is the default on every start.
            app.U.wholeTrack = uicheckbox(rb, 'Text', 'Whole track', 'Value', true, 'FontColor', C.text / 255, ...
                'Tooltip', 'The whole session''s track so far, like the freezing maps (blue = start, red = end, squares = freezing)', ...
                'ValueChangedFcn', @(s, ~) app.setWholeTrack(s.Value));
            %
            % SV, November 12, 2026: I added
            app.U.camPop = uibutton(rb, 'Text', 'Pop out', ...
                'Tooltip', 'Camera in MATLAB''s own window (like old FCXD''s Preview PG): full 50 frames/s', ...
                'ButtonPushedFcn', @(~, ~) app.camPopOut());
            %
            app.roiDrawSaved();
            % SV, November 13, 2026: I added
            app.buildSetupView(t);      % the tracking setup screen (hidden until "Tracking setup")
            app.initLiveTracking();
            %
        end

        % SV, November 20, 2026: I removed the Analyze tab (v1.7.0; Sam, 2026-11-19: "get rid of the analyze tab and
        % start working fresh on the plot tab"): buildAnalyzeTab, anBrowse, anSetTracker, anScan, anShowMulti,
        % anSortFolders, anOrganizeHelp, anDrawRois, anCheckRois, anRefreshRois, anRun (442 lines).
        % The removed lines, unchanged, are lines 1775-2216 of the v1.6.9 file, kept in
        %   Materials & Methods\PMA Software\FCXD Pipeline\FCXD_Plot_SVv1\dev\v170\removed_from_v1.6.9\FCXD_SVv1 (v1.6.9).m
        % and in the released installer PMA_Software\FCXD_SVv1 releases\v1.6.9\FCXD_SVv1.mlappinstall.
        % (Archive of the v1.6.8 tabs with a README: Materials & Methods\PMA Software\FCXD Pipeline\FCXD_SVv1\archive\.)
        %

        % --------------------------------------------------------------- ROIs
        % ROIs are drawn on the Live-tab camera image, in camera pixels:
        % rectangle, oval (ellipse, stretch + rotate) or point-by-point polygon.
        % The last confirmed set is remembered (settings) and pre-drawn next
        % time. Saved per session in the rig .mat as variable "rois": shape +
        % parameters + outline vertices, in camera and _preprocessed.mp4 pixels.
        function c = roiColor(~, name, k)
            % SV, November 18, 2026: I changed
            % switch name
            %     case 'platform', c = [86 168 255];
            %     case 'reward',   c = [64 214 142];
            %     case 'port',     c = [246 186 62];
            %     otherwise
            %         cs = [170 140 250; 242 130 190; 120 220 230; 230 230 120];
            %         c = cs(mod(k - 1, size(cs, 1)) + 1, :);
            % end
            % to this:
            % (v1.6.8, Sam: "the colors just shouldn't match the poke pump colors", pick 3. The old ROI colours were
            % exactly poke blue, pump green and tone amber. Other ROIs drop the pink and cyan now used above)
            switch name
                case 'platform', c = [56 214 232];    % cyan
                case 'reward',   c = [236 96 196];    % pink
                case 'port',     c = [184 226 68];    % lime
                otherwise
                    cs = [170 140 250; 250 150 100; 230 230 120];
                    c = cs(mod(k - 1, size(cs, 1)) + 1, :);
            end
            %
            c = c / 255;
        end
        % SV, November 18, 2026: I added
        % (v1.6.8, Sam: "the confirm ROIs button, have it be blue when ROIs haven't been confirmed yet, but have it be
        % grey when already confirmed. dont grey it out because we may want to confirm it again". Every change of
        % RoiConfirmed passes through this set method, so the button can't fall out of step. It stays clickable)
        function set.RoiConfirmed(app, v)
            app.RoiConfirmed = logical(v);
            app.roiConfirmLook();
        end
        function roiConfirmLook(app)
            try
                b = app.U.roiConfirm;
                if ~isvalid(b), return; end
                if app.RoiConfirmed
                    b.BackgroundColor = [0.96 0.96 0.96]; b.FontColor = [0 0 0];   % grey, like the buttons next to it
                else
                    b.BackgroundColor = [0.18 0.44 0.86]; b.FontColor = [1 1 1];   % blue: still to do
                end
            catch
            end
        end
        %

        function roiDrawSaved(app)
            % pre-draw the last confirmed ROIs (not editable until "Edit ROIs")
            for k = 1:numel(app.Rois)
                if isvalid(app.Rois(k).h), delete(app.Rois(k).h); end
            end
            app.Rois = struct('name', {}, 'shape', {}, 'h', {});
            R = app.P.rois;
            if isempty(R) || ~isfield(R, 'names') || isempty(R.names)
                % SV, November 16, 2026: I changed
                % app.roiStatusText('No ROIs yet: press Add ROI (platform, reward, port, ...)');
                % to this:  (v1.6.6: Add ROI is in the Edit ROIs menu)
                app.roiStatusText('No ROIs yet: Edit ROIs > Add (platform, reward, port, ...)');
                %
                return;
            end
            fs = [app.U.camImg.XData(2), app.U.camImg.YData(2)];
            wasConfirmed = isfield(app.P, 'roisConfirmed') && isequal(app.P.roisConfirmed, true);   % SV, November 16, 2026: I added (v1.6.5: roiMake below un-confirms)
            for k = 1:numel(R.names)
                shape = 'polygon'; par = R.camera{k};
                if isfield(R, 'shapes') && numel(R.shapes) >= k
                    shape = R.shapes{k}; par = R.params{k};
                end
                if isfield(R, 'frameSize') && ~isempty(R.frameSize) && ~isequal(R.frameSize, fs)
                    par = FCXD_SVv1.roiScale(shape, par, fs ./ R.frameSize);   % camera crop changed
                end
                app.roiMake(R.names{k}, shape, par, false);
            end
            % SV, November 16, 2026: I changed
            % app.roiStatusText(sprintf('From last session: %s. Check, then Confirm ROIs.', strjoin(R.names, ', ')));
            % to this:
            % (v1.6.5, Sam 2026-11-16: "i also dont want to have to confirm the ROI every time. when i confirm it the first time,
            % thats enough")
            if wasConfirmed
                app.RoiConfirmed = true; app.P.roisConfirmed = true;
                app.roiStatusText(sprintf('ROIs confirmed: %s (kept until you change them).', strjoin(R.names, ', ')));
            else
                app.roiStatusText(sprintf('From last session: %s. Check, then Confirm ROIs.', strjoin(R.names, ', ')));
            end
            %
            % SV, November 12, 2026: I added
            app.liveFast(true);      % outlines into the crisp view
            %
        end

        % SV, November 12, 2026: I added
        function liveFast(app, on)
            % on: crisp full-resolution view with the ROI outlines drawn in (not editable);
            % off: the axes view, where ROIs can be drawn and dragged
            cam = app.H.cam;
            if isempty(cam) || ~isfield(app.U, 'camLive') || ~isvalid(app.U.camLive), return; end
            if ~on
                cam.FastHold = true;
                cam.toAxesView();
                % SV, November 13, 2026: I added  (v1.6.1: the ROI shapes are hidden while the sharp view is on)
                for k = 1:numel(app.Rois), if isvalid(app.Rois(k).h), set(app.Rois(k).h, 'FaceAlpha', 0.2, 'LabelVisible', 'on'); end, end
                if isfield(app.U, 'ebTag') && isvalid(app.U.ebTag) && ~isempty(cam.Badge), app.U.ebTag.Visible = 'on'; end
                %
                return;
            end
            polys = {}; cols = zeros(0, 3);
            for k = 1:numel(app.Rois)
                h = app.Rois(k).h;
                if ~isvalid(h), continue; end
                [~, v] = FCXD_SVv1.roiRead(app.Rois(k).shape, h);
                polys{end+1} = v; cols(end+1, :) = h.Color; %#ok<AGROW>
            end
            hw = [app.U.camImg.YData(2), app.U.camImg.XData(2)];
            % SV, November 13, 2026: I changed
            % cam.setOverlay(polys, cols, hw);
            % to this:
            % (v1.6.1, Sam: ROIs while recording = thin outlines with small labels, no fills)
            nm = {};
            for k = 1:numel(app.Rois), if isvalid(app.Rois(k).h), nm{end + 1} = app.Rois(k).name; end, end %#ok<AGROW>
            cam.setOverlay(polys, cols, hw, nm);
            %
            % SV, November 13, 2026: I added
            % (v1.6.1, Sam's video: the picture flickered between the sharp view and the editing view under
            % it, with its filled ROI shapes and an old frame. When the PC is busy, the sharp view misses
            % paints and what is under it shows. So under it now: ROI shapes without fill or label (only
            % their outline, where the sharp view draws it too; not hidden: a hidden oval ROI reports other
            % vertices), no tag, and the camera keeps its picture current, see FcxdCamera.showFrame)
            for k = 1:numel(app.Rois), if isvalid(app.Rois(k).h), set(app.Rois(k).h, 'FaceAlpha', 0, 'LabelVisible', 'off'); end, end
            if isfield(app.U, 'ebTag') && isvalid(app.U.ebTag), app.U.ebTag.Visible = 'off'; end
            %
            cam.FastHold = false;
        end

        % SV, November 13, 2026: I added
        function closed = popOutGuard(app, backlog)
            % (v1.6.1) while recording, the Pop out window draws 50 pictures/s. If the camera falls
            % behind (more than 100 frames, 2 s, not yet written) it is closed: the recording comes first
            closed = false;
            if backlog > 100 && app.H.cam.closePopOut()
                closed = true;
                app.logMsg(sprintf(['Pop out closed: the camera fell behind (%d frames not yet written). ' ...
                    'The recording comes first.'], round(backlog)));
            end
        end
        %

        function camPopOut(app)
            % MATLAB's own camera window (old FCXD's "Preview PG"): full 50 frames/s
            if ~app.Simulate && (~app.reqOk('imaq') || ~app.reqOk('pointgrey'))
                app.needSoftware({'imaq', 'pointgrey'}, 'use the camera');
                return;
            end
            try
                app.H.cam.popOut();
                app.U.camLamp.Color = [0 0.8 0];
                app.showCamRate();   % SV, November 17, 2026: I added (v1.6.7: the MB/s once the camera is connected)
            catch e
                app.say(FCXD_SVv1.friendlyCamera(e), 'Camera');
            end
        end
        %

        function h = roiMake(app, name, shape, par, editable, ax)
            % par empty = let the user draw it now
            if nargin < 6, ax = app.U.camAx; end
            ia = 'none'; if editable, ia = 'all'; end
            col = app.roiColor(name, numel(app.Rois) + 1);
            h = FCXD_SVv1.roiDraw(ax, shape, par, col, name, ia);
            if ax == app.U.camAx
                app.Rois(end+1) = struct('name', name, 'shape', shape, 'h', h);
                app.RoiConfirmed = false;
                app.P.roisConfirmed = false;   % SV, November 16, 2026: I added (v1.6.5)
                addlistener(h, 'ROIMoved', @(~, ~) app.roiChanged());
            end
        end

        function roiChanged(app)
            if app.RoiConfirmed
                app.RoiConfirmed = false;
                app.P.roisConfirmed = false; app.saveSettings();   % SV, November 16, 2026: I added (v1.6.5)
                app.roiStatusText('ROIs changed: press Confirm ROIs.');
            end
        end

        function roiToggleEdit(app)
            app.RoiEditing = ~app.RoiEditing;
            ia = 'none'; if app.RoiEditing, ia = 'all'; end
            for k = 1:numel(app.Rois)
                if isvalid(app.Rois(k).h), app.Rois(k).h.InteractionsAllowed = ia; end
            end
            % SV, November 12, 2026: I added
            app.liveFast(~app.RoiEditing);   % editing happens in the axes view
            %
            if app.RoiEditing
                app.U.roiEdit.Text = 'Done editing';
                app.roiStatusText('Drag to move / stretch. Right-click a shape to delete it.');
                app.U.midTabs.SelectedTab = app.U.liveTab;
            else
                % SV, November 16, 2026: I changed
                % app.U.roiEdit.Text = 'Edit ROIs';
                % to this:  (v1.6.6: the button opens the ROI menu, see roiEditMenu)
                app.U.roiEdit.Text = ['Edit ROIs ' char(9662)];
                %
                app.roiStatusText('Press Confirm ROIs when they look right.');
            end
        end

        % SV, November 16, 2026: I added
        function roiEditMenu(app)
            % (v1.6.6, Sam 2026-11-16: "you can also fold the 'add roi' button functionality into the 'edit rois' button functinoality"; pick A, one menu: Move / resize, Add Platform / Reward / Port (each Rectangle / Oval / Point by point), Add other, Delete an ROI)
            % While editing, the button is "Done editing" and ends it; otherwise it opens the menu just above it.
            if app.RoiEditing, app.roiToggleEdit(); return; end
            names = app.roiNames();
            dm = app.U.roiDelMenu;
            delete(dm.Children);
            for k = 1:numel(names)
                uimenu(dm, 'Text', names{k}, 'MenuSelectedFcn', @(~, ~) app.roiDeleteNamed(names{k}));
            end
            dm.Enable = FCXD_SVv1.ifelse(isempty(names), 'off', 'on');
            mv = findobj(app.U.roiMenu.Children, 'flat', 'Tag', 'move');
            if ~isempty(mv), mv.Enable = FCXD_SVv1.ifelse(isempty(names), 'off', 'on'); end
            try
                p = getpixelposition(app.U.roiEdit, true);
                open(app.U.roiMenu, p(1), p(2) + p(4));
            catch e
                app.logMsg(['Edit ROIs menu: ' e.message]);
                app.roiToggleEdit();
            end
        end

        function roiDeleteNamed(app, name)
            % Edit ROIs > Delete an ROI > <name> (v1.6.6); the ROIs then need Confirm again, as after a right-click delete
            k = find(strcmp({app.Rois.name}, name), 1);
            if isempty(k), return; end
            if isvalid(app.Rois(k).h), delete(app.Rois(k).h); end
            app.Rois(k) = [];
            app.RoiConfirmed = false;
            app.P.roisConfirmed = false; app.saveSettings();
            % SV, December 9, 2026: I added
            % (v1.7.8, Sam 2026-12-09: "when i delete a ROI in run, it needs to get removed from the screen".
            % The ROI's own shape was deleted, but the crisp live view draws the ROIs into the picture itself
            % (setOverlay), and that copy kept the deleted ROI until something else happened to redraw it.)
            try
                cam = app.H.cam;
                if ~isempty(cam) && isvalid(cam) && ~cam.FastHold, app.liveFast(true); end
            catch
            end
            %
            app.logMsg(sprintf('ROI "%s" deleted.', name));
            app.roiStatusText(sprintf('"%s" deleted. Press Confirm ROIs when they look right.', name));
        end
        %

        function roiAdd(app, name, shape)
            if nargin < 3, shape = ''; end
            if isempty(name)
                if app.Quiet, return; end
                [name, shape] = app.roiAskNameShape(app.roiNames());
            end
            if isempty(name) || isempty(shape), return; end
            if any(strcmp(app.roiNames(), name))
                app.say(['There is already an ROI called "' name '".'], 'Add ROI');
                return;
            end
            app.U.midTabs.SelectedTab = app.U.liveTab;
            % SV, November 12, 2026: I added
            app.liveFast(false);     % draw in the axes view
            %
            app.roiStatusText(FCXD_SVv1.roiHowTo(shape, name));
            drawnow;
            app.roiMake(name, shape, [], true);
            app.roiStatusText('Added. Add more, or press Confirm ROIs.');
        end

        % SV, November 12, 2026: I added
        function roiAddMenu(app)
            % Add ROI: the name menu opens just above the button (Sam's pick A)
            try
                p = getpixelposition(app.U.roiAdd, true);
                open(app.U.roiMenu, p(1), p(2) + p(4));
            catch e
                % no menu: the typed name + shape questions, as before v1.5.9
                app.logMsg(['Add ROI menu: ' e.message]);
                app.roiAdd('');
            end
        end

        function roiAddOther(app)
            % "Other (type a name)...": type the name, then pick the shape
            if app.Quiet, return; end
            [name, shape] = app.roiAskNameShape(app.roiNames(), '');
            app.roiAdd(name, shape);
        end
        %

        % SV, November 12, 2026: I changed
        % function [name, shape] = roiAskNameShape(app, have)
        %     name = ''; shape = '';
        %     suggest = 'platform';
        %     for s = {'platform', 'reward', 'port'}
        %         if ~any(strcmp(have, s{1})), suggest = s{1}; break; end
        %     end
        % to this:
        % (suggest: the name filled in; "Other" in the Add ROI menu starts with an empty box)
        function [name, shape] = roiAskNameShape(app, have, suggest)
            name = ''; shape = '';
            if nargin < 3
                suggest = 'platform';
                for s = {'platform', 'reward', 'port'}
                    if ~any(strcmp(have, s{1})), suggest = s{1}; break; end
                end
            end
            %
            a = inputdlg('ROI name (letters, numbers, _):', 'Add ROI', [1 30], {suggest});
            figure(app.Fig);
            if isempty(a), return; end
            name = lower(regexprep(strtrim(a{1}), '[^A-Za-z0-9_]', ''));
            if isempty(name), return; end
            sel = uiconfirm(app.Fig, ['Shape for "' name '"?'], 'Add ROI', ...
                'Options', {'Rectangle', 'Oval', 'Point by point', 'Cancel'}, ...
                'DefaultOption', 1, 'CancelOption', 4, 'Icon', 'question');
            switch sel
                case 'Rectangle',      shape = 'rectangle';
                case 'Oval',           shape = 'ellipse';
                case 'Point by point', shape = 'polygon';
            end
        end

        function n = roiNames(app)
            n = {};
            for k = 1:numel(app.Rois)
                if isvalid(app.Rois(k).h), n{end+1} = app.Rois(k).name; end %#ok<AGROW>
            end
        end

        function roiSnapshot(app)
            try
                % SV, November 12, 2026: I added
                app.liveFast(false);     % the still goes into the axes view (to draw on)
                %
                app.H.cam.showSnapshot();
                app.U.camLamp.Color = [0 0.8 0];
                app.showCamRate();   % SV, November 17, 2026: I added (v1.6.7: the MB/s once the camera is connected)
            catch e
                app.say(['Camera: ' e.message], 'Snapshot');
            end
        end

        % SV, November 12, 2026: I added
        % ------------------------------------------------- empty-box photo (v1.5.11, Sam's pick C)
        % SV, November 13, 2026: I changed
        % function emptyBoxPhoto(app)
        % to this:
        % (v1.6.4: Confirm ROIs takes the photo too. B = a burst it already took (for its mouse check),
        % quiet = no pop-up on a camera error; ok = the photo was taken)
        function ok = emptyBoxPhoto(app, B, quiet)
            if nargin < 2, B = []; end
            if nargin < 3, quiet = false; end
            ok = false;
        %
            % newest camera frame at full resolution (like the raw .avi), kept for the next Launch,
            % which saves it as <ID>_empty_box.png; a white flash + "Empty box <check> HH:MM" tag show it
            if app.Running, return; end
            % SV, November 13, 2026: I changed
            % try
            %     img = app.H.cam.snapshot();
            % catch e
            %     app.say(['Camera: ' e.message], 'Empty box photo');
            %     return;
            % end
            % t = now;
            % app.EmptyBox = struct('img', img(:, :, 1), 'time', t);
            % to this:
            % (v1.6.0: a burst of 25 frames over 0.5 s: the median is the photo, and the burst is the
            % live tracker's background with its camera-noise estimate)
            % SV, November 13, 2026: I changed
            % try
            %     B = app.H.cam.burst(25, 0.5);
            % catch e
            %     app.say(['Camera: ' e.message], 'Empty box photo');
            %     return;
            % end
            % to this:
            if isempty(B)
                try
                    B = app.H.cam.burst(25, 0.5);
                catch e
                    app.logMsg(['Empty box photo FAILED (camera): ' e.message]);
                    if ~quiet, app.say(['Camera: ' e.message], 'Empty box photo'); end
                    return;
                end
            end
            %
            img = uint8(median(double(B), 3));
            t = now;
            % SV, November 13, 2026: I changed
            % app.EmptyBox = struct('img', img, 'time', t);
            % to this:
            % (v1.6.5, Sam: "doing this only once at the start of an experimental day is fine ... within TrainD1, a
            % single empty box photo is fine. on TrainD2 i should take a new one that all the sessions that day
            % will reference". The photo knows its Day (from the ID) and date, and is saved with its burst so a
            % restarted app still has it: %LOCALAPPDATA%\FCXD_SVv1\empty_box\<Day>_<yyyymmdd>.mat)
            % SV, December 4, 2026: I changed
            % app.EmptyBox = struct('img', img, 'time', t, 'day', app.dayKey());
            % to this:  (v1.7.6, Sam: "right after i go to quicktrack setup and take an empty pic of the box, and hit start
            % experiment, the prompt says i dont have an empty box photo. but i just took it". used = a session was
            % recorded with it; until then the photo follows the Experiment ID's Day, see dayPhoto)
            app.EmptyBox = struct('img', img, 'time', t, 'day', app.dayKey(), 'used', false);
            %
            app.saveDayPhoto(B, img, t);
            %
            % SV, November 13, 2026: I added  (v1.6.1: the mask is painted on this photo)
            app.TrkPhoto = app.EmptyBox;
            if app.setupVisible() && ~strcmp(app.Brush.tool, 'view'), app.drawPhoto(); app.setupCaption(); end
            %
            try
                app.Live.setBackground(B);
                app.P.trk.bgTime = datestr(t, 'yyyy-mm-dd HH:MM:SS');
                app.logMsg(sprintf('Live tracking background set (camera noise %.1f grey levels).', app.Live.P.sigma));
            catch e2
                app.logMsg(['Live tracking background: ' e2.message]);
            end
            app.syncSetupControls();
            %
            app.U.camLamp.Color = [0 0.8 0];
            app.showCamRate();   % SV, November 17, 2026: I added (v1.6.7: the MB/s once the camera is connected)
            app.showEmptyBoxTag(sprintf('Empty box %s %s', char(10003), datestr(t, 'HH:MM')));
            cam = app.H.cam;
            cam.flash(0.3);
            if ~cam.IdleLive && ~cam.Recording      % no live picture running: show the flash here
                cam.showImage(img); drawnow; pause(0.15);
                cam.FlashUntil = 0; cam.showImage(img);
            end
            app.logMsg(['Empty box photo taken ' datestr(t, 'HH:MM:SS')]);
            ok = true;     % SV, November 13, 2026: I added (v1.6.4)
        end

        function showEmptyBoxTag(app, txt)
            % green tag top-left of the camera view: drawn into the crisp view's frames, and as a
            % text label in the axes view (ROI editing); '' = remove
            cam = app.H.cam;
            if isempty(txt)
                cam.Badge = [];
                if isfield(app.U, 'ebTag') && isvalid(app.U.ebTag), app.U.ebTag.Visible = 'off'; end
                return;
            end
            % SV, November 13, 2026: I changed
            % try
            %     cam.Badge = FCXD_SVv1.tagBitmap(txt, [0.13 0.55 0.27]);
            % catch
            %     cam.Badge = [];
            % end
            % if ~isfield(app.U, 'ebTag') || ~isvalid(app.U.ebTag)
            %     app.U.ebTag = text(app.U.camAx, 14, 14, '', 'Color', [1 1 1], 'FontWeight', 'bold', ...
            %         'FontName', 'Segoe UI Symbol', 'BackgroundColor', [0.13 0.55 0.27], 'Margin', 4, ...
            %         'VerticalAlignment', 'top', 'HitTest', 'off', 'PickableParts', 'none');
            % end
            % to this:
            % (Sam 2026-11-13: the on-video text was "ugly and not in the style" of the Run tab: now the
            % live bar's style, a dark pill with "EMPTY BOX" in muted Segoe UI Semibold and a green
            % check + time; the axes view's label matches it)
            C = fcxd_palette();
            tm = regexp(txt, '\d+:\d+$', 'match', 'once');
            try
                [rgb, a] = fcxd_overlay_pill(struct('text', {'EMPTY BOX', [char(10003) ' ' tm]}, ...
                    'color', {C.muted, C.pump}, 'size', {9, 10}));
                cam.Badge = struct('rgb', rgb, 'a', a);
            catch
                cam.Badge = [];
            end
            if ~isfield(app.U, 'ebTag') || ~isvalid(app.U.ebTag)
                app.U.ebTag = text(app.U.camAx, 14, 14, '', 'Color', C.pump / 255, 'FontName', 'Segoe UI Semibold', ...
                    'FontSize', 10, 'BackgroundColor', C.panel / 255, 'EdgeColor', C.border / 255, 'Margin', 3, ...
                    'VerticalAlignment', 'top', 'HitTest', 'off', 'PickableParts', 'none');
            end
            txt = ['EMPTY BOX  ' char(10003) ' ' tm];
            %
            app.U.ebTag.String = txt;
            app.U.ebTag.Visible = 'on';
        end
        %

        % SV, November 13, 2026: I added
        % ======================================================= live tracking (v1.6.0)
        % Sam 2026-11-12/13; plan + picks: design\live_tracking_plan (2026-11-12).md. Setup = pick C
        % (2026-11-10) on the live picture + exclusion brush; numbers = tiles under the camera (pick A);
        % "Whole track" = freezing-map style. Tracker: FcxdLiveTracker (QuickTrack building blocks).
        function initLiveTracking(app)
            D = FCXD_SVv1.trkDefaults(); T = app.P.trk;
            if ~isstruct(T), T = D; end
            fn = fieldnames(D);
            for k = 1:numel(fn), if ~isfield(T, fn{k}), T.(fn{k}) = D.(fn{k}); end, end
            app.P.trk = T;
            app.Live = FcxdLiveTracker([app.U.camImg.XData(2), app.U.camImg.YData(2)]);
            for f = {'K', 'MinContrast', 'RelContrast', 'MinArea', 'MaxJump', 'SmoothWin', 'Mode'}
                app.Live.O.(f{1}) = T.(f{1});
            end
            app.Live.rebuild();
            if ~FCXD_SVv1.PortNumbers, app.Live.ZoneOff = {'port'}; end   % SV, November 16, 2026: I added (v1.6.5, port under construction)
            app.Live.PxPerCm = T.pxPerCmCam; app.Live.Calibrated = logical(T.calibrated);
            app.Live.EntryMinSec = T.entryMinSec;   % SV, November 18, 2026: I added (v1.6.8: the entry/exit rule)
            if size(T.area, 1) >= 3, app.Live.setArea(T.area); end
            ex = app.P.trkExclude;
            if ~isempty(ex) && isequal(size(ex), [app.Live.CamSize(2) app.Live.CamSize(1)]), app.Live.setExclude(full(ex)); end
            app.TileT = tic; app.SetupT = tic;
            app.H.cam.OnFrames = @(fr, t, k, rec) app.onCamFrames(fr, t, k, rec);
            app.H.cam.OnLive = @(what) app.camLive(what);   % SV, December 10, 2026: I added (v1.7.9: the Camera light)
            app.H.cam.Decorate = @(rgb) app.liveDecorate(rgb);
            app.syncSetupControls();
            app.updateTiles(true);
            app.trkSetupInit();   % SV, December 9, 2026: I added (v1.7.8: saved setups; the first is today's settings)
            app.applyMouseScale();   % SV, December 9, 2026: I added (v1.7.8)
        end

        % SV, December 9, 2026: I added
        % ======================================================= saved QuickTrack setups (v1.7.8)
        % Sam on the 5th Flr rig, 2026-12-09: "can the scales be based on pixel size instead of cm so that i dont have to
        % calibrate every time?" A scale in pixels can't work (the same mouse is ~1700 px2 in the OFT, ~650 in the EZM),
        % so each setup is remembered once and picked. His pick 1B (no answer in 5 min): a setup holds everything in
        % QuickTrack setup, the scale, the tracking area, the mask and the sliders. The setup in use is kept up to date
        % whenever the settings are saved, so whatever he changes in the OFT stays with the OFT. The empty box photo
        % is not part of it: it already belongs to the Day (OFT, EZM, TrainD1) and the date.
        function f = trkSetupFields(~)
            f = {'pxPerCmCam', 'calibrated', 'calibratedAt', 'calibCm', 'area', 'K', 'MinContrast', 'RelContrast', ...
                 'MinArea', 'MaxJump', 'SmoothWin', 'Mode', 'entryMinSec', 'mousePx2'};
        end

        % SV, December 9, 2026: I added
        % (v1.7.8, Sam on 5th, 2026-12-09, to "Auto ... would set all the size rules from that mouse, so tracking works
        % even if the scale is off": "ok this is probably good") the tracker's MouseScale from the mouse Auto last
        % measured and the scale in use. 1 (no change) unless that mouse measures under a real mouse's size, which
        % means the scale is off for this arena. say = log it (after an Auto look)
        function applyMouseScale(app, say)
            if nargin < 2, say = false; end
            L = app.Live; if isempty(L) || ~isvalid(L), return; end
            T = app.P.trk; a = NaN; if isfield(T, 'mousePx2'), a = T.mousePx2; end
            pxcm = T.pxPerCmCam * 640 / 1024;
            old = L.MouseScale;
            L.MouseScale = FcxdLiveTracker.mouseScale(a, pxcm, L.RefMouseCm2);
            if say && L.MouseScale < 1
                app.logMsg(sprintf(['The mouse measures %.1f cm%s at %.1f px/cm, smaller than any mouse: the scale looks ' ...
                    'off for this arena. Until you calibrate it, the tracker judges the mouse''s size as if the scale ' ...
                    'were %.1f px/cm, so it can still find the mouse after losing it. Distances, speed and freezing stay ' ...
                    'on %.1f px/cm.'], a / pxcm ^ 2, char(178), pxcm, pxcm * sqrt(L.MouseScale), pxcm));
            elseif say && old < 1 && L.MouseScale == 1
                app.logMsg('The mouse measures a normal size at this scale: the tracker''s size rules are back to the scale.');
            end
        end

        function trkSetupInit(app)
            % the first time: one setup called "FCXD box", holding the settings as they are
            if ~isfield(app.P, 'trkSetups') || ~isstruct(app.P.trkSetups) || isempty(app.P.trkSetups)
                app.P.trkSetups = struct('name', {}, 'saved', {}, 'trk', {}, 'exclude', {});
                app.P.trkSetup = 'FCXD box';
                app.trkSetupStore();
            end
            if ~isfield(app.P, 'trkSetup') || ~any(strcmp({app.P.trkSetups.name}, app.P.trkSetup))
                app.P.trkSetup = app.P.trkSetups(1).name;
            end
            app.trkSetupShow();
        end

        function trkSetupStore(app)
            % the settings as they are now, into the setup in use
            if ~isfield(app.P, 'trkSetup') || isempty(app.P.trkSetup) || ~isstruct(app.P.trk), return; end
            T = struct();
            for f = app.trkSetupFields()
                if isfield(app.P.trk, f{1}), T.(f{1}) = app.P.trk.(f{1}); end
            end
            E = struct('name', app.P.trkSetup, 'saved', datestr(now, 'yyyy-mm-dd HH:MM'), 'trk', T, ...
                'exclude', sparse(logical(full(app.P.trkExclude))));
            k = find(strcmp({app.P.trkSetups.name}, app.P.trkSetup), 1);
            if isempty(k), k = numel(app.P.trkSetups) + 1; end
            app.P.trkSetups(k) = E;
        end

        function trkSetupPick(app, name)
            % the dropdown: another saved setup, or "New setup..." (a new one from the settings as they are now)
            if strcmp(name, app.P.trkSetup), return; end
            if app.Running
                app.say('A session is running: pick the setup between sessions.', 'Setup'); app.trkSetupShow(); return;
            end
            app.trkSetupStore();                               % the old one keeps what was changed in it
            if strcmp(name, FCXD_SVv1.NewSetupItem)
                nm = '';
                if ~app.Quiet
                    a = inputdlg('Name of the new setup (e.g. OFT, EZM):', 'New setup', [1 40], {''});
                    if ~isempty(a), nm = strtrim(a{1}); end
                end
                if isempty(nm), app.trkSetupShow(); return; end
                app.trkSetupNew(nm);
                return;
            end
            k = find(strcmp({app.P.trkSetups.name}, name), 1);
            if isempty(k), app.trkSetupShow(); return; end
            E = app.P.trkSetups(k);
            for f = fieldnames(E.trk)', app.P.trk.(f{1}) = E.trk.(f{1}); end
            app.P.trkExclude = E.exclude;
            app.P.trkSetup = name;
            app.trkApplyToTracker();
            app.logMsg(sprintf('QuickTrack setup "%s" (saved %s): %.1f px/cm, Min size %s.', name, E.saved, ...
                app.P.trk.pxPerCmCam * 640 / 1024, app.trkValueText('MinArea', app.P.trk.MinArea)));
            app.trkSetupShow();
            app.saveSettings();
        end

        function trkSetupNew(app, nm)
            % a new setup, starting from the settings as they are now; Sam then calibrates and draws for that arena
            nm = regexprep(nm, '[\\/:*?"<>|]', '');
            if any(strcmp({app.P.trkSetups.name}, nm))
                app.say(sprintf('There is already a setup called "%s". Pick it from the list.', nm), 'New setup');
                app.trkSetupShow(); return;
            end
            app.P.trkSetup = nm;
            app.trkSetupStore();
            app.logMsg(sprintf('New QuickTrack setup "%s", from the settings in use. Calibrate it for this arena.', nm));
            app.trkSetupShow();
            app.saveSettings();
        end

        function trkApplyToTracker(app)
            % app.P.trk and the mask into the live tracker and the panel, as initLiveTracking does at start-up
            T = app.P.trk; L = app.Live;
            if isempty(L) || ~isvalid(L), return; end
            for f = {'K', 'MinContrast', 'RelContrast', 'MinArea', 'MaxJump', 'SmoothWin', 'Mode'}
                if isfield(T, f{1}), L.O.(f{1}) = T.(f{1}); end
            end
            L.rebuild();
            L.PxPerCm = T.pxPerCmCam; L.Calibrated = logical(T.calibrated);
            if isfield(T, 'entryMinSec'), L.EntryMinSec = T.entryMinSec; end
            if size(T.area, 1) >= 3, L.setArea(T.area); else, L.setArea([]); end
            ex = app.P.trkExclude;
            if ~isempty(ex) && isequal(size(ex), [L.CamSize(2) L.CamSize(1)]), L.setExclude(full(ex)); else, L.setExclude([]); end
            try if isfield(app.U, 'setup') && isfield(app.U.setup, 'entryMin'), app.U.setup.entryMin.Value = T.entryMinSec; end, catch, end
            app.applyMouseScale();
            app.syncSetupControls();
            try app.rerenderSetup(); catch, end
        end

        function trkSetupShow(app)
            % the dropdown in step 1 shows the saved setups and the one in use
            if ~isfield(app.U, 'setup') || ~isfield(app.U.setup, 'setupDD') || ~isvalid(app.U.setup.setupDD), return; end
            dd = app.U.setup.setupDD;
            names = {app.P.trkSetups.name};
            if isempty(names), return; end
            dd.Items = [names, {FCXD_SVv1.NewSetupItem}];
            if any(strcmp(names, app.P.trkSetup)), dd.Value = app.P.trkSetup; end
            k = find(strcmp(names, app.P.trkSetup), 1);
            if ~isempty(k)
                dd.Tooltip = sprintf(['"%s": its scale, tracking area, mask and sliders come back when you pick it. ' ...
                    'Saved %s. Whatever you change now is kept in it.'], names{k}, app.P.trkSetups(k).saved);
            end
        end
        %

        function onCamFrames(app, fr, t, k, rec)
            % camera hook: recorded frames -> tracker (+ tiles twice a second); idle frames -> Setup views
            L = app.Live;
            if isempty(L) || ~isvalid(L), return; end
            if ndims(fr) == 3 && size(fr, 3) > 1, fr = reshape(fr, size(fr, 1), size(fr, 2), 1, []); end
            if rec
                if ~app.LiveRec || ~L.HasBg, return; end
                n = size(fr, 4);
                sel = 1:n;
                if n > 10, sel = unique([1:ceil(n / 5):n, n]); end         % falling behind: thin out
                L.step(fr(:, :, 1, sel), t(sel), k(sel));
                return;
            end
            if app.AutoLook.active, app.trkAutoFrame(fr(:, :, 1, end)); end   % SV, November 13, 2026: I added (v1.6.5: Auto's 10-s look)
            if ~app.setupVisible() || toc(app.SetupT) < 0.12, return; end
            app.SetupT = tic;
            if L.HasBg
                if L.N > 6000, L.reset(); end                                  % the preview's own track
                t1 = tic;
                rr = L.step(fr(:, :, 1, end), t(end), NaN, true);
                ms = 1000 * toc(t1);
                if ~isempty(app.TrkTest)
                    app.TrkTest.n = app.TrkTest.n + 1; app.TrkTest.found = app.TrkTest.found + rr.ok;
                    app.TrkTest.ms = app.TrkTest.ms + ms;
                    if toc(app.TrkTest.t0) >= app.TrkTest.dur, app.finishTrkTest(); end
                end
            end
            app.setupRender(fr(:, :, 1, end));
        end

        function rgb = liveDecorate(app, rgb)
            % crisp-view hook: the track (during a session; the whole track also afterwards)
            L = app.Live;
            if isempty(L) || ~isvalid(L) || L.N == 0, return; end
            whole = isfield(app.U, 'wholeTrack') && isvalid(app.U.wholeTrack) && app.U.wholeTrack.Value;
            % SV, November 21, 2026: I changed
            % if ~app.LiveRec && ~whole, return; end
            % if app.setupVisible(), return; end
            % L.ShowDots = app.LiveRec;
            % to this:  (v1.7.3, Re-track Watch: the watched track is drawn as during a session: dots and the trail)
            watching = app.watchOn() && ~app.watchSetupOn();
            if ~app.LiveRec && ~whole && ~watching, return; end
            if app.setupVisible(), return; end
            L.ShowDots = app.LiveRec || watching;
            %
            % SV, November 13, 2026: I changed
            % rgb = L.decorate(rgb, whole);
            % to this:
            % (v1.6.1: while recording the picture stays at full contrast, the track fainter and thinner)
            % SV, November 21, 2026: I changed
            % rgb = L.decorate(rgb, whole, app.LiveRec);
            % to this:  (v1.7.3: the same look while watching)
            rgb = L.decorate(rgb, whole, app.LiveRec || watching);
            %
            %
        end

        function setWholeTrack(app, ~)
            app.updateLegend();
            if ~app.H.cam.IdleLive && ~app.H.cam.Recording && ~isempty(app.H.cam.LastImg)
                try app.H.cam.showImage(app.H.cam.LastImg); catch, end          % redraw the still
            end
        end

        function updateLegend(app)
            % bottom-left label of the live view, in the live bar's style (only while there is a track)
            cam = app.H.cam; L = app.Live;
            if isempty(L) || ~isvalid(L) || (~app.LiveRec && L.N == 0)
                cam.Legend = []; return;
            end
            C = fcxd_palette();
            whole = isfield(app.U, 'wholeTrack') && isvalid(app.U.wholeTrack) && app.U.wholeTrack.Value;
            it = struct('text', {'MIDBACK', 'HEAD'}, 'color', {C.muted, C.muted}, 'swatch', {'square', 'square'}, ...
                'swatchColor', {C.pump, [255 255 255]}, 'size', {9, 9});
            if ~L.UseHead, it = it(1); end    % SV, November 13, 2026: I added (v1.6.4: no head dot, Sam)
            if whole
                it(end + 1) = struct('text', 'FREEZING', 'color', C.muted, 'swatch', 'open', 'swatchColor', [255 255 255], 'size', 9);
                it(end + 1) = struct('text', 'START', 'color', C.muted, 'swatch', '', 'swatchColor', [], 'size', 9);
                it(end + 1) = struct('text', 'END', 'color', C.muted, 'swatch', 'jet', 'swatchColor', [], 'size', 9);
            else
                it(end + 1) = struct('text', 'LAST 10 S', 'color', C.muted, 'swatch', 'square', 'swatchColor', [70 140 255], 'size', 9);
            end
            try
                [rgb, a] = fcxd_overlay_pill(it);
                cam.Legend = struct('rgb', rgb, 'a', a);
            catch
                cam.Legend = [];
            end
        end

        % ------------------------------------------------------------- tiles (pick A)
        % SV, November 13, 2026: I changed
        % function buildTiles(app, gl)
        %     C = fcxd_palette();
        %     st = uigridlayout(gl, [1 5]); st.Layout.Row = 3; st.Layout.Column = 1;
        %     st.Padding = [0 0 0 0]; st.ColumnSpacing = 6; st.BackgroundColor = C.bg / 255;
        %     st.ColumnWidth = {'1x', '1x', '1x', '0.8x', '1.7x'};
        %     ttl = {'PLATFORM', 'REWARD (HEAD)', 'TRACK', 'SPEED NOW', 'FREEZING'};
        %     col = {[86 168 255], [246 186 62], C.muted, C.muted, C.shock};
        %     T = struct('grid', {}, 'title', {}, 'val', {}, 'sub', {}, 'sub2', {});
        %     for k = 1:5
        %         g = uigridlayout(st, [4 1]); g.RowHeight = {14, 24, 13, 13}; g.RowSpacing = 0; g.Padding = [8 3 8 3];
        %         g.BackgroundColor = C.panel / 255;
        %         T(k).grid = g;
        %         T(k).title = uilabel(g, 'Text', ttl{k}, 'FontSize', 10, 'FontColor', col{k} / 255, 'FontWeight', 'bold', 'FontName', 'Segoe UI Semibold');
        %         T(k).val = uilabel(g, 'Text', char(8211), 'FontSize', 17, 'FontColor', C.text / 255, 'FontWeight', 'bold', 'FontName', 'Bahnschrift');
        %         T(k).sub = uilabel(g, 'Text', '', 'FontSize', 10, 'FontColor', C.muted / 255);
        %         T(k).sub2 = uilabel(g, 'Text', '', 'FontSize', 10, 'FontColor', C.muted / 255, 'FontWeight', 'bold');
        %     end
        %     app.U.tiles = T;
        %     app.U.tileGrid = st;
        % end
        % function updateTiles(app, force)
        %     if nargin < 2, force = false; end
        %     if ~isfield(app.U, 'tiles') || isempty(app.Live) || ~isvalid(app.Live), return; end
        %     if ~force && toc(app.TileT) < 0.5, return; end
        %     app.TileT = tic;
        %     C = fcxd_palette(); T = app.U.tiles; L = app.Live;
        %     dash = char(8211); dot = [' ' char(183) ' '];
        %     mm = @(s) sprintf('%d:%02d', floor(s / 60), floor(mod(s, 60)));
        %     R = L.readouts(app.LiveTones);
        %     % the two ROI tiles: platform and reward/port first, else the first two ROIs
        %     names = {L.Rois.name};
        %     pick = [find(strcmpi(names, 'platform'), 1), find(strcmpi(names, 'reward') | strcmpi(names, 'port'), 1)];
        %     for k = 1:numel(names), if numel(pick) < 2 && ~any(pick == k), pick(end + 1) = k; end, end %#ok<AGROW>
        %     roiCol = {[86 168 255], [246 186 62]};
        %     for j = 1:2
        %         if j <= numel(pick) && R.n > 0
        %             r = R.roi(pick(j));
        %             ref = ''; if strcmp(r.ref, 'head'), ref = ' (HEAD)'; end
        %             T(j).title.Text = [upper(r.name) ref];
        %             T(j).val.Text = sprintf('%s  %.0f%%', mm(r.sec), r.pct);
        %             T(j).sub.Text = sprintf('%d entries', r.entries);
        %         else
        %             if j <= numel(pick), T(j).title.Text = upper(names{pick(j)}); end
        %             T(j).val.Text = dash; T(j).sub.Text = '';
        %         end
        %         T(j).title.FontColor = roiCol{j} / 255;
        %     end
        %     % reason / state in the track tile when there are no numbers
        %     if R.n == 0
        %         for j = 3:5, T(j).val.Text = dash; T(j).sub.Text = ''; T(j).sub2.Text = ''; end
        %         if ~app.P.trk.liveOn
        %             T(3).sub.Text = 'live tracking off';
        %         elseif ~L.HasBg
        %             T(3).sub.Text = 'take an Empty box photo'; T(3).sub2.Text = 'to track live';
        %         else
        %             T(3).sub.Text = 'tracks from Launch';
        %         end
        %         return;
        %     end
        %     T(3).val.Text = sprintf('%.1f m', R.trackM);
        %     T(3).sub.Text = sprintf('avg %.1f cm/s', R.speedAvg);
        %     if ~L.Calibrated, T(3).sub2.Text = 'not calibrated (18 px/cm)'; else, T(3).sub2.Text = ''; end
        %     T(4).val.Text = sprintf('%.1f cm/s', R.speedNow);
        %     T(4).sub.Text = sprintf('found %.0f%%', R.pctFound);
        %     T(5).val.Text = sprintf('%.0f%%', R.frzPct);
        %     parts = {};
        %     for k = 1:numel(R.roi), parts{end + 1} = sprintf('%s %.0f%%', R.roi(k).name, R.frzWhere(k)); end %#ok<AGROW>
        %     parts{end + 1} = sprintf('other %.0f%%', R.frzWhere(end));
        %     T(5).sub.Text = strjoin(parts, dot);
        %     tn = find(~isnan(R.toneFrz), 1, 'last');
        %     s2 = '';
        %     if ~isempty(tn), s2 = sprintf('tone %d: %.0f%%', tn, R.toneFrz(tn)); end
        %     if R.frzNow
        %         s2 = strtrim(sprintf('FREEZING now %s%s%s', R.frzNowWhere, dot, s2));
        %         T(5).sub2.FontColor = C.shock / 255;
        %     else
        %         T(5).sub2.FontColor = C.muted / 255;
        %     end
        %     T(5).sub2.Text = s2;
        % end
        % to this:
        % (v1.6.2, Sam's pick A: 7 tiles. PLATFORM, REWARD (HEAD), PORT (HEAD): time and % . entries .
        % "n tone . n ITI"; TRACK in cm . mouse tracked %; SPEED now . avg; FREEZING as before; SHOCKS
        % AVOIDED k/n. Spec: design\live_tiles_pick_A (Sam 2026-11-13).md. Same row height: the live
        % picture keeps its height)
        function buildTiles(app, gl)
            C = fcxd_palette();
            % SV, November 21, 2026: I changed
            % st = uigridlayout(gl, [1 7]); st.Layout.Row = 3; st.Layout.Column = 1;
            % to this:  (v1.7.3: row 4, the Re-track Watch player strip is row 3)
            st = uigridlayout(gl, [1 7]); st.Layout.Row = 4; st.Layout.Column = 1;
            %
            st.Padding = [0 0 0 0]; st.ColumnSpacing = 5; st.BackgroundColor = C.bg / 255;
            st.ColumnWidth = {'1x', '1x', '1x', '1.1x', '0.85x', '1.45x', '1.1x'};
            % SV, November 13, 2026: I changed
            % ttl = {'PLATFORM', 'REWARD (HEAD)', 'PORT (HEAD)', 'TRACK', 'SPEED', 'FREEZING', 'SHOCKS AVOIDED'};
            % to this:  (v1.6.4: zones by MidBack, no head point)
            ttl = {'PLATFORM', 'REWARD', 'PORT', 'TRACK', 'SPEED', 'FREEZING', 'SHOCKS AVOIDED'};
            %
            % SV, November 18, 2026: I changed
            % col = {[86 168 255], [246 186 62], [64 214 142], C.muted, C.muted, C.shock, C.shock};
            % to this:
            % (v1.6.8, Sam's pick 3: the tile titles in the ROI colours, from roiColor. The old REWARD title was
            % amber and PORT green, the reverse of their ROI outlines)
            col = {255 * app.roiColor('platform', 1), 255 * app.roiColor('reward', 1), 255 * app.roiColor('port', 1), ...
                C.muted, C.muted, C.shock, C.shock};
            %
            T = struct('grid', {}, 'title', {}, 'val', {}, 'sub', {}, 'sub2', {});
            for k = 1:7
                g = uigridlayout(st, [4 1]); g.RowHeight = {14, 24, 13, 13}; g.RowSpacing = 0; g.Padding = [7 3 6 3];
                g.BackgroundColor = C.panel / 255;
                T(k).grid = g;
                T(k).title = uilabel(g, 'Text', ttl{k}, 'FontSize', 10, 'FontColor', col{k} / 255, 'FontWeight', 'bold', 'FontName', 'Segoe UI Semibold');
                T(k).val = uilabel(g, 'Text', char(8211), 'FontSize', 17, 'FontColor', C.text / 255, 'FontWeight', 'bold', 'FontName', 'Bahnschrift');
                T(k).sub = uilabel(g, 'Text', '', 'FontSize', 10, 'FontColor', C.muted / 255);
                T(k).sub2 = uilabel(g, 'Text', '', 'FontSize', 10, 'FontColor', C.muted / 255, 'FontWeight', 'bold');
            end
            % SV, November 17, 2026: I added
            % (v1.6.7, Sam's picks L1 + I3: FREEZING is grey, and a red label (like the TONE / SHOCK pills in the top
            % bar) only while freezing; under the time, "Plat N% . Rew N%" (ROI names in their colours) and
            % "Tone N% . ITI N%". The title sits in a 'fit' column so the red label hugs the word)
            tg = uigridlayout(T(6).grid, [1 2]); tg.Padding = [0 0 0 0]; tg.ColumnSpacing = 0;
            tg.ColumnWidth = {'fit', '1x'}; tg.BackgroundColor = C.panel / 255;
            tg.Layout.Row = 1; tg.Layout.Column = 1;
            T(6).title.Parent = tg; T(6).title.Layout.Row = 1; T(6).title.Layout.Column = 1;
            T(6).title.FontColor = C.muted / 255; T(6).title.BackgroundColor = C.panel / 255;
            T(6).title.Text = ' FREEZING ';
            T(6).sub.Interpreter = 'html';
            T(6).sub2.FontWeight = 'normal';
            %
            % SV, December 8, 2026: I added
            % (v1.7.8, Sam: "build this functionality into the shocks avoided panel in the run tab. just have a button that
            % becomes active at the end of the session called 'review' that pulls up this seperate page where i can review
            % the successful shocks". The count and a Review button share the tile's second row)
            vg = uigridlayout(T(7).grid, [1 2]); vg.Padding = [0 0 0 0]; vg.ColumnSpacing = 4;
            vg.ColumnWidth = {'1x', 56}; vg.BackgroundColor = C.panel / 255;
            vg.Layout.Row = 2; vg.Layout.Column = 1;
            T(7).val.Parent = vg; T(7).val.Layout.Row = 1; T(7).val.Layout.Column = 1;
            app.U.shockReview = uibutton(vg, 'Text', 'Review', 'FontSize', 10, 'Enable', 'off', ...
                'Tooltip', ['Watch every shock of the session (1 s before to 1 s after) and correct Avoided / Shocked. ' ...
                'Active once the session has ended; opens when its video is made.'], ...
                'ButtonPushedFcn', @(~, ~) app.reviewShocks());
            app.U.shockReview.Layout.Row = 1; app.U.shockReview.Layout.Column = 2;
            %
            app.U.tiles = T;
            app.U.tileGrid = st;
        end

        % SV, November 18, 2026: I added
        function updateLanes(app, L, names)
            % (v1.6.8, Sam: "in the saved videos, i like the timeline bars on the bottom marking ROI time and freezing.
            % can we put this into the live view as well?"; pick B1) the live bar's lanes, from the same tracker data
            % the video's bottom bar uses: the mouse in the platform and reward ROIs (each in its ROI's colour, the
            % reward left out while "under construction") and freezing. Tracker times are from the camera start; the
            % bar's clock starts LiveT0 later
            try
                B = app.LiveBar;
                if ~app.LiveRec || isempty(B) || ~isvalid(B) || ~B.Lanes || L.N == 0, return; end
                n = L.N;
                t = L.T(1:n) - app.LiveT0;
                plat = find(strcmpi(names, 'platform'), 1);
                rw = find(strcmpi(names, 'reward'), 1);
                if ~isempty(rw) && any(strcmpi(names{rw}, L.ZoneOff)), rw = []; end
                pIn = []; rIn = []; pc = []; rc = [];
                if ~isempty(plat), pIn = L.In(1:n, plat); pc = app.roiColorNow(names{plat}); end
                if ~isempty(rw), rIn = L.In(1:n, rw); rc = app.roiColorNow(names{rw}); end
                B.setLanes(t, pIn, rIn, logical(L.Frz(1:n)), pc, rc);
            catch e
                if ~app.LiveBarErr, app.logMsg(['Live bar lanes: ' e.message]); app.LiveBarErr = true; end
            end
        end

        function c = roiColorNow(app, name)
            % the colour this ROI is drawn in on the camera (as the tile titles), else its default
            c = app.roiColor(lower(name), 1);
            for q = 1:numel(app.Rois)
                if isvalid(app.Rois(q).h) && strcmpi(app.Rois(q).name, name), c = app.Rois(q).h.Color; return; end
            end
        end
        %

        function updateTiles(app, force)
            if nargin < 2, force = false; end
            if ~isfield(app.U, 'tiles') || isempty(app.Live) || ~isvalid(app.Live), return; end
            if ~force && toc(app.TileT) < 0.5, return; end
            app.TileT = tic;
            C = fcxd_palette(); T = app.U.tiles; L = app.Live;
            dash = char(8211); dot = [' ' char(183) ' '];
            mm = @(s) sprintf('%d:%02d', floor(s / 60), floor(mod(s, 60)));
            R = L.readouts(app.LiveTones, app.LiveShocks);
            % the three zone tiles: platform, reward, port by name; any other ROIs fill a free tile
            names = {L.Rois.name};
            want = {'platform', 'reward', 'port'};
            pick = zeros(1, 3);
            for j = 1:3
                m = find(strcmpi(names, want{j}), 1);
                if ~isempty(m), pick(j) = m; end
            end
            rest = setdiff(1:numel(names), pick);
            for j = 1:3
                if pick(j) == 0 && ~isempty(rest), pick(j) = rest(1); rest(1) = []; end
            end
            app.updateLanes(L, names);   % SV, November 18, 2026: I added (v1.6.8, B1: the live bar's ROI / freezing lanes)
            for j = 1:3
                if pick(j) > 0
                    ref = ''; if strcmp(L.Rois(pick(j)).ref, 'head'), ref = ' (HEAD)'; end
                    T(j).title.Text = [upper(names{pick(j)}) ref];
                    % (Sam: "match the color of the ROI i drew with the color of the stats panel"): the
                    % tile's title in that ROI's colour
                    for q = 1:numel(app.Rois)
                        if isvalid(app.Rois(q).h) && strcmpi(app.Rois(q).name, names{pick(j)})
                            T(j).title.FontColor = app.Rois(q).h.Color; break;
                        end
                    end
                else
                    % SV, November 13, 2026: I changed
                    % T(j).title.Text = [upper(want{j}) FCXD_SVv1.ifelse(j > 1, ' (HEAD)', '')];
                    % to this:  (v1.6.4: "(HEAD)" only if the head point is used)
                    T(j).title.Text = [upper(want{j}) FCXD_SVv1.ifelse(j > 1 && L.UseHead, ' (HEAD)', '')];
                    %
                end
                % SV, November 16, 2026: I added  (v1.6.5, port under construction: no number that looks like a port count)
                if pick(j) > 0 && any(strcmpi(names{pick(j)}, L.ZoneOff))
                    T(j).val.Text = dash; T(j).sub.Text = 'under construction'; T(j).sub2.Text = 'needs the nose point';
                    continue;
                end
                %
                if pick(j) > 0 && R.n > 0
                    r = R.roi(pick(j));
                    T(j).val.Text = sprintf('%s  %.0f%%', mm(r.sec), r.pct);
                    T(j).sub.Text = sprintf('%d %s', r.entries, FCXD_SVv1.ifelse(r.entries == 1, 'entry', 'entries'));
                    T(j).sub2.Text = sprintf('%d tone%s%d ITI', r.entriesTone, dot, r.entriesIti);
                else
                    T(j).val.Text = dash; T(j).sub2.Text = '';
                    if pick(j) == 0, T(j).sub.Text = 'no ROI'; else, T(j).sub.Text = ''; end
                end
            end
            % reason / state in the track tile when there are no numbers
            if R.n == 0
                for j = 4:7, T(j).val.Text = dash; T(j).sub.Text = ''; T(j).sub2.Text = ''; end
                if ~app.P.trk.liveOn
                    T(4).sub.Text = 'live tracking off';
                elseif ~L.HasBg
                    % SV, November 13, 2026: I changed
                    % T(4).sub.Text = 'take an Empty box photo'; T(4).sub2.Text = 'to track live';
                    % to this:
                    % (v1.6.3: shorter, the 7-tile Track tile cut it off)
                    T(4).sub.Text = 'Empty box photo'; T(4).sub2.Text = 'needed to track live';
                    %
                else
                    T(4).sub.Text = 'tracks from Launch';
                end
                % SV, November 19, 2026: I changed
                % T(7).sub.Text = 'stayed on platform';
                % to this:  (v1.6.9: Retrieval says there are no real shocks, Sam's wording B)
                app.shockTileText(T(7), [], FcxdLiveTracker.pretendShocks(app.P.exp_ID, app.P.expdesign));
                %
                app.showFreezingNow(false);   % SV, November 17, 2026: I added (v1.6.7, I3)
                return;
            end
            % TRACK: length in cm (Sam: "track should be in cm"), mouse tracked % (was "found" under Speed)
            T(4).val.Text = sprintf('%.0f cm', R.trackCm);
            T(4).sub.Text = sprintf('mouse tracked %.0f%%', R.pctFound);
            if ~L.Calibrated, T(4).sub2.Text = 'not calibrated'; else, T(4).sub2.Text = ''; end   % (18 px/cm is assumed; the Setup screen says so)
            % SPEED: now and the average (moved here from Track)
            T(5).val.Text = sprintf('%.1f cm/s', R.speedNow);
            T(5).sub.Text = sprintf('avg %.1f cm/s', R.speedAvg);
            T(5).sub2.Text = '';
            % FREEZING: as before; where it happened lists only the places with freezing
            % SV, November 16, 2026: I changed
            % T(6).val.Text = sprintf('%.0f%%', R.frzPct);
            % to this:  (v1.6.6, Sam 2026-11-16: "also the freezing counter can have a live time count same as the ROIs platform and reward")
            T(6).val.Text = sprintf('%s  %.0f%%', mm(R.frzSec), R.frzPct);
            %
            % SV, November 17, 2026: I changed
            % parts = {};
            % for k = 1:numel(R.roi)
            %     if any(strcmpi(R.roi(k).name, L.ZoneOff)), continue; end   % SV, November 16, 2026: I added (v1.6.5, port under construction)
            %     if round(R.frzWhere(k)) > 0, parts{end + 1} = sprintf('%s %.0f%%', R.roi(k).name, R.frzWhere(k)); end %#ok<AGROW>
            % end
            % if round(R.frzWhere(end)) > 0, parts{end + 1} = sprintf('other %.0f%%', R.frzWhere(end)); end
            % T(6).sub.Text = strjoin(parts, dot);
            % tn = find(~isnan(R.toneFrz), 1, 'last');
            % s2 = '';
            % if ~isempty(tn), s2 = sprintf('tone %d: %.0f%%', tn, R.toneFrz(tn)); end
            % if R.frzNow
            %     s2 = strtrim(sprintf('FREEZING now %s%s%s', R.frzNowWhere, dot, s2));
            %     T(6).sub2.FontColor = C.shock / 255;
            % else
            %     T(6).sub2.FontColor = C.muted / 255;
            % end
            % T(6).sub2.Text = s2;
            % to this:  (v1.6.7, Sam's picks L1 + I3 + "% of that time", see FcxdLiveTracker.readouts frzInRoi / frzTonePct)
            pc = @(v) FCXD_SVv1.ifelse(isfinite(v), sprintf('%.0f%%', v), dash);
            parts = {};
            for j = 1:2
                if pick(j) == 0 || any(strcmpi(names{pick(j)}, L.ZoneOff)), continue; end
                nm = names{pick(j)};
                if strcmpi(nm, 'platform'), nm = 'Plat'; elseif strcmpi(nm, 'reward'), nm = 'Rew'; else, nm = nm(1:min(5, end)); end
                cc = round(255 * T(j).title.FontColor);
                parts{end + 1} = sprintf('<span style="color:#%02x%02x%02x">%s</span> %s', cc, nm, pc(R.frzInRoi(pick(j)))); %#ok<AGROW>
            end
            % (html text outside a span is drawn black, not in FontColor: the whole line in the tile's grey)
            T(6).sub.Text = sprintf('<span style="color:#%02x%02x%02x">%s</span>', C.muted, strjoin(parts, dot));
            T(6).sub2.Text = sprintf('Tone %s%sITI %s', pc(R.frzTonePct), dot, pc(R.frzItiPct));
            T(6).sub2.FontColor = C.muted / 255;
            app.showFreezingNow(R.frzNow);
            %
            % SHOCKS AVOIDED: k of the finished shocks; "?" = tracking lost the mouse during that shock
            S = R.shock;
            if S.done == 0
                T(7).val.Text = dash;
            else
                T(7).val.Text = sprintf('%d/%d', S.avoided, S.done - S.unknown);
            end
            % SV, November 19, 2026: I changed
            % T(7).sub.Text = 'stayed on platform';
            % % SV, November 13, 2026: I changed
            % % if S.unknown > 0, T(7).sub2.Text = sprintf('%d ? (mouse lost)', S.unknown); else, T(7).sub2.Text = ''; end
            % % to this:
            % % (v1.6.4, Sam: a mouse that jumped at the shock so hard tracking lost it must count as not
            % % avoided. "lost" = counted shocked; "?" = no tracking at all around that shock)
            % T(7).sub2.Text = FcxdLiveTracker.shockNote(S);
            % %
            % to this:  (v1.6.9: Retrieval's wording, see shockTileText)
            app.shockTileText(T(7), S, app.LiveShockPretend);
            %
        end
        %

        % SV, November 19, 2026: I added
        function shockTileText(~, t, S, pretend)
            % (v1.6.9) the SHOCKS AVOIDED tile's two lines. Training: "stayed on platform" + the lost / ? note.
            % Retrieval (no real shocks, Sam's wording B): "no real shocks" + "last 2 s of tone" (or the note), and a
            % tooltip saying so
            if isempty(S), S = struct('done', 0, 'avoided', 0, 'unknown', 0, 'shocked', 0, 'lost', 0); end
            if pretend
                t.sub.Text = 'no real shocks';
                tip = 'No real shocks in Retrieval. Counted in the last 2 s of each tone.';
            else
                t.sub.Text = 'stayed on platform';
                tip = '';
            end
            t.sub2.Text = FcxdLiveTracker.shockNote(S, pretend);
            hs = {t.title, t.val, t.sub, t.sub2};
            for q = 1:numel(hs)
                try hs{q}.Tooltip = tip; catch, end
            end
        end
        %

        % SV, November 17, 2026: I added
        function showFreezingNow(app, on)
            % (v1.6.7, Sam's pick I3) the Freezing tile's title: grey, or white on red while the mouse freezes (the
            % TONE / SHOCK pills in the top bar light up the same way). The video's bottom bar does the same
            if ~isfield(app.U, 'tiles') || numel(app.U.tiles) < 6 || ~isvalid(app.U.tiles(6).title), return; end
            C = fcxd_palette(); h = app.U.tiles(6).title;
            if on
                h.BackgroundColor = C.shock / 255; h.FontColor = [1 1 1];
            else
                h.BackgroundColor = C.panel / 255; h.FontColor = C.muted / 255;
            end
        end
        %

        % ---------------------------------------------------------- session start / end
        function startLiveSession(app, P)
            L = app.Live;
            app.LiveRec = false; app.LiveTones = zeros(0, 2);
            app.LiveShocks = zeros(0, 2);      % SV, November 13, 2026: I added (v1.6.2)
            app.MaskChanges = zeros(1, 0);     % SV, November 13, 2026: I added (v1.6.5)
            % SV, November 19, 2026: I added  (v1.6.9: Retrieval without real shocks counts the last 2 s of each tone)
            app.LiveShockPretend = false;
            try app.LiveShockPretend = FcxdLiveTracker.pretendShocks(P.exp_ID, P.expdesign); catch, end
            %
            if isempty(L) || ~isvalid(L), return; end
            L.reset();
            % SV, November 13, 2026: I changed
            % if P.run_PG && app.P.trk.liveOn && L.HasBg
            % to this:  (v1.6.5: only with today's Day's empty box photo, Sam: one photo per experimental day)
            if P.run_PG && app.P.trk.liveOn && L.HasBg && app.dayPhoto()
            %
                names = {}; polys = {};
                for k = 1:numel(app.Rois)
                    h = app.Rois(k).h;
                    if ~isvalid(h), continue; end
                    [~, v] = FCXD_SVv1.roiRead(app.Rois(k).shape, h);
                    names{end + 1} = app.Rois(k).name; polys{end + 1} = v; %#ok<AGROW>
                end
                L.setRois(names, polys);
                L.PlannedSec = max(60, 60 * app.estimateMinutes());
                L.Fps = 49.972;
                app.LiveRec = true;
                app.logMsg(sprintf('Live tracking on (background %s, %.1f px/cm in the .mp4%s).', ...
                    app.P.trk.bgTime, app.P.trk.pxPerCmCam * 640 / 1024, FCXD_SVv1.ifelse(L.Calibrated, '', ', not calibrated')));
            end
            app.updateLegend();
            app.updateTiles(true);
        end

        function finishLiveSession(app, R, P, ebDir)
            % save the live track (quicktrack\ subfolder, so the analysis importer never takes it for the
            % final tracking), the exclusion mask, and session_info.live_tracking
            L = app.Live;
            was = app.LiveRec; app.LiveRec = false;
            app.updateTiles(true);
            if ~was || isempty(L) || ~isvalid(L) || L.N == 0 || isempty(R.matPath) || ~isfile(R.matPath), return; end
            try
                d = fileparts(R.matPath);
                [~, an] = fileparts(R.aviPath);
                % SV, November 20, 2026: I changed
                % qd = fullfile(d, 'quicktrack'); if ~isfolder(qd), mkdir(qd); end
                % to this:  (v1.7.1, Sam: "can the quicktrack folder be called QuickTrack to stay consistent?" Windows
                % paths ignore case, so a session's old lowercase folder is still found)
                qd = fullfile(d, FCXD_SVv1.QtDir); if ~isfolder(qd), mkdir(qd); end
                %
                res = sscanf(lower(app.P.resolution), '%dx%d');
                % SV, November 19, 2026: I changed
                % switch lower(app.P.infoBarStyle)
                %     case 'classic', barH = 110;
                %     case 'none',    barH = 0;
                %     otherwise,      barH = 76;
                % end
                % to this:  (v1.6.9: the sleek top bar is 88 px, fcxd_bar_layout videoTopH)
                barH = FCXD_SVv1.topBarH(app.P.infoBarStyle);
                %
                Q = L.trackTable(barH, res(:)');
                % SV, November 13, 2026: I changed
                % Q.readouts = L.readouts(app.LiveTones);
                % to this:
                Q.readouts = L.readouts(app.LiveTones, app.LiveShocks);    % (v1.6.2: + shocks avoided)
                %
                Q.videoFile = R.aviPath; Q.framesRecorded = R.framesLogged;
                QT = Q; %#ok<NASGU>
                matName = [an '_live_quicktrack.mat'];
                save(fullfile(qd, matName), 'QT');
                % per-frame csv (DLC layout, MidBack) over every recorded frame; frames not tracked live
                % (thinned out) are empty (likelihood 0)
                nF = max(R.framesLogged, max(Q.frame));
                XY = NaN(2, nF); OK = false(1, nF);
                okf = Q.frame >= 1 & Q.frame <= nF;
                XY(:, Q.frame(okf)) = Q.MidBack(:, okf); OK(Q.frame(okf)) = Q.ok(okf);
                F = fcxd_quick_track('', 'Stage', 'functions');
                csvName = [an '_live_QuickTrack.csv'];
                F.writeDlcCsv(fullfile(qd, csvName), [1 nF], {'Mid_Back'}, {XY}, {OK});
                exName = '';
                if ~isempty(L.Exclude)
                    exName = [P.exp_ID '_exclude_mask.png'];
                    imwrite(uint8(255 * ~L.Exclude), fullfile(ebDir, exName));      % white = tracked
                end
                % SV, November 13, 2026: I added
                % (v1.6.4, Sam: "in the quicktrack folder, you should save a .png of the tracklength and
                % freezing of the mouse overlayed on the image of the empty cage, similar to the freezing
                % maps that were made in PVFP experiment, but in the style of this experiment")
                mapName = [an '_track_freezing_map.png'];
                try
                    % SV, November 18, 2026: I changed
                    % app.saveTrackMap(fullfile(qd, mapName), Q.readouts, P.exp_ID);
                    % to this:  (v1.6.8: + the copy without the pill, for the video job's info bars; queueVideoJob)
                    app.saveTrackMap(fullfile(qd, mapName), Q.readouts, P.exp_ID, ...
                        fullfile(app.CtlDir, 'work', 'maps', [an '_map_clean.png']));
                    %
                catch e2
                    app.logMsg(['Track + freezing map NOT saved: ' e2.message]); mapName = '';
                end
                %
                w = whos('-file', R.matPath);
                S = struct('session_info', struct());
                if any(strcmp({w.name}, 'session_info')), S = load(R.matPath, 'session_info'); end
                % SV, November 20, 2026: I changed
                % S.session_info.live_tracking = struct('mat', ['quicktrack\' matName], 'csv', ['quicktrack\' csvName], ...
                %     'exclude_mask', exName, 'pctFound', Q.readouts.pctFound, 'framesTracked', L.N, ...
                %     'framesRecorded', R.framesLogged, 'settings', app.P.trk, 'pxPerCm_mp4', app.P.trk.pxPerCmCam * res(1) / 1024, ...
                %     'calibrated', L.Calibrated, 'background', app.P.trk.bgTime);
                % to this:  (v1.7.1: QuickTrack\)
                S.session_info.live_tracking = struct('mat', [FCXD_SVv1.QtDir '\' matName], 'csv', [FCXD_SVv1.QtDir '\' csvName], ...
                    'exclude_mask', exName, 'pctFound', Q.readouts.pctFound, 'framesTracked', L.N, ...
                    'framesRecorded', R.framesLogged, 'settings', app.P.trk, 'pxPerCm_mp4', app.P.trk.pxPerCmCam * res(1) / 1024, ...
                    'calibrated', L.Calibrated, 'background', app.P.trk.bgTime);
                %
                S.session_info.live_tracking.maskChangedAt = app.MaskChanges;   % SV, November 13, 2026: I added (v1.6.5: s into the session; the saved mask is the last one)
                % SV, November 13, 2026: I added  (v1.6.2: live numbers in cm, like PMA_Analysis's Dist_cm;
                % the field name pctFound stays = "mouse tracked %", so older readers keep working)
                S.session_info.live_tracking.trackCm = Q.readouts.trackCm;
                S.session_info.live_tracking.shocksAvoided = Q.readouts.shock;
                %
                % SV, November 26, 2026: I added  (v1.7.4, Sam's pick A: the tracking check, fcxd_track_check)
                if isfield(Q, 'check'), S.session_info.live_tracking.check = Q.check; end
                %
                % SV, November 19, 2026: I added  (v1.6.9: Retrieval, the count is of the last 2 s of each tone)
                if app.LiveShockPretend
                    S.session_info.live_tracking.shocksAvoidedNote = ['Retrieval: no real shocks. Counted in the last ' ...
                        'us_dur s of each CS+ tone (the shock window of Training).'];
                end
                %
                % SV, November 20, 2026: I changed
                % S.session_info.live_tracking.trackMap = ['quicktrack\' mapName];   % SV, November 13, 2026: I added (v1.6.4)
                % to this:  (v1.7.1: QuickTrack\)
                S.session_info.live_tracking.trackMap = [FCXD_SVv1.QtDir '\' mapName];
                %
                save(R.matPath, '-struct', 'S', '-append');
                % SV, November 13, 2026: I changed
                % app.logMsg(sprintf('Live track saved: %s (%d of %d frames tracked live, mouse found %.0f%%).', ...
                %     csvName, L.N, R.framesLogged, Q.readouts.pctFound));
                % to this:
                % (v1.6.2, Sam: "found" -> "mouse tracked", everywhere; track length in cm)
                app.logMsg(sprintf('Live track saved: %s (%d of %d frames tracked live, mouse tracked %.0f%%, track %.0f cm).', ...
                    csvName, L.N, R.framesLogged, Q.readouts.pctFound, Q.readouts.trackCm));
                %
                % SV, November 26, 2026: I added  (v1.7.4, Sam's pick A: the tracking check, one line)
                if isfield(Q, 'check') && isfield(Q.check, 'text'), app.logMsg([P.exp_ID ': ' Q.check.text '.']); end
                %
            catch e
                app.logMsg(['Live track NOT saved: ' e.message]);
            end
            app.updateLegend();
        end

        % SV, November 13, 2026: I added
        function saveTrackMap(app, path, Rd, id, cleanPath)
            % (v1.6.4) the session's track + freezing on the empty-box photo, PVFP freezing-map style
            % (picture at 40% over white, MidBack coloured blue -> red from start to end, black squares =
            % freezing) in this app's look: ROI outlines in their colours with small labels, a dark pill
            % with the ID and the session's numbers on top, the legend at the bottom. Camera px (1024 x 768).
            % SV, November 18, 2026: I added
            % (v1.6.8) cleanPath (optional): the same map without the ID + numbers pill, for the video job, which
            % puts the finished video's top and bottom info bars on it (Sam's picks A, "when the video is made")
            if nargin < 5, cleanPath = ''; end
            %
            % SV, November 20, 2026: I changed
            % L = app.Live; C = fcxd_palette();
            % ph = [];
            % if ~isempty(app.TrkPhoto), ph = app.TrkPhoto.img; end
            % if isempty(ph) && ~isempty(app.H.cam.LastImg), ph = app.H.cam.LastImg; end
            % if isempty(ph), ph = uint8(128 * ones(L.CamSize(2), L.CamSize(1))); end
            % ph = ph(:, :, 1);
            % if ~isequal(size(ph), [L.CamSize(2) L.CamSize(1)]), ph = imresize(ph, [L.CamSize(2) L.CamSize(1)]); end
            % dots = L.ShowDots; L.ShowDots = false;
            % rgb = L.decorate(repmat(ph, 1, 1, 3), true, false);
            % L.ShowDots = dots;
            % % SV, November 18, 2026: I changed
            % % for k = 1:numel(app.Rois)
            % %     h = app.Rois(k).h;
            % %     if ~isvalid(h), continue; end
            % %     [~, v] = FCXD_SVv1.roiRead(app.Rois(k).shape, h);
            % %     col = round(255 * h.Color);
            % %     rgb = FcxdLiveTracker.polyline(rgb, v([1:end 1], :), col, 2, Inf);
            % %     try
            % %         [lr, la] = fcxd_overlay_pill(struct('text', upper(app.Rois(k).name), 'color', col, 'size', 9), 20);
            % %         rgb = FcxdCamera.blendLabel(rgb, struct('rgb', lr, 'a', la), ...
            % %             max(1, round(min(v(:, 1)))), max(1, round(min(v(:, 2))) - size(lr, 1) - 3));
            % %     catch
            % %     end
            % % end
            % % to this:
            % % (v1.6.8, Sam: "i want the ROI markers above the tracklength so i can see them properly". On his
            % % Fib.PMA_03_TrainD4 map the 2-px platform outline was lost in a dense track of the same blue. Now
            % % 3 px (below), all outlines first, then all labels, so nothing covers a label. A label with no
            % % room above its ROI (the REWARD label was cut off at the top) goes just inside it)
            % % SV, November 18, 2026: I changed
            % % dk = fcxd_palette().dark;
            % % vv = cell(1, numel(app.Rois));
            % % for k = 1:numel(app.Rois)
            % %     h = app.Rois(k).h;
            % %     if ~isvalid(h), continue; end
            % %     [~, v] = FCXD_SVv1.roiRead(app.Rois(k).shape, h);
            % %     vv{k} = v;
            % %     pts = v([1:end 1], :);
            % %     rgb = FcxdLiveTracker.polyline(rgb, pts - 3, dk, 7, Inf);                 % the dark edge
            % %     rgb = FcxdLiveTracker.polyline(rgb, pts - 1, round(255 * h.Color), 3, Inf);   % the outline
            % % end
            % % to this:  (Sam: "i dont like the black border surrounding the ROI"; then "no i think 3 px": 3 px, no
            % % edge. Mock-up v168_roi_edge_options.png)
            % vv = cell(1, numel(app.Rois));
            % for k = 1:numel(app.Rois)
            %     h = app.Rois(k).h;
            %     if ~isvalid(h), continue; end
            %     [~, v] = FCXD_SVv1.roiRead(app.Rois(k).shape, h);
            %     vv{k} = v;
            %     rgb = FcxdLiveTracker.polyline(rgb, v([1:end 1], :) - 1, round(255 * h.Color), 3, Inf);
            % end
            % %
            % for k = 1:numel(app.Rois)
            %     if isempty(vv{k}), continue; end
            %     v = vv{k}; col = round(255 * app.Rois(k).h.Color);
            %     try
            %         [lr, la] = fcxd_overlay_pill(struct('text', upper(app.Rois(k).name), 'color', col, 'size', 9), 20);
            %         lx = max(1, round(min(v(:, 1)))); ly = round(min(v(:, 2))) - size(lr, 1) - 5;
            %         if ly < 2, lx = lx + 6; ly = max(1, round(min(v(:, 2)))) + 6; end
            %         lx = min(lx, size(rgb, 2) - size(lr, 2));
            %         rgb = FcxdCamera.blendLabel(rgb, struct('rgb', lr, 'a', la), max(1, lx), ly);
            %     catch
            %     end
            % end
            % %
            % dot = [' ' char(183) ' '];
            % parts = {id, sprintf('track %.0f cm', Rd.trackCm), sprintf('freezing %.0f%%', Rd.frzPct)};
            % % SV, November 16, 2026: I changed
            % % for k = 1:numel(Rd.roi), parts{end + 1} = sprintf('%s %.0f%%', Rd.roi(k).name, Rd.roi(k).pct); end %#ok<AGROW>
            % % to this:  (v1.6.5, port under construction)
            % for k = 1:numel(Rd.roi)
            %     if ~FCXD_SVv1.PortNumbers && strcmpi(Rd.roi(k).name, 'port')
            %         parts{end + 1} = 'port: under construction'; %#ok<AGROW>
            %     else
            %         parts{end + 1} = sprintf('%s %.0f%%', Rd.roi(k).name, Rd.roi(k).pct); %#ok<AGROW>
            %     end
            % end
            % %
            % % SV, November 19, 2026: I changed
            % % if Rd.shock.done > 0, parts{end + 1} = sprintf('shocks avoided %d/%d', Rd.shock.avoided, Rd.shock.done - Rd.shock.unknown); end
            % % to this:  (v1.6.9: Retrieval says the shocks weren't real)
            % if Rd.shock.done > 0
            %     sx = ''; if app.LiveShockPretend, sx = ' (no real shocks)'; end
            %     parts{end + 1} = sprintf('shocks avoided %d/%d%s', Rd.shock.avoided, Rd.shock.done - Rd.shock.unknown, sx);
            % end
            % %
            % % SV, November 18, 2026: I changed
            % % [hr, ha] = fcxd_overlay_pill(struct('text', strjoin(parts, dot), 'color', C.text, 'size', 10), 26);
            % % rgb = FcxdCamera.blendLabel(rgb, struct('rgb', hr, 'a', ha), 13, 13);
            % % it = struct('text', {'FREEZING', 'START', 'END'}, 'color', {C.muted, C.muted, C.muted}, ...
            % %     'swatch', {'square', '', 'jet'}, 'swatchColor', {[0 0 0], [], []}, 'size', {9, 9, 9});
            % % [gr, ga] = fcxd_overlay_pill(it, 24);
            % % rgb = FcxdCamera.blendLabel(rgb, struct('rgb', gr, 'a', ga), 13, size(rgb, 1) - 12 - size(gr, 1));
            % % imwrite(rgb, path);
            % % to this:  (v1.6.8: the legend first, then the copy without the pill for the video job, then the pill)
            % it = struct('text', {'FREEZING', 'START', 'END'}, 'color', {C.muted, C.muted, C.muted}, ...
            %     'swatch', {'square', '', 'jet'}, 'swatchColor', {[0 0 0], [], []}, 'size', {9, 9, 9});
            % [gr, ga] = fcxd_overlay_pill(it, 24);
            % rgb = FcxdCamera.blendLabel(rgb, struct('rgb', gr, 'a', ga), 13, size(rgb, 1) - 12 - size(gr, 1));
            % if ~isempty(cleanPath)
            %     try
            %         if ~isfolder(fileparts(cleanPath)), mkdir(fileparts(cleanPath)); end
            %         imwrite(rgb, cleanPath);
            %     catch
            %     end
            % end
            % [hr, ha] = fcxd_overlay_pill(struct('text', strjoin(parts, dot), 'color', C.text, 'size', 10), 26);
            % rgb = FcxdCamera.blendLabel(rgb, struct('rgb', hr, 'a', ha), 13, 13);
            % imwrite(rgb, path);
            % %
            % to this:  (v1.7.1: the drawing moved unchanged to fcxd_track_map.m, so the re-track worker draws the same map;
            % here only the inputs: the photo, the ROIs as drawn (outline + colour), Retrieval's no-real-shocks note)
            L = app.Live;
            ph = [];
            if ~isempty(app.TrkPhoto), ph = app.TrkPhoto.img; end
            if isempty(ph) && ~isempty(app.H.cam.LastImg), ph = app.H.cam.LastImg; end
            rois = struct('name', {}, 'v', {}, 'col', {});
            for k = 1:numel(app.Rois)
                h = app.Rois(k).h;
                if ~isvalid(h), continue; end
                [~, v] = FCXD_SVv1.roiRead(app.Rois(k).shape, h);
                rois(end + 1) = struct('name', app.Rois(k).name, 'v', v, 'col', round(255 * h.Color)); %#ok<AGROW>
            end
            fcxd_track_map(path, L, ph, rois, Rd, id, app.LiveShockPretend, cleanPath);
            %
        end
        %

        % SV, November 13, 2026: I added
        % ======================================================= finishing the session (v1.6.4, Sam's pick C)
        % Sam, after Fib.PMA_02 sat 2 min with no message after the camera stopped: "that was scary. can we
        % have a loading screen asking the user to wait with a loading bar so that we know whats going on
        % when that happens?" Spec: design\session_finishing_wait_screen_pick_C (Sam 2026-11-13).md
        function stop = finishProgress(app, w, a, s, to)
            % FcxdCamera.stopRecording calls this at once and every 0.1 s while the last frames are written;
            % true = "Save now without them"
            stop = false;
            try
                if isempty(app.Fin.ui) || ~isvalid(app.Fin.ui.panel) || ~strcmp(app.Fin.ui.panel.Visible, 'on')
                    app.finishShow();
                    app.Fin.lastW = w; app.Fin.lastT = tic;
                end
                F = app.Fin.ui;
                if w >= a
                    app.finishStep(2, sprintf('All %s frames written', FCXD_SVv1.thousands(a)));
                else
                    app.finishStep(2, sprintf('Writing the last frames: %s / %s', FCXD_SVv1.thousands(w), FCXD_SVv1.thousands(a)));
                end
                app.finishBar(0.05 + 0.75 * min(1, w / max(a, 1)));
                F.timer.Text = sprintf('Waiting %s of up to %s', FCXD_SVv1.mmssTxt(s), FCXD_SVv1.mmssTxt(to));
                if w ~= app.Fin.lastW
                    app.Fin.lastW = w; app.Fin.lastT = tic;
                    if app.Fin.asking, app.finishAsk(false); end
                elseif ~app.Fin.asking && w < a && toc(app.Fin.lastT) > 15
                    F.warn.Text = sprintf('No progress for 15 s. %s frames (%.1f s, end of the session) aren''t written yet.', ...
                        FCXD_SVv1.thousands(a - w), (a - w) / 50);
                    app.finishAsk(true);
                end
                drawnow limitrate;
                stop = app.Fin.saveNow;
            catch
            end
        end

        % SV, November 16, 2026: I changed
        % function finishShow(app)
        %     % the box over the camera view: title, bar, the steps (done / now / next), the stuck question,
        %     % the wait time
        %     C = fcxd_palette(); pn = C.panel / 255; tx = C.text / 255; mu = C.muted / 255;
        %     if isempty(app.Fin.ui) || ~isvalid(app.Fin.ui.panel)
        %         p = uipanel(app.Fig, 'BackgroundColor', pn, 'BorderType', 'line', 'Visible', 'off');   % (no HighlightColor in uifigures, R2020b)
        %         g = uigridlayout(p, [10 1]); g.BackgroundColor = pn; g.Padding = [14 10 14 10]; g.RowSpacing = 3;
        %         g.RowHeight = {22, 10, 18, 18, 18, 18, 18, 0, 0, 16};
        %         F = struct('panel', p, 'grid', g);
        %         F.title = uilabel(g, 'Text', 'Finishing the session. Don''t close the app.', 'FontColor', tx, ...
        %             'FontWeight', 'bold', 'FontSize', 13);
        %         bg = uigridlayout(g, [1 2]); bg.Padding = [0 0 0 0]; bg.ColumnSpacing = 0; bg.BackgroundColor = pn;
        %         F.barFill = uilabel(bg, 'Text', '', 'BackgroundColor', C.pump / 255);
        %         F.barTrack = uilabel(bg, 'Text', '', 'BackgroundColor', C.track / 255);
        %         F.bar = bg;
        %         F.steps = gobjects(1, 5);
        %         for k = 1:5
        %             F.steps(k) = uilabel(g, 'Text', '', 'FontColor', mu, 'FontName', 'Segoe UI Symbol', 'FontSize', 12);
        %         end
        %         F.warn = uilabel(g, 'Text', '', 'FontColor', [0.96 0.66 0.20], 'WordWrap', 'on', 'FontSize', 12);
        %         bb = uigridlayout(g, [1 3]); bb.Padding = [0 0 0 0]; bb.ColumnWidth = {120, 170, '1x'}; bb.BackgroundColor = pn;
        %         F.keep = uibutton(bb, 'Text', 'Keep waiting', 'FontWeight', 'bold', 'ButtonPushedFcn', @(~, ~) app.finishAnswer('keep'));
        %         F.saveBtn = uibutton(bb, 'Text', 'Save now without them', 'ButtonPushedFcn', @(~, ~) app.finishAnswer('save'));
        %         F.buttons = bb;
        %         F.timer = uilabel(g, 'Text', '', 'FontColor', mu, 'FontSize', 11);
        %         F.texts = {'Camera stopped', 'Writing the last frames', 'Saving the session file (.mat)', ...
        %             'Saving tracking + cue frames', 'Starting the video job'};
        %         app.Fin.ui = F;
        %     end
        %     F = app.Fin.ui;
        %     F.texts{1} = ['Camera stopped ' datestr(now, 'HH:MM:SS')];
        %     app.Fin.ui = F;
        %     app.Fin.step = 0; app.Fin.asking = false; app.Fin.saveNow = false;
        %     app.Fin.mode = 'finish'; F.title.Text = 'Finishing the session. Don''t close the app.';   % SV, November 13, 2026: I added (v1.6.5)
        %     F.keep.Text = 'Keep waiting'; F.saveBtn.Text = 'Save now without them';   % SV, November 13, 2026: I added (v1.6.5)
        %     app.finishAsk(false);
        %     F.saveBtn.Enable = 'on';
        %     % over the camera view, centred
        %     try
        %         pp = getpixelposition(app.U.camAx, true);
        %     catch
        %         pp = [app.Fig.Position(3) / 2 - 300, app.Fig.Position(4) / 2 - 200, 600, 400];
        %     end
        %     w = 480; h = 236;
        %     F.panel.Position = [pp(1) + (pp(3) - w) / 2, pp(2) + (pp(4) - h) / 2, w, h];
        %     app.finishStep(2, 'Writing the last frames');
        %     app.finishBar(0.05);
        %     F.timer.Text = '';
        %     F.panel.Visible = 'on';
        %     drawnow limitrate;
        % end
        % to this:
        % (v1.6.6: the session window, Sam's pick B; see winBuild)
        function finishShow(app)
            % the window over the camera view in its 'finish' mode: the ID and the session's timeline on the left,
            % the finishing steps on the right, the bar, the stuck question, the wait time
            if isempty(app.Fin.ui) || ~isvalid(app.Fin.ui.panel), app.winBuild(); end
            F = app.Fin.ui; C = fcxd_palette();
            F.texts = {['Camera stopped ' datestr(now, 'HH:MM:SS')], 'Writing the last frames', ...
                'Saving the session file (.mat)', 'Saving tracking + cue frames', 'Starting the video job'};
            app.Fin.ui = F;
            app.Fin.step = 0; app.Fin.asking = false; app.Fin.saveNow = false;
            app.Fin.mode = 'finish';
            F.title.Text = 'Finishing the session. Don''t close the app.';
            F.title.FontColor = C.text / 255;
            F.warn.Text = ''; F.warn.FontColor = C.tone / 255;
            app.winButtons('Keep waiting', 'Save now without them', '');
            F.saveBtn.Enable = 'on';
            F.timer.Text = '';
            app.winSummaryShow();
            app.Fin.step = 2;
            app.winRows({{'done', F.texts{1}}, {'run', F.texts{2}}, {'wait', F.texts{3}}, {'wait', F.texts{4}}, ...
                {'wait', F.texts{5}}});
            app.winLayout(true, false);
            app.finishBar(0.05);
            F.panel.Visible = 'on';
            drawnow limitrate;
        end
        %

        % SV, November 16, 2026: I changed
        % function finishStep(app, k, txt)
        %     % step k is now going ("●"), the ones before it done ("✓"), the rest next ("○"); no box = nothing
        %     if isempty(app.Fin.ui) || ~isvalid(app.Fin.ui.panel) || ~strcmp(app.Fin.ui.panel.Visible, 'on'), return; end
        %     F = app.Fin.ui; C = fcxd_palette();
        %     if nargin > 2 && ~isempty(txt), F.texts{k} = txt; end
        %     app.Fin.ui = F;
        %     if k > app.Fin.step, app.Fin.step = k; end
        %     for j = 1:5
        %         if j < app.Fin.step || (j == 2 && startsWith(F.texts{2}, 'All '))
        %             F.steps(j).Text = [char(10003) '  ' F.texts{j}]; F.steps(j).FontColor = C.text / 255;
        %         elseif j == app.Fin.step
        %             F.steps(j).Text = [char(9679) '  ' F.texts{j}]; F.steps(j).FontColor = C.text / 255;
        %         else
        %             F.steps(j).Text = [char(9675) '  ' F.texts{j}]; F.steps(j).FontColor = C.muted / 255;
        %         end
        %     end
        %     if app.Fin.step >= 3
        %         app.finishBar(0.85 + 0.05 * (app.Fin.step - 3));
        %         F.timer.Text = '';
        %         if app.Fin.asking, app.finishAsk(false); end
        %     end
        %     drawnow limitrate;
        % end
        % to this:
        % (v1.6.6: the session window, Sam's pick B; see winBuild)
        function finishStep(app, k, txt)
            % step k is now going, the ones before it done, the rest next; no window = nothing
            if isempty(app.Fin.ui) || ~isvalid(app.Fin.ui.panel) || ~strcmp(app.Fin.ui.panel.Visible, 'on'), return; end
            if ~any(strcmp(app.Fin.mode, {'start', 'finish'})), return; end
            F = app.Fin.ui;
            if nargin > 2 && ~isempty(txt), F.texts{k} = txt; end
            app.Fin.ui = F;
            if k > app.Fin.step, app.Fin.step = k; end
            rows = cell(1, 5);
            for j = 1:5
                if j < app.Fin.step || (j == 2 && startsWith(F.texts{2}, 'All '))
                    rows{j} = {'done', F.texts{j}};
                elseif j == app.Fin.step
                    rows{j} = {'run', F.texts{j}};
                else
                    rows{j} = {'wait', F.texts{j}};
                end
            end
            app.winRows(rows);
            if app.Fin.step >= 3 && strcmp(app.Fin.mode, 'finish')
                app.finishBar(0.85 + 0.05 * (app.Fin.step - 3));
                F.timer.Text = '';
                if app.Fin.asking, app.finishAsk(false); end
            end
            drawnow limitrate;
        end
        %

        function finishBar(app, f)
            F = app.Fin.ui; f = max(0.001, min(1, f));
            F.bar.ColumnWidth = {sprintf('%.3fx', f), sprintf('%.3fx', max(1 - f, 0.001))};
        end

        % SV, November 16, 2026: I changed
        % function finishAsk(app, on)
        %     % the stuck question: amber text + Keep waiting / Save now without them
        %     F = app.Fin.ui;
        %     rh = F.grid.RowHeight;
        %     if on, rh{8} = 34; rh{9} = 26; else, rh{8} = 0; rh{9} = 0; end
        %     F.grid.RowHeight = rh;
        %     F.warn.Visible = FCXD_SVv1.ifelse(on, 'on', 'off');
        %     F.buttons.Visible = FCXD_SVv1.ifelse(on, 'on', 'off');
        %     p = F.panel.Position; h = 236 + on * 66;
        %     F.panel.Position = [p(1), p(2) + p(4) - h, p(3), h];
        %     app.Fin.asking = on;
        % end
        % to this:
        % (v1.6.6: the session window, Sam's pick B; see winBuild)
        function finishAsk(app, on)
            % the question under the steps (warn text + the two buttons): the stuck question while the last frames
            % are written (Keep waiting / Save now without them), or Retry / Cancel after a failed start
            app.Fin.asking = on;
            if ~on, app.Fin.ui.warn.Text = ''; end
            app.winLayout(true, on);
        end
        %

        function finishAnswer(app, what)
            % SV, November 16, 2026: I added
            % (v1.6.6, the session window: Start experiment / Cancel in 'ask', Close / Open folder in 'done')
            if strcmp(app.Fin.mode, 'ask')
                app.Fin.answer = what;
                try uiresume(app.Fig); catch, end
                return;
            end
            % SV, November 18, 2026: I added
            % (Sam: a 'cancel' button while the experiment is loading) the start stops after the step that is going
            % (fcxd_run_session checks between steps and while the camera starts); then the window closes and the log
            % says the start was cancelled
            if strcmp(app.Fin.mode, 'start')
                F = app.Fin.ui;
                F.keep.Text = 'Cancelling...'; F.keep.Enable = 'off';
                F.title.Text = 'Cancelling the start: stopping after this step.';
                app.CancelStart = true; app.AbortFlag = true;   % (kept even if pressed before the run starts)
                if app.Running, app.abort(); end
                return;
            end
            %
            if strcmp(app.Fin.mode, 'done')
                if strcmp(what, 'folder')
                    try winopen(app.WinSum.dir); catch e, app.logMsg(['Open folder: ' e.message]); end
                    return;
                end
                % SV, November 19, 2026: I added  (v1.6.9: a stopped run, Keep run / Discard this run)
                if ~isempty(app.StopHold.statusPath)
                    if strcmp(what, 'save')
                        if ~app.discardStopped(), return; end      % Cancel in its question: the window stays
                    else
                        app.keepStopped();
                    end
                end
                %
                app.finishHide(); app.Fin.mode = '';
                return;
            end
            %
            % SV, November 13, 2026: I added  (v1.6.5: the same buttons are Retry / Cancel on a failed start)
            if strcmp(app.Fin.mode, 'startFailed')
                app.finishHide(); app.Fin.mode = '';
                if strcmp(what, 'keep'), app.StartRetry = true; app.launch(); end
                return;
            end
            %
            if strcmp(what, 'save')
                app.Fin.saveNow = true;
                app.Fin.ui.saveBtn.Enable = 'off';
                app.logMsg('Session end: "Save now without them" pressed; the frames not yet written are left out.');
            else
                app.finishAsk(false); app.Fin.lastT = tic;      % asks again after the next 15 s without progress
            end
        end

        % SV, November 19, 2026: I added
        function keepStopped(app)
            % (v1.6.9) Keep run: the stopped run's video job goes on as any other: compresses now (Compress on Run), or
            % keeps waiting for Compress's Run with its usual message (Compress on Hold)
            H = app.StopHold; app.StopHold = struct('statusPath', '', 'sessDir', '', 'id', '');
            try
                fid = fopen(regexprep(H.statusPath, '_status\.json$', '_keep.flag'), 'w'); fclose(fid);
                if app.P.compressNow
                    fid = fopen(FCXD_SVv1.goFile(H.statusPath, 'compress'), 'w'); fclose(fid);
                end
                app.logMsg(sprintf('Stopped run %s kept.', H.id));
            catch e
                app.logMsg(['Keep run: ' e.message]);
            end
        end

        function ok = discardStopped(app)
            % (v1.6.9, Sam: "an option to discard what was just created ... more than likely that that run will have to
            % be scrapped if i hit stop"; pick "Yes, asks once") asks once, then: the held video job ends ('discarded',
            % <id>_discard.flag) and the session folder (with its raw .avi, still in it) moves to <drive>\Proposed Trash\
            % <date> discarded run <ID>\, with an entry in that Proposed Trash's MANIFEST.md (Sam's rule: never delete,
            % move to Proposed Trash). Nothing goes to Box: the job had not started
            ok = false; H = app.StopHold;
            tr = app.TrashRoot; if isempty(tr), tr = FCXD_SVv1.driveRoot(H.sessDir); end
            if app.Quiet
                sel = 'Discard';                          % (tests: no dialogs)
            else
                sel = uiconfirm(app.Fig, sprintf('Its folder moves to %s. Nothing is deleted.', ...
                    fullfile(tr, 'Proposed Trash')), sprintf('Discard %s?', H.id), ...
                    'Options', {'Discard', 'Cancel'}, 'DefaultOption', 2, 'CancelOption', 2, 'Icon', 'warning');
            end
            if ~strcmp(sel, 'Discard'), return; end
            try
                fid = fopen(regexprep(H.statusPath, '_status\.json$', '_discard.flag'), 'w'); fclose(fid);
                t = tic;                                  % the job ends within a second (it touches no file meanwhile)
                while toc(t) < 5
                    try st = jsondecode(FCXD_SVv1.readJson(H.statusPath)); if strcmp(st.state, 'discarded'), break; end, catch, end
                    pause(0.25);
                end
                dest = FCXD_SVv1.moveToProposedTrash(H.sessDir, sprintf('discarded run %s', H.id), ...
                    'A run ended with Stop and discarded in the app (Discard this run, Sam''s v1.6.9 button).', app.TrashRoot);
                app.StopHold = struct('statusPath', '', 'sessDir', '', 'id', '');
                app.logMsg(sprintf('Stopped run %s discarded: moved to %s', H.id, dest));
                ok = true;
            catch e
                app.logMsg(['Discard this run: not moved: ' e.message]);
                if ~app.Quiet
                    uialert(app.Fig, ['The run was not moved: ' e.message newline 'Its video waits; Keep run or Discard again.'], ...
                        'Discard this run');
                end
            end
        end
        %

        function finishHide(app)
            if ~isempty(app.Fin.ui) && isvalid(app.Fin.ui.panel), app.Fin.ui.panel.Visible = 'off'; end
            app.winKeys(false);   % SV, November 16, 2026: I added (v1.6.6: Enter / Esc belong to the window)
            app.doneClock(false); % SV, December 8, 2026: I added (v1.7.8: the end window's clock stops with it)
        end
        %

        % SV, November 13, 2026: I added
        % ======================================================= starting the session (v1.6.5, Sam's pick A)
        % Sam, on Fib.PMA_04's start: "is there a way to just have an 'experiment loading' screen similar to
        % the one we made a few mins ago, which gives time for the system to fully load so that everything
        % coordinates and starts together seamlessly without glitching and lurching forward?"
        % SV, November 16, 2026: I changed
        % function startStep(app, k, txt)
        %     % fcxd_run_session calls this at each start step; the box (the finishing box's look) shows from
        %     % the first step, over the camera view, and goes when the session clock starts (onStatus)
        %     if ~strcmp(app.Fin.mode, 'start') || isempty(app.Fin.ui) || ~isvalid(app.Fin.ui.panel) || ...
        %             ~strcmp(app.Fin.ui.panel.Visible, 'on')
        %         app.finishShow();
        %         F = app.Fin.ui;
        %         F.title.Text = 'Starting the experiment. Don''t close the app.';
        %         F.texts = {'Tones ready', 'Reward Arduino', 'Camera (video file open)', 'Live tracking ready', 'Starting together'};
        %         F.timer.Text = '';
        %         app.Fin.ui = F; app.Fin.mode = 'start'; app.Fin.step = 0;
        %     end
        %     app.finishStep(k, txt);
        %     app.finishBar(k / 5);
        %     app.Fin.ui.timer.Text = '';
        %     drawnow;
        % end
        % to this:
        % (v1.6.6: the session window, Sam's pick B; see winBuild)
        function startStep(app, k, txt)
            % fcxd_run_session calls this at each start step: the window (mode 'start', loading) shows the step
            % going, the ones before it done; it goes when the session clock starts (onStatus)
            if ~strcmp(app.Fin.mode, 'start') || isempty(app.Fin.ui) || ~isvalid(app.Fin.ui.panel) || ...
                    ~strcmp(app.Fin.ui.panel.Visible, 'on')
                app.winLoading();
            end
            app.finishStep(k, txt);
            app.finishBar(k / 5);
            app.Fin.ui.timer.Text = '';
            drawnow;
        end
        %

        % SV, November 16, 2026: I changed
        % function startFailedBox(app, R)
        %     % the step that failed (red), why, and Retry / Cancel (the finishing box's buttons)
        %     if isempty(app.Fin.ui) || ~isvalid(app.Fin.ui.panel), app.finishShow(); end
        %     F = app.Fin.ui; C = fcxd_palette();
        %     F.title.Text = 'The experiment did not start.';
        %     F.panel.Visible = 'on';
        %     k = max(1, app.Fin.step);
        %     app.finishStep(k);
        %     F.steps(k).Text = [char(10007) '  ' R.startStep]; F.steps(k).FontColor = C.shock / 255;
        %     F.warn.Text = R.errorMessage; F.warn.FontColor = C.shock / 255;
        %     F.keep.Text = 'Retry'; F.saveBtn.Text = 'Cancel'; F.saveBtn.Enable = 'on';
        %     F.timer.Text = '';
        %     app.Fin.mode = 'startFailed';
        %     app.finishAsk(true);
        %     app.Fin.mode = 'startFailed';
        %     app.logMsg(['The experiment did not start: ' R.startStep ': ' R.errorMessage]);
        % end
        % to this:
        % (v1.6.6: the session window, Sam's pick B; see winBuild)
        function startFailedBox(app, R)
            % the step that failed (red), why, and Retry / Cancel
            if isempty(app.Fin.ui) || ~isvalid(app.Fin.ui.panel), app.winBuild(); end
            F = app.Fin.ui; C = fcxd_palette();
            if ~iscell(F.texts) || numel(F.texts) < 5
                F.texts = {'Tones ready', 'Reward Arduino', 'Camera (video file open)', 'Live tracking ready', 'Starting together'};
            end
            F.title.Text = 'The experiment did not start.';
            F.title.FontColor = C.shock / 255;
            k = max(1, min(5, app.Fin.step));
            app.Fin.mode = 'startFailed';
            rows = cell(1, 5);
            for j = 1:5
                if j < k
                    rows{j} = {'done', F.texts{j}};
                elseif j == k
                    rows{j} = {'fail', R.startStep};
                else
                    rows{j} = {'wait', F.texts{j}};
                end
            end
            app.winSummaryShow();
            app.winRows(rows);
            % (v1.6.6, Sam: "more descriptive fail messages so i know exactly whats wrong": why, then what to do)
            % SV, November 18, 2026: I changed
            % F.warn.Text = sprintf('%s\nWhat to do: %s', R.errorMessage, FCXD_SVv1.startHint(R.startStep));
            % to this:  (the port + error: "in use by another program" vs "not plugged in", Sam 2026-11-18)
            F.warn.Text = sprintf('%s\nWhat to do: %s', R.errorMessage, ...
                FCXD_SVv1.startHint(R.startStep, app.P.rewardPort, R.errorMessage));
            %
            F.warn.FontColor = C.shock / 255;
            app.winButtons('Retry', 'Cancel', '');
            F.saveBtn.Enable = 'on';
            F.timer.Text = '';
            F.panel.Visible = 'on';
            app.finishAsk(true);
            app.Fin.mode = 'startFailed';
            app.logMsg(['The experiment did not start: ' R.startStep ': ' R.errorMessage]);
        end
        %

        % SV, November 17, 2026: I added
        % ======================================================= the start-up window (v1.6.7, Sam's pick S1)
        % Sam: "the app takes a while to boot up. can we have another loading screen for that process like we have for
        % start and stop experiment"; picked S1, "but we want to be as internally consistent as possible. look at the other
        % loading windows we've created and build off of those". The session window's look (winBuild / winRows: panel
        % colour, title, big name on the left, step rows with check / dot / circle, the green bar) in a small window of
        % its own, because the app window does not exist yet. Each step's time goes to the log and to
        % <CtlDir>\startup_times.json (the next start shows "Last start"). Spec: design\startup_window_S1 (Sam 2026-11-17).md
        function bootOpen(app, force)
            if app.Quiet && ~force, return; end
            tSet = toc(app.BootT0);                     % reading the settings, before this window opens
            try
                C = fcxd_palette(); pn = C.panel / 255; tx = C.text / 255; mu = C.muted / 255;
                ss = get(0, 'ScreenSize'); w = 700; h = 296;
                f = uifigure('Name', 'FCXD_SVv1 starting', 'Color', pn, 'Resize', 'off', ...
                    'Position', [round((ss(3) - w) / 2), round((ss(4) - h) / 2), w, h]);
                g = uigridlayout(f, [3 1]); g.BackgroundColor = pn; g.Padding = [22 16 22 16]; g.RowSpacing = 10;
                g.RowHeight = {26, '1x', 6};
                B = struct('fig', f);
                % SV, December 7, 2026: I changed
                % uilabel(g, 'Text', 'Starting FCXD_SVv1. Don''t close MATLAB.', 'FontColor', tx, 'FontWeight', 'bold', 'FontSize', 16);
                % to this:  (v1.7.6 Plot only)
                uilabel(g, 'Text', FCXD_SVv1.ifelse(app.PlotOnly, 'Opening FCXD_SVv1 on Plot. Don''t close MATLAB.', ...
                    'Starting FCXD_SVv1. Don''t close MATLAB.'), 'FontColor', tx, 'FontWeight', 'bold', 'FontSize', 16);
                %
                body = uigridlayout(g, [1 3]); body.Padding = [0 0 0 0]; body.ColumnSpacing = 20; body.BackgroundColor = pn;
                body.ColumnWidth = {250, 1, '1x'};
                L = uigridlayout(body, [5 1]); L.Padding = [0 0 0 0]; L.RowSpacing = 4; L.BackgroundColor = pn;
                L.RowHeight = {32, 30, 22, 36, '1x'};
                % SV, November 21, 2026: I changed
                % v = regexp(app.VERSION, '^[\d.]+', 'match', 'once');
                % uilabel(L, 'Text', ['FCXD_SVv1 ' v], 'FontColor', tx, 'FontSize', 21, 'FontWeight', 'bold');
                % to this:  (v1.7.3, Sam's version naming: "FCXD_SVv1.7.3", not "FCXD_SVv1 1.7.3")
                uilabel(L, 'Text', FCXD_SVv1.versionName(), 'FontColor', tx, 'FontSize', 21, 'FontWeight', 'bold');
                %
                uilabel(L, 'Text', sprintf('%s %s Record to %s', getenv('COMPUTERNAME'), char(183), app.P.dataDir), ...
                    'FontColor', mu, 'FontSize', 11, 'WordWrap', 'on', 'VerticalAlignment', 'top');
                B.sum1 = uilabel(L, 'Text', '', 'FontColor', tx, 'FontSize', 13);
                B.sum2 = uilabel(L, 'Text', '', 'FontColor', mu, 'FontSize', 12, 'WordWrap', 'on', 'VerticalAlignment', 'top');
                uilabel(body, 'Text', '', 'BackgroundColor', C.border / 255);
                % SV, December 7, 2026: I changed
                % B.names = {'Settings', 'Building the window', 'Testing the Record-to disk', 'Video jobs and the CPU meter', ...
                %     'Checking this PC', 'Connecting the speaker', 'Connecting the control Arduino'};
                % to this:  (v1.7.6 Plot only: just the Plot window, none of the rig's steps)
                if app.PlotOnly
                    B.names = {'Settings', 'Building the Plot window'};
                else
                    B.names = {'Settings', 'Building the window', 'Testing the Record-to disk', 'Video jobs and the CPU meter', ...
                        'Checking this PC', 'Connecting the speaker', 'Connecting the control Arduino'};
                end
                %
                n = numel(B.names);
                R = uigridlayout(body, [n 3]); R.Padding = [0 0 0 0]; R.RowSpacing = 6; R.ColumnSpacing = 8; R.BackgroundColor = pn;
                R.ColumnWidth = {20, 'fit', '1x'}; R.RowHeight = repmat({20}, 1, n);
                B.icons = gobjects(1, n); B.steps = gobjects(1, n); B.times = gobjects(1, n);
                for k = 1:n
                    B.icons(k) = uilabel(R, 'Text', char(9675), 'FontColor', mu, 'FontName', 'Segoe UI Symbol', 'FontSize', 14, ...
                        'HorizontalAlignment', 'center');
                    B.steps(k) = uilabel(R, 'Text', B.names{k}, 'FontColor', mu, 'FontSize', 13);
                    B.times(k) = uilabel(R, 'Text', '', 'FontColor', mu, 'FontSize', 13);
                end
                bg = uigridlayout(g, [1 2]); bg.Padding = [0 0 0 0]; bg.ColumnSpacing = 0; bg.BackgroundColor = pn;
                bg.ColumnWidth = {'0.01x', '1x'};
                uilabel(bg, 'Text', '', 'BackgroundColor', C.pump / 255);
                uilabel(bg, 'Text', '', 'BackgroundColor', C.track / 255);
                B.bar = bg;
                B.sec = NaN(1, n); B.k = 0; B.tStep = uint64(0);
                % the last start, if this PC has one
                B.sum2.Text = 'First start of this version here';
                try
                    % SV, December 7, 2026: I changed
                    % S = jsondecode(FCXD_SVv1.readJson(fullfile(app.CtlDir, 'startup_times.json')));
                    % to this:  (v1.7.6: a Plot-only start keeps its own times)
                    S = jsondecode(FCXD_SVv1.readJson(app.bootTimesFile()));
                    %
                    [~, i] = max(S.sec);
                    B.sum2.Text = sprintf('Last start: %.0f s (%s took longest)', S.total, lower(S.names{i}));
                catch
                end
                app.Boot = B;
                app.bootStep(1);
                app.Boot.sec(1) = tSet;          % the settings were read before this window opened
                app.bootShow();
            catch e
                app.Boot = struct('fig', []);
                fprintf('[FCXD_SVv1] start-up window: %s\n', e.message);
            end
        end

        % SV, December 7, 2026: I added
        function f = bootTimesFile(app)
            % (v1.7.6) where the start-up times are kept for "Last start": a Plot-only start has its own file
            f = fullfile(app.CtlDir, FCXD_SVv1.ifelse(app.PlotOnly, 'startup_times_plot.json', 'startup_times.json'));
        end
        %

        function bootStep(app, k)
            % step k starts: the one before is done (with its time); k is the one going now
            if ~isfield(app.Boot, 'fig') || isempty(app.Boot.fig) || ~isvalid(app.Boot.fig), return; end
            B = app.Boot;
            if B.k > 0 && isnan(B.sec(B.k)), B.sec(B.k) = toc(B.tStep); end
            B.k = k; B.tStep = tic;
            app.Boot = B;
            app.bootShow();
        end

        function bootShow(app)
            B = app.Boot; C = fcxd_palette();
            try
                for q = 1:numel(B.names)
                    if q < B.k
                        st = 'done';
                    elseif q == B.k
                        st = 'run';
                    else
                        st = 'wait';
                    end
                    switch st
                        case 'done'
                            B.icons(q).Text = char(10003); B.icons(q).FontColor = C.pump / 255;
                            B.steps(q).FontColor = C.text / 255; B.steps(q).FontWeight = 'normal';
                            B.times(q).Text = FCXD_SVv1.bootSec(B.sec(q));
                        case 'run'
                            B.icons(q).Text = char(9679); B.icons(q).FontColor = C.text / 255;
                            B.steps(q).FontColor = C.text / 255; B.steps(q).FontWeight = 'bold';
                            B.times(q).Text = '';
                        otherwise
                            B.icons(q).Text = char(9675); B.icons(q).FontColor = C.muted / 255;
                            B.steps(q).FontColor = C.muted / 255; B.steps(q).FontWeight = 'normal';
                            B.times(q).Text = '';
                    end
                end
                B.sum1.Text = sprintf('%.0f s so far', toc(app.BootT0));
                done = max(0, B.k - 1) / numel(B.names);
                B.bar.ColumnWidth = {sprintf('%.3fx', max(done, 0.01)), sprintf('%.3fx', max(1 - done, 0.01))};
                figure(B.fig);
                drawnow;
            catch
            end
        end

        function bootClose(app, keep)
            % all steps done: log the times, keep them for the next start, close the window (keep: tests take a picture)
            % SV, November 20, 2026: I changed
            % if ~isfield(app.Boot, 'fig') || isempty(app.Boot.fig) || ~isvalid(app.Boot.fig), return; end
            % to this:
            % (v1.7.2: if the start-up window was closed early, the hidden app window must still be shown)
            if ~isfield(app.Boot, 'fig') || isempty(app.Boot.fig) || ~isvalid(app.Boot.fig)
                app.showMainWindow();
                return;
            end
            %
            B = app.Boot;
            if B.k > 0 && isnan(B.sec(B.k)), B.sec(B.k) = toc(B.tStep); end
            B.k = numel(B.names) + 1;
            app.Boot = B;
            total = toc(app.BootT0);
            parts = arrayfun(@(q) sprintf('%s %s', lower(B.names{q}), FCXD_SVv1.bootSec(B.sec(q))), ...
                find(isfinite(B.sec)), 'UniformOutput', false);
            app.logMsg(sprintf('Start-up: %.0f s (%s).', total, strjoin(parts, ', ')));
            try
                S = struct('total', total, 'names', {B.names}, 'sec', B.sec, 'version', app.VERSION, ...
                    'date', datestr(now, 'yyyy-mm-dd HH:MM:SS'));
                % SV, December 7, 2026: I changed
                % fid = fopen(fullfile(app.CtlDir, 'startup_times.json'), 'w');
                % to this:  (v1.7.6: a Plot-only start keeps its own times)
                fid = fopen(app.bootTimesFile(), 'w');
                %
                if fid > 0, fprintf(fid, '%s', jsonencode(S)); fclose(fid); end
            catch
            end
            app.bootShow();
            B.sum1.Text = sprintf('Ready in %.0f s', total);
            % SV, November 18, 2026: I added
            % (the app window was built hidden behind the start-up window, see buildUI: show it now, then close this one)
            app.showMainWindow();
            %
            if nargin < 2 || ~keep
                try delete(B.fig); catch, end
                app.Boot = struct('fig', []);
                try figure(app.Fig); catch, end
            end
        end

        % SV, November 18, 2026: I added
        function showMainWindow(app)
            % the app window, hidden while the start-up window was open (v1.6.8): show it, full screen on a tall screen
            try
                if isempty(app.Fig) || ~isvalid(app.Fig) || strcmp(app.Fig.Visible, 'on'), return; end
                app.Fig.Visible = 'on';
                ss = get(0, 'ScreenSize');
                if ss(4) >= 1000, app.Fig.WindowState = 'maximized'; end
                drawnow;
            catch
            end
            % SV, November 20, 2026: I added
            % (v1.7.2: the pop-ups asked for while it was hidden, in order; one that fails is logged, never stops this)
            q = app.AfterBoot;
            app.AfterBoot = {};
            for k = 1:numel(q)
                try
                    q{k}();
                catch e
                    fprintf('[FCXD_SVv1] a start-up message could not be shown: %s\n', e.message);
                end
            end
            %
        end
        %
        %
        % SV, November 20, 2026: I added
        function tf = figHidden(app)
            % v1.7.2: true while the app window exists but is hidden (start-up). Dialogs on it fail in R2020b then.
            tf = false;
            try
                tf = ~isempty(app.Fig) && isvalid(app.Fig) && strcmp(app.Fig.Visible, 'off');
            catch
            end
        end
        %

        % SV, November 21, 2026: I added
        % ======================================================= Re-track Watch (v1.7.3, Sam's pick A)
        % Sam: "i want to see these videos being tracked at faster speed in the live view tab so i can check that the
        % tracking is working properly for each video ... there needs to be a stop button so i can adjust the tracking
        % settings and run it again"; segments ("adjust the settings for just the segment"); settings for that session
        % only; speed 1x / 2x / as fast as it can. Spec: design\v173 Re-track Watch mode (Sam 2026-11-21).md.
        % The engine is FcxdWatch. Here: the strip under the video (row 3 of the Run tab), and what Watch borrows from
        % the app while it is open (the live tracker, tone / shock windows, ROI outlines, the top-left label), given
        % back when it closes. Tracking setup on the video's frame works on a preview tracker and the segment's
        % settings; the rig's own settings (P.trk, the mask) are put back untouched and are never saved meanwhile.
        function buildWatchStrip(app, gl)
            C = fcxd_palette(); dk = [22 26 33] / 255; tx = C.text / 255; mu = C.muted / 255;
            g = uigridlayout(gl, [4 1]); g.Layout.Row = 3; g.Layout.Column = 1;
            g.RowHeight = {22, 16, 28, 28}; g.RowSpacing = 4; g.Padding = [8 6 8 6]; g.BackgroundColor = dk;
            g.Visible = 'off';
            W = struct('grid', g, 'sig', '');
            ax = uiaxes(g); ax.Layout.Row = 1; ax.Layout.Column = 1;
            ax.Color = [0.24 0.24 0.24]; try ax.BackgroundColor = dk; catch, end
            ax.XColor = 'none'; ax.YColor = 'none'; ax.XTick = []; ax.YTick = []; ax.Box = 'off';
            try ax.Toolbar.Visible = 'off'; catch, end
            try disableDefaultInteractivity(ax); catch, end
            ax.XLim = [0.5 1.5]; ax.YLim = [0 1];
            ax.ButtonDownFcn = @(s, e) app.watchClick(s, e);
            hold(ax, 'on');
            W.ax = ax; W.segP = gobjects(0); W.dim = gobjects(0); W.head = gobjects(0);
            r2 = uigridlayout(g, [1 2]); r2.Layout.Row = 2; r2.Padding = [0 0 0 0]; r2.BackgroundColor = dk;
            r2.ColumnWidth = {'1x', 'fit'}; r2.ColumnSpacing = 10;
            W.legend = uilabel(r2, 'Text', '', 'FontColor', mu, 'FontSize', 11);
            W.time = uilabel(r2, 'Text', '', 'FontColor', tx, 'FontSize', 11, 'FontWeight', 'bold', 'HorizontalAlignment', 'right');
            r3 = uigridlayout(g, [1 9]); r3.Layout.Row = 3; r3.Padding = [0 0 0 0]; r3.BackgroundColor = dk;
            r3.ColumnWidth = {72, 60, 'fit', 40, 40, 44, '1x', 92, 72}; r3.ColumnSpacing = 6;
            W.stop = uibutton(r3, 'Text', [char(9632) ' Stop'], 'FontWeight', 'bold', 'FontColor', [1 1 1], ...
                'BackgroundColor', [0.78 0.20 0.20], 'ButtonPushedFcn', @(~, ~) app.watchCall('stop'));
            W.play = uibutton(r3, 'Text', 'Play', 'ButtonPushedFcn', @(~, ~) app.watchCall('play'));
            uilabel(r3, 'Text', 'Speed', 'FontColor', mu);
            W.sp = [uibutton(r3, 'Text', '1x', 'ButtonPushedFcn', @(~, ~) app.watchCall('speed', 1)), ...
                    uibutton(r3, 'Text', '2x', 'ButtonPushedFcn', @(~, ~) app.watchCall('speed', 2)), ...
                    uibutton(r3, 'Text', 'Max', 'ButtonPushedFcn', @(~, ~) app.watchCall('speed', 3))];
            uilabel(r3, 'Text', '');
            W.save = uibutton(r3, 'Text', 'Save track', 'FontWeight', 'bold', 'FontColor', [1 1 1], ...
                'BackgroundColor', [0.16 0.59 0.27], 'ButtonPushedFcn', @(~, ~) app.watchSave(), 'Tooltip', ...
                ['Save this track as the session''s QuickTrack (the old files go to QuickTrack\outdated\, nothing is ' ...
                'deleted), then the session''s video job runs again (Upload again)']);
            W.discard = uibutton(r3, 'Text', 'Discard', 'ButtonPushedFcn', @(~, ~) app.watchClose(true), 'Tooltip', ...
                'Close Watch. Nothing is saved unless you pressed Save track');
            r4 = uigridlayout(g, [1 4]); r4.Layout.Row = 4; r4.Padding = [0 0 0 0]; r4.BackgroundColor = dk;
            r4.ColumnWidth = {150, 180, '1x', 'fit'}; r4.ColumnSpacing = 6;
            W.from = uibutton(r4, 'Text', ['Settings from here' char(8230)], 'FontWeight', 'bold', ...
                'ButtonPushedFcn', @(~, ~) app.watchSettingsFrom(), 'Tooltip', ...
                ['Stop, step back to where the tracking went wrong (click the timeline), then change the settings ' ...
                'here: from this frame on the video is tracked again with them (this session only)']);
            W.back = uibutton(r4, 'Text', 'Back to session''s settings', 'ButtonPushedFcn', @(~, ~) app.watchCall('back'), ...
                'Tooltip', 'From the frame on screen on, the settings the session was recorded with again');
            uilabel(r4, 'Text', '');
            W.status = uilabel(r4, 'Text', '', 'FontColor', mu, 'HorizontalAlignment', 'right');
            app.U.watch = W;
        end

        function d = watchingDir(app)
            d = '';
            if app.watchOn(), d = app.Watch.SessDir; end
        end

        function tf = watchOn(app)
            tf = ~isempty(app.Watch) && isvalid(app.Watch);
        end

        function watchStart(app, sessDir, auto)
            % open Watch on one recorded session (from the Re-track panel)
            % SV, December 2, 2026: I added
            % (v1.7.5) auto = the queue opened it, so it saves itself at the end and the next session follows.
            if nargin < 3, auto = false; end
            app.WatchAuto = logical(auto);
            %
            if app.Running, app.say('Not while a session records.', 'Watch'); return; end
            if app.watchOn()
                if strcmpi(app.Watch.SessDir, sessDir), app.U.midTabs.SelectedTab = app.U.liveTab; return; end
                if ~app.watchClose(true), return; end
            end
            if app.setupVisible(), app.showTrackingSetup(false); end
            try
                W = FcxdWatch(app, sessDir);
            catch e
                app.say(['Watch: ' e.message], 'Watch'); return;
            end
            cam = app.H.cam;
            app.WatchSave = struct('live', app.Live, 'tones', app.LiveTones, 'shocks', app.LiveShocks, ...
                'badge', cam.Badge, 'legend', cam.Legend, 'fast', ~cam.FastHold, 'lanes', app.LiveBar.Lanes);
            try if cam.IdleLive, cam.stopIdle(); end, catch, end
            app.Live = W.L; app.LiveTones = W.C.tones; app.LiveShocks = W.C.shocks;
            W.OnChange = @(w) app.watchUi(w);
            W.OnEnd = @(w) app.watchEnded(w);
            app.Watch = W;
            app.U.midTabs.SelectedTab = app.U.liveTab; app.onMidTab();
            app.liveFast(true);
            % the session's own ROIs as outlines (not the ones drawn on the rig now)
            R = W.C.rois; cols = zeros(numel(R.names), 3);
            for k = 1:numel(R.names), cols(k, :) = app.roiColor(R.names{k}, k); end
            try cam.setOverlay(R.camera, cols, [W.C.camWH(2) W.C.camWH(1)], R.names); catch, end
            rh = app.U.liveGrid.RowHeight; rh{3} = 112; app.U.liveGrid.RowHeight = rh;
            app.U.watch.grid.Visible = 'on'; app.U.watch.sig = '';
            try
                app.LiveBar.Lanes = true; app.sizeLiveBar();
                nT = size(W.C.tones, 1);
                app.LiveBar.reset(W.sec(W.nFrames()), {}, nT, nT, size(W.C.shocks, 1));
            catch
            end
            app.logMsg(sprintf('Watch: %s (%s, %d frames, %s)', W.C.Rf.id, W.C.source, W.nFrames(), W.C.setFrom));
            fr = W.C.read(1, 1); W.show(fr(:, :, 1, 1), 1); W.Cur = 0;
            app.watchUi(W);
            W.play();
        end

        function watchCall(app, what, v)
            % the strip's buttons
            if ~app.watchOn(), return; end
            W = app.Watch;
            switch what
                case 'stop',  W.stop();
                case 'play',  W.play();
                case 'speed', W.setSpeed(v);
                case 'back'
                    f = max(1, W.Cur);
                    W.settingsFrom(f, []);
                    app.logMsg(sprintf('Watch: the session''s settings again from %s.', FcxdWatch.mmss(W.sec(f))));
            end
        end

        function watchClick(app, ax, ~)
            % a click on the timeline: that frame (back = re-tracked from the last checkpoint; on = tracked to it)
            if ~app.watchOn(), return; end
            x = ax.CurrentPoint(1, 1);
            app.Watch.seek(round(x));
        end

        function watchUi(app, W)
            % the strip: segments, the tracked part, the playhead, times, buttons
            if ~isfield(app.U, 'watch') || ~isvalid(app.U.watch.grid) || isempty(W) || ~isvalid(W), return; end
            st = app.U.watch; ax = st.ax; n = W.nFrames();
            S = W.segTable(); sig = mat2str(S);
            segCol = [0.47 0.47 0.47; 0.90 0.55 0.16; 0.67 0.47 0.90; 0.24 0.71 0.67; 0.90 0.40 0.45];
            colOf = @(i) segCol(1 + mod(i - 1, size(segCol, 1)), :);
            if ~strcmp(st.sig, sig) || isempty(st.head) || ~isvalid(st.head)
                % made again in drawing order (segments, the not-tracked shade, the playhead): uistack is not allowed
                % in app windows in R2020b
                delete(st.segP(isvalid(st.segP))); delete(st.dim(isvalid(st.dim))); delete(st.head(isvalid(st.head)));
                ax.XLim = [0.5 n + 0.5];
                pp = gobjects(0);
                for r = 1:size(S, 1)
                    pp(end + 1) = patch(ax, [S(r, 1) - 0.5, S(r, 2) + 0.5, S(r, 2) + 0.5, S(r, 1) - 0.5], [0 0 1 1], ...
                        colOf(S(r, 3)), 'EdgeColor', 'none', 'HitTest', 'off'); %#ok<AGROW>
                end
                st.segP = pp;
                st.dim = patch(ax, [n n n n] + 0.5, [0 0 1 1], [0 0 0], 'FaceAlpha', 0.6, 'EdgeColor', 'none', 'HitTest', 'off');
                st.head = plot(ax, [1 1], [-0.1 1.1], '-', 'Color', [1 1 1], 'LineWidth', 2, 'HitTest', 'off');
                st.sig = sig;
                % the legend: which settings each colour is
                parts = {};
                for i = unique(S(:, 3))'
                    rows = S(S(:, 3) == i, :);
                    if i == 1
                        nm = 'grey = the session''s settings';
                    else
                        cn = {'', 'orange', 'purple', 'teal', 'pink'}; cn = cn{1 + mod(i - 1, 5)};
                        w = arrayfun(@(a, b) sprintf('%s-%s', FcxdWatch.mmss(W.sec(a)), FcxdWatch.mmss(W.sec(b))), ...
                            rows(:, 1), rows(:, 2), 'UniformOutput', false);
                        nm = sprintf('%s = your settings %d (%s)', cn, i - 1, strjoin(w, ', '));
                    end
                    parts{end + 1} = nm; %#ok<AGROW>
                end
                st.legend.Text = strjoin(parts, [' ' char(183) ' ']);
                app.U.watch = st;
            end
            st.dim.XData = [W.Next - 0.5, n + 0.5, n + 0.5, W.Next - 0.5];
            st.head.XData = max(1, W.Cur) * [1 1];
            sp = '';
            if W.Playing && W.Speed == 3 && isfinite(W.SpeedX), sp = sprintf('   %.1fx live', W.SpeedX); end
            st.time.Text = sprintf('%s / %s   tracked to %s%s', FcxdWatch.mmss(W.sec(max(1, W.Cur))), ...
                FcxdWatch.mmss(W.sec(n)), FcxdWatch.mmss(W.sec(max(1, W.Next - 1))), sp);
            busy = W.Playing || ~isnan(W.SeekTo);
            st.stop.Enable = FCXD_SVv1.ifelse(busy, 'on', 'off');
            st.play.Enable = FCXD_SVv1.ifelse(~busy && W.Next <= n, 'on', 'off');
            for k = 1:3
                st.sp(k).BackgroundColor = FCXD_SVv1.ifelse(k == W.Speed, [0.80 0.89 1.00], [0.96 0.96 0.96]);
                st.sp(k).FontWeight = FCXD_SVv1.ifelse(k == W.Speed, 'bold', 'normal');
            end
            st.save.Enable = FCXD_SVv1.ifelse(~busy && W.Next > n && ~W.Saved, 'on', 'off');
            st.discard.Text = FCXD_SVv1.ifelse(W.Saved || ~W.Dirty, 'Close', 'Discard');
            st.from.Enable = FCXD_SVv1.ifelse(~busy, 'on', 'off'); st.back.Enable = st.from.Enable;
            if W.Saved
                st.status.Text = 'Saved. Close, or Watch another session.';
            elseif ~isnan(W.SeekTo)
                st.status.Text = sprintf('Going to %s%s', FcxdWatch.mmss(W.sec(W.SeekTo)), char(8230));
            elseif W.Playing
                st.status.Text = ['Tracking' char(8230)];
            elseif W.Next > n
                st.status.Text = 'Tracked to the end: Save track, or step back and change settings.';
            else
                st.status.Text = sprintf('Stopped at %s', FcxdWatch.mmss(W.sec(max(1, W.Cur))));
            end
        end

        function watchEnded(app, W)
            % SV, December 2, 2026: I changed
            % app.logMsg(sprintf('Watch: %s tracked to the end (mouse tracked %.0f%%). Save track to keep it.', W.C.Rf.id, ...
            %     100 * nnz(W.L.OK(1:W.L.N)) / max(1, W.L.N)));
            % to this. (v1.7.5) A Watch the queue opened saves itself and closes, so the next session starts and Sam
            % watches a whole list without pressing anything. The old QuickTrack files move to
            % QuickTrack\outdated\before re-track <date>\, exactly as a background re-track leaves them, so nothing is
            % lost if the tracking still looks wrong. A Watch Sam opened himself waits for Save track as before.
            pct = 100 * nnz(W.L.OK(1:W.L.N)) / max(1, W.L.N);
            if app.WatchAuto
                app.logMsg(sprintf('Watch: %s tracked to the end (mouse tracked %.0f%%). Saving.', W.C.Rf.id, pct));
                app.watchSave();
                if W.Saved, app.watchClose(false); end
            else
                app.logMsg(sprintf('Watch: %s tracked to the end (mouse tracked %.0f%%). Save track to keep it.', ...
                    W.C.Rf.id, pct));
            end
            %
        end

        function watchSave(app)
            if ~app.watchOn(), return; end
            W = app.Watch;
            try
                R = W.save();
            catch e
                app.say(['Not saved: ' e.message], 'Save track'); return;
            end
            msg = sprintf('watched: mouse tracked %.0f%%, track %.0f cm, %d segment(s)', R.Q.readouts.pctFound, ...
                R.Q.readouts.trackCm, size(W.Seg, 1));
            app.logMsg(sprintf('Watch: %s saved (%s). The old QuickTrack files are in %s.', W.C.Rf.id, msg, R.outDir));
            try app.Retrack.watchSaved(W.SessDir, msg); catch, end
            app.watchUi(W);
        end

        function ok = watchClose(app, ask)
            % close Watch and give back what it borrowed; ask first if a track would be lost
            ok = true;
            if ~app.watchOn(), return; end
            W = app.Watch;
            W.stop();
            if nargin > 1 && ask && W.Dirty && ~W.Saved && ~app.Quiet
                sel = uiconfirm(app.Fig, sprintf('Close Watch of %s without saving? Its files stay as they were.', W.C.Rf.id), ...
                    'Watch', 'Options', {'Close without saving', 'Keep watching'}, 'DefaultOption', 2, 'CancelOption', 2);
                if ~strcmp(sel, 'Close without saving'), ok = false; return; end
            end
            if app.watchSetupOn(), app.showTrackingSetup(false); end
            S = app.WatchSave; cam = app.H.cam;
            if isfield(S, 'live'), app.Live = S.live; app.LiveTones = S.tones; app.LiveShocks = S.shocks; end
            try cam.Badge = S.badge; cam.Legend = S.legend; catch, end
            try app.LiveBar.allOff(); app.LiveBar.Lanes = S.lanes; catch, end
            rh = app.U.liveGrid.RowHeight; rh{3} = 0; app.U.liveGrid.RowHeight = rh;
            app.U.watch.grid.Visible = 'off';
            % SV, December 2, 2026: I added
            % (v1.7.5) Closing a Watch that Run opened, without saving, means Sam looked at the tracking and stopped
            % it, which is the whole reason he wanted to see it. Its queue row is still 'waiting', so the next tick
            % would open the very same session again and he could never get rid of it. Mark the row stopped instead,
            % which is what happened, and the queue moves on to the next session.
            if app.WatchAuto && ~W.Saved
                try app.Retrack.watchCancelled(W.SessDir); catch, end
            end
            %
            delete(W); app.Watch = [];
            app.WatchSave = struct();
            app.WatchAuto = false;   % SV, December 2, 2026: I added (v1.7.5: never leaks to a Watch Sam opens himself)
            app.liveFast(isfield(S, 'fast') && S.fast);   % the rig's ROI outlines (or the editing view) again
            try app.updateTiles(true); catch, end
        end

        % ------------------------------------------------ Tracking setup on the watched video
        function watchSettingsFrom(app)
            % "Settings from here...": Tracking setup on the frame on screen, with the settings used there
            if ~app.watchOn(), return; end
            W = app.Watch; W.stop();
            f = max(1, W.Cur);
            T = W.settingsAt(f);
            Tf = app.P.trk;
            for fn = fieldnames(T)', Tf.(fn{1}) = T.(fn{1}); end
            pv = W.C.tracker(Tf);                         % a preview tracker: the watched track is never touched
            if isfield(T, 'exclude') && ~isempty(T.exclude), pv.setExclude(T.exclude); end
            app.WatchSave.setup = struct('on', true, 'frame', f, 'trk', app.P.trk, 'trkExclude', app.P.trkExclude, ...
                'brush', app.Brush, 'noSave', app.NoSave, 'T0', T, 'preview', pv);
            app.NoSave = true;
            app.P.trk = Tf;
            if isempty(pv.Exclude), app.P.trkExclude = []; else, app.P.trkExclude = sparse(pv.Exclude); end
            app.Brush.ex = pv.Exclude;
            app.Live = pv;
            app.showTrackingSetup(true);
            % what belongs to the rig, not to one session's segment: the empty-box photo, the calibration, Test 10 s
            % (live camera) and Auto (10 s of live camera) are off here
            try
                S = app.U.setup;
                for nm = {'eb', 'calib', 'test'}, if isfield(S, nm{1}) && isvalid(S.(nm{1})), S.(nm{1}).Enable = 'off'; end, end
                for nm = fieldnames(S.sl)', S.sl.(nm{1}).auto.Enable = 'off'; end
            catch
            end
            try app.U.setup.note.Text = sprintf(['WATCH: settings for %s from %s on (this session only). Change them ' ...
                    'here, then Back: the video is tracked again from this frame.'], W.C.Rf.id, FcxdWatch.mmss(W.sec(f))); catch, end
            try app.U.setupTitle.Text = sprintf('QuickTrack setup: %s at %s (Re-track Watch, this session only)', ...
                    W.C.Rf.id, FcxdWatch.mmss(W.sec(f))); catch, end
        end

        function tf = watchSetupOn(app)
            tf = app.watchOn() && isfield(app.WatchSave, 'setup') && app.WatchSave.setup.on;
        end

        function watchSetupFeed(app)
            % the watched frame into the setup views (instead of the camera)
            W = app.Watch; f = app.WatchSave.setup.frame;
            fr = W.C.read(f, 1);
            app.SetupT = uint64(0);
            app.onCamFrames(fr(:, :, 1, 1), W.sec(f), NaN, false);
        end

        function watchSetupClosed(app)
            % Back from Tracking setup: the settings made there become a segment from the frame on; the rig's own
            % settings are put back as they were
            S = app.WatchSave.setup; W = app.Watch;
            Tn = app.P.trk;
            pv = app.Live;
            ex = []; if ~isempty(pv) && isvalid(pv) && ~isempty(pv.Exclude), ex = pv.Exclude; end
            app.P.trk = S.trk; app.P.trkExclude = S.trkExclude; app.Brush = S.brush; app.NoSave = S.noSave;
            app.Live = W.L;
            app.WatchSave.setup.on = false;
            try app.U.setupTitle.Text = 'QuickTrack setup: on the live picture, with the mouse in the box, before Launch'; catch, end
            T = S.T0; changed = false;
            for fn = {'K', 'MinContrast', 'RelContrast', 'MinArea', 'MaxJump', 'SmoothWin', 'Mode', 'area'}
                if isfield(Tn, fn{1}) && (~isfield(T, fn{1}) || ~isequal(T.(fn{1}), Tn.(fn{1})))
                    T.(fn{1}) = Tn.(fn{1}); changed = true;
                end
            end
            ex0 = W.C.exclude; if isfield(S.T0, 'exclude'), ex0 = S.T0.exclude; end
            if ~isequal(logical(full(ex)), logical(full(ex0))) && ~(isempty(ex) && isempty(ex0)), T.exclude = ex; changed = true; end
            if changed
                W.settingsFrom(S.frame, T);
                app.logMsg(sprintf('Watch: new settings from %s (this session only). Play to track on with them.', ...
                    FcxdWatch.mmss(W.sec(S.frame))));
            end
            W.showCur();
        end
        %

        % SV, November 16, 2026: I added
        % ======================================================= the session window (v1.6.6, Sam's pick B)
        % Sam: "i want to make a new 'start the experiment' window that is easier to read and helpful"; pick B, "and then
        % if possible this can be the loading experiment window too that we set to popup next. So once you hit start
        % experiment (which should be selected so i can just hit enter) each of those things can start loading with an
        % indicator until the experiment is ready and starts all at once"; then "you can make the popups at the end of
        % the experiment similar. make it one popup and copy the style".
        % One panel over the camera view for all of it (app.Fin.mode):
        %   'ask'          the start window: the session on the left, what is ready on the right, Start experiment
        %                  (Enter) / Cancel (Esc)
        %   'start'        the same window loading: the start steps, each going then done; it goes when the session
        %                  clock starts, so everything starts at once
        %   'startFailed'  the step that failed, why, Retry / Cancel
        %   'finish'       the last frames, saving, the video job (the stuck question if the camera falls behind)
        %   'done'         what was saved and checked, replaces the "Session finished" box: Close (Enter) / Open folder
        % Spec: design\start_window_pick_B_then_loading (Sam 2026-11-16).md
        function winBuild(app)
            C = fcxd_palette(); pn = C.panel / 255; tx = C.text / 255; mu = C.muted / 255;
            p = uipanel(app.Fig, 'BackgroundColor', pn, 'BorderType', 'line', 'Visible', 'off');
            g = uigridlayout(p, [5 1]); g.BackgroundColor = pn; g.Padding = [22 16 22 16]; g.RowSpacing = 10;
            g.RowHeight = {26, 180, 6, 0, 32};
            F = struct('panel', p, 'grid', g);
            F.title = uilabel(g, 'Text', '', 'FontColor', tx, 'FontWeight', 'bold', 'FontSize', 16);
            body = uigridlayout(g, [1 3]); body.Padding = [0 0 0 0]; body.ColumnSpacing = 20; body.BackgroundColor = pn;
            body.ColumnWidth = {320, 1, '1x'};
            L = uigridlayout(body, [6 1]); L.Padding = [0 0 0 0]; L.RowSpacing = 4; L.BackgroundColor = pn;
            L.RowHeight = {32, 18, 30, 22, 20, '1x'};
            F.id = uilabel(L, 'Text', '', 'FontColor', tx, 'FontSize', 21, 'FontWeight', 'bold');
            F.folder = uilabel(L, 'Text', '', 'FontColor', mu, 'FontSize', 11);
            % the session's timeline as coloured blocks in a grid (a uiaxes here was drawn in the wrong place after the
            % window was hidden and shown again, R2020b)
            tg = uigridlayout(L, [1 1]); tg.Padding = [0 10 0 10]; tg.ColumnSpacing = 0; tg.BackgroundColor = pn;
            F.tl = tg;
            F.sum1 = uilabel(L, 'Text', '', 'FontColor', tx, 'FontSize', 13);
            F.sum2 = uilabel(L, 'Text', '', 'FontColor', mu, 'FontSize', 12);
            F.sum3 = uilabel(L, 'Text', '', 'FontColor', mu, 'FontSize', 12, 'WordWrap', 'on', 'VerticalAlignment', 'top');
            uilabel(body, 'Text', '', 'BackgroundColor', C.border / 255);
            R = uigridlayout(body, [9 2]); R.Padding = [0 0 0 0]; R.RowSpacing = 6; R.ColumnSpacing = 8; R.BackgroundColor = pn;
            R.ColumnWidth = {20, '1x'}; R.RowHeight = repmat({20}, 1, 9);
            F.rows = R; F.icons = gobjects(1, 9); F.steps = gobjects(1, 9);
            for k = 1:9
                F.icons(k) = uilabel(R, 'Text', '', 'FontColor', mu, 'FontName', 'Segoe UI Symbol', 'FontSize', 14, ...
                    'HorizontalAlignment', 'center');
                F.steps(k) = uilabel(R, 'Text', '', 'FontColor', tx, 'FontSize', 13, 'WordWrap', 'on');
            end
            F.n = 0;
            bg = uigridlayout(g, [1 2]); bg.Padding = [0 0 0 0]; bg.ColumnSpacing = 0; bg.BackgroundColor = pn;
            F.barFill = uilabel(bg, 'Text', '', 'BackgroundColor', C.pump / 255);
            F.barTrack = uilabel(bg, 'Text', '', 'BackgroundColor', C.track / 255);
            F.bar = bg;
            F.warn = uilabel(g, 'Text', '', 'FontColor', C.tone / 255, 'WordWrap', 'on', 'FontSize', 12, ...
                'VerticalAlignment', 'top');
            bb = uigridlayout(g, [1 4]); bb.Padding = [0 0 0 0]; bb.ColumnSpacing = 10; bb.BackgroundColor = pn;
            bb.ColumnWidth = {'1x', 0, 170, 190};
            F.timer = uilabel(bb, 'Text', '', 'FontColor', mu, 'FontSize', 11);
            F.btn3 = uibutton(bb, 'Text', 'Open folder', 'FontSize', 13, 'ButtonPushedFcn', @(~, ~) app.finishAnswer('folder'));
            F.saveBtn = uibutton(bb, 'Text', '', 'FontSize', 13, 'ButtonPushedFcn', @(~, ~) app.finishAnswer('save'));
            F.keep = uibutton(bb, 'Text', '', 'FontSize', 13, 'FontWeight', 'bold', 'ButtonPushedFcn', @(~, ~) app.finishAnswer('keep'));
            F.buttons = bb;
            F.texts = {'Camera stopped', 'Writing the last frames', 'Saving the session file (.mat)', ...
                'Saving tracking + cue frames', 'Starting the video job'};
            app.Fin.ui = F;
        end

        function winButtons(app, primary, secondary, third)
            % the buttons on the right of the bottom row ('' = not shown); primary = the bold one Enter presses in
            % 'ask' and 'done'
            F = app.Fin.ui;
            F.keep.Text = primary; F.saveBtn.Text = secondary; F.btn3.Text = third;
            F.saveBtn.FontColor = [0 0 0]; F.saveBtn.BackgroundColor = [0.96 0.96 0.96];   % SV, November 19, 2026: I added (v1.6.9: undo Discard's red)
            w = {'1x', 0, 0, 190};
            if ~isempty(third), w{2} = 130; end
            if ~isempty(secondary), w{3} = 190; end
            F.buttons.ColumnWidth = w;
            F.saveBtn.Visible = FCXD_SVv1.ifelse(isempty(secondary), 'off', 'on');
            F.btn3.Visible = FCXD_SVv1.ifelse(isempty(third), 'off', 'on');
            if any(strcmp(app.Fin.mode, {'ask', 'done'}))
                F.keep.BackgroundColor = [0.16 0.56 0.34]; F.keep.FontColor = [1 1 1];
            else
                F.keep.BackgroundColor = [0.96 0.96 0.96]; F.keep.FontColor = [0 0 0];
            end
        end

        function winRows(app, rows)
            % rows = {{state, text}, ...}, up to 9. state: ok / done (green check), warn (amber), bad / fail (red
            % cross), run (going), wait (next), off (not used)
            F = app.Fin.ui; C = fcxd_palette();
            n = min(9, numel(rows));
            rh = F.rows.RowHeight;
            for k = 1:9
                if k <= n
                    st = rows{k}{1}; txt = rows{k}{2};
                    tc = C.text;
                    switch st
                        case {'ok', 'done'}, ic = char(10003); col = C.pump;
                        case 'warn', ic = char(9888); col = C.tone;
                        case {'bad', 'fail'}, ic = char(10007); col = C.shock; tc = C.shock;
                        case 'run', ic = char(9679); col = C.text;
                        case 'off', ic = char(8211); col = C.muted; tc = C.muted;
                        otherwise, ic = char(9675); col = C.muted; tc = C.muted;
                    end
                    if ~strcmp(F.icons(k).Text, ic), F.icons(k).Text = ic; end
                    F.icons(k).FontColor = col / 255;
                    if ~strcmp(F.steps(k).Text, txt), F.steps(k).Text = txt; end
                    F.steps(k).FontColor = tc / 255;
                    F.steps(k).FontWeight = FCXD_SVv1.ifelse(strcmp(st, 'run'), 'bold', 'normal');
                    h = 20 + 19 * (numel(txt) > 52);
                    F.icons(k).Visible = 'on'; F.steps(k).Visible = 'on';
                else
                    h = 0;
                    F.icons(k).Visible = 'off'; F.steps(k).Visible = 'off';
                end
                rh{k} = h;
            end
            if ~isequal(rh, F.rows.RowHeight) || F.n ~= n
                F.rows.RowHeight = rh;
                F.n = n;
                app.Fin.ui = F;
                if strcmp(F.panel.Visible, 'on'), app.winLayout(strcmp(F.bar.Visible, 'on'), app.Fin.asking); end
            end
        end

        function winLayout(app, barOn, btnOn)
            % sizes the window to what it shows (rows, warn text, buttons) and centres it over the camera view
            F = app.Fin.ui;
            rh = F.rows.RowHeight;
            hs = [rh{1:max(1, F.n)}];
            rowsH = sum(hs) + 6 * max(0, F.n - 1);
            leftH = 32 + 18 + 30 + 22 + 20 + 5 * 4 + 40 * ~isempty(F.sum3.Text);
            bodyH = max(leftH, rowsH);
            txt = F.warn.Text;
            if iscell(txt), txt = strjoin(txt, newline); end
            if isempty(txt)
                wH = 0;
            else
                parts = strsplit(txt, newline);
                wH = 4 + 17 * sum(max(1, ceil(cellfun(@numel, parts) / 115)));
            end
            F.warn.Visible = FCXD_SVv1.ifelse(wH > 0, 'on', 'off');
            F.bar.Visible = FCXD_SVv1.ifelse(barOn, 'on', 'off');
            F.buttons.Visible = FCXD_SVv1.ifelse(btnOn, 'on', 'off');
            F.grid.RowHeight = {26, bodyH, 6 * barOn, wH, 32 * btnOn};
            h = 32 + 26 + bodyH + 6 * barOn + wH + 32 * btnOn + 4 * 10;
            w = 860;
            try
                pp = getpixelposition(app.U.camAx, true);
            catch
                pp = [0 0 app.Fig.Position(3:4)];
            end
            fp = app.Fig.Position;
            x = pp(1) + (pp(3) - w) / 2; y = pp(2) + (pp(4) - h) / 2;
            x = max(8, min(fp(3) - w - 8, x)); y = max(8, min(fp(4) - h - 8, y));
            F.panel.Position = [x y w h];
        end

        function winSummaryShow(app)
            % the left side: the ID, its folder, the session's timeline (tones amber, shocks red), counts + length,
            % the reward schedule, a status line
            F = app.Fin.ui; S = app.WinSum; C = fcxd_palette();
            g = @(f) FCXD_SVv1.ifelse(isfield(S, f), S.(f), '');
            F.id.Text = g('id'); F.folder.Text = g('folder');
            F.folder.Tooltip = g('dir');   % SV, December 5, 2026: I added (v1.7.6, Sam: "any path name i hover over i want to see the whole path")
            F.id.FontSize = max(13, min(21, floor(320 / (0.66 * max(1, numel(F.id.Text))))));   % a long ID fits its column
            F.sum1.Text = g('sum1'); F.sum2.Text = g('sum2'); F.sum3.Text = g('sum3');
            tg = F.tl;
            delete(tg.Children);
            % 300 steps along the session: track, tone (amber) or shock (red, over the tone), then one block per run
            nb = 300; cls = zeros(1, nb);
            if isfield(S, 'plan') && ~isempty(S.plan) && S.plan.total > 0
                tc = ((1:nb) - 0.5) / nb * S.plan.total;
                for k = 1:size(S.plan.tone, 1), cls(tc >= S.plan.tone(k, 1) & tc < S.plan.tone(k, 2)) = 1; end
                for k = 1:size(S.plan.shock, 1)
                    in = tc >= S.plan.shock(k, 1) & tc < S.plan.shock(k, 2);
                    if ~any(in), [~, m] = min(abs(tc - S.plan.shock(k, 1))); in(m) = true; end   % never too short to see
                    cls(in) = 2;
                end
            end
            e = [find(diff(cls) ~= 0), nb]; b = [1, e(1:end - 1) + 1];
            rgb = {C.track, C.tone, C.shock};
            tg.ColumnWidth = arrayfun(@(a, z) sprintf('%dx', z - a + 1), b, e, 'UniformOutput', false);
            for k = 1:numel(b)
                uilabel(tg, 'Text', '', 'BackgroundColor', rgb{cls(b(k)) + 1} / 255);
            end
        end

        function S = winSummary(~, P, I)
            % what the window's left side shows, and the ITIs drawn now so its timeline is the real schedule
            % (passed to fcxd_run_session as P.itiPlan)
            S = struct('id', P.exp_ID, 'folder', fullfile(I.condition, I.sessionName), ...
                'dir', fullfile(P.dataDir, I.condition, I.sessionName), 'sum1', '', 'sum2', '', 'sum3', '', 'plan', [], 'iti', []);
            xd = P.expdesign; nEv = size(xd, 2);
            try
                iti = randi([P.min_trial_int, P.max_trial_int], 1, max(nEv - 1, 0));
                t = P.t_baseline;
                pl = struct('tone', zeros(0, 2), 'shock', zeros(0, 2), 'total', 0);
                for k = 1:nEv
                    c = xd(:, k);
                    if c(1) ~= 1 && c(2) ~= 1 && c(3) ~= 1 && c(4) ~= 1, dur = P.reward_dur; else, dur = P.cs_dur; end
                    if c(1) == 1 || c(2) == 1, pl.tone(end+1, :) = [t, t + dur]; end
                    if c(3) == 1, pl.shock(end+1, :) = [t + dur - P.us_dur, t + dur]; end
                    t = t + dur;
                    if k < nEv, t = t + iti(k); end
                end
                pl.total = t + P.postHoldTime;
                S.plan = pl; S.iti = iti;
                parts = {sprintf('%d tone%s', size(pl.tone, 1), FCXD_SVv1.ifelse(size(pl.tone, 1) == 1, '', 's')), ...
                    sprintf('%d shock%s', size(pl.shock, 1), FCXD_SVv1.ifelse(size(pl.shock, 1) == 1, '', 's'))};
                nRew = sum(all(xd(1:4, :) ~= 1, 1));
                if nRew > 0, parts{end+1} = sprintf('%d reward-only', nRew); end
                parts{end+1} = sprintf('%s min', FCXD_SVv1.mmssTxt(pl.total));
                S.sum1 = strjoin(parts, [' ' char(183) ' ']);
            catch
                S.sum1 = sprintf('%d events', nEv);
            end
            if P.doReward
                S.sum2 = ['Reward: ' FcxdRewardLogger.scheduleLabel(P.rewardSchedule)];
            else
                S.sum2 = 'Reward Arduino off';
            end
        end

        function go = askStart(app, rows, warns)
            % the start window (mode 'ask'); waits for Start experiment (Enter) or Cancel (Esc)
            if isempty(app.Fin.ui) || ~isvalid(app.Fin.ui.panel), app.winBuild(); end
            F = app.Fin.ui; C = fcxd_palette();
            app.Fin.mode = 'ask'; app.Fin.answer = ''; app.Fin.asking = true; app.Fin.step = 0;
            F.title.Text = 'Start the experiment'; F.title.FontColor = C.text / 255;
            app.winSummaryShow();
            F.warn.Text = strjoin(warns, newline); F.warn.FontColor = C.tone / 255;
            app.winButtons('Start experiment', 'Cancel', '');
            F.saveBtn.Enable = 'on';
            F.timer.Text = 'Enter = Start experiment     Esc = Cancel';
            app.winRows(rows);
            app.winLayout(false, true);
            F.panel.Visible = 'on';
            try figure(app.Fig); catch, end
            app.winKeys(true);
            drawnow;
            if isempty(app.Fin.answer), uiwait(app.Fig); end   % (a key pressed during the drawnow already answered)
            if ~isvalid(app) || isempty(app.Fig) || ~isvalid(app.Fig), go = false; return; end
            app.winKeys(false);
            go = strcmp(app.Fin.answer, 'keep');
            app.Fin.asking = false;
            if go
                app.winLoading();
            else
                app.finishHide(); app.Fin.mode = '';
            end
        end

        function winLoading(app)
            % the same window loading (mode 'start'): the start steps, all next, the bar empty
            if isempty(app.Fin.ui) || ~isvalid(app.Fin.ui.panel), app.winBuild(); end
            F = app.Fin.ui; C = fcxd_palette();
            app.Fin.mode = 'start'; app.Fin.step = 0; app.Fin.asking = false;
            F.title.Text = 'Starting the experiment. Don''t close the app.'; F.title.FontColor = C.text / 255;
            F.texts = {'Tones ready', 'Reward Arduino', 'Camera (video file open)', 'Live tracking ready', 'Starting together'};
            app.Fin.ui = F;
            F.warn.Text = ''; F.timer.Text = '';
            app.winSummaryShow();
            app.winRows(cellfun(@(t) {'wait', t}, F.texts, 'UniformOutput', false));
            % SV, November 18, 2026: I changed
            % app.winLayout(true, false);
            % to this:  (Sam: "is it possible to have a 'cancel' button just in case you need to abort the start because
            % you forgot something?" The start stops after the step that is going; see finishAnswer)
            app.winButtons('Cancel start', '', '');
            F.keep.Enable = 'on';
            app.winLayout(true, true);
            %
            app.finishBar(0.02);
            F.panel.Visible = 'on';
            drawnow;
        end

        function winDone(app, head, gFiles, gCheck, gWarn, R, statusLine)
            % the end of the session in the same window (mode 'done'), in place of the "Session finished" box:
            % what was saved and checked, the warnings; Close (Enter) / Open folder
            if isempty(app.Fin.ui) || ~isvalid(app.Fin.ui.panel), app.winBuild(); end
            F = app.Fin.ui; C = fcxd_palette();
            app.Fin.mode = 'done'; app.Fin.asking = true;
            more = {};
            k = regexp(head, '(: |\. )', 'once');
            if numel(head) > 60 && ~isempty(k)
                more = {strtrim(head(k + 2:end))};
                head = head(1:k);
                if endsWith(head, ':'), head(end) = '.'; end
            end
            F.title.Text = head;
            F.title.FontColor = FCXD_SVv1.ifelse(R.ok, C.text, C.tone) / 255;
            S = app.WinSum;
            if ~isempty(R.matPath), S.dir = fileparts(R.matPath); end
            S.sum3 = statusLine;
            app.WinSum = S;
            app.winSummaryShow();
            rows = {};
            for k = 1:numel(gFiles), rows{end+1} = {'ok', gFiles{k}}; end %#ok<AGROW>
            for k = 1:numel(gCheck)
                c = gCheck{k};
                if startsWith(c, 'WARNING: ')
                    rows{end+1} = {'warn', c(10:end)}; %#ok<AGROW>
                elseif contains(c, 'missing') || startsWith(c, 'Cue frames: 50-fps')
                    rows{end+1} = {'warn', c}; %#ok<AGROW>
                else
                    rows{end+1} = {'ok', c}; %#ok<AGROW>
                end
            end
            if isempty(rows), rows = {{'off', 'Nothing was saved.'}}; end
            if ~R.ok && ~R.aborted
                more{end + 1} = ['What to do: the files saved so far are in the session folder (Open folder); the log on the ' ...
                    'right has the details. Check the cables and the Rig panel, then Launch again with a new session.'];
            end
            F.warn.Text = strjoin([more, cellfun(@(w) regexprep(w, '^WARNING: ', ''), gWarn(:)', 'UniformOutput', false)], newline);
            F.warn.FontColor = C.tone / 255;
            app.winButtons('Close', '', 'Open folder');
            F.timer.Text = 'Enter = Close';
            % SV, November 19, 2026: I added
            % (v1.6.9, Sam: "if i hit the stop button in the middle of an experiment ... have an option to discard what was
            % just created"; pick "Yes, asks once") a stopped run: Keep run (Enter) / Discard this run / Open folder; its
            % video job waits for the answer (queueVideoJob, StopHold)
            if isfield(R, 'aborted') && R.aborted && ~isempty(app.StopHold.statusPath)
                app.winButtons('Keep run', 'Discard this run', 'Open folder');
                F.saveBtn.FontColor = C.shock / 255; F.saveBtn.BackgroundColor = [0.18 0.09 0.11];
                F.timer.Text = 'Enter = Keep run';
            end
            %
            app.winRows(rows);
            app.winLayout(false, true);
            F.panel.Visible = 'on';
            app.winKeys(true);
            % SV, December 8, 2026: I added
            % (v1.7.8, Sam: "on the expeiment completed popup window, show a timer so i know how long it has been over for")
            % The bottom line counts up from the session's end (the camera stop in its .mat, else now): "Ended 4:32 ago".
            endAt = now;
            try
                if ~isempty(R.matPath) && isfile(R.matPath)
                    T = load(R.matPath, 'ts');
                    if isfield(T.ts, 'camera_off') && numel(T.ts.camera_off) == 6, endAt = datenum(T.ts.camera_off); end
                end
            catch
            end
            app.DoneAt = min(endAt, now); app.DoneHint = F.timer.Text;
            app.doneClock(true);
            %
            drawnow;
        end

        % SV, December 8, 2026: I added
        function doneClock(app, on)
            % (v1.7.8) the end window's "Ended m:ss ago" line: a 1-s timer that runs only while that window shows
            if ~isempty(app.DoneTimer)
                try stop(app.DoneTimer); delete(app.DoneTimer); catch, end
            end
            app.DoneTimer = [];
            % the line is the window's small grey hint line in its other modes: bigger and bold only for the clock
            % (Sam wants to see how long it has been over), its own look back when the clock stops
            try
                L = app.Fin.ui.timer;
                look = getappdata(L, 'doneLook');
                if on
                    if isempty(look), setappdata(L, 'doneLook', {L.FontSize, L.FontWeight, L.FontColor}); end
                    L.FontSize = 14; L.FontWeight = 'bold'; L.FontColor = [0.92 0.92 0.92];
                elseif ~isempty(look)
                    L.FontSize = look{1}; L.FontWeight = look{2}; L.FontColor = look{3};
                    rmappdata(L, 'doneLook');
                end
            catch
            end
            if ~on, return; end
            app.doneTick();
            app.DoneTimer = timer('ExecutionMode', 'fixedRate', 'Period', 1, 'BusyMode', 'drop', ...
                'Name', 'FCXD_SVv1 ended clock', 'TimerFcn', @(t, ~) app.doneTick(t));
            start(app.DoneTimer);
        end

        function doneTick(app, t)
            % one second of the end window's clock; the window gone or reused (a new session's start): the clock stops
            try
                F = app.Fin.ui;
                if ~strcmp(app.Fin.mode, 'done') || isempty(F) || ~isvalid(F.panel) || ~strcmp(F.panel.Visible, 'on')
                    if nargin > 1, stop(t); end
                    return;
                end
                s = max(0, round((now - app.DoneAt) * 86400));
                F.timer.Text = sprintf('Ended %s ago   %s   %s', FCXD_SVv1.agoText(s), char(183), app.DoneHint);
            catch
            end
        end
        %

        function winKeys(app, on)
            % Enter / Esc for the window's buttons while it asks ('ask', 'done'); off otherwise
            try
                if on
                    app.Fig.WindowKeyPressFcn = @(~, e) app.winKey(e);
                else
                    app.Fig.WindowKeyPressFcn = '';
                end
            catch
            end
        end

        function winKey(app, e)
            if ~any(strcmp(app.Fin.mode, {'ask', 'done'})), return; end
            switch e.Key
                case {'return', 'enter'}
                    app.finishAnswer('keep');
                case 'escape'
                    if strcmp(app.Fin.mode, 'ask'), app.finishAnswer('save'); else, app.finishAnswer('keep'); end
            end
        end
        %

        function [rows, warns] = startRows(app, P, needGB, existing, dd, gw)
            % the start window's right side (what is ready, one row each) and its amber notes, from the same checks
            % as the text of the old "Start the experiment?" box (app.LastStartMsg, still written for the log/tests)
            rows = {}; warns = {};
            if P.run_PG, rows{end+1} = {'ok', 'Camera connected'}; else, rows{end+1} = {'off', 'Camera off: no video'}; end
            if P.doReward
                rows{end+1} = {'ok', sprintf('Reward Arduino (%s)', P.rewardPort)};
            else
                rows{end+1} = {'off', 'Reward Arduino off'};
            end
            if P.doMiniscope, rows{end+1} = {'ok', 'Miniscope on'}; end
            if P.run_PG
                if app.dayPhoto()
                    rows{end+1} = {'ok', sprintf('Empty box photo: %s, %s', datestr(app.EmptyBox.time, 'HH:MM'), app.dayName())};
                else
                    rows{end+1} = {'warn', sprintf('No empty box photo for %s', app.dayName())};
                end
                if ~app.P.trk.liveOn
                    rows{end+1} = {'off', 'Live tracking off'};
                elseif isempty(app.Live) || ~app.Live.HasBg || ~app.dayPhoto()
                    rows{end+1} = {'warn', 'Live tracking off: no empty box photo'};
                else
                    cal = 'not calibrated, 18 px/cm';
                    if app.P.trk.calibrated, cal = sprintf('%.1f px/cm', app.P.trk.pxPerCmCam * 640 / 1024); end
                    rows{end+1} = {'ok', sprintf('Live tracking on (%s)', cal)};
                end
                if app.RoiConfirmed, rows{end+1} = {'ok', 'ROIs confirmed'}; else, rows{end+1} = {'warn', 'ROIs not confirmed'}; end
            end
            if P.soundOn && P.volume > 0
                rows{end+1} = {'ok', sprintf('Sound on, volume %d%%', round(P.volume))};
            else
                rows{end+1} = {'warn', 'Sound OFF: the tones will be silent'};
            end
            if P.run_PG && ~isnan(needGB)
                drv = regexp(P.dataDir, '^[A-Za-z]:', 'match', 'once');
                if isempty(drv), drv = 'data drive'; end
                rows{end+1} = {'ok', sprintf('Disk %s %.0f GB free (this session up to %.0f GB)', drv, app.Disk.freeGB, needGB)};
            end
            if ~isempty(gw), warns{end+1} = gw; end
            if ~isempty(dd)
                warns{end+1} = sprintf(['%s already ends in %s; the app adds that folder itself, so the session goes to ' ...
                    '...\\%s\\%s. Pick the experiment folder above it.'], dd{1}, dd{2}, dd{2}, dd{2});
            end
            if ~isempty(existing), warns{end+1} = sprintf('This session folder already has %d file(s).', numel(existing)); end
        end
        %

        function moveFailedStart(app, R)
            % the files a failed start made (.avi, .mat, .txt) go to <session>\failed_start_<time>\ (moved,
            % never deleted), so the session folder keeps one of each file for the real session
            f = {R.aviPath, R.matPath, R.txtPath};
            f = f(~cellfun(@isempty, f)); f = f(cellfun(@isfile, f));
            if isempty(f), return; end
            d = fullfile(fileparts(f{1}), ['failed_start_' datestr(now, 'HHMMSS')]);
            try
                mkdir(d);
                for k = 1:numel(f), movefile(f{k}, d); end
                app.logMsg(sprintf('Files of the failed start moved to %s', d));
            catch e
                app.logMsg(['Files of the failed start: ' e.message]);
            end
        end
        %

        % SV, November 13, 2026: I added
        % ======================================================= one empty box photo per day (v1.6.5, Sam)
        % SV, December 9, 2026: I added
        % (v1.7.8) the ID-folder switch (Session panel, "Folders from the ID"), and the Experiment ID read with it
        function tf = idFoldersOn(app)
            tf = ~isfield(app.P, 'idFolders') || logical(app.P.idFolders);
        end

        function I = parseId(app, id)
            I = fcxd_parse_id(id, struct('idFolders', app.idFoldersOn()));
        end

        function showIdHint(app)
            % the two grey lines under the Experiment ID: Sam's own two lines while the switch is on (word for word,
            % T19), and what an ID looks like when it is off
            if ~isfield(app.U, 'idHint') || ~isvalid(app.U.idHint), return; end
            if app.idFoldersOn()
                app.U.idHint.Text = ['experiment_subject_condition_day_initials_MonDD' newline ...
                    '(e.g. PVFP_01_tms_TrainD1_SV_Nov12)'];
            else
                app.U.idHint.Text = ['Any ID ("ID folders" is off).' newline ...
                    'Saved in Record to\<the ID>\'];
            end
        end
        %

        function k = dayKey(app)
            % the experimental day the photo belongs to: the ID's Day (TrainD1, ...; "test" for test runs) + the date
            d = '';
            try
                % SV, December 9, 2026: I changed
                % I = fcxd_parse_id(app.P.exp_ID);
                % if isfield(I, 'isTest') && I.isTest, d = 'test'; elseif I.ok, d = I.day; end
                % to this:  (v1.7.8: with the ID-folder switch off there is no Day, so one photo serves the whole
                % date ("any"), as one photo serves all sessions of one Day in Sam's own format)
                I = app.parseId(app.P.exp_ID);
                if isfield(I, 'isTest') && I.isTest, d = 'test'; elseif I.ok && ~isempty(I.day), d = I.day;
                elseif I.ok, d = 'any';
                end
                %
            catch
            end
            k = sprintf('%s_%s', d, datestr(now, 'yyyymmdd'));
        end

        function n = dayName(app)
            n = strtok(app.dayKey(), '_');
            if isempty(n), n = 'today'; end
            if strcmp(n, 'any'), n = 'today'; end   % SV, December 9, 2026: I added (v1.7.8: the switch off, see dayKey)
        end

        function ok = dayPhoto(app)
            % true when the empty box photo (and the live tracker's background) belong to today's Day; if not in
            % memory, today's photo is loaded from disk (taken earlier, e.g. before the app was restarted); a
            % photo of another Day is not used and the live tracker gets no background from it
            key = app.dayKey();
            ok = ~isempty(app.EmptyBox) && isfield(app.EmptyBox, 'day') && strcmp(app.EmptyBox.day, key);
            if ok, return; end
            f = fullfile(app.CtlDir, 'empty_box', [key '.mat']);
            if isfile(f)
                try
                    S = load(f, 'B', 'img', 't');
                    app.EmptyBox = struct('img', S.img, 'time', S.t, 'day', key);
                    app.TrkPhoto = app.EmptyBox;
                    app.Live.setBackground(S.B);
                    app.P.trk.bgTime = datestr(S.t, 'yyyy-mm-dd HH:MM:SS');
                    app.showEmptyBoxTag(sprintf('Empty box %s %s', char(10003), datestr(S.t, 'HH:MM')));
                    app.logMsg(sprintf('Empty box photo of %s (%s) loaded.', app.dayName(), datestr(S.t, 'HH:MM')));
                    ok = true; return;
                catch e
                    app.logMsg(['Empty box photo of today: ' e.message]);
                end
            end
            % SV, December 4, 2026: I added
            % (v1.7.6, Sam 2026-12-04: the photo he had just taken was "not there" at Start experiment. It was stamped
            % with the Day of the Experiment ID in the box when it was taken (an earlier ID), and the ID changed before
            % Start. A photo taken today that no session has been recorded with yet now moves to the ID's Day)
            if ~isempty(app.EmptyBox) && ~app.Running && isfield(app.EmptyBox, 'used') && ~app.EmptyBox.used ...
                    && floor(app.EmptyBox.time) == floor(now)
                old = app.EmptyBox.day;
                d = fullfile(app.CtlDir, 'empty_box');
                src = fullfile(d, [old '.mat']);
                if isfile(src)
                    [okm, mm] = movefile(src, f, 'f');
                    if ~okm, app.logMsg(['Empty box photo not moved to the new Day: ' mm]); end
                end
                app.EmptyBox.day = key;
                app.logMsg(sprintf(['Empty box photo (%s) now belongs to %s: the Experiment ID changed after the ' ...
                    'photo and no session was recorded with it yet.'], datestr(app.EmptyBox.time, 'HH:MM'), app.dayName()));
                ok = true; return;
            end
            %
            if ~isempty(app.EmptyBox) && ~app.Running
                % another Day's photo: not used for this Day (live tracking waits for today's photo). The live
                % tracker keeps that background only for Confirm ROIs' mouse check (startLiveSession needs today's)
                app.EmptyBox = []; app.showEmptyBoxTag('');
            end
        end

        function saveDayPhoto(app, B, img, t)
            % the burst (the live tracker's background) and the photo, for the rest of the day
            try
                d = fullfile(app.CtlDir, 'empty_box');
                if ~isfolder(d), mkdir(d); end
                save(fullfile(d, [app.EmptyBox.day '.mat']), 'B', 'img', 't');
            catch e
                app.logMsg(['Empty box photo not kept for the day: ' e.message]);
            end
        end
        %

        % SV, November 13, 2026: I added
        function setupLive(app, on)
            % (v1.6.5) QuickTrack setup while recording: only section 4 (MASK) works, on the empty-box photo;
            % everything else waits until the session is over
            if ~isfield(app.U, 'setup'), return; end
            S = app.U.setup; st = FCXD_SVv1.ifelse(on, 'off', 'on');
            for f = fieldnames(S.sl)'
                S.sl.(f{1}).s.Enable = st; S.sl.(f{1}).auto.Enable = st;
                % SV, December 9, 2026: I added  (v1.7.8: the - and + wait for the session's end too)
                if isfield(S.sl.(f{1}), 'minus'), S.sl.(f{1}).minus.Enable = st; S.sl.(f{1}).plus.Enable = st; end
            end
            % SV, December 9, 2026: I changed
            % for f = {'eb', 'areaRect', 'areaEll', 'areaEdit', 'areaDel', 'calib', 'test'}
            % to this:  (v1.7.8: + Auto all)
            for f = {'eb', 'areaRect', 'areaEll', 'areaEdit', 'areaDel', 'calib', 'test', 'autoAll'}
            %
                if isfield(S, f{1}) && isvalid(S.(f{1})), S.(f{1}).Enable = st; end
            end
            if on
                S.note.Text = sprintf(['RECORDING: only the mask brush works now. Paint the spot the tracking ' ...
                    'sticks to, then Confirm. The tracker uses it from the next picture on.']);
                S.note.FontColor = [0.96 0.66 0.20];
            else
                S.note.Text = sprintf(['Then Confirm: dots + live numbers under the camera.\n' ...
                    'Settings are kept for the next session (like the ROIs).']);
                S.note.FontColor = fcxd_palette().muted / 255;
            end
        end
        %

        % SV, November 13, 2026: I added
        function c = roiColors255(app)
            % (v1.6.4) the colour each ROI is drawn in, 0-255, field = matlab.lang.makeValidName(name),
            % for the video's bottom stats bar (tile titles in the ROI colours, as in the Run tab)
            c = struct();
            for k = 1:numel(app.Rois)
                if ~isvalid(app.Rois(k).h), continue; end
                c.(matlab.lang.makeValidName(app.Rois(k).name)) = round(255 * app.Rois(k).h.Color);
            end
        end
        %

        % ------------------------------------------- tracking setup screen (pick C, 2026-11-10)
        function buildSetupView(app, t)
            C = fcxd_palette(); bg = C.bg / 255; pn = C.panel / 255; mu = C.muted / 255; tx = C.text / 255;
            sg = uigridlayout(t, [3 2]); sg.Visible = 'off';
            sg.RowHeight = {30, '1x', 20}; sg.ColumnWidth = {290, '1x'};
            sg.Padding = [6 6 6 6]; sg.RowSpacing = 6; sg.ColumnSpacing = 8; sg.BackgroundColor = bg;
            app.U.setupGrid = sg;
            S = struct();
            tg = uigridlayout(sg, [1 4]); tg.Layout.Row = 1; tg.Layout.Column = [1 2];
            tg.ColumnWidth = {90, 90, '1x', 'fit'}; tg.Padding = [0 0 0 0]; tg.BackgroundColor = bg;
            % SV, November 17, 2026: I changed
            % S.tabSetup = uibutton(tg, 'state', 'Text', 'Setup', 'Value', true, 'FontWeight', 'bold', ...
            %     'ValueChangedFcn', @(s, ~) set(s, 'Value', true));
            % to this:  (v1.6.7, Sam: "the setup button at the top left looks greyed out. does that button have
            % any function? it might be better if it were a 'back' button that takes you out of that".
            % It had none: it only showed which view was open. Back leaves without Confirm)
            S.tabSetup = uibutton(tg, 'Text', [char(8249) ' Back'], 'FontWeight', 'bold', ...
                'Tooltip', 'Leave QuickTrack setup without confirming it', ...
                'ButtonPushedFcn', @(~, ~) app.showTrackingSetup(false));
            %
            % SV, November 13, 2026: I changed
            % S.tabRun = uibutton(tg, 'state', 'Text', 'Run', 'Value', false, ...
            %     'ValueChangedFcn', @(~, ~) app.showTrackingSetup(false));
            % to this:  (v1.6.5, Sam: "it shouldn't say 'run', it should say 'confirm'")
            % SV, November 16, 2026: I changed
            % S.tabRun = uibutton(tg, 'state', 'Text', 'Confirm', 'Value', false, ...
            %     'ValueChangedFcn', @(~, ~) app.showTrackingSetup(false));
            % to this:  (Confirm also marks the setup confirmed, for this and every later session)
            S.tabRun = uibutton(tg, 'state', 'Text', 'Confirm', 'Value', false, ...
                'ValueChangedFcn', @(~, ~) app.trkConfirm());
            %
            %
            uilabel(tg, 'Text', '');
            % SV, November 13, 2026: I changed
            % uilabel(tg, 'Text', 'Tracking setup: on the live picture, with the mouse in the box, before Launch', ...
            %     'FontColor', tx, 'FontWeight', 'bold', 'FontName', 'Segoe UI Semibold');
            % to this:  (v1.6.5, Sam: "QuickTrack setup", distinct from DLC tracking)
            % SV, November 21, 2026: I changed
            % uilabel(tg, 'Text', 'QuickTrack setup: on the live picture, with the mouse in the box, before Launch', ...
            %     'FontColor', tx, 'FontWeight', 'bold', 'FontName', 'Segoe UI Semibold');
            % to this:  (v1.7.3: kept as app.U.setupTitle, so Re-track Watch can say it is a watched video's frame)
            app.U.setupTitle = uilabel(tg, 'Text', 'QuickTrack setup: on the live picture, with the mouse in the box, before Launch', ...
                'FontColor', tx, 'FontWeight', 'bold', 'FontName', 'Segoe UI Semibold');
            %
            %
            % SV, November 13, 2026: I changed
            % L = uigridlayout(sg, [20 1]); L.Layout.Row = 2; L.Layout.Column = 1; L.BackgroundColor = pn;
            % L.RowHeight = {18, 26, 64, 16, 18, 34, 34, 34, 34, 34, 18, 26, 16, 26, 34, 26, 16, 26, 16, '1x'};
            % to this:
            % (v1.6.2, Sam's pick C: 3. TRACKING AREA (rectangle / ellipse, dragged), 4. MASK (brush),
            % 5. SCALE, in their own sections)
            L = uigridlayout(sg, [22 1]); L.Layout.Row = 2; L.Layout.Column = 1; L.BackgroundColor = pn;
            L.RowHeight = {18, 26, 64, 16, 18, 34, 34, 34, 34, 34, 18, 26, 16, 18, 26, 34, 18, 26, 16, 26, 16, '1x'};
            %
            L.RowSpacing = 4; L.Padding = [8 8 8 8];
            hdr = @(txt) uilabel(L, 'Text', txt, 'FontColor', mu, 'FontSize', 10, 'FontName', 'Segoe UI Semibold');
            % SV, December 9, 2026: I changed
            % hdr('1. EMPTY BOX (before the mouse goes in)');
            % to this:  (v1.7.8, Sam's layout pick B: the steps in the order he does them, see setupOrderB below)
            S.hEb = hdr('2. EMPTY BOX PHOTO');
            %
            S.eb = uibutton(L, 'Text', 'Empty box photo', 'ButtonPushedFcn', @(~, ~) app.emptyBoxPhoto());
            % SV, November 18, 2026: I changed
            % S.ebThumb = uiimage(L, 'ScaleMethod', 'fit');
            % to this:
            % (v1.6.8, Sam: "have a suggestion that when working with dark mice, tracking work wayyyyy better when the
            % ENTIRE backgrouind (of where the mouse has the ability to be) is white so the tracking can find it
            % everywhere". The tip sits right of the photo's thumbnail, in the row's empty space; no rows move)
            tg2 = uigridlayout(L, [1 2]); tg2.Padding = [0 0 0 0]; tg2.ColumnSpacing = 8; tg2.BackgroundColor = pn;
            tg2.ColumnWidth = {86, '1x'};
            S.ebThumb = uiimage(tg2, 'ScaleMethod', 'fit');
            S.ebTip = uilabel(tg2, 'Text', ['Tip for dark mice: tracking works far better when everywhere the mouse ' ...
                'can go is white, so it stands out dark wherever it is.'], 'FontSize', 10, 'FontColor', tx, ...
                'WordWrap', 'on', 'VerticalAlignment', 'center');
            %
            S.ebInfo = uilabel(L, 'Text', '', 'FontSize', 10, 'FontColor', mu);
            S.ebRow = tg2;   % SV, December 9, 2026: I added (v1.7.8: a handle, for the layout pass)
            % SV, December 9, 2026: I changed
            % hdr('2. FILTER (BIOBSERVE "Filters and Objects")');
            % to this:  (v1.7.8, pick B)
            S.hTune = hdr('5. FINE TUNING (BIOBSERVE "Filters and Objects")');
            %
            S.sl = struct();
            % SV, November 13, 2026: I changed
            % spec = {'K', 'Threshold', [1 10]; 'RelContrast', 'Animal filter', [0.05 0.6]; ...
            %         'MinArea', 'Min size', [50 1500]; 'MaxJump', 'Max speed', [10 120]; 'SmoothWin', 'Smoothing', [1 15]};
            % for k = 1:size(spec, 1)
            %     g = uigridlayout(L, [2 2]); g.RowHeight = {12, 18}; g.ColumnWidth = {'1x', 120}; g.RowSpacing = 0;
            %     g.Padding = [0 0 0 0]; g.BackgroundColor = pn;
            %     l = uilabel(g, 'Text', spec{k, 2}, 'FontSize', 10, 'FontColor', tx); l.Layout.Column = 1;
            %     v = uilabel(g, 'Text', '', 'FontSize', 10, 'FontColor', mu, 'HorizontalAlignment', 'right'); v.Layout.Column = 2;
            %     nm = spec{k, 1};
            %     s = uislider(g, 'Limits', spec{k, 3}, 'MajorTicks', [], 'MinorTicks', [], ...
            %         'ValueChangedFcn', @(src, ~) app.trkSlider(nm, src.Value));
            %     s.Layout.Row = 2; s.Layout.Column = [1 2];
            %     S.sl.(nm) = struct('s', s, 'v', v);
            % end
            % to this:
            % (v1.6.5, Sam's pick B: "i need more description of what each slider does because i dont quite
            % understand. also maybe an 'auto' button for each slider". Each slider: name, a "?" that opens its
            % explanation under it (one open at a time), the value in real units, an Auto button. Threshold now
            % moves the real threshold in grey levels (MinContrast): on the rig the old K x noise (1 x 1-10)
            % never beat the fixed 10, so the slider did nothing. Spec: design\tracking_sliders_help_auto_pick_B)
            spec = {'MinContrast', 'Threshold', [4 60]; 'RelContrast', 'Animal filter', [0.05 0.6]; ...
                    'MinArea', 'Min size', [50 1500]; 'MaxJump', 'Max speed', [10 120]; 'SmoothWin', 'Smoothing', [1 15]};
            for k = 1:size(spec, 1)
                g = uigridlayout(L, [3 4]); g.RowHeight = {14, 20, 0}; g.ColumnWidth = {'fit', 18, '1x', 50};
                g.RowSpacing = 2; g.ColumnSpacing = 4; g.Padding = [0 0 0 0]; g.BackgroundColor = pn;
                nm = spec{k, 1};
                l = uilabel(g, 'Text', spec{k, 2}, 'FontSize', 10, 'FontColor', tx); l.Layout.Row = 1; l.Layout.Column = 1;
                q = uibutton(g, 'Text', '?', 'FontSize', 9, 'FontWeight', 'bold', 'BackgroundColor', C.border / 255, ...
                    'FontColor', tx, 'Tooltip', 'What this slider does', 'ButtonPushedFcn', @(~, ~) app.trkHelp(nm));
                q.Layout.Row = 1; q.Layout.Column = 2;
                v = uilabel(g, 'Text', '', 'FontSize', 10, 'FontColor', mu, 'HorizontalAlignment', 'right');
                v.Layout.Row = 1; v.Layout.Column = [3 4];
                % SV, November 18, 2026: I changed
                % s = uislider(g, 'Limits', spec{k, 3}, 'MajorTicks', [], 'MinorTicks', [], ...
                %     'ValueChangedFcn', @(src, ~) app.trkSlider(nm, src.Value));
                % to this:
                % (v1.6.8, Sam: "make sure when i want to adjust it in the future, there is no ceiling or floor effect"
                % and "since its the default, they should likely sit right in the middle of the slider range". The
                % range is centred on the value (the default = Sam's settings sits in the middle); it re-centres when
                % the slider is let go at an end, or a value lands outside it (FcxdLiveTracker.sliderRecentre). spec's
                % fixed ranges are no longer used. Only real limits stay, e.g. Animal filter up to 100% of the floor)
                v0 = FcxdLiveTracker.defaultOptions().(nm);
                if isstruct(app.P.trk) && isfield(app.P.trk, nm), v0 = app.P.trk.(nm); end
                % SV, December 9, 2026: I changed
                % s = uislider(g, 'Limits', FcxdLiveTracker.sliderRange(nm, v0), 'MajorTicks', [], 'MinorTicks', [], ...
                %     'ValueChangedFcn', @(src, ~) app.trkSlider(nm, src.Value));
                % %
                % s.Layout.Row = 2; s.Layout.Column = [1 3];
                % to this:
                % (v1.7.8, Sam 2026-12-09: "all the drag bard (which should have a - and one end and a + at the other
                % end so you can change it unit by unit". The slider sits between a - and a + that move it one step,
                % see trkNudge for the step of each)
                rg = uigridlayout(g, [1 3]); rg.Layout.Row = 2; rg.Layout.Column = [1 3];
                rg.ColumnWidth = {20, '1x', 20}; rg.ColumnSpacing = 4; rg.Padding = [0 0 0 0]; rg.BackgroundColor = pn;
                mn = uibutton(rg, 'Text', char(8722), 'FontSize', 12, 'Tooltip', 'One step down', ...
                    'ButtonPushedFcn', @(~, ~) app.trkNudge(nm, -1));
                s = uislider(rg, 'Limits', FcxdLiveTracker.sliderRange(nm, v0), 'MajorTicks', [], 'MinorTicks', [], ...
                    'ValueChangedFcn', @(src, ~) app.trkSlider(nm, src.Value));
                pl = uibutton(rg, 'Text', '+', 'FontSize', 12, 'Tooltip', 'One step up', ...
                    'ButtonPushedFcn', @(~, ~) app.trkNudge(nm, 1));
                %
                a = uibutton(g, 'Text', 'Auto', 'FontSize', 10, 'ButtonPushedFcn', @(~, ~) app.trkAuto(nm));
                a.Layout.Row = 2; a.Layout.Column = 4;
                h = uilabel(g, 'Text', FCXD_SVv1.trkHelpText(nm), 'FontSize', 10, 'FontColor', tx, 'WordWrap', 'on', ...
                    'VerticalAlignment', 'top', 'BackgroundColor', C.bg / 255, 'Visible', 'off');
                h.Layout.Row = 3; h.Layout.Column = [1 4];
                % SV, December 9, 2026: I changed
                % S.sl.(nm) = struct('s', s, 'v', v, 'q', q, 'auto', a, 'help', h, 'grid', g, 'row', 5 + k);
                % to this:  (v1.7.8: + the - and + buttons; 'row' is set again by the layout pass, setupOrderB)
                S.sl.(nm) = struct('s', s, 'v', v, 'q', q, 'auto', a, 'help', h, 'grid', g, 'row', 5 + k, ...
                    'minus', mn, 'plus', pl);
                %
            end
            try L.Scrollable = 'on'; catch, end      % an open explanation can make the panel taller than the window
            rl = L.RowHeight; for k = 1:size(spec, 1), rl{5 + k} = 36; end; L.RowHeight = rl;
            %
            % SV, November 13, 2026: I changed
            % hdr('3. AREA + SCALE');
            % g = uigridlayout(L, [1 2]); g.Padding = [0 0 0 0]; g.ColumnSpacing = 4; g.BackgroundColor = pn;
            % S.area = uibutton(g, 'state', 'Text', 'Draw tracking area', ...
            %     'Tooltip', 'Click around the floor; click the first point (or double-click) to close', ...
            %     'ValueChangedFcn', @(s, ~) app.setTool(FCXD_SVv1.ifelse(s.Value, 'area', 'brush')));
            % uibutton(g, 'Text', 'Clear area', 'ButtonPushedFcn', @(~, ~) app.clearArea());
            % uilabel(L, 'Text', 'Exclude areas: paint them black (never tracked)', 'FontSize', 10, 'FontColor', tx);
            % g = uigridlayout(L, [1 4]); g.Padding = [0 0 0 0]; g.ColumnSpacing = 4; g.BackgroundColor = pn;
            % to this:
            % (v1.6.2, Sam's pick C, BIOBSERVE's way: the tracking area is a rectangle or ellipse, dragged on
            % the empty-box photo; outside it is never tracked. The brush is its own section, for spots)
            % SV, December 9, 2026: I changed
            % hdr('3. TRACKING AREA (only inside is tracked)');
            % to this:  (v1.7.8, pick B: same number, now a handle)
            S.hArea = hdr('3. TRACKING AREA (only inside is tracked)');
            %
            % SV, November 13, 2026: I changed
            % g = uigridlayout(L, [1 3]); g.Padding = [0 0 0 0]; g.ColumnSpacing = 4; g.BackgroundColor = pn;
            % to this:  (v1.6.5: + Edit and Delete, see below)
            g = uigridlayout(L, [1 4]); g.Padding = [0 0 0 0]; g.ColumnSpacing = 4; g.BackgroundColor = pn;
            %
            S.areaRect = uibutton(g, 'state', 'Text', 'Rectangle', ...
                'Tooltip', 'Press, drag and let go on the photo: inside the rectangle is tracked', ...
                'ValueChangedFcn', @(s, ~) app.setTool(FCXD_SVv1.ifelse(s.Value, 'areaRect', 'view')));
            S.areaEll = uibutton(g, 'state', 'Text', 'Ellipse', ...
                'Tooltip', 'Press, drag and let go on the photo: inside the ellipse is tracked', ...
                'ValueChangedFcn', @(s, ~) app.setTool(FCXD_SVv1.ifelse(s.Value, 'areaEll', 'view')));
            % SV, November 13, 2026: I changed
            % uibutton(g, 'Text', 'Full picture', 'Tooltip', 'No tracking area: the whole picture is tracked', ...
            %     'ButtonPushedFcn', @(~, ~) app.clearArea());
            % to this:
            % (v1.6.5, Sam: "there needs to be a way to adjust or delete areas we select for tracking. im using a
            % rectangle but couldn't figure out a way to edit it like i could with the ROIs or even delete it to
            % redraw one". Edit: drag a corner to resize, drag inside to move. Delete: no area, whole picture)
            S.areaEdit = uibutton(g, 'state', 'Text', 'Edit', ...
                'Tooltip', 'Drag a corner of the tracking area to resize it, or drag inside it to move it', ...
                'ValueChangedFcn', @(s, ~) app.setTool(FCXD_SVv1.ifelse(s.Value, 'areaEdit', 'view')));
            S.areaDel = uibutton(g, 'Text', 'Delete', 'Tooltip', 'Delete the tracking area (then the whole picture is tracked; draw a new one any time)', ...
                'ButtonPushedFcn', @(~, ~) app.clearArea());
            %
            % SV, November 26, 2026: I changed
            % uilabel(L, 'Text', 'Press, drag, let go on the photo (as in BIOBSERVE)', 'FontSize', 10, 'FontColor', mu);
            % to this:  (v1.7.4, Sam: put what was learned on Fib.PMA into QuickTrack. The saved area reached onto the
            % wall lit by the reward port; when the mouse blocked the light that wall patch looked like a mouse and drew
            % dozens of straight lines, QuickTrack guide card J)
            uilabel(L, 'Text', 'Floor only, never onto a lit wall (press, drag, let go)', 'FontSize', 10, 'FontColor', mu, ...
                'Tooltip', ['Keep the tracking area on the floor. A wall a light shines on looks like a mouse whenever ' ...
                'the mouse blocks the light (the wall beside the reward port).']);
            %
            S.areaGrid = S.areaRect.Parent;   % SV, December 9, 2026: I added (v1.7.8: handles, for the layout pass)
            S.areaNote = findobj(L.Children, 'flat', 'Text', 'Floor only, never onto a lit wall (press, drag, let go)');
            % SV, December 9, 2026: I changed
            % hdr('4. MASK (paint black = never tracked)');
            % to this:  (v1.7.8, pick B: the mask is part of step 3, so no number of its own)
            S.hMask = hdr('MASK (paint black = never tracked)');
            %
            g = uigridlayout(L, [1 4]); g.Padding = [0 0 0 0]; g.ColumnSpacing = 4; g.BackgroundColor = pn;
            %
            % SV, November 13, 2026: I changed
            % S.bSquare = uibutton(g, 'state', 'Text', [char(9632) ' Square'], 'ValueChangedFcn', @(~, ~) app.setBrush('square'));
            % S.bCircle = uibutton(g, 'state', 'Text', [char(9679) ' Circle'], 'Value', true, 'ValueChangedFcn', @(~, ~) app.setBrush('circle'));
            % to this:
            % (v1.6.1: pressing Square / Circle starts the brush on the empty-box photo; pressing it
            % again goes back to the live picture)
            S.bSquare = uibutton(g, 'state', 'Text', [char(9632) ' Square'], 'ValueChangedFcn', @(s, ~) app.setBrush('square', s.Value));
            S.bCircle = uibutton(g, 'state', 'Text', [char(9679) ' Circle'], 'ValueChangedFcn', @(s, ~) app.setBrush('circle', s.Value));
            %
            S.bErase = uibutton(g, 'state', 'Text', 'Erase', 'ValueChangedFcn', @(s, ~) app.setBrushErase(s.Value));
            uibutton(g, 'Text', 'Clear', 'ButtonPushedFcn', @(~, ~) app.clearExclude());
            g = uigridlayout(L, [2 2]); g.RowHeight = {12, 18}; g.ColumnWidth = {'1x', 120}; g.RowSpacing = 0;
            g.Padding = [0 0 0 0]; g.BackgroundColor = pn;
            l = uilabel(g, 'Text', 'Brush size', 'FontSize', 10, 'FontColor', tx); l.Layout.Column = 1;
            S.bSizeV = uilabel(g, 'Text', '', 'FontSize', 10, 'FontColor', mu, 'HorizontalAlignment', 'right'); S.bSizeV.Layout.Column = 2;
            S.bSize = uislider(g, 'Limits', [5 200], 'Value', app.Brush.size, 'MajorTicks', [], 'MinorTicks', [], ...
                'ValueChangedFcn', @(src, ~) app.setBrushSize(src.Value));
            S.bSize.Layout.Row = 2; S.bSize.Layout.Column = [1 2];
            S.maskGrid = S.bSquare.Parent; S.brushGrid = S.bSize.Parent;   % SV, December 9, 2026: I added (v1.7.8: handles)
            % SV, November 13, 2026: I changed
            % S.calib = uibutton(L, 'state', 'Text', 'Calibrate: line along the 7 cm platform', ...
            %     'Tooltip', 'Click both ends of something of known length (the platform edge, 7 cm)', ...
            %     'ValueChangedFcn', @(s, ~) app.setTool(FCXD_SVv1.ifelse(s.Value, 'calib', 'brush')));
            % to this:
            % (v1.6.2: its own section; pressed again = back to the live picture)
            % SV, December 9, 2026: I changed
            % hdr('5. SCALE');
            % to this:  (v1.7.8, pick B: the scale comes first, Sam: "so the calibrate, then empty box pic, then ...")
            S.hScale = hdr('1. SCALE');
            %
            % SV, December 9, 2026: I changed
            % S.calib = uibutton(L, 'state', 'Text', 'Calibrate: drag along the 7 cm platform edge', ...
            %     'Tooltip', 'Drag along something of known length (the platform edge, 7 cm), or click both ends', ...
            %     'ValueChangedFcn', @(s, ~) app.setTool(FCXD_SVv1.ifelse(s.Value, 'calib', 'view')));
            % to this:
            % (v1.7.8: the scale is set per setup, not only in the FCXD box. On 2026-12-09 the 5th Flr rig ran an
            % OFT and an EZM with the FCXD box's scale still in force, which left the tracker unable to recover
            % the mouse after it lost it. The button now says that any known length works, and pressing it takes
            % a fresh picture so a ruler can be laid in the box)
            S.calib = uibutton(L, 'state', 'Text', 'Calibrate: drag along a known length', ...
                'Tooltip', ['Drag along anything whose real length you know, then type the cm: the 7 cm platform ' ...
                'edge in the FCXD box, or a ruler, the arena wall or the maze width in another setup. Pressing ' ...
                'it takes a fresh picture, so a ruler you lay in the box now is visible. Redo it whenever the ' ...
                'camera moves or the arena changes.'], ...
                'ValueChangedFcn', @(s, ~) app.setTool(FCXD_SVv1.ifelse(s.Value, 'calib', 'view')));
            %
            %
            S.calibInfo = uilabel(L, 'Text', '', 'FontSize', 10, 'FontColor', mu);
            S.test = uibutton(L, 'Text', 'Test 10 s', 'ButtonPushedFcn', @(~, ~) app.startTrkTest(10));
            S.testInfo = uilabel(L, 'Text', '', 'FontSize', 10, 'FontColor', mu);
            % SV, November 18, 2026: I added
            % (v1.6.8, Sam: "for ROI entries and exits, we need to be more stringent. i think they have to exit or enter
            % for at least 1sec for it to count as either"; pick: a setting, default 1 s, entries only). Two rows before
            % the note (which keeps the stretchy last row).
            rl = L.RowHeight; L.RowHeight = [rl(1:end - 1), {18, 26}, rl(end)];
            % SV, December 9, 2026: I changed
            % hdr('6. ROI ENTRIES');
            % to this:  (v1.7.8, pick B: same number, now a handle)
            S.hRoi = hdr('6. ROI ENTRIES');
            %
            g = uigridlayout(L, [1 3]); g.Padding = [0 0 0 0]; g.ColumnSpacing = 6; g.BackgroundColor = pn;
            g.ColumnWidth = {'fit', 64, '1x'};
            uilabel(g, 'Text', 'Count an entry or exit after', 'FontSize', 11, 'FontColor', tx);
            em = 1; if isstruct(app.P.trk) && isfield(app.P.trk, 'entryMinSec'), em = app.P.trk.entryMinSec; end
            S.entryMin = uispinner(g, 'Limits', [0 10], 'Step', 0.5, 'ValueDisplayFormat', '%.1f', ...
                'Value', em, 'Tooltip', ['The mouse must stay in (or out of) an ROI this long for ' ...
                'it to count as an entry (or exit). Shorter dips are ignored. Time in the ROI is not changed. 0 = count ' ...
                'every crossing (before v1.6.8).'], 'ValueChangedFcn', @(s, ~) app.setEntryMin(s.Value));
            uilabel(g, 'Text', 's in or out', 'FontSize', 11, 'FontColor', mu);
            %
            % SV, November 13, 2026: I changed
            % S.note = uilabel(L, 'Text', sprintf(['Then Run: dots + live numbers under the camera.\n' ...
            %     'Settings are kept for the next session (like the ROIs).']), ...
            %     'FontSize', 10, 'FontColor', mu, 'VerticalAlignment', 'top', 'WordWrap', 'on');
            % to this:  (v1.6.5, Sam: "confirm", not "run")
            S.note = uilabel(L, 'Text', sprintf(['Then Confirm: dots + live numbers under the camera.\n' ...
                'Settings are kept for the next session (like the ROIs).']), ...
                'FontSize', 10, 'FontColor', mu, 'VerticalAlignment', 'top', 'WordWrap', 'on');
            %
            % SV, December 9, 2026: I added
            % (v1.7.8, Sam 2026-12-09: "the settings should be organized in the order with which they are done. so the
            % calibrate, then empty box pic, then tracking area, then the 10sec auto test thing, then all the drag bard
            % ..., then the ROI entry count, then the confirm button". He picked layout B of
            % Graphics\Explainers - FCXD QuickTrack\quicktrack_panel_order_A_B (2026-12-09): two stage headings, Auto all
            % above the sliders it sets, Test 10 s at the end as the check, Confirm last. The controls above are built
            % as before; this pass only puts them in that order, adds what is new, and moves Confirm from the top bar.)
            S.roiGrid = S.entryMin.Parent;
            % (Sam: "can the scales be based on pixel size instead of cm so that i dont have to calibrate every time?"
            % Pick 1B: a saved setup per arena, picked here, see trkSetupPick)
            sr = uigridlayout(L, [1 2]); sr.Padding = [0 0 0 0]; sr.ColumnSpacing = 6; sr.BackgroundColor = pn;
            sr.ColumnWidth = {'fit', '1x'};
            uilabel(sr, 'Text', 'Setup', 'FontSize', 11, 'FontColor', tx);
            S.setupDD = uidropdown(sr, 'Items', {'FCXD box', FCXD_SVv1.NewSetupItem}, 'Value', 'FCXD box', ...
                'ValueChangedFcn', @(s, ~) app.trkSetupPick(s.Value));
            S.setupRow = sr;
            stg = @(txt) uilabel(L, 'Text', txt, 'FontColor', [0.47 0.86 1], 'FontSize', 10, 'FontWeight', 'bold');
            S.stage1 = stg('BEFORE THE MOUSE GOES IN');
            S.stage2 = stg('WITH THE MOUSE IN');
            S.hAuto = hdr('4. SET EVERYTHING FROM THE MOUSE');
            % (Sam: "could you make a button that auto-sets all the sliders for the best tracking based on 10 or 20sec
            % or however long of watching?" It presses the five Auto buttons at once, so it sets them the same way)
            S.autoAll = uibutton(L, 'Text', 'Auto all: watch 10 s and set everything', 'FontWeight', 'bold', ...
                'Tooltip', ['With the mouse in the box, watches it for 10 s and sets all five sliders below from what ' ...
                'it sees, the same way each slider''s own Auto does. Then check with Test 10 s at the end.'], ...
                'ButtonPushedFcn', @(~, ~) app.trkAutoAll());
            S.autoInfo = uilabel(L, 'Text', 'Mouse in the box, then press it. It sets the five sliders below.', ...
                'FontSize', 10, 'FontColor', mu, 'WordWrap', 'on', 'VerticalAlignment', 'top');
            % (Sam, EZM, 2026-12-09: "do i need to set an ROI for it to work? i dont get it". No: say so)
            S.roiNote = uilabel(L, 'Text', 'Tracking needs no ROIs. ROIs only score the zones.', ...
                'FontSize', 10, 'FontColor', mu);
            S.hCheck = hdr('7. CHECK, THEN FINISH');
            % (Sam: "is this what the 10sec button does?" It is not: it only measures. Its tooltip now says so)
            S.test.Tooltip = ['Watches 10 s with the settings as they are and says how much of the time the mouse was ' ...
                'tracked. It changes nothing. Auto all (step 4) is the button that sets the sliders.'];
            S.spacer = uilabel(L, 'Text', '');
            % Confirm leaves the top bar for the end of the steps; its column there closes up
            S.tabRun.Parent = L;
            S.tabRun.FontWeight = 'bold'; S.tabRun.BackgroundColor = [0.14 0.25 0.17]; S.tabRun.FontColor = [0.84 1 0.88];
            tg.ColumnWidth{2} = 0;
            order = {S.stage1, 20; S.hScale, 18; S.setupRow, 26; S.calib, 26; S.calibInfo, 16; ...
                     S.hEb, 18; S.eb, 26; S.ebRow, 64; S.ebInfo, 16; ...
                     S.hArea, 18; S.areaGrid, 26; S.areaNote, 16; S.hMask, 16; S.maskGrid, 26; S.brushGrid, 34; ...
                     S.stage2, 20; S.hAuto, 18; S.autoAll, 28; S.autoInfo, 28; S.hTune, 18};
            nms = fieldnames(S.sl);
            for k = 1:numel(nms), order(end + 1, :) = {S.sl.(nms{k}).grid, 36}; end %#ok<AGROW>
            order = [order; {S.hRoi, 18; S.roiGrid, 26; S.roiNote, 16; S.hCheck, 18; S.test, 26; S.testInfo, 16; ...
                     S.note, 30; S.tabRun, 30; S.spacer, '1x'}];
            order = order(~cellfun(@isempty, order(:, 1)), :);
            L.RowHeight = order(:, 2)';
            for k = 1:size(order, 1)
                order{k, 1}.Layout.Row = k; order{k, 1}.Layout.Column = 1;
            end
            for k = 1:numel(nms)                                   % trkHelp opens a slider's row by its number
                S.sl.(nms{k}).row = find(cellfun(@(h) isequal(h, S.sl.(nms{k}).grid), order(:, 1)), 1);
            end
            %
            R = uigridlayout(sg, [2 2]); R.Layout.Row = 2; R.Layout.Column = 2;
            R.RowHeight = {'0.34x', '1x'}; R.BackgroundColor = bg; R.Padding = [0 0 0 0]; R.RowSpacing = 6; R.ColumnSpacing = 6;
            S.raw = uiimage(R, 'ScaleMethod', 'fit'); S.raw.Layout.Row = 1; S.raw.Layout.Column = 1;
            S.fil = uiimage(R, 'ScaleMethod', 'fit'); S.fil.Layout.Row = 1; S.fil.Layout.Column = 2;
            % SV, November 13, 2026: I changed
            % S.res = uiimage(R, 'ScaleMethod', 'stretch'); S.res.Layout.Row = 2; S.res.Layout.Column = [1 2];
            % S.resPad = [0 0 768 1024];
            % S.cap = uilabel(sg, 'Text', ['small: raw camera  |  filter: red = mouse, blue = background, black = excluded' ...
            %     '      large: result, MidBack (green) + head (white); outline = brush'], 'FontColor', mu, 'FontSize', 10);
            % to this:
            % (v1.6.1, rig bug 2026-11-13 "the exclusion brush does nothing": the large view is now an
            % axes, like the Run tab's ROI view, which takes the mouse on the rig. The pointer position
            % comes from the click itself (IntersectionPoint), else the axes' CurrentPoint. Drawing
            % tools show the empty-box photo (a still) with the black paint; the brush outline is the
            % cursor, drawn as lines so it follows the pointer without redrawing the picture)
            cw = app.U.camImg.XData(2); ch = app.U.camImg.YData(2);
            ax = uiaxes(R); ax.Layout.Row = 2; ax.Layout.Column = [1 2];
            ax.Color = bg; try ax.BackgroundColor = bg; catch, end
            ax.XColor = 'none'; ax.YColor = 'none'; ax.XTick = []; ax.YTick = [];
            ax.YDir = 'reverse'; ax.DataAspectRatio = [1 1 1];
            try ax.Toolbar.Visible = 'off'; catch, end
            try disableDefaultInteractivity(ax); catch, end
            colormap(ax, gray(256));
            hold(ax, 'on');
            S.resImg = image(ax, 'CData', zeros(ch, cw, 'uint8'), 'XData', [1 cw], 'YData', [1 ch], ...
                'CDataMapping', 'scaled');
            nh = {'HitTest', 'off', 'PickableParts', 'none'};
            S.resArea = line(ax, NaN, NaN, 'Color', C.tone / 255, 'LineWidth', 2, nh{:});
            S.resPts = line(ax, NaN, NaN, 'Color', C.tone / 255, 'LineWidth', 2, 'Marker', 'o', 'MarkerSize', 5, nh{:});
            S.resCur0 = line(ax, NaN, NaN, 'Color', [0 0 0], 'LineWidth', 3, nh{:});
            S.resCur = line(ax, NaN, NaN, 'Color', [1 1 1], 'LineWidth', 1.5, nh{:});
            % SV, December 9, 2026: I added
            % (v1.7.8, pick 3B) why the biggest dark shape is orange, readable, beside it in the large view (the
            % filter thumbnail is too small for its own label)
            S.resWhy = text(ax, NaN, NaN, '', 'Color', [1 0.84 0.54], 'FontName', 'Segoe UI Semibold', 'FontSize', 11, ...
                'BackgroundColor', C.panel / 255, 'EdgeColor', [1 0.62 0.23], 'Margin', 3, ...
                'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', nh{:});
            %
            hold(ax, 'off');
            ax.CLim = [0 255]; ax.XLim = [0.5 cw + 0.5]; ax.YLim = [0.5 ch + 0.5];
            S.resAx = ax;
            % SV, December 9, 2026: I changed
            % S.capLive = ['small: raw camera  |  filter: red = mouse, blue = background, black = excluded' ...
            %     '      large: result, MidBack (green) + head (white)'];
            % to this:  (v1.7.8, pick B: red only for what the tracker took)
            S.capLive = ['small: raw camera  |  filter: red = tracked, orange = dark but not tracked, black = excluded' ...
                '      large: result, MidBack (green) + head (white)'];
            %
            S.cap = uilabel(sg, 'Text', S.capLive, 'FontColor', mu, 'FontSize', 10);
            %
            S.cap.Layout.Row = 3; S.cap.Layout.Column = [1 2];
            app.U.setup = S;
        end

        function tf = setupVisible(app)
            tf = isfield(app.U, 'setupGrid') && isvalid(app.U.setupGrid) && strcmp(app.U.setupGrid.Visible, 'on');
        end

        function showTrackingSetup(app, on)
            % Setup (pick C) <-> Run view of the Run tab
            if ~isfield(app.U, 'setupGrid'), return; end
            % SV, November 13, 2026: I changed
            % if on && app.Running, return; end
            % to this:
            % (v1.6.5, Sam: "it would also be helpful if i could paint exclusion zones for QuickTrack while the
            % experiment is live. sometimes i notice there is a weird spot that the tracking gets fixated on".
            % While recording: only the MASK brush, on the empty-box photo; the camera and the session's
            % track are left alone; the tracker uses the new mask from the next picture on)
            live = on && app.Running;
            %
            app.U.setupGrid.Visible = FCXD_SVv1.ifelse(on, 'on', 'off');
            app.U.liveGrid.Visible = FCXD_SVv1.ifelse(on, 'off', 'on');
            if on
                app.U.midTabs.SelectedTab = app.U.liveTab;
                % SV, November 17, 2026: I changed
                % app.U.setup.tabSetup.Value = true; app.U.setup.tabRun.Value = false;
                % to this:  (v1.6.7: Setup became the Back button, which has no Value)
                app.U.setup.tabRun.Value = false;
                %
                % SV, November 13, 2026: I changed
                % app.Fig.WindowButtonDownFcn = @(~, ~) app.setupMouse('down');
                % app.Fig.WindowButtonMotionFcn = @(~, ~) app.setupMouse('move');
                % app.Fig.WindowButtonUpFcn = @(~, ~) app.setupMouse('up');
                % to this:
                % (v1.6.1: the event says where the pointer hit the picture)
                app.Fig.WindowButtonDownFcn = @(~, e) app.setupMouse('down', e);
                app.Fig.WindowButtonMotionFcn = @(~, e) app.setupMouse('move', e);
                app.Fig.WindowButtonUpFcn = @(~, e) app.setupMouse('up', e);
                %
                app.syncSetupControls();
                app.setupLive(live);   % SV, November 13, 2026: I added (v1.6.5)
                % SV, November 13, 2026: I changed
                % if ~isempty(app.Live) && app.Live.HasBg, app.Live.reset(); end
                % to this:  (v1.6.5: never during a recording, the session's track)
                if ~live && ~isempty(app.Live) && app.Live.HasBg, app.Live.reset(); end
                %
                try
                    % SV, November 13, 2026: I added  (v1.6.5: no camera calls while recording)
                    if live, error('fcxd:liveMask', 'skip'); end
                    %
                    % SV, November 21, 2026: I changed
                    % if ~app.Simulate, app.H.cam.connect(); app.H.cam.previewIdle(); end
                    % img = app.H.cam.snapshot();                 % first picture right away
                    % app.SetupT = uint64(0);
                    % app.onCamFrames(img(:, :, 1), 0, NaN, false);
                    % to this:  (v1.7.3, Re-track Watch: the watched video's frame instead of the camera)
                    if app.watchSetupOn()
                        app.watchSetupFeed();
                    else
                        if ~app.Simulate, app.H.cam.connect(); app.H.cam.previewIdle(); end
                        img = app.H.cam.snapshot();                 % first picture right away
                        app.SetupT = uint64(0);
                        app.onCamFrames(img(:, :, 1), 0, NaN, false);
                    end
                    %
                catch e
                    % SV, November 13, 2026: I changed
                    % app.logMsg(['Tracking setup: camera: ' e.message]);
                    % to this:  (v1.6.5: not the live-mask skip)
                    if ~strcmp(e.identifier, 'fcxd:liveMask'), app.logMsg(['QuickTrack setup: camera: ' e.message]); end
                    %
                end
                if live, app.setBrush('circle', true); end   % SV, November 13, 2026: I added (v1.6.5: the brush, ready)
            else
                app.Fig.WindowButtonDownFcn = ''; app.Fig.WindowButtonMotionFcn = ''; app.Fig.WindowButtonUpFcn = '';
                app.setupLive(false);   % SV, November 13, 2026: I added (v1.6.5)
                % SV, November 13, 2026: I changed
                % app.setTool('brush');
                % to this:
                app.setTool('view');
                try app.Fig.Pointer = 'arrow'; catch, end
                %
                if ~isempty(app.Live) && app.Live.HasBg && ~app.Running, app.Live.reset(); end
                % SV, November 21, 2026: I added
                % (v1.7.3, Re-track Watch: Back from setup on a watched video. Here, after the preview tracker's reset
                % above and before the save below: the rig's own settings are put back first, so the save writes them
                % as they were, and the watched track is never reset)
                if app.watchSetupOn(), app.watchSetupClosed(); end
                %
                app.saveSettings();
                app.updateTiles(true);
            end
        end

        function syncSetupControls(app)
            if ~isfield(app.U, 'setup') || isempty(app.Live) || ~isvalid(app.Live), return; end
            S = app.U.setup; T = app.P.trk; L = app.Live;
            % SV, November 13, 2026: I changed
            % fmt = struct('K', @(v) sprintf('%.1f noise SD', v), 'RelContrast', @(v) sprintf('%.0f%% of background', 100 * v), ...
            %     'MinArea', @(v) sprintf('%.0f px%s', v, char(178)), 'MaxJump', @(v) sprintf('%.0f px / frame', v), ...
            %     'SmoothWin', @(v) sprintf('%.0f frames', v));
            % to this:
            % (v1.6.5, Sam's pick B: real units, from the calibration; before it px "(not calibrated)". The
            % Threshold shows the drop really used: max(K x camera noise, the slider))
            pxcm = T.pxPerCmCam * 640 / 1024; fps = L.Fps; cal = logical(T.calibrated); sq = char(178);
            thr = L.thresholdUsed();
            fmt = struct();
            fmt.MinContrast = @(v) FCXD_SVv1.ifelse(thr > v + 0.5, sprintf('%.0f grey levels (camera noise)', thr), ...
                sprintf('%.0f grey levels', v));
            fmt.RelContrast = @(v) sprintf('%.0f%% of floor', 100 * v);
            fmt.MinArea = @(v) FCXD_SVv1.ifelse(cal, sprintf('%.1f cm%s', v / pxcm ^ 2, sq), sprintf('%.0f px%s (not calibrated)', v, sq));
            fmt.MaxJump = @(v) FCXD_SVv1.ifelse(cal, sprintf('%.0f cm/s', v / pxcm * fps), sprintf('%.0f px / frame (not calibrated)', v));
            fmt.SmoothWin = @(v) sprintf('%.2f s (%.0f frames)', v / fps, v);
            %
            for f = fieldnames(S.sl)'
                s = S.sl.(f{1});
                % SV, November 18, 2026: I changed
                % s.s.Value = min(max(T.(f{1}), s.s.Limits(1)), s.s.Limits(2));
                % to this:
                % (v1.6.8: a value outside the range (Auto, saved settings) or at an end moves the range, so the
                % slider never sits pinned at an end; see buildSetupView)
                v = T.(f{1});
                lim = FcxdLiveTracker.sliderRecentre(f{1}, v, s.s.Limits);
                if ~isequal(lim, s.s.Limits)
                    s.s.Limits = [min(lim(1), s.s.Limits(1)), max(lim(2), s.s.Limits(2))];   % (holds old and new value)
                    s.s.Value = min(max(v, lim(1)), lim(2));
                    s.s.Limits = lim;
                end
                s.s.Value = min(max(v, s.s.Limits(1)), s.s.Limits(2));
                %
                s.v.Text = fmt.(f{1})(T.(f{1}));
            end
            S.bSizeV.Text = sprintf('%.0f px', app.Brush.size);
            if L.HasBg
                S.ebInfo.Text = sprintf('background %s, camera noise %.1f', datestrSafe(T.bgTime), L.P.sigma);
                if ~isempty(app.EmptyBox), S.ebThumb.ImageSource = repmat(app.EmptyBox.img(1:6:end, 1:6:end), 1, 1, 3); end
            else
                S.ebInfo.Text = 'no background yet: take it with the box empty';
            end
            if T.calibrated
                S.calibInfo.Text = sprintf('%.1f px/cm in the .mp4 %s %s', T.pxPerCmCam * 640 / 1024, char(183), T.calibratedAt);
                S.calibInfo.FontColor = [0.55 0.85 0.6];
            else
                S.calibInfo.Text = 'not calibrated: 18 px/cm assumed';
                Cp = fcxd_palette(); S.calibInfo.FontColor = Cp.muted / 255;
            end
            function s = datestrSafe(x)
                if isempty(x), s = 'taken'; else, s = ['from ' x(max(1, end - 7):end - 3)]; end
            end
        end

        function trkSlider(app, name, v)
            % SV, November 13, 2026: I changed
            % if any(strcmp(name, {'MinArea', 'MaxJump', 'SmoothWin'})), v = round(v); end
            % to this:  (v1.6.5: Threshold = whole grey levels)
            if any(strcmp(name, {'MinContrast', 'MinArea', 'MaxJump', 'SmoothWin'})), v = round(v); end
            %
            % SV, December 9, 2026: I added
            % (v1.7.8) the tracking settings are now in the log. On 2026-12-09 the 5th Flr rig recorded a session
            % at "mouse tracked 0%" because Min size was far too big, and the log never recorded what it was or
            % where the value came from, so it could not be read back afterwards. Only real changes are logged,
            % so dragging a slider does not fill the log.
            old = NaN; if isfield(app.P.trk, name), old = app.P.trk.(name); end
            if ~isequaln(old, v)
                src = 'set by hand'; if app.TrkAutoSetting, src = 'Auto'; end
                try
                    app.logMsg(sprintf('Tracking setting %s: %s (%s).', name, app.trkValueText(name, v), src));
                catch
                    app.logMsg(sprintf('Tracking setting %s: %g (%s).', name, v, src));
                end
            end
            %
            app.P.trk.(name) = v;
            app.Live.setOption(name, v);
            app.syncSetupControls();
            app.rerenderSetup();
        end

        % SV, December 9, 2026: I added
        % (v1.7.8, Sam 2026-12-09: "a - and one end and a + at the other end so you can change it unit by unit".
        % One press = one step. The steps were in the layout picture he picked (B) and he left them: Threshold 1
        % grey level, Animal filter 0.01, Min size 0.1 cm2, Max speed 5 cm/s, Smoothing 1 frame. Min size and Max
        % speed are stored in px, so their step follows the scale; never less than 1 px)
        function trkNudge(app, nm, dir)
            L = app.Live; T = app.P.trk;
            v = L.O.(nm);
            pxcm = T.pxPerCmCam * 640 / 1024;
            fps = 50; try fps = L.Fps; catch, end
            switch nm
                case 'MinContrast', st = 1;
                case 'RelContrast', st = 0.01;
                case 'MinArea',     st = max(1, 0.1 * pxcm ^ 2);
                case 'MaxJump',     st = max(1, 5 * pxcm / fps);
                case 'SmoothWin',   st = 1;
                otherwise,          st = 1;
            end
            v = v + dir * st;
            lim = FcxdLiveTracker.sliderLimits();
            if isfield(lim, nm), v = min(max(v, lim.(nm)(1)), lim.(nm)(2)); end
            if strcmp(nm, 'RelContrast'), v = round(v * 100) / 100; end
            app.trkSlider(nm, v);
        end

        % SV, December 9, 2026: I added
        % (v1.7.8, Sam: "... (same with the volume baar)") the volume's - and +, 5% a press, kept within 0-100%
        function volNudge(app, d)
            v = min(100, max(0, round(app.P.volume + d)));
            app.U.volSlider.Value = v;
            app.U.volLabel.Text = sprintf('Volume %d%%', v);
            app.setP('volume', v);
        end

        % SV, December 9, 2026: I added
        % (v1.7.8, Sam 2026-12-09: "could you make a button that auto-sets all the sliders for the best tracking
        % based on 10 or 20sec or however long of watching?" It presses the five Auto buttons. Max speed and
        % Smoothing are set at once from the scale and the frame rate; the other three share one 10 s look at the
        % mouse, as Autos pressed together always have)
        function trkAutoAll(app)
            for nm = {'MaxJump', 'SmoothWin', 'MinContrast', 'RelContrast', 'MinArea'}
                app.trkAuto(nm{1});
            end
            if isfield(app.U, 'setup') && isfield(app.U.setup, 'autoInfo')
                if app.AutoLook.active
                    app.U.setup.autoInfo.Text = 'Watching the mouse for 10 s...';
                elseif ~app.Live.HasBg
                    app.U.setup.autoInfo.Text = 'Take the empty box photo first (step 2), then put the mouse in.';
                else
                    app.U.setup.autoInfo.Text = 'Set from the look of the last minute. Check with Test 10 s.';
                end
            end
        end

        % SV, December 9, 2026: I added
        % (v1.7.8) one slider's value for the log, in the units the panel shows when the scale is known, and in
        % raw units when it is not. Written out here rather than reusing syncSetupControls' formats, to leave
        % that working code alone. Min size also keeps its raw px, which is what a bug report needs.
        function s = trkValueText(app, name, v)
            T = app.P.trk; sq = char(178);
            pxcm = T.pxPerCmCam * 640 / 1024;
            cal = isfield(T, 'calibrated') && T.calibrated && pxcm > 0;
            switch name
                case 'MinArea'
                    if cal, s = sprintf('%.1f cm%s (%g px%s)', v / pxcm ^ 2, sq, v, sq);
                    else,   s = sprintf('%g px%s (not calibrated)', v, sq);
                    end
                case 'MaxJump'
                    fps = 50; try fps = app.Live.Fps; catch, end
                    if cal, s = sprintf('%.0f cm/s', v / pxcm * fps);
                    else,   s = sprintf('%g px per frame (not calibrated)', v);
                    end
                case 'SmoothWin',   s = sprintf('%g frames', v);
                case 'MinContrast', s = sprintf('%g grey levels', v);
                case 'RelContrast', s = sprintf('%.0f%% of the background', 100 * v);
                otherwise,          s = sprintf('%g', v);
            end
        end

        % SV, November 13, 2026: I added
        % ------------------------------------------------ slider "?" and Auto (v1.6.5, Sam's pick B)
        function trkHelp(app, nm, msg, col)
            % "?": opens nm's explanation under its slider and closes any other; pressed again = closed.
            % msg (Auto's result or a problem) opens it with that text instead; col = its colour (0-1)
            if ~isfield(app.U, 'setup'), return; end
            S = app.U.setup; C = fcxd_palette();
            open = nargin > 2 || ~strcmp(app.TrkHelpOpen, nm);
            for f = fieldnames(S.sl)'
                s = S.sl.(f{1});
                on = open && strcmp(f{1}, nm);
                s.help.Visible = FCXD_SVv1.ifelse(on, 'on', 'off');
                rh = s.grid.RowHeight; rh{3} = FCXD_SVv1.ifelse(on, 80, 0); s.grid.RowHeight = rh;
                s.q.BackgroundColor = FCXD_SVv1.ifelse(on, C.poke / 255, C.border / 255);
                Lg = s.grid.Parent; rl = Lg.RowHeight; rl{s.row} = 36 + on * 82; Lg.RowHeight = rl;
            end
            s = S.sl.(nm);
            if nargin > 2
                s.help.Text = msg;
                if nargin < 4, col = C.text / 255; end
                s.help.FontColor = col;
            else
                s.help.Text = FCXD_SVv1.trkHelpText(nm); s.help.FontColor = C.text / 255;
            end
            app.TrkHelpOpen = FCXD_SVv1.ifelse(open, nm, '');
        end

        function trkAuto(app, nm)
            % Auto: Max speed and Smoothing at once from the scale and the frame rate; Threshold, Animal
            % filter and Min size from 10 s of the live picture with the mouse in (FcxdLiveTracker.autoLook).
            % Autos pressed within a minute share one look
            L = app.Live; T = app.P.trk; amber = [0.96 0.66 0.20];
            pxcm = T.pxPerCmCam * 640 / 1024;
            if any(strcmp(nm, {'MaxJump', 'SmoothWin'}))
                [v, why] = FcxdLiveTracker.autoValue(nm, struct(), pxcm, L.Fps);
                app.TrkAutoSetting = true;      % SV, December 9, 2026: I added (v1.7.8: the log says Auto)
                app.trkSlider(nm, v);
                app.TrkAutoSetting = false;
                app.trkHelp(nm, sprintf('Auto: %s (%s).', app.U.setup.sl.(nm).v.Text, why));
                return;
            end
            if ~L.HasBg
                app.trkHelp(nm, 'Take the empty box photo first (Confirm ROIs, box empty), then put the mouse in and press Auto.', amber);
                return;
            end
            A = app.AutoLook;
            if ~isempty(A.result) && ~isempty(A.doneAt) && toc(A.doneAt) < 60
                app.trkAutoApply(nm, A.result); return;
            end
            if A.active
                if ~any(strcmp(A.want, nm)), A.want{end + 1} = nm; end
                app.AutoLook = A; app.trkAutoButtons(); return;
            end
            app.AutoLook = struct('active', true, 't0', tic, 'frames', zeros(0, 0, 0, 'uint8'), 'nextT', 0, ...
                'want', {{nm}}, 'result', [], 'doneAt', []);
            app.trkAutoButtons();
            try
                if ~isempty(app.AutoTimer) && isvalid(app.AutoTimer), stop(app.AutoTimer); delete(app.AutoTimer); end
                app.AutoTimer = timer('StartDelay', 11, 'TimerFcn', @(~, ~) app.trkAutoFinish(), ...
                    'Name', 'FCXD_SVv1 Auto look');
                start(app.AutoTimer);
            catch
            end
        end

        % SV, December 9, 2026: I added
        % (v1.7.8, the 5th Flr rig on 2026-12-09: a 15 minute OFT session recorded with "mouse tracked 0%", and
        % a 15 minute EZM with 1%. In both, Min size was far bigger than the mouse in that arena, and in the EZM
        % the scale was still the FCXD box's, which left the tracker unable to find the mouse again once it lost
        % it. Nothing warned him. Sam: "thats a HUGE problem".
        % This looks at one picture with the settings exactly as they are, and says whether the mouse can be
        % tracked at all. Read-only: the live tracker's own state is not touched.)
        function R = trkLookNow(app)
            R = struct('ok', true, 'nCand', 0, 'areaPx', NaN, 'areaCm', NaN, 'msg', '', 'title', '');
            L = app.Live;
            if isempty(L) || ~isvalid(L) || ~L.HasBg, return; end
            img = app.H.cam.snapshot();
            img = img(:, :, 1);
            fr = reshape(img, size(img, 1), size(img, 2), 1, 1);
            [S, Smax] = L.F.prepFrames(fr, L.P);
            [M, ~, ~, BW] = L.F.processStack(S, L.P, false, Smax);
            R.nCand = M(1, 1);
            cc = bwconncomp(BW(:, :, 1), 8);
            bigWork = 0;
            if cc.NumObjects > 0, bigWork = max(cellfun(@numel, cc.PixelIdxList)); end
            pxs2 = 1;                                     % work px^2 -> .mp4 px^2
            if L.P.minArea > 0, pxs2 = L.O.MinArea / L.P.minArea; end
            R.areaPx = bigWork * pxs2;
            pxcm = app.P.trk.pxPerCmCam * 640 / 1024;
            R.areaCm = R.areaPx / max(pxcm, eps) ^ 2;
            sq = char(178);
            if bigWork == 0
                R.ok = false; R.title = 'Nothing to track';
                R.msg = ['Nothing in the box stands out from the empty box photo, so there is nothing to track. ' ...
                    'Is the mouse in? Is the empty box photo the one for this setup (take it again if the camera ' ...
                    'or the arena moved)?'];
            elseif R.nCand == 0
                R.ok = false; R.title = 'The mouse is too small for "Min size"';
                R.msg = sprintf(['The biggest thing in the box is %.0f px%s (%.1f cm%s), and "Min size" is set to ' ...
                    '%.0f px%s (%.1f cm%s). Everything is being thrown away for being too small, so this session ' ...
                    'would record with the mouse tracked 0%%.\n\nPut the mouse in the box and press Auto next to ' ...
                    'Min size, then check the dots follow it before you launch.'], R.areaPx, sq, R.areaCm, sq, ...
                    L.O.MinArea, sq, L.O.MinArea / max(pxcm, eps) ^ 2, sq);
            elseif R.areaCm < L.PlausAreaCm2
                % it tracks now, but the rules that find the mouse again after a loss are out of reach
                R.ok = false; R.title = 'The scale looks wrong for this arena';
                R.msg = sprintf(['The mouse measures %.1f cm%s at the current scale (%.1f px/cm), which is smaller ' ...
                    'than a mouse really is. Tracking may start, but once the tracker loses the mouse it will not ' ...
                    'be able to find it again, and the session can end with almost nothing tracked.\n\nPress ' ...
                    '"Calibrate: drag along a known length", drag along something you can measure in this arena ' ...
                    'and type its length in cm. Then press Auto next to Min size again.'], R.areaCm, sq, pxcm);
            end
        end
        %

        function trkAutoFrame(app, fr)
            % one picture every 0.5 s for 10 s (20 pictures), then the look is worked out
            A = app.AutoLook;
            if ~A.active, return; end
            el = toc(A.t0);
            if el >= A.nextT && size(A.frames, 3) < 20
                if isempty(A.frames), A.frames = fr; else, A.frames(:, :, end + 1) = fr; end
                A.nextT = A.nextT + 0.5;
            end
            app.AutoLook = A;
            if el >= 10, app.trkAutoFinish(); end
        end

        function trkAutoFinish(app)
            A = app.AutoLook;
            if ~A.active, return; end
            A.active = false; app.AutoLook = A;
            try
                if ~isempty(app.AutoTimer) && isvalid(app.AutoTimer), stop(app.AutoTimer); delete(app.AutoTimer); end
            catch
            end
            app.AutoTimer = [];
            R = app.Live.autoLook(A.frames);
            A.result = R; A.doneAt = tic; A.frames = zeros(0, 0, 0, 'uint8');
            app.AutoLook = A;
            app.trkAutoButtons();
            for k = 1:numel(A.want), app.trkAutoApply(A.want{k}, R); end
            app.logMsg(sprintf('Auto look: mouse in %d of %d pictures, %.0f grey levels darker than the floor (%.0f), %.0f px%s.', ...
                R.found, R.n, R.dark, R.floor, R.area, char(178)));
            % SV, December 9, 2026: I added  (v1.7.8: the size rules follow the mouse when it measures too small, see
            % FcxdLiveTracker.MouseScale; kept with the setup in use)
            if R.n > 0 && R.found >= max(3, 0.5 * R.n)
                app.P.trk.mousePx2 = R.area;
                app.applyMouseScale(true);
            end
            %
            % SV, December 9, 2026: I added  (v1.7.8: Auto all's line says what the look found, see trkAutoAll)
            if isfield(app.U, 'setup') && isfield(app.U.setup, 'autoInfo')
                if R.n > 0 && R.found >= max(3, 0.5 * R.n)
                    app.U.setup.autoInfo.Text = sprintf('Set from the mouse at %s (seen in %d of %d pictures). Check with Test 10 s.', ...
                        datestr(now, 'HH:MM'), R.found, R.n);
                else
                    app.U.setup.autoInfo.Text = 'No mouse found. Put the mouse in the box, then press Auto all again.';
                end
            end
            %
        end

        function trkAutoApply(app, nm, R)
            amber = [0.96 0.66 0.20];
            if R.n == 0
                app.trkHelp(nm, 'No camera picture came in. Open the live picture (Preview), then press Auto.', amber); return;
            end
            if R.found < max(3, 0.5 * R.n)
                app.trkHelp(nm, 'No mouse found. Put the mouse in, then press Auto.', amber); return;
            end
            T = app.P.trk;
            [v, why] = FcxdLiveTracker.autoValue(nm, R, T.pxPerCmCam * 640 / 1024, app.Live.Fps);
            % SV, December 9, 2026: I added  (v1.7.8) so the log says the value came from Auto, not by hand
            app.TrkAutoSetting = true;
            app.trkSlider(nm, v);
            app.TrkAutoSetting = false;
            %
            app.trkHelp(nm, sprintf('Auto: %s (%s; mouse seen in %d of %d pictures).', ...
                app.U.setup.sl.(nm).v.Text, why, R.found, R.n));
        end

        function trkAutoButtons(app)
            % "10 s..." on the Auto buttons waiting for the look
            if ~isfield(app.U, 'setup'), return; end
            A = app.AutoLook;
            for f = fieldnames(app.U.setup.sl)'
                b = app.U.setup.sl.(f{1}).auto;
                if A.active && any(strcmp(A.want, f{1}))
                    b.Text = ['10 s' char(8230)]; b.Tooltip = 'watching 10 s of the live picture';
                else
                    b.Text = 'Auto'; b.Tooltip = '';
                end
            end
        end
        %

        % SV, November 13, 2026: I changed
        % function setTool(app, tool)
        %     B = app.Brush; B.tool = tool; B.pts = zeros(0, 2); app.Brush = B;
        %     if isfield(app.U, 'setup')
        %         app.U.setup.area.Value = strcmp(tool, 'area');
        %         app.U.setup.calib.Value = strcmp(tool, 'calib');
        %     end
        %     app.rerenderSetup();
        % end
        % function setBrush(app, shape)
        %     app.Brush.mode = shape; app.Brush.tool = 'brush';
        %     if isfield(app.U, 'setup')
        %         app.U.setup.bSquare.Value = strcmp(shape, 'square'); app.U.setup.bCircle.Value = strcmp(shape, 'circle');
        %         app.U.setup.area.Value = false; app.U.setup.calib.Value = false;
        %     end
        % end
        % function setBrushErase(app, on)
        %     app.Brush.erase = logical(on); app.Brush.tool = 'brush';
        % end
        % function setBrushSize(app, v)
        %     app.Brush.size = round(v);
        %     if isfield(app.U, 'setup'), app.U.setup.bSizeV.Text = sprintf('%.0f px', app.Brush.size); end
        % end
        % function [xy, inside] = setupPoint(app)
        %     % the mouse pointer in camera px of the large Setup view (padded + stretched picture)
        %     S = app.U.setup; p = getpixelposition(S.res, true); cp = app.Fig.CurrentPoint;
        %     pad = S.resPad;     % [rows above, cols left, h, w] of the picture sent
        %     ix = (cp(1) - p(1)) / p(3) * pad(4) + 0.5;
        %     iy = (p(2) + p(4) - cp(2)) / p(4) * pad(3) + 0.5;
        %     xy = [ix - pad(2), iy - pad(1)];
        %     L = app.Live;
        %     inside = cp(1) >= p(1) && cp(1) <= p(1) + p(3) && cp(2) >= p(2) && cp(2) <= p(2) + p(4) && ...
        %         xy(1) >= 1 && xy(2) >= 1 && xy(1) <= L.CamSize(1) && xy(2) <= L.CamSize(2);
        % end
        % function setupMouse(app, kind)
        %     if ~app.setupVisible(), return; end
        %     [xy, inside] = app.setupPoint();
        %     B = app.Brush;
        %     switch kind
        %         case 'down'
        %             if ~inside, return; end
        %             B.down = true; app.Brush = B;
        %             switch B.tool
        %                 case 'brush', app.paintAt(xy);
        %                 case 'area'
        %                     if strcmp(app.Fig.SelectionType, 'open') && size(B.pts, 1) >= 3
        %                         app.finishArea(B.pts);
        %                     elseif size(B.pts, 1) >= 3 && hypot(xy(1) - B.pts(1, 1), xy(2) - B.pts(1, 2)) < 15
        %                         app.finishArea(B.pts);
        %                     else
        %                         app.Brush.pts(end + 1, :) = xy;
        %                     end
        %                 case 'calib'
        %                     app.Brush.pts(end + 1, :) = xy;
        %                     if size(app.Brush.pts, 1) >= 2
        %                         p2 = app.Brush.pts; app.calibrateLine(p2(1, :), p2(2, :));
        %                     end
        %             end
        %         case 'move'
        %             if inside, B.cursor = xy; else, B.cursor = [NaN NaN]; end
        %             app.Brush = B;
        %             if B.down && strcmp(B.tool, 'brush') && inside, app.paintAt(xy); end
        %         case 'up'
        %             if B.down && strcmp(B.tool, 'brush'), app.saveExclude(); end
        %             B.down = false; app.Brush = B;
        %     end
        %     app.rerenderSetup();
        % end
        % function paintAt(app, xy)
        %     % the brush: paint (or erase) a square / circle of the brush size, camera px
        %     L = app.Live; cw = L.CamSize(1); ch = L.CamSize(2);
        %     ex = L.Exclude; if isempty(ex), ex = false(ch, cw); end
        %     r = app.Brush.size / 2;
        %     ys = max(1, floor(xy(2) - r)):min(ch, ceil(xy(2) + r)); xs = max(1, floor(xy(1) - r)):min(cw, ceil(xy(1) + r));
        %     if isempty(ys) || isempty(xs), return; end
        %     [Xs, Ys] = meshgrid(xs, ys);
        %     if strcmp(app.Brush.mode, 'circle'), m = (Xs - xy(1)) .^ 2 + (Ys - xy(2)) .^ 2 <= r ^ 2; else, m = true(size(Xs)); end
        %     if app.Brush.erase, ex(ys, xs) = ex(ys, xs) & ~m; else, ex(ys, xs) = ex(ys, xs) | m; end
        %     L.setExclude(ex);
        % end
        % to this:
        % (v1.6.1, rig bug 2026-11-13 "the exclusion brush does nothing", and Sam: paint on the
        % empty-box photo with the cursor the shape and size of the brush; BIOBSERVE: the cursor is the
        % tool, press-drag-release draws. Tool 'view' = the live result; 'brush' / 'area' / 'calib' draw
        % on the empty-box photo, a still. The pointer comes from the event, else the axes.)
        function setTool(app, tool)
            B = app.Brush; B.tool = tool; B.pts = zeros(0, 2); B.p0 = [NaN NaN]; B.down = false;
            if strcmp(tool, 'brush') && ~isempty(app.Live) && isvalid(app.Live)
                L = app.Live; B.ex = L.Exclude;
                if isempty(B.ex), B.ex = false(L.CamSize(2), L.CamSize(1)); end
            end
            if ~strcmp(tool, 'brush'), B.erase = false; end
            app.Brush = B;
            % SV, December 9, 2026: I added
            % (v1.7.8, Sam at the rig 2026-12-09: "thats not goigng to work bc you can see i laid a ruler down on
            % the upper left feed, but the main feed that i draw on doesnt have it". Calibrate drew on the
            % empty-box photo, taken before the ruler was there. It now takes a fresh picture when pressed, so
            % anything laid in the box to measure against is visible to drag along. The empty-box photo itself is
            % not touched, so the background the tracker uses stays clean.)
            if strcmp(tool, 'calib')
                try
                    app.CalibFrame = app.H.cam.snapshot();
                catch e
                    app.CalibFrame = [];
                    app.logMsg(['Calibrate: could not take a fresh picture, using the empty-box photo. ' e.message]);
                end
            else
                app.CalibFrame = [];
            end
            %
            if isfield(app.U, 'setup')
                S = app.U.setup;
                % SV, November 13, 2026: I changed
                % S.area.Value = strcmp(tool, 'area');
                % to this:
                % (v1.6.2, pick C: the tracking area is a dragged rectangle or ellipse)
                S.areaRect.Value = strcmp(tool, 'areaRect');
                S.areaEll.Value = strcmp(tool, 'areaEll');
                %
                if isfield(S, 'areaEdit'), S.areaEdit.Value = strcmp(tool, 'areaEdit'); end   % SV, November 13, 2026: I added (v1.6.5)
                S.calib.Value = strcmp(tool, 'calib');
                S.bSquare.Value = strcmp(tool, 'brush') && strcmp(B.mode, 'square');
                S.bCircle.Value = strcmp(tool, 'brush') && strcmp(B.mode, 'circle');
                S.bErase.Value = B.erase;
            end
            app.rerenderSetup();
        end

        function setBrush(app, shape, on)
            % Square / Circle: paint with that shape on the empty-box photo; pressed again = live picture
            if nargin < 3, on = true; end
            app.Brush.mode = shape;
            if on, app.setTool('brush'); else, app.setTool('view'); end
        end

        function setBrushErase(app, on)
            app.Brush.erase = logical(on);
            if on && ~strcmp(app.Brush.tool, 'brush'), app.setTool('brush'); app.Brush.erase = true; end
            if isfield(app.U, 'setup'), app.U.setup.bErase.Value = app.Brush.erase; end
            app.drawOverlays(); app.setupCaption();
        end

        % SV, November 18, 2026: I added
        function setEntryMin(app, v)
            % (v1.6.8) QuickTrack setup > 6. ROI ENTRIES: in or out at least v s for an entry/exit to count
            v = max(0, double(v));
            app.P.trk.entryMinSec = v;
            if ~isempty(app.Live), app.Live.EntryMinSec = v; end
            app.logMsg(sprintf('ROI entries: an entry or exit counts after %.1f s in or out.', v));
            app.saveSettings();
        end
        %

        function setBrushSize(app, v)
            app.Brush.size = round(v);
            if isfield(app.U, 'setup'), app.U.setup.bSizeV.Text = sprintf('%.0f px', app.Brush.size); end
            app.drawOverlays();
        end

        function [xy, inside, onPic] = setupPoint(app, e)
            % the mouse pointer in camera px of the large Setup view: where the event hit the picture
            % (IntersectionPoint), else the axes' CurrentPoint. onPic = false when the event hit a button,
            % slider or panel (so clicks on the controls never paint)
            S = app.U.setup; xy = [NaN NaN]; onPic = true;
            if nargin > 1 && ~isempty(e)
                try
                    ho = e.HitObject;
                    c = class(ho);
                    if (startsWith(c, 'matlab.ui.control.') && ~contains(c, 'Axes')) || startsWith(c, 'matlab.ui.container.')
                        onPic = false;
                    end
                    if isequal(ho, S.resImg)
                        p = e.IntersectionPoint;
                        if numel(p) >= 2 && all(isfinite(p(1:2))), xy = double(p(1:2)); end
                    end
                catch
                end
            end
            if any(isnan(xy))
                p = S.resAx.CurrentPoint; xy = double(p(1, 1:2));
            end
            L = app.Live;
            inside = onPic && all(isfinite(xy)) && xy(1) >= 0.5 && xy(2) >= 0.5 && ...
                xy(1) <= L.CamSize(1) + 0.5 && xy(2) <= L.CamSize(2) + 0.5;
        end

        function setupMouse(app, kind, e)
            % press / drag / release on the large Setup view. An error goes to the app log once
            % (v1.6.0 failed silently on the rig)
            if ~app.setupVisible(), return; end
            if nargin < 3, e = []; end
            try
                [xy, inside, onPic] = app.setupPoint(e);
                B = app.Brush;
                drawing = ~strcmp(B.tool, 'view');
                switch kind
                    case 'down'
                        if ~inside || ~onPic || ~drawing, return; end
                        B.down = true; B.p0 = xy; B.cursor = xy; app.Brush = B;
                        switch B.tool
                            case 'brush'
                                app.paintAt(xy); app.drawPhoto(); app.Brush.drawT = tic;
                            % SV, November 13, 2026: I changed
                            % case 'area'
                            %     if strcmp(app.Fig.SelectionType, 'open') && size(B.pts, 1) >= 3
                            %         app.finishArea(B.pts); return;
                            %     elseif size(B.pts, 1) >= 3 && hypot(xy(1) - B.pts(1, 1), xy(2) - B.pts(1, 2)) < 15
                            %         app.finishArea(B.pts); return;
                            %     end
                            %     app.Brush.pts(end + 1, :) = xy;
                            % to this:
                            % (v1.6.2, pick C: press = one corner; the shape follows the drag; let go = done)
                            case {'areaRect', 'areaEll'}
                                app.Brush.pts = xy;
                            %
                            % SV, November 13, 2026: I added
                            % (v1.6.5) Edit: near a corner (25 camera px) = resize from there; inside = move
                            case 'areaEdit'
                                app.Brush.edit = app.areaGrab(xy);
                            %
                            case 'calib'
                                if size(B.pts, 1) >= 1                 % second click of a two-click line
                                    p1 = B.pts(1, :);
                                    app.Brush.pts = zeros(0, 2); app.Brush.down = false;
                                    app.calibrateLine(p1, xy); return;
                                end
                                app.Brush.pts = xy;
                        end
                    case 'move'
                        prev = B.cursor;
                        if inside, B.cursor = xy; else, B.cursor = [NaN NaN]; end
                        want = drawing && inside;                      % crosshair over the picture
                        if want ~= B.inside
                            try app.Fig.Pointer = FCXD_SVv1.ifelse(want, 'crosshair', 'arrow'); catch, end
                            B.inside = want;
                        end
                        app.Brush = B;
                        if B.down && strcmp(B.tool, 'brush') && inside
                            % a fast drag gives far-apart points: paint the whole stretch between them
                            if all(isfinite(prev))
                                nst = ceil(hypot(xy(1) - prev(1), xy(2) - prev(2)) / max(1, B.size / 4));
                                for st = 1:nst - 1, app.paintAt(prev + (xy - prev) * st / nst); end
                            end
                            app.paintAt(xy);
                            if toc(B.drawT) > 0.08, app.drawPhoto(); app.Brush.drawT = tic; end
                        end
                        % SV, November 13, 2026: I added  (v1.6.5: the area follows the drag while editing)
                        if B.down && strcmp(B.tool, 'areaEdit') && isfield(B, 'edit') && ~isempty(B.edit) && all(isfinite(xy))
                            app.Brush.editPts = app.areaDragged(B.edit, xy);
                        end
                        %
                        if drawing, app.setupCaption(xy, inside); end
                    case 'up'
                        if ~B.down, return; end
                        B.down = false; app.Brush = B;
                        switch B.tool
                            case 'brush'
                                app.saveExclude(); app.drawPhoto();
                            case 'calib'                               % BIOBSERVE: drag along the ruler
                                if all(isfinite(B.p0)) && inside && hypot(xy(1) - B.p0(1), xy(2) - B.p0(2)) >= 10
                                    app.Brush.pts = zeros(0, 2);
                                    app.calibrateLine(B.p0, xy); return;
                                end
                            % SV, November 13, 2026: I added  (v1.6.2, pick C: let go = the tracking area)
                            case {'areaRect', 'areaEll'}
                                p1 = B.p0; p2 = xy;
                                if ~all(isfinite(p2)), p2 = B.cursor; end
                                app.Brush.pts = zeros(0, 2);
                                if all(isfinite([p1 p2])) && abs(p2(1) - p1(1)) >= 10 && abs(p2(2) - p1(2)) >= 10
                                    app.finishArea(FCXD_SVv1.areaShape(B.tool, p1, p2)); return;
                                end
                            %
                            % SV, November 13, 2026: I added  (v1.6.5: let go = the edited area)
                            case 'areaEdit'
                                if isfield(B, 'edit') && ~isempty(B.edit)
                                    if ~all(isfinite(xy)), xy = B.cursor; end
                                    if all(isfinite(xy)), pts = app.areaDragged(B.edit, xy); else, pts = []; end
                                    app.Brush.edit = []; app.Brush.editPts = [];
                                    if ~isempty(pts)
                                        app.Live.setArea(pts); app.P.trk.area = pts;
                                        app.logMsg('Tracking area changed.');
                                    end
                                end
                            %
                        end
                end
                app.drawOverlays();
            catch err
                if isempty(app.PointerErr)
                    app.PointerErr = err.message;
                    app.logMsg(['Tracking setup: mouse pointer error: ' err.message]);
                end
            end
        end

        function paintAt(app, xy)
            % the brush: paint (or erase) a square / circle of the brush size into the mask being drawn
            % (camera px); the tracker gets it when the mouse button is released (saveExclude)
            L = app.Live; cw = L.CamSize(1); ch = L.CamSize(2);
            ex = app.Brush.ex;
            if isempty(ex) || ~isequal(size(ex), [ch cw]), ex = L.Exclude; end
            if isempty(ex), ex = false(ch, cw); end
            r = app.Brush.size / 2;
            ys = max(1, floor(xy(2) - r)):min(ch, ceil(xy(2) + r)); xs = max(1, floor(xy(1) - r)):min(cw, ceil(xy(1) + r));
            if isempty(ys) || isempty(xs), return; end
            [Xs, Ys] = meshgrid(xs, ys);
            if strcmp(app.Brush.mode, 'circle'), m = (Xs - xy(1)) .^ 2 + (Ys - xy(2)) .^ 2 <= r ^ 2; else, m = true(size(Xs)); end
            if app.Brush.erase, ex(ys, xs) = ex(ys, xs) & ~m; else, ex(ys, xs) = ex(ys, xs) | m; end
            app.Brush.ex = ex;
        end

        function drawPhoto(app)
            % the large Setup view while drawing: the empty-box photo (a still), black where painted
            if ~isfield(app.U, 'setup') || ~isfield(app.U.setup, 'resImg'), return; end
            S = app.U.setup; L = app.Live; cw = L.CamSize(1); ch = L.CamSize(2);
            % SV, December 9, 2026: I added
            % (v1.7.8) Calibrate draws on its own fresh picture (a ruler laid in the box), not the empty-box photo
            if strcmp(app.Brush.tool, 'calib') && ~isempty(app.CalibFrame)
                ph = app.CalibFrame(:, :, 1);
                if ~isequal(size(ph), [ch cw]), ph = imresize(ph, [ch cw]); end
                S.resImg.CData = ph; return;
            end
            %
            if ~isempty(app.TrkPhoto)
                ph = app.TrkPhoto.img(:, :, 1);
            elseif ~isempty(app.LastSetupFrame)
                ph = app.LastSetupFrame(:, :, 1);
            else
                ph = zeros(ch, cw, 'uint8');
            end
            if ~isequal(size(ph), [ch cw]), ph = imresize(ph, [ch cw]); end
            ex = app.Brush.ex; if isempty(ex), ex = L.Exclude; end
            if ~isempty(ex) && isequal(size(ex), [ch cw]), ph(ex) = 0; end
            S.resImg.CData = ph;
        end

        function drawOverlays(app)
            % lines on the large Setup view: the tracking area (amber), the points being drawn, and the
            % brush outline at the pointer (the cursor; dashed = erase)
            if ~isfield(app.U, 'setup') || ~isfield(app.U.setup, 'resCur'), return; end
            S = app.U.setup; B = app.Brush; A = app.P.trk.area;
            % SV, November 13, 2026: I added  (v1.6.5: Edit shows the area being dragged)
            if strcmp(B.tool, 'areaEdit') && isfield(B, 'editPts') && ~isempty(B.editPts), A = B.editPts; end
            %
            if size(A, 1) >= 3
                set(S.resArea, 'XData', A([1:end 1], 1), 'YData', A([1:end 1], 2));
            else
                set(S.resArea, 'XData', NaN, 'YData', NaN);
            end
            q = B.pts;
            if ~isempty(q) && all(isfinite(B.cursor)), q = [q; B.cursor]; end
            % SV, November 13, 2026: I changed
            % if any(strcmp(B.tool, {'area', 'calib'})) && ~isempty(q)
            % to this:
            % (v1.6.2: while dragging the tracking area, its rectangle / ellipse follows the pointer)
            if any(strcmp(B.tool, {'areaRect', 'areaEll'})) && size(q, 1) >= 2
                q = FCXD_SVv1.areaShape(B.tool, q(1, :), q(end, :)); q = q([1:end 1], :);
            end
            if any(strcmp(B.tool, {'areaRect', 'areaEll', 'calib'})) && ~isempty(q)
            %
                if strcmp(B.tool, 'calib'), col = [120 220 255] / 255; else, col = S.resArea.Color; end
                set(S.resPts, 'XData', q(:, 1), 'YData', q(:, 2), 'Color', col);
                set(S.resPts, 'LineStyle', '-', 'Marker', 'o', 'MarkerSize', 5);   % SV, November 13, 2026: I added (v1.6.5: after Edit's handles)
            % SV, November 13, 2026: I added  (v1.6.5: Edit: the 4 corner handles of the area's box)
            elseif strcmp(B.tool, 'areaEdit') && size(A, 1) >= 3
                c = [min(A); max(A)];
                set(S.resPts, 'XData', c([1 2 2 1], 1), 'YData', c([1 1 2 2], 2), 'Color', S.resArea.Color, ...
                    'LineStyle', 'none', 'Marker', 's', 'MarkerSize', 9);
            %
            else
                set(S.resPts, 'XData', NaN, 'YData', NaN);
            end
            if strcmp(B.tool, 'brush') && all(isfinite(B.cursor))
                r = B.size / 2; c = B.cursor;
                if strcmp(B.mode, 'circle')
                    a = linspace(0, 2 * pi, 65)'; o = [c(1) + r * cos(a), c(2) + r * sin(a)];
                else
                    o = c + r * [-1 -1; 1 -1; 1 1; -1 1; -1 -1];
                end
                set(S.resCur0, 'XData', o(:, 1), 'YData', o(:, 2));
                set(S.resCur, 'XData', o(:, 1), 'YData', o(:, 2), 'LineStyle', FCXD_SVv1.ifelse(B.erase, '--', '-'));
            else
                set(S.resCur0, 'XData', NaN, 'YData', NaN); set(S.resCur, 'XData', NaN, 'YData', NaN);
            end
        end

        function setupCaption(app, xy, inside)
            % the line under the Setup views: what the views show, what the tool does, and the pointer
            % position over the picture (shows at a glance that the app gets the mouse)
            if ~isfield(app.U, 'setup') || ~isfield(app.U.setup, 'capLive'), return; end
            S = app.U.setup; B = app.Brush;
            if strcmp(B.tool, 'view'), S.cap.Text = S.capLive; return; end
            if isempty(app.TrkPhoto)
                src = 'the last live picture (take the Empty box photo for a picture without the mouse)';
            else
                src = 'the empty-box photo (a still)';
            end
            % SV, December 9, 2026: I added
            % (v1.7.8) Calibrate has its own fresh picture, so the caption must not call it the empty-box photo
            if strcmp(B.tool, 'calib') && ~isempty(app.CalibFrame)
                src = 'a picture taken just now (anything you laid in the box to measure is in it)';
            end
            %
            switch B.tool
                case 'brush'
                    if B.erase, what = 'drag to erase black paint'; else, what = 'drag to paint black = never tracked'; end
                % SV, November 13, 2026: I changed
                % case 'area', what = 'click around the floor, then click the first point or double-click';
                % to this:
                case 'areaRect', what = 'press at one corner of the floor, drag to the other, let go';
                case 'areaEll', what = 'press, drag over the floor, let go: the ellipse fits the box you drag';
                %
                case 'areaEdit', what = 'drag a corner to resize the tracking area, or drag inside it to move it';   % SV, November 13, 2026: I added (v1.6.5)
                otherwise, what = 'drag along the 7 cm platform edge, or click both ends';
            end
            txt = sprintf('Drawing on %s. %s.', src, [upper(what(1)) what(2:end)]);
            if nargin >= 3 && inside, txt = sprintf('%s   Pointer %.0f, %.0f', txt, xy(1), xy(2)); end
            S.cap.Text = txt;
        end
        %

        function saveExclude(app)
            L = app.Live;
            % SV, November 13, 2026: I changed
            % if isempty(L.Exclude), app.P.trkExclude = []; else, app.P.trkExclude = sparse(L.Exclude); end
            % to this:
            % (v1.6.1: the brush paints into Brush.ex while the mouse button is down; here the tracker
            % gets it. Nothing painted = no mask)
            if ~isempty(app.Brush.ex) && isequal(size(app.Brush.ex), [L.CamSize(2) L.CamSize(1)])
                if any(app.Brush.ex(:)), L.setExclude(app.Brush.ex); else, L.setExclude([]); end
            end
            if isempty(L.Exclude) || ~any(L.Exclude(:)), app.P.trkExclude = []; else, app.P.trkExclude = sparse(L.Exclude); end
            %
            % SV, November 13, 2026: I added
            % (v1.6.5) painted during a session: when (s into the session), for the log and session_info
            if app.Running
                el = NaN; if isstruct(app.LastStat) && isfield(app.LastStat, 'elapsed'), el = app.LastStat.elapsed; end
                app.MaskChanges(end + 1) = el;
                app.logMsg(sprintf('QuickTrack mask changed during the session at %s (the tracker uses it from now on).', ...
                    FCXD_SVv1.mmssTxt(el)));
            end
            %
            % paint inside an ROI hides the mouse there: say so
            hit = {};
            for k = 1:numel(app.Rois)
                h = app.Rois(k).h;
                if ~isvalid(h) || isempty(L.Exclude), continue; end
                [~, v] = FCXD_SVv1.roiRead(app.Rois(k).shape, h);
                [Xg, Yg] = meshgrid(1:8:L.CamSize(1), 1:8:L.CamSize(2));
                in = inpolygon(Xg, Yg, v(:, 1), v(:, 2));
                if any(in(:) & L.Exclude(sub2ind(size(L.Exclude), Yg(:), Xg(:)))), hit{end + 1} = app.Rois(k).name; end %#ok<AGROW>
            end
            if ~isempty(hit)
                app.logMsg(['Careful: the black paint covers part of ' strjoin(hit, ', ') ...
                    ': the mouse is invisible to tracking there.']);
            end
        end

        function clearExclude(app)
            % SV, November 13, 2026: I changed
            % app.Live.setExclude([]); app.P.trkExclude = []; app.rerenderSetup();
            % to this:
            app.Live.setExclude([]); app.P.trkExclude = [];
            if ~isempty(app.Brush.ex), app.Brush.ex(:) = false; end
            app.rerenderSetup();
            %
        end

        % SV, November 13, 2026: I added
        function g = areaGrab(app, xy)
            % (v1.6.5, Edit) what a press grabs: a corner of the area's box (25 camera px) or the whole area
            g = [];
            A = app.P.trk.area;
            if size(A, 1) < 3, return; end
            b = [min(A); max(A)];
            c = [b(1, 1) b(1, 2); b(2, 1) b(1, 2); b(2, 1) b(2, 2); b(1, 1) b(2, 2)];
            [d, k] = min(hypot(c(:, 1) - xy(1), c(:, 2) - xy(2)));
            kind = FCXD_SVv1.ifelse(size(A, 1) == 4, 'areaRect', 'areaEll');
            if d <= 25
                g = struct('mode', 'corner', 'fixed', c(mod(k + 1, 4) + 1, :), 'kind', kind, 'box', b, 'p0', xy);
            elseif xy(1) >= b(1, 1) && xy(1) <= b(2, 1) && xy(2) >= b(1, 2) && xy(2) <= b(2, 2)
                g = struct('mode', 'move', 'fixed', [NaN NaN], 'kind', kind, 'box', b, 'p0', xy);
            end
        end

        function pts = areaDragged(app, g, xy)
            % (v1.6.5, Edit) the area after dragging: a corner follows the pointer (the opposite one stays),
            % or the whole box moves; kept inside the picture and at least 10 px wide and high
            L = app.Live; W = L.CamSize(1); H = L.CamSize(2);
            xy = [min(max(xy(1), 1), W), min(max(xy(2), 1), H)];
            if strcmp(g.mode, 'corner')
                p1 = g.fixed; p2 = xy;
                if abs(p2(1) - p1(1)) < 10 || abs(p2(2) - p1(2)) < 10, p2 = p1 + 10 * sign(p2 - p1 + eps); end
            else
                dd = xy - g.p0;
                dd(1) = min(max(dd(1), 1 - g.box(1, 1)), W - g.box(2, 1));
                dd(2) = min(max(dd(2), 1 - g.box(1, 2)), H - g.box(2, 2));
                p1 = g.box(1, :) + dd; p2 = g.box(2, :) + dd;
            end
            pts = FCXD_SVv1.areaShape(g.kind, p1, p2);
        end
        %

        function finishArea(app, pts)
            app.Live.setArea(pts); app.P.trk.area = pts;
            app.logMsg(sprintf('Tracking area set (%d points).', size(pts, 1)));
            % SV, November 13, 2026: I changed
            % app.setTool('brush');
            % to this:
            app.setTool('view');
            %
        end

        function clearArea(app)
            % SV, November 13, 2026: I changed
            % app.Live.setArea(zeros(0, 2)); app.P.trk.area = zeros(0, 2); app.setTool('brush');
            % to this:
            app.Live.setArea(zeros(0, 2)); app.P.trk.area = zeros(0, 2); app.setTool('view');
            %
        end

        function calibrateLine(app, p1, p2, cm)
            % px/cm from a line of known length (BIOBSERVE "Setup calibration"); default 7 cm platform
            d = hypot(p2(1) - p1(1), p2(2) - p1(2));
            if nargin < 4
                cm = app.P.trk.calibCm;
                if ~app.Quiet
                    a = inputdlg('Real length of that line (cm):', 'Calibrate', [1 30], {sprintf('%g', cm)});
                    figure(app.Fig);
                    % SV, November 13, 2026: I changed
                    % if isempty(a), app.setTool('brush'); return; end
                    % to this:
                    if isempty(a), app.setTool('view'); return; end
                    %
                    cm = str2double(a{1});
                end
            end
            if ~(cm > 0) || d < 10
                app.say('Draw a longer line, and give its length in cm (e.g. 7).', 'Calibrate');
                % SV, November 13, 2026: I changed
                % app.setTool('brush'); return;
                % to this:
                app.setTool('view'); return;
                %
            end
            app.P.trk.calibCm = cm;
            app.P.trk.pxPerCmCam = d / cm;
            app.P.trk.calibrated = true;
            app.P.trk.calibratedAt = datestr(now, 'yyyy-mm-dd HH:MM');
            app.Live.PxPerCm = d / cm; app.Live.Calibrated = true;
            app.applyMouseScale();   % SV, December 9, 2026: I added (v1.7.8: the mouse-size check follows the new scale)
            app.logMsg(sprintf('Calibrated: %.0f camera px = %g cm -> %.1f px/cm in the .mp4.', d, cm, d / cm * 640 / 1024));
            % SV, November 13, 2026: I changed
            % app.setTool('brush');
            % to this:
            app.setTool('view');
            %
            app.syncSetupControls();
            app.saveSettings();
        end

        function startTrkTest(app, dur)
            if ~app.Live.HasBg
                app.U.setup.testInfo.Text = 'take the empty box photo first'; return;
            end
            % SV, November 13, 2026: I added  (v1.6.1: the test needs the live picture)
            if ~strcmp(app.Brush.tool, 'view'), app.setTool('view'); end
            %
            app.TrkTest = struct('t0', tic, 'dur', dur, 'n', 0, 'found', 0, 'ms', 0);
            app.U.setup.testInfo.Text = sprintf('testing for %d s...', dur);
        end

        function finishTrkTest(app)
            T = app.TrkTest; app.TrkTest = [];
            if isempty(T) || T.n == 0, return; end
            % SV, November 13, 2026: I changed
            % app.U.setup.testInfo.Text = sprintf('mouse found %.0f%% of %d frames %s %.1f ms per frame', ...
            %     100 * T.found / T.n, T.n, char(183), T.ms / T.n);
            % to this:
            app.U.setup.testInfo.Text = sprintf('mouse tracked %.0f%% of %d frames %s %.1f ms per frame', ...
                100 * T.found / T.n, T.n, char(183), T.ms / T.n);      % (v1.6.2: "found" -> "mouse tracked")
            %
        end

        function rerenderSetup(app)
            % redraw the Setup views from the last picture (cursor, paint, area) without a new frame
            % SV, November 13, 2026: I changed
            % if ~app.setupVisible() || isempty(app.LastSetupFrame), return; end
            % app.setupRender(app.LastSetupFrame);
            % to this:
            % (v1.6.1: drawing tools show the empty-box photo; lines for the area, points and cursor)
            if ~app.setupVisible(), return; end
            if strcmp(app.Brush.tool, 'view')
                % SV, November 21, 2026: I added
                % (v1.7.3, Re-track Watch: one still frame, no camera stream: after a slider or the mask changed, the
                % preview tracker looks at that frame again so the views show the new settings)
                if app.watchSetupOn() && ~isempty(app.LastSetupFrame) && ~isempty(app.Live) && app.Live.HasBg
                    if app.Live.N > 6000, app.Live.reset(); end
                    app.Live.step(app.LastSetupFrame, app.Watch.sec(app.WatchSave.setup.frame), NaN, true);
                end
                %
                if ~isempty(app.LastSetupFrame), app.setupRender(app.LastSetupFrame); end
            else
                app.drawPhoto();
            end
            app.drawOverlays();
            app.setupCaption();
            %
        end

        % SV, December 9, 2026: I added
        % (v1.7.8, pick B for Sam's "only the mouse was highlighted red and the tracking was working well! but then ...
        % the live tracking didn't start") the dark shapes of the filter view split in two: keep = the one holding the
        % dot the tracker placed in this picture, rej = every other one. why = the reason for the biggest rejected
        % shape: under Min size (the OFT on 2026-12-09), else not taken as the mouse (shape, place); at = its centre in
        % work px [x y]. BW is the work grid, ih x iw the camera picture it covers.
        function [keep, rej, why, at] = setupSplitBlobs(app, BW, ih, iw)
            keep = false(size(BW)); rej = BW; why = ''; at = [NaN NaN];
            cc = bwconncomp(BW, 8);
            if cc.NumObjects == 0, return; end
            L = app.Live; k = 0;
            if L.N > 0 && L.OK(L.N) && isfinite(L.X(L.N))
                fx = iw / size(BW, 2); fy = ih / size(BW, 1);
                p = round([L.Y(L.N) / fy, L.X(L.N) / fx]);
                p = min(max(p, [1 1]), size(BW));
                lab = labelmatrix(cc); k = double(lab(p(1), p(2)));
                if k == 0   % the dot (MidBack) can sit just outside its shape: take the nearest shape
                    st = regionprops(cc, 'Centroid'); c = cat(1, st.Centroid);
                    [dmin, k] = min(hypot(c(:, 1) - p(2), c(:, 2) - p(1)));
                    if dmin > 0.1 * size(BW, 2), k = 0; end
                end
                if k > 0, keep(cc.PixelIdxList{k}) = true; rej(cc.PixelIdxList{k}) = false; end
            end
            % SV, December 10, 2026: I changed
            % n = cellfun(@numel, cc.PixelIdxList); if k > 0, n(k) = 0; end
            % to this:
            % (v1.7.9, Sam: "the too small for mn size this is a good idea, but it jumps around a lot". With the mouse
            % tracked, the biggest leftover was a sliver by the head in one picture and the tether in the next, and the
            % label hopped between them. Pick B: no reason while a mouse is tracked. The leftovers stay orange)
            if k > 0, return; end
            n = cellfun(@numel, cc.PixelIdxList);
            %
            [big, j] = max(n);
            if big >= 4                                   % a speck of a few pixels is not worth a label
                if big < L.P.minArea, why = 'too small for Min size'; else, why = 'not taken as the mouse'; end
                [r, c] = ind2sub(size(BW), cc.PixelIdxList{j});
                at = [mean(c) mean(r)];
            end
        end

        % SV, December 9, 2026: I added
        % (v1.7.8) the reason label drawn on the filter view, just under the shape it is about (above it near the
        % bottom). Each text is rendered once and kept (SetupPills), as fcxd_overlay_pill renders through a figure.
        % SV, December 10, 2026: I changed
        % function fil = setupReasonPill(app, fil, why, at)
        % to this:
        % (v1.7.9, pick B: corner = true puts the label in the top-left corner, never on a shape)
        function fil = setupReasonPill(app, fil, why, at, corner)
            if nargin < 5, corner = false; end
            %
            key = matlab.lang.makeValidName(why);
            if ~isfield(app.SetupPills, key)
                try
                    [rgb, a] = fcxd_overlay_pill(struct('text', why, 'color', [255 213 138], 'size', 8), 16);
                    app.SetupPills.(key) = struct('rgb', rgb, 'a', a);
                catch
                    app.SetupPills.(key) = [];
                end
            end
            P = app.SetupPills.(key);
            % SV, December 10, 2026: I changed
            % if isempty(P) || any(~isfinite(at)), return; end
            % h = size(P.rgb, 1); w = size(P.rgb, 2);
            % x = round(min(max(at(1) - w / 2, 1), size(fil, 2) - w + 1));
            % y = round(at(2) + 10); if y + h - 1 > size(fil, 1), y = round(at(2) - 10 - h); end
            % y = min(max(y, 1), size(fil, 1) - h + 1);
            % to this:
            if isempty(P) || (~corner && any(~isfinite(at))), return; end
            h = size(P.rgb, 1); w = size(P.rgb, 2);
            if corner
                x = 3; y = 3;
            else
                x = round(min(max(at(1) - w / 2, 1), size(fil, 2) - w + 1));
                y = round(at(2) + 10); if y + h - 1 > size(fil, 1), y = round(at(2) - 10 - h); end
                y = min(max(y, 1), size(fil, 1) - h + 1);
            end
            if x + w - 1 > size(fil, 2) || y + h - 1 > size(fil, 1), return; end
            %
            if x < 1 || y < 1, return; end
            fil = FcxdCamera.blendLabel(fil, P, x, y);
        end

        function setupRender(app, g)
            % raw (small), filter (small: red = mouse, blue = background, black = excluded) and the
            % result (large: picture, mouse pixels in red, excluded black, area, dots, brush outline)
            S = app.U.setup; L = app.Live; C = fcxd_palette();
            g = g(:, :, 1); app.LastSetupFrame = g;
            ih = size(g, 1); iw = size(g, 2);
            S.raw.ImageSource = repmat(g(1:2:end, 1:2:end), 1, 1, 3);
            rgb = repmat(g, 1, 1, 3);
            m = L.P.mask;
            if L.HasBg && isfield(L.Last, 'BW') && ~isempty(L.Last.BW)
                Sw = uint8(min(255, max(0, L.Last.S))); BW = L.Last.BW;
                fil = cat(3, uint8(double(Sw) * 0.35), uint8(double(Sw) * 0.45), uint8(min(255, double(Sw) * 0.6 + 60)));
                % SV, December 9, 2026: I changed
                % for c = 1:3, ch = fil(:, :, c); v = [220 40 40]; ch(BW) = v(c); ch(~m) = 0; fil(:, :, c) = ch; end
                % S.fil.ImageSource = fil;
                % bwC = imresize(BW, [ih iw], 'nearest');
                % for c = 1:3, ch = rgb(:, :, c); v = [230 60 60]; ch(bwC) = uint8(0.5 * double(ch(bwC)) + 0.5 * v(c)); rgb(:, :, c) = ch; end
                % to this:
                % (v1.7.8, Sam on the 5th Flr rig 2026-12-09: "the tracking issue is erally frustrating because in the
                % quicktrack setup, i cuold tell that only the mouse was highlighted red and the tracking was working
                % well! but then when i started the experiment, the live tracking didn't start". Red meant "darker than
                % the floor", even for a mouse the tracker then threw away for being under Min size. His pick B
                % (no answer in 5 min): red = the shape the tracker took, orange = dark but not taken, and the
                % biggest orange shape gets a label saying why)
                [keep, rej, why, at] = app.setupSplitBlobs(BW, ih, iw);
                for c = 1:3
                    ch = fil(:, :, c); v = [220 40 40]; o = [255 157 58];
                    ch(keep) = v(c); ch(rej) = o(c); ch(~m) = 0; fil(:, :, c) = ch;
                end
                % SV, December 10, 2026: I changed
                % if ~isempty(why), fil = app.setupReasonPill(fil, why, at); end
                % S.fil.ImageSource = fil;
                % if isfield(S, 'resWhy') && isvalid(S.resWhy)      % the same reason, readable, in the large view
                %     if ~isempty(why) && strcmp(app.Brush.tool, 'view')
                %         p = at .* [iw / size(BW, 2), ih / size(BW, 1)];
                %         set(S.resWhy, 'Position', [p(1), min(p(2) + 40, ih - 30), 0], 'String', why);
                %     else
                %         set(S.resWhy, 'Position', [NaN NaN 0], 'String', '');
                %     end
                % end
                % to this:
                % (v1.7.9, Sam: "the too small for mn size this is a good idea, but it jumps around a lot", pick B
                % after 5 min, Graphics\Explainers - FCXD QuickTrack\reason_label_options (2026-12-10).png. The label
                % shows only once the same reason has held SetupWhyHoldSec (1 s), and in the top-left corner of both
                % views, never on a shape. setupSplitBlobs gives no reason while a mouse is tracked)
                W = app.SetupWhy; tnow = now * 86400;
                if ~strcmp(why, W.why), W = struct('why', why, 'since', tnow); app.SetupWhy = W; end
                held = ~isempty(why) && tnow - W.since >= app.SetupWhyHoldSec;
                if held, fil = app.setupReasonPill(fil, why, at, true); end
                S.fil.ImageSource = fil;
                if isfield(S, 'resWhy') && isvalid(S.resWhy)      % the same reason, readable, in the large view
                    if held && strcmp(app.Brush.tool, 'view')
                        set(S.resWhy, 'Position', [12, 12, 0], 'HorizontalAlignment', 'left', ...
                            'String', ['No mouse tracked, ' why]);
                    else
                        set(S.resWhy, 'Position', [NaN NaN 0], 'String', '');
                    end
                end
                %
                kC = imresize(keep, [ih iw], 'nearest'); rC = imresize(rej, [ih iw], 'nearest');
                for c = 1:3
                    ch = rgb(:, :, c); v = [230 60 60]; o = [255 157 58];
                    ch(kC) = uint8(0.5 * double(ch(kC)) + 0.5 * v(c)); ch(rC) = uint8(0.5 * double(ch(rC)) + 0.5 * o(c));
                    rgb(:, :, c) = ch;
                end
                %
            else
                S.fil.ImageSource = repmat(uint8(g(1:2:end, 1:2:end) / 3), 1, 1, 3);
                app.SetupWhy = struct('why', '', 'since', NaN);   % SV, December 10, 2026: I added (v1.7.9) the 1 s starts over
            end
            if ~all(m(:))
                exC = ~imresize(m, [ih iw], 'nearest');
                for c = 1:3, ch = rgb(:, :, c); ch(exC) = uint8(0.12 * double(ch(exC))); rgb(:, :, c) = ch; end
            end
            % SV, November 13, 2026: I changed
            % A = app.P.trk.area;
            % if size(A, 1) >= 3, rgb = FcxdLiveTracker.polyline(rgb, A([1:end 1], :), C.tone, 2, Inf); end
            % B = app.Brush;
            % if size(B.pts, 1) >= 1
            %     col = C.tone; if strcmp(B.tool, 'calib'), col = [120 220 255]; end
            %     q = B.pts; if all(isfinite(B.cursor)), q = [q; B.cursor]; end
            %     if size(q, 1) >= 2, rgb = FcxdLiveTracker.polyline(rgb, q, col, 2, Inf); end
            % end
            % to this:
            % (v1.6.1: the area, the points being drawn and the brush outline are lines on the axes)
            %
            if L.N > 0 && L.OK(L.N)
                rgb = FcxdLiveTracker.square(rgb, [L.X(L.N) L.Y(L.N)], C.pump, 6, true);
                if ~isnan(L.HX(L.N)), rgb = FcxdLiveTracker.square(rgb, [L.HX(L.N) L.HY(L.N)], [255 255 255], 5, true); end
            end
            % SV, November 13, 2026: I changed
            % if strcmp(B.tool, 'brush') && all(isfinite(B.cursor))
            %     r = B.size / 2;
            %     if strcmp(B.mode, 'circle')
            %         a = linspace(0, 2 * pi, 64)'; q = [B.cursor(1) + r * cos(a), B.cursor(2) + r * sin(a)];
            %     else
            %         q = B.cursor + r * [-1 -1; 1 -1; 1 1; -1 1; -1 -1];
            %     end
            %     rgb = FcxdLiveTracker.polyline(rgb, q, [255 255 255], 1, Inf);
            % end
            % [out, pad] = FcxdCamera.padToView(rgb, S.res.Position(3:4), C.bg);
            % S.res.ImageSource = out;
            % app.U.setup.resPad = [pad(1) pad(2) size(out, 1) size(out, 2)];
            % to this:
            % (v1.6.1: the large view is an axes; while a drawing tool is on it holds the empty-box photo)
            if strcmp(app.Brush.tool, 'view'), S.resImg.CData = rgb; end
            %
        end
        %

        % SV, November 13, 2026: I changed
        % function roiConfirm(app)
        % to this:
        % (v1.6.4, Sam: "i think the confirm ROIs button should also take the empty box pic. you can merge
        % into one button"; spec design\confirm_rois_takes_empty_box_photo (Sam 2026-11-13).md. answer =
        % the guard's choice without the pop-up, for the self-test)
        function roiConfirm(app, answer)
            if nargin < 2, answer = ''; end
        %
            names = app.roiNames();
            if isempty(names)
                % SV, November 16, 2026: I changed
                % app.say('No ROIs to confirm. Press Add ROI first.', 'ROIs');
                % to this:  (v1.6.6: Add ROI is in the Edit ROIs menu)
                app.say('No ROIs to confirm. Add them first: Edit ROIs > Add Platform / Reward / Port.', 'ROIs');
                %
                return;
            end
            % SV, November 13, 2026: I added
            % (v1.6.4) one 0.5-s burst for both the mouse check and the photo. Guard: with an earlier
            % background, the live tracker's own detection looks for something mouse-sized in the box
            % (FcxdLiveTracker.mouseIn); if found, ask first. No earlier background = nothing to compare
            % with, so the photo is just taken
            B = []; camErr = ''; keepOld = false; oldTm = '';
            % SV, November 13, 2026: I changed
            % if ~app.Running
            % to this:
            % (v1.6.5, Sam: one empty box photo per experimental day) today's Day has its photo already: keep it,
            % no new burst
            dayOk = app.dayPhoto();
            if dayOk
                keepOld = true; oldTm = sprintf('%s, %s', datestr(app.EmptyBox.time, 'HH:MM'), app.dayName());
            end
            if ~app.Running && ~dayOk
            %
                try
                    B = app.H.cam.burst(25, 0.5);
                catch e
                    camErr = e.message;
                end
            end
            if ~isempty(B) && ~isempty(app.Live) && isvalid(app.Live) && app.Live.HasBg
                found = false;
                try found = app.Live.mouseIn(uint8(median(double(B), 3))); catch, end
                if found
                    if ~isempty(app.EmptyBox), oldTm = datestr(app.EmptyBox.time, 'HH:MM');
                    elseif isfield(app.P, 'trk') && isfield(app.P.trk, 'bgTime'), oldTm = app.P.trk.bgTime(max(1, end - 7):end - 3);
                    end
                    opts = {sprintf('Confirm ROIs, keep the %s photo', oldTm), 'Take the photo anyway', 'Cancel'};
                    if isempty(answer)
                        answer = uiconfirm(app.Fig, ['Something mouse-sized is in the box right now. The empty box ' ...
                            'photo should show the box without the mouse.'], 'Confirm ROIs', ...
                            'Options', opts, 'DefaultOption', 1, 'CancelOption', 3, 'Icon', 'warning');
                    end
                    if strcmp(answer, opts{3}) || strcmpi(answer, 'Cancel'), return; end
                    keepOld = ~strcmp(answer, opts{2}) && ~strcmpi(answer, 'anyway');
                    app.logMsg(sprintf('Confirm ROIs: something mouse-sized in the box; %s.', ...
                        FCXD_SVv1.ifelse(keepOld, ['kept the ' oldTm ' photo'], 'photo taken anyway')));
                end
            end
            %
            if app.RoiEditing, app.roiToggleEdit(); end
            shapes = {}; pars = {}; verts = {};
            for k = 1:numel(app.Rois)
                h = app.Rois(k).h;
                if ~isvalid(h), continue; end
                [par, v] = FCXD_SVv1.roiRead(app.Rois(k).shape, h);
                shapes{end+1} = app.Rois(k).shape; pars{end+1} = par; verts{end+1} = v; %#ok<AGROW>
            end
            app.P.rois = struct('names', {names}, 'shapes', {shapes}, 'params', {pars}, ...
                'camera', {verts}, 'frameSize', [app.U.camImg.XData(2), app.U.camImg.YData(2)]);
            app.RoiConfirmed = true;
            app.P.roisConfirmed = true;   % SV, November 16, 2026: I added (v1.6.5: kept for the next sessions)
            app.saveSettings();
            % SV, November 13, 2026: I changed
            % app.roiStatusText(sprintf('Confirmed %s: %s', datestr(now, 'HH:MM'), strjoin(names, ', ')));
            % % SV, November 12, 2026: I added
            % app.liveFast(true);
            % %
            % to this:
            % (v1.6.4) then the empty box photo, exactly as the old button took it; the ROIs stay confirmed
            % if the camera fails ("empty box photo FAILED (camera)", in red)
            st = sprintf('Confirmed %s: %s', datestr(now, 'HH:MM'), strjoin(names, ', '));
            dot = [' ' char(183) ' ']; red = false;
            if keepOld
                st = [st dot 'empty box photo kept (' oldTm ')'];
            elseif ~app.Running
                if isempty(B)
                    ok = false;
                    app.logMsg(['Empty box photo FAILED (camera): ' camErr]);
                else
                    ok = app.emptyBoxPhoto(B, true);
                end
                if ok, st = [st dot 'empty box photo ' char(10003)];
                else, st = [st dot 'empty box photo FAILED (camera)']; red = true;
                end
            end
            app.roiStatusText(st, red);
            app.liveFast(true);
            %
        end

        % SV, November 13, 2026: I changed
        % function roiStatusText(app, s)
        % to this:  (v1.6.4: red = the empty box photo failed)
        function roiStatusText(app, s, red)
            if nargin < 3, red = false; end
        %
            if isfield(app.U, 'roiStatus') && isvalid(app.U.roiStatus)
                app.U.roiStatus.Text = s;
                % SV, November 13, 2026: I changed
                % app.U.roiStatus.FontColor = [0.75 0.78 0.82];
                % to this:
                app.U.roiStatus.FontColor = FCXD_SVv1.ifelse(red, [0.95 0.32 0.31], [0.75 0.78 0.82]);
                %
            end
        end

        function R = roiSessionStruct(app)
            % what goes into the rig .mat as "rois"
            R = [];
            if ~app.RoiConfirmed || isempty(app.P.rois) || isempty(app.P.rois.names), return; end
            res = sscanf(lower(app.P.resolution), '%dx%d');
            % SV, November 12, 2026: I changed
            % if strcmpi(app.P.infoBarStyle, 'classic'), barH = 110; else, barH = 76; end
            % to this:
            % SV, November 19, 2026: I changed
            % switch lower(app.P.infoBarStyle)
            %     case 'classic', barH = 110;
            %     case 'none',    barH = 0;      % "Camera only" .mp4
            %     otherwise,      barH = 76;
            % end
            % to this:  (v1.6.9: the sleek top bar is 88 px)
            barH = FCXD_SVv1.topBarH(app.P.infoBarStyle);
            %
            %
            fs = app.P.rois.frameSize;
            toMp4 = @(p) [(p(:, 1) - 0.5) * res(1) / fs(1) + 0.5, (p(:, 2) - 0.5) * res(2) / fs(2) + 0.5 + barH];
            R = struct();
            R.names     = app.P.rois.names;
            R.shapes    = app.P.rois.shapes;
            R.params    = app.P.rois.params;        % camera px: rectangle [x y w h],
                                                    % ellipse [cx cy a b angle], polygon Nx2
            R.camera    = app.P.rois.camera;        % outline vertices, camera px
            R.mp4       = cellfun(toMp4, app.P.rois.camera, 'UniformOutput', false);
            R.cameraFrameSize = fs;
            R.frameSize = [res(1), res(2) + barH];
            R.barH      = barH;
            % SV, November 13, 2026: I added
            % (v1.6.0) the Setup screen's calibration, in .mp4 px per cm (what PMA_Analysis reads)
            if isfield(app.P, 'trk') && isfield(app.P.trk, 'calibrated') && app.P.trk.calibrated
                R.px2cm = app.P.trk.pxPerCmCam * res(1) / fs(1);
            end
            %
            R.note      = ['Outlines [x y] in MATLAB image pixels (1-based). mp4 = _preprocessed.mp4 ' ...
                           '(video scaled to 640x480, info bar of barH px on top). Ovals are 72-point outlines.'];
        end

        function choice = roiPopup(app)
            % Launch-time check (ROI option 3): returns 'start', 'skip' or 'cancel'
            choice = 'cancel';
            try
                img = app.H.cam.snapshot();
            catch e
                app.say(['Camera: ' e.message], 'Check ROIs');
                return;
            end
            f = uifigure('Name', 'Check the ROIs', 'Position', [180 120 820 690], 'WindowStyle', 'modal');
            g = uigridlayout(f, [3 1]);
            g.RowHeight = {22, '1x', 32};
            uilabel(g, 'Text', 'ROIs from last session. Drag to move / stretch; right-click a shape to delete it.');
            ax = uiaxes(g);
            image(ax, img); colormap(ax, gray(256)); ax.CLim = [0 255];
            axis(ax, 'image'); ax.XTick = []; ax.YTick = [];
            try ax.Toolbar.Visible = 'off'; catch, end
            try disableDefaultInteractivity(ax); catch, end
            hs = {}; nm = {}; sh = {};
            for k = 1:numel(app.Rois)
                if ~isvalid(app.Rois(k).h), continue; end
                [par, ~] = FCXD_SVv1.roiRead(app.Rois(k).shape, app.Rois(k).h);
                hs{end+1} = FCXD_SVv1.roiDraw(ax, app.Rois(k).shape, par, app.Rois(k).h.Color, ...
                    app.Rois(k).name, 'all'); %#ok<AGROW>
                nm{end+1} = app.Rois(k).name; sh{end+1} = app.Rois(k).shape; %#ok<AGROW>
            end
            b = uigridlayout(g, [1 4]);
            b.Padding = [0 0 0 0];
            b.ColumnWidth = {'1x', 'fit', 'fit', 'fit'};
            uibutton(b, 'Text', 'Looks right - start', 'FontWeight', 'bold', ...
                'BackgroundColor', [0.18 0.44 0.86], 'FontColor', [1 1 1], 'ButtonPushedFcn', @(~, ~) done('start'));
            uibutton(b, 'Text', 'Add ROI', 'ButtonPushedFcn', @(~, ~) addOne());
            uibutton(b, 'Text', 'Start without ROIs', 'ButtonPushedFcn', @(~, ~) done('skip'));
            uibutton(b, 'Text', 'Cancel', 'ButtonPushedFcn', @(~, ~) done('cancel'));
            f.CloseRequestFcn = @(~, ~) done('cancel');
            uiwait(f);
            if strcmp(choice, 'start')
                % SV, November 16, 2026: I changed
                % % copy the checked shapes back to the Live tab and confirm
                % for k = 1:numel(app.Rois)
                %     if isvalid(app.Rois(k).h), delete(app.Rois(k).h); end
                % end
                % app.Rois = struct('name', {}, 'shape', {}, 'h', {});
                % for k = 1:numel(hs)
                %     if isvalid(hs{k})
                %         [par, ~] = FCXD_SVv1.roiRead(sh{k}, hs{k});
                %         app.roiMake(nm{k}, sh{k}, par, false);
                %     end
                % end
                % app.roiConfirm();
                % to this:
                % (v1.6.5, rig bug 2026-11-16, Sam: "this scanrio is a bug that wont let me out". Confirm ROIs asked
                % its mouse question (empty box photo) in the main window while this modal window was still open:
                % neither could be clicked. The checked shapes are read, this window closes, THEN Confirm ROIs)
                par = cell(1, numel(hs)); ok = false(1, numel(hs));
                for k = 1:numel(hs)
                    if isvalid(hs{k}), [par{k}, ~] = FCXD_SVv1.roiRead(sh{k}, hs{k}); ok(k) = true; end
                end
                if isvalid(f), delete(f); end
                drawnow;
                for k = 1:numel(app.Rois)
                    if isvalid(app.Rois(k).h), delete(app.Rois(k).h); end
                end
                app.Rois = struct('name', {}, 'shape', {}, 'h', {});
                for k = find(ok), app.roiMake(nm{k}, sh{k}, par{k}, false); end
                app.roiConfirm();
                %
            end
            if isvalid(f), delete(f); end

            function done(c)
                choice = c;
                uiresume(f);
            end
            function addOne()
                [n2, s2] = app.roiAskNameShape(nm);
                if isempty(n2) || isempty(s2) || any(strcmp(nm, n2)), return; end
                figure(f);
                hs{end+1} = FCXD_SVv1.roiDraw(ax, s2, [], app.roiColor(n2, numel(nm) + 1), n2, 'all');
                nm{end+1} = n2; sh{end+1} = s2;
            end
        end

        % ------------------------------------------------------------ presets
        function buildPresetButtons(app)
            g = app.U.presetGrid;
            delete(g.Children);
            [names, ~] = app.allPresets();
            n = numel(names);
            g.ColumnWidth = [{58}, repmat({'fit'}, 1, n), {'1x', 'fit'}];
            l = uilabel(g, 'Text', 'Presets:', 'FontWeight', 'bold');
            place(l, 1, 1);
            app.U.presetBtns = gobjects(1, n);
            for k = 1:n
                b = uibutton(g, 'Text', names{k}, 'ButtonPushedFcn', @(~, ~) app.applyPreset(names{k}));
                place(b, 1, k + 1);
                app.U.presetBtns(k) = b;
            end
            app.U.savePreset = uibutton(g, 'Text', 'Save as preset', ...
                'ButtonPushedFcn', @(~, ~) app.savePreset());
            place(app.U.savePreset, 1, n + 3);
        end

        function [names, protos] = allPresets(app) %#ok<MANU>
            B = FCXD_SVv1.builtinPresets();
            names = {B.name};
            protos = {B.protocol};
            d = FCXD_SVv1.presetDir();
            f = dir(fullfile(d, '*.mat'));
            for k = 1:numel(f)
                try
                    s = load(fullfile(d, f(k).name), 'protocol');
                    [~, nm] = fileparts(f(k).name);
                    if any(strcmp(names, nm)), continue; end
                    names{end+1} = nm; %#ok<AGROW>
                    protos{end+1} = s.protocol; %#ok<AGROW>
                catch
                end
            end
        end

        % SV, November 16, 2026: I added
        function setLiveOn(app, on)
            % (v1.6.5, Sam 2026-11-16: "next to the tracking etup button there should be a checkbox for if we want to use quicktrack
            % at all. sometimes not")
            % the QuickTrack checkbox: live tracking during sessions on/off (saved with the rig settings)
            app.P.trk.liveOn = logical(on);
            app.saveSettings();
            if isfield(app.U, 'trkOn') && isvalid(app.U.trkOn) && ~isequal(app.U.trkOn.Value, logical(on)), app.U.trkOn.Value = logical(on); end
            % SV, November 16, 2026: I added
            % (v1.6.6, Sam 2026-11-16: "also when quicktrack box isn't checked, its setup box should be greyed out")
            % QuickTrack setup is greyed out while QuickTrack is off, and closes if it was open
            if isfield(app.U, 'trkSetupBtn') && isvalid(app.U.trkSetupBtn)
                app.U.trkSetupBtn.Enable = FCXD_SVv1.ifelse(on, 'on', 'off');
            end
            if ~on && app.setupVisible(), app.showTrackingSetup(false); end
            %
            app.logMsg(sprintf('QuickTrack (live tracking) %s.', FCXD_SVv1.ifelse(on, 'on', 'off: sessions are recorded without live tracking')));
            try app.updateTiles(true); catch, end
        end

        function tf = launchNeedsPhoto(app, P)
            % (v1.6.5) Launch asks for the Day's first empty box photo: camera on, live tracking on, none for this Day yet
            tf = P.run_PG && isfield(P, 'trk') && P.trk.liveOn && ~app.dayPhoto();
        end

        function trkConfirm(app)
            % (v1.6.5, Sam 2026-11-16: "run should say confirm like i reuqested. and you shouldnt be able to run without hitting
            % confirm if quicktracking is on. when you confirm for one sessionit should stay confirmed for all sessions after")
            % QuickTrack setup's Confirm: leaves the setup and marks it confirmed (saved with the rig settings, so it
            % stays for every later session, also after a restart)
            if ~(isfield(app.P.trk, 'confirmed') && isequal(app.P.trk.confirmed, true))
                app.P.trk.confirmed = true;
                app.saveSettings();
                app.logMsg('QuickTrack setup confirmed (kept for the next sessions).');
            end
            app.showTrackingSetup(false);
        end

        function scheduleForDay(app, id)
            % (v1.6.5, Sam: "for habituation, use the every poke reward schedule, but for retrieval and training use
            % variable interval. set as defaults") the Experiment ID's Day sets the reward schedule: HabD -> Every poke,
            % TrainD / Retr -> Variable interval, test runs -> Every poke (like the Test run preset). Typing an ID
            % sets it; the Reward schedule dropdown (or a preset) still changes it afterwards; the start box shows it.
            want = '';
            try
                % SV, December 9, 2026: I changed
                % I = fcxd_parse_id(id);
                % to this:  (v1.7.8: with the ID-folder switch off nothing is read from the ID, so no schedule follows)
                I = app.parseId(id);
                %
                if isfield(I, 'isTest') && I.isTest
                    want = 'every_poke';
                % SV, December 9, 2026: I changed
                % elseif I.ok
                % to this:  (v1.7.8: a free Day tag, e.g. OFT, sets no FCXD schedule, even "Habitat" or "Training2")
                elseif I.ok && ~(isfield(I, 'isFree') && I.isFree)
                %
                    d = lower(I.day);
                    if startsWith(d, 'hab'), want = 'every_poke'; elseif startsWith(d, 'train') || startsWith(d, 'retr'), want = 'vi'; end
                end
            catch
            end
            if isempty(want) || strcmp(want, app.P.rewardSchedule), return; end
            app.setP('rewardSchedule', want);
            app.logMsg(sprintf('Reward schedule: %s (the default for %s).', FcxdRewardLogger.scheduleLabel(want), ...
                FCXD_SVv1.ifelse(strcmp(want, 'vi'), 'Training and Retrieval', 'Habituation and test runs')));
        end
        %

        function applyPreset(app, name)
            [names, protos] = app.allPresets();
            k = find(strcmp(names, name), 1);
            if isempty(k), return; end
            pr = protos{k};
            fn = fieldnames(pr);
            for j = 1:numel(fn)
                if isfield(app.P, fn{j}), app.P.(fn{j}) = pr.(fn{j}); end
            end
            app.syncUI();
            app.drawDesign();
            app.logMsg(sprintf('Preset "%s" applied (%d events, about %.0f min).', name, ...
                size(app.P.expdesign, 2), app.estimateMinutes()));
            % SV, November 11, 2026: I added
            if ~isfield(pr, 'rewardSchedule')     % preset saved before v1.4
                app.logMsg(sprintf('Preset "%s" has no reward schedule, kept "%s".', name, ...
                    FcxdRewardLogger.scheduleLabel(app.P.rewardSchedule)));
            end
            %
        end

        function savePreset(app)
            if app.Quiet, return; end
            a = inputdlg('Name for this preset:', 'Save as preset', [1 40]);
            figure(app.Fig);
            if isempty(a) || isempty(strtrim(a{1})), return; end
            nm = strtrim(a{1});
            if any(ismember(nm, '\/:*?"<>|'))
                app.say('A preset name cannot contain \ / : * ? " < > |', 'Save as preset');
                return;
            end
            B = FCXD_SVv1.builtinPresets();
            if any(strcmp({B.name}, nm))
                app.say(['"' nm '" is a built-in preset. Pick another name.'], 'Save as preset');
                return;
            end
            protocol = FCXD_SVv1.protocolOf(app.P); %#ok<NASGU>
            d = FCXD_SVv1.presetDir();
            if ~isfolder(d), mkdir(d); end
            save(fullfile(d, [nm '.mat']), 'protocol');
            app.buildPresetButtons();
            app.logMsg(['Saved preset "' nm '"']);
        end

        % ---------------------------------------------------- right column
        function buildRigPanel(app, g)
            % SV, November 12, 2026: I changed
            % col = uigridlayout(g, [3 1]);
            % col.Layout.Row = 1; col.Layout.Column = 3;
            % col.Padding = [0 0 0 0];
            % % SV, November 12, 2026: I changed
            % % col.RowHeight = {232, '1x', 190};
            % % to this:
            % col.RowHeight = {232, '1x', 300};   % Video jobs: + compress/pause/CPU/video look rows
            % %
            %
            % % hardware
            % p = uipanel(col, 'Title', 'Rig', 'FontWeight', 'bold');
            % gl = uigridlayout(p, [6 4]);
            % gl.ColumnWidth = {105, '1x', 70, 20};
            % gl.RowHeight = repmat({24}, 1, 6);
            % to this:
            % (v1.5.10, Sam's pick B: Rig goes under Session in the left column, one line per device;
            % the right column is Run on top and Video jobs below, which gets the rest)
            % SV, November 13, 2026: I changed
            % col = uigridlayout(g, [2 1]);
            % col.Layout.Row = 1; col.Layout.Column = 3;
            % col.Padding = [0 0 0 0];
            % col.RowHeight = {290, '1x'};
            % to this:
            % (v1.6.3: column 5 of the main grid; a drag bar between Run and Video jobs, row 2)
            % SV, November 20, 2026: I changed
            % col = uigridlayout(g, [3 1]);
            % col.Layout.Row = 1; col.Layout.Column = 5;
            % col.Padding = [0 0 0 0]; col.RowSpacing = 2;
            % col.RowHeight = {290, 8, '1x'};
            % to this:  (v1.7.1, Sam: "make the background jobs section a bit shorter (and make a scroller ...) to make
            % room for another window that re-runs videos through quicktrack"; pick A: Re-track under Video jobs, row 4.
            % Video jobs keeps the rest and its list scrolls)
            % SV, November 20, 2026: I changed
            % col = uigridlayout(g, [4 1]);
            % col.Layout.Row = 1; col.Layout.Column = 5;
            % col.Padding = [0 0 0 0]; col.RowSpacing = 2;
            % col.RowHeight = {290, 8, '1x', 196};
            % to this:  (Sam: "if i want can i enlarge the retrack window": a drag bar between them, row 4; Re-track row 5)
            col = uigridlayout(g, [5 1]);
            col.Layout.Row = 1; col.Layout.Column = 5;
            col.Padding = [0 0 0 0]; col.RowSpacing = 2;
            % SV, November 21, 2026: I changed
            % col.RowHeight = {290, 8, '1x', 8, FCXD_SVv1.layoutDefaults().retrack};
            % to this:  (v1.7.3: Run's default from layoutDefaults too, 190 px)
            col.RowHeight = {FCXD_SVv1.layoutDefaults().run, 8, '1x', 8, FCXD_SVv1.layoutDefaults().retrack};
            %
            %
            %
            %
            app.U.rightCol = col;

            % hardware (left column, under Session)
            p = uipanel(app.U.leftCol, 'Title', 'Rig', 'FontWeight', 'bold');
            % SV, November 13, 2026: I changed
            % p.Layout.Row = 2; p.Layout.Column = 1;
            % to this:
            p.Layout.Row = 3; p.Layout.Column = 1;     % (v1.6.3: row 2 is the drag bar under Session)
            %
            app.U.rigPanel = p;
            gl = uigridlayout(p, [5 4]);
            gl.ColumnWidth = {105, '1x', 70, 20};
            gl.RowHeight = repmat({24}, 1, 5);
            gl.RowSpacing = 6; gl.Padding = [10 6 10 6];
            %
            ports = FCXD_SVv1.listPorts(app.Simulate);

            l = uilabel(gl, 'Text', 'Control Arduino'); place(l, 1, 1);
            app.U.ctrlPort = uidropdown(gl, 'Items', union(ports, {app.P.controlPort}, 'stable'), ...
                'Value', app.P.controlPort, 'ValueChangedFcn', @(s, ~) app.setP('controlPort', s.Value));
            place(app.U.ctrlPort, 1, 2);
            app.U.ctrlConnect = uibutton(gl, 'Text', 'Connect', 'ButtonPushedFcn', @(~, ~) app.connectControl(true));
            place(app.U.ctrlConnect, 1, 3);
            app.U.ctrlLamp = uilamp(gl, 'Color', [0.6 0.6 0.6]); place(app.U.ctrlLamp, 1, 4);

            l = uilabel(gl, 'Text', 'Reward Arduino'); place(l, 2, 1);
            app.U.rewPort = uidropdown(gl, 'Items', union(ports, {app.P.rewardPort}, 'stable'), ...
                'Value', app.P.rewardPort, 'ValueChangedFcn', @(s, ~) app.setP('rewardPort', s.Value));
            place(app.U.rewPort, 2, 2);
            app.U.beamState = uidropdown(gl, 'Items', {'beam 0=broken', 'beam 1=broken'}, ...
                'ItemsData', [0 1], 'Value', app.P.beamBrokenState, ...
                'Tooltip', 'reward_sketch / reward_every_poke: 0 (LOW) = beam broken. reward_sketch2: 1.', ...
                'ValueChangedFcn', @(s, ~) app.setP('beamBrokenState', s.Value));
            place(app.U.beamState, 2, [3 4]);

            l = uilabel(gl, 'Text', 'Speaker'); place(l, 3, 1);
            app.U.audioDev = uidropdown(gl, 'Items', {'(not loaded)'}, 'ValueChangedFcn', @(s, ~) app.pickAudio(s.Value));
            place(app.U.audioDev, 3, 2);
            app.U.testTone = uibutton(gl, 'Text', 'Test 1 s', 'ButtonPushedFcn', @(~, ~) app.testTone());
            place(app.U.testTone, 3, 3);
            app.U.audioLamp = uilamp(gl, 'Color', [0.6 0.6 0.6]); place(app.U.audioLamp, 3, 4);

            % tone loudness (option C): the app's own output level, not the Windows volume
            app.U.volLabel = uilabel(gl, 'Text', 'Volume 100%'); place(app.U.volLabel, 4, 1);
            % SV, December 9, 2026: I changed
            % app.U.volSlider = uislider(gl, 'Limits', [0 100], 'Value', app.P.volume, ...
            %     'MajorTicks', [], 'MinorTicks', [], ...
            %     'Tooltip', 'Tone loudness for Training/Retrieval. "Tone sound on" (Design) off = silent tones.', ...
            %     'ValueChangingFcn', @(~, e) set(app.U.volLabel, 'Text', sprintf('Volume %d%%', round(e.Value))), ...
            %     'ValueChangedFcn', @(s, ~) app.setP('volume', round(s.Value)));
            % place(app.U.volSlider, 4, [2 3]);
            % to this:
            % (v1.7.8, Sam 2026-12-09: "a - and one end and a + at the other end so you can change it unit by unit
            % (same with the volume baar)". 5% a press, the step in the layout picture he picked)
            vg = uigridlayout(gl, [1 3]); vg.Padding = [0 0 0 0]; vg.ColumnSpacing = 4;
            vg.ColumnWidth = {20, '1x', 20}; place(vg, 4, [2 3]);
            app.U.volMinus = uibutton(vg, 'Text', char(8722), 'FontSize', 12, 'Tooltip', 'Volume down 5%', ...
                'ButtonPushedFcn', @(~, ~) app.volNudge(-5));
            app.U.volSlider = uislider(vg, 'Limits', [0 100], 'Value', app.P.volume, ...
                'MajorTicks', [], 'MinorTicks', [], ...
                'Tooltip', 'Tone loudness for Training/Retrieval. "Tone sound on" (Design) off = silent tones.', ...
                'ValueChangingFcn', @(~, e) set(app.U.volLabel, 'Text', sprintf('Volume %d%%', round(e.Value))), ...
                'ValueChangedFcn', @(s, ~) app.setP('volume', round(s.Value)));
            app.U.volPlus = uibutton(vg, 'Text', '+', 'FontSize', 12, 'Tooltip', 'Volume up 5%', ...
                'ButtonPushedFcn', @(~, ~) app.volNudge(5));
            %

            % SV, November 12, 2026: I changed
            % l = uilabel(gl, 'Text', 'Camera'); place(l, 5, 1);
            % cg = uigridlayout(gl, [1 3]); cg.Padding = [0 0 0 0]; place(cg, 5, [2 3]);
            % app.U.camPreview = uibutton(cg, 'Text', 'Preview', 'ButtonPushedFcn', @(~, ~) app.camAction('preview'));
            % app.U.camROI = uibutton(cg, 'Text', 'Draw ROI', 'ButtonPushedFcn', @(~, ~) app.camAction('roi'));
            % app.U.camReset = uibutton(cg, 'Text', 'Reset ROI', 'ButtonPushedFcn', @(~, ~) app.camAction('reset'));
            % app.U.camLamp = uilamp(gl, 'Color', [0.6 0.6 0.6]); place(app.U.camLamp, 5, 4);
            %
            % app.U.rigMsg = uilabel(gl, 'Text', '', 'FontSize', 11, 'WordWrap', 'on');
            % place(app.U.rigMsg, 6, [1 2]);
            % app.U.setupBtn = uibutton(gl, 'Text', 'Setup check', ...
            %     'Tooltip', 'What this computer needs for FCXD_SVv1, what is missing, and how to get it', ...
            %     'ButtonPushedFcn', @(~, ~) app.showSetup());
            % place(app.U.setupBtn, 6, [3 4]);
            % app.showSound();
            % to this:
            % (v1.5.10, Sam's pick: old FCXD's camera crop buttons "Draw ROI" / "Reset ROI" removed;
            % the camera always records the full picture. Setup check moved next to Help & pins.
            % The "Missing: ..." note sits beside Preview.)
            l = uilabel(gl, 'Text', 'Camera'); place(l, 5, 1);
            % SV, November 13, 2026: I changed
            % cg = uigridlayout(gl, [1 2]); cg.Padding = [0 0 0 0]; cg.ColumnSpacing = 6;
            % cg.ColumnWidth = {80, '1x'};
            % to this:
            % (v1.6.5, Sam: "the cameras write rate should print next to camera in rig"; spec
            % design\camera_write_rate_in_rig_panel (Sam 2026-11-13).md: Preview | MB/s | the Missing note)
            % SV, December 9, 2026: I changed
            % cg = uigridlayout(gl, [1 3]); cg.Padding = [0 0 0 0]; cg.ColumnSpacing = 6;
            % cg.ColumnWidth = {80, 'fit', '1x'};
            % to this:  (v1.7.8: a Reconnect button beside Preview, see camAction('reconnect'))
            cg = uigridlayout(gl, [1 4]); cg.Padding = [0 0 0 0]; cg.ColumnSpacing = 6;
            cg.ColumnWidth = {80, 90, 'fit', '1x'};
            %
            place(cg, 5, [2 3]);
            app.U.camPreview = uibutton(cg, 'Text', 'Preview', 'ButtonPushedFcn', @(~, ~) app.camAction('preview'));
            % SV, December 9, 2026: I added
            % (v1.7.8, Sam 2026-12-09, after the camera stopped sending pictures twice on the rig: "i had to close
            % the app and reopen it to get the camera live feed reconnected")
            app.U.camReconnect = uibutton(cg, 'Text', 'Reconnect', 'ButtonPushedFcn', @(~, ~) app.camAction('reconnect'), ...
                'Tooltip', ['Drops the camera and finds it again, without closing FCXD. Use it when the live ' ...
                'picture freezes or Empty box photo says the camera sent no picture. It does not touch the ' ...
                'video jobs, and it is refused while a session is recording.']);
            %
            % SV, November 13, 2026: I added  (v1.6.5)
            app.U.camRate = uilabel(cg, 'Text', '', 'FontSize', 11, 'Tooltip', ['Disk speed needed by the raw video ' ...
                '(MB = 2^20 bytes, as the disk Test). The Record-to disk''s Test speed must be well above this. ' ...
                'While recording: the speed the video is really written at (red if slower).']);
            % SV, November 17, 2026: I added  (v1.6.7)
            app.U.camRate.Tooltip = [app.U.camRate.Tooltip ' Shows ' char(8211) ' until the camera is connected (Preview).'];
            %
            %
            app.U.rigMsg = uilabel(cg, 'Text', '', 'FontSize', 10, 'WordWrap', 'on');
            app.U.camLamp = uilamp(gl, 'Color', [0.6 0.6 0.6]); place(app.U.camLamp, 5, 4);
            app.showSound();
            app.showCamRate();   % SV, November 13, 2026: I added (v1.6.5)
            %

            % SV, November 12, 2026: I changed
            % % run
            % p = uipanel(col, 'Title', 'Run', 'FontWeight', 'bold');
            % gl = uigridlayout(p, [8 2]);
            % gl.ColumnWidth = {'1x', '1x'};
            % gl.RowHeight = {44, 22, 22, 22, 22, 22, '1x', 0};
            % app.U.launch = uibutton(gl, 'Text', 'Launch Experiment', 'FontSize', 16, 'FontWeight', 'bold', ...
            %     'BackgroundColor', [0.85 0.1 0.1], 'FontColor', [1 1 1], 'ButtonPushedFcn', @(~, ~) app.launch());
            % place(app.U.launch, 1, 1);
            % app.U.abort = uibutton(gl, 'Text', 'STOP', 'FontSize', 16, 'FontWeight', 'bold', ...
            %     'Enable', 'off', 'ButtonPushedFcn', @(~, ~) app.abort());
            % place(app.U.abort, 1, 2);
            % app.U.stPhase  = uilabel(gl, 'Text', 'Idle', 'FontWeight', 'bold'); place(app.U.stPhase, 2, [1 2]);
            % app.U.stTime   = uilabel(gl, 'Text', ''); place(app.U.stTime, 3, [1 2]);
            % app.U.stVideo  = uilabel(gl, 'Text', ''); place(app.U.stVideo, 4, [1 2]);
            % app.U.stReward = uilabel(gl, 'Text', ''); place(app.U.stReward, 5, [1 2]);
            % app.U.stLast   = uilabel(gl, 'Text', '', 'FontSize', 10, 'FontColor', [0.4 0.4 0.4]);
            % place(app.U.stLast, 6, [1 2]);
            % app.U.log = uitextarea(gl, 'Editable', 'off', 'FontSize', 11, 'Value', {''});
            % place(app.U.log, 7, [1 2]);
            % to this:
            % (v1.5.10, Sam's pick C "minimal": Launch / STOP, one status line = colored state tag +
            % grey summary (warnings in red), and the log gets the rest. Elapsed / Video / Rewards
            % lines and the raw reward-Arduino line are gone; the schedule is logged at the start.)
            p = uipanel(col, 'Title', 'Run', 'FontWeight', 'bold');
            p.Layout.Row = 1;
            gl = uigridlayout(p, [3 2]);
            gl.ColumnWidth = {'1x', '1x'};
            gl.RowHeight = {44, 22, '1x'};
            app.U.launch = uibutton(gl, 'Text', 'Launch Experiment', 'FontSize', 16, 'FontWeight', 'bold', ...
                'BackgroundColor', [0.85 0.1 0.1], 'FontColor', [1 1 1], 'ButtonPushedFcn', @(~, ~) app.launch());
            place(app.U.launch, 1, 1);
            app.U.abort = uibutton(gl, 'Text', 'STOP', 'FontSize', 16, 'FontWeight', 'bold', ...
                'Enable', 'off', 'ButtonPushedFcn', @(~, ~) app.abort());
            place(app.U.abort, 1, 2);
            % SV, December 4, 2026: I changed
            % sg = uigridlayout(gl, [1 2]); sg.Padding = [0 0 0 0]; sg.ColumnSpacing = 8;
            % sg.ColumnWidth = {'fit', '1x'};
            % to this:  (v1.7.6: + a "Full log" button at the right end: every line since start-up, LogFile)
            sg = uigridlayout(gl, [1 3]); sg.Padding = [0 0 0 0]; sg.ColumnSpacing = 8;
            sg.ColumnWidth = {'fit', '1x', 56};
            %
            place(sg, 2, [1 2]);
            app.U.stTag = uilabel(sg, 'Text', '  Ready  ', 'FontWeight', 'bold', 'FontColor', [1 1 1], ...
                'BackgroundColor', FCXD_SVv1.runTagColor('Ready'), 'HorizontalAlignment', 'center');
            app.U.stSummary = uilabel(sg, 'Text', '', 'FontColor', [0.45 0.45 0.45]);
            % SV, December 4, 2026: I added  (v1.7.6)
            app.U.fullLog = uibutton(sg, 'Text', 'Full log', 'FontSize', 10, ...
                'Tooltip', 'Every event since FCXD started, with times (the box shows the newest 1,000)', ...
                'ButtonPushedFcn', @(~, ~) app.openFullLog());
            %
            app.U.log = uitextarea(gl, 'Editable', 'off', 'FontSize', 11, 'Value', {''});
            place(app.U.log, 3, [1 2]);
            %

            % video jobs
            p = uipanel(col, 'Title', 'Video jobs (background)', 'FontWeight', 'bold');
            % SV, November 12, 2026: I added
            % SV, November 13, 2026: I changed
            % p.Layout.Row = 2;     % v1.5.10: under Run, takes the rest of the right column
            % to this:
            p.Layout.Row = 3;     % v1.5.10: under Run, takes the rest of the right column (v1.6.3: row 2 = drag bar)
            %
            %
            % SV, November 20, 2026: I added
            % (v1.7.1, Sam's pick A) the Re-track panel under Video jobs: recorded sessions tracked again with the live
            % tracker, several at once, faster than live (FcxdRetrack; the worker is fcxd_retrack_session)
            prt = uipanel(col, 'Title', 'Re-track', 'FontWeight', 'bold');
            prt.Layout.Row = 5;
            try
                app.Retrack = FcxdRetrack(app, prt);
            catch e
                app.Retrack = [];
                uilabel(prt, 'Text', ['Re-track is not available: ' e.message], 'WordWrap', 'on', 'Position', [8 8 460 60]);
            end
            %
            % SV, November 12, 2026: I changed
            % gl = uigridlayout(p, [2 3]);
            % gl.RowHeight = {'1x', 24};
            % gl.ColumnWidth = {'1x', '1x', '1x'};
            % app.U.jobTable = uitable(gl, 'ColumnName', {'Session', 'State', '%', 'Message'}, ...
            %     'RowName', {}, 'ColumnWidth', {110, 70, 35, 'auto'});
            % place(app.U.jobTable, 1, [1 3]);
            % app.U.openData = uibutton(gl, 'Text', 'Open data folder', 'ButtonPushedFcn', @(~, ~) winopen(app.P.dataDir));
            % place(app.U.openData, 2, 1);
            % app.U.retryJob = uibutton(gl, 'Text', 'Retry failed jobs', 'ButtonPushedFcn', @(~, ~) app.retryJobs());
            % place(app.U.retryJob, 2, 2);
            % to this:
            % (layout P2 + fold-out O2, Sam 2026-11-12): compress checkbox + Pause, CPU meter,
            % video look, "More video options" (row 5, 0 = folded), job table, buttons
            % SV, November 12, 2026: I changed
            % gl = uigridlayout(p, [8 3]);
            % gl.RowHeight = {22, 16, 14, 22, 22, 0, '1x', 24};
            % gl.RowSpacing = 4;
            % gl.ColumnWidth = {'1x', '1x', '1x'};
            % app.U.jobGrid = gl;
            % app.U.compressNow = uicheckbox(gl, 'Text', 'Compress right after each session', ...
            %     'Value', logical(app.P.compressNow), ...
            %     'Tooltip', 'Off: new videos wait until you press Resume', ...
            %     'ValueChangedFcn', @(s, ~) app.setP('compressNow', s.Value));
            % place(app.U.compressNow, 1, [1 2]);
            % app.U.pauseBtn = uibutton(gl, 'Text', 'Pause', ...
            %     'Tooltip', 'Pause or resume video compression. The recording itself is never affected.', ...
            %     'ButtonPushedFcn', @(~, ~) app.togglePause());
            % place(app.U.pauseBtn, 1, 3);
            %
            % cg = uigridlayout(gl, [1 3]); cg.Padding = [0 0 0 0]; cg.ColumnSpacing = 6;
            % cg.ColumnWidth = {28, '1x', 150};
            % place(cg, 2, [1 3]);
            % to this:
            % (v1.5.10, Sam's pick A "matching wording": Compress / Upload each get a checkbox and a
            % "... now" button side by side; rows waiting for them say "waiting to compress" /
            % "waiting to upload". Pause only pauses running jobs, so it moves to the CPU row.)
            gl = uigridlayout(p, [10 3]);
            gl.RowHeight = {22, 22, 0, 22, 14, 22, 22, 0, '1x', 24};
            gl.RowSpacing = 4;
            gl.ColumnWidth = {'1x', '1x', '1x'};
            app.U.jobGrid = gl;
            app.U.optsRow = 8;          % "More video options" fold-out row
            app.U.upHintRow = 3;        % "Set Copy to Box first" row
            % SV, November 13, 2026: I changed
            % app.U.compressNow = uicheckbox(gl, 'Text', 'Compress right after each session', ...
            %     'Value', logical(app.P.compressNow), ...
            %     'Tooltip', 'Off: new videos wait ("waiting to compress") until you press Compress now', ...
            %     'ValueChangedFcn', @(s, ~) app.setP('compressNow', s.Value));
            % place(app.U.compressNow, 1, [1 2]);
            % app.U.compressNowBtn = uibutton(gl, 'Text', 'Compress now', ...
            %     'Tooltip', 'Start every video that is waiting to compress', ...
            %     'ButtonPushedFcn', @(~, ~) app.releaseJobs('compress'));
            % place(app.U.compressNowBtn, 1, 3);
            % app.U.uploadNow = uicheckbox(gl, 'Text', 'Upload to Box right after each session', ...
            %     'Value', logical(app.P.uploadNow), ...
            %     'Tooltip', 'Off: compressed videos wait ("waiting to upload") until you press Upload now', ...
            %     'ValueChangedFcn', @(s, ~) app.setP('uploadNow', s.Value));
            % place(app.U.uploadNow, 2, [1 2]);
            % app.U.uploadNowBtn = uibutton(gl, 'Text', 'Upload now', ...
            %     'Tooltip', 'Upload every video that is waiting to upload', ...
            %     'ButtonPushedFcn', @(~, ~) app.releaseJobs('upload'));
            % place(app.U.uploadNowBtn, 2, 3);
            % to this:
            % (v1.6.4, Sam: Pause jobs + Resume jobs, "that way we can get rid of the compress now and upload
            % now buttons". Resume jobs now also starts every video waiting to compress or upload. The two
            % buttons still exist, hidden, so older code and tests that reach them keep working)
            app.U.compressNow = uicheckbox(gl, 'Text', 'Compress right after each session', ...
                'Value', logical(app.P.compressNow), ...
                'Tooltip', 'Off: new videos wait ("waiting to compress") until you press Resume jobs', ...
                'ValueChangedFcn', @(s, ~) app.setP('compressNow', s.Value));
            place(app.U.compressNow, 1, [1 3]);
            app.U.compressNowBtn = uibutton(gl, 'Text', 'Compress now', 'Visible', 'off', ...
                'ButtonPushedFcn', @(~, ~) app.releaseJobs('compress'));
            place(app.U.compressNowBtn, 1, 3);
            app.U.uploadNow = uicheckbox(gl, 'Text', 'Upload to Box right after each session', ...
                'Value', logical(app.P.uploadNow), ...
                'Tooltip', 'Off: compressed videos wait ("waiting to upload") until you press Resume jobs', ...
                'ValueChangedFcn', @(s, ~) app.setP('uploadNow', s.Value));
            place(app.U.uploadNow, 2, [1 3]);
            app.U.uploadNowBtn = uibutton(gl, 'Text', 'Upload now', 'Visible', 'off', ...
                'ButtonPushedFcn', @(~, ~) app.releaseJobs('upload'));
            place(app.U.uploadNowBtn, 2, 3);
            %
            app.U.uploadHint = uilabel(gl, 'Text', 'Set Copy to Box first (Session panel)', ...
                'FontSize', 10, 'FontColor', [0.45 0.45 0.45], 'Visible', 'off');
            % SV, November 13, 2026: I changed
            % place(app.U.uploadHint, 3, [1 3]);
            % to this:
            % (v1.6.2, Sam: "the include raw avi check box is more related to video jobs background, so
            % maybe it should go there. give it a more descriptive name too." Row 3 is now a small grid:
            % the "Set Copy to Box first" hint, the raw .avi checkbox, its warning; showBoxCopy sizes it)
            g3 = uigridlayout(gl, [3 1]); g3.Padding = [0 0 0 0]; g3.RowSpacing = 1; g3.RowHeight = {14, 20, 0};
            place(g3, 3, [1 3]);
            app.U.jobRawGrid = g3;
            app.U.uploadHint.Parent = g3; place(app.U.uploadHint, 1, 1);
            app.U.copyRaw = uicheckbox(g3, 'Text', 'Also upload the raw .avi to Box (large, ~50 GB per session)', ...
                'Value', app.P.copyRaw, ...
                'Tooltip', 'The raw video goes to og_large_vids\<experiment>_og_large_vids\<Day> next to the Box experiment folder; it also stays on this PC', ...   % SV, November 21, 2026: I changed <Copy to Box>\og_raw_vids (v1.6.9; before: <Copy to Box>\<group>_<Day>\og_large_vids) to this (v1.7.3)
                'ValueChangedFcn', @(s, ~) app.setP('copyRaw', s.Value));
            place(app.U.copyRaw, 2, 1);
            app.U.rawWarn = uilabel(g3, 'FontSize', 9, 'WordWrap', 'on', ...
                'FontColor', [0.52 0.33 0.02], 'BackgroundColor', [1 0.94 0.80], ...
                'Text', [' Big upload can overlap next recording and drop frames or crash.' ...
                         ' Raw stays in the og_large_vids folder.']);   % SV, November 21, 2026: I changed og_raw_vids (v1.6.9; before og_large_vids) to the og_large_vids folder (v1.7.3, one for all experiments)
            place(app.U.rawWarn, 3, 1);
            app.showBoxCopy();
            %

            % SV, November 13, 2026: I changed
            % cg = uigridlayout(gl, [1 4]); cg.Padding = [0 0 0 0]; cg.ColumnSpacing = 6;
            % cg.ColumnWidth = {28, '1x', 160, 64};
            % to this:
            % (v1.6.4, Sam: "pause should say 'pause jobs'. and right next to it should be 'resume jobs'")
            cg = uigridlayout(gl, [1 5]); cg.Padding = [0 0 0 0]; cg.ColumnSpacing = 6;
            cg.ColumnWidth = {28, '1x', 150, 78, 88};
            %
            place(cg, 4, [1 3]);
            %
            uilabel(cg, 'Text', 'CPU', 'FontSize', 11);
            mg = uigridlayout(cg, [1 2]); mg.Padding = [0 0 0 0]; mg.ColumnSpacing = 0;
            mg.ColumnWidth = {'0.1x', '100x'};
            app.U.cpuFill  = uilabel(mg, 'Text', '', 'BackgroundColor', [0.11 0.62 0.46]);
            app.U.cpuTrack = uilabel(mg, 'Text', '', 'BackgroundColor', [0.86 0.86 0.86]);
            app.U.cpuMeter = mg;
            % SV, November 13, 2026: I changed
            % app.U.cpuText = uilabel(cg, 'Text', '', 'FontSize', 11, ...
            %     'Tooltip', 'CPU used by everything except the video job');
            % to this:  (v1.6.4, Sam: the bar = the whole computer's CPU, as in Task Manager)
            app.U.cpuText = uilabel(cg, 'Text', '', 'FontSize', 11, ...
                'Tooltip', ['CPU of the whole computer (as in Task Manager). Video jobs pause by themselves when ' ...
                'OTHER programs use > 70% or the camera is > 100 frames behind, and go on after 10 s calm']);
            %
            % SV, November 12, 2026: I changed
            % app.U.cpuHint = uilabel(gl, 'FontSize', 10, 'FontColor', [0.45 0.45 0.45], ...
            %     'Text', 'Pauses by itself if the PC gets busy or the camera falls behind.');
            % place(app.U.cpuHint, 3, [1 3]);
            %
            % lg = uigridlayout(gl, [1 2]); lg.Padding = [0 0 0 0]; lg.ColumnSpacing = 4;
            % lg.ColumnWidth = {64, '1x'};
            % place(lg, 4, [1 3]);
            % to this:
            % (v1.5.10: Pause sits with the CPU meter; it pauses running jobs only; rows moved down 2)
            % SV, November 13, 2026: I changed
            % app.U.pauseBtn = uibutton(cg, 'Text', 'Pause', ...
            %     'Tooltip', 'Pause or resume running video jobs. The recording itself is never affected.', ...
            %     'ButtonPushedFcn', @(~, ~) app.togglePause());
            % to this:
            % (v1.6.4, Sam: "pause should say 'pause jobs'. and right next to it should be 'resume jobs'".
            % The one that doesn't apply right now is greyed: showPauseState, also on every CPU update)
            app.U.pauseBtn = uibutton(cg, 'Text', 'Pause jobs', ...
                'Tooltip', 'Pause running video jobs (compressing and uploading). The recording itself is never affected.', ...
                'ButtonPushedFcn', @(~, ~) app.setPause(true));
            app.U.resumeBtn = uibutton(cg, 'Text', 'Resume jobs', ...
                'Tooltip', 'Let paused video jobs go on', ...
                'ButtonPushedFcn', @(~, ~) app.setPause(false));
            %
            % SV, November 13, 2026: I changed
            % app.U.cpuHint = uilabel(gl, 'FontSize', 10, 'FontColor', [0.45 0.45 0.45], ...
            %     'Text', 'Pauses by itself if the PC gets busy or the camera falls behind.');
            % to this:
            % (v1.6.1, Sam: "background jobs pause by themself if...")
            % SV, November 13, 2026: I changed
            % app.U.cpuHint = uilabel(gl, 'FontSize', 10, 'FontColor', [0.45 0.45 0.45], ...
            %     'Text', 'Background jobs pause by themselves if the PC gets busy or the camera falls behind.');
            % to this:  (v1.6.4, rig bug Fib.PMA_02: jobs now wait for the whole recording)
            app.U.cpuHint = uilabel(gl, 'FontSize', 10, 'FontColor', [0.45 0.45 0.45], ...
                'Text', 'Background jobs wait while a session records, and pause by themselves if the PC gets busy.');
            %
            %
            place(app.U.cpuHint, 5, [1 3]);

            lg = uigridlayout(gl, [1 2]); lg.Padding = [0 0 0 0]; lg.ColumnSpacing = 4;
            lg.ColumnWidth = {64, '1x'};
            place(lg, 6, [1 3]);
            %
            uilabel(lg, 'Text', 'Video look');
            app.U.lookGroup = uibuttongroup(lg, 'BorderType', 'none', ...
                'SelectionChangedFcn', @(~, e) app.setVideoLook(e.NewValue.Text));
            app.U.lookBar = uiradiobutton(app.U.lookGroup, 'Text', 'Info bar on top', 'Position', [2 1 112 20]);
            app.U.lookCam = uiradiobutton(app.U.lookGroup, 'Text', 'Camera only', 'Position', [122 1 104 20]);
            mb = uigridlayout(gl, [1 2]); mb.Padding = [0 0 0 0];
            mb.ColumnWidth = {150, '1x'};
            % SV, November 12, 2026: I changed
            % place(mb, 5, [1 3]);
            % to this:
            place(mb, 7, [1 3]);
            %
            app.U.moreBtn = uibutton(mb, 'Text', [char(9656) ' More video options'], ...
                'ButtonPushedFcn', @(~, ~) app.toggleVideoOpts());
            % SV, November 13, 2026: I added
            % (v1.6.4, Sam: "in video jobs background, add a checkbox to make this an option") next to
            % More video options, in the row's free column
            app.U.statsBar = uicheckbox(mb, 'Text', 'Live tracking bar under the video', ...
                'Value', logical(app.P.statsBar), ...
                'Tooltip', ['Sessions tracked live get a second bar under the picture in the .mp4: the Run-tab ' ...
                'numbers as they were at each moment, and platform time + freezing along the session. ' ...
                'Same file; QuickTrack and PMA_Analysis read it as before.'], ...
                'ValueChangedFcn', @(s, ~) app.setP('statsBar', s.Value));
            %

            og = uigridlayout(gl, [3 4]); og.Padding = [0 0 0 0]; og.RowSpacing = 4; og.ColumnSpacing = 4;
            og.ColumnWidth = {80, '1x', 84, '1x'};
            og.RowHeight = {22, 22, 22};
            og.Visible = 'off';
            % SV, November 12, 2026: I changed
            % place(og, 6, [1 3]);
            % to this:
            place(og, app.U.optsRow, [1 3]);
            %
            app.U.videoOpts = og;
            uilabel(og, 'Text', 'Size');
            app.U.optSize = uidropdown(og, 'Items', {'640x480', '800x600', '1024x768'}, ...
                'ValueChangedFcn', @(s, ~) app.setP('resolution', s.Value));
            uilabel(og, 'Text', 'Codec');
            app.U.optCodec = uidropdown(og, 'Items', {'H.265', 'H.264'}, ...
                'Tooltip', 'H.265 = libx265 (smaller files, default); H.264 = libx264', ...
                'ItemsData', {'libx265', 'libx264'}, ...
                'ValueChangedFcn', @(s, ~) app.setP('codec', s.Value));
            uilabel(og, 'Text', 'Quality (CRF)', 'Tooltip', 'Lower = sharper picture and bigger file');
            % SV, November 12, 2026: I changed
            % app.U.optCrf = uieditfield(og, 'numeric', 'Limits', [0 51], 'RoundFractionalValues', 'on', ...
            %     'Tooltip', 'Lower = sharper picture and bigger file', ...
            %     'ValueChangedFcn', @(s, ~) app.setP('crf', s.Value));
            % to this:
            % (v1.5.9, Sam: "the quality crf and read limit should be dropdowns too, with an option
            % to input an answer"): presets + type your own; same limits as before
            app.U.optCrf = uidropdown(og, 'Editable', 'on', 'Items', FCXD_SVv1.videoNumItems('crf'), ...
                'Tooltip', 'Lower = sharper picture and bigger file. Pick one or type a whole number 0-51.', ...
                'ValueChangedFcn', @(s, ~) app.setVideoNum('crf', s));
            %
            uilabel(og, 'Text', 'Speed (preset)', 'Tooltip', 'Faster = less CPU per frame, bigger file');
            app.U.optPreset = uidropdown(og, 'Items', {'ultrafast', 'superfast', 'veryfast', 'faster', ...
                'fast', 'medium', 'slow', 'slower', 'veryslow'}, ...
                'ValueChangedFcn', @(s, ~) app.setP('preset', s.Value));
            uilabel(og, 'Text', 'Read limit (x)', ...
                'Tooltip', 'Read the raw video at most this many times real time (0 = no limit). Keeps the disk free for a recording.');
            % SV, November 12, 2026: I changed
            % app.U.optRead = uieditfield(og, 'numeric', 'Limits', [0 20], ...
            %     'Tooltip', 'Read the raw video at most this many times real time (0 = no limit). Keeps the disk free for a recording.', ...
            %     'ValueChangedFcn', @(s, ~) app.setP('readRate', s.Value));
            % to this:
            app.U.optRead = uidropdown(og, 'Editable', 'on', 'Items', FCXD_SVv1.videoNumItems('readRate'), ...
                'Tooltip', ['Read the raw video at most this many times real time (0 = no limit). Keeps the disk ' ...
                'free for a recording. Pick one or type a number 0-20.'], ...
                'ValueChangedFcn', @(s, ~) app.setVideoNum('readRate', s));
            %
            app.U.optReset = uibutton(og, 'Text', 'Reset to defaults', ...
                'ButtonPushedFcn', @(~, ~) app.resetVideoOpts());
            app.U.optReset.Layout.Row = 3; app.U.optReset.Layout.Column = [3 4];

            % SV, November 12, 2026: I changed
            % app.U.jobTable = uitable(gl, 'ColumnName', {'Session', 'State', '%', 'Message'}, ...
            %     'RowName', {}, 'ColumnWidth', {110, 70, 35, 'auto'});
            % place(app.U.jobTable, 7, [1 3]);
            % app.U.openData = uibutton(gl, 'Text', 'Open data folder', 'ButtonPushedFcn', @(~, ~) winopen(app.P.dataDir));
            % place(app.U.openData, 8, 1);
            % app.U.retryJob = uibutton(gl, 'Text', 'Retry failed jobs', 'ButtonPushedFcn', @(~, ~) app.retryJobs());
            % place(app.U.retryJob, 8, 2);
            % to this:
            % (v1.5.10: State wide enough for "waiting to compress"; rows moved down 2)
            app.U.jobTable = uitable(gl, 'ColumnName', {'Session', 'State', '%', 'Message'}, ...
                'RowName', {}, 'ColumnWidth', {110, 125, 35, 'auto'});
            place(app.U.jobTable, 9, [1 3]);
            app.U.openData = uibutton(gl, 'Text', 'Open data folder', 'ButtonPushedFcn', @(~, ~) winopen(app.P.dataDir));
            place(app.U.openData, 10, 1);
            app.U.retryJob = uibutton(gl, 'Text', 'Retry failed jobs', 'ButtonPushedFcn', @(~, ~) app.retryJobs());
            place(app.U.retryJob, 10, 2);
            %
            app.syncVideoOpts();
            %
            % SV, November 13, 2026: I changed
            % app.U.cajal = uibutton(gl, 'Text', '', 'BackgroundColor', [0.94 0.94 0.94], ...
            %     'ButtonPushedFcn', @(~, ~) app.say(['"All outstanding work, in art as well as in science, ' ...
            %     'results from immense zeal applied to a great idea." - Santiago Ramon y Cajal'], 'Good luck with the experiment'));
            % to this:
            % (v1.6.1, Sam: the blank button becomes "Clear jobs (new experiment)", with a warning first;
            % spec design\clear_jobs_button (Sam 2026-11-13).md. The Cajal quote is gone)
            app.U.cajal = uibutton(gl, 'Text', ['Clear jobs' char(8230)], ...
                'Tooltip', 'Clear jobs (new experiment): remove the finished rows from this list (asks first; no files are deleted)', ...
                'ButtonPushedFcn', @(~, ~) app.clearJobs());
            % SV, November 17, 2026: I added  (v1.6.7: the failed rows can be cleared too)
            app.U.cajal.Tooltip = ['Clear jobs (new experiment): remove the finished rows, and the failed ones if ' ...
                'you choose, from this list (asks first; no files are deleted)'];
            %
            %
            % SV, November 12, 2026: I changed
            % place(app.U.cajal, 2, 3);
            % to this:
            % SV, November 12, 2026: I changed
            % place(app.U.cajal, 8, 3);
            % to this:
            place(app.U.cajal, 10, 3);     % v1.5.10: the buttons row moved down 2
            %
            %
            % SV, November 16, 2026: I added
            % (v1.6.6, Sam: the ID "editable so that it can be changed if we discover an error in the naming", and "Re-ID tool: Yes, both" (re-ID + compress/upload again); pick A, Session tools in Video jobs. Spec: design\session_tools_pick_A (Sam 2026-11-16).md)
            % The row's three buttons move into a 1 x 4 grid with Session tools second.
            bg = uigridlayout(gl, [1 4]); bg.Padding = [0 0 0 0]; bg.ColumnSpacing = 6;
            place(bg, 10, [1 3]);
            app.U.sessTools = uibutton(bg, 'Text', ['Session tools ' char(9662)], ...
                'Tooltip', 'Change a session''s Experiment ID, or compress + upload a session again', ...
                'ButtonPushedFcn', @(~, ~) app.sessToolsMenu());
            btns = {app.U.openData, app.U.sessTools, app.U.retryJob, app.U.cajal};
            for k = 1:4
                btns{k}.Parent = bg; btns{k}.Layout.Row = 1; btns{k}.Layout.Column = k;
            end
            cm = uicontextmenu(app.Fig);
            uimenu(cm, 'Text', ['Change a session''s Experiment ID' char(8230)], 'Tag', 'reid', ...
                'MenuSelectedFcn', @(~, ~) app.reidSession());
            uimenu(cm, 'Text', ['Compress + upload a session again' char(8230)], 'Tag', 'requeue', ...
                'MenuSelectedFcn', @(~, ~) app.requeueSession());
            % SV, December 8, 2026: I added  (v1.7.8, Sam: review "at the end of the experiment or whenever ... for each session")
            uimenu(cm, 'Text', ['Review a session''s shocks' char(8230)], 'Tag', 'review', ...
                'MenuSelectedFcn', @(~, ~) app.reviewShocksPick());
            %
            app.U.sessMenu = cm;
            %
            app.buildJobsA1(gl);   % SV, November 16, 2026: I added (v1.6.6, Video jobs panel pick A1 + R1a)
        end
    end

    % =====================================================================
    % behaviour
    methods
        function refreshAll(app)
            app.drawDesign();
            app.checkDisk(false);
            app.showIdParse(app.P.exp_ID);
        end

        % SV, December 4, 2026: I changed
        % function showIdParse(app, id)
        %     % live read-back of the experiment ID: subject / group / day -> folder
        %     if ~isfield(app.U, 'idParse') || ~isvalid(app.U.idParse), return; end
        %     I = fcxd_parse_id(id);
        %     if ~I.ok
        %         app.U.idParse.Text = I.message;
        %         app.U.idParse.FontColor = [0.8 0 0];
        %         return;
        %     end
        %     % SV, November 12, 2026: I added
        %     if I.isTest      % test1, test2, ...: grey, no subject/day needed
        %         app.U.idParse.Text = sprintf('-> %s\\%s   (test run, not copied to Box)', I.condition, I.sessionName);
        %         app.U.idParse.FontColor = [0.45 0.45 0.45];
        %         return;
        %     end
        %     %
        %     if isempty(I.group), g = 'no group'; else, g = ['group ' I.group]; end
        %     app.U.idParse.Text = sprintf('-> %s\\%s   (subject %s, %s)', I.condition, I.sessionName, I.subject, g);
        %     if isempty(I.message)
        %         app.U.idParse.FontColor = [0 0.5 0];
        %     else
        %         app.U.idParse.FontColor = [0.7 0.45 0];
        %     end
        % end
        % to this:  (v1.7.6, Sam's pick E1: the folder graphic under Copy to Box, its right column = this session's
        % folders, filled in as the ID and the two paths are typed. Rows: the Record to folder, the day folder, the
        % session folder, what that means (or why the ID can't be read), and Box. Grey = already there, green = FCXD
        % will make it, amber = this session folder already exists (Launch asks) or the ID lacks its initials and date,
        % red = can't be used)
        % SV, December 5, 2026: I changed
        % function showIdParse(app, id)
        %     if ~isfield(app.U, 'fold') || ~all(isvalid(app.U.fold)), return; end
        %     if nargin < 2, id = app.U.expID.Value; end
        %     grey = [0.35 0.35 0.35]; green = [0 0.5 0]; amber = [0.75 0.45 0]; red = [0.8 0 0];
        %     F = app.U.fold; L = char(9492);
        %     for k = 1:5, F(k).FontName = 'Consolas'; F(k).Tooltip = ''; F(k).Text = ''; F(k).FontColor = grey; end
        %     % row 1: the Record to folder on this PC
        %     dd = strtrim(char(app.P.dataDir));
        %     if isempty(dd)
        %         F(1).Text = 'Record to is empty'; F(1).FontColor = red;
        %     else
        %         F(1).Text = FCXD_SVv1.shortPath(dd, 30); F(1).Tooltip = dd;
        %         F(1).FontColor = FCXD_SVv1.ifelse(isfolder(dd), grey, green);
        %     end
        %     I = fcxd_parse_id(id);
        %     % row 5: Box (the same folders under Copy to Box)
        %     bd = strtrim(char(app.P.boxDir));
        %     if I.ok && I.isTest
        %         F(5).Text = 'Box: test runs not copied';
        %     elseif isempty(bd) || ~app.P.autoCopy
        %         F(5).Text = 'Box: no copy';
        %     else
        %         F(5).Text = ['Box ' FCXD_SVv1.shortPath(bd, 26)]; F(5).Tooltip = ['The same folders go in ' bd];
        %     end
        %     % rows 2-4: the day folder, the session folder, and what that means
        %     if ~I.ok
        %         F(2).Text = [L ' ?']; F(2).FontColor = red;
        %         w = FCXD_SVv1.wrapWords(I.message, 34);
        %         F(3).Text = w{1}; F(3).FontName = 'Helvetica'; F(3).FontColor = red; F(3).Tooltip = I.message;
        %         if numel(w) > 1, F(4).Text = w{2}; F(4).FontName = 'Helvetica'; F(4).FontColor = red; F(4).Tooltip = I.message; end
        %         return;
        %     end
        %     dayDir = fullfile(dd, I.condition); sesDir = fullfile(dayDir, I.sessionName);
        %     F(2).Text = [L ' ' I.condition]; F(2).Tooltip = dayDir;
        %     F(2).FontColor = FCXD_SVv1.ifelse(~isempty(dd) && isfolder(dayDir), grey, green);
        %     F(3).Text = [' ' L ' ' I.sessionName]; F(3).Tooltip = sesDir; F(3).FontColor = green;
        %     F(4).FontName = 'Helvetica'; F(4).Text = '   new session folder'; F(4).FontColor = green;
        %     if ~isempty(dd) && isfolder(sesDir)
        %         F(3).FontColor = amber; F(4).FontColor = amber;
        %         F(4).Text = '   already there, Launch asks first';
        %     elseif contains(I.message, 'initials')
        %         F(3).FontColor = amber; F(4).FontColor = amber; F(4).Tooltip = I.message;
        %         F(4).Text = ['   add _initials_MonDD (_SV_' datestr(now, 'mmmdd') ')'];
        %     elseif I.isTest
        %         F(4).Text = '   test run';
        %     end
        % end
        % to this:  (Sam 2026-12-05: "D2", "include the ?", "any path name i hover over i want to see the whole path".
        % D2 as built on 12-04: PC = the Record to folder, Box = the Copy to Box folder, then the day folder and the
        % session folder. Grey = the folder is already there, green = FCXD will make it, amber = this session folder
        % already exists (Launch asks) or the ID lacks its initials and date, red = can't be used. Every path row, and
        % the Record to and Copy to Box boxes, show the whole path on hover.)
        function showIdParse(app, id)
            if ~isfield(app.U, 'fold') || ~all(isvalid(app.U.fold)), return; end
            if nargin < 2, id = app.U.expID.Value; end
            grey = [0.35 0.35 0.35]; green = [0 0.5 0]; amber = [0.75 0.45 0]; red = [0.8 0 0];
            F = app.U.fold; L = char(9492);
            for k = 1:4, F(k).FontName = 'Consolas'; F(k).Tooltip = ''; F(k).Text = ''; F(k).FontColor = grey; end
            % row 1: this PC, the Record to folder (and the Record to box's hover)
            dd = strtrim(char(app.P.dataDir));
            if isempty(dd)
                F(1).Text = 'PC   Record to is empty'; F(1).FontColor = red;
                app.U.dataDir.Tooltip = ['The experiment folder, named YYYY-MM-DD_experiment (e.g. ' ...
                    'D:\2026-11-30_SST.hM4Di.IT.CGaMP_PMA_TMS). FCXD makes <condition_day>\<Experiment ID>\ inside it ' ...
                    'for each session.'];
            else
                F(1).Text = ['PC   ' FCXD_SVv1.shortPath(dd, 26)]; F(1).Tooltip = dd;
                F(1).FontColor = FCXD_SVv1.ifelse(isfolder(dd), grey, green);
                app.U.dataDir.Tooltip = dd;
            end
            % SV, December 9, 2026: I changed
            % I = fcxd_parse_id(id);
            % to this:  (v1.7.8: read with the "Folders from the ID" switch)
            I = app.parseId(id);
            %
            % row 2: Box, the Copy to Box folder (and the Copy to Box box's hover)
            bd = strtrim(char(app.P.boxDir));
            app.U.boxDir.Tooltip = FCXD_SVv1.ifelse(isempty(bd), 'Empty: nothing is copied to Box', bd);
            if I.ok && I.isTest
                F(2).Text = 'Box  test runs are not copied'; F(2).Tooltip = bd;
            elseif isempty(bd) || ~app.P.autoCopy
                F(2).Text = 'Box  no copy'; F(2).Tooltip = bd;
            else
                F(2).Text = ['Box  ' FCXD_SVv1.shortPath(bd, 26)]; F(2).Tooltip = bd;
            end
            % rows 3-4: the day folder and the session folder (the same on Box)
            if ~I.ok
                F(3).Text = ['  ' L ' ?']; F(3).FontColor = red;
                F(4).Text = I.message; F(4).FontName = 'Helvetica'; F(4).FontColor = red; F(4).Tooltip = I.message;
                return;
            end
            % SV, December 9, 2026: I added
            % (v1.7.8) the ID-folder switch off: no day folder, the session folder sits right in Record to
            if isempty(I.condition)
                sesDir = fullfile(dd, I.sessionName);
                F(3).Text = ['  ' L ' ' I.sessionName]; F(3).Tooltip = sesDir; F(3).FontColor = green;
                F(4).Text = '    ("ID folders" off)'; F(4).Tooltip = sesDir; F(4).FontColor = grey;
                if ~isempty(dd) && isfolder(sesDir)
                    F(3).FontColor = amber; F(3).Tooltip = sprintf('%s\nis already there: Launch asks before recording again.', sesDir);
                end
                return;
            end
            %
            dayDir = fullfile(dd, I.condition); sesDir = fullfile(dayDir, I.sessionName);
            F(3).Text = ['  ' L ' ' I.condition]; F(3).Tooltip = dayDir;
            F(3).FontColor = FCXD_SVv1.ifelse(~isempty(dd) && isfolder(dayDir), grey, green);
            F(4).Text = ['    ' L ' ' I.sessionName]; F(4).Tooltip = sesDir; F(4).FontColor = green;
            if ~isempty(dd) && isfolder(sesDir)
                F(4).FontColor = amber; F(4).Tooltip = sprintf('%s\nis already there: Launch asks before recording again.', sesDir);
            elseif contains(I.message, 'initials')
                F(4).FontColor = amber; F(4).Tooltip = sprintf('%s\n%s', sesDir, I.message);
            end
        end
        %
        %

        function addEvent(app)
            cs = app.U.evCS.Value;
            switch cs
                case 'CS+',  c = [1; 0];
                case 'CS-',  c = [0; 1];
                otherwise,   c = [2; 2];
            end
            col = [c; strcmp(app.U.evShock.Value, 'Yes'); strcmp(app.U.evLaser.Value, 'Yes'); ...
                   strcmp(app.U.evReward.Value, 'Yes')];
            if isequal(col, [2; 2; 0; 0; 0])
                app.say('Invalid selection. An event cannot be empty.', 'ut oh');
                return;
            end
            n = max(1, round(app.U.evRepeat.Value));
            app.P.expdesign = [app.P.expdesign, repmat(double(col), 1, n)];
            app.drawDesign();
        end

        function removeLast(app)
            if ~isempty(app.P.expdesign)
                app.P.expdesign(:, end) = [];
                app.drawDesign();
            end
        end

        function clearEvents(app)
            app.P.expdesign = zeros(5, 0);
            app.drawDesign();
        end

        function drawDesign(app)
            xd = app.P.expdesign;
            ax = app.U.ax;
            cla(ax); hold(ax, 'on');
            ax.YLim = [0 6]; ax.YTick = 1:5;
            ax.YTickLabel = {'CS+', 'CS-', 'Shock', 'Laser', 'Reward'};
            dt = mean([app.P.min_trial_int, app.P.max_trial_int]);
            t = app.P.t_baseline;
            rows = cell(size(xd, 2), 5);
            for i = 1:size(xd, 2)
                c = xd(:, i);
                rewardOnly = c(1) == 2 && c(3) == 0 && c(4) == 0;
                d = app.P.cs_dur; if rewardOnly, d = app.P.reward_dur; end
                if c(1) == 1, bar1(1, t, t + d); end
                if c(2) == 1, bar1(2, t, t + d); end
                if c(3) == 1, bar1(3, t + d - app.P.us_dur, t + d); end
                if c(4) == 1, bar1(4, t, t + d); end
                if c(5) == 1, bar1(5, t, t + d); end
                csTxt = 'No CS'; if c(1) == 1, csTxt = 'CS+'; elseif c(2) == 1, csTxt = 'CS-'; end
                rows(i, :) = {i, csTxt, yn(c(3)), yn(c(4)), yn(c(5))};
                t = t + d;
                if i < size(xd, 2), t = t + dt; end
            end
            t = t + app.P.postHoldTime;
            ax.XLim = [0 max(t, 1)];
            app.U.evTable.Data = rows;
            app.U.estLabel.Text = sprintf('%d events, about %.0f min', size(xd, 2), t/60);
            function bar1(r, a, b)
                patch(ax, [a b b a], [r-0.4 r-0.4 r+0.4 r+0.4], 'k', 'EdgeColor', 'none');
            end
            function s = yn(v)
                if v == 1, s = 'Yes'; else, s = ''; end
            end
        end

        function saveProtocol(app)
            [f, d] = uiputfile('*.mat', 'Save protocol', fullfile(app.P.dataDir, 'protocol.mat'));
            figure(app.Fig);
            if isequal(f, 0), return; end
            protocol = FCXD_SVv1.protocolOf(app.P); %#ok<NASGU>
            save(fullfile(d, f), 'protocol');
        end

        function loadProtocol(app)
            [f, d] = uigetfile('*.mat', 'Load protocol', app.P.dataDir);
            figure(app.Fig);
            if isequal(f, 0), return; end
            s = load(fullfile(d, f));
            if ~isfield(s, 'protocol')
                app.say('That file is not an FCXD_SVv1 protocol.', 'Load protocol');
                return;
            end
            fn = fieldnames(s.protocol);
            for k = 1:numel(fn)
                if isfield(app.P, fn{k}), app.P.(fn{k}) = s.protocol.(fn{k}); end
            end
            app.syncUI();
            app.drawDesign();
            % SV, November 11, 2026: I added
            if ~isfield(s.protocol, 'rewardSchedule')   % protocol saved before v1.4
                app.logMsg(sprintf('That protocol has no reward schedule, kept "%s".', ...
                    FcxdRewardLogger.scheduleLabel(app.P.rewardSchedule)));
            end
            %
        end

        function syncUI(app)
            % push app.P into the controls
            app.U.expID.Value = app.P.exp_ID;
            app.showIdParse(app.P.exp_ID);
            app.U.dataDir.Value = app.P.dataDir;
            app.U.boxDir.Value = app.P.boxDir;
            % SV, November 12, 2026: I changed
            % app.U.autoCopy.Value = logical(app.P.autoCopy);
            % app.U.copyRaw.Value = logical(app.P.copyRaw);
            % to this:
            app.U.copyRaw.Value = logical(app.P.copyRaw);
            app.showBoxCopy();
            app.syncVideoOpts();
            %
            % SV, November 13, 2026: I added  (v1.6.4)
            if isfield(app.U, 'statsBar') && isvalid(app.U.statsBar) && isfield(app.P, 'statsBar')
                app.U.statsBar.Value = logical(app.P.statsBar);
            end
            %
            app.U.csPlus.Value = app.P.cs_plus;
            app.U.csMinus.Value = app.P.cs_minus;
            for f = {'cs_dur', 'us_dur', 't_baseline', 'min_trial_int', 'max_trial_int', 'postHoldTime', ...
                     'reward_dur', 'tone_freq1', 'tone_freq2', 'start_freq1', 'start_freq2', 'end_freq1', ...
                     'end_freq2', 'sweep_dur', 'flicker_freq1', 'flicker_freq2', 'light_dc1', 'light_dc2'}
                if ~isfield(app.U, f{1}), continue; end   % SV, November 12, 2026: I added (reward_dur hidden)
                hs = app.U.(f{1});
                for k = 1:numel(hs), hs(k).Value = app.P.(f{1}); end
            end
            app.U.runPG.Value = logical(app.P.run_PG);
            app.U.doReward.Value = logical(app.P.doReward);
            app.U.doMini.Value = logical(app.P.doMiniscope);
            app.U.soundOn.Value = logical(app.P.soundOn);
            app.showSound();
            % SV, November 11, 2026: I added
            app.showRewardSchedule();
            %
        end

        % SV, November 11, 2026: I added
        function showRewardSchedule(app)
            % Design tab "Reward schedule" row (mock-up A): value + hint, greyed
            % out while "Trigger reward Arduino" is off
            if ~isfield(app.U, 'rewSched') || ~isvalid(app.U.rewSched), return; end
            v = app.P.rewardSchedule;
            if any(strcmp(v, app.U.rewSched.ItemsData)), app.U.rewSched.Value = v; end
            on = logical(app.P.doReward);
            app.U.rewSched.Enable = on;
            app.U.rewSchedLabel.Enable = on;
            if ~on
                app.U.rewSchedHint.Text = 'reward Arduino off (Session panel)';
            elseif strcmp(v, 'vi')
                app.U.rewSchedHint.Text = '1 to 99 s intervals, 600 ms pump, 5 s timeout';
            else
                app.U.rewSchedHint.Text = '600 ms pump at each new beam break';
            end
        end
        %

        % SV, December 8, 2026: I added
        function cmd = openRewardSketch(app, dryRun)
            % Design tab "Open in Arduino IDE" (Sam, 2026-12-08). Opens the reward_fcxd.ino that ships in
            % this app folder (reward_sketches\reward_fcxd\) in the Arduino IDE that fcxd_find_arduino_ide
            % finds. No IDE: the .ino's own Windows file association if there is one, else a message that
            % says where to get the IDE. dryRun (self-test only) returns the command instead of running it.
            if nargin < 2, dryRun = false; end
            cmd = '';
            ino = fullfile(fileparts(mfilename('fullpath')), 'reward_sketches', 'reward_fcxd', 'reward_fcxd.ino');
            if ~isfile(ino)
                msg = sprintf('reward_fcxd.ino is not in this app folder. Looked for:\n%s', ino);
                if dryRun, cmd = ['missing: ' ino]; return; end
                uialert(app.Fig, msg, 'Open in Arduino IDE');
                return;
            end
            exe = fcxd_find_arduino_ide();
            if ~isempty(exe)
                cmd = sprintf('start "" "%s" "%s"', exe, ino);
            else
                [st, out] = system('assoc .ino');
                if st == 0 && contains(out, '=')
                    cmd = sprintf('start "" "%s"', ino);
                else
                    cmd = '';
                end
            end
            if dryRun, return; end
            if isempty(cmd)
                uialert(app.Fig, sprintf(['No Arduino IDE on this computer. Setup check > Arduino IDE > ' ...
                    '"How to get it" says how to get it.\n\nThe sketch is here:\n%s'], ino), ...
                    'Open in Arduino IDE', 'Icon', 'info');
                return;
            end
            system(cmd);
            app.logMsg(sprintf(['Opened reward_fcxd.ino in the Arduino IDE. To upload: pick %s (the reward ' ...
                'Arduino), then Upload, never during a session.'], app.P.rewardPort));
        end

        % SV, December 8, 2026: I added
        function tf = jobBar(app, j)
            % (v1.7.8) did video job j add the info bar? Read from its job file once, then kept (the 2-s tick asks often)
            if isempty(app.JobBarCache), app.JobBarCache = containers.Map('KeyType', 'char', 'ValueType', 'double'); end
            key = char(j.statusPath);
            if isKey(app.JobBarCache, key), tf = app.JobBarCache(key); return; end
            tf = double(FCXD_SVv1.jobInfoBar(j.jobFile));
            app.JobBarCache(key) = tf;
        end
        %

        % SV, December 8, 2026: I added
        % ------------------------------------------------------ shock review (v1.7.8, fcxd_shock_review)
        function d = reviewSessionDir(app)
            % the session the SHOCKS AVOIDED tile is about: the one playing in the Run tab (Watch / re-track), else the
            % last session recorded here. '' = none
            d = '';
            ws = ''; try ws = app.watchingDir(); catch, end
            if ~isempty(ws), d = ws; return; end
            R = app.LastResult;
            if isstruct(R) && isfield(R, 'matPath') && ~isempty(R.matPath) && isfile(R.matPath)
                d = fileparts(R.matPath);
            end
        end

        function showReviewBtn(app)
            % Review is active once a session has ended (Sam: "a button that becomes active at the end of the session")
            if ~isfield(app.U, 'shockReview') || ~isvalid(app.U.shockReview), return; end
            on = ~app.Running && ~isempty(app.reviewSessionDir());
            if ~isequal(logical(app.U.shockReview.Enable), on), app.U.shockReview.Enable = on; end
        end

        function fig = reviewShocks(app, d)
            % opens the review window for session folder d (default: the tile's session)
            if nargin < 2 || isempty(d), d = app.reviewSessionDir(); end
            fig = [];
            if app.Running, app.say('Review opens when the session has ended.', 'Review shocks'); return; end
            if isempty(d), app.say('No session to review yet. Session tools > Review a session''s shocks picks any session.', 'Review shocks'); return; end
            box = ''; if app.P.autoCopy && ~isempty(app.P.boxDir), box = app.P.boxDir; end
            opts = struct('boxDir', box, 'quiet', app.Quiet, ...
                'onChange', @(C, R, msg) app.onShockReview(C, R, msg), ...
                'onError', @(m) app.say(m, 'Review shocks'));
            app.logMsg(['Review shocks: ' d]);
            fig = fcxd_shock_review('window', d, opts);
        end

        function reviewShocksPick(app)
            % Session tools > Review a session's shocks: any session, also after the experiment
            if app.Quiet, return; end
            d = uigetdir(FCXD_SVv1.browseStart(app.P.dataDir), 'Pick the session folder whose shocks you want to review');
            figure(app.Fig);
            if isequal(d, 0), return; end
            app.reviewShocks(d);
        end

        function onShockReview(app, C, R, msg)
            % after each pick in the review window: the log line, and the tile when it shows that session
            app.logMsg(msg);
            if strcmpi(R.sessDir, app.reviewSessionDir()) && isfield(app.U, 'tiles') && numel(app.U.tiles) >= 7 && ...
                    isvalid(app.U.tiles(7).val)
                T = app.U.tiles(7);
                T.val.Text = sprintf('%d/%d', C.avoided, C.of);
                T.sub.Text = 'reviewed by you';
                T.sub2.Text = sprintf('computer %d/%d', C.computerAvoided, C.computerOf);
            end
        end
        %

        function f = showRewardHelp(app)
            % (v1.7.7) the "?" beside Reward schedule: which Arduino, and every step of putting reward_fcxd.ino on
            % it, for someone who has never done it (Sam, 2026-12-08). Its own window with a scrolling text box,
            % because the steps are longer than a message box holds. Uses the ports set in the Rig panel.
            old = findall(0, 'Type', 'figure', 'Tag', 'FCXD_SVv1_reward_help');
            if ~isempty(old), delete(old); end
            ino = fullfile(fileparts(mfilename('fullpath')), 'reward_sketches', 'reward_fcxd', 'reward_fcxd.ino');
            ss = get(0, 'ScreenSize');
            h = max(450, min(760, ss(4) - 120));
            f = uifigure('Name', 'FCXD_SVv1 - setting up the reward Arduino', 'Tag', 'FCXD_SVv1_reward_help', ...
                'Position', [200 max(40, ss(4) - h - 80) 720 h]);
            g = uigridlayout(f, [2 1]);
            g.RowHeight = {'1x', 30};
            uitextarea(g, 'Value', FCXD_SVv1.rewardHelpText(app.P.rewardPort, app.P.controlPort, ino), ...
                'Editable', 'off', 'FontSize', 13, 'Tag', 'FCXD_SVv1_reward_help_text');
            bg = uigridlayout(g, [1 3]);
            bg.Padding = [0 0 0 0];
            bg.ColumnWidth = {'1x', 160, 100};
            b1 = uibutton(bg, 'Text', 'Open in Arduino IDE', 'ButtonPushedFcn', @(~, ~) app.openRewardSketch());
            b1.Layout.Column = 2;
            b2 = uibutton(bg, 'Text', 'Close', 'ButtonPushedFcn', @(~, ~) delete(f));
            b2.Layout.Column = 3;
            if nargout == 0, clear f; end
        end
        %

        function showSound(app)
            % Rig panel volume row (option C): "Volume 80%", or "Sound OFF" in red
            if ~isfield(app.U, 'volLabel') || ~isvalid(app.U.volLabel), return; end
            if isfield(app.U, 'soundOn') && isvalid(app.U.soundOn)
                app.U.soundOn.Value = logical(app.P.soundOn);
            end
            app.U.volSlider.Value = app.P.volume;
            if app.P.soundOn
                app.U.volLabel.Text = sprintf('Volume %d%%', round(app.P.volume));
                app.U.volLabel.FontColor = [0 0 0];
            else
                app.U.volLabel.Text = 'Sound OFF';
                app.U.volLabel.FontColor = [0.8 0 0];
            end
        end

        function browse(app, field)
            % SV, November 12, 2026: I changed
            % start = app.P.(field);
            % if isempty(start) || ~isfolder(start), start = pwd; end
            % to this:
            % SV, November 17, 2026: I changed
            % start = FCXD_SVv1.desktopDir();     % Browse always opens on the Desktop (Sam, v1.5.7)
            % to this:  (v1.6.7, Sam: "when i hit browse for both the record to and the copy to box, i want it to
            % just open that folder its already pointing to. usually the folder i want is in a path close by".
            % A folder not made yet: its nearest existing parent; nothing there: the Desktop, as before)
            start = FCXD_SVv1.browseStart(app.P.(field));
            %
            %
            d = uigetdir(start, 'Pick a folder');
            figure(app.Fig);
            if isequal(d, 0), return; end
            app.setP(field, d);
            app.U.(field).Value = d;
        end

        function checkDisk(app, force)
            d = app.P.dataDir;
            if ~force && strcmp(app.Disk.folder, d), return; end
            if ~isfolder(d)
                app.U.diskLabel.Text = 'Disk: folder does not exist yet (it will be created at launch)';
                app.U.diskLabel.FontColor = [0.6 0.4 0];
                app.Disk = struct('folder', '', 'ok', false, 'level', '', 'writeMBps', NaN, 'freeGB', NaN, 'message', '');
                return;
            end
            app.U.diskLabel.Text = 'Disk: testing...'; drawnow;
            r = fcxd_disk_check(d);
            app.Disk = r;
            app.U.diskLabel.Text = ['Disk: ' r.message];
            switch r.level
                case 'ok',   app.U.diskLabel.FontColor = [0 0.5 0];
                case 'slow', app.U.diskLabel.FontColor = [0.7 0.45 0];
                otherwise,   app.U.diskLabel.FontColor = [0.8 0 0];
            end
        end

        % SV, November 11, 2026: I added
        function gb = refreshFreeSpace(app)
            % Re-read the data drive's free space. Instant: the write-speed test
            % stays in checkDisk. Called after every session and right before
            % Launch, so the space check never uses an old number (Sam, 2026-11-11).
            gb = NaN;
            d = app.P.dataDir;
            if ~isfolder(d), return; end
            try
                gb = java.io.File(d).getUsableSpace() / 2^30;
            catch
                return;
            end
            app.Disk.freeGB = gb;
            if strcmp(app.Disk.folder, d) && ~isempty(app.Disk.message)
                app.Disk.message = regexprep(app.Disk.message, '^\d+ GB free', sprintf('%.0f GB free', gb));
                app.U.diskLabel.Text = ['Disk: ' app.Disk.message];
            end
        end
        %

        % ------------------------------------------------------- hardware
        function startupConnect(app)
            % audio list
            try
                if ~app.Simulate && ~app.reqOk('psychtoolbox')
                    app.U.audioDev.Items = {'(sound driver missing: Setup check)'};
                elseif app.Simulate
                    app.U.audioDev.Items = {'Simulated speaker'};
                    app.H.audio.open(-1);
                    app.U.audioLamp.Color = [0 0.8 0];
                else
                    devs = FcxdAudio.listDevices();
                    names = arrayfun(@(d) sprintf('%d: %s', d.DeviceIndex, d.DeviceName), devs, 'UniformOutput', false);
                    app.U.audioDev.Items = names;
                    app.U.audioDev.ItemsData = [devs.DeviceIndex];
                    pick = [];
                    if ~isempty(app.P.audioDevice)
                        m = find(strcmp({devs.DeviceName}, app.P.audioDevice), 1);
                        if ~isempty(m), pick = devs(m).DeviceIndex; end
                    end
                    if isempty(pick)
                        pick = FcxdAudio.legacyDeviceIndex();   % same device FCXD opens
                    end
                    if ~isempty(pick) && any([devs.DeviceIndex] == pick)
                        app.U.audioDev.Value = pick;
                        app.pickAudio(pick);
                    end
                end
            catch e
                app.logMsg(['Speaker: ' e.message]);
            end
            % control Arduino (only if MATLAB's Arduino package is here)
            app.bootStep(7);   % SV, November 17, 2026: I added (v1.6.7, start-up window: the control Arduino)
            if app.Simulate || (app.reqOk('arduino') && any(strcmp(app.U.ctrlPort.Items, app.P.controlPort)))
                app.connectControl(false);
            end
            app.U.camLamp.Color = [0.6 0.6 0.6];
        end

        % ------------------------------------------- what this computer has
        function tf = reqOk(app, id)
            % true if requirement id (see fcxd_requirements) is here; unknown = true
            tf = true;
            if isempty(app.Req), return; end
            k = find(strcmp({app.Req.id}, id), 1);
            if ~isempty(k), tf = app.Req(k).ok; end
        end

        function applyRequirements(app, allowPopup)
            % Banner at the top (option B), lamps + Fix buttons in the Rig panel (option C),
            % and the setup check window (option A) once per new set of missing items.
            if nargin < 2, allowPopup = false; end
            R = app.Req;
            if isempty(R) || ~isvalid(app.Fig), return; end
            hw = {'imaq', 'pointgrey', 'arduino', 'psychtoolbox'};   % irrelevant in simulation
            need = R(~[R.ok] & ~[R.optional]);
            if app.Simulate, need = need(~ismember({need.id}, hw)); end
            rec = need(ismember({need.group}, {'record', 'both'}));
            ana = need(ismember({need.group}, {'analyze', 'both'}));
            % B: banner
            rh = app.U.outer.RowHeight;
            if isempty(need)
                rh{1} = 0;
            else
                parts = {};
                if ~isempty(rec), parts{end+1} = sprintf('Missing to record: %s.', strjoin({rec.name}, ', ')); end
                % SV, November 20, 2026: I changed
                % if ~isempty(ana), parts{end+1} = sprintf('Missing to analyze: %s.', strjoin({ana.name}, ', ')); end
                % if isempty(ana), parts{end+1} = 'The Analyze tab works.'; end
                % to this:
                % (v1.7.0: no Analyze tab; the 'analyze' group is what live tracking needs)
                if ~isempty(ana), parts{end+1} = sprintf('Missing for live tracking: %s.', strjoin({ana.name}, ', ')); end
                if isempty(ana), parts{end+1} = 'Live tracking works.'; end
                %
                if isempty(rec), parts{end+1} = 'Recording works.'; end
                app.U.banner.Text = strjoin(parts, '   ');
                rh{1} = 40;
            end
            app.U.outer.RowHeight = rh;
            % C: rig lamps. Amber lamp + "Fix..." button where software is missing.
            amber = [1 0.65 0];
            msgs = {};
            if ~app.Simulate
                if ~app.reqOk('arduino')
                    app.U.ctrlLamp.Color = amber;
                    app.U.ctrlConnect.Text = 'Fix...';
                    app.U.ctrlConnect.ButtonPushedFcn = @(~, ~) app.showSetup();
                    msgs{end+1} = 'Arduino package';
                else
                    app.U.ctrlConnect.Text = 'Connect';
                    app.U.ctrlConnect.ButtonPushedFcn = @(~, ~) app.connectControl(true);
                end
                if ~app.reqOk('psychtoolbox')
                    app.U.audioLamp.Color = amber;
                    app.U.testTone.Text = 'Fix...';
                    app.U.testTone.ButtonPushedFcn = @(~, ~) app.showSetup();
                    msgs{end+1} = 'sound driver';
                else
                    app.U.testTone.Text = 'Test 1 s';
                    app.U.testTone.ButtonPushedFcn = @(~, ~) app.testTone();
                end
                if ~app.reqOk('imaq') || ~app.reqOk('pointgrey')
                    app.U.camLamp.Color = amber;
                    app.U.camPreview.Text = 'Fix...';
                    app.U.camPreview.ButtonPushedFcn = @(~, ~) app.showSetup();
                    if ~app.reqOk('imaq')
                        msgs{end+1} = 'camera toolbox';
                    else
                        msgs{end+1} = 'camera package';
                    end
                else
                    app.U.camPreview.Text = 'Preview';
                    app.U.camPreview.ButtonPushedFcn = @(~, ~) app.camAction('preview');
                end
            end
            if ~isempty(msgs)
                app.U.rigMsg.Text = ['Missing: ' strjoin(msgs, ', ') '. Press Fix...'];
                app.U.rigMsg.FontColor = [0.6 0.35 0];
            elseif startsWith(app.U.rigMsg.Text, 'Missing: ')
                app.U.rigMsg.Text = '';
            end
            % A: setup check window, once for each new set of missing items
            sig = strjoin(sort({need.id}), ',');
            if allowPopup && ~app.Quiet && ~isempty(need) && ~strcmp(sig, app.P.setupSeen)
                app.P.setupSeen = sig;
                app.saveSettings();
                app.showSetup();
            elseif isempty(need) && ~isempty(app.P.setupSeen)
                app.P.setupSeen = '';
                app.saveSettings();
            end
        end

        function showSetup(app)
            if app.Quiet, return; end
            fcxd_setup_check(app.Req, @(R) app.onRecheck(R));
        end

        function onRecheck(app, R)
            app.Req = R;
            if isvalid(app.Fig), app.applyRequirements(false); end
        end

        function ok = needSoftware(app, ids, what)
            % Before recording/analyzing: if any of ids is missing, explain in plain
            % words and offer the setup check. Returns false if something is missing.
            app.Req = fcxd_requirements();
            k = ismember({app.Req.id}, ids) & ~[app.Req.ok] & ~[app.Req.optional];
            ok = ~any(k);
            app.applyRequirements(false);
            if ok, return; end
            miss = app.Req(k);
            msg = sprintf('To %s, this computer still needs:\n\n%s\n\nPress "Show me how" for the steps.', ...
                what, strjoin(cellfun(@(n, u) ['  - ' n ' (for ' u ')'], {miss.name}, {miss.usedFor}, ...
                'UniformOutput', false), newline));
            if app.Quiet
                fprintf('[FCXD_SVv1 setup] %s\n', msg);
                return;
            end
            a = uiconfirm(app.Fig, msg, 'Missing software', 'Options', {'Show me how', 'OK'}, ...
                'DefaultOption', 1, 'CancelOption', 2, 'Icon', 'warning');
            if strcmp(a, 'Show me how'), app.showSetup(); end
        end

        function pickAudio(app, devIndex)
            if app.Simulate, return; end
            try
                app.H.audio.open(devIndex);
                app.P.audioDevice = app.H.audio.DeviceName;
                app.U.audioLamp.Color = [0 0.8 0];
                app.logMsg(sprintf('Speaker: %s (%d Hz)', app.H.audio.DeviceName, app.H.audio.SampleRate));
            catch e
                app.U.audioLamp.Color = [0.9 0 0];
                app.logMsg(['Speaker could not open (' e.message '). Check it is plugged in and on, then pick it again.']);
            end
        end

        function testTone(app)
            % always audible (at the Volume slider), even when "Tone sound on" is off
            try
                y = FcxdAudio.makeTone(app.P.tone_freq1, 1, app.H.audio.SampleRate);
                app.H.audio.prepare('test', y);
                app.H.audio.setVolume(app.P.volume / 100);
                app.H.audio.play('test');
            catch e
                app.say(['Could not play: ' e.message], 'Speaker');
            end
        end

        function connectControl(app, userAsked)
            port = app.P.controlPort;
            if strcmp(port, app.P.rewardPort) && ~app.Simulate
                app.say(['The control Arduino and the reward Arduino are both set to ' port ...
                    '. Connecting MATLAB to the reward Arduino would overwrite its sketch.'], 'Ports');
                return;
            end
            if ~app.Simulate && ~app.reqOk('arduino')
                if userAsked, app.needSoftware({'arduino'}, 'use the control Arduino'); end
                return;
            end
            dlg = [];
            % SV, November 20, 2026: I changed
            % if ~app.Quiet
            %     dlg = uiprogressdlg(app.Fig, 'Title', 'Control Arduino', 'Indeterminate', 'on', ...
            %         'Message', sprintf('Connecting to %s (about 10 s)...', port));
            % end
            % to this:
            % (v1.7.2, the rig 2026-11-20: start-up stopped here. At start-up the app window is still hidden behind the
            % start-up window (v1.6.8), and R2020b refuses a dialog on a hidden window. The start-up window already shows
            % "Connecting the control Arduino", so no dialog then; and a dialog that fails never stops the connect.)
            if ~app.Quiet && ~app.figHidden()
                try
                    dlg = uiprogressdlg(app.Fig, 'Title', 'Control Arduino', 'Indeterminate', 'on', ...
                        'Message', sprintf('Connecting to %s (about 10 s)...', port));
                catch
                    dlg = [];
                end
            end
            %
            try
                app.H.ard = [];
                app.H.ard = FcxdArduino(port, app.Simulate);
                app.U.ctrlLamp.Color = [0 0.8 0];
                % SV, November 18, 2026: I changed
                % app.logMsg(['Control Arduino connected on ' port]);
                % to this:  (the rig's test run read this as a real connection; a simulated one never opens the port)
                if app.Simulate
                    app.logMsg('Simulated control Arduino (no hardware, no COM port opened)');
                else
                    app.logMsg(['Control Arduino connected on ' port]);
                end
                %
            catch e
                app.U.ctrlLamp.Color = [0.9 0 0];
                % SV, November 18, 2026: I changed
                % app.logMsg(['Control Arduino: ' e.message]);
                % if userAsked, app.say(e.message, 'Control Arduino'); end
                % to this:  (what to do: "in use by another program" vs "not plugged in", like the reward Arduino)
                todo = ['What to do: ' FCXD_SVv1.portHint(port, 'control Arduino', e.message)];
                app.logMsg(['Control Arduino: ' e.message ' ' todo]);
                if userAsked, app.say(sprintf('%s\n\n%s', e.message, todo), 'Control Arduino'); end
                %
            end
            if ~isempty(dlg), close(dlg); end
        end

        % SV, December 10, 2026: I added
        % (v1.7.9, Sam 2026-12-10: "when i unplug the camera, the green indicator doesnt automatically change to red",
        % "if a live image is not coming through, it should probably be red") The Camera light follows the live
        % pictures: 'live' green, 'dead' red (none for 2 s), 'off' grey (no live view is running)
        function camLive(app, what)
            if ~isfield(app.U, 'camLamp') || ~isvalid(app.U.camLamp), return; end
            switch what
                case 'live'
                    app.U.camLamp.Color = [0 0.8 0];
                case 'dead'
                    app.U.camLamp.Color = [0.9 0 0];
                    app.logMsg('Camera: no picture is coming in. Check its USB cable, then press Reconnect.');
                otherwise
                    app.U.camLamp.Color = [0.6 0.6 0.6];
            end
        end
        %

        % SV, November 17, 2026: I changed
        % function camAction(app, what)
        % to this:  (v1.6.7: retried = the second try after a failure, see the catch)
        function camAction(app, what, retried)
            if nargin < 3, retried = false; end
            %
            if ~app.Simulate && (~app.reqOk('imaq') || ~app.reqOk('pointgrey'))
                app.needSoftware({'imaq', 'pointgrey'}, 'use the camera');
                return;
            end
            % SV, November 17, 2026: I added
            % (v1.6.7: connecting takes a few seconds, longer when the toolbox has to look for the camera again)
            dlg = [];
            if ~app.Quiet && ~app.Simulate
                try
                    % SV, December 10, 2026: I changed
                    % if ~app.H.cam.isConnected()
                    %     dlg = uiprogressdlg(app.Fig, 'Title', 'Camera', 'Indeterminate', 'on', 'Message', ...
                    %         FCXD_SVv1.ifelse(retried, 'Looking for the camera again...', 'Connecting to the camera...'));
                    % end
                    % to this:  (v1.7.9: Reconnect keeps looking for up to 10 s, so it shows the box too)
                    again = retried || strcmp(what, 'reconnect');
                    if ~app.H.cam.isConnected() || again
                        dlg = uiprogressdlg(app.Fig, 'Title', 'Camera', 'Indeterminate', 'on', 'Message', ...
                            FCXD_SVv1.ifelse(again, 'Looking for the camera (up to 10 s)...', 'Connecting to the camera...'));
                    end
                    %
                catch
                end
            end
            %
            try
                % SV, December 10, 2026: I changed
                % app.H.cam.connect();
                % to this:
                % (v1.7.9: Reconnect, and Preview's second try, keep looking for the camera for 10 s. A plain connect()
                % here looked once and failed while Windows was still bringing the camera back)
                if retried || strcmp(what, 'reconnect')
                    app.H.cam.reconnect();
                else
                    app.H.cam.connect();
                end
                %
                app.U.camLamp.Color = [0 0.8 0];
                % SV, November 17, 2026: I added  (v1.6.7)
                if ~isempty(dlg) && isvalid(dlg), close(dlg); end
                app.showCamRate();
                %
                switch what
                    case 'preview'
                        % SV, November 13, 2026: I added
                        % (v1.6.1: during a recording Preview only shows the Run tab; it used to restart the
                        % camera, which stopped the disk logging)
                        if app.Running || app.H.cam.Recording
                            app.U.midTabs.SelectedTab = app.U.liveTab; app.onMidTab();
                            return;
                        end
                        %
                        % SV, November 21, 2026: I added  (v1.7.3: the camera would draw over a watched video)
                        if app.watchOn()
                            app.say('Re-track Watch is showing a video in the Run tab: Close it first, then Preview.', 'Camera');
                            return;
                        end
                        %
                        % SV, December 9, 2026: I added
                        % (v1.7.8, Sam 2026-12-09: "when i unplug the camera and replug the camera with the app
                        % open, when i hit preview i need it to reconnect". A camera that is there but sends
                        % nothing is picked up and reconnected by Preview itself)
                        if ~app.Simulate && ~app.H.cam.healthy()
                            app.logMsg('Camera sent no picture: reconnecting (Preview).');
                            % SV, December 10, 2026: I changed
                            % app.H.cam.reconnect();
                            % to this:  (v1.7.9: Reconnect now looks for up to 10 s; the second try shows the box for it
                            % and does it once)
                            if ~retried, app.camAction(what, true); return; end
                            %
                        end
                        %
                        if app.H.cam.previewIdle()
                            app.U.midTabs.SelectedTab = app.U.liveTab;
                        end
                    case 'roi'
                        img = app.H.cam.snapshot();
                        f = figure('Name', 'Draw the ROI, then double-click inside it');
                        imshow(img); hold on;
                        roi = drawrectangle;
                        wait(roi);
                        if isvalid(roi), app.H.cam.setROI(roi.Position); end
                        if isvalid(f), close(f); end
                        app.logMsg('Camera ROI set');
                    case 'reset'
                        app.H.cam.resetROI();
                        app.logMsg('Camera ROI reset');
                    % SV, December 9, 2026: I added
                    % (v1.7.8, Sam 2026-12-09: "i had to close the app and reopen it to get the camera live feed
                    % reconnected. this was disruptive because i had to wait a while for the compression to finish
                    % before closing the app". Reconnect does what the restart did, without touching the video jobs)
                    case 'reconnect'
                        % SV, December 10, 2026: I changed
                        % app.H.cam.reconnect();
                        % to this:  (v1.7.9: already done above, in place of connect())
                        %
                        app.logMsg('Camera reconnected (Reconnect button).');
                        if app.H.cam.previewIdle()
                            app.U.midTabs.SelectedTab = app.U.liveTab;
                        end
                        app.say('The camera was reconnected. The live picture should be back.', 'Camera');
                    %
                end
            catch e
                % SV, November 17, 2026: I added
                % (v1.6.7, Sam: "i have to quit matlab and start it up again and then the camera will be
                % recognized". A camera unplugged and plugged in again leaves a dead camera object: drop it and
                % try Preview once more; FcxdCamera.connect then makes the toolbox look for cameras again.
                % Never while recording)
                if ~isempty(dlg) && isvalid(dlg), close(dlg); end
                busy = app.Running;
                try busy = busy || app.H.cam.Recording; catch, end
                if ~busy
                    try app.H.cam.disconnect(); catch, end
                    if ~retried && strcmp(what, 'preview')
                        app.camAction(what, true);
                        return;
                    end
                end
                app.logMsg(['Camera: ' e.message]);
                %
                app.U.camLamp.Color = [0.9 0 0];
                app.showCamRate();   % SV, November 17, 2026: I added (v1.6.7: "–" while no camera is connected)
                app.say(FCXD_SVv1.friendlyCamera(e), 'Camera');
            end
        end

        % ---------------------------------------------------------- run
        function launch(app)
            if app.Running, return; end
            % SV, November 21, 2026: I added
            % (v1.7.3: Re-track Watch borrows the camera view, the tiles and the live bar: close it before recording)
            if app.watchOn()
                app.say(['Re-track Watch is open (' app.Watch.C.Rf.id '): Save track or Discard / Close it first, then Launch.'], 'Launch');
                return;
            end
            %
            app.CancelStart = false;   % SV, November 18, 2026: I added (v1.6.8: the loading window's Cancel start)
            % SV, November 16, 2026: I added  (v1.6.6: the last session's 'done' window goes when the next one launches)
            if strcmp(app.Fin.mode, 'done'), app.finishHide(); app.Fin.mode = ''; end
            %
            % SV, November 19, 2026: I added  (v1.6.9: a stopped run nobody answered for is kept: nothing is lost)
            if ~isempty(app.StopHold.statusPath), app.keepStopped(); end
            %
            % SV, November 20, 2026: I changed
            % if app.Analyzing
            %     app.say('The Analyze tab is still running. Wait, or press "Stop after this one".', 'Cannot launch yet');
            %     return;
            % end
            % % SV, November 11, 2026: I added
            % if ~isempty(app.Plot) && isvalid(app.Plot) && app.Plot.Working
            %     app.say('The Plot tab is still exporting or adding photometry. Wait for it to finish.', 'Cannot launch yet');
            %     return;
            % end
            % %
            % to this:
            % (v1.7.0: no Analyze tab. The Plot add-on computes nothing while recording (info.isBusy), so Launch never
            % has to wait for it.)
            %
            P = app.P; %#ok<*PROP>
            % ---- software this computer needs to record (plain-language message + setup check)
            if ~app.Simulate
                ids = {'arduino', 'psychtoolbox'};
                if P.run_PG, ids = [ids, {'imaq', 'pointgrey'}]; end
                if P.tone_freq1 == 1 || P.tone_freq2 == 1, ids{end+1} = 'signal'; end   % white-noise cue
                if ~app.needSoftware(ids, 'record'), return; end
            end
            % ---- pre-flight checks
            problems = {};
            if isempty(app.H.ard), problems{end+1} = 'Control Arduino is not connected (Rig > Connect).'; end
            % SV, December 9, 2026: I changed
            % I = fcxd_parse_id(P.exp_ID);
            % to this:  (v1.7.8: read with the "Folders from the ID" switch; off = any ID, Record to\ID\)
            I = app.parseId(P.exp_ID);
            %
            if ~I.ok, problems{end+1} = ['Experiment ID: ' I.message]; end
            if isempty(P.expdesign), problems{end+1} = 'No events added.'; end
            if P.doReward && strcmp(P.rewardPort, P.controlPort) && ~app.Simulate
                problems{end+1} = 'Reward Arduino port is the same as the control Arduino port.';
            end
            % SV, November 11, 2026: I added
            if P.doReward && ~any(strcmp(P.rewardSchedule, FcxdRewardLogger.SCHEDULES))
                problems{end+1} = 'Pick a reward schedule (Design tab).';
            end
            %
            % SV, November 16, 2026: I added
            % (v1.6.5, rig bug 2026-11-16, Sam: "why did the first video say failed if it compressed the video". Copy to Box was
            % the Record to folder itself (...\TrainD2): the upload copied every file onto itself and the job failed after the
            % .mp4 was complete. Bug report: notes\bug_reports\2026-11-16 job says failed, but only the Box copy failed)
            if FCXD_SVv1.sameOrInside(P.boxDir, P.dataDir)
                problems{end+1} = ['Copy to Box is the Record to folder (or inside it): the upload would copy every file ' ...
                    'onto itself. Set Copy to Box to the Box folder (Session panel).'];
            end
            %
            % SV, November 16, 2026: I added
            % (v1.6.5, Sam 2026-11-16: "run should say confirm like i reuqested. and you shouldnt be able to run without hitting
            % confirm if quicktracking is on. when you confirm for one sessionit should stay confirmed for all sessions after")
            % (also the rig's deadlock that day started with Launch pressed while QuickTrack setup was open)
            if P.run_PG && P.trk.liveOn
                if app.setupVisible()
                    problems{end+1} = 'QuickTrack setup is open: press Confirm (top of the setup) first.';
                elseif ~(isfield(P.trk, 'confirmed') && isequal(P.trk.confirmed, true))
                    problems{end+1} = ['QuickTrack setup is not confirmed yet: open QuickTrack setup and press Confirm ' ...
                        '(once; it stays confirmed for the next sessions).'];
                end
            end
            %
            usesTone = @(name) any(strcmp(name, {'Tone1', 'Tone2', 'FM Sweep1', 'FM Sweep2'}));
            if ((any(P.expdesign(1, :) == 1) && usesTone(P.cs_plus)) || ...
                    (any(P.expdesign(2, :) == 1) && usesTone(P.cs_minus))) && ...
                    isempty(app.H.audio.DeviceIndex)
                problems{end+1} = 'Speaker is not open (Rig > Speaker).';
            end
            if ~isfolder(P.dataDir)
                try mkdir(P.dataDir); catch, end
                if ~isfolder(P.dataDir), problems{end+1} = ['Cannot create data folder ' P.dataDir]; end
            end
            % SV, November 11, 2026: I added
            needGB = NaN;
            %
            if isempty(problems) && P.run_PG
                % SV, November 11, 2026: I changed
                % if ~strcmp(app.Disk.folder, P.dataDir), app.checkDisk(true); end
                % estMin = app.estimateMinutes();
                % needGB = estMin * 60 * 41e6 / 2^30 * 1.2 + 1;
                % if ~app.Disk.ok
                %     problems{end+1} = ['Data folder is too slow or not writable for raw video: ' app.Disk.message];
                % elseif app.Disk.freeGB < needGB
                %     problems{end+1} = sprintf('Not enough space: need about %.0f GB, %.0f GB free.', needGB, app.Disk.freeGB);
                % end
                % to this:
                if ~strcmp(app.Disk.folder, P.dataDir)
                    app.checkDisk(true);          % new data root: full test (speed + space)
                else
                    app.refreshFreeSpace();       % same root: re-read the space, earlier sessions used some
                end
                needGB = FCXD_SVv1.videoNeedGB(app.estimateMinutes('max'));   % the longest this session can run
                if ~app.Disk.ok
                    problems{end+1} = ['Data folder is too slow or not writable for raw video: ' app.Disk.message];
                elseif app.Disk.freeGB < needGB
                    problems{end+1} = sprintf(['Not enough space: this session can need up to %.0f GB ' ...
                        '(every ITI at its maximum), %.0f GB free. Free up space or pick another data root.'], ...
                        needGB, app.Disk.freeGB);
                end
                %
                if isempty(app.Tools.ffmpeg)
                    app.logMsg('ffmpeg not found: the video will be recorded but not compressed.');
                end
                try
                    app.H.cam.connect();
                    app.U.camLamp.Color = [0 0.8 0];
                    app.showCamRate();   % SV, November 17, 2026: I added (v1.6.7: the MB/s once the camera is connected)
                catch e
                    problems{end+1} = FCXD_SVv1.friendlyCamera(e);
                end
            end
            if ~isempty(problems)
                app.say(strjoin(problems, newline), 'Cannot launch yet');
                return;
            end
            % SV, December 9, 2026: I added
            % (v1.7.8, after the 5th Flr rig recorded a 15 minute OFT at "mouse tracked 0%" and an EZM at 1% with
            % nothing warning him. Sam: "thats a HUGE problem". This is a warning, not a block: he can still
            % launch, because there are reasons to record without tracking and a missed session is worse.)
            if ~app.Simulate && P.run_PG && app.P.trk.liveOn && ~app.Quiet
                try
                    look = app.trkLookNow();
                    if ~look.ok
                        app.logMsg(['Before launch: ' look.title ' (biggest thing in the box ' ...
                            sprintf('%.0f px%s', look.areaPx, char(178)) ').']);
                        ans_ = uiconfirm(app.Fig, look.msg, look.title, 'Options', {'Let me fix it', 'Launch anyway'}, ...
                            'DefaultOption', 1, 'CancelOption', 1, 'Icon', 'warning');
                        if ~strcmp(ans_, 'Launch anyway')
                            app.U.midTabs.SelectedTab = app.U.liveTab;
                            return;
                        end
                        app.logMsg('Launched anyway, with the tracking warning above.');
                    end
                catch e
                    app.logMsg(['Before launch: the tracking check could not run (' e.message ').']);
                end
            end
            %
            sessDir = fullfile(P.dataDir, I.condition, I.sessionName);
            existing = dir(fullfile(sessDir, '*.*'));
            existing = existing(~[existing.isdir]);
            % SV, November 16, 2026: I added
            % (v1.6.5, rig 2026-11-16: a second session started with the same ID as the one before
            % (Fib.PMA_02_TrainD2_SV_Nov16) in the same folder. Its cue frames .csv, empty box .png and .wav files
            % (no time in their names) replaced the first session's, and the first session's waiting video job would
            % copy the new ones to Box. A session already there = its own question first, Cancel by default)
            prevMat = dir(fullfile(sessDir, [I.sessionName '_*.mat']));
            if ~isempty(prevMat) && ~app.Quiet
                [~, newest] = max([prevMat.datenum]);
                sel = uiconfirm(app.Fig, sprintf(['%s already has a recorded session in its folder (%s).\n\n' ...
                    'Recording again with the same ID replaces its cue frames, empty box photo and sound files, and its ' ...
                    'video job would copy the new ones to Box.\n\nChange the Experiment ID (for a second session the same ' ...
                    'day: %s), or Cancel.'], P.exp_ID, datestr(prevMat(newest).datenum, 'HH:MM'), ...
                    regexprep(P.exp_ID, I.day, [I.day 's2'], 'once')), 'Same Experiment ID', ...
                    'Options', {'Cancel', 'Record anyway'}, 'DefaultOption', 1, 'CancelOption', 1, 'Icon', 'warning');
                if ~strcmp(sel, 'Record anyway'), return; end
                app.logMsg(sprintf('Recording again with the same Experiment ID (%s): earlier files without a time in their name are replaced.', P.exp_ID));
            end
            %
            % SV, November 16, 2026: I added
            % (v1.6.6: the Day photo question and the ROI check, moved here from below the start question, so the start
            % window comes last and Start experiment goes straight into loading)
            if ~app.Quiet && app.launchNeedsPhoto(P)
                sel = uiconfirm(app.Fig, sprintf(['No empty box photo for %s yet (one photo serves the whole Day).\n' ...
                    'Take it now with the box empty, or launch without live tracking.'], app.dayName()), 'Empty box photo', ...
                    'Options', {'Take the photo now', 'Launch without live tracking', 'Cancel'}, ...
                    'DefaultOption', 1, 'CancelOption', 3, 'Icon', 'warning');
                if strcmp(sel, 'Cancel'), return; end
                if strcmp(sel, 'Take the photo now')
                    app.roiConfirm();                       % the photo with the mouse check, as Confirm ROIs takes it
                    if ~app.dayPhoto(), return; end         % not taken (cancelled, or the mouse was in)
                end
            end
            %
            if P.run_PG && ~app.Quiet && ~app.RoiConfirmed
                ch = app.roiPopup();
                if strcmp(ch, 'cancel'), return; end
                if strcmp(ch, 'skip'), app.logMsg('Starting without ROIs.'); end
            end
            %
            nShock = sum(P.expdesign(3, :) == 1);
            % SV, November 12, 2026: I changed
            % msg = sprintf(['Experiment ID: %s\nFolder: %s\nEvents: %d (%d with shock), about %.0f min\n' ...
            %     'Camera: %s   Reward Arduino: %s   Miniscope: %s'], P.exp_ID, fullfile(I.condition, I.sessionName), ...
            %     size(P.expdesign, 2), nShock, app.estimateMinutes(), onoff(P.run_PG), onoff(P.doReward), onoff(P.doMiniscope));
            % % SV, November 11, 2026: I added
            % if P.doReward
            %     msg = sprintf('%s\nReward schedule: %s', msg, FcxdRewardLogger.scheduleLabel(P.rewardSchedule));
            % end
            % %
            % % SV, November 11, 2026: I added
            % if P.run_PG && ~isnan(needGB)
            %     drv = regexp(P.dataDir, '^[A-Za-z]:', 'match', 'once');
            %     if isempty(drv), drv = 'the data drive'; end
            %     msg = sprintf('%s\nDisk: video up to about %.0f GB, %s has %.0f GB free', msg, needGB, drv, app.Disk.freeGB);
            % end
            % %
            % to this:
            % (Sam's pick A, 2026-11-12: one setting per line, a blank line between the groups
            % ID+folder / events+reward schedule / camera, reward Arduino, miniscope / sound+disk;
            % wording of each value unchanged. Spec: design\start_dialog_pick_A (Sam 2026-11-12).md)
            g1 = {['Experiment ID: ' P.exp_ID], ['Folder: ' fullfile(I.condition, I.sessionName)]};
            g2 = {sprintf('Events: %d (%d with shock), about %.0f min', size(P.expdesign, 2), nShock, app.estimateMinutes())};
            if P.doReward
                g2{end+1} = ['Reward schedule: ' FcxdRewardLogger.scheduleLabel(P.rewardSchedule)];
            end
            g3 = {['Camera: ' onoff(P.run_PG)], ['Reward Arduino: ' onoff(P.doReward)], ['Miniscope: ' onoff(P.doMiniscope)]};
            % SV, November 12, 2026: I added
            % (v1.5.11, Sam's pick C: not required, just shown)
            if P.run_PG
                % SV, November 13, 2026: I changed
                % if isempty(app.EmptyBox)
                % to this:  (v1.6.5: the photo of this session's Day)
                if ~app.dayPhoto()
                %
                    g3{end+1} = 'Empty box photo: no';
                else
                    % SV, November 13, 2026: I changed
                    % g3{end+1} = sprintf('Empty box photo: yes (%s)', datestr(app.EmptyBox.time, 'HH:MM'));
                    % to this:
                    g3{end+1} = sprintf('Empty box photo: yes (%s, %s)', datestr(app.EmptyBox.time, 'HH:MM'), app.dayName());
                    %
                end
                % SV, November 13, 2026: I added
                % (v1.6.0 live tracking: on when there is an empty-box background)
                if ~app.P.trk.liveOn
                    g3{end+1} = 'Live tracking: off';
                % SV, November 13, 2026: I changed
                % elseif isempty(app.Live) || ~app.Live.HasBg
                %     g3{end+1} = 'Live tracking: off (take an Empty box photo to track live)';
                % to this:  (v1.6.5: one empty box photo per experimental day)
                elseif isempty(app.Live) || ~app.Live.HasBg || ~app.dayPhoto()
                    g3{end+1} = sprintf('Live tracking: off (no empty box photo for %s yet: Confirm ROIs with the box empty)', app.dayName());
                %
                else
                    cal = 'not calibrated, 18 px/cm';
                    if app.P.trk.calibrated, cal = sprintf('%.1f px/cm', app.P.trk.pxPerCmCam * 640 / 1024); end
                    g3{end+1} = sprintf('Live tracking: on (%s)', cal);
                end
                %
            end
            %
            g4 = {};
            if P.soundOn, g4{end+1} = sprintf('Sound: on, volume %d%%', round(P.volume)); end
            if P.run_PG && ~isnan(needGB)
                drv = regexp(P.dataDir, '^[A-Za-z]:', 'match', 'once');
                if isempty(drv), drv = 'the data drive'; end
                g4{end+1} = sprintf('Disk: video up to about %.0f GB, %s has %.0f GB free', needGB, drv, app.Disk.freeGB);
            end
            msg = FCXD_SVv1.joinGroups({g1, g2, g3, g4});
            %
            % SV, November 16, 2026: I added
            % (v1.6.5, same rig bug: Record to and Copy to Box both ended in ...\TrainD2, so the session went to
            % TrainD2\TrainD2\<session>. The app makes the <group>_<Day> folder itself: say so when a folder already ends in it)
            dd = FCXD_SVv1.endsInDay({P.dataDir, P.boxDir}, I);
            if ~isempty(dd)
                msg = sprintf(['%s\n\nWARNING: %s already ends in %s; the app adds that folder itself, so the session ' ...
                    'goes to ...\\%s\\%s. Pick the experiment folder above it.'], msg, dd{1}, dd{2}, dd{2}, dd{2});
            end
            %
            if ~isempty(existing)
                msg = sprintf('%s\n\nWARNING: this session folder already has %d file(s).', msg, numel(existing));
            end
            % SV, November 11, 2026: I added
            gw = FCXD_SVv1.groupWarning(I);
            if ~isempty(gw)
                msg = sprintf('%s\n\n%s', gw, msg);
                app.logMsg(gw);
            end
            %
            % SV, November 12, 2026: I changed
            % if P.soundOn
            %     msg = sprintf('%s\nSound: on, volume %d%%', msg, round(P.volume));
            % else
            % to this:
            % ("Sound: on" is now in the sound + disk group above)
            if ~P.soundOn
            %
                msg = sprintf('SOUND IS OFF: the tones will be silent (TTLs, timeline and info bar still mark them).\n\n%s', msg);
            end
            % SV, November 12, 2026: I added
            app.LastStartMsg = msg;
            %
            % SV, November 13, 2026: I changed
            % if ~app.Quiet
            % to this:  (v1.6.5: Retry after a failed start goes straight on)
            retry = app.StartRetry; app.StartRetry = false;
            % SV, November 16, 2026: I added
            % (v1.6.6: the session window's left side; the ITIs are drawn now, so its timeline is the real schedule)
            app.WinSum = app.winSummary(P, I);
            P.itiPlan = app.WinSum.iti;
            %
            if ~app.Quiet && ~retry
            %
                % SV, November 16, 2026: I changed
                % sel = uiconfirm(app.Fig, msg, 'Start the experiment?', 'Options', {'Start', 'Cancel'}, ...
                %     'DefaultOption', 2, 'CancelOption', 2, 'Icon', 'warning');
                % if ~strcmp(sel, 'Start'), return; end
                % to this:  (v1.6.6, Sam's pick B: the start window, Start experiment = Enter; it then shows the loading)
                [rows, warns] = app.startRows(P, needGB, existing, dd, gw);
                if ~app.askStart(rows, warns), return; end
                %
            end
            % SV, November 16, 2026: I changed
            % % SV, November 16, 2026: I added
            % % (v1.6.5, Sam 2026-11-16: "the first empty cage photo of the day can work for all the rest of the sessions"; with the
            % % ROIs confirmed once, Confirm ROIs is no longer pressed every session, so Launch asks for the Day's first photo)
            % if ~app.Quiet && app.launchNeedsPhoto(P)
            %     sel = uiconfirm(app.Fig, sprintf(['No empty box photo for %s yet (one photo serves the whole Day).\n' ...
            %         'Take it now with the box empty, or launch without live tracking.'], app.dayName()), 'Empty box photo', ...
            %         'Options', {'Take the photo now', 'Launch without live tracking', 'Cancel'}, ...
            %         'DefaultOption', 1, 'CancelOption', 3, 'Icon', 'warning');
            %     if strcmp(sel, 'Cancel'), return; end
            %     if strcmp(sel, 'Take the photo now')
            %         app.roiConfirm();                       % the photo with the mouse check, as Confirm ROIs takes it
            %         if ~app.dayPhoto(), return; end         % not taken (cancelled, or the mouse was in)
            %     end
            % end
            % %
            % if P.run_PG && ~app.Quiet && ~app.RoiConfirmed
            %     ch = app.roiPopup();
            %     if strcmp(ch, 'cancel'), return; end
            %     if strcmp(ch, 'skip'), app.logMsg('Starting without ROIs.'); end
            % end
            % to this:  (v1.6.6: moved up, before the start window, so after Start experiment everything loads without
            % another question)
            %
            P.roisSession = app.roiSessionStruct();
            app.saveSettings();
            root = P.dataDir;
            if ~isfolder(sessDir), mkdir(sessDir); end
            P.dataDir = sessDir;            % the runner writes into the session folder
            % SV, November 12, 2026: I added
            % (v1.5.11, Sam's pick C) the empty-box photo goes into the session folder as
            % <ID>_empty_box.png and into session_info.empty_box (after the session); the tag clears
            ebInfo = [];
            % SV, November 13, 2026: I changed
            % if P.run_PG && ~isempty(app.EmptyBox)
            % to this:  (v1.6.5: only the photo of this session's Day; another Day's photo is never used)
            if P.run_PG && app.dayPhoto()
            %
                % SV, December 9, 2026: I changed
                % app.EmptyBox.used = true;   % SV, December 4, 2026: I added (v1.7.6: from now on it stays with this Day)
                % to this:
                % (v1.7.8, Sam at the rig 2026-12-09: "when i set an empty box photo when i first open the app it
                % doesn't save it properly so that i need to retake it right when im about to start the experiment
                % which is very disruptive". His morning, from the log: the photo at 11:27 followed his ID changes
                % as it should, until a 38 second TEST run at 11:31 recorded with it. That marked it used, so it
                % stopped following, and when he set the real ID at 11:34 there was no photo for that Day and he
                % had to retake it twice. A test run is throwaway (it is not even copied to Box), so it no longer
                % claims the photo. A real session still does, because its tracking background has to stay with
                % the Day it was recorded for.)
                if ~(isfield(I, 'isTest') && I.isTest)
                    app.EmptyBox.used = true;
                end
                %
                ebName = [P.exp_ID '_empty_box.png'];
                try
                    % SV, November 19, 2026: I changed
                    % imwrite(app.EmptyBox.img, fullfile(sessDir, ebName));
                    % ebInfo = struct('file', ebName, 'time', datestr(app.EmptyBox.time, 'yyyy-mm-dd HH:MM:SS'), ...
                    %     'size', [size(app.EmptyBox.img, 2), size(app.EmptyBox.img, 1)]);
                    % to this:  (v1.6.9, Sam: "the empty box photo get stored in the quicktrack folder"; the video
                    % job copies quicktrack\ to Box, so the photo goes to <Box session>\quicktrack\ with it)
                    % SV, November 20, 2026: I changed
                    % qtDir = fullfile(sessDir, 'quicktrack'); if ~isfolder(qtDir), mkdir(qtDir); end
                    % imwrite(app.EmptyBox.img, fullfile(qtDir, ebName));
                    % ebInfo = struct('file', ebName, 'folder', 'quicktrack', 'time', datestr(app.EmptyBox.time, 'yyyy-mm-dd HH:MM:SS'), ...
                    %     'size', [size(app.EmptyBox.img, 2), size(app.EmptyBox.img, 1)]);
                    % to this:  (v1.7.1: QuickTrack\ (Sam); and the live tracker's own background, the burst of frames
                    % kept for the Day in %LOCALAPPDATA%\FCXD_SVv1\empty_box, goes with the photo as
                    % <ID>_empty_box_frames.mat, so Re-track uses exactly the background the live session used)
                    qtDir = fullfile(sessDir, FCXD_SVv1.QtDir); if ~isfolder(qtDir), mkdir(qtDir); end
                    imwrite(app.EmptyBox.img, fullfile(qtDir, ebName));
                    ebInfo = struct('file', ebName, 'folder', FCXD_SVv1.QtDir, 'time', datestr(app.EmptyBox.time, 'yyyy-mm-dd HH:MM:SS'), ...
                        'size', [size(app.EmptyBox.img, 2), size(app.EmptyBox.img, 1)]);
                    dayMat = fullfile(app.CtlDir, 'empty_box', [app.dayKey() '.mat']);
                    if isfile(dayMat)
                        [okc, mc] = copyfile(dayMat, fullfile(qtDir, [P.exp_ID '_empty_box_frames.mat']), 'f');
                        if okc, ebInfo.frames = [P.exp_ID '_empty_box_frames.mat'];
                        else, app.logMsg(['Empty box background frames NOT copied: ' mc]); end
                    end
                    %
                    app.logMsg(['Empty box photo saved: ' ebName]);
                catch e
                    app.logMsg(['Empty box photo NOT saved: ' e.message]);
                end
            end
            % SV, November 13, 2026: I changed
            % app.EmptyBox = [];
            % app.showEmptyBoxTag('');
            % to this:  (v1.6.5: the day's photo stays for the day's next sessions)
            if ~app.dayPhoto()
                app.EmptyBox = [];
                app.showEmptyBoxTag('');
            end
            %
            % SV, November 13, 2026: I added
            % (v1.6.0) back to the Run view, live tracking on for this session (if it has a background)
            if app.setupVisible(), app.showTrackingSetup(false); end
            app.startLiveSession(P);
            %
            %

            % ---- run
            app.Running = true;
            app.showReviewBtn();   % SV, December 8, 2026: I added (v1.7.8: no shock review while a session records)
            % SV, November 20, 2026: I added  (v1.7.1: re-tracks running in the background wait from now until the session
            % has ended; FcxdRetrack's own 2-s tick would see it a little later)
            if ~isempty(app.Retrack), try app.Retrack.syncHold(); catch, end, end
            %
            % SV, November 18, 2026: I changed
            % app.AbortFlag = false;
            % to this:  (v1.6.8: a Cancel start pressed while the loading window was already up still counts)
            app.AbortFlag = app.CancelStart;
            %
            app.setEditing(false);
            % SV, December 4, 2026: I changed
            % app.U.log.Value = {''};
            % to this:  (v1.7.6, Sam: "all the events since the start of the app": the log is no longer cleared; a
            % divider line marks where each session starts)
            app.logMsg(repmat(char(9472), 1, 24));
            %
            % SV, November 12, 2026: I added
            % (v1.5.10, pick C: one status line; the reward schedule goes into the log once)
            app.SchedLogged = false;
            app.LastStat = struct('elapsed', 0, 'rewards', 0);
            app.setRunStatus('Recording', 'starting...', false);
            %
            app.logMsg(['Started ' P.exp_ID ' at ' datestr(now, 'HH:MM:SS')]);
            % live view: bar + camera
            extras = {};
            if any(P.expdesign(4, :) == 1), extras{end+1} = 'laser'; end
            lightCS = @(n) any(strcmp(n, {'Light', 'Pulsed Light1', 'Pulsed Light2'}));
            if (any(P.expdesign(1, :) == 1) && lightCS(P.cs_plus)) || ...
                    (any(P.expdesign(2, :) == 1) && lightCS(P.cs_minus))
                extras{end+1} = 'light';
            end
            if any(P.expdesign(5, :) == 1), extras{end+1} = 'port'; end
            app.U.midTabs.SelectedTab = app.U.liveTab;
            % SV, November 11, 2026: I added
            app.onMidTab();    % switching in code doesn't run SelectionChangedFcn: make sure all 3 columns show
            %
            drawnow;
            % SV, November 12, 2026: I added
            app.LiveBar.Silent = ~(P.soundOn && P.volume > 0);   % "SILENT" outline pill (M2, v1.5.6)
            %
            app.LiveBar.Lanes = app.LiveRec;   % SV, November 18, 2026: I added (v1.6.8, B1: the ROI / freezing lanes when tracking live)
            app.sizeLiveBar();   % SV, November 16, 2026: I added (v1.6.6: the video bar's shape)
            app.LiveBar.reset(app.estimateMinutes() * 60, extras, size(P.expdesign, 2), ...
                sum(P.expdesign(1, :) == 1 | P.expdesign(2, :) == 1), sum(P.expdesign(3, :) == 1));
            app.LiveBarErr = false;
            % SV, November 12, 2026: I added
            app.liveFast(true);      % crisp view while recording (ROIs confirmed by now)
            %
            ui.status = @(S) app.onStatus(S);
            ui.abortRequested = @() app.AbortFlag;
            % SV, November 13, 2026: I added
            % (v1.6.4, Sam's pick C) the "Finishing the session" box from the camera stop on (also after STOP)
            % SV, November 13, 2026: I changed
            % app.Fin = struct('ui', app.Fin.ui, 'saveNow', false, 'lastW', -1, 'lastT', [], 'asking', false, 'step', 0);
            % to this:  (v1.6.5: + mode; the "Starting the experiment" box, Sam's pick A)
            % SV, November 16, 2026: I changed
            % app.Fin = struct('ui', app.Fin.ui, 'saveNow', false, 'lastW', -1, 'lastT', [], 'asking', false, 'step', 0, 'mode', '');
            % to this:  (v1.6.6: the start window is already loading, mode 'start')
            app.Fin = struct('ui', app.Fin.ui, 'saveNow', false, 'lastW', -1, 'lastT', [], 'asking', false, 'step', 0, ...
                'mode', FCXD_SVv1.ifelse(strcmp(app.Fin.mode, 'start'), 'start', ''));
            %
            ui.startStep = @(k, txt) app.startStep(k, txt);
            %
            app.H.cam.StopProgress = @(w, a, s, to) app.finishProgress(w, a, s, to);
            %
            try
                R = fcxd_run_session(P, app.H, ui);
            catch e
                R = struct('ok', false, 'aborted', false, 'errorMessage', e.message, 'matPath', '', ...
                    'aviPath', '', 'txtPath', '', 'wavFiles', {{}}, 'framesAcquired', 0, ...
                    'framesLogged', 0, 'warnings', {{}});
                if ~isempty(app.H.ard), app.H.ard.safeOff(); end
            end
            app.H.cam.StopProgress = [];   % SV, November 13, 2026: I added (v1.6.4)
            % SV, November 13, 2026: I added
            % (v1.6.5) a start that failed or was stopped before the session clock ran: no finished box; the
            % box names the step, with Retry / Cancel; its files go to a failed_start_<time> subfolder so the
            % session folder keeps one of each file
            if isfield(R, 'startFailed') && R.startFailed
                app.LastResult = R;
                try
                    fid = fopen(fullfile(app.CtlDir, 'recording.json'), 'w');
                    if fid > 0, fprintf(fid, '{"recording":false,"backlog":-1}'); fclose(fid); end
                catch
                end
                app.Running = false;
                app.setEditing(true);
                try app.LiveBar.allOff(); catch, end
                app.moveFailedStart(R);
                if P.run_PG
                    try
                        if app.H.cam.previewIdle() && ~app.RoiEditing, app.liveFast(true); end
                    catch
                    end
                end
                if R.aborted
                    app.finishHide(); app.Fin.mode = '';
                    % SV, November 18, 2026: I changed
                    % app.logMsg('Start stopped (STOP). Nothing was recorded for this session.');
                    % to this:  (v1.6.8: the loading window's Cancel start, Sam)
                    if app.CancelStart
                        app.logMsg('Start cancelled (Cancel start). The session did not start; Launch again when ready.');
                    else
                        app.logMsg('Start stopped (STOP). Nothing was recorded for this session.');
                    end
                    app.CancelStart = false;
                    %
                else
                    app.startFailedBox(R);
                end
                return;
            end
            %
            app.RateHist = zeros(0, 2); app.showCamRate();   % SV, November 13, 2026: I added (v1.6.5: back to the needed rate)
            app.finishStep(4, 'Saving tracking + cue frames');   % SV, November 13, 2026: I added (v1.6.4)
            app.LastResult = R;
            % SV, November 13, 2026: I added
            % (v1.6.4, rig bug Fib.PMA_02: recording.json still said recording after the session. Video jobs
            % now wait for the whole recording, so tell them it is over)
            try
                fid = fopen(fullfile(app.CtlDir, 'recording.json'), 'w');
                if fid > 0, fprintf(fid, '{"recording":false,"backlog":-1}'); fclose(fid); end
            catch
            end
            %
            % SV, November 12, 2026: I added
            if ~isempty(ebInfo) && ~isempty(R.matPath) && isfile(R.matPath)
                try
                    w = whos('-file', R.matPath);
                    S = struct('session_info', struct());
                    if any(strcmp({w.name}, 'session_info')), S = load(R.matPath, 'session_info'); end
                    S.session_info.empty_box = ebInfo;
                    save(R.matPath, '-struct', 'S', '-append');
                catch e
                    app.logMsg(['session_info.empty_box not written: ' e.message]);
                end
            end
            %
            % SV, November 13, 2026: I added
            app.finishLiveSession(R, P, P.dataDir);    % live track -> quicktrack\, session_info.live_tracking
            %
            app.Running = false;
            app.setEditing(true);
            app.showReviewBtn();   % SV, December 8, 2026: I added (v1.7.8: Review on the SHOCKS AVOIDED tile, active now)
            try app.LiveBar.allOff(); catch, end
            % SV, November 16, 2026: I changed
            % app.RoiConfirmed = false;   % check them again before the next session
            % app.roiStatusText('Next session: check the ROIs, then Confirm ROIs.');
            % to this:
            % (v1.6.5, Sam 2026-11-16: "i also dont want to have to confirm the ROI every time. when i confirm it the first time,
            % thats enough")
            if app.RoiConfirmed
                app.roiStatusText('ROIs confirmed (kept for the next sessions; Edit ROIs to change them).');
            end
            %
            % SV, November 12, 2026: I added
            % (v1.5.9, Sam: "when the experiment is done, the run tab should go back to showing the
            % live image"): the camera runs again for the Run tab, as before Launch
            if P.run_PG
                try
                    if app.H.cam.previewIdle() && ~app.RoiEditing, app.liveFast(true); end
                catch e
                    app.logMsg(['Live image after the session: ' e.message]);
                end
            end
            %

            % ---- report
            lines = {};
            if R.ok
                lines{end+1} = 'Experiment complete.';
            elseif R.aborted
                lines{end+1} = 'Session STOPPED. Shock and all outputs were turned off; files saved.';
            else
                lines{end+1} = ['Session stopped by an error: ' R.errorMessage];
            end
            % SV, November 12, 2026: I changed
            % if ~isempty(R.matPath), lines{end+1} = ['Saved: ' fname(R.matPath)]; end
            % if ~isempty(R.txtPath), lines{end+1} = ['Reward log: ' fname(R.txtPath)]; end
            % if ~isempty(R.aviPath)
            %     lines{end+1} = sprintf('Video: %s (%d frames, %d written)', fname(R.aviPath), ...
            %         R.framesAcquired, R.framesLogged);
            % end
            % for k = 1:numel(R.warnings), lines{end+1} = ['WARNING: ' R.warnings{k}]; end %#ok<AGROW>
            % for k = 1:numel(lines), app.logMsg(lines{k}); end
            % to this:
            % (Sam, 2026-11-12: same spacing as the start box. Groups status / files / checks, a blank
            % line between; the frame count gets its own line. Spec: design\finished_dialog_same_as_start_A)
            gFiles = {}; gCheck = {};
            if ~isempty(R.matPath), gFiles{end+1} = ['Saved: ' fname(R.matPath)]; end
            if ~isempty(R.txtPath), gFiles{end+1} = ['Reward log: ' fname(R.txtPath)]; end
            if ~isempty(R.aviPath)
                gFiles{end+1} = ['Video: ' fname(R.aviPath)];
                gCheck{end+1} = sprintf('Frames: %d recorded, %d written', R.framesAcquired, R.framesLogged);
                % SV, November 13, 2026: I added
                % (v1.6.4, rig bug Fib.PMA_02: 41 frames not written and nothing said so. Say exactly what was
                % lost: the camera writes in order, so they are the last frames)
                % (Sam's pick C wording: "Video: 66,634 of 66,675 frames written (41 missing, 0.8 s at the end).
                % Cue frames: 50-fps estimate, PMA_Analysis corrects them.")
                nLost = R.framesAcquired - R.framesLogged;
                if nLost > 0
                    gCheck{end} = sprintf('Video: %s of %s frames written (%d missing, %.1f s at the end).', ...
                        FCXD_SVv1.thousands(R.framesLogged), FCXD_SVv1.thousands(R.framesAcquired), nLost, nLost / 50);
                    gCheck{end+1} = 'Cue frames: 50-fps estimate, PMA_Analysis corrects them.';
                end
                %
            end
            gWarn = cellfun(@(w) ['WARNING: ' w], R.warnings(:)', 'UniformOutput', false);
            lines = [lines, gFiles, gCheck, gWarn];
            for k = 1:numel(lines), app.logMsg(lines{k}); end
            %
            % SV, November 16, 2026: I added
            % (v1.6.5, Sam: "ridiculous lag frame rate of the live camera": the live view's real rate this session,
            % in the log only (not the finished box), so the rig's number is known)
            try
                cam = app.H.cam;
                if ~isempty(R.aviPath) && cam.RecSec > 0
                    % SV, November 16, 2026: I changed
                    % app.logMsg(sprintf('Live view while recording: %.1f pictures/s (at most %d).', cam.ShownRec / cam.RecSec, cam.LivePicHz));
                    % to this:  (the rate adapts between LivePicHz and LivePicHzMax)
                    % SV, November 17, 2026: I changed
                    % app.logMsg(sprintf('Live view while recording: %.1f pictures/s (adapts %d-%d to keep the tracker on every frame).', ...
                    %     cam.ShownRec / cam.RecSec, cam.LivePicHz, cam.LivePicHzMax));
                    % to this:  (v1.6.7, lab-PC bug report "live view not smooth while recording": the rate was lost when
                    % MATLAB closed. Now also the slowest 10 s, time at the floor and what each part costs, and every
                    % recording adds a line to live_view_log.csv in the jobs control folder, %LOCALAPPDATA%\FCXD_SVv1)
                    S = cam.liveStats();
                    app.logMsg(sprintf(['Live view while recording: %.1f pictures/s (slowest 10 s: %.1f/s; %.0f%% of ' ...
                        'seconds at the floor of %d/s; adapts %d-%d). Tracker %.1f ms per frame, each picture %.1f ms.'], ...
                        S.mean, S.min10, S.floorPct, cam.LivePicHz, cam.LivePicHz, cam.LivePicHzMax, S.trkMs, S.picMs));
                    app.liveViewLog(S);
                    %
                    %
                end
            catch
            end
            %
            % SV, November 12, 2026: I changed
            % app.U.stPhase.Text = lines{1};
            % % SV, November 12, 2026: I added
            % % (v1.5.9, Sam saw "Video: 0 frames" after test1: the last status comes after the camera
            % % stops.) The Run panel keeps the final counts, the same numbers as the finished box.
            % if P.run_PG && ~isempty(R.aviPath)
            %     if R.framesLogged == R.framesAcquired
            %         app.U.stVideo.Text = sprintf('Video: %d frames, all written', R.framesAcquired);
            %         app.U.stVideo.FontColor = [0 0.5 0];
            %     else
            %         app.U.stVideo.Text = sprintf('Video: %d frames, %d written', R.framesAcquired, R.framesLogged);
            %         app.U.stVideo.FontColor = [0.85 0 0];
            %     end
            % end
            % %
            % to this:
            % (v1.5.10, Sam's pick C: "Complete  0:39 . 1822 frames <check> . 18 rewards", the final
            % counts, same numbers as the finished box; Stopped / Error with the reason)
            [tag, summ, warn] = FCXD_SVv1.finalStatus(R, app.LastStat, P.run_PG, P.doReward);
            app.setRunStatus(tag, summ, warn);
            %

            % ---- cue frames (calcCueFrames step, done now)
            if ~isempty(R.matPath) && R.framesLogged > 0
                try
                    cf = fcxd_cue_frames(R.matPath, R.framesLogged, 50, I.sessionName);
                    app.logMsg(sprintf('Cue frames written (%s).', strjoin(fieldnames(cf)', ', ')));
                catch e
                    app.logMsg(['Cue frames: ' e.message]);
                end
            end

            % ---- background video job
            app.finishStep(5, 'Starting the video job');   % SV, November 13, 2026: I added (v1.6.4)
            if ~isempty(R.aviPath) && isfile(R.aviPath) && R.framesLogged > 0 && ~isempty(app.Tools.ffmpeg)
                try
                    app.queueVideoJob(R, root, I);
                    app.logMsg('Video job queued: compressing in the background. You can start the next session.');
                catch e
                    app.logMsg(['Could not queue the video job: ' e.message]);
                end
            end
            % SV, November 11, 2026: I added
            % ---- free space after this session (Sam, 2026-11-11). The Disk line and
            % the space check at the next Launch then use the new number.
            if P.run_PG
                gb = app.refreshFreeSpace();
                if ~isnan(gb)
                    per = FCXD_SVv1.videoNeedGB(app.estimateMinutes('max'));
                    nMore = max(0, floor(gb / per));
                    % SV, November 12, 2026: I changed
                    % if nMore == 0
                    %     lines{end+1} = sprintf(['WARNING: %.0f GB free on the data drive, not enough for another ' ...
                    %         'session like this one (up to %.0f GB). Free up space before the next Launch.'], gb, per);
                    % else
                    %     lines{end+1} = sprintf('Disk: %.0f GB free, room for about %d more session(s) like this one (up to %.0f GB each).', ...
                    %         gb, nMore, per);
                    % end
                    % app.logMsg(lines{end});
                    % to this:
                    % (the Disk line goes in the checks group, under Frames)
                    if nMore == 0
                        gCheck{end+1} = sprintf(['WARNING: %.0f GB free on the data drive, not enough for another ' ...
                            'session like this one (up to %.0f GB). Free up space before the next Launch.'], gb, per);
                    else
                        gCheck{end+1} = sprintf('Disk: %.0f GB free, room for about %d more session(s) like this one (up to %.0f GB each).', ...
                            gb, nMore, per);
                    end
                    app.logMsg(gCheck{end});
                    %
                end
            end
            %
            % SV, November 12, 2026: I changed
            % if ~app.Quiet
            %     ic = 'success'; if ~R.ok, ic = 'warning'; end
            %     uialert(app.Fig, strjoin(lines, newline), 'Session finished', 'Icon', ic);
            % end
            % to this:
            % (uialert has no width setting in R2020b: the box keeps its width; the frame count
            % moving to its own line keeps the Video line from wrapping)
            app.LastFinishMsg = FCXD_SVv1.joinGroups({lines(1), gFiles, gCheck, gWarn});
            app.finishHide();   % SV, November 13, 2026: I added (v1.6.4: the wait box goes before the finished box)
            if ~app.Quiet
                % SV, November 16, 2026: I changed
                % ic = 'success'; if ~R.ok, ic = 'warning'; end
                % uialert(app.Fig, app.LastFinishMsg, 'Session finished', 'Icon', ic);
                % to this:  (v1.6.6, Sam: "make it one popup and copy the style": the session window, mode 'done')
                app.winDone(lines{1}, gFiles, gCheck, gWarn, R, [tag '   ' summ]);
                %
            end
            %

            function s = onoff(v)
                if v, s = 'on'; else, s = 'off'; end
            end
            function s = fname(p)
                [~, a, b] = fileparts(p);
                s = [a b];
            end
        end

        % SV, November 16, 2026: I changed
        % function queueVideoJob(app, R, root, I)
        %     P = app.P;
        %     s = struct();
        %     s.prefix = P.exp_ID;
        % to this:
        % (v1.6.6, Session tools > Compress + upload again: id = that session's ID (default the Session panel's, as
        % before); noArchive = the raw .avi is already in og_large_vids)
        function queueVideoJob(app, R, root, I, id, noArchive)
            P = app.P;
            if nargin < 5 || isempty(id), id = P.exp_ID; end
            if nargin < 6, noArchive = false; end
            s = struct();
            s.prefix = id;
            %
            s.mat = R.matPath;
            s.txt = R.txtPath;
            s.avi = R.aviPath;
            s.ffmpeg = app.Tools.ffmpeg;
            s.ffprobe = app.Tools.ffprobe;
            s.resolution = P.resolution;
            s.codec = P.codec;
            s.crf = P.crf;
            s.preset = P.preset;
            s.infoBarStyle = P.infoBarStyle;
            s.beamBrokenState = P.beamBrokenState;
            s.readRate = P.readRate;
            % SV, November 13, 2026: I changed
            % s.archiveDir = fullfile(root, 'og_large_vids');      % PMA layout: <root>\og_large_vids
            % s.workDir = fullfile(root, '_preprocess_work');
            % to this:
            % (v1.6.1, Sam: og_large_vids goes in the day folder, next to that day's sessions:
            % <Record to>\<group>_<Day>\og_large_vids, test runs in test_runs\og_large_vids. And the
            % scratch files no longer go in the data folders ("not necessary"): one work folder per
            % PC, %LOCALAPPDATA%\FCXD_SVv1\work, a subfolder per job that the job deletes when it is
            % done; the job list (jobs\) is read from there, whichever Record-to folder it came from)
            % SV, November 19, 2026: I changed
            % s.archiveDir = fullfile(root, I.condition, 'og_large_vids');
            % to this:
            % (v1.6.9, Sam: "a single og_raw_vids folder for each experiment (like Fib.PMA, or PVFP, or DCSP) that all new
            % large videos get moved into"; picks: in the Record-to folder, older per-day og_large_vids left as they are)
            % SV, November 21, 2026: I changed
            % s.archiveDir = fullfile(root, FCXD_SVv1.RawDir);
            % to this:  (v1.7.3, Sam: one og_large_vids for all experiments, a folder per experiment, a folder per day)
            s.archiveDir = FCXD_SVv1.largeVidDir(root, I.condition);
            %
            %
            % SV, November 16, 2026: I changed
            % s.jobId = [P.exp_ID '_' datestr(now, 'yyyymmdd_HHMMSS')];
            % to this:  (v1.6.6, see the function's header)
            if noArchive, s.archiveDir = ''; end
            s.jobId = [id '_' datestr(now, 'yyyymmdd_HHMMSS')];
            %
            s.jobDir = fullfile(app.CtlDir, 'work', 'jobs');
            s.workDir = fullfile(app.CtlDir, 'work', s.jobId);
            %
            s.copyTo = '';
            % SV, November 12, 2026: I changed
            % if P.autoCopy && ~isempty(P.boxDir), s.copyTo = fullfile(P.boxDir, I.condition, I.sessionName); end
            % to this:
            % test runs (test1, test2, ...) stay on the rig: never copied to Box
            if P.autoCopy && ~isempty(P.boxDir) && ~I.isTest, s.copyTo = fullfile(P.boxDir, I.condition, I.sessionName); end
            %
            % SV, November 13, 2026: I added
            % (v1.6.2, Sam: "Yes, match it": in Box the raw .avi goes to <Box>\<group>_<Day>\og_large_vids,
            % like on the rig; everything else stays in the Box session folder)
            s.copyRawTo = '';
            % SV, November 19, 2026: I changed
            % if ~isempty(s.copyTo), s.copyRawTo = fullfile(P.boxDir, I.condition, 'og_large_vids'); end
            % to this:  (v1.6.9: Box mirrors it, <Box experiment>\og_raw_vids)
            % SV, November 21, 2026: I changed
            % if ~isempty(s.copyTo), s.copyRawTo = fullfile(P.boxDir, FCXD_SVv1.RawDir); end
            % to this:  (v1.7.3, Sam: "i want this on box and on the videos recorded to the computers drive": Box the same,
            % <folder holding the Box experiment>\og_large_vids\<experiment>_og_large_vids\<group>_<Day>)
            if ~isempty(s.copyTo), s.copyRawTo = FCXD_SVv1.largeVidDir(P.boxDir, I.condition); end
            %
            %
            %
            cues = dir(fullfile(fileparts(R.matPath), '*_cue_frames.csv'));
            cues = fullfile({cues.folder}, {cues.name});
            % SV, November 12, 2026: I changed
            % s.copyFiles = [{R.matPath}, {R.txtPath}, R.wavFiles, cues];
            % to this:
            % (v1.5.11: the empty-box photo goes to Box with the session)
            eb = dir(fullfile(fileparts(R.matPath), '*_empty_box.png'));
            eb = fullfile({eb.folder}, {eb.name});
            s.copyFiles = [{R.matPath}, {R.txtPath}, R.wavFiles, cues, eb];
            %
            s.copyFiles = s.copyFiles(~cellfun(@isempty, s.copyFiles));
            s.copyRaw = P.copyRaw;
            % SV, November 13, 2026: I added
            % (v1.6.4) the bottom stats bar: only when the box is ticked and this session was tracked live
            % (finishLiveSession has saved quicktrack\<video>_live_quicktrack.mat by now)
            s.statsBar = false; s.liveMat = ''; s.roiColors = [];
            if isfield(P, 'statsBar') && isequal(logical(P.statsBar), true)
                [~, an] = fileparts(R.aviPath);
                lm = fullfile(fileparts(R.matPath), FCXD_SVv1.QtDir, [an '_live_quicktrack.mat']);   % SV, November 20, 2026: I changed 'quicktrack' to FCXD_SVv1.QtDir (v1.7.1)
                if isfile(lm)
                    s.statsBar = true; s.liveMat = lm; s.roiColors = app.roiColors255();
                end
            end
            %
            % SV, November 18, 2026: I added
            % (v1.6.8, Sam: "for the quicktrack image that is saved, you can add the completed experiment info bars at
            % top and bottom"; picks A (full size) + "when the video is made": the job puts the finished video's top and
            % bottom bars on the map without its pill (saveTrackMap's clean copy) and replaces the quicktrack\ map)
            [~, an2] = fileparts(R.aviPath);
            s.mapClean = fullfile(app.CtlDir, 'work', 'maps', [an2 '_map_clean.png']);
            s.mapOut = fullfile(fileparts(R.matPath), FCXD_SVv1.QtDir, [an2 '_track_freezing_map.png']);   % SV, November 20, 2026: I changed 'quicktrack' to FCXD_SVv1.QtDir (v1.7.1)
            if ~isfile(s.mapClean) || ~isfile(s.mapOut), s.mapClean = ''; s.mapOut = ''; end
            %
            s.expectedFrames = R.framesLogged;
            % SV, November 12, 2026: I added
            s.controlDir = app.CtlDir;
            % SV, November 12, 2026: I changed
            % if ~P.compressNow          % "Compress right after each session" off: wait for Resume
            %     app.writePauseFlag();
            %     app.showPauseState();
            %     app.logMsg('Video waits: press Resume (Video jobs) to compress it.');
            % end
            % to this:
            % (v1.5.10, Sam's pick A: the job itself waits, "waiting to compress" / "waiting to upload",
            % until Compress now / Upload now; Pause stays for running jobs only)
            s.waitCompress = ~P.compressNow;
            s.waitUpload = ~P.uploadNow;
            % SV, November 13, 2026: I changed
            % if s.waitCompress, app.logMsg('Video waits to compress: press Compress now (Video jobs).'); end
            % if s.waitUpload && ~isempty(s.copyTo)
            %     app.logMsg('After compressing it waits to upload: press Upload now (Video jobs).');
            % end
            % to this:  (v1.6.4: Resume jobs releases them; Compress now / Upload now are gone)
            % SV, November 16, 2026: I changed
            % if s.waitCompress, app.logMsg('Video waits to compress: press Resume jobs (Video jobs).'); end
            % to this:  (v1.6.6: the Run | Hold switches replace Resume jobs)
            if s.waitCompress, app.logMsg('Video waits to compress: Compress is on Hold (switch it to Run, Video jobs).'); end
            %
            if s.waitUpload && ~isempty(s.copyTo)
                % SV, November 16, 2026: I changed
                % app.logMsg('After compressing it waits to upload: press Resume jobs (Video jobs).');
                % to this:  (v1.6.6: the Run | Hold switches replace Resume jobs)
                app.logMsg('After compressing it waits to upload: Upload to Box is on Hold (switch it to Run, Video jobs).');
                %
            end
            %
            %
            %
            % SV, November 19, 2026: I added
            % (v1.6.9) the session's quicktrack\ folder for the Box copy (Sam: "make sure the quicktrack gets to box as
            % well"); the experiment folder here and in Box for the activity-map PDF (not for test runs)
            s.quicktrackDir = fullfile(fileparts(R.matPath), FCXD_SVv1.QtDir);   % SV, November 20, 2026: I changed 'quicktrack' to FCXD_SVv1.QtDir (v1.7.1)
            if ~isfolder(s.quicktrackDir), s.quicktrackDir = ''; end
            s.expDir = ''; s.boxExpDir = ''; s.expName = '';
            if ~I.isTest
                s.expDir = root; [~, en, ee] = fileparts(root); s.expName = [en ee];
                if ~isempty(s.copyTo), s.boxExpDir = P.boxDir; end
            end
            % a run ended with Stop (Sam: "an option to discard what was just created"): the job waits for Keep run or
            % Discard this run in the end window (session tools' re-runs pass an id, never held)
            stopped = nargin < 5 && isfield(R, 'aborted') && R.aborted;
            if stopped
                s.waitCompress = true;
                s.holdMsg = 'Stopped run: waiting for Keep run or Discard this run (end window)';
            end
            %
            job = fcxd_start_encode(s);
            % SV, November 25, 2026: I added  (v1.7.4: e.g. an upload-only job whose .mp4 bars don't fit the map)
            if isfield(job, 'note') && ~isempty(job.note), app.logMsg(job.note); end
            %
            % SV, November 19, 2026: I added
            if stopped
                app.StopHold = struct('statusPath', job.statusPath, 'sessDir', fileparts(R.matPath), 'id', id);
                app.logMsg('Stopped run: its video waits for Keep run or Discard this run.');
            end
            %
            app.Jobs(end+1) = struct('statusPath', job.statusPath, 'progressPath', job.progressPath, ...
                'nFrames', job.nFrames, 'prefix', job.prefix, 'outPath', job.outPath, 'jobFile', job.jobFile);
            app.updateJobs();
        end

        % SV, November 16, 2026: I added
        % ======================================================= Video jobs panel (v1.6.6, Sam's pick A1 + R1a)
        % Sam: "can you design a cleaner video jobs background panel?"; layout A1 (each job one row: name, state, its
        % steps, a progress bar) and options R1a: Compress [Run | Hold] and Upload to Box [Run | Hold] replace the two
        % checkboxes and Pause / Resume; the video look and raw-to-Box move to the Session panel under Copy to Box.
        % Spec: design\video_jobs_panel_A1_R1a (Sam 2026-11-16).md. The old controls stay (hidden) so their settings
        % and the tests that read them keep working.
        function buildJobsA1(app, gl)
            % --- rows 1-2: the two switches; the CPU meter moves next to Compress, the Box hint next to Upload
            s1 = uigridlayout(gl, [1 3]); s1.Padding = [0 0 0 0]; s1.ColumnSpacing = 6;
            s1.ColumnWidth = {92, 112, '1x'};
            s1.Layout.Row = 1; s1.Layout.Column = [1 3];
            uilabel(s1, 'Text', 'Compress', 'FontWeight', 'bold', 'Tooltip', ...
                'Run: each video is compressed when the PC is free (never while a session records). Hold: videos wait here, and one compressing pauses.');
            app.U.swCompress = app.makeRunHold(s1, 'compress');

            s2 = uigridlayout(gl, [1 3]); s2.Padding = [0 0 0 0]; s2.ColumnSpacing = 6;
            s2.ColumnWidth = {92, 112, '1x'};
            s2.Layout.Row = 2; s2.Layout.Column = [1 3];
            uilabel(s2, 'Text', 'Upload to Box', 'FontWeight', 'bold', 'Tooltip', ...
                'Run: compressed videos and the session files go to Copy to Box (Session panel). Hold: they wait, and an upload running pauses.');
            app.U.swUpload = app.makeRunHold(s2, 'upload');
            app.U.uploadHint.Parent = s2; app.U.uploadHint.Layout.Row = 1; app.U.uploadHint.Layout.Column = 3;
            % CPU on its own line under the switches, labelled (Sam: "the CPU bar is awkwardly to the right with no label")
            s3 = uigridlayout(gl, [1 3]); s3.Padding = [0 0 0 0]; s3.ColumnSpacing = 6;
            s3.ColumnWidth = {92, '1x', 'fit'};
            s3.Layout.Row = 4; s3.Layout.Column = [1 3];
            uilabel(s3, 'Text', 'CPU', 'FontWeight', 'bold', 'Tooltip', app.U.cpuText.Tooltip);
            app.U.cpuMeter.Parent = s3; app.U.cpuMeter.Layout.Row = 1; app.U.cpuMeter.Layout.Column = 2;
            app.U.cpuText.Parent = s3; app.U.cpuText.Layout.Row = 1; app.U.cpuText.Layout.Column = 3;
            % --- the old rows 1-8 go: their controls hide (or move to the Session panel)
            hs = {app.U.compressNow, app.U.uploadNow, app.U.compressNowBtn, app.U.uploadNowBtn, ...
                app.U.pauseBtn.Parent, app.U.cpuHint, app.U.lookGroup.Parent};
            for k = 1:numel(hs)
                try hs{k}.Visible = 'off'; catch, end
            end
            % --- Session panel, under Copy to Box: Video [dropdown] [More], the raw .avi box, its warning, the fold-out
            vg = app.U.boxDir.Parent;
            % SV, December 4, 2026: I changed
            % vg.RowHeight = {22, 28, 22, 22, 0, 0};
            % to this:  (v1.7.6: row 2, the grey hint, is in the "?" beside Copy to Box now)
            vg.RowHeight = {22, 0, 22, 22, 0, 0};
            %
            lv = uilabel(vg, 'Text', 'Video', 'Tooltip', 'How the compressed .mp4 looks (set once per experiment)');
            lv.Layout.Row = 3; lv.Layout.Column = 1;
            app.U.videoLook = uidropdown(vg, 'Items', {'Info + tracking bars', 'Info bar only', 'Camera only'}, ...
                'Value', FCXD_SVv1.videoChoice(app.P), ...
                'Tooltip', ['Info bar: the timeline + pills above the picture. Tracking bar: the live tracking numbers ' ...
                'under it (sessions tracked live). Camera only: the scaled picture alone.'], ...
                'ValueChangedFcn', @(s, ~) app.setVideoChoice(s.Value));
            app.U.videoLook.Layout.Row = 3; app.U.videoLook.Layout.Column = [2 3];
            app.U.moreBtn.Parent = vg; app.U.moreBtn.Layout.Row = 4; app.U.moreBtn.Layout.Column = 3;
            app.U.moreBtn.Text = [char(9656) ' More'];
            app.U.statsBar.Parent = vg; app.U.statsBar.Layout.Row = 4; app.U.statsBar.Layout.Column = 3;
            app.U.statsBar.Visible = 'off';
            app.U.copyRaw.Parent = vg; app.U.copyRaw.Layout.Row = 4; app.U.copyRaw.Layout.Column = [1 2];
            app.U.copyRaw.Text = 'Also upload the raw .avi to Box (~50 GB)';
            app.U.rawWarn.Parent = vg; app.U.rawWarn.Layout.Row = 5; app.U.rawWarn.Layout.Column = [1 3];
            app.U.videoOpts.Parent = vg; app.U.videoOpts.Layout.Row = 6; app.U.videoOpts.Layout.Column = [1 3];
            app.U.jobRawGrid.Visible = 'off';
            app.U.jobRawGrid = vg;          % the raw checkbox's grid (tests and showBoxCopy look it up)
            app.U.videoGrid = vg;
            gl.RowHeight = {24, 24, 0, 18, 0, 0, 0, 0, '1x', 24};
            % --- row 9: the jobs, one row each (the table stays, hidden: tests read its Data)
            app.U.jobTable.Visible = 'off';
            jl = uigridlayout(gl, [1 1]); jl.Padding = [0 0 0 0]; jl.RowSpacing = 1;
            jl.BackgroundColor = [0.86 0.86 0.86]; jl.Scrollable = 'on';
            jl.Layout.Row = 9; jl.Layout.Column = [1 3];
            jl.RowHeight = {24};
            app.U.jobList = jl;
            app.U.jobEmpty = uilabel(jl, 'Text', '  No video jobs yet', 'FontColor', [0.45 0.45 0.45], ...
                'BackgroundColor', [1 1 1]);
            app.U.jobFiller = uilabel(jl, 'Text', '', 'BackgroundColor', [1 1 1]);
            app.U.jobRows = struct('g', {}, 'name', {}, 'state', {}, 'steps', {}, 'bar', {}, 'fill', {});
            % SV, November 17, 2026: I added
            % (v1.6.7, Sam: the Video / raw .avi / More rows "should all move back to the video jobs tab"; his pick V1
            % ("settings on their step", spec design\video_settings_V1 (Sam 2026-11-17).md): a grey line under each
            % switch says what that step will do, and a gear on each step opens its menu, in the Session tools style.
            % The old controls stay (hidden) so the settings and their checks keep one source)
            app.U.videoLookLbl = lv;
            app.buildVideoV1(gl, s1, s2);
            %
            app.syncHoldFlags();
            app.showRunHold();
            app.showBoxCopy();
        end

        % SV, November 17, 2026: I added
        function buildVideoV1(app, gl, s1, s2)
            % (v1.6.7, pick V1) the Compress and Upload rows get a second line (what the step will do) and a gear menu
            mu = [0.42 0.42 0.42];
            s1.RowHeight = {24, 15}; s1.RowSpacing = 1;
            s2.RowHeight = {24, 15}; s2.RowSpacing = 1;
            gc = uigridlayout(s1, [1 2]); gc.Padding = [0 0 0 0]; gc.ColumnWidth = {'1x', 28};
            gc.Layout.Row = 1; gc.Layout.Column = 3;
            uilabel(gc, 'Text', '');
            app.U.compressGear = uibutton(gc, 'Text', '', 'Icon', FCXD_SVv1.gearIcon(), ...
                'Tooltip', 'Video settings: how the .mp4 looks; size, quality, speed', ...
                'ButtonPushedFcn', @(~, ~) app.openStepMenu('compress'));
            app.U.compressSum = uilabel(s1, 'Text', '', 'FontSize', 11, 'FontColor', mu);
            app.U.compressSum.Layout.Row = 2; app.U.compressSum.Layout.Column = [2 3];
            app.U.uploadHint.Visible = 'off';
            app.U.uploadHint.Layout.Row = 2; app.U.uploadHint.Layout.Column = 1;
            gu = uigridlayout(s2, [1 2]); gu.Padding = [0 0 0 0]; gu.ColumnWidth = {'1x', 28};
            gu.Layout.Row = 1; gu.Layout.Column = 3;
            uilabel(gu, 'Text', '');
            app.U.uploadGear = uibutton(gu, 'Text', '', 'Icon', FCXD_SVv1.gearIcon(), ...
                'Tooltip', 'Upload settings: the raw .avi too or not', ...
                'ButtonPushedFcn', @(~, ~) app.openStepMenu('upload'));
            app.U.uploadSum = uilabel(s2, 'Text', '', 'FontSize', 11, 'FontColor', mu);
            app.U.uploadSum.Layout.Row = 2; app.U.uploadSum.Layout.Column = [2 3];
            % the menus
            cm = uicontextmenu(app.Fig);
            uimenu(cm, 'Text', 'Video', 'Enable', 'off');
            looks = {'Info + tracking bars', 'Info bar only', 'Camera only'};
            app.U.lookItems = gobjects(1, 3);
            for k = 1:3
                app.U.lookItems(k) = uimenu(cm, 'Text', looks{k}, 'MenuSelectedFcn', @(~, ~) app.setVideoChoice(looks{k}));
            end
            app.U.optsItem = uimenu(cm, 'Text', 'Size, quality, speed...', 'Separator', 'on', ...
                'MenuSelectedFcn', @(~, ~) app.toggleVideoOpts());
            app.U.compressMenu = cm;
            um = uicontextmenu(app.Fig);
            app.U.rawItem = uimenu(um, 'Text', 'Also upload the raw .avi (~50 GB)', ...
                'MenuSelectedFcn', @(~, ~) app.setP('copyRaw', ~logical(app.P.copyRaw)));
            app.U.uploadMenu = um;
            % size / quality / speed: the fold-out goes back into this panel, under CPU, with a Done button
            % (Sam, seeing it open under CPU: "can you make it a bit more clear it's a dropdown? give it a border and a
            % background": a white framed box hanging right under the Compress row, row 3 of its grid)
            og = app.U.videoOpts;
            op = uipanel(s1, 'BorderType', 'line', 'BackgroundColor', [1 1 1], 'Visible', 'off');
            op.Layout.Row = 3; op.Layout.Column = [1 3];
            app.U.optsPanel = op;
            og.Parent = op; og.BackgroundColor = [1 1 1]; og.Padding = [8 6 8 6];
            og.RowHeight = {22, 22, 22, 22};
            app.U.optsDone = uibutton(og, 'Text', 'Done', 'ButtonPushedFcn', @(~, ~) app.toggleVideoOpts());
            app.U.optsDone.Layout.Row = 4; app.U.optsDone.Layout.Column = 4;
            og.Visible = 'off';
            s1.RowHeight = {24, 15, 0};
            r = gl.RowHeight; r{1} = 40; r{2} = 40; r{app.U.optsRow} = 0; gl.RowHeight = r;
            % the Session panel: only Copy to Box again
            hs = {app.U.videoLookLbl, app.U.videoLook, app.U.copyRaw, app.U.moreBtn, app.U.rawWarn};
            for q = 1:numel(hs), hs{q}.Visible = 'off'; end
            % SV, December 4, 2026: I changed
            % vg = app.U.videoGrid; vg.RowHeight = {22, 28, 0, 0, 0, 0};
            % to this:  (v1.7.6: the grey hint row is in the "?" beside Copy to Box now)
            vg = app.U.videoGrid; vg.RowHeight = {22, 0, 0, 0, 0, 0};
            %
            app.U.videoV1 = true;
            app.fitVideoRows();
            app.showVideoSettings();
        end

        function tf = videoOptsOpen(app)
            % (v1.6.7) the size / quality / speed box is open
            tf = isfield(app.U, 'optsPanel') && isvalid(app.U.optsPanel) && strcmp(app.U.optsPanel.Visible, 'on');
        end

        function openStepMenu(app, which)
            % (v1.6.7, pick V1) a step's gear: its menu under the gear, like Session tools
            try
                app.showVideoSettings();
                b = app.U.([which 'Gear']);
                p = getpixelposition(b, true);
                open(app.U.([which 'Menu']), p(1), p(2));
            catch e
                app.logMsg(['Video settings menu: ' e.message]);
            end
        end

        function showVideoSettings(app)
            % (v1.6.7, pick V1) the grey line under each switch and the menus' ticks follow the settings
            if ~isfield(app.U, 'compressSum') || ~isvalid(app.U.compressSum), return; end
            P = app.P;
            look = FCXD_SVv1.videoChoice(P);
            cod = FCXD_SVv1.ifelse(strcmpi(P.codec, 'libx264'), 'H.264', 'H.265');
            app.U.compressSum.Text = sprintf('%s %s %s', look, char(183), strrep(P.resolution, 'x', char(215)));
            app.U.compressSum.Tooltip = sprintf('%s, %s, quality (CRF) %s, speed %s, read limit %sx', look, ...
                P.resolution, cod, FCXD_SVv1.videoNumText('crf', P.crf), P.preset, FCXD_SVv1.videoNumText('readRate', P.readRate));
            for k = 1:numel(app.U.lookItems)
                app.U.lookItems(k).Checked = FCXD_SVv1.ifelse(strcmp(app.U.lookItems(k).Text, look), 'on', 'off');
            end
            app.U.optsItem.Checked = FCXD_SVv1.ifelse(strcmp(app.U.videoOpts.Visible, 'on'), 'on', 'off');
            hasBox = ~isempty(strtrim(P.boxDir));
            raw = hasBox && logical(P.copyRaw);
            if ~hasBox
                app.U.uploadSum.Text = 'Set Copy to Box first (Session panel)';
                app.U.uploadSum.FontColor = [0.6 0.35 0];
                app.U.uploadSum.Tooltip = '';
            elseif raw
                app.U.uploadSum.Text = sprintf('.mp4 + session files + raw .avi (~50 GB)');
                app.U.uploadSum.FontColor = [0.6 0.35 0];
                app.U.uploadSum.Tooltip = strtrim(app.U.rawWarn.Text);
            else
                app.U.uploadSum.Text = sprintf('.mp4 + session files %s raw .avi: no', char(183));
                app.U.uploadSum.FontColor = [0.42 0.42 0.42];
                app.U.uploadSum.Tooltip = 'The raw .avi stays on this PC (og_large_vids, next to the experiment folders)';   % SV, November 21, 2026: I changed (og_raw_vids) (v1.6.9; before (og_large_vids)) to this (v1.7.3)
            end
            app.U.rawItem.Checked = FCXD_SVv1.ifelse(logical(P.copyRaw), 'on', 'off');
            app.U.rawItem.Enable = FCXD_SVv1.ifelse(hasBox, 'on', 'off');
            if isvalid(app.U.copyRaw), app.U.copyRaw.Value = logical(P.copyRaw); end
        end
        %

        function b = makeRunHold(app, parent, which)
            % a two-button switch Run | Hold (the one in force coloured: Run blue, Hold amber)
            b = uigridlayout(parent, [1 2]); b.Padding = [0 0 0 0]; b.ColumnSpacing = 0;
            uibutton(b, 'Text', 'Run', 'ButtonPushedFcn', @(~, ~) app.setRunHold(which, 'Run'));
            uibutton(b, 'Text', 'Hold', 'ButtonPushedFcn', @(~, ~) app.setRunHold(which, 'Hold'));
        end

        function setRunHold(app, which, v)
            % Run: lets the waiting videos of that step go and clears its hold; Hold: new videos wait there and a running
            % one pauses (the job reads hold_<step>.flag, fcxd_job.ps1)
            run = strcmp(v, 'Run');
            app.setP([which 'Now'], run);
            app.syncHoldFlags();
            if run
                % the old Pause jobs flag (that button is gone) never keeps a job stopped behind Run
                if app.isPaused(), try delete(fullfile(app.CtlDir, 'pause.flag')); catch, end, end
                n = app.releaseJobs(which, true);
                app.logMsg(sprintf('%s: Run%s.', FCXD_SVv1.ifelse(strcmp(which, 'compress'), 'Compress', 'Upload to Box'), ...
                    FCXD_SVv1.ifelse(n > 0, sprintf(' (%d waiting video job(s) let go)', n), '')));
            else
                app.logMsg(sprintf('%s: Hold (videos wait at this step; one running pauses).', ...
                    FCXD_SVv1.ifelse(strcmp(which, 'compress'), 'Compress', 'Upload to Box')));
            end
            app.showRunHold();
            app.showPauseState();
            try app.updateJobs(); catch, end
        end

        function syncHoldFlags(app)
            % hold_compress.flag / hold_upload.flag in the control folder = the switches on Hold (the app's own files)
            if isempty(app.CtlDir) || ~isfolder(app.CtlDir), return; end
            w = {'compress', logical(app.P.compressNow); 'upload', logical(app.P.uploadNow)};
            for k = 1:2
                f = fullfile(app.CtlDir, ['hold_' w{k, 1} '.flag']);
                try
                    if w{k, 2}
                        if isfile(f), delete(f); end
                    elseif ~isfile(f)
                        fid = fopen(f, 'w'); if fid > 0, fprintf(fid, 'hold %s', datestr(now)); fclose(fid); end
                    end
                catch
                end
            end
        end

        function showRunHold(app)
            % the switches show the settings: Run blue, Hold amber; Upload greyed without a Copy to Box folder
            if ~isfield(app.U, 'swCompress') || ~isvalid(app.U.swCompress), return; end
            sw = {app.U.swCompress, logical(app.P.compressNow); app.U.swUpload, logical(app.P.uploadNow)};
            for k = 1:2
                b = sw{k, 1}; kids = b.Children;
                tr = kids(strcmp({kids.Text}, 'Run')); th = kids(strcmp({kids.Text}, 'Hold'));
                tr.BackgroundColor = FCXD_SVv1.ifelse(sw{k, 2}, [0.80 0.89 1.00], [0.96 0.96 0.96]);
                th.BackgroundColor = FCXD_SVv1.ifelse(sw{k, 2}, [0.96 0.96 0.96], [1.00 0.89 0.66]);
                tr.FontWeight = FCXD_SVv1.ifelse(sw{k, 2}, 'bold', 'normal');
                th.FontWeight = FCXD_SVv1.ifelse(sw{k, 2}, 'normal', 'bold');
            end
            hasBox = ~isempty(strtrim(app.P.boxDir));
            set(app.U.swUpload.Children, 'Enable', FCXD_SVv1.ifelse(hasBox, 'on', 'off'));
        end

        function setVideoChoice(app, v)
            % Session panel > Video: Info bar + tracking bar / Info bar only / Camera only (was Video look + the
            % tracking-bar checkbox in Video jobs)
            if strcmp(v, 'Camera only')
                app.setP('infoBarStyle', 'none');
            elseif strcmpi(app.P.infoBarStyle, 'none')
                app.setP('infoBarStyle', 'sleek');
            end
            app.setP('statsBar', strcmp(v, 'Info + tracking bars'));
            try
                app.U.statsBar.Value = logical(app.P.statsBar);
                if strcmpi(app.P.infoBarStyle, 'none')
                    app.U.lookGroup.SelectedObject = app.U.lookCam;
                else
                    app.U.lookGroup.SelectedObject = app.U.lookBar;
                end
            catch
            end
        end

        function endJobRender(app)
            % (v1.6.6) the end of a job list redraw, also when it stopped on an error
            try app.JobRendering = false; catch, end
        end

        function fitVideoRows(app)
            % the Copy to Box group's height in the Session panel follows its rows, then the panel's
            if ~isfield(app.U, 'videoGrid') || ~isvalid(app.U.videoGrid), return; end
            vg = app.U.videoGrid; r = vg.RowHeight;
            h = sum(cellfun(@(x) x, r)) + vg.RowSpacing * (numel(r) - 1);
            sg = app.U.sessionOuter.grid; rh = sg.RowHeight; rh{app.U.sessionOuter.boxRow} = h; sg.RowHeight = rh;
            app.fitSessionPanel();
        end

        function renderJobList(app, J)
            % A1: one row per job, newest first: name + state, its steps (coloured), a progress bar while it runs
            if ~isfield(app.U, 'jobList') || ~isvalid(app.U.jobList), return; end
            % (v1.6.6 release test, once: a row's layout was empty here, cause not found. Two safeguards: the 2-s
            % jobs timer never redraws while a redraw is running, and an unusable row is logged and the list rebuilt)
            if app.JobRendering, return; end
            app.JobRendering = true;
            cl = onCleanup(@() app.endJobRender());
            ok = arrayfun(@(r) isscalar(r.g) && isvalid(r.g) && ~isempty(r.g.Layout), app.U.jobRows);
            if ~all(ok)
                k = find(~ok, 1); r = app.U.jobRows(k);
                app.logMsg(sprintf(['Video jobs list: row %d of %d was unusable (%s, %d x %d); the list is rebuilt. ' ...
                    'Please keep this line for Cajal.'], k, numel(ok), class(r.g), size(r.g, 1), size(r.g, 2)));
                for q = find(ok), try delete(app.U.jobRows(q).g); catch, end, end
                app.U.jobRows = app.U.jobRows([]);
            end
            jl = app.U.jobList; n = numel(J);
            while numel(app.U.jobRows) < n
                g = uigridlayout(jl, [3 2]); g.Padding = [8 4 8 4]; g.RowSpacing = 1; g.ColumnSpacing = 6;
                g.ColumnWidth = {'1x', 'fit'}; g.RowHeight = {18, 16, 4}; g.BackgroundColor = [1 1 1];
                nm = uilabel(g, 'Text', '', 'FontWeight', 'bold');
                st = uilabel(g, 'Text', '', 'HorizontalAlignment', 'right');
                sp = uilabel(g, 'Text', '', 'Interpreter', 'html', 'WordWrap', 'on', 'VerticalAlignment', 'top');
                sp.Layout.Column = [1 2];
                bg = uigridlayout(g, [1 2]); bg.Padding = [0 0 0 0]; bg.ColumnSpacing = 0; bg.Layout.Column = [1 2];
                fl = uilabel(bg, 'Text', '', 'BackgroundColor', [0.20 0.51 0.85]);
                uilabel(bg, 'Text', '', 'BackgroundColor', [0.90 0.90 0.90]);
                app.U.jobRows(end + 1) = struct('g', g, 'name', nm, 'state', st, 'steps', sp, 'bar', bg, 'fill', fl);
            end
            rh = cell(1, numel(app.U.jobRows) + 2);
            rh{1} = FCXD_SVv1.ifelse(n == 0, 24, 0);
            rh{end} = '1x'; app.U.jobFiller.Layout.Row = numel(rh);
            app.U.jobEmpty.Visible = FCXD_SVv1.ifelse(n == 0, 'on', 'off');
            for k = 1:numel(app.U.jobRows)
                R = app.U.jobRows(k);
                R.g.Layout.Row = k + 1;
                if k > n, R.g.Visible = 'off'; rh{k + 1} = 0; continue; end
                [right, rc, html, pct, lines] = FCXD_SVv1.jobRowText(J(k), app.P);
                R.g.Visible = 'on';
                if ~strcmp(R.name.Text, J(k).prefix), R.name.Text = J(k).prefix; end
                if ~strcmp(R.state.Text, right), R.state.Text = right; end
                R.state.FontColor = rc;
                if ~strcmp(R.steps.Text, html), R.steps.Text = html; end
                % SV, December 8, 2026: I added  (v1.7.8, Sam forgot what the check marks meant: hover says)
                if isempty(R.steps.Tooltip)
                    R.steps.Tooltip = ['Compressed = the small .mp4 is made and has every recorded frame (checked; a ' ...
                        'mismatch fails the job and keeps the raw video). Info bar = the event bar is drawn on the video ' ...
                        '(Video settings). Raw archived = the raw .avi moved to og_large_vids. On Box = the session ' ...
                        'copied to Copy to Box. Grey dashed = skipped.'];
                end
                %
                hasBar = ~isnan(pct);
                if hasBar
                    f = max(0.001, min(1, pct / 100));
                    R.bar.ColumnWidth = {sprintf('%.3fx', f), sprintf('%.3fx', max(0.001, 1 - f))};
                end
                R.g.RowHeight = {18, 15 * lines + 1, 4 * hasBar};
                R.bar.Visible = FCXD_SVv1.ifelse(hasBar, 'on', 'off');
                rh{k + 1} = 8 + 18 + 15 * lines + 1 + 4 * hasBar + 2;
            end
            jl.RowHeight = rh;
        end
        %

        % SV, November 16, 2026: I added
        % ======================================================= Session tools (v1.6.6, Sam's pick A)
        % (v1.6.6, Sam: the ID "editable so that it can be changed if we discover an error in the naming", and "Re-ID tool: Yes, both" (re-ID + compress/upload again); pick A, Session tools in Video jobs. Spec: design\session_tools_pick_A (Sam 2026-11-16).md)
        function sessToolsMenu(app)
            try
                p = getpixelposition(app.U.sessTools, true);
                open(app.U.sessMenu, p(1), p(2) + p(4));
            catch e
                app.logMsg(['Session tools menu: ' e.message]);
            end
        end

        function busy = sessionJobBusy(app, id)
            % true while a video job of this session is still waiting, compressing or uploading
            busy = false;
            for k = 1:numel(app.Jobs)
                if ~strcmp(app.Jobs(k).prefix, id), continue; end
                try
                    st = jsondecode(FCXD_SVv1.readJson(app.Jobs(k).statusPath));
                    if ~any(strcmp(st.state, {'done', 'discarded'})) && ~startsWith(st.state, 'fail'), busy = true; return; end   % SV, November 19, 2026: I added 'discarded' (v1.6.9)
                catch
                end
            end
        end

        function reidSession(app)
            % Change a session's Experiment ID: folder, files, .mat, .mp4 title, og_large_vids and the Box copy,
            % with every change listed first (fcxd_reid_session)
            if app.Running, app.say('Wait until the session ends.', 'Change Experiment ID'); return; end
            d = uigetdir(app.P.dataDir, 'Pick the session folder whose Experiment ID is wrong');
            figure(app.Fig);
            if isequal(d, 0), return; end
            PL0 = fcxd_reid_session('plan', d, '', struct());
            if isempty(PL0.oldId)
                app.say(strjoin(PL0.blockers, newline), 'Change Experiment ID'); return;
            end
            if app.sessionJobBusy(PL0.oldId)
                app.say(sprintf(['%s still has a video job waiting or running (Video jobs). Let it finish (or press ' ...
                    'Resume jobs), then change the ID.'], PL0.oldId), 'Change Experiment ID');
                return;
            end
            a = inputdlg(sprintf('New Experiment ID for %s:', PL0.oldId), 'Change Experiment ID', [1 70], {PL0.oldId});
            figure(app.Fig);
            if isempty(a), return; end
            box = '';
            if app.P.autoCopy && ~isempty(app.P.boxDir), box = app.P.boxDir; end
            PL = fcxd_reid_session('plan', d, a{1}, struct('boxDir', box, 'ffmpeg', app.Tools.ffmpeg));
            if ~PL.ok
                app.say(['Not changed: ' strjoin(PL.blockers, ' ')], 'Change Experiment ID'); return;
            end
            opts = {'Rename', 'Cancel'};
            raw = dir(fullfile(fileparts(d), 'og_large_vids', [PL.oldId '_camera_*.avi']));
            raw = [raw; dir(fullfile(d, [PL.oldId '_camera_*.avi']))];
            % SV, November 19, 2026: I added  (v1.6.9: and the experiment's og_raw_vids)
            raw = [raw; dir(fullfile(fileparts(fileparts(d)), FCXD_SVv1.RawDir, [PL.oldId '_camera_*.avi']))];
            %
            % SV, November 21, 2026: I added  (v1.7.3: and og_large_vids\<experiment>_og_large_vids\<Day>)
            [dayDir, ~] = fileparts(d); [~, dn, de] = fileparts(dayDir);
            raw = [raw; dir(fullfile(FCXD_SVv1.largeVidDir(fileparts(dayDir), [dn de]), [PL.oldId '_camera_*.avi']))];
            %
            if PL.burnedId && ~isempty(raw), opts = {'Rename', 'Rename + make the video again', 'Cancel'}; end
            sel = uiconfirm(app.Fig, PL.preview, 'Change Experiment ID', 'Options', opts, ...
                'DefaultOption', numel(opts), 'CancelOption', numel(opts), 'Icon', 'warning');
            if strcmp(sel, 'Cancel'), return; end
            dlg = uiprogressdlg(app.Fig, 'Title', 'Change Experiment ID', 'Indeterminate', 'on', ...
                'Message', sprintf('%s -> %s ...', PL.oldId, PL.newId));
            R = fcxd_reid_session('apply', PL);
            close(dlg);
            if R.ok
                app.logMsg(sprintf('Experiment ID changed: %s -> %s (%d steps; log %s).', PL.oldId, PL.newId, numel(R.done), R.log));
                if strcmp(sel, 'Rename + make the video again')
                    app.requeueSession(PL.newDir, 'compress');
                else
                    app.say(sprintf('%s is now %s.\n\nEvery change is listed in:\n%s', PL.oldId, PL.newId, R.log), ...
                        'Change Experiment ID');
                end
            else
                app.logMsg(['Experiment ID change NOT finished: ' R.error]);
                app.say(sprintf(['The ID change stopped part way: %s\n\nWhat was already changed is listed in:\n%s\n\n' ...
                    'Nothing was deleted. Fix the cause (e.g. a file open in another program), then run it again on the ' ...
                    'folder as it is now.'], R.error, R.log), 'Change Experiment ID');
            end
        end

        % SV, November 25, 2026: I changed
        % function requeueSession(app, d, how)
        % to this:  (v1.7.4: ok = the video job was queued; why = what was said instead. The Re-track panel's "Upload
        % again" used to mark a session 'queued' even when this only showed a message, e.g. "ffprobe failed")
        function [ok, why] = requeueSession(app, d, how)
        %
            % Compress + upload a session again: "Upload again" keeps the .mp4; "Compress again" makes it from the
            % raw .avi (the old .mp4 goes to <session>\outdated\). Uses the Video jobs settings and Copy to Box now.
            if nargin < 2, d = ''; end
            if nargin < 3, how = ''; end
            ok = false; why = ''; %#ok<NASGU> SV, November 25, 2026: I added (v1.7.4; every return below sets why)
            ttl = 'Compress + upload again';
            % SV, November 25, 2026: I changed
            % if app.Running, app.say('Wait until the session ends.', ttl); return; end
            % if isempty(app.Tools.ffmpeg), app.say('ffmpeg was not found, so videos cannot be compressed.', ttl); return; end
            % to this:  (v1.7.4: why = the message)
            if app.Running, why = 'Wait until the session ends.'; app.say(why, ttl); return; end
            if isempty(app.Tools.ffmpeg), why = 'ffmpeg was not found, so videos cannot be compressed.'; app.say(why, ttl); return; end
            %
            if isempty(d)
                d = uigetdir(app.P.dataDir, 'Pick the session folder to compress + upload again');
                figure(app.Fig);
                if isequal(d, 0), why = 'cancelled'; return; end   % SV, November 25, 2026: I added why = 'cancelled' (v1.7.4)
            end
            [R, I, why] = FCXD_SVv1.sessionFiles(d);
            if ~isempty(why), app.say(why, ttl); return; end
            id = R.id;
            if app.sessionJobBusy(id)
                % SV, November 25, 2026: I changed
                % app.say(sprintf('%s already has a video job waiting or running (Video jobs).', id), ttl); return;
                % to this:  (v1.7.4: why = the message)
                why = sprintf('%s already has a video job waiting or running (Video jobs).', id); app.say(why, ttl); return;
                %
            end
            [~, an] = fileparts(R.aviPath);
            mp4 = fullfile(d, [an '_preprocessed.mp4']);
            hasRaw = isfile(R.aviPath); hasMp4 = isfile(mp4);
            box = 'not uploaded (Copy to Box is off)';
            if app.P.autoCopy && ~isempty(app.P.boxDir) && ~I.isTest
                box = ['uploaded to ' fullfile(app.P.boxDir, I.condition, I.sessionName)];
            end
            if isempty(how)
                if hasMp4 && hasRaw
                    opts = {'Upload again', 'Compress again', 'Cancel'};
                elseif hasMp4
                    opts = {'Upload again', 'Cancel'};
                elseif hasRaw
                    opts = {'Compress again', 'Cancel'};
                else
                    % SV, November 21, 2026: I changed
                    % app.say(sprintf('%s has neither a compressed .mp4 nor the raw .avi (looked in the folder, og_raw_vids and og_large_vids).', id), ttl);   % SV, November 19, 2026: I changed "and og_large_vids" (v1.6.9)
                    % to this:  (v1.7.3: the new og_large_vids folder next to the experiments is looked in too)
                    % SV, November 25, 2026: I changed
                    % app.say(sprintf('%s has neither a compressed .mp4 nor the raw .avi (looked in the folder, og_large_vids, og_raw_vids and the day''s og_large_vids).', id), ttl);
                    % to this:  (v1.7.4: why = the message)
                    why = sprintf('%s has neither a compressed .mp4 nor the raw .avi (looked in the folder, og_large_vids, og_raw_vids and the day''s og_large_vids).', id);
                    app.say(why, ttl);
                    %
                    %
                    return;
                end
                msg = sprintf(['%s\n\nUpload again: the .mp4 and the session files are %s.\n' ...
                    'Compress again: the .mp4 is made again from the raw .avi (the old one goes to outdated\\), then %s.'], ...
                    id, box, box);
                sel = uiconfirm(app.Fig, msg, ttl, 'Options', opts, 'DefaultOption', numel(opts), 'CancelOption', numel(opts));
                if strcmp(sel, 'Cancel'), why = 'cancelled'; return; end   % SV, November 25, 2026: I added why = 'cancelled' (v1.7.4)
                how = FCXD_SVv1.ifelse(strcmp(sel, 'Compress again'), 'compress', 'upload');
            end
            if strcmp(how, 'compress')
                % SV, November 25, 2026: I changed
                % if ~hasRaw, app.say(sprintf('The raw .avi of %s was not found, so the video cannot be made again.', id), ttl); return; end
                % to this:  (v1.7.4: why = the message)
                if ~hasRaw, why = sprintf('The raw .avi of %s was not found, so the video cannot be made again.', id); app.say(why, ttl); return; end
                %
                if hasMp4
                    od = fullfile(d, 'outdated');
                    if ~isfolder(od), mkdir(od); end
                    dest = fullfile(od, [an '_preprocessed.mp4']);
                    if isfile(dest), dest = fullfile(od, sprintf('%s_preprocessed_%s.mp4', an, datestr(now, 'yyyymmdd_HHMMSS'))); end
                    [okm, mm] = movefile(mp4, dest);
                    % SV, November 25, 2026: I changed
                    % if ~okm, app.say(['The old .mp4 could not be moved to outdated\: ' mm], ttl); return; end
                    % to this:  (v1.7.4: why = the message)
                    if ~okm, why = ['The old .mp4 could not be moved to outdated\: ' mm]; app.say(why, ttl); return; end
                    %
                    app.logMsg(['Old video moved to ' dest]);
                end
            end
            root = fileparts(fileparts(d));
            % SV, November 19, 2026: I changed
            % inArchive = contains(R.aviPath, [filesep 'og_large_vids' filesep]);
            % to this:  (v1.6.9: the experiment's og_raw_vids too)
            inArchive = contains(R.aviPath, [filesep FCXD_SVv1.OldRawDir filesep]) || ...
                contains(R.aviPath, [filesep FCXD_SVv1.RawDir filesep]);
            %
            try
                app.queueVideoJob(R, root, I, id, inArchive);
                app.logMsg(sprintf('%s: video job queued again (%s).', id, FCXD_SVv1.ifelse(strcmp(how, 'compress'), ...
                    'compress + upload', 'upload')));
                ok = true;   % SV, November 25, 2026: I added (v1.7.4)
            catch e
                % SV, November 25, 2026: I changed
                % app.say(['Could not queue the video job: ' e.message], ttl);
                % to this:  (v1.7.4: why = the message)
                why = ['Could not queue the video job: ' e.message];
                app.say(why, ttl);
                %
            end
        end
        %

        function abort(app)
            if app.Running
                app.AbortFlag = true;
                % SV, November 12, 2026: I changed
                % app.U.stPhase.Text = 'Stopping...';
                % to this:
                app.setRunStatus('Stopping', 'turning everything off safely...', false);
                %
            end
        end

        function onStatus(app, S)
            try
                app.LiveBar.update(S);
            catch e
                if ~app.LiveBarErr, app.logMsg(['Live bar: ' e.message]); app.LiveBarErr = true; end
            end
            % SV, November 13, 2026: I added  (v1.6.4: the finishing box's step 3)
            if isfield(S, 'phase') && strcmp(S.phase, 'Saving'), app.finishStep(3, 'Saving the session file (.mat)'); end
            % SV, November 13, 2026: I added  (v1.6.5: the start box goes when the session clock runs)
            if strcmp(app.Fin.mode, 'start') && isfield(S, 'phase') && ...
                    ~any(strcmp(S.phase, {'Starting', 'Connecting reward Arduino', 'Starting the camera'}))
                app.finishHide(); app.Fin.mode = '';
            end
            %
            % SV, November 13, 2026: I added  (v1.6.5: the Rig panel's camera write rate while recording)
            if isfield(S, 'frames') && S.frames > 0, app.camRateTick(S.frames - S.backlog); end
            %
            %
            % SV, November 12, 2026: I changed
            % app.U.stPhase.Text = S.phase;
            % app.U.stTime.Text = sprintf('Elapsed %s  /  about %s total', mmss(S.elapsed), mmss(S.estTotal));
            % if app.P.run_PG
            %     txt = sprintf('Video: %d frames', S.frames);
            %     if S.backlog > 100
            %         txt = sprintf('%s, %d NOT YET WRITTEN', txt, S.backlog);
            %         app.U.stVideo.FontColor = [0.85 0 0];
            %     else
            %         app.U.stVideo.FontColor = [0 0.5 0];
            %     end
            %     if ~isempty(S.camError)
            %         txt = [txt '  CAMERA: ' S.camError];
            %         app.U.stVideo.FontColor = [0.85 0 0];
            %     end
            %     app.U.stVideo.Text = txt;
            %     % SV, November 12, 2026: I added
            %     app.writeRecording(S.backlog);   % lets a video job pause if the camera falls behind
            %     %
            % else
            %     app.U.stVideo.Text = 'Video: off';
            % end
            % if app.P.doReward
            %     % SV, November 11, 2026: I changed
            %     % app.U.stReward.Text = sprintf('Rewards: %d    Beam breaks: %d', S.rewards, S.beamBreaks);
            %     % to this:
            %     sch = FcxdRewardLogger.scheduleLabel(app.P.rewardSchedule);
            %     if strcmp(app.H.logger.Schedule, app.P.rewardSchedule), sch = [sch ', confirmed']; end
            %     app.U.stReward.Text = sprintf('Rewards: %d    Beam breaks: %d    (%s)', S.rewards, S.beamBreaks, sch);
            %     %
            %     app.U.stLast.Text = app.H.logger.LastLine;
            % end
            % to this:
            % (v1.5.10, Sam's pick C: "Recording  0:12 of ~0:36 . 612 frames . 4 rewards"; camera
            % warnings stay in that line in red; the reward schedule is logged once)
            parts = {sprintf('%s of ~%s', mmss(S.elapsed), mmss(S.estTotal))};
            warn = false;
            if app.P.run_PG
                parts{end+1} = sprintf('%d frames', S.frames);
                if S.backlog > 100
                    parts{end} = sprintf('%s, %d NOT YET WRITTEN', parts{end}, S.backlog); warn = true;
                end
                % SV, November 13, 2026: I added  (v1.6.1: Pop out closes itself if the camera falls behind)
                app.popOutGuard(S.backlog);
                %
                if ~isempty(S.camError)
                    parts{end+1} = ['CAMERA: ' S.camError]; warn = true;
                end
                app.writeRecording(S.backlog);   % lets a video job pause if the camera falls behind
            end
            if app.P.doReward
                parts{end+1} = sprintf('%d rewards', S.rewards);
                if ~app.SchedLogged && (strcmp(app.H.logger.Schedule, app.P.rewardSchedule) || S.elapsed > 5)
                    sch = FcxdRewardLogger.scheduleLabel(app.P.rewardSchedule);
                    if strcmp(app.H.logger.Schedule, app.P.rewardSchedule)
                        app.logMsg(['Reward schedule: ' sch ', confirmed by the reward Arduino.']);
                    else
                        app.logMsg(['Reward schedule: ' sch ', NOT confirmed by the reward Arduino.']);
                    end
                    app.SchedLogged = true;
                end
            end
            app.LastStat = struct('elapsed', S.elapsed, 'rewards', S.rewards);
            % SV, November 13, 2026: I added
            % (v1.6.0) live tiles twice a second; tone windows (s since the camera start) for freezing per tone
            if app.LiveRec
                % SV, November 13, 2026: I changed
                % try
                %     c0 = datenum(app.H.cam.StartTime);
                %     on = S.ts.csp_on; off = S.ts.csp_off;
                %     tw = zeros(size(on, 1), 2);
                %     for q = 1:size(on, 1)
                %         tw(q, 1) = (datenum(on(q, :)) - c0) * 86400;
                %         if q <= size(off, 1), tw(q, 2) = (datenum(off(q, :)) - c0) * 86400; else, tw(q, 2) = Inf; end
                %     end
                %     app.LiveTones = tw;
                % catch
                % end
                % to this:
                % (v1.6.2: every CS window, CS+ and CS-, in time order (entries during tone, freezing per
                % tone), and the shock windows (shocks avoided))
                try
                    c0 = datenum(app.H.cam.StartTime);
                    tw = [FCXD_SVv1.windowsSec(S.ts, 'csp_on', 'csp_off', c0); FCXD_SVv1.windowsSec(S.ts, 'csm_on', 'csm_off', c0)];
                    app.LiveTones = sortrows(tw, 1);
                    % SV, November 19, 2026: I changed
                    % app.LiveShocks = FCXD_SVv1.windowsSec(S.ts, 'us_on', 'us_off', c0);
                    % to this:  (v1.6.9, Retrieval without real shocks: the last 2 s of each CS+ tone, for the count only)
                    if app.LiveShockPretend
                        % SV, November 26, 2026: I changed
                        % app.LiveShocks = FcxdLiveTracker.pretendWindows( ...
                        %     FCXD_SVv1.windowsSec(S.ts, 'csp_on', 'csp_off', c0), app.P.us_dur);
                        % to this:  (v1.7.4: counted from the tone's start, as the shock is in training)
                        app.LiveShocks = FcxdLiveTracker.pretendWindows( ...
                            FCXD_SVv1.windowsSec(S.ts, 'csp_on', 'csp_off', c0), app.P.us_dur, app.P.cs_dur);
                        %
                    else
                        app.LiveShocks = FCXD_SVv1.windowsSec(S.ts, 'us_on', 'us_off', c0);
                    end
                    %
                    app.LiveT0 = (datenum(S.startClock) - c0) * 86400;   % SV, November 18, 2026: I added (v1.6.8, the lanes)
                catch
                end
                %
                app.updateTiles(false);
            end
            %
            tag = 'Recording'; if app.AbortFlag, tag = 'Stopping'; end
            app.setRunStatus(tag, strjoin(parts, [' ' char(183) ' ']), warn);
            %
            if S.force, drawnow; else, drawnow limitrate; end

            function s = mmss(t)
                s = sprintf('%d:%02d', floor(t/60), floor(mod(t, 60)));
            end
        end

        % SV, November 11, 2026: I changed
        % function m = estimateMinutes(app)
        %     xd = app.P.expdesign;
        %     d = app.P.t_baseline + app.P.postHoldTime + max(size(xd, 2) - 1, 0) * ...
        %         mean([app.P.min_trial_int, app.P.max_trial_int]);
        %     for k = 1:size(xd, 2)
        %         c = xd(:, k);
        %         if c(1) == 2 && c(3) == 0 && c(4) == 0, d = d + app.P.reward_dur; else, d = d + app.P.cs_dur; end
        %     end
        %     m = d / 60;
        % end
        % to this:
        function m = estimateMinutes(app, which)
            % which = 'max': every ITI at its maximum, the longest the session can
            % run (disk check). Otherwise the ITIs' average, as before.
            if nargin < 2, which = 'mean'; end
            xd = app.P.expdesign;
            if strcmp(which, 'max')
                iti = app.P.max_trial_int;
            else
                iti = mean([app.P.min_trial_int, app.P.max_trial_int]);
            end
            d = app.P.t_baseline + app.P.postHoldTime + max(size(xd, 2) - 1, 0) * iti;
            for k = 1:size(xd, 2)
                c = xd(:, k);
                if c(1) == 2 && c(3) == 0 && c(4) == 0, d = d + app.P.reward_dur; else, d = d + app.P.cs_dur; end
            end
            m = d / 60;
        end
        %

        function setEditing(app, on)
            st = 'off'; if on, st = 'on'; end
            % SV, November 12, 2026: I changed
            % keep = {'abort', 'log', 'jobTable', 'openData', 'help', 'cajal', 'retryJob', 'ax', ...
            %         'stPhase', 'stTime', 'stVideo', 'stReward', 'stLast', 'version', 'diskLabel', 'estLabel', ...
            %         'rigMsg', 'evTable', 'camPreview', 'midTabs', 'liveTab', 'liveAx', 'camAx', 'camImg', ...
            %         'presetGrid'};
            % to this:
            % (v1.5.10: the Run panel's status line is stTag + stSummary)
            keep = {'abort', 'log', 'jobTable', 'openData', 'help', 'cajal', 'retryJob', 'ax', ...
                    'stTag', 'stSummary', 'version', 'diskLabel', 'estLabel', ...
                    'rigMsg', 'evTable', 'camPreview', 'midTabs', 'liveTab', 'liveAx', 'camAx', 'camImg', ...
                    'presetGrid', 'sessionPanel', 'rigPanel', 'stimTabs', 'leftCol', 'rightCol', ...
                    'wholeTrack', 'liveGrid', 'tileGrid', 'setupGrid'};   % v1.6.0: Whole track stays on
            % SV, November 13, 2026: I added
            % (v1.6.1, Sam: "when a test is running, why can't the popout button still work?". Pop out =
            % the toolbox's own preview window; it closes itself if the camera falls behind, popOutGuard)
            keep{end + 1} = 'camPop';
            % (v1.6.1, Sam recording: "the live image should NOT be faded, it should be full". The crisp
            % camera view was greyed with the rest, and a greyed picture is drawn at ~35%, so the axes view
            % under it showed through: its stale still (often the empty-box photo) and the filled ROI shapes)
            keep{end + 1} = 'camLive';
            keep{end + 1} = 'camLive2';   % SV, November 13, 2026: I added (v1.6.4: the second sharp view, never faded)
            keep{end + 1} = 'camRate';    % SV, November 13, 2026: I added (v1.6.5: the write rate shows while recording)
            keep{end + 1} = 'trkSetupBtn';   % SV, November 13, 2026: I added (v1.6.5: paint the mask while recording)
            %
            % SV, November 13, 2026: I added
            % (v1.6.2, Sam: "the CPU bar and compress now and upload now and pause should be active during a
            % session and not faded". The jobs protect the recording: compressing and uploading both wait
            % while the camera is > 100 frames behind, see fcxd_job.ps1)
            keep = [keep, {'cpuMeter', 'cpuFill', 'cpuTrack', 'cpuText', 'cpuHint', 'compressNowBtn', ...
                'uploadNowBtn', 'pauseBtn'}];
            keep{end + 1} = 'resumeBtn';   % SV, November 13, 2026: I added (v1.6.4: Resume jobs next to Pause jobs)
            keep = [keep, {'divL', 'divR', 'divS', 'divRun', 'divListen', 'dividers'}];   % v1.6.3: drag bars work while recording
            %
            %
            keep{end + 1} = 'labLogo';   % SV, November 19, 2026: I added (v1.6.8: the lab logo is never faded)
            fn = fieldnames(app.U);
            for k = 1:numel(fn)
                if any(strcmp(fn{k}, keep)), continue; end
                hs = app.U.(fn{k});
                for j = 1:numel(hs)
                    if isprop(hs(j), 'Enable'), hs(j).Enable = st; end
                end
            end
            if on, app.U.abort.Enable = 'off'; else, app.U.abort.Enable = 'on'; end
            % SV, November 12, 2026: I added
            % (v1.5.10: everything was switched back on; the raw .avi and upload boxes stay greyed
            % without a Box folder)
            if on, app.showBoxCopy(); end
            %
        end

        % ------------------------------------------------------ video jobs
        function scanOldJobs(app)
            % show jobs from the last 3 days in the current data folder
            % SV, November 13, 2026: I changed
            % d = fullfile(app.P.dataDir, '_preprocess_work', 'jobs');
            % to this:
            % (v1.6.1: one jobs folder per PC, whichever Record-to folder the videos came from)
            d = fullfile(app.CtlDir, 'work', 'jobs');
            %
            % SV, November 13, 2026: I added
            % (v1.6.1: jobs of v1.6.0 or older that aren't finished yet stay in the list, so Compress now /
            % Upload now / Retry still reach them; they are in the data folder's old _preprocess_work\jobs)
            d0 = fullfile(app.P.dataDir, '_preprocess_work', 'jobs');
            if isfolder(d0)
                s0 = dir(fullfile(d0, '*_status.json'));
                s0 = s0([s0.datenum] > now - 3);
                for k = 1:numel(s0)
                    sp = fullfile(d0, s0(k).name); jf = strrep(sp, '_status.json', '_job.json');
                    try
                        S0 = jsondecode(FCXD_SVv1.readJson(sp));
                        if any(strcmp(S0.state, {'done', 'discarded'})) || ~isfile(jf), continue; end   % SV, November 19, 2026: I added 'discarded' (v1.6.9)
                        J = jsondecode(FCXD_SVv1.readJson(jf));
                        app.Jobs(end+1) = struct('statusPath', sp, 'progressPath', ...
                            fullfile(app.P.dataDir, '_preprocess_work', [J.prefix '_progress.txt']), ...
                            'nFrames', J.expectedFrames, 'prefix', J.prefix, 'outPath', J.outPath, 'jobFile', jf);
                    catch
                    end
                end
            end
            %
            if ~isfolder(d), return; end
            st = dir(fullfile(d, '*_status.json'));
            st = st([st.datenum] > now - 3);
            for k = 1:numel(st)
                sp = fullfile(d, st(k).name);
                jf = strrep(sp, '_status.json', '_job.json');
                if ~isfile(jf), continue; end
                try
                    J = jsondecode(FCXD_SVv1.readJson(jf));
                    % SV, November 13, 2026: I changed
                    % prog = fullfile(app.P.dataDir, '_preprocess_work', [J.prefix '_progress.txt']);
                    % to this:
                    if isfield(J, 'progressPath'), prog = J.progressPath;
                    else, prog = fullfile(app.P.dataDir, '_preprocess_work', [J.prefix '_progress.txt']); end
                    %
                    app.Jobs(end+1) = struct('statusPath', sp, 'progressPath', prog, ...
                        'nFrames', J.expectedFrames, 'prefix', J.prefix, 'outPath', J.outPath, 'jobFile', jf);
                catch
                end
            end
            app.updateJobs();
        end

        function updateJobs(app)
            % SV, November 25, 2026: I added
            % (v1.7.4) this 2-s timer also checks the Re-track panel's own timer is still ticking (FcxdRetrack.watchdog:
            % on 2026-11-24 it went quiet and every re-track stayed "starting")
            try if ~isempty(app.Retrack) && isvalid(app.Retrack), app.Retrack.watchdog(); end, catch, end
            %
            try
                n = numel(app.Jobs);
                rows = cell(n, 4);
                J = struct('prefix', {}, 'state', {}, 'pct', {}, 'msg', {});   % SV, November 16, 2026: I added (v1.6.6, Video jobs panel pick A1 + R1a)
                for k = 1:n
                    j = app.Jobs(k);
                    state = '?'; msg = ''; pct = '';
                    try
                        s = jsondecode(FCXD_SVv1.readJson(j.statusPath));
                        state = s.state; msg = s.message;
                    catch
                    end
                    % SV, November 12, 2026: I changed
                    % if strcmp(state, 'encoding')
                    % to this:
                    % (v1.5.7: "compressing" / "uploading"; old jobs may still say "encoding")
                    if any(strcmp(state, {'encoding', 'compressing', 'paused'}))
                    %
                        f = FCXD_SVv1.progressFrame(j.progressPath);
                        if j.nFrames > 0, pct = sprintf('%.0f', 100 * f / j.nFrames); end
                    % SV, November 12, 2026: I added  (Sam's pick C1: % keeps counting while uploading)
                    elseif strcmp(state, 'uploading') && isfield(s, 'totalBytes') && s.totalBytes > 0
                        pct = sprintf('%.0f', 100 * s.copiedBytes / s.totalBytes);
                    %
                    elseif strcmp(state, 'done')
                        pct = '100';
                        % SV, November 12, 2026: I added
                        % (Sam's pick B: what was done, e.g. "<check> mp4 <check> 1822/1822 <check> raw - Box")
                        % SV, December 8, 2026: I changed
                        % if isfield(s, 'archived'), msg = FCXD_SVv1.doneChecklist(s); end
                        % to this (v1.7.8: + whether the info bar was added, from the job's own file):
                        if isfield(s, 'archived'), msg = FCXD_SVv1.doneChecklist(s, false, app.jobBar(j)); end
                        %
                        %
                    % SV, November 12, 2026: I added
                    % (v1.5.10, Sam's pick A: compressed, raw moved, Box still to come)
                    elseif strcmp(state, 'waiting to upload') && isfield(s, 'archived')
                        % SV, December 8, 2026: I changed
                        % msg = FCXD_SVv1.doneChecklist(s, true);
                        % to this (v1.7.8: + the info bar):
                        msg = FCXD_SVv1.doneChecklist(s, true, app.jobBar(j));
                        %
                    %
                    % SV, November 16, 2026: I added
                    % (v1.6.6, Sam: "more descriptive fail messages so i know exactly whats wrong": the table's
                    % Message column is narrow, so a failed job's whole message, and the raw error, go into the log once)
                    elseif strcmp(state, 'failed') && ~any(strcmp(app.FailLogged, j.statusPath))
                        app.FailLogged{end + 1} = j.statusPath;
                        app.logMsg(sprintf('Video job %s FAILED. %s', j.prefix, msg));
                        if isfield(s, 'detail') && ~isempty(s.detail) && ~strcmp(s.detail, msg)
                            app.logMsg(['  (the error itself: ' s.detail ')']);
                        end
                    %
                    end
                    rows(k, :) = {j.prefix, state, pct, msg};
                    J(k) = struct('prefix', j.prefix, 'state', state, 'pct', pct, 'msg', msg);   % SV, November 16, 2026: I added (v1.6.6, Video jobs panel pick A1 + R1a)
                end
                % SV, December 8, 2026: I changed
                % if isvalid(app.U.jobTable)
                %     app.U.jobTable.Data = rows(end:-1:1, :);   % newest first
                % end
                % app.renderJobList(J(end:-1:1));   % SV, November 16, 2026: I added (v1.6.6, Video jobs panel pick A1 + R1a)
                % to this (v1.7.8, idle CPU: this 2-s timer redrew the whole list every time, ~70-115 ms of drawing per tick
                % with nothing changing. The job files are still read every tick, and the list is drawn only when what it
                % would show changed, or the list's rows were rebuilt. The CPU meter below still reads every tick, Sam: "i
                % like that it constantly reads the CPU"):
                sig = {rows, J};
                rowsOk = isfield(app.U, 'jobRows') && all(arrayfun(@(r) isscalar(r.g) && isvalid(r.g), app.U.jobRows));
                if (~isequal(sig, app.JobsShown) || ~rowsOk || numel(app.U.jobRows) < numel(J)) && ~app.JobRendering
                    if isvalid(app.U.jobTable)
                        app.U.jobTable.Data = rows(end:-1:1, :);   % newest first
                    end
                    app.renderJobList(J(end:-1:1));
                    app.JobsShown = sig;
                end
                %
                % SV, November 11, 2026: I added
                if isfield(app.U, 'plotStatus') && isvalid(app.U.plotStatus)
                    app.U.plotStatus.Text = app.plotStatusText();   % the Rig column is hidden on Plot
                end
                %
                app.showReviewBtn();   % SV, December 8, 2026: I added (v1.7.8: follows Watch / re-track in the Run tab too)
            catch
            end
            % SV, November 12, 2026: I added
            try app.updateCpu(); catch, end
            %
        end

        % SV, November 12, 2026: I added
        % ---------------------------------- video jobs: pause, CPU meter, video options
        function writePauseFlag(app)
            try
                fid = fopen(fullfile(app.CtlDir, 'pause.flag'), 'w');
                if fid > 0, fprintf(fid, 'paused %s', datestr(now)); fclose(fid); end
            catch
            end
        end

        function tf = isPaused(app)
            tf = isfile(fullfile(app.CtlDir, 'pause.flag'));
        end

        function warnOldCode(app, stuck)
            % pop-up W1 (Sam, 2026-11-12): old code that could not be removed, with its
            % path; non-blocking, so the app keeps starting up behind it
            % SV, November 20, 2026: I added
            % (v1.7.2: it runs at start-up, while the app window is still hidden; R2020b refuses a dialog there, so it
            % waits until the window is shown)
            if app.figHidden()
                app.AfterBoot{end + 1} = @() app.warnOldCode(stuck);
                return;
            end
            %
            folders = strjoin({stuck.folder}, newline);
            app.logMsg(['Old FCXD_SVv1 code still here: ' strjoin({stuck.folder}, ' | ')]);
            uiconfirm(app.Fig, FCXD_SVv1.oldCodeMessage(stuck), 'Old FCXD_SVv1 code', ...
                'Options', {'Open folder', 'Copy path', 'OK'}, 'DefaultOption', 3, 'CancelOption', 3, ...
                'Icon', 'warning', 'CloseFcn', @(~, e) onPick(e.SelectedOption));
            function onPick(opt)
                switch opt
                    case 'Open folder', try winopen(fileparts(stuck(1).folder)); catch, end
                    case 'Copy path',   try clipboard('copy', folders); catch, end
                end
            end
        end

        function togglePause(app)
            if app.isPaused()
                try delete(fullfile(app.CtlDir, 'pause.flag')); catch, end
                app.logMsg('Video compression resumed.');
            else
                app.writePauseFlag();
                % SV, November 13, 2026: I changed
                % app.logMsg('Video compression paused. Press Resume to continue.');
                % to this:
                app.logMsg('Video jobs paused. Press Resume jobs to continue.');
                %
            end
            app.showPauseState();
            try app.updateCpu(); catch, end
        end

        % SV, November 13, 2026: I added
        function setPause(app, on)
            % (v1.6.4) Pause jobs / Resume jobs: two buttons instead of one that toggles. Resume jobs also
            % starts every video waiting to compress or upload (Sam: "that way we can get rid of the
            % compress now and upload now buttons")
            if on ~= app.isPaused(), app.togglePause(); end
            if ~on
                n = app.releaseJobs('compress', true) + app.releaseJobs('upload', true);
                if n > 0, app.logMsg(sprintf('Resume jobs: %d waiting video job(s) started.', n)); end
            end
            app.showPauseState();
        end
        %

        function showPauseState(app)
            if ~isfield(app.U, 'pauseBtn') || ~isvalid(app.U.pauseBtn), return; end
            % SV, November 13, 2026: I changed
            % if app.isPaused(), app.U.pauseBtn.Text = 'Resume'; else, app.U.pauseBtn.Text = 'Pause'; end
            % to this:
            % (v1.6.4: fixed texts; the button that doesn't apply is greyed)
            p = app.isPaused();
            app.U.pauseBtn.Enable = FCXD_SVv1.ifelse(p, 'off', 'on');
            if isfield(app.U, 'resumeBtn') && isvalid(app.U.resumeBtn)
                w = ~p && (app.countJobs('waiting to compress') + app.countJobs('waiting to upload')) > 0;
                app.U.resumeBtn.Enable = FCXD_SVv1.ifelse(p || w, 'on', 'off');
            end
            %
        end

        % SV, November 12, 2026: I added
        % (v1.5.10, Sam's pick A: "Compress now" / "Upload now" release the videos waiting for them)
        % SV, November 13, 2026: I changed
        % function n = releaseJobs(app, what)
        % to this:
        % (v1.6.4: quiet = no log line, for Resume jobs, which logs one line for both)
        function n = releaseJobs(app, what, quiet)
            if nargin < 3, quiet = false; end
            % SV, November 16, 2026: I added
            % (v1.6.6: a step on Hold keeps its videos: let go now, they would pause inside the queue and hold it)
            n = 0;
            if isfield(app.U, 'swCompress') && isvalid(app.U.swCompress) && isfile(fullfile(app.CtlDir, ['hold_' what '.flag']))
                if ~quiet, app.logMsg(sprintf('%s is on Hold: switch it to Run.', FCXD_SVv1.ifelse(strcmp(what, 'compress'), 'Compress', 'Upload to Box'))); end
                return;
            end
            %
        %
            % what = 'compress' or 'upload': writes <job>_<what>.go next to each waiting job's status
            n = 0;
            for k = 1:numel(app.Jobs)
                try
                    s = jsondecode(FCXD_SVv1.readJson(app.Jobs(k).statusPath));
                    waiting = strcmp(s.state, ['waiting to ' what]);
                    % SV, November 19, 2026: I added  (v1.6.9: a stopped run waits for Keep run / Discard this run, not for Run)
                    if strcmp(app.Jobs(k).statusPath, app.StopHold.statusPath), continue; end
                    %
                    if ~waiting && strcmp(what, 'compress') && any(strcmp(s.state, {'queued', 'Starting'}))
                        J = jsondecode(FCXD_SVv1.readJson(app.Jobs(k).jobFile));   % just started, not yet waiting
                        waiting = isfield(J, 'waitCompress') && isequal(J.waitCompress, true);
                    end
                    if waiting
                        fid = fopen(FCXD_SVv1.goFile(app.Jobs(k).statusPath, what), 'w');
                        if fid > 0, fprintf(fid, '%s', datestr(now)); fclose(fid); n = n + 1; end
                    end
                catch
                end
            end
            W = [upper(what(1)) what(2:end)];
            % SV, November 13, 2026: I changed
            % if n == 0
            % to this:
            if quiet
            elseif n == 0
            %
                app.logMsg(sprintf('%s now: no videos waiting to %s.', W, what));
            else
                app.logMsg(sprintf('%s now: %d video(s).', W, n));
            end
            app.updateJobs();
        end

        function n = countJobs(app, state)
            n = 0;
            for k = 1:numel(app.Jobs)
                try
                    s = jsondecode(FCXD_SVv1.readJson(app.Jobs(k).statusPath));
                    n = n + strcmp(s.state, state);
                catch
                end
            end
        end

        function setRunStatus(app, tag, summary, warn)
            % Run panel status line (pick C): colored tag + grey summary (red when warn)
            if ~isfield(app.U, 'stTag') || ~isvalid(app.U.stTag), return; end
            app.U.stTag.Text = ['  ' tag '  '];
            app.U.stTag.BackgroundColor = FCXD_SVv1.runTagColor(tag);
            app.U.stSummary.Text = summary;
            if warn, app.U.stSummary.FontColor = [0.85 0 0]; else, app.U.stSummary.FontColor = [0.45 0.45 0.45]; end
        end
        %

        function writeRecording(app, backlog)
            % at most once a second; fcxd_job.ps1 ignores it when older than 5 s
            if now - app.LastRecWrite < 1 / 86400, return; end
            app.LastRecWrite = now;
            try
                fid = fopen(fullfile(app.CtlDir, 'recording.json'), 'w');
                if fid > 0, fprintf(fid, '{"recording":true,"backlog":%d}', round(backlog)); fclose(fid); end
            catch
            end
        end

        % SV, November 13, 2026: I added
        % (v1.6.5, Sam: "the cameras write rate should print next to camera in rig")
        function mbps = camNeedMBps(app)
            % what the raw .avi needs: width x height x 1 byte (Grayscale AVI) x frames/s, in MB = 2^20 bytes
            % like the disk Test (1024 x 768 x 49.97 = 37.5 MB/s)
            fps = 49.97;
            try fps = double(app.H.cam.FrameRate); catch, end
            if fps > 49 && fps < 51, fps = 49.97; end          % the camera's real rate (it says 50)
            mbps = app.U.camImg.XData(2) * app.U.camImg.YData(2) * fps / 2^20;
        end

        function showCamRate(app)
            if ~isfield(app.U, 'camRate') || ~isvalid(app.U.camRate), return; end
            C = fcxd_palette();
            % SV, November 17, 2026: I changed
            % app.U.camRate.Text = sprintf('%.0f MB/s', app.camNeedMBps());
            % to this:  (v1.6.7, Sam: "why does the camera show 37 MB/s when its not even plugged in and has a red
            % indicator". The number is the speed the video will need, from the camera's format, so it shows only
            % once the camera is connected)
            ok = false;
            try ok = app.H.cam.isConnected(); catch, end
            if ok
                app.U.camRate.Text = sprintf('%.0f MB/s', app.camNeedMBps());
            else
                app.U.camRate.Text = char(8211);
            end
            %
            app.U.camRate.FontColor = C.muted / 255;
        end

        function camRateTick(app, written)
            % while recording: frames written over the last ~5 s -> MB/s; red if under the needed rate
            if ~isfield(app.U, 'camRate') || ~isvalid(app.U.camRate), return; end
            t = now * 86400;
            app.RateHist(end + 1, :) = [t, written];
            app.RateHist = app.RateHist(app.RateHist(:, 1) >= t - 6, :);
            H = app.RateHist;
            if size(H, 1) < 2 || H(end, 1) - H(1, 1) < 2, return; end
            px = app.U.camImg.XData(2) * app.U.camImg.YData(2);
            r = (H(end, 2) - H(1, 2)) * px / 2^20 / (H(end, 1) - H(1, 1));
            need = app.camNeedMBps();
            app.U.camRate.Text = sprintf('%.0f MB/s', r);
            app.U.camRate.FontColor = FCXD_SVv1.ifelse(r < 0.95 * need, [0.85 0 0], [0 0.5 0]);
        end
        %

        % SV, November 17, 2026: I added
        function liveViewLog(app, S)
            % (v1.6.7, lab-PC bug report "live view not smooth while recording") one line per recording in
            % <CtlDir>\live_view_log.csv (on the rig %LOCALAPPDATA%\FCXD_SVv1), so the live view's rate survives MATLAB
            % closing and can be read from the lab-PC session. S = FcxdCamera.liveStats
            f = fullfile(app.CtlDir, 'live_view_log.csv');
            try
                isNew = ~isfile(f);
                fid = fopen(f, 'a');
                if fid < 0, return; end
                c = onCleanup(@() fclose(fid));
                if isNew
                    fprintf(fid, ['date,experiment_id,app_version,pc,recording_s,pictures_per_s,slowest_10s_per_s,' ...
                        'pct_seconds_at_floor,floor_per_s,max_per_s,tracker_ms_per_frame,picture_ms,view_w,view_h\n']);
                end
                fprintf(fid, '%s,%s,%s,%s,%.0f,%.1f,%.1f,%.0f,%d,%d,%.2f,%.1f,%.0f,%.0f\n', ...
                    datestr(now, 'yyyy-mm-dd HH:MM:SS'), strrep(char(app.P.exp_ID), ',', ' '), strrep(app.VERSION, ',', ' '), ...
                    getenv('COMPUTERNAME'), S.sec, S.mean, S.min10, S.floorPct, app.H.cam.LivePicHz, app.H.cam.LivePicHzMax, ...
                    S.trkMs, S.picMs, S.view(1), S.view(2));
                clear c
            catch e
                app.logMsg(['Live view log: ' e.message]);
            end
        end
        %

        function v = cpuNow(app)
            % whole-PC CPU % (NaN if Windows' counter is not available)
            v = NaN;
            if isempty(app.CpuCounter)
                % SV, November 13, 2026: I changed
                % try
                %     NET.addAssembly('System');
                %     app.CpuCounter = System.Diagnostics.PerformanceCounter('Processor', '% Processor Time', '_Total');
                %     app.CpuCounter.NextValue();      % the first value is always 0
                % catch
                %     app.CpuCounter = false;
                % end
                % to this:
                % (v1.6.4, Sam: "the CPU bar should read the total CPU on the entire computer" and match Task
                % Manager. Task Manager's CPU % is the "% Processor Utility" counter (it counts turbo
                % speed); "% Processor Time" read lower (wd2la, same seconds: 16.1 vs 13.7, 11.0 vs 8.6).
                % Older Windows without it: "% Processor Time")
                % SV, November 16, 2026: I changed
                % try
                %     NET.addAssembly('System');
                %     try
                %         app.CpuCounter = System.Diagnostics.PerformanceCounter('Processor Information', '% Processor Utility', '_Total');
                %         app.CpuCounter.NextValue();
                %     catch
                %         app.CpuCounter = System.Diagnostics.PerformanceCounter('Processor', '% Processor Time', '_Total');
                %         app.CpuCounter.NextValue();      % the first value is always 0
                %     end
                % catch
                %     app.CpuCounter = false;
                % end
                % to this:
                % (v1.6.5, rig bug 2026-11-16, Sam: "can you see that the CPU bar is 100%? i think thats a bug". On the
                % lab PC (i5-12500) "% Processor Utility" read 130-136 with the PC idle, on every core, while "% Processor
                % Time" was 13-50% (32% in all): it followed the clock speed, not the load, and the bar sat at 100%. On
                % wd2la it reads right (8.9 = 6.3% time x 134% speed). The bar now works it out the way Task Manager's
                % Utility is meant to: busy time x clock speed ("% Processor Performance"), capped at 100; without the
                % speed counter, busy time alone. Same reading whether or not a video job runs)
                try
                    NET.addAssembly('System');
                    C = struct('t', [], 'p', []);
                    try
                        C.t = System.Diagnostics.PerformanceCounter('Processor Information', '% Processor Time', '_Total');
                    catch
                        C.t = System.Diagnostics.PerformanceCounter('Processor', '% Processor Time', '_Total');
                    end
                    C.t.NextValue();                     % the first value is always 0
                    try
                        C.p = System.Diagnostics.PerformanceCounter('Processor Information', '% Processor Performance', '_Total');
                        C.p.NextValue();
                    catch
                        C.p = [];
                    end
                    app.CpuCounter = C;
                catch
                    app.CpuCounter = false;
                end
                %
                return;
            end
            % SV, November 16, 2026: I changed
            % if ~islogical(app.CpuCounter)
            %     try v = min(100, double(app.CpuCounter.NextValue())); catch, end
            % end
            % to this:  (v1.6.5, see above)
            if ~islogical(app.CpuCounter)
                try
                    v = app.cpuFrom(double(app.CpuCounter.t.NextValue()), app.CpuCounter.p);
                catch
                end
            end
            %
        end

        % SV, November 16, 2026: I added
        % (v1.6.5) the CPU meter's number from busy time (%) and the clock-speed counter (% of the base speed)
        function v = cpuFrom(~, tBusy, pCounter)
            v = tBusy;
            if ~isempty(pCounter)
                try
                    sp = double(pCounter.NextValue());
                    if sp >= 20 && sp <= 300, v = tBusy * sp / 100; end      % else a broken speed reading: busy time
                catch
                end
            end
            v = max(0, min(100, v));
        end
        %

        function updateCpu(app)
            % CPU meter: the running video job's own numbers (cpu.json), else the whole PC
            if ~isfield(app.U, 'cpuText') || ~isvalid(app.U.cpuText), return; end
            app.showPauseState();
            green = [0.11 0.62 0.46]; amber = [0.73 0.46 0.09]; grey = [0.45 0.45 0.45];
            c = [];
            f = fullfile(app.CtlDir, 'cpu.json');
            d = dir(f);
            if ~isempty(d) && (now - d(1).datenum) * 86400 < 4
                try c = jsondecode(FCXD_SVv1.readJson(f)); catch, c = []; end
            end
            % SV, November 13, 2026: I added
            % (v1.6.4, Sam: "the CPU bar should read the total CPU on the entire computer. that is the metric
            % that is likely to warn us if the computer or app will crash". The bar and its % are now the
            % whole PC, always (it was the CPU of everything except the video job while one ran). The
            % job's own auto-pause still counts only the other programs, or compressing would pause itself)
            vAll = app.cpuNow();
            %
            if ~isempty(c) && isfield(c, 'state') && ~strcmp(c.state, 'idle')
                % SV, November 13, 2026: I changed
                % v = c.other;
                % to this:
                v = vAll;
                if (isempty(v) || ~isfinite(v)) && isfield(c, 'total'), v = c.total; end
                %
                if strcmp(c.state, 'paused')
                    col = amber;
                    if startsWith(c.reason, 'Paused by you'), txt = 'paused by you'; else, txt = 'auto-paused'; end
                else
                    col = green; txt = 'compressing';
                end
            else
                % SV, November 13, 2026: I changed
                % v = app.cpuNow();
                % to this:  (v1.6.4: read once above; NextValue averages since the last read)
                v = vAll;
                %
                % SV, November 13, 2026: I changed
                % if app.isPaused(), col = amber; txt = 'paused by you'; else, col = grey; txt = 'no video running'; end
                % to this:
                % (v1.6.1, Sam while recording: "it says no video running. but i am recording a video right
                % now". It meant no video job)
                if app.isPaused()
                    col = amber; txt = 'paused by you';
                elseif app.Running
                    col = grey; txt = 'recording';          % (the longer "recording, nothing compressing" didn't fit)
                else
                    col = grey; txt = 'nothing compressing';
                end
                %
            end
            if isempty(v) || ~isfinite(v) || v < 0
                pct = 0; app.U.cpuText.Text = txt;
            else
                pct = max(0, min(100, round(v)));
                app.U.cpuText.Text = sprintf('%d%% %s %s', pct, char(183), txt);
            end
            if isequal(col, grey), fill = green; else, fill = col; end
            if pct > 70, fill = amber; end
            app.U.cpuText.FontColor = col;
            app.U.cpuFill.BackgroundColor = fill;
            app.U.cpuMeter.ColumnWidth = {sprintf('%.1fx', max(pct, 0.1)), sprintf('%.1fx', max(100 - pct, 0.1))};
        end

        function setVideoLook(app, txt)
            if strcmp(txt, 'Camera only')
                app.setP('infoBarStyle', 'none');
            elseif strcmpi(app.P.infoBarStyle, 'none')
                app.setP('infoBarStyle', 'sleek');
            end
        end

        function toggleVideoOpts(app)
            % SV, November 17, 2026: I added
            % (v1.6.7, pick V1: the fold-out is a white framed box right under the Compress row, with Done)
            if isfield(app.U, 'videoV1')
                og = app.U.videoOpts; op = app.U.optsPanel; s1 = op.Parent; gl = s1.Parent;
                open = ~app.videoOptsOpen();
                h = 4 * 22 + 3 * og.RowSpacing + og.Padding(2) + og.Padding(4) + 4;
                s1.RowHeight = {24, 15, FCXD_SVv1.ifelse(open, h, 0)};
                r = gl.RowHeight; r{1} = 40 + FCXD_SVv1.ifelse(open, h + s1.RowSpacing + 4, 0); gl.RowHeight = r;
                op.Visible = FCXD_SVv1.ifelse(open, 'on', 'off');
                og.Visible = op.Visible;
                app.showVideoSettings();
                return;
            end
            %
            % SV, November 16, 2026: I added  (v1.6.6: the video options fold out under Video in the Session panel)
            if isfield(app.U, 'videoGrid') && isvalid(app.U.videoGrid)
                vg = app.U.videoGrid; r = vg.RowHeight; open = isequal(r{6}, 0);
                r{6} = FCXD_SVv1.ifelse(open, 74, 0); vg.RowHeight = r;
                app.U.videoOpts.Visible = FCXD_SVv1.ifelse(open, 'on', 'off');
                app.U.moreBtn.Text = [FCXD_SVv1.ifelse(open, char(9662), char(9656)) ' More'];
                app.fitVideoRows();
                return;
            end
            %
            rh = app.U.jobGrid.RowHeight;
            % SV, November 12, 2026: I changed
            % if isequal(rh{6}, 0)
            %     rh{6} = 74; app.U.videoOpts.Visible = 'on';
            %     app.U.moreBtn.Text = [char(9662) ' More video options'];
            % else
            %     rh{6} = 0; app.U.videoOpts.Visible = 'off';
            % to this:
            % (v1.5.10: the fold-out row is app.U.optsRow, after the new upload rows)
            r = app.U.optsRow;
            if isequal(rh{r}, 0)
                rh{r} = 74; app.U.videoOpts.Visible = 'on';
                app.U.moreBtn.Text = [char(9662) ' More video options'];
            else
                rh{r} = 0; app.U.videoOpts.Visible = 'off';
            %
                app.U.moreBtn.Text = [char(9656) ' More video options'];
            end
            app.U.jobGrid.RowHeight = rh;
        end

        function resetVideoOpts(app)
            D = FCXD_SVv1.defaultSettings();
            for f = {'resolution', 'codec', 'crf', 'preset', 'readRate'}
                app.setP(f{1}, D.(f{1}));
            end
            app.syncVideoOpts();
            app.logMsg(sprintf('Video options reset: %s, %s, CRF %d, %s, read limit %g.', ...
                D.resolution, D.codec, D.crf, D.preset, D.readRate));
        end

        function syncVideoOpts(app)
            % push app.P into the Video jobs controls
            if ~isfield(app.U, 'optSize') || ~isvalid(app.U.optSize), return; end
            app.U.compressNow.Value = logical(app.P.compressNow);
            if strcmpi(app.P.infoBarStyle, 'none')
                app.U.lookGroup.SelectedObject = app.U.lookCam;
            else
                app.U.lookGroup.SelectedObject = app.U.lookBar;
            end
            if ~any(strcmp(app.U.optSize.Items, app.P.resolution))
                app.U.optSize.Items{end+1} = app.P.resolution;
            end
            app.U.optSize.Value = app.P.resolution;
            if ~any(strcmp(app.U.optCodec.ItemsData, app.P.codec))
                app.U.optCodec.Items{end+1} = app.P.codec;
                app.U.optCodec.ItemsData{end+1} = app.P.codec;
            end
            app.U.optCodec.Value = app.P.codec;
            % SV, November 12, 2026: I changed
            % app.U.optCrf.Value = app.P.crf;
            % to this:
            app.U.optCrf.Value = FCXD_SVv1.videoNumText('crf', app.P.crf);
            %
            if ~any(strcmp(app.U.optPreset.Items, app.P.preset))
                app.U.optPreset.Items{end+1} = app.P.preset;
            end
            app.U.optPreset.Value = app.P.preset;
            % SV, November 12, 2026: I changed
            % app.U.optRead.Value = app.P.readRate;
            % to this:
            app.U.optRead.Value = FCXD_SVv1.videoNumText('readRate', app.P.readRate);
            %
            app.showPauseState();
            % SV, November 12, 2026: I added
            app.U.uploadNow.Value = logical(app.P.uploadNow);
            app.showBoxCopy();       % greys "Upload to Box ..." when there is no Box folder
            % SV, November 16, 2026: I added  (v1.6.6: the Video dropdown and the Run | Hold switches)
            if isfield(app.U, 'videoLook') && isvalid(app.U.videoLook), app.U.videoLook.Value = FCXD_SVv1.videoChoice(app.P); end
            app.showVideoSettings();   % SV, November 17, 2026: I added (v1.6.7, pick V1: presets / reset update the grey lines)
            app.syncHoldFlags(); app.showRunHold();
            %
            %
        end
        %

        % SV, November 12, 2026: I added
        function setVideoNum(app, field, src)
            % Quality (CRF) / Read limit: a preset or a typed number, checked like the old boxes
            % (CRF whole number 0-51, read limit 0-20; anything else puts the old value back)
            v = sscanf(char(src.Value), '%f', 1);
            switch field
                case 'crf'
                    ok = isscalar(v) && isfinite(v) && v >= 0 && v <= 51;
                    if ok, v = round(v); end
                    why = 'Quality (CRF) must be a number from 0 to 51 (lower = sharper, bigger file).';
                otherwise
                    ok = isscalar(v) && isfinite(v) && v >= 0 && v <= 20;
                    why = 'Read limit must be a number from 0 to 20 (0 = no limit).';
            end
            if ~ok
                src.Value = FCXD_SVv1.videoNumText(field, app.P.(field));
                if ~app.Quiet, app.say(why, 'Video options'); end
                app.logMsg(why);
                return;
            end
            app.setP(field, v);
            src.Value = FCXD_SVv1.videoNumText(field, v);
        end
        %

        % SV, November 13, 2026: I added
        % (v1.6.1, Sam: "clear jobs (new experiment)", with a warning because "that could be bad to do
        % by accident". Spec: design\clear_jobs_button (Sam 2026-11-13).md)
        function n = clearJobs(app, answer)
            % removes the finished ("done") rows; their job + status notes move to jobs\cleared\ so they
            % don't come back at the next start. Nothing else is touched. answer = the reply (tests)
            % SV, November 17, 2026: I changed
            % done = false(1, numel(app.Jobs));
            % for k = 1:numel(app.Jobs)
            %     try
            %         s = jsondecode(FCXD_SVv1.readJson(app.Jobs(k).statusPath));
            %         done(k) = strcmp(s.state, 'done');
            %     catch
            %     end
            % end
            % n = nnz(done);
            % if n == 0
            %     app.say(sprintf(['No finished jobs to clear.\nVideos still compressing, uploading or ' ...
            %         'waiting stay in the list.\nFailed jobs stay so you can retry them.']), 'Clear jobs');
            %     return;
            % end
            % if nargin < 2
            %     if app.Quiet
            %         answer = 'Cancel';
            %     else
            %         answer = uiconfirm(app.Fig, sprintf(['Removes %d finished row%s from this list.\n' ...
            %             'No files are deleted.\nVideos still compressing, uploading or waiting stay in the list.\n' ...
            %             'Failed jobs stay so you can retry them.'], n, FCXD_SVv1.ifelse(n == 1, '', 's')), ...
            %             'Clear the job list?', 'Options', {'Clear list', 'Cancel'}, 'DefaultOption', 2, ...
            %             'CancelOption', 2, 'Icon', 'warning');
            %     end
            % end
            % if ~strcmp(answer, 'Clear list'), n = 0; return; end
            % for k = find(done)
            % to this:  (v1.6.7, Sam: "the popup for clear jobs list should have another button that offers to
            % clear the failed ones too". A failed session can be redone from Session tools > Compress + upload again)
            done = false(1, numel(app.Jobs));
            failed = false(1, numel(app.Jobs));
            for k = 1:numel(app.Jobs)
                try
                    s = jsondecode(FCXD_SVv1.readJson(app.Jobs(k).statusPath));
                    done(k) = any(strcmp(s.state, {'done', 'discarded'}));   % SV, November 19, 2026: I added 'discarded' (v1.6.9: cleared like a finished job)
                    failed(k) = strcmp(s.state, 'failed');
                catch
                end
            end
            nd = nnz(done); nf = nnz(failed);
            n = 0;
            if nd + nf == 0
                app.say(sprintf(['No finished or failed jobs to clear.\nVideos still compressing, uploading or ' ...
                    'waiting stay in the list.']), 'Clear jobs');
                return;
            end
            pl = @(x) FCXD_SVv1.ifelse(x == 1, '', 's');
            [msg, opts] = FCXD_SVv1.clearJobsText(nd, nf);
            if nargin < 2
                if app.Quiet
                    answer = 'Cancel';
                else
                    answer = uiconfirm(app.Fig, msg, 'Clear the job list?', 'Options', opts, ...
                        'DefaultOption', numel(opts), 'CancelOption', numel(opts), 'Icon', 'warning');
                end
            end
            if any(strcmp(answer, {'Clear list', 'Clear finished'}))
                pick = done;
            elseif any(strcmp(answer, {'Clear finished + failed', 'Clear failed'}))
                pick = done | failed;
            else
                return;
            end
            n = nnz(pick);
            for k = find(pick)
            %
                J = app.Jobs(k);
                d = fullfile(fileparts(J.statusPath), 'cleared');
                try
                    if ~isfolder(d), mkdir(d); end
                    movefile(J.statusPath, d);
                    if isfile(J.jobFile), movefile(J.jobFile, d); end
                catch e
                    app.logMsg(sprintf('Clear jobs: %s stays in the jobs folder (%s); it comes back at the next start.', ...
                        J.prefix, e.message));
                end
            end
            % SV, November 17, 2026: I changed
            % app.Jobs(done) = [];
            % app.updateJobs();
            % app.logMsg(sprintf('Cleared %d finished job%s from the list (no files deleted).', n, FCXD_SVv1.ifelse(n == 1, '', 's')));
            % to this:  (v1.6.7: the failed ones too, if picked)
            app.Jobs(pick) = [];
            app.updateJobs();
            app.logMsg(sprintf('Cleared %d finished and %d failed job%s from the list (no files deleted).', ...
                nnz(pick & done), nnz(pick & failed), pl(n)));
            %
        end
        %

        function retryJobs(app)
            n = 0;
            for k = 1:numel(app.Jobs)
                try
                    s = jsondecode(FCXD_SVv1.readJson(app.Jobs(k).statusPath));
                    if strcmp(s.state, 'failed')
                        ps1 = fullfile(fileparts(mfilename('fullpath')), 'fcxd_job.ps1');
                        % SV, November 17, 2026: I changed  (v1.6.7: the v1.6.5 edit below had lost its comment marks,
                        % so Retry started the job at below-normal priority, then stopped on "to this:" and logged
                        % "Restarted 0 failed job(s)")
                        % system(sprintf(['start "FCXD_SVv1 video job" /MIN /BELOWNORMAL powershell.exe -NoProfile ' ...
                        %     '-ExecutionPolicy Bypass -WindowStyle Hidden -File "%s" -JobFile "%s"'], ps1, app.Jobs(k).jobFile));
                        % to this:  (v1.6.5: normal priority; the job lowers itself, see fcxd_start_encode.m)
                        system(sprintf(['start "FCXD_SVv1 video job" /MIN powershell.exe -NoProfile ' ...
                            '-ExecutionPolicy Bypass -WindowStyle Hidden -File "%s" -JobFile "%s"'], ps1, app.Jobs(k).jobFile));
                        %
                        n = n + 1;
                    end
                catch
                end
            end
            app.logMsg(sprintf('Restarted %d failed job(s).', n));
        end

        % ------------------------------------------------------------ misc
        function logMsg(app, txt)
            % SV, December 7, 2026: I changed
            % v = app.U.log.Value;
            % if isequal(v, {''}), v = {}; end
            % to this:
            % (v1.7.6 Plot only: the Run tab, and its log box, are built only when the rig is started. Until then a
            % line goes to the log file as always and is kept for the box, see buildRest)
            hasBox = isfield(app.U, 'log') && isvalid(app.U.log);
            v = {};
            if hasBox, v = app.U.log.Value; end
            if isequal(v, {''}), v = {}; end
            %
            % SV, November 21, 2026: I changed
            % v{end+1} = [datestr(now, 'HH:MM:SS') '  ' txt];
            % app.U.log.Value = v(max(1, end-200):end);
            % try scroll(app.U.log, 'bottom'); catch, end
            % to this:  (v1.7.3, Sam: "just make the most recent event always populate at the top": newest first, the
            % same 201 lines kept)
            % SV, December 4, 2026: I changed
            % v = [{[datestr(now, 'HH:MM:SS') '  ' txt]}; v(:)];
            % app.U.log.Value = v(1:min(end, 201));
            % to this:  (v1.7.6, Sam: "all the events since the start of the app ... with time stamps": the box is no
            % longer cleared at Launch and keeps LOG_KEEP lines; every line also goes to LogFile)
            ln = [datestr(now, 'HH:MM:SS') '  ' txt];
            v = [{ln}; v(:)];
            % SV, December 7, 2026: I changed
            % app.U.log.Value = v(1:min(end, FCXD_SVv1.LOG_KEEP));
            % to this:  (v1.7.6 Plot only, see above)
            if hasBox, app.U.log.Value = v(1:min(end, FCXD_SVv1.LOG_KEEP)); else, app.LogEarly{end + 1} = ln; end
            %
            if ~isempty(app.LogFile)
                try
                    fid = fopen(app.LogFile, 'a');
                    if fid > 0, fprintf(fid, '%s  %s\r\n', datestr(now, 'yyyy-mm-dd'), strrep(ln, newline, ' | ')); fclose(fid); end
                catch
                end
            end
            %
            try scroll(app.U.log, 'top'); catch, end
            %
            fprintf('[FCXD_SVv1] %s\n', txt);
        end

        % SV, December 4, 2026: I added
        function showBoxHelp(app)
            % (v1.7.6) the "?" beside Copy to Box
            uialert(app.Fig, FCXD_SVv1.boxHelpText(), 'Copy to Box', 'Icon', 'info');
        end

        function openFullLog(app)
            % (v1.7.6) the "Full log" button: the file with every log line since this start, in Notepad
            if isempty(app.LogFile) || ~isfile(app.LogFile)
                app.say('No log file yet: nothing has been logged since FCXD started.', 'Full log');
                return;
            end
            try
                winopen(app.LogFile);
            catch e
                app.say(['Could not open ' app.LogFile ': ' e.message], 'Full log');
            end
        end

        % SV, November 11, 2026: I added
        % ----------------------------------------------------------------- Plot tab
        function onMidTab(app)
            % Plot uses the whole window: the Session and Rig columns fold away while it is
            % shown and come back on Design / Run / Analyze (layout A, Sam 2026-11-11).
            % SV, December 7, 2026: I added
            % (v1.7.6, Plot only: Design and Run need the rig, so a click on them puts Plot back and asks first; the
            % layout stays Plot's, and the add-on is not told it is hidden. See askStartRig)
            if app.PlotOnly && isfield(app.U, 'plotTab') && app.U.midTabs.SelectedTab ~= app.U.plotTab
                want = app.U.midTabs.SelectedTab;
                app.U.midTabs.SelectedTab = app.U.plotTab;
                app.askStartRig(want);
                return;
            end
            %
            onPlot = isfield(app.U, 'plotTab') && app.U.midTabs.SelectedTab == app.U.plotTab;
            % SV, November 20, 2026: I changed
            % if onPlot && (app.Running || app.Analyzing)
            %     % plotting must not slow a recording, and Analyze is still writing what Plot reads
            %     if app.Running, app.U.midTabs.SelectedTab = app.U.liveTab;
            %     else, app.U.midTabs.SelectedTab = app.U.anTab; end
            %     app.say('Plot opens when the session or the Analyze run has finished.', 'Plot');
            %     onPlot = false;
            % end
            % to this:
            % (v1.7.0: no Analyze tab; plotting still must not slow a recording)
            if onPlot && app.Running
                app.U.midTabs.SelectedTab = app.U.liveTab;
                app.say('Plot opens when the session has finished.', 'Plot');
                onPlot = false;
            end
            %
            g = app.U.mainGrid;
            % SV, November 12, 2026: I changed
            % if onPlot, g.ColumnWidth = {0, '1x', 0}; else, g.ColumnWidth = {390, '1x', 380}; end
            % to this:
            % SV, November 13, 2026: I changed
            % if onPlot, g.ColumnWidth = {0, '1x', 0}; else, g.ColumnWidth = FCXD_SVv1.MAIN_COLS; end
            % to this:
            % (v1.6.3: 5 columns with the drag bars; the widths Sam dragged come back after Plot)
            if onPlot, g.ColumnWidth = {0, 0, '1x', 0, 0}; else, g.ColumnWidth = app.mainCols(); end
            %
            %
            for c = reshape(g.Children, 1, [])
                % SV, November 13, 2026: I changed
                % if ~isequal(c.Layout.Column, 2), c.Visible = ~onPlot; end
                % to this:
                if ~isequal(c.Layout.Column, 3), c.Visible = ~onPlot; end      % (the tabs are column 3)
                %
            end
            % SV, November 20, 2026: I changed
            % if ~isempty(app.Plot) && isvalid(app.Plot)
            %     if onPlot, app.Plot.attachMouse(); else, app.Plot.detachMouse(); end
            % end
            % to this:
            % (v1.7.0: the Plot add-on is told when its tab is hidden; showPlot tells it when it is shown)
            if ~onPlot && ~isempty(app.Plot) && isvalid(app.Plot)
                try app.Plot.onHidden(); catch, end
            end
            %
            if onPlot, app.showPlot(); end
        end

        % SV, December 7, 2026: I added
        % (v1.7.6, Sam 2026-12-07, the Plot shortcut: FCXD opens on Plot without starting the rig. Mock-up:
        % Graphics\Explainers - FCXD Plot\plot_only_start_mockup (2026-12-07).png, "Yes, go ahead")
        function showPlotOnly(app)
            % the Plot-only start: a one-line banner, the Plot tab shown, a line in the log
            app.U.banner.Text = 'Plot only: the rig is not started (no Arduinos, speaker, or camera)';
            app.U.bannerBtn.Visible = 'off';
            rh = app.U.outer.RowHeight; rh{1} = 28; app.U.outer.RowHeight = rh;
            app.U.midTabs.SelectedTab = app.U.plotTab;
            app.onMidTab();
            app.logMsg('Plot only: the rig is not started. Design or Run asks before starting it.');
        end

        function askStartRig(app, want)
            % a click on Design or Run in Plot only (want = the tab clicked). Stay on Plot is the default and what
            % closing the question means. One question at a time.
            app.RigAskWant = want;
            if app.RigAsking, return; end
            app.RigAsking = true;
            try
                uiconfirm(app.Fig, ['Design and Run need the rig. Starting it connects the speaker and the control ' ...
                    'Arduino and runs the setup check, as when FCXD_SVv1 opens on its own. Plot stays as it is.'], ...
                    'Start the rig?', 'Options', {'Stay on Plot', 'Start the rig'}, 'DefaultOption', 1, ...
                    'CancelOption', 1, 'Icon', 'question', 'CloseFcn', @(~, e) app.onRigAnswer(e.SelectedOption));
            catch e
                app.RigAsking = false;
                app.logMsg(['Start the rig? could not be asked: ' e.message]);
            end
        end

        function onRigAnswer(app, choice)
            % the answer to "Start the rig?" (also called by the self-test, which cannot click)
            app.RigAsking = false;
            want = app.RigAskWant; app.RigAskWant = [];
            if ~isvalid(app) || ~isvalid(app.Fig) || ~app.PlotOnly || ~strcmp(choice, 'Start the rig'), return; end
            wantTitle = 'Design';
            if ~isempty(want) && isvalid(want), wantTitle = want.Title; end
            app.startRig();
            % the tabs are made again by startRig (buildRest), so the tab clicked is found again by its name, and
            % onMidTab puts the Session and Rig columns back
            t = findobj(app.U.midTabs.Children, 'flat', 'Title', wantTitle);
            if ~isempty(t), app.U.midTabs.SelectedTab = t(1); end
            app.onMidTab();
        end

        function startRig(app)
            % everything a normal start does after the Plot tab, once, for an app that opened in Plot only: old
            % installs cleaned up, the Session, Design, Run and Rig parts built, the Record-to disk tested, the video
            % jobs and their timer, what this PC has, the speaker, the control Arduino, and the setup check with its
            % banner (the camera connects later, at Preview or Launch, as in a normal start). Same steps as the
            % start-up window's, in a progress box.
            app.PlotOnly = false;
            app.U.banner.Text = '';
            app.U.bannerBtn.Visible = 'on';
            rh = app.U.outer.RowHeight; rh{1} = 0; app.U.outer.RowHeight = rh;
            app.logMsg('Starting the rig.');
            t0 = tic;
            d = [];
            try d = uiprogressdlg(app.Fig, 'Title', 'Starting the rig', 'Message', 'Building Design and Run', 'Value', 0); catch, end
            steps = {'Building Design and Run', 'Testing the Record-to disk', 'Video jobs and the CPU meter', ...
                'Checking this PC', 'Connecting the speaker and the control Arduino'};
            for s = 1:numel(steps)
                try if ~isempty(d) && isvalid(d), d.Message = steps{s}; d.Value = (s - 1) / numel(steps); end, catch, end
                drawnow;
                try
                    switch s
                        case 1
                            [oldMsgs, oldStuck] = app.cleanOld();
                            app.buildRest();
                            for k = 1:numel(oldMsgs), app.logMsg(oldMsgs{k}); end
                            if ~isempty(oldStuck), app.warnOldCode(oldStuck); end
                        case 2
                            app.refreshAll();
                        case 3
                            app.startJobs();
                        case 4
                            app.Req = fcxd_requirements();
                        case 5
                            app.startupConnect();
                    end
                catch e
                    app.logMsg(sprintf('Starting the rig, %s: %s', lower(steps{s}), e.message));
                end
            end
            try if ~isempty(d) && isvalid(d), close(d); end, catch, end
            app.logMsg(sprintf('Rig started in %.0f s.', toc(t0)));
            app.applyRequirements(true);
        end

        function [oldMsgs, oldStuck] = cleanOld(app)
            % a new install must leave no old copy behind (Sam, 2026-11-12); not in tests. Moved here from the
            % constructor (v1.7.6) so startRig can do it for an app that opened in Plot only.
            oldMsgs = {};
            oldStuck = struct('folder', {}, 'version', {}, 'why', {});
            if app.Quiet, return; end
            try
                [oldMsgs, oldStuck] = FCXD_SVv1.cleanOldInstalls( ...
                    fullfile(getenv('APPDATA'), 'MathWorks', 'MATLAB Add-Ons', 'Apps'), ...
                    fileparts(mfilename('fullpath')));
            catch
            end
        end

        function startJobs(app)
            % the video jobs from the last 3 days and their 2-s timer. Moved here from the constructor (v1.7.6) so
            % startRig can do it for an app that opened in Plot only.
            [app.Tools.ffmpeg, app.Tools.ffprobe] = fcxd_find_tools(app.P.ffmpegPath);
            app.scanOldJobs();
            app.JobTimer = timer('ExecutionMode', 'fixedSpacing', 'Period', 2, ...
                'BusyMode', 'drop', 'TimerFcn', @(~, ~) app.updateJobs(), 'Name', 'FCXD_SVv1 jobs');
            start(app.JobTimer);
        end

        function buildRest(app)
            % the rest of buildUI for an app that opened in Plot only (keep in step with buildUI from "lc =" on).
            % The tab group is made again with Design and Run filled in, and the Plot tab's contents (with the
            % FCXD_Plot_SVv1 add-on attached, folder and all) move into the new Plot tab, so Plot stays as it is.
            g = app.U.mainGrid;
            lc = uigridlayout(g, [4 1]); lc.Layout.Row = 1; lc.Layout.Column = 1;
            lc.Padding = [0 0 0 0]; lc.RowSpacing = 2;
            lc.RowHeight = {600, 8, 186, '1x'};
            app.U.leftCol = lc;
            app.buildSessionPanel(lc);
            oldTabs = app.U.midTabs;
            oldPlot = gobjects(0);
            if isfield(app.U, 'plotTab') && isvalid(app.U.plotTab), oldPlot = app.U.plotTab.Children; end
            app.buildDesignPanel(g);
            if ~isempty(oldPlot) && isfield(app.U, 'plotTab') && isvalid(app.U.plotTab)
                set(oldPlot, 'Parent', app.U.plotTab);
            end
            delete(oldTabs);
            app.buildRigPanel(g);
            app.buildLabLogo(lc);
            app.U.divL = app.makeDivider(g, 1, 2, 'left');
            app.U.divR = app.makeDivider(g, 1, 4, 'right');
            app.U.divS = app.makeDivider(lc, 2, 1, 'session');
            app.U.divRun = app.makeDivider(app.U.rightCol, 2, 1, 'run');
            app.U.divRt = app.makeDivider(app.U.rightCol, 4, 1, 'retrack');
            app.U.divListen = addlistener(app.Fig, 'WindowMousePress', @(~, e) app.dividerPress(e));
            app.applyLayout();
            % the lines logged before the Run tab's log box existed (see logMsg), oldest at the bottom
            if ~isempty(app.LogEarly) && isfield(app.U, 'log') && isvalid(app.U.log)
                app.U.log.Value = flip(app.LogEarly(:));
                app.LogEarly = {};
            end
        end
        %

        % SV, November 20, 2026: I changed showPlot and plotFolder (v1.7.0). The old versions built PMA_Extraction
        % and reloaded the Analyze tab's folder; unchanged copy: lines 9483-9528 of
        % Materials & Methods\PMA Software\FCXD Pipeline\FCXD_Plot_SVv1\dev\v170\removed_from_v1.6.9\FCXD_SVv1 (v1.6.9).m
        % (lines 9272-9317 in the v1.6.8 archive, Materials & Methods\PMA Software\FCXD Pipeline\FCXD_SVv1\archive\).
        % to this:
        function showPlot(app)
            % First time: build the core's part of the tab (status line + host panel) and attach the FCXD_Plot_SVv1
            % add-on, which opens the data folder itself. A different add-on API: one line instead of plots.
            % Later: reopen if the data folder changed, then tell the add-on it is shown.
            if ~isfield(app.U, 'plotHost') || ~isvalid(app.U.plotHost)
                gl = uigridlayout(app.U.plotTab, [2 1]);
                gl.RowHeight = {16, '1x'};
                gl.Padding = [8 2 8 0];
                gl.RowSpacing = 0;
                app.U.plotStatus = uilabel(gl, 'Text', '', 'HorizontalAlignment', 'right', ...
                    'FontSize', 11, 'FontColor', [0.42 0.45 0.50]);
                app.U.plotHost = uipanel(gl, 'BorderType', 'none');
            end
            app.U.plotStatus.Text = app.plotStatusText();
            if ~isempty(app.PlotAddon.why)
                if isempty(app.U.plotHost.Children)
                    uilabel(uigridlayout(app.U.plotHost, [1 1]), 'Text', app.PlotAddon.why, 'WordWrap', 'on', ...
                        'FontSize', 13, 'HorizontalAlignment', 'center');
                end
                return;
            end
            root = app.plotFolder();
            if isempty(app.Plot) || ~isvalid(app.Plot)
                d = uiprogressdlg(app.Fig, 'Title', 'Plot', 'Indeterminate', 'on', 'Message', 'Opening the Plot tab.');
                info = struct('dataDir', root, 'coreVersion', FCXD_SVv1.VERSION, ...
                    'isBusy', @() app.Running, 'say', @(m) app.logMsg(m));
                try
                    app.Plot = FCXD_Plot_SVv1.attach(app.U.plotHost, info);
                catch e
                    delete(d);
                    app.say(['The Plot tab could not start: ' e.message], 'Plot');
                    return;
                end
                delete(d);
            elseif ~isempty(root) && ~strcmpi(app.Plot.Root, root)
                app.Plot.openRoot(root);          % "Record to" changed since the tab was last shown
            end
            app.Plot.onShown();
        end

        function root = plotFolder(app)
            % the data root ("Record to" = the experiment folder holding the Day folders), '' if not set
            root = '';
            if ~isempty(app.P.dataDir) && isfolder(app.P.dataDir), root = app.P.dataDir; end
        end
        %

        function s = plotStatusText(app)
            % short rig + video-job status for the Plot tab (the Rig column is hidden there)
            % SV, December 7, 2026: I added  (v1.7.6 Plot only: no rig and no video jobs yet)
            if app.PlotOnly, s = 'Rig not started'; return; end
            %
            if app.Running, s = 'Recording'; else, s = 'Rig idle'; end
            D = {};
            if isfield(app.U, 'jobTable') && isvalid(app.U.jobTable), D = app.U.jobTable.Data; end
            if isempty(D), s = [s '  |  video jobs: none']; return; end
            run = ~ismember(D(:, 2), {'done', 'failed', 'discarded'});   % SV, November 19, 2026: I added 'discarded' (v1.6.9)
            nf = sum(strcmp(D(:, 2), 'failed'));
            if any(run)
                k = find(run, 1);
                s = sprintf('%s  |  video jobs: %d running (%s %s%%)', s, sum(run), D{k, 2}, D{k, 3});
            else
                s = [s '  |  video jobs: all done'];
            end
            if nf > 0, s = sprintf('%s, %d failed', s, nf); end
        end
        %

        function say(app, msg, ttl)
            % SV, November 21, 2026: I added
            % (v1.7.4, self-test speed-ups: a refused Launch in a simulated app is noted where fcxd_selftest can read it,
            % so the run stops at the first one with the app's own reason; Sam: "sure ... incorperate this info future
            % tests". Real (non-simulated) apps note nothing)
            if app.Simulate && strcmp(ttl, 'Cannot launch yet')
                try
                    rf = getappdata(groot, 'FCXD_SVv1_refusals');
                    rf{end + 1} = struct('time', now, 'msg', msg);
                    setappdata(groot, 'FCXD_SVv1_refusals', rf);
                catch
                end
            end
            %
            % SV, December 4, 2026: I added
            % (v1.7.6, Sam: "all the events since the start of the app": a message box is an event too, so it is logged
            % (while the window is hidden it already was, below))
            if ~app.figHidden(), try app.logMsg(sprintf('%s: %s', ttl, msg)); catch, end, end
            %
            if app.Quiet
                fprintf('[FCXD_SVv1 %s] %s\n', ttl, msg);
            % SV, November 20, 2026: I added
            % (v1.7.2: while the app window is hidden at start-up, log it and show it once the window is up)
            elseif app.figHidden()
                app.logMsg(sprintf('%s: %s', ttl, msg));
                app.AfterBoot{end + 1} = @() uialert(app.Fig, msg, ttl, 'Icon', 'info');
            %
            else
                uialert(app.Fig, msg, ttl, 'Icon', 'info');
            end
        end

        % SV, November 11, 2026: I changed
        % function showHelp(app)
        %     app.say(sprintf([ ...
        %         'PINS (control Arduino, same as FCXD):\n' ...
        %         '  D3 CS+ tone TTL   D5 CS- tone TTL   D4 shock   D6 laser   D7 light\n' ...
        %         '  D9 reward port (on = LOW)   D11 reward light (on = LOW)\n' ...
        %         '  D10 -> reward Arduino pin 10 (start/stop)   D13 miniscope trigger\n' ...
        %         'Tone freq = 1 plays filtered white noise (5-10 kHz).\n\n' ...
        %         'EACH SESSION: type the Experiment ID, check the event list, Launch.\n' ...
        %         'Files go to the data folder: <ID>_<time>.mat, <ID>_camera_<time>.avi,\n' ...
        %         '<ID>_reward_data_<time>.txt. A background job then makes\n' ...
        %         '<video>_preprocessed.mp4, checks every frame, moves the raw .avi to\n' ...
        %         'og_large_vids and copies results to Box. Start the next session any time.\n\n' ...
        %         'The reward Arduino port is only used during a session, so sketch\n' ...
        %         'uploads in the Arduino IDE work between sessions.\n' ...
        %         'STOP ends the protocol: shock and all outputs off, files saved, video still compressed.']), 'Help & pins');
        % end
        % to this:
        function showHelp(app)
            % SV, November 13, 2026: I changed one line of the text below (v1.6.1, og_large_vids moved):
            % 'og_large_vids and copies results to Box. Start the next session any time.\n\n' ...
            % to this:
            % 'the day folder''s og_large_vids and copies results to Box. Start the next session any time.\n\n' ...
            %
            % SV, November 19, 2026: I changed one line of the text below (v1.6.9, one og_raw_vids per experiment):
            % 'the day folder''s og_large_vids and copies results to Box. Start the next session any time.\n\n' ...
            % to this:
            % 'the experiment''s og_raw_vids and copies results to Box. Start the next session any time.\n\n' ...
            %
            % SV, November 21, 2026: I changed one line of the text below (v1.7.3, one og_large_vids for all experiments):
            % 'the experiment''s og_raw_vids and copies results to Box. Start the next session any time.\n\n' ...
            % to this:
            % 'og_large_vids\<experiment>_og_large_vids\<Day> (next to the experiment folders) and copies\n' ...
            % 'results to Box. Start the next session any time.\n\n' ...
            %
            app.say(sprintf([ ...
                'PINS (control Arduino, same as FCXD):\n' ...
                '  D3 CS+ tone TTL   D5 CS- tone TTL   D4 shock   D6 laser   D7 light\n' ...
                '  D9 reward port (on = LOW)   D11 reward light (on = LOW)\n' ...
                '  D10 -> reward Arduino pin 10 (start/stop)   D13 miniscope trigger\n' ...
                'Tone freq = 1 plays filtered white noise (5-10 kHz).\n\n' ...
                'EACH SESSION: type the Experiment ID, check the event list, Launch.\n' ...
                'Files go to the data folder: <ID>_<time>.mat, <ID>_camera_<time>.avi,\n' ...
                '<ID>_reward_data_<time>.txt. A background job then makes\n' ...
                '<video>_preprocessed.mp4, checks every frame, moves the raw .avi to\n' ...
                'og_large_vids\\<experiment>_og_large_vids\\<Day> (next to the experiment folders) and copies\n' ...
                'results to Box. Start the next session any time.\n\n' ...
                'REWARD SCHEDULE (Design tab): the reward Arduino runs reward_fcxd.ino\n' ...
                '(reward_sketches folder, upload it once). Each session the app tells it\n' ...
                'Every poke or Variable interval, and it must confirm before the start.\n' ...
                'Line 2 of the reward .txt says which schedule ran.\n\n' ...
                'The reward Arduino port is only used during a session, so sketch\n' ...
                'uploads in the Arduino IDE work between sessions.\n' ...
                'STOP ends the protocol: shock and all outputs off, files saved, video still compressed.']), 'Help & pins');
        end
        %

        function onClose(app)
            if app.Running
                app.say('A session is running. Press STOP first.', 'Close');
                return;
            end
            app.saveSettings();
            app.shutdown();
            delete(app.Fig);
        end

        function shutdown(app)
            try
                if ~isempty(app.JobTimer) && isvalid(app.JobTimer)
                    stop(app.JobTimer); delete(app.JobTimer);
                end
            catch
            end
            app.JobTimer = [];
            try delete(app.Retrack); catch, end   % SV, November 20, 2026: I added (v1.7.1: the Re-track panel's timer; running re-tracks carry on)
            try if app.watchOn(), delete(app.Watch); end, catch, end   % SV, November 21, 2026: I added (v1.7.3: Watch's timer; nothing saved)
            try app.doneClock(false); catch, end   % SV, December 8, 2026: I added (v1.7.8: the end window's clock)
            try app.H.logger.close(); catch, end
            try app.H.cam.disconnect(); catch, end
            try app.H.audio.close(); catch, end
            % SV, November 12, 2026: I added
            % let go of the sound driver file (PsychPortAudio.mexw64), so a new version
            % installed while MATLAB stays open can remove this one completely
            if ~app.Simulate
                try PsychPortAudio('Close'); catch, end
                try clear('PsychPortAudio'); catch, end
            end
            %
            try
                if ~isempty(app.H.ard), app.H.ard.safeOff(); end
            catch
            end
            app.H.ard = [];
            % SV, November 18, 2026: I added
            % (a start that fails part-way must not leave the start-up window open over a hidden app window)
            try
                if isfield(app.Boot, 'fig') && ~isempty(app.Boot.fig) && isvalid(app.Boot.fig), delete(app.Boot.fig); end
            catch
            end
            %
            % SV, December 3, 2026: I added
            % (v1.7.6: the MATLAB window comes back when the app closes, and when a start fails part-way, so the
            % error is on the screen)
            if ~isempty(app.DeskState)
                FCXD_SVv1.desktopRestore(app.DeskState);
                app.DeskState = [];
            end
            %
        end
    end

    methods (Static)
        % SV, December 7, 2026: I added
        function app = openPlot(varargin)
            % v1.7.6, for the APPS > FCXD_Plot_SVv1 shortcut (Sam, 2026-12-07: "for this Plot shortcut in apps to lead
            % directly to the plot tab in the app"). An FCXD_SVv1 window already open: its Plot tab, brought forward,
            % no second copy (two would fight over the Arduinos and the camera; during a recording onMidTab keeps Run,
            % as always). None open: a new one in Plot only, which does not start the rig. varargin goes to the new
            % one (the self-test passes 'simulate', 'quiet'), and a test app only ever finds test apps.
            quiet = any(strcmpi(varargin, 'quiet'));
            app = FCXD_SVv1.findOpen(quiet);
            if isempty(app)
                app = FCXD_SVv1('plotonly', varargin{:});
                return;
            end
            if isfield(app.U, 'plotTab') && isvalid(app.U.plotTab)
                app.U.midTabs.SelectedTab = app.U.plotTab;
                app.onMidTab();
            end
            try figure(app.Fig); catch, end
        end

        function app = findOpen(quiet)
            % the FCXD_SVv1 app whose window is open (its figure holds it, see buildUI); [] = none. quiet: a test
            % app (true) or a real one (false), never the other kind
            app = [];
            figs = findall(groot, 'Type', 'figure');
            for k = 1:numel(figs)
                try
                    a = getappdata(figs(k), 'FCXD_SVv1');
                    if ~isempty(a) && isvalid(a) && isvalid(a.Fig) && isequal(a.Quiet, quiet)
                        app = a;
                        return;
                    end
                catch
                end
            end
        end
        %

        % SV, December 3, 2026: I added
        function st = desktopMinimize()
            % v1.7.6 (Sam, 2026-12-03): minimize the MATLAB desktop while FCXD runs, so the app is the only MATLAB
            % window on the screen. Returns the desktop's window state from before, for desktopRestore.
            % [] = nothing done: no desktop (-batch), already minimized, or a desktop with no Java main frame (the
            % new desktop of R2025a and later). Never stops the app from starting.
            st = [];
            try
                if ~usejava('desktop'), return; end
                jf = com.mathworks.mde.desk.MLDesktop.getInstance().getMainFrame(); %#ok<JAPIMATHWORKS> gone in a later release: then the catch, and nothing happens
                if isempty(jf), return; end
                s = double(jf.getExtendedState());
                ic = double(java.awt.Frame.ICONIFIED);
                if bitand(s, ic), return; end
                javaMethodEDT('setExtendedState', jf, bitor(s, ic));   % keeps "maximized" for the restore
                st = s;
            catch
                st = [];
            end
        end

        function desktopRestore(st)
            % v1.7.6: put the MATLAB desktop back the way desktopMinimize found it (normal or maximized).
            try
                if isempty(st) || ~usejava('desktop'), return; end
                jf = com.mathworks.mde.desk.MLDesktop.getInstance().getMainFrame(); %#ok<JAPIMATHWORKS>
                if isempty(jf), return; end
                javaMethodEDT('setExtendedState', jf, st);
            catch
            end
        end
        %


        % SV, November 12, 2026: I added
        function [msgs, stuck] = cleanOldInstalls(appsDir, myDir)
            % Sam: "when i install a new version, it should get rid of the old version".
            % MATLAB's installer can't delete a file MATLAB still has open (e.g. the
            % old PsychPortAudio.mexw64). An install made then lands in "FCXD_SVv1 - 1"
            % and leaves pieces of the old one in "FCXD_SVv1". This runs when an
            % installed copy (myDir inside appsDir) starts: every other FCXD_SVv1*
            % folder goes off the MATLAB path, and one that is only leftovers (no
            % FCXD_SVv1.m) is deleted. A complete other install is left to MATLAB.
            % stuck = old code that is still there afterwards (folder, version), for the
            % W1 pop-up (Sam, 2026-11-12): leftovers that could not be deleted, and any
            % other complete install that is older (or newer: then MATLAB runs old code).
            msgs = {};
            stuck = struct('folder', {}, 'version', {}, 'why', {});
            if ~startsWith(lower([myDir filesep]), lower([appsDir filesep])), return; end
            myVer = FCXD_SVv1.versionIn(myDir);
            d = dir(fullfile(appsDir, 'FCXD_SVv1*'));
            d = d([d.isdir]);
            for k = 1:numel(d)
                f = fullfile(appsDir, d(k).name);
                if strcmpi(f, myDir), continue; end
                p = strsplit(path, pathsep);
                old = p(strcmpi(p, f) | startsWith(lower(p), lower([f filesep])));
                if ~isempty(old)
                    if startsWith(lower(which('PsychPortAudio')), lower([f filesep]))
                        try PsychPortAudio('Close'); catch, end
                        clear('PsychPortAudio');          % let go of the old sound driver file
                    end
                    rmpath(old{:});
                    msgs{end+1} = sprintf('Old FCXD_SVv1 files taken off the MATLAB path: %s', f); %#ok<AGROW>
                end
                if isfile(fullfile(f, 'FCXD_SVv1.m'))
                    v = FCXD_SVv1.versionIn(f);
                    if FCXD_SVv1.versionNum(v) > FCXD_SVv1.versionNum(myVer)
                        % a newer install exists, but MATLAB is running this older copy
                        stuck(end+1) = struct('folder', myDir, 'version', myVer, ...
                            'why', sprintf('MATLAB is running v%s, but v%s is installed', myVer, v)); %#ok<AGROW>
                    else
                        stuck(end+1) = struct('folder', f, 'version', v, ...
                            'why', sprintf('a second, older install (v%s)', v)); %#ok<AGROW>
                    end
                    continue;
                end
                try
                    rmdir(f, 's');
                    msgs{end+1} = sprintf('Deleted leftovers of an old FCXD_SVv1 install: %s', f); %#ok<AGROW>
                catch e
                    msgs{end+1} = sprintf('Could not delete leftovers of an old install (%s): %s', f, e.message); %#ok<AGROW>
                    if isfolder(f)
                        stuck(end+1) = struct('folder', f, 'version', 'old', ...
                            'why', 'leftover files of an old install that are still in use'); %#ok<AGROW>
                    end
                end
            end
        end

        % SV, November 13, 2026: I added
        function L = layoutDefaults()
            % (v1.6.3) the panel sizes before any drag: MAIN_COLS's widths; Session as tall as its
            % content (NaN); Run 290 px
            % SV, November 20, 2026: I changed
            % L = struct('left', FCXD_SVv1.MAIN_COLS{1}, 'right', FCXD_SVv1.MAIN_COLS{3}, 'session', NaN, 'run', 290);
            % to this:  (v1.7.1: + Re-track 196 px, Sam: "if i want can i enlarge the retrack window")
            % SV, November 21, 2026: I changed
            % L = struct('left', FCXD_SVv1.MAIN_COLS{1}, 'right', FCXD_SVv1.MAIN_COLS{3}, 'session', NaN, 'run', 290, ...
            %     'retrack', 196);
            % to this:  (v1.7.3, Sam: "can you make the video jobs window smaller and the rerun quicktrack window
            % bigger?": Re-track 400 px, Video jobs the rest (about 320 px on the rig's 1080-px screen))
            % SV, November 21, 2026: I changed
            % L = struct('left', FCXD_SVv1.MAIN_COLS{1}, 'right', FCXD_SVv1.MAIN_COLS{3}, 'session', NaN, 'run', 290, ...
            %     'retrack', 400);
            % to this:  (v1.7.3, Sam: "you can make the run dialogue box smaller to accomodate background jobs. just
            % make the most recent event always populate at the top": Run 190 px, the log newest-first (logMsg))
            % SV, December 4, 2026: I changed
            % L = struct('left', FCXD_SVv1.MAIN_COLS{1}, 'right', FCXD_SVv1.MAIN_COLS{3}, 'session', NaN, 'run', 190, ...
            %     'retrack', 400);
            % to this:  (v1.7.6, Sam: "make the retrack window half the size, and give that area with the video jobs":
            % Re-track 200 px, Video jobs the rest; applyLayout replaces a saved height once, mark retrackV176)
            L = struct('left', FCXD_SVv1.MAIN_COLS{1}, 'right', FCXD_SVv1.MAIN_COLS{3}, 'session', NaN, 'run', 190, ...
                'retrack', 200);
            %
            %
            %
            %
        end

        % SV, November 13, 2026: I added
        function s = thousands(n)
            % 66675 -> '66,675' (v1.6.4: the finishing box and the finished box)
            s = regexprep(sprintf('%d', round(n)), '(\d)(?=(\d{3})+$)', '$1,');
        end

        function s = mmssTxt(t)
            % seconds -> 'm:ss' (v1.6.4)
            t = max(0, floor(t)); s = sprintf('%d:%02d', floor(t / 60), mod(t, 60));
        end

        % SV, December 4, 2026: I added
        function s = shortPath(p, n)
            % (v1.7.6, the folder graphic) a long path cut from the left at a folder boundary, so the end shows:
            % 'C:\Users\x\Box\LabData\2026-11-30_SST' -> '...\2026-11-30_SST'
            p = char(p); s = p;
            if numel(p) <= n, return; end
            parts = strsplit(p, {'\', '/'}); parts = parts(~cellfun(@isempty, parts));
            s = parts{end};
            for k = numel(parts) - 1:-1:1
                t = [parts{k} '\' s];
                if numel(t) + 2 > n, break; end
                s = t;
            end
            s = [char(8230) '\' s];
        end

        % SV, December 5, 2026: I added (back from D2 of 12-04, Sam's pick "D2")
        function foldBadge(h, who)
            % (v1.7.6, the folder graphic) the "you name it" / "FCXD makes" tag: orange = you, blue = the app
            switch who
                case 'you name it', h.Text = [' ' who ' ']; h.BackgroundColor = [1 0.90 0.78]; h.FontColor = [0.55 0.28 0];
                case 'FCXD makes',  h.Text = [' ' who ' ']; h.BackgroundColor = [0.85 0.91 1]; h.FontColor = [0.08 0.28 0.6];
                otherwise,          h.Text = '';
            end
        end
        %

        % SV, December 8, 2026: I added
        function s = agoText(sec)
            % (v1.7.8) the end window's clock: 0:42, 12:05, 1:03:20
            sec = max(0, round(sec));
            h = floor(sec / 3600); m = floor(mod(sec, 3600) / 60); x = mod(sec, 60);
            if h > 0, s = sprintf('%d:%02d:%02d', h, m, x); else, s = sprintf('%d:%02d', m, x); end
        end
        %

        % SV, December 8, 2026: I added
        function L = rewardHelpText(rewPort, ctrlPort, ino)
            % (v1.7.7) the text of the "?" beside Reward schedule, one cell per line (Sam, 2026-12-08: "explaining
            % exactly how to upload the sketch and to which arduino and all the info a novice would need")
            L = { ...
                'WHICH ARDUINO'
                'The rig has two Arduinos. This is only about the reward Arduino.'
                sprintf(['  Reward Arduino, now %s (Rig panel > Reward Arduino). It sits at the reward port, wired to ' ...
                    'the beam sensor (its pin 3), the pump (pin 4), and the control Arduino (pin 10). It runs ' ...
                    'reward_fcxd.ino on its own.'], rewPort)
                sprintf(['  Control Arduino, now %s (Rig panel > Control Arduino). FCXD runs it from MATLAB. Never ' ...
                    'upload anything to it.'], ctrlPort)
                ''
                'WHEN TO UPLOAD'
                ['Once per reward Arduino, and again only if someone put a different sketch on it. If Launch stops ' ...
                    'and says the reward Arduino "did not answer", the sketch is missing.']
                ''
                'WHAT THE SKETCH DOES'
                'At Launch FCXD sends it the Reward schedule picked here, and it answers before the session starts.'
                % SV, December 8, 2026: I changed
                % ['  Every poke. 600 ms of pump at each new beam break. A poke while the pump is still running ' ...
                %     '(those 600 ms) gets nothing extra.']
                % to this (v1.7.8: the 1 s limit is back in reward_fcxd.ino, Sam: Fib.PMA ran with it, "keep it"):
                '  Every poke. 600 ms of pump at each new beam break, at most one reward per second.'
                %
                '  Variable interval. Waits 1 to 99 s, then 600 ms of pump at the next beam break, then a 5 s timeout.'
                ['The presets pick one for you (Test run and Habituation every poke, Training and Retrieval variable ' ...
                    'interval). Line 2 of each reward .txt file says which schedule ran.']
                ''
                'HOW TO UPLOAD (about 5 minutes, between sessions)'
                ['1. No session running. FCXD uses the reward Arduino''s port only during a session, so FCXD can stay ' ...
                    'open. Close anything else that reads that Arduino, such as an open Serial Monitor or the old reward ' ...
                    'logger app.']
                ['2. Click "Open in Arduino IDE" (below, or next to Reward schedule). The Arduino IDE opens with ' ...
                    'reward_fcxd.ino. The first time on a computer it may ask to install "Arduino AVR Boards" (needs ' ...
                    'internet) and a USB driver. Say yes to both.']
                '3. In the IDE, Tools > Board > Arduino AVR Boards > Arduino Uno.'
                sprintf(['4. Tools > Port > %s. Not sure which port is the reward Arduino? Unplug its USB cable, open ' ...
                    'Tools > Port again, and see which port disappeared. Plug it back in and pick that one.'], rewPort)
                ['5. Click Upload, the round arrow button at the top left. It compiles, then uploads. Wait for ' ...
                    '"Done uploading" at the bottom (under a minute). An error about the port means something still ' ...
                    'has it open (step 1) or the wrong port is picked (step 4).']
                ['6. Check it. Tools > Serial Monitor, then at the bottom right pick 9600 baud and "Both NL & CR". ' ...
                    'Opening the monitor restarts the Arduino, and the first line should be reward_fcxd_ready (a few ' ...
                    'junk characters before it are normal). Type SCHEDULE in the box at the top and press Enter. It ' ...
                    'answers schedule_vi.']
                '7. Close the Serial Monitor (it holds the port) and the IDE. Then Launch as usual.'
                ''
                'IN FCXD'
                sprintf('  Rig panel > Reward Arduino set to %s, and "beam 0=broken".', rewPort)
                ['  Session panel > "Trigger reward Arduino" ticked. Unticked, the reward Arduino is not used and ' ...
                    'Reward schedule is grayed out.']
                ''
                'THE FILE'
                ['  ' ino]
                ['The same steps are in reward_sketches\README.txt. The two sketches in reward_sketches\old_sketches ' ...
                    'don''t work with this FCXD (they don''t answer the schedule), so don''t upload them.']
                };
        end
        %

        function s = boxHelpText()
            % (v1.7.6, Sam: "the description under box can go into a ? icon popup next to Copy to Box ... you can fill in
            % more useful info") the text of the "?" beside Copy to Box (its tooltip and its message box)
            s = sprintf(['Copy to Box is the experiment folder on Box. Give it the same name as the Record to folder ' ...
                '(YYYY-MM-DD_experiment). Leave it empty and nothing is copied.\n\n' ...
                'After each session the video is compressed in the background (Video jobs, on the right). Then ' ...
                'the session''s files are uploaded to Copy to Box\\condition_day\\Experiment ID, the same folders as on ' ...
                'this PC (see the folder template under it). That is the _preprocessed.mp4 video, the .mat (events ' ...
                'and settings), the _reward_data .txt, the _cue_frames .csv, csp.wav (the tone), and the QuickTrack ' ...
                'folder.\n\n' ...
                'The raw .avi (about 50 GB a session) stays on this PC, in og_large_vids next to the experiment ' ...
                'folder. It goes to Box only when "Also upload the raw .avi" is ticked in the Upload gear menu ' ...
                '(Video jobs).\n\n' ...
                'Test runs (test1, test2 ...) are never copied.\n\n' ...
                'Upload Hold (Video jobs) keeps the uploads waiting, and pauses one that is running.']);
        end

        function w = wrapWords(s, n)
            % (v1.7.6, the folder graphic) a message split into lines of at most about n characters, at spaces
            words = strsplit(strtrim(char(s)), ' '); w = {''};
            for k = 1:numel(words)
                if isempty(w{end}), t = words{k}; else, t = [w{end} ' ' words{k}]; end
                if numel(t) > n && ~isempty(w{end}), w{end + 1} = words{k}; else, w{end} = t; end %#ok<AGROW>
            end
        end
        %
        %

        % SV, November 21, 2026: I added
        function d = largeVidDir(root, day)
            % v1.7.3 (Sam, 2026-11-21): where a session's raw .avi goes. One og_large_vids folder next to the experiment
            % folders, a folder per experiment, a folder per day:
            %   root = ...\Sam\09-11-2026_Fiber.PMA, day = sham_TrainD1  ->
            %   ...\Sam\og_large_vids\09-11-2026_Fiber.PMA_og_large_vids\sham_TrainD1
            % The same for the Box experiment folder. day '' = the experiment's folder.
            root = char(root);
            while numel(root) > 3 && any(root(end) == '\/'), root = root(1:end - 1); end
            [par, ex, e] = fileparts(root); ex = [ex e];          % an experiment name can have dots (09-11-2026_Fiber.PMA)
            if isempty(ex), ex = 'data'; par = root; end          % (a drive root as the experiment: D:\)
            d = fullfile(par, FCXD_SVv1.LargeTop, [ex FCXD_SVv1.LargeSuffix]);
            if nargin > 1 && ~isempty(day), d = fullfile(d, char(day)); end
        end
        %
        % SV, November 21, 2026: I added
        function s = versionName(v)
            % v1.7.3, Sam's version naming (2026-11-20/21): the version joined to the name, number only, for the window
            % title and the start-up window: '1.7.3 (2026-11-21)' -> 'FCXD_SVv1.7.3'. (versionLabel adds the date.)
            if nargin < 1, v = FCXD_SVv1.VERSION; end
            s = ['FCXD_SVv' regexp(char(v), '^[\d.]+', 'match', 'once')];
        end
        %

        function s = versionLabel(v)
            % '1.6.2 (2026-11-13)' -> 'FCXD_SVv1.6.2 (13Nov2026)' (Sam's style, v1.6.2). VERSION keeps its
            % own form: the installer and the old-install check read it
            if nargin < 1, v = FCXD_SVv1.VERSION; end
            s = ['FCXD_SVv' char(v)];
            t = regexp(char(v), '^([\d.]+)\s*\((\d{4})-(\d{2})-(\d{2})\)', 'tokens', 'once');
            if numel(t) == 4
                mon = {'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'};
                s = sprintf('FCXD_SVv%s (%d%s%s)', t{1}, str2double(t{4}), mon{str2double(t{3})}, t{2});
            end
        end

        function p = areaShape(tool, p1, p2)
            % the tracking area dragged from corner p1 to p2 (camera px): 'areaRect' = the rectangle's 4
            % corners, 'areaEll' = 72 points of the ellipse that fits that box (v1.6.2, pick C)
            x0 = min(p1(1), p2(1)); x1 = max(p1(1), p2(1)); y0 = min(p1(2), p2(2)); y1 = max(p1(2), p2(2));
            if strcmp(tool, 'areaEll')
                a = linspace(0, 2 * pi, 73)'; a(end) = [];
                p = [(x0 + x1) / 2 + (x1 - x0) / 2 * cos(a), (y0 + y1) / 2 + (y1 - y0) / 2 * sin(a)];
            else
                p = [x0 y0; x1 y0; x1 y1; x0 y1];
            end
        end

        % SV, November 19, 2026: I added
        function h = topBarH(style)
            % (v1.6.9) rows of info bar above the picture in a new _preprocessed.mp4: classic 110, Camera only 0, the
            % sleek bar fcxd_bar_layout videoTopH (88; 76 before v1.6.9, when the ROI / freezing timelines were in the
            % bottom bar)
            switch lower(char(style))
                case 'classic', h = 110;
                case 'none',    h = 0;
                otherwise,      h = fcxd_bar_layout().videoTopH;
            end
        end
        %

        function w = windowsSec(ts, onF, offF, c0)
            % [on off] windows from the session's ts clock rows, in s since c0 (datenum); a window that
            % is still open ends at Inf (v1.6.2: CS and shock windows for the live tiles)
            w = zeros(0, 2);
            if ~isfield(ts, onF) || isempty(ts.(onF)), return; end
            on = ts.(onF); off = zeros(0, 6); if isfield(ts, offF), off = ts.(offF); end
            w = zeros(size(on, 1), 2);
            for q = 1:size(on, 1)
                w(q, 1) = (datenum(on(q, :)) - c0) * 86400;
                if q <= size(off, 1), w(q, 2) = (datenum(off(q, :)) - c0) * 86400; else, w(q, 2) = Inf; end
            end
        end
        %

        function v = versionIn(folder)
            % VERSION of the FCXD_SVv1.m in folder ('?' if none), e.g. '1.5.7 (2026-11-12)'
            v = '?';
            try
                t = regexp(fileread(fullfile(folder, 'FCXD_SVv1.m')), ...
                    '\n\s*VERSION\s*=\s*''([^'']+)''', 'tokens', 'once');
                if ~isempty(t), v = strtrim(t{1}); end
            catch
            end
        end

        function n = versionNum(v)
            % '1.5.7 (2026-11-12)' -> 1005007 (for comparing); '?' -> 0
            % SV, November 12, 2026: I changed
            % n = 0;
            % t = regexp(char(v), '^(\d+)(?:\.(\d+))?(?:\.(\d+))?', 'tokens', 'once');
            % if isempty(t), return; end
            % t(end+1:3) = {'0'};    % R2020b drops unmatched optional groups ('1.6' -> 2 tokens); found on wd2la
            % t(cellfun(@isempty, t)) = {'0'};
            % p = str2double(t);
            % n = p(1) * 1e6 + p(2) * 1e3 + p(3);
            % to this (R2020b returns only the first token when tokens sit inside optional
            % groups, so every 1.x version compared equal; measured on wd2la; no tokens now):
            n = 0;
            s = regexp(char(v), '^\d+(\.\d+)*', 'match', 'once');
            if isempty(s), return; end
            p = str2double(strsplit(s, '.'));
            p(end+1:3) = 0;
            n = p(1) * 1e6 + p(2) * 1e3 + p(3);
            %
        end

        function msg = oldCodeMessage(stuck)
            % text of the W1 pop-up
            lines = {'MATLAB still has old FCXD_SVv1 code. Close MATLAB, delete the folder(s) below, then open FCXD_SVv1 again.', ''};
            for k = 1:numel(stuck)
                w = stuck(k).why;
                if ~isempty(w), w(1) = upper(w(1)); end
                lines{end+1} = [w ':']; %#ok<AGROW>
                lines{end+1} = stuck(k).folder; %#ok<AGROW>
                lines{end+1} = ''; %#ok<AGROW>
            end
            msg = strjoin(lines, newline);
        end
        %

        % SV, November 16, 2026: I added
        function v = videoChoice(P)
            % (v1.6.6) the Session panel's Video dropdown from the settings
            if isfield(P, 'infoBarStyle') && strcmpi(P.infoBarStyle, 'none')
                v = 'Camera only';
            elseif isfield(P, 'statsBar') && isequal(logical(P.statsBar), true)
                v = 'Info + tracking bars';
            else
                v = 'Info bar only';
            end
        end

        function [right, rc, html, pct, lines] = jobRowText(j, P)
            % (v1.6.6, Video jobs A1) one job's row: the state on the right (and its colour), its steps as coloured
            % text (compress > check > raw > Box: done ones ticked, the one going in blue, a held / failed one said),
            % the progress (NaN = no bar) and how many text lines it needs
            ok = '#1a7f37'; go = '#0b5cad'; bad = '#c62828'; mu = '#6b7280'; am = '#9a6700';
            esc = @(t) strrep(strrep(strrep(char(t), '&', '&amp;'), '<', '&lt;'), '>', '&gt;');
            sp = @(c, t) sprintf('<span style="color:%s">%s</span>', c, esc(t));
            sep = sp(mu, [' ' char(8250) ' ']);
            tick = char(10003); dot = char(9679);
            st = char(j.state); pct = str2double(j.pct); lines = 1;
            right = st; rc = [0.42 0.45 0.50];
            switch st
                case {'compressing', 'encoding'}
                    right = sprintf('%s%%', j.pct); rc = [0.04 0.36 0.68];
                    if isnan(pct), right = 'compressing'; end
                    html = [sp(go, [dot ' compressing']) sep sp(mu, 'check') sep sp(mu, 'raw') sep sp(mu, 'Box')];
                case 'verifying'
                    right = 'checking'; rc = [0.04 0.36 0.68]; pct = NaN;
                    html = [sp(ok, [tick ' video']) sep sp(go, [dot ' checking frames']) sep sp(mu, 'raw') sep sp(mu, 'Box')];
                case 'archiving'
                    right = 'moving raw'; rc = [0.04 0.36 0.68]; pct = NaN;
                    html = [sp(ok, [tick ' video']) sep sp(ok, [tick ' frames']) sep sp(go, [dot ' moving raw']) sep sp(mu, 'Box')];
                case 'uploading'
                    right = sprintf('Box %s%%', j.pct); rc = [0.04 0.36 0.68];
                    html = [sp(ok, [tick ' video']) sep sp(ok, [tick ' raw']) sep sp(go, [dot ' uploading to Box'])];
                case 'waiting to compress'
                    right = 'waiting'; pct = NaN;
                    if isfield(P, 'compressNow') && ~P.compressNow
                        html = sp(am, 'Compress is on Hold: switch it to Run');
                    else
                        html = sp(mu, 'waiting for its turn');
                    end
                case 'queued'
                    right = 'queued'; pct = NaN; html = sp(mu, 'waiting for earlier videos to finish');
                case 'waiting to upload'
                    right = 'upload held'; rc = [0.60 0.40 0.00]; pct = NaN;
                    % SV, December 8, 2026: I changed
                    % html = [sp(ok, regexprep(char(j.msg), ['[\s' char(8230) '\-' char(183) ']*Box\s*$'], '')) sep ...
                    %     sp(am, 'Box: Upload is on Hold')];
                    % to this (v1.7.8, pick B: the steps as pills, the Box one amber):
                    html = FCXD_SVv1.jobPills(j.msg, struct('holdBox', true));
                    %
                case 'paused'
                    right = 'paused'; rc = [0.60 0.40 0.00];
                    html = sp(am, j.msg);
                case 'done'
                    right = 'done'; rc = [0.10 0.50 0.22]; pct = NaN;
                    % SV, December 8, 2026: I changed
                    % html = sp(ok, j.msg);
                    % to this (v1.7.8, pick B: labeled pills; an older "Done: N frames" message stays plain green text):
                    if contains(char(j.msg), char(183)), html = FCXD_SVv1.jobPills(j.msg); else, html = sp(ok, j.msg); end
                    %
                % SV, November 19, 2026: I added  (v1.6.9: a stopped run discarded before its video was made)
                case 'discarded'
                    right = 'discarded'; rc = [0.42 0.45 0.50]; pct = NaN;
                    html = sp(mu, j.msg);
                %
                case 'failed'
                    right = 'failed'; rc = [0.78 0.16 0.16]; pct = NaN;
                    % (Sam: "for the failed one, only the text about the failure should be red") the failure (to its
                    % first full stop) red, "Done: ..." green, what to do next in normal text
                    m = char(j.msg); kd = strfind(m, ' Done: ');
                    if ~isempty(kd)
                        fail = m(1:kd(1)); rest = m(kd(1) + 1:end); ke = strfind(rest, '. ');
                        if isempty(ke), dn = rest; nx = ''; else, dn = rest(1:ke(1)); nx = rest(ke(1) + 1:end); end
                    else
                        ke = strfind(m, '. ');
                        if isempty(ke), fail = m; nx = ''; else, fail = m(1:ke(1)); nx = m(ke(1) + 1:end); end
                        dn = '';
                    end
                    % each part on its own line (the label drops a space between two coloured parts)
                    fail = strtrim(fail); dn = strtrim(dn); nx = strtrim(nx);
                    html = sp(bad, fail);
                    if ~isempty(dn), html = [html '<br>' sp(ok, dn)]; end
                    if ~isempty(nx), html = [html '<br>' sp('#374151', nx)]; end
                    nl = @(t) double(~isempty(t)) * max(1, ceil(numel(t) / 72));
                    lines = min(6, nl(fail) + nl(dn) + nl(nx));
                otherwise
                    pct = NaN; html = sp(mu, j.msg);
            end
            if ~any(strcmp(st, {'failed'})) && numel(char(j.msg)) > 70 && any(strcmp(st, {'paused', 'done', 'waiting to upload'}))
                lines = 2;
            end
        end
        %

        % SV, November 16, 2026: I added
        % SV, November 18, 2026: I changed
        % function h = startHint(step)
        % to this:  (port, err: the reward Arduino's port and the error, to tell "in use" from "not plugged in")
        function h = startHint(step, port, err)
            if nargin < 2, port = ''; end
            if nargin < 3, err = ''; end
            %
            % (v1.6.6, Sam: "more descriptive fail messages so i know exactly whats wrong") what to do when a start
            % step failed, by the step's name (fcxd_run_session's start steps)
            s = lower(char(step));
            if contains(s, 'tone') || contains(s, 'sound')
                h = 'check the speaker (Rig > Speaker > Test 1 s), then press Retry.';
            % SV, November 18, 2026: I changed
            % elseif contains(s, 'reward arduino')
            %     h = ['check the reward Arduino''s USB cable and its port (Rig > Reward Arduino); unplug and plug it ' ...
            %         'back in if needed, then press Retry.'];
            % to this:  (Sam, via the rig session: "wow that worked. can you add that to the error message?", after
            % the Arduino IDE's Serial Monitor had COM8 open and the cable hint sent him the wrong way)
            elseif contains(s, 'reward arduino')
                h = FCXD_SVv1.portHint(port, 'reward Arduino', err);
            %
            elseif contains(s, 'camera')
                h = ['check the camera cable, and that no other program (SpinView, FlyCapture, another MATLAB) has the ' ...
                    'camera open; Rig > Camera > Preview should show a picture. Then press Retry.'];
            elseif contains(s, 'tracking')
                h = 'press Retry, or untick QuickTrack to record without live tracking.';
            else
                h = 'press Retry. If it fails again, close the app, open it again and Launch.';
            end
        end
        %

        % SV, November 18, 2026: I added
        function h = portHint(port, who, err, state, monitorOpen)
            % What to do when an Arduino's port failed to open (Sam, 2026-11-18: the Arduino IDE's Serial Monitor had
            % COM8 open; MATLAB only says "Verify that a device is connected to the port, the port is not in use, ...").
            % state: 'busy' | 'missing' | 'free' | 'unknown' (FCXD_SVv1.portState); monitorOpen: serial-monitor.exe is
            % running. Both are looked up when not given (tests give them).
            if nargin < 3 || isempty(err), err = ''; end
            if nargin < 4 || isempty(state), state = FCXD_SVv1.portState(port); end
            if nargin < 5 || isempty(monitorOpen), monitorOpen = FCXD_SVv1.serialMonitorOpen(); end
            port = char(port); who = char(who);
            if contains(lower(char(err)), 'denied'), state = 'busy'; end   % "Access to the port 'COM8' is denied"
            rig = ['Rig > ' upper(who(1)) who(2:end)];
            switch state
                case 'busy'
                    if monitorOpen
                        h = sprintf(['%s is in use by another program: the Arduino IDE''s Serial Monitor is open. ' ...
                            'Close the Serial Monitor (or the Arduino IDE), then press Retry.'], port);
                    else
                        h = sprintf(['%s is plugged in but in use by another program, most often the Arduino IDE''s ' ...
                            'Serial Monitor (or another MATLAB). Close it, then press Retry.'], port);
                    end
                case 'missing'
                    h = sprintf(['%s isn''t there: check the %s''s USB cable and its port (%s); unplug and plug it ' ...
                        'back in if needed, then press Retry.'], port, who, rig);
                otherwise
                    h = sprintf(['check the %s''s USB cable and its port (%s); unplug and plug it back in if needed, ' ...
                        'then press Retry.'], who, rig);
                    if monitorOpen
                        h = ['the Arduino IDE''s Serial Monitor is open: close it first. Then ' h];
                    end
            end
        end

        function st = portState(port, allPorts, freePorts)
            % 'missing' (not plugged in), 'busy' (plugged in, open in another program), 'free', or 'unknown'
            % allPorts / freePorts: serialportlist("all") / ("available"), looked up when not given (tests give them)
            st = 'unknown';
            try
                if nargin < 2, allPorts = serialportlist("all"); end
                if nargin < 3, freePorts = serialportlist("available"); end
                p = string(port);
                if strlength(p) == 0, return; end
                if ~any(string(allPorts) == p)
                    st = 'missing';
                elseif ~any(string(freePorts) == p)
                    st = 'busy';
                else
                    st = 'free';
                end
            catch
            end
        end

        function tf = serialMonitorOpen()
            % the Arduino IDE's Serial Monitor (serial-monitor.exe) is running
            tf = false;
            try
                [~, out] = system('tasklist /FI "IMAGENAME eq serial-monitor.exe" /NH');
                tf = contains(lower(out), 'serial-monitor.exe');
            catch
            end
        end
        %

        % SV, November 16, 2026: I added
        function [R, I, why] = sessionFiles(d)
            % (v1.6.6, Session tools) a recorded session folder's files, as queueVideoJob takes them: the rig .mat,
            % reward log, raw .avi (the folder, else <Day>\og_large_vids), .wav files, frames written; why = '' or
            % what is missing
            R = struct('id', '', 'matPath', '', 'txtPath', '', 'aviPath', '', 'wavFiles', {{}}, 'framesLogged', 0); I = [];
            why = '';
            m = dir(fullfile(d, '*_20*.mat')); m = m(~[m.isdir]);
            ok = false(size(m));
            for k = 1:numel(m)
                try w = whos('-file', fullfile(m(k).folder, m(k).name)); ok(k) = all(ismember({'ts', 'exp_ID'}, {w.name})); catch, end
            end
            m = m(ok);
            if isempty(m), why = 'No session file (.mat with the Experiment ID) in this folder. Pick the session''s own folder.'; return; end
            [~, j] = max([m.datenum]); R.matPath = fullfile(m(j).folder, m(j).name);
            S = load(R.matPath, 'exp_ID', 'session_info');
            id = strtrim(char(string(S.exp_ID))); R.id = id;
            % SV, December 9, 2026: I changed
            % I = fcxd_parse_id(id);
            % to this:  (v1.7.8: a session recorded with "Folders from the ID" off says so in id_parts; read it that way)
            idf = true;
            try idf = logical(S.session_info.id_parts.idFolders); catch, end
            I = fcxd_parse_id(id, struct('idFolders', idf));
            %
            if ~I.ok, why = sprintf('The Experiment ID in the session file (%s) does not read: %s', id, I.message); return; end
            t = dir(fullfile(d, [id '_reward_data_*.txt']));
            if ~isempty(t), R.txtPath = fullfile(t(end).folder, t(end).name); end
            a = dir(fullfile(d, [id '_camera_*.avi']));
            % SV, November 19, 2026: I changed
            % if isempty(a), a = dir(fullfile(fileparts(d), 'og_large_vids', [id '_camera_*.avi'])); end
            % if isempty(a)
            %     v = dir(fullfile(d, [id '_camera_*_preprocessed.mp4']));
            %     if ~isempty(v), R.aviPath = fullfile(fileparts(d), 'og_large_vids', strrep(v(end).name, '_preprocessed.mp4', '.avi')); end
            % else
            % to this:  (v1.6.9: the experiment's og_raw_vids first, then the day's og_large_vids (sessions before v1.6.9);
            % a raw video not found anywhere = where the job puts it now, og_raw_vids)
            % SV, November 21, 2026: I changed
            % rawNew = fullfile(fileparts(fileparts(d)), FCXD_SVv1.RawDir);
            % if isempty(a), a = dir(fullfile(rawNew, [id '_camera_*.avi'])); end
            % if isempty(a), a = dir(fullfile(fileparts(d), FCXD_SVv1.OldRawDir, [id '_camera_*.avi'])); end
            % if isempty(a)
            %     v = dir(fullfile(d, [id '_camera_*_preprocessed.mp4']));
            %     if ~isempty(v), R.aviPath = fullfile(rawNew, strrep(v(end).name, '_preprocessed.mp4', '.avi')); end
            % to this:  (v1.7.3: og_large_vids\<experiment>_og_large_vids\<Day> first, then og_raw_vids (v1.6.9-v1.7.2),
            % then the day's og_large_vids (before v1.6.9); not found anywhere = where the job puts it now)
            [~, dn, de] = fileparts(fileparts(d));
            rawNew = FCXD_SVv1.largeVidDir(fileparts(fileparts(d)), [dn de]);
            if isempty(a), a = dir(fullfile(rawNew, [id '_camera_*.avi'])); end
            if isempty(a), a = dir(fullfile(fileparts(fileparts(d)), FCXD_SVv1.RawDir, [id '_camera_*.avi'])); end
            if isempty(a), a = dir(fullfile(fileparts(d), FCXD_SVv1.OldRawDir, [id '_camera_*.avi'])); end
            if isempty(a)
                v = dir(fullfile(d, [id '_camera_*_preprocessed.mp4']));
                if ~isempty(v), R.aviPath = fullfile(rawNew, strrep(v(end).name, '_preprocessed.mp4', '.avi')); end
            %
            else
            %
                [~, j] = max([a.datenum]); R.aviPath = fullfile(a(j).folder, a(j).name);
            end
            if isempty(R.aviPath), why = sprintf('%s has no camera video (no raw .avi, no .mp4).', id); return; end
            w = dir(fullfile(d, '*.wav')); R.wavFiles = fullfile({w.folder}, {w.name});
            if isfield(S, 'session_info') && isfield(S.session_info, 'frames_logged'), R.framesLogged = double(S.session_info.frames_logged); end
        end
        %

        % SV, November 11, 2026: I added
        function gb = videoNeedGB(minutes)
            % Disk space one session can need (GB). Raw Grayscale AVI from the
            % camera, F7 Mono8 1024 x 768 at 50 fps = 39.3 MB/s (a camera ROI only
            % makes it smaller), +10%, +2 GB for the .mp4 and its temp file, .mat,
            % .wav and .txt. About 68 GB for a Training session with every ITI at 150 s.
            gb = minutes * 60 * 1024 * 768 * 50 / 2^30 * 1.1 + 2;
        end
        %

        % SV, November 11, 2026: I added
        function s = groupWarning(I)
            % IDs without sham/tms are saved under <root>\<Day>\ and the Plot tab skips them
            % (its days come from sham_<Day> / tms_<Day> folders). '' = the ID has a group.
            s = '';
            % SV, November 12, 2026: I changed
            % if ~I.ok || any(strcmpi(char(I.group), {'sham', 'tms'})), return; end
            % to this:
            if ~I.ok || (isfield(I, 'isTest') && I.isTest) || any(strcmpi(char(I.group), {'sham', 'tms'})), return; end
            %
            ex = sprintf('%s_sham_%s_%s_%s', char(I.subject), char(I.day), char(I.initials), char(I.date));
            % SV, November 16, 2026: I changed
            % s = sprintf(['NO GROUP IN THE ID (sham / tms): the Plot tab will skip this session. ' ...
            %     'To include it, add the group, e.g. %s.'], ex);
            % to this:
            % (v1.6.6, Sam: "One group: all mice together": the Plot tab shows ungrouped Day folders as one group,
            % "All mice", unless the experiment also has sham_ / tms_ Day folders, then they are left out as before)
            s = sprintf(['No group in the ID (sham / tms): the Plot tab shows these mice as one group ("All mice"), ' ...
                'as long as this experiment has no sham_ / tms_ Day folders. For two groups, add the group, e.g. %s.'], ex);
            %
        end
        %

        % SV, November 12, 2026: I added
        % SV, November 12, 2026: I changed
        % function m = doneChecklist(s)
        % to this:
        % (v1.5.10: boxWait = true for a row "waiting to upload": "... <check> raw ... Box")
        % SV, December 8, 2026: I changed
        % function m = doneChecklist(s, boxWait)
        % %
        %     % finished video job (status from fcxd_job.ps1, v1.5.9+): the 4 steps, a check mark
        %     % if done, a dash if skipped. Sam's pick B: "<check> mp4 <check> 1822/1822 <check> raw <check> Box"
        %     ok = char(10003); no = char(8211);          % check mark, en dash (source stays ASCII)
        %     raw = no; if isfield(s, 'archived') && isequal(s.archived, true), raw = ok; end
        %     box = no; if isfield(s, 'copied') && isequal(s.copied, true), box = ok; end
        %     % SV, November 12, 2026: I added
        %     if nargin > 1 && boxWait, box = char(8230); end      % ellipsis: Box still to come
        %     %
        %     m = sprintf('%s mp4 %s %d/%d %s raw %s Box', ok, ok, s.framesOut, s.framesExpected, raw, box);
        % end
        % to this (v1.7.8, Sam: "i kind of forget hat these check marks are for and its not super clear", then "the things
        % i care about are whether the video was compressed, the info bar was added, and whether its uploaded to box, and
        % i guess raw archived too", pick B: labeled pills. The steps in words, separated by " . "; a done one starts with
        % a check mark, a skipped one with a dash, Box still to come with an ellipsis. The frame count leaves the row: a
        % job only finishes when every recorded frame is in the .mp4 (a mismatch fails it, raw kept), so "Compressed"
        % says it; a mismatch would still show "N of M frames". infoBar: true / false / NaN = not known (left out)):
        function m = doneChecklist(s, boxWait, infoBar)
            if nargin < 2, boxWait = false; end
            if nargin < 3, infoBar = NaN; end
            ok = char(10003); no = char(8211); dots = char(8230);   % check mark, en dash, ellipsis (source stays ASCII)
            parts = {[ok ' Compressed']};
            if isfield(s, 'framesOut') && isfield(s, 'framesExpected') && ~isequal(s.framesOut, s.framesExpected)
                parts = {sprintf('%s Compressed (%d of %d frames)', ok, s.framesOut, s.framesExpected)};
            end
            if isequal(infoBar, true), parts{end + 1} = [ok ' Info bar'];
            elseif isequal(infoBar, false), parts{end + 1} = [no ' No info bar'];
            end
            if isfield(s, 'archived') && isequal(s.archived, true), parts{end + 1} = [ok ' Raw archived'];
            else, parts{end + 1} = [no ' Raw not archived'];
            end
            if boxWait, parts{end + 1} = [dots ' Box'];
            elseif isfield(s, 'copied') && isequal(s.copied, true), parts{end + 1} = [ok ' On Box'];
            else, parts{end + 1} = [no ' Not on Box'];
            end
            m = strjoin(parts, [' ' char(183) ' ']);
        end

        function tf = jobInfoBar(jobFile)
            % (v1.7.8) did this video job add the info bar? From its job file: the Video setting when it was made
            % (fcxd_start_encode's compressMsg). NaN = not known (no job file, or it reused an existing .mp4)
            tf = NaN;
            try
                J = jsondecode(FCXD_SVv1.readJson(jobFile));
                if isfield(J, 'infoBar')
                    if ~isempty(J.infoBar), tf = logical(J.infoBar); end
                    return;
                end
                c = char(J.compressMsg);
                if startsWith(c, 'Using the existing'), return; end
                tf = ~contains(c, 'no info bar');
            catch
            end
        end

        function html = jobPills(msg, P)
            % (v1.7.8, pick B) a done job's steps as labeled pills: green = done, grey dashed = skipped, amber = waiting
            % (P.holdBox: the Box pill says Upload is on Hold)
            if nargin < 2, P = struct(); end
            esc = @(t) strrep(strrep(strrep(char(t), '&', '&amp;'), '<', '&lt;'), '>', '&gt;');
            parts = strtrim(strsplit(char(msg), char(183)));
            html = '';
            for k = 1:numel(parts)
                t = parts{k};
                if isempty(t), continue; end
                switch t(1)
                    case char(10003), sty = 'background-color:#e6f4ea;color:#1a7f37';
                    case char(8230)
                        sty = 'background-color:#fff4d6;color:#9a6700';
                        if isfield(P, 'holdBox') && P.holdBox, t = 'Box: Upload is on Hold'; end
                    otherwise, sty = 'background-color:#f3f4f6;color:#6b7280;border:1px dashed #b0b4ba';
                end
                html = [html sprintf('<span style="%s;padding:0px 7px;border-radius:9px">%s</span>&nbsp; ', sty, esc(t))]; %#ok<AGROW>
            end
        end

        % SV, November 12, 2026: I added
        function rgb = tagBitmap(txt, bg)
            % white bold text on colour bg, as an RGB uint8 picture (pasted into the crisp view)
            f = figure('Visible', 'off', 'Color', bg, 'Units', 'pixels', 'Position', [0 0 420 48], ...
                'InvertHardcopy', 'off', 'MenuBar', 'none', 'ToolBar', 'none');
            c = onCleanup(@() delete(f));
            ax = axes(f, 'Position', [0 0 1 1], 'Visible', 'off', 'XLim', [0 1], 'YLim', [0 1]);
            text(ax, 0.02, 0.5, txt, 'Color', [1 1 1], 'FontSize', 13, 'FontWeight', 'bold', ...
                'FontName', 'Segoe UI Symbol', 'VerticalAlignment', 'middle');
            im = print(f, '-RGBImage', '-r96');
            bgc = uint8(round(bg * 255));
            d = any(abs(double(im) - double(reshape(bgc, 1, 1, 3))) > 40, 3);
            cols = find(any(d, 1)); rows = find(any(d, 2));
            if isempty(cols), rgb = im(1:24, 1:60, :); return; end
            r = max(1, rows(1) - 5):min(size(im, 1), rows(end) + 5);
            k = max(1, cols(1) - 8):min(size(im, 2), cols(end) + 8);
            rgb = im(r, k, :);
            delete(c);
        end

        function f = goFile(statusPath, what)
            % "Compress now" / "Upload now" release file next to a job's status file (fcxd_job.ps1)
            f = regexprep(statusPath, '_status\.json$', ['_' what '.go']);
        end

        % SV, November 19, 2026: I added
        function r = driveRoot(p)
            % (v1.6.9) the top of the drive a path is on: 'D:\', or '\\server\share\'
            p = char(p); r = '';
            if numel(p) >= 2 && p(2) == ':', r = [upper(p(1)) ':' filesep]; return; end
            if startsWith(p, '\\')
                q = strsplit(p(3:end), '\');
                r = ['\\' strjoin(q(1:min(2, numel(q))), '\') '\'];
            end
        end

        function dest = moveToProposedTrash(src, what, why, trashRoot)
            % (v1.6.9, Sam's rule: never delete, move to a Proposed Trash at the top of that storage place; each batch its
            % own folder "YYYY-MM-DD <what>", the original folder name kept inside; MANIFEST.md a running log with the
            % status, date, who approved, original path, where it is now, files and size, why, who it is shared with;
            % a per-file list next to it) moves folder src there and writes both. trashRoot = where the Proposed Trash
            % folder goes ('' = the top of src's drive; the self-tests give their own test folder)
            if nargin < 4 || isempty(trashRoot), trashRoot = FCXD_SVv1.driveRoot(src); end
            src = char(src);
            if ~isfolder(src), error('fcxd:trash', 'Not a folder: %s', src); end
            pt = fullfile(trashRoot, 'Proposed Trash');
            if ~isfolder(pt), mkdir(pt); end
            stamp = datestr(now, 'yyyy-mm-dd');
            batchName = sprintf('%s %s', stamp, what);
            batch = fullfile(pt, batchName);
            if isfolder(batch), batchName = [batchName ' ' datestr(now, 'HHMMSS')]; batch = fullfile(pt, batchName); end
            L = dir(fullfile(src, '**', '*')); L = L(~[L.isdir]);
            nB = sum([L.bytes]);
            mkdir(batch);
            [~, n, e] = fileparts(src); dest = fullfile(batch, [n e]);
            [ok, msg] = movefile(src, dest);
            if ~ok
                try rmdir(batch); catch, end
                error('fcxd:trash', 'Could not move %s: %s', src, msg);
            end
            % the per-file list
            csvName = sprintf('MANIFEST file list - %s.csv', batchName);
            fid = fopen(fullfile(pt, csvName), 'w', 'n', 'UTF-8');
            fprintf(fid, 'original path,bytes,where a copy lives\n');
            for k = 1:numel(L)
                fprintf(fid, '"%s",%d,none\n', fullfile(L(k).folder, L(k).name), L(k).bytes);
            end
            fclose(fid);
            % the running log
            mf = fullfile(pt, 'MANIFEST.md'); isNew = ~isfile(mf);
            fid = fopen(mf, 'a', 'n', 'UTF-8');
            if isNew
                fprintf(fid, '# Proposed Trash on %s\n\nMoved here instead of being deleted. Sam looks and deletes them himself.\n', ...
                    FCXD_SVv1.driveRoot(pt));
            end
            fprintf(fid, ['\n## %s\n- Status: waiting for Sam\n- Moved: %s by FCXD_SVv1 (Sam pressed it in the app and ' ...
                'confirmed)\n- Original path: %s\n- Now: %s\n- %d files, %.2f GB\n- Why: %s\n- Shared with: nobody ' ...
                '(on this PC''s drive, never uploaded)\n- File list: %s\n'], batchName, datestr(now, 'yyyy-mm-dd HH:MM'), ...
                src, dest, numel(L), nB / 1e9, why, csvName);
            fclose(fid);
        end
        %

        function c = runTagColor(tag)
            % Run panel state tag colours (pick C)
            switch tag
                case 'Recording', c = [0.80 0.15 0.15];
                case 'Complete',  c = [0.13 0.55 0.27];
                case {'Stopped', 'Stopping'}, c = [0.85 0.55 0.05];
                case 'Error',     c = [0.55 0.05 0.05];
                otherwise,        c = [0.45 0.45 0.45];    % Ready
            end
        end

        function [tag, summ, warn] = finalStatus(R, L, camOn, rewOn)
            % the Run panel line when a session ends: final counts (never "0 frames")
            warn = false;
            mm = @(t) sprintf('%d:%02d', floor(t / 60), floor(mod(t, 60)));
            parts = {mm(L.elapsed)};
            if camOn && ~isempty(R.aviPath)
                if R.framesLogged == R.framesAcquired
                    parts{end+1} = sprintf('%d frames %s', R.framesAcquired, char(10003));
                else
                    parts{end+1} = sprintf('%d frames, %d written', R.framesAcquired, R.framesLogged); warn = true;
                end
            end
            if rewOn, parts{end+1} = sprintf('%d rewards', L.rewards); end
            summ = strjoin(parts, [' ' char(183) ' ']);
            if R.ok
                tag = 'Complete';
            elseif R.aborted
                tag = 'Stopped';
            else
                tag = 'Error'; warn = true;
                e = R.errorMessage; if numel(e) > 90, e = [e(1:87) '...']; end
                summ = e;
            end
        end
        %

        function c = videoNumItems(field)
            % presets in the Quality (CRF) / Read limit dropdowns (defaults: CRF 24, read limit 1.5)
            if strcmp(field, 'crf')
                c = {'18 (sharper, bigger file)', '21', '24 (default)', '28 (smaller file)'};
            else
                c = {'0 (no limit)', '1x', '1.5x (default)', '2x', '3x'};
            end
        end

        function t = videoNumText(field, v)
            % the preset that shows value v, or the number itself (a typed value)
            c = FCXD_SVv1.videoNumItems(field);
            n = cellfun(@(s) sscanf(s, '%f', 1), c);
            k = find(abs(n - v) < 1e-9, 1);
            if ~isempty(k), t = c{k};
            elseif strcmp(field, 'crf'), t = sprintf('%g', v);
            else, t = sprintf('%gx', v);
            end
        end

        function s = joinGroups(groups)
            % groups = cell of cells of lines: one line each, a blank line between groups
            % (empty groups left out). Start and Session finished boxes (Sam's pick A).
            groups = groups(~cellfun(@isempty, groups));
            s = strjoin(cellfun(@(g) strjoin(g, newline), groups, 'UniformOutput', false), [newline newline]);
        end
        %

        function m = friendlyCamera(e)
            % camera errors in plain words
            s = e.message; l = lower(s);
            if contains(l, 'videoinput') && (contains(l, 'undefined') || contains(l, 'unrecognized'))
                m = 'Camera: the Image Acquisition Toolbox is missing. Press "Setup check" in the Rig panel.';
            % SV, December 10, 2026: I changed
            % elseif contains(l, 'adaptorname') || (contains(l, 'pointgrey') && contains(l, 'adaptor'))
            %     m = 'Camera: the Point Grey camera package is missing. Press "Setup check" in the Rig panel.';
            % elseif contains(l, 'no devices') || contains(l, 'device id') || contains(l, 'deviceid')
            %     m = ['Camera: no camera found. Check its USB cable, close FlyCap2 or any other program ' ...
            %         'using the camera, then try again.'];
            % to this:
            % (v1.7.9, 5th Flr 2026-12-10: with the camera unplugged MATLAB says "There are no devices installed for the
            % specified ADAPTORNAME", and the word ADAPTORNAME made the app blame the package. "No devices" goes first)
            elseif contains(l, 'no devices') || contains(l, 'device id') || contains(l, 'deviceid')
                m = ['Camera: no camera found. Check its USB cable, close FlyCap2 or any other program ' ...
                    'using the camera, then try again.'];
            elseif contains(l, 'adaptorname') || (contains(l, 'pointgrey') && contains(l, 'adaptor'))
                m = 'Camera: the Point Grey camera package is missing. Press "Setup check" in the Rig panel.';
            %
            else
                m = ['Camera: ' s '  (Check the camera''s USB cable and close other programs using it.)'];
            end
        end

        % SV, November 20, 2026: I removed the Analyze tab's static helpers (v1.7.0): anFindSessions, anIsSession,
        % anListDirs, anSessionStatus (95 lines). Unchanged copy: lines 10270-10364 of
        %   Materials & Methods\PMA Software\FCXD Pipeline\FCXD_Plot_SVv1\dev\v170\removed_from_v1.6.9\FCXD_SVv1 (v1.6.9).m
        %

        % SV, November 12, 2026: I added
        % SV, November 16, 2026: I added
        function tf = sameOrInside(a, b)
            % (v1.6.5) folder a is folder b or inside it (case and trailing \ ignored); '' = false
            tf = false;
            a = strtrim(char(a)); b = strtrim(char(b));
            if isempty(a) || isempty(b), return; end
            na = lower(regexprep(strrep(a, '/', '\'), '\\+$', '')); nb = lower(regexprep(strrep(b, '/', '\'), '\\+$', ''));
            tf = strcmp(na, nb) || startsWith(na, [nb '\']);
        end

        function dd = endsInDay(folders, I)
            % (v1.6.5) {label, day folder} when Record to or Copy to Box already ends in the ID's <group>_<Day> or <Day>
            dd = {};
            if ~isstruct(I) || ~isfield(I, 'ok') || ~I.ok || isempty(I.day), return; end
            want = lower(I.day); if isfield(I, 'condition') && ~isempty(I.condition), want = {lower(I.condition), lower(I.day)}; end
            labels = {'Record to', 'Copy to Box'};
            for k = 1:numel(folders)
                f = strtrim(char(folders{k}));
                if isempty(f), continue; end
                [~, last] = fileparts(regexprep(f, '[\\/]+$', ''));
                if any(strcmpi(last, cellstr(want))), dd = {labels{k}, last}; return; end
            end
        end
        %

        % SV, November 20, 2026: I removed roiText and organizeHelpText (Analyze tab only; v1.7.0). Unchanged copy:
        % lines 10391-10414 of Materials & Methods\PMA Software\FCXD Pipeline\FCXD_Plot_SVv1\dev\v170\removed_from_v1.6.9\FCXD_SVv1 (v1.6.9).m
        %
        %

        function h = roiDraw(ax, shape, par, col, name, ia)
            % shape: 'rectangle' | 'ellipse' | 'polygon'; par empty = user draws it now
            args = {'Color', col, 'Label', name};
            switch shape
                case 'rectangle'
                    if isempty(par)
                        h = drawrectangle(ax, args{:});
                    else
                        h = drawrectangle(ax, 'Position', par, args{:}, 'InteractionsAllowed', ia);
                    end
                case 'ellipse'
                    if isempty(par)
                        h = drawellipse(ax, args{:});
                    else
                        h = drawellipse(ax, 'Center', par(1:2), 'SemiAxes', par(3:4), ...
                            'RotationAngle', par(5), args{:}, 'InteractionsAllowed', ia);
                    end
                otherwise
                    if isempty(par)
                        h = drawpolygon(ax, args{:});
                    else
                        h = drawpolygon(ax, 'Position', par, args{:}, 'InteractionsAllowed', ia);
                    end
            end
        end

        function [par, v] = roiRead(shape, h)
            % shape parameters + outline vertices (Nx2 [x y]) of an ROI object
            switch shape
                case 'rectangle'
                    par = h.Position;
                    v = [par(1) par(2); par(1)+par(3) par(2); par(1)+par(3) par(2)+par(4); par(1) par(2)+par(4)];
                case 'ellipse'
                    par = [h.Center, h.SemiAxes, h.RotationAngle];
                    v = [];
                    try v = h.Vertices; catch, end
                    if isempty(v) || size(v, 1) < 8
                        v = FCXD_SVv1.ellipseVerts(par);
                    else
                        v = v(round(linspace(1, size(v, 1), 73)), :);   % ~72 points is plenty
                        v = v(1:end-1, :);
                    end
                otherwise
                    par = h.Position;
                    v = par;
            end
        end

        function v = ellipseVerts(par)
            % 72-point outline; RotationAngle is counter-clockwise on screen (y points down)
            t = (0:71)' / 72 * 2 * pi;
            th = -par(5) * pi / 180;
            xy = [par(3) * cos(t), par(4) * sin(t)];
            Rm = [cos(th) -sin(th); sin(th) cos(th)];
            v = (Rm * xy')' + par(1:2);
        end

        function par = roiScale(shape, par, s)
            switch shape
                case 'rectangle', par = par .* [s s];
                case 'ellipse',   par = [par(1:2) .* s, par(3:4) .* s, par(5)];
                otherwise,        par = par .* s;
            end
        end

        function s = roiHowTo(shape, name)
            switch shape
                case 'rectangle', s = ['Drag a box for "' name '".'];
                case 'ellipse',   s = ['Drag an oval for "' name '"; stretch / rotate it after.'];
                otherwise,        s = ['Click the corners of "' name '", double-click to finish.'];
            end
        end

        function ports = listPorts(simulate)
            ports = {};
            try
                ports = cellstr(serialportlist("all"));
            catch
            end
            if simulate
                ports = union(ports, {'SIM1', 'SIM2'}, 'stable');
            end
            if isempty(ports), ports = {'COM7', 'COM8'}; end
            ports = ports(:)';
        end

        function txt = readJson(p)
            txt = fileread(p);
            if ~isempty(txt) && txt(1) == char(65279), txt = txt(2:end); end   % BOM
        end

        function f = progressFrame(progressPath)
            f = 0;
            if ~isfile(progressPath), return; end
            try
                txt = fileread(progressPath);
                tok = regexp(txt, 'frame=(\d+)', 'tokens');
                if ~isempty(tok), f = str2double(tok{end}{1}); end
            catch
            end
        end
    end
end

% =====================================================================
function place(h, row, cols)
h.Layout.Row = row;
h.Layout.Column = cols;
end

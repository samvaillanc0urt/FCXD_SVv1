classdef FCXD_Plot_SVv1 < handle
    % FCXD_PLOT_SVV1  The Plot add-on for FCXD_SVv1: behaviour plots from the Run tab's live QuickTrack data.
    %
    %   FCXD_Plot_SVv1                      opens on its own, in its own window
    %   FCXD_Plot_SVv1(root)                same, and opens an experiment folder
    %   p = FCXD_Plot_SVv1.attach(host, info)   used by FCXD_SVv1 (v1.7.0+): fills the Plot tab's panel
    %
    % A separate add-on with its own VERSION, installer and GUID, so it can get new versions on its own and be
    % shared or left out (Sam, 2026-11-19: "unless you install this feature, you won't have it on FCXD_SVv1").
    % FCXD_SVv1 finds it with fcxd_find_addon and shows a Plot tab only when it is installed.
    %
    % Contract with the core app (API 1):
    %   info.dataDir    folder to open first (the core's data root / experiment), may be ''
    %   info.coreVersion   FCXD_SVv1.VERSION
    %   info.isBusy     @() true while recording (the add-on then computes nothing)
    %   info.say        @(msg) write a line to the core's log
    %   p.onShown(), p.onHidden(), p.openRoot(folder), delete(p)
    %
    % Status 2026-11-19: engine (+fplot) built and tested on real data; the window is a placeholder until Sam
    % picks a layout (mock-ups A/B/C in Graphics\Explainers - FCXD Plot). Hand-off:
    % My Projects\FCXD Pipeline\FCXD_Plot_SVv1\HANDOFF.md (since 2026-11-29 in Materials & Methods\PMA Software\FCXD Pipeline)
    % Status 2026-11-20: Sam: "All of these versions of the data should be available to plot ... can also select
    % all and show the plot from image C". One tab holds all three: Day = one day -> A (one zone) or B (Every
    % zone); Day = All days -> C (one zone) or B across days (Every zone). Drawing: fplot.view_data +
    % fplot.draw_view. For tests: p.setView('id', 'freezing', 'day', 'All days', 'bins', 'three', 'zone', '*').
    % Status 2026-11-20 (release 1.0.0): the layout above was then settled with Sam the same day: Calculate only on
    % click, zones Platform | Reward | All zones (no every-zone grid), groups and colour menus, his epoch icons, a vector
    % PDF. The rules: FCXD_Plot_SVv1_GUIDE_FOR_CLAUDE.md in this folder.
    % SV, November 26, 2026: I added
    % FCXD_Plot_SVv1.0.2: every view calculated since the folder was read is remembered (obj.Views); going back to
    % its choices shows it again at once, no Calculate (Sam: "i already calculated it so that plot should just
    % repopulate without having to recalculate"). Reading the folder again, or new sessions, forgets them.
    % "How it's calculated" opens its own window (Sam's pick A) with fplot.explain's sections for the plots shown.
    %
    % SV, November 29, 2026: I added
    % FCXD_Plot_SVv1.0.3: a day none of whose sessions can be read (Fib.PMA HabD1-3, rig files from the old FCXD app
    % with no cueframes or NumFrames) is left out of the plots and the note says so, instead of stopping Calculate for
    % every day. Notes gives each session's reason (fplot.read_session's second output).
    % The Day menu became a Days panel on the left, above Mice (Sam: "i want the day dropdown menu to be check boxes
    % to i can select as many or as few as i want to plot"; his pick A of three mock-ups): a box per day and Hab /
    % Conflict / All / None buttons; Sel.days = the ticked days, Sel.day = their name.
    % Also (Sam, the same day, "put all the changes on one new release"): the (#/min) items; "Silent tones during
    % habituation" and the Hab baseline band (Days panel); Y max (Behavior panel); Fib.PMA_1 = Fib.PMA_01; each mouse
    % its own line style with a key in the Mice panel, a click highlights one (his "combine them" of B and C).
    % Hand-off since 2026-11-29: Materials & Methods\PMA Software\FCXD Pipeline\FCXD_Plot_SVv1\HANDOFF.md
    %
    % SV, December 2, 2026: I added
    % FCXD_Plot_SVv1.1.0: photometry (Sam: "start thinking about how we will layer fiber photometry data on top of this
    % behavior data", then "Yes, look B"). A Behavior | Photometry switch in the top bar; the Photometry view (+fphot,
    % fphot.View) shares the folder, Days, Mice and group colours. It finds the TDT recordings in the experiment folder,
    % pairs each with its session (same mouse, started within 15 min), lines the clocks up on the tone marks, and uses
    % Sam's own maths (fit405toSignal, getBehaviorEvents, calc_zall, calculateAUCFromTraceMatrix; dev\check_phot_engine
    % checks them bit for bit). Plan and mock-ups: FCXD_Plot_SVv1\notes\Photometry in Plot - plan (2026-12-02).md.
    %

    properties (Constant)
        % SV, November 20, 2026: I changed
        % VERSION = '1.0.0 (in progress)'
        % to this:  (the release build; Sam: "Yes, build and release")
        % SV, November 21, 2026: I changed
        % VERSION = '1.0.0 (2026-11-20)'
        % to this (FCXD_Plot_SVv1.0.1: Day groups, Calculate's progress bar + Stop, Sam's version naming):
        % SV, November 21, 2026: I changed
        % VERSION = '1.0.1 (in progress)'
        % to this (the release build; Sam: "Release it"):
        % SV, November 26, 2026: I changed
        % VERSION = '1.0.1 (2026-11-21)'
        % to this (FCXD_Plot_SVv1.0.2: Shocks avoided counted on the Run tab's windows, Retr = tone start + 28-30 s):
        % SV, November 26, 2026: I changed
        % VERSION = '1.0.2 (in progress)'
        % to this (the release build, beside core v1.7.4; Sam: "yes, as soon as you've gone through and updated the
        % quicktracking"):
        % SV, November 29, 2026: I changed
        % VERSION = '1.0.2 (2026-11-26)'
        % to this (FCXD_Plot_SVv1.0.3: a day with no readable session is left out instead of stopping Calculate; the
        % Day check boxes Sam asked for, once he picks a mock-up):
        % SV, November 29, 2026: I changed
        % VERSION = '1.0.3 (in progress)'
        % to this (the release build; Sam: "Release + Cajal"):
        % SV, November 29, 2026: I changed
        % VERSION = '1.0.3 (2026-11-29)'
        % to this (not released after all; Sam: "put all the changes on one new release", so 1.0.3 also gets the
        % silent-tones box, the (#/min) items, the baseline band and Y max):
        % SV, November 29, 2026: I changed
        % VERSION = '1.0.3 (in progress)'
        % to this (the release build with everything; Sam: "Release + Cajal" when all checks pass):
        % SV, November 30, 2026: I changed
        % VERSION = '1.0.3 (2026-11-29)'
        % to this (FCXD_Plot_SVv1.0.4: the zone buttons per behavior, 8 behaviors All zones only, Sam's look A):
        % SV, November 30, 2026: I changed
        % VERSION = '1.0.4 (in progress)'
        % to this (the release build; Sam: "Release + Cajal"):
        % SV, December 2, 2026: I changed
        % VERSION = '1.0.4 (2026-11-30)'
        % to this (FCXD_Plot_SVv1.1.0: the Photometry view, Plot > Behavior | Photometry; Sam: "Yes, look B"):
        % SV, December 2, 2026: I changed
        % VERSION = '1.1.0 (in progress)'
        % to this (the release build; Sam: "Release + Cajal"):
        % SV, December 3, 2026: I changed
        % VERSION = '1.1.0 (2026-12-02)'
        % to this (Sam's epoch icons on the Photometry rows, not released yet):
        % SV, December 3, 2026: I changed
        % VERSION = '1.1.1 (in progress)'
        % to this (Sam: "Release + both", Cajal and Rm C):
        % SV, December 3, 2026: I changed
        % VERSION = '1.1.1 (2026-12-03)'
        % to this (Show each mouse ticked at the start in the Photometry view; not released):
        % SV, December 4, 2026: I changed
        % VERSION = '1.1.2 (in progress)'
        % to this (Sam: "release everything to cajal and Rm C"):
        % SV, December 4, 2026: I changed
        % VERSION = '1.1.2 (2026-12-04)'
        % to this (Hab only = tone + ITI pooled, the day names under the axis, the folder help; not released):
        % SV, December 5, 2026: I changed
        % VERSION = '1.1.3 (in progress)'
        % to this (Sam: "Yes, release", 1.1.3 with TMS, to Cajal and Rm C):
        % SV, December 5, 2026: I changed
        % VERSION = '1.1.3 (2026-12-05)'
        % to this (Sam's ratio plots in the Behavior view, Reward - Platform and Reward tone - ITI; not released):
        % SV, December 5, 2026: I changed
        % VERSION = '1.1.4 (in progress)'
        % to this (Sam: "Yes, release. and to Rm C"):
        % SV, December 5, 2026: I changed
        % VERSION = '1.1.4 (2026-12-05)'
        % to this (Open folder bar, hover paths, TMS-day folders, DeepLabCut, old-app sessions, icon C; Sam: "Yes,
        % release 1.2.0 to cajal and Rm C", "not 5th"):
        % SV, December 7, 2026: I changed
        % VERSION = '1.2.0 (2026-12-05)'
        % to this (TMS: Sam's own Whole session baseline, each session's own AUC panel, the two-lane strips with words
        % inside, new TMS train defaults, the Days panel folded away, icon 32 bigger; Sam: "Yes, do all these things"):
        % SV, December 7, 2026: I changed
        % VERSION = '1.3.0 (2026-12-07)'
        % to this (Whole session: Sam's default baseline -70 to -10 s, the x axis to 11 min, the events' strip look;
        % the folder template with the TMS day and DeepLabCut; the APPS entry opens FCXD_SVv1 on Plot):
        % SV, December 7, 2026: I changed
        % VERSION = '1.3.1 (2026-12-07)'
        % to this (each mouse's group from the TMS day, else its first conflict day, in every view, and a mismatch
        % reported; Sam's pick B):
        % SV, December 7, 2026: I changed
        % VERSION = '1.3.2 (2026-12-07)'
        % to this (FCXD_Plot_SVv1.4.0: TMS Binned and First 10 trains, the Measure menu, Sam's picks A and T2):
        % SV, December 8, 2026: I changed
        % VERSION = '1.4.0 (in progress)'
        % to this (Sam: "give Rm C and Cajal the most recent plot with the new TMS metrics. just not 5th or github"):
        % SV, December 9, 2026: I changed
        % VERSION = '1.4.0 (2026-12-08)'
        % to this (FCXD_Plot_SVv1.5.0: free day tags such as OFT and tms_EZM, Sam to the 5th thread: "free day tags"):
        % SV, December 10, 2026: I changed
        % VERSION = '1.5.0 (in progress)'
        % to this (Sam: "Yes, release", to Cajal, 5th and Rm C):
        % SV, December 10, 2026: I changed
        % VERSION = '1.5.0 (2026-12-10)'
        % to this (Sam: lighter gray and pulse lines in First 10 trains, "TMS train binned" with pulse lines):
        % SV, December 17, 2026: I changed
        % VERSION = '1.5.1 (in progress)'
        % to this (Sam: "Yes, release", for the 12-16 work: the tone-onset Shock menu, the tone and shock lines on
        % every tone-aligned panel, Avoidance vs reward with pickable axes, the paired bar labels with the day on top,
        % Tone vs ITI both zones, and the preference index beside every paired row with a pooled habituation bar):
        % SV, December 17, 2026: I changed
        % VERSION = '1.5.1 (2026-12-17)'
        % to this (Sam, in the Rm C thread after seeing 1.5.1: drop "both zones" from the title and take the two pages
        % it replaced out of the menu):
        % SV, December 17, 2026: I changed
        % VERSION = '1.5.2 (in progress)'
        % to this (Sam: "Yes, release", for the three asks he typed in the Rm C thread: the Tone vs ITI rename with the
        % two pages it replaced off the menu, the pooled habituation window marked on Platform vs reward, and one
        % identical right-hand plot on all four preference pages)
        % SV, December 17, 2026: I changed
        % VERSION = '1.5.2 (2026-12-17)'
        % to this (Sam, in the Rm C thread at 14:10-14:20: a colour menu for Sham and every control group, a
        % normalization switch to the Hab baseline, and a new look for habituation days on Tone preference):
        % SV, December 17, 2026: I changed
        % VERSION = '1.5.3 (in progress)'
        % to this (Sam, through the Rm C thread: "release 1.5.3 when it's done")
        % SV, December 17, 2026: I changed
        % VERSION = '1.5.3 (2026-12-17)'
        % to this. 1.5.3 is released and this source has moved on (the bin buttons, the timecourse renames, the
        % toolbar fix), so it must not read as a release: the core's T31 tests whatever add-on source sits beside it
        % UNLESS the version says "in progress", and it caught my ToggleButton bug only because this line still
        % claimed to be 1.5.3. Bump it the moment a release is frozen, not when the next one is ready.
        % SV, December 17, 2026: I changed
        % VERSION = '1.5.4 (in progress)'
        % to this (Sam: "Yes, release it", for the bin picker, the two timecourse renames and the toolbar fix)
        VERSION = '1.5.4 (2026-12-17)'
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
        %
        %
        %
        %
        %
        %
        %
        %
        API = 1                     % bump only when the contract above changes; the core checks it
        GUID = 'b3fe1eac-fed7-4e68-affd-ac3a27337189'    % installer id: never change
    end

    properties
        Root = ''                   % experiment folder shown
        E = []                      % fplot.load_experiment result
        Tracking = 'quicktrack'     % SV, December 5, 2026: I added (1.2.0: 'quicktrack' or 'dlc', kept per experiment in SettingsDir\tracking.json)
        Info = struct()             % from the core (empty when standalone)
        % SV, November 20, 2026: I added
        % SV, November 29, 2026: I changed
        % Sel = struct('id', 'freezing', 'day', '', 'bins', 'three', 'zone', '', 'showMice', true, ...
        %     'showTable', false)     % what is shown
        % to this (+ days, the ticked days of Sam's Days panel; day is now their name: All days, a group, one day,
        % or the list):
        % SV, November 29, 2026: I changed
        % Sel = struct('id', 'freezing', 'day', '', 'days', {{}}, 'bins', 'three', 'zone', '', 'showMice', true, ...
        %     'showTable', false)     % what is shown
        % to this (+ silentHab, "Silent tones during habituation", and habBand, the Hab baseline band: both ticked by
        % default, Sam 2026-11-29):
        % SV, December 16, 2026: I changed
        % Sel = struct('id', 'freezing', 'day', '', 'days', {{}}, 'bins', 'three', 'zone', '', 'showMice', true, ...
        %     'showTable', false, 'silentHab', true, 'habBand', true)     % what is shown
        % to this (+ xAxis and yAxis, Avoidance vs reward's two menus, fplot.axis_list ids; Sam: "can i chose what to
        % plot on each axis?"):
        % SV, December 17, 2026: I changed
        % Sel = struct(..., 'silentHab', true, 'habBand', true, 'xAxis', 'reward_iti', 'yAxis', 'avoided')
        % to this (+ normHab, Sam's "Normalize conflict days to habituation", OFF by default so nothing he looks at
        % today changes until he ticks it)
        Sel = struct('id', 'freezing', 'day', '', 'days', {{}}, 'bins', 'three', 'zone', '', 'showMice', true, ...
            'showTable', false, 'silentHab', true, 'habBand', true, 'normHab', false, ...
            'binPick', [true false false], ...
            'xAxis', 'reward_iti', 'yAxis', 'avoided')   % SV, December 17, 2026: + binPick, default tones 1-3
        %
        %
        %
        %
        V = []                      % last fplot.view_data result (what is drawn)
        %
        % SV, November 20, 2026: I added (Sam picks each experimental group's colour; kept by group name)
        GroupColours = []           % containers.Map, group name (lower case) -> palette colour name (loadColours)
        SettingsDir = fullfile(getenv('USERPROFILE'), 'Documents', 'MATLAB', 'FCXD_Plot_SVv1')   % survives reinstalls
        IconColour = 'Cajal Brown'  % accent colour of Sam's epoch icons on the rows (a palette name), Sam 2026-11-20
        %
        % SV, November 29, 2026: I added (Sam: a "Y max" box, one top for every axis, remembered per behavior)
        YMax = []                   % containers.Map, behavior id -> Y max (none = automatic); SettingsDir\y_max.json
        % SV, December 17, 2026: I added (Sam: "the right hand plots should correspond to the left hand plots, so when
        % i select a bin in that tab, that should apply to the right hand plots on that tab. other tabs may select
        % different bins so the right and left plots in those tabs should align to that selected bin in that tab". So
        % the pick belongs to the tab, not to the app: each behavior keeps its own, and both of a tab's plots use it)
        BinPicks = []               % containers.Map, behavior id -> logical over the bins
        Highlight = ''              % the clicked mouse ('' = none), Sam's "combine them" (B + C), 2026-11-29
        MouseOrder = {}             % the mice in the Mice panel's order: each one's style (fplot.mouse_style)
        %
        % SV, November 30, 2026: I added (a behavior locked to All zones doesn't lose Sam's zone: the next behavior
        % that allows zones goes back to it; zoneRule)
        ZonePick = ''               % the zone Sam last clicked ('' = All zones, 'platform', 'reward')
        ZonePlace = ''              % the last Platform or Reward he clicked (for behaviors that need a zone)
        %
        % SV, December 2, 2026: I added (FCXD_Plot_SVv1.1.0, photometry; Sam: "Yes, look B", a second view inside
        % Plot that shares the folder, Days, Mice and group colours)
        Mode = 'behavior'           % 'behavior' or 'photometry' (the switch in the top bar)
        Phot = []                   % fphot.View, the Photometry view
        %
    end

    properties (SetAccess = private)
        Fig = []                    % own window (standalone) or the core's figure
        Host = []                   % panel the add-on draws into
        OwnsFigure = false
        U = struct()                % ui handles
        % SV, November 20, 2026: I added
        Cache = []                  % containers.Map of per-tone values (fplot.view_data); emptied when a folder opens
        % SV, November 26, 2026: I added
        Views = []                  % containers.Map, viewKey -> every V calculated since the folder was read
        InfoFig = []                % the "How it's calculated" window (Sam's pick A, 2026-11-26), [] when closed
        %
        H = []                      % fplot.draw_view handles
        TableKeys = zeros(0, 3)     % rows of the "numbers for" menu: [zone row, period, 1 = bins / 2 = per day]
        Stamp = ''                  % fplot.data_stamp of Root when it was read (new sessions -> read again on show)
        %
        % SV, November 21, 2026: I added (Calculate's progress bar and Stop; Sam: "a loading bar so i can see progress,
        % and ... the step that is happening could appear near the loading bar so if it gets stuck i can see which step")
        Calculating = false         % true while Calculate runs (other choices wait, Open folder waits, Stop works)
        StopAsked = false           % Stop clicked (or a recording started): Calculate ends at the next session/panel
        StopWhy = ''                % '' (Stop clicked) or why it stopped on its own
        StaleWhileCalc = false      % a mouse box changed while Calculate ran: Calculate stays lit afterwards
        StepNo = 0                  % the step shown now (1-4) and what it does, e.g. 'Reading TrainD2, Fib.PMA_03'
        StepWhat = ''
        ProgressLog = {}            % every step line shown during the last Calculate (for checks and for a stuck run)
        %
    end

    properties (Hidden)
        StopAtStep = 0              % SV, November 21, 2026: checks only: act as if Stop is clicked when this step starts
        SlowFolderSec = 2           % SV, December 5, 2026: Open folder's grey "Box is fetching" line after a Day folder this slow (checks set -1)
        DaysHidden = false          % SV, December 7, 2026: I added (the Days panel folds away while a TMS event is shown)
        GroupBad = cell(0, 1)       % SV, December 7, 2026: I added (fplot.apply_groups' mismatch lines for the folder shown)
    end

    methods (Static)
        function p = attach(host, info)
            % Fill the core app's Plot tab panel. info: see the class help.
            if nargin < 2, info = struct(); end
            p = FCXD_Plot_SVv1('__attach__', host, info);
        end

        function [ok, why] = compatible(coreApi)
            % The core calls this before attach: same API number = compatible.
            ok = isequal(coreApi, FCXD_Plot_SVv1.API);
            why = '';
            if ~ok
                % SV, November 21, 2026: I changed
                % why = sprintf(['This Plot add-on (%s) speaks API %d, FCXD_SVv1 speaks API %d. ' ...
                %     'Install matching versions of both.'], FCXD_Plot_SVv1.VERSION, FCXD_Plot_SVv1.API, coreApi);
                % to this (Sam's version name):
                why = sprintf(['This Plot add-on (%s) speaks API %d, FCXD_SVv1 speaks API %d. ' ...
                    'Install matching versions of both.'], FCXD_Plot_SVv1.versionName(), FCXD_Plot_SVv1.API, coreApi);
                %
            end
        end

        % SV, November 21, 2026: I added
        function s = versionName()
            % Sam's version name, the version joined to the app name: FCXD_Plot_SVv1.0.1 (Sam, 2026-11-20:
            % "FCXD_Plot_SVv1.0.0 this is the version info that should show up in the module")
            s = ['FCXD_Plot_SVv' strtok(FCXD_Plot_SVv1.VERSION)];
        end

        function [names, members] = dayGroups(days)
            % the Day menu's groups (Sam, 2026-11-21: "options for all habituation days and all conflict days
            % (training & retrieval)"): Hab* days; Train* + Retr* days (not Test or Ext). A group with no day is left out.
            % SV, December 9, 2026: I changed
            % hab = days(startsWith(lower(days), 'hab'));
            % con = days(startsWith(lower(days), {'train', 'retr'}));
            % to this (FCXD_Plot_SVv1.5.0: FCXD days only, fplot.day_kind, so a free day tag such as RetrOFT is in
            % neither group):
            kinds = cellfun(@fplot.day_kind, days, 'UniformOutput', false);
            hab = days(strcmp(kinds, 'hab'));
            con = days(ismember(kinds, {'train', 'retr'}));
            %
            names = {'All habituation days', 'All conflict days'};
            members = {hab, con};
            keep = ~cellfun(@isempty, members);
            names = names(keep);
            members = members(keep);
        end
        %

        % SV, December 4, 2026: I added the three functions below (Sam, 2026-12-04: "the same path instructions stuff i
        % just did in run, we need that here in plot so people understand which folder to point this app at": the Run
        % tab's folder template, Sam's pick E1 there, and its "?" beside Copy to Box)
        function s = folderHelpText()
            % the "?" after Open folder: its hover text and its message box
            % SV, December 5, 2026: I changed
            % s = ['Open folder... wants the experiment folder, the top one that holds the Day folders. FCXD makes ' ...
            %     'this layout under it. One folder per day (condition_day, e.g. tms_TrainD1 or HabD2), one folder ' ...
            %     'per session inside it (named with the whole Experiment ID), and a QuickTrack folder in each session ' ...
            %     '(the live track the Behavior view reads). For the Photometry view, drop each TDT recording into its ' ...
            %     'Day folder, next to the session folders. Any name works.'];
            % to this (+ the TMS day folder, Photometry's TMS events):
            % SV, December 7, 2026: I changed
            % s = ['Open folder... wants the experiment folder, the top one that holds the Day folders. FCXD makes ' ...
            %     'this layout under it. One folder per day (condition_day, e.g. tms_TrainD1 or HabD2), one folder ' ...
            %     'per session inside it (named with the whole Experiment ID), and a QuickTrack folder in each session ' ...
            %     '(the live track the Behavior view reads). For the Photometry view, drop each TDT recording into its ' ...
            %     'Day folder, next to the session folders. Any name works. For the TMS events, make a folder whose ' ...
            %     'name starts with TMS (e.g. TMS or TmsD1) next to the Day folders and drop the TMS day''s TDT ' ...
            %     'recordings straight into it.'];
            % to this (TMS anywhere in the name and the Tms1 / Sham10 folders, DeepLabCut's two places; all since 1.2.0):
            % SV, December 9, 2026: I changed
            % s = ['Open folder... wants the experiment folder, the top one that holds the Day folders. FCXD makes ' ...
            %     'this layout under it. One folder per day (condition_day, e.g. tms_TrainD1 or HabD2), one folder ' ...
            %     'per session inside it (named with the whole Experiment ID), and a QuickTrack folder in each session ' ...
            %     '(the live track the Behavior view reads). For the Photometry view, drop each TDT recording into its ' ...
            %     'Day folder, next to the session folders. Any name works. For the TMS events, make a folder with TMS ' ...
            %     'in its name (e.g. TMS or TmsD1) next to the Day folders and drop the TMS day''s TDT recordings into ' ...
            %     'it, straight in or in folders named Tms1, Tms10, Sham1, Sham10 (session and group come from those ' ...
            %     'names). For DeepLabCut instead of QuickTrack, put each session''s DLC .csv next to its video, or all ' ...
            %     'of them in a DLC Data folder next to the Day folders.'];
            % to this (FCXD_Plot_SVv1.5.0: your own day tags such as OFT, and sessions saved with Folders from the ID
            % off, which sit straight in Record to):
            s = ['Open folder... wants the experiment folder, the top one that holds the Day folders. FCXD makes ' ...
                'this layout under it. One folder per day (condition_day, e.g. tms_TrainD1, HabD2, or your own day ' ...
                'tag such as OFT or tms_EZM), one folder per session inside it (named with the whole Experiment ID), ' ...
                'and a QuickTrack folder in each session (the live track the Behavior view reads). For the Photometry ' ...
                'view, drop each TDT recording into its Day folder, next to the session folders. Any name works. For ' ...
                'the TMS events, make a folder with TMS in its name (e.g. TMS or TmsD1) next to the Day folders and ' ...
                'drop the TMS day''s TDT recordings into it, straight in or in folders named Tms1, Tms10, Sham1, ' ...
                'Sham10 (session and group come from those names). For DeepLabCut instead of QuickTrack, put each ' ...
                'session''s DLC .csv next to its video, or all of them in a DLC Data folder next to the Day folders. ' ...
                'Sessions recorded with Folders from the ID turned off are saved straight in Record to. Put them in ' ...
                'Day folders like these to plot them.'];
            %
            %
        end

        function L = folderTemplate()
            % the template's lines, as the Run tab draws them (Consolas), and the hover text of each
            a = char(9492);
            % SV, December 5, 2026: I changed
            % L = struct('text', { ...
            %     ['YYYY-MM-DD_experiment   ' char(8592) ' open this one'], ...
            %     [a ' condition_day         e.g. tms_TrainD1, HabD2'], ...
            %     [' ' a ' Experiment ID        one session'], ...
            %     ['  ' a ' QuickTrack\         the live track'], ...
            %     [' ' a ' TDT recording        photometry, any name']}, ...
            %     'tip', { ...
            %     'The experiment folder, its date and then its name, e.g. 2026-11-30_SST.hM4Di.IT.CGaMP_PMA_TMS', ...
            %     'condition_day from the Experiment ID, e.g. tms_TrainD1 (HabD2 when the ID has no sham/tms)', ...
            %     'One folder per session, named with the whole Experiment ID', ...
            %     'QuickTrack holds the live track (.csv, .mat) the Behavior view reads, the track map, and the box photo', ...
            %     ['A TDT recording (the block folder Synapse makes), dropped into the Day folder next to the ' ...
            %      'sessions, for the Photometry view. Any name works']});
            % to this (+ the TMS day folder, Photometry's TMS events):
            % SV, December 7, 2026: I changed
            % L = struct('text', { ...
            %     ['YYYY-MM-DD_experiment   ' char(8592) ' open this one'], ...
            %     [a ' condition_day         e.g. tms_TrainD1, HabD2'], ...
            %     [' ' a ' Experiment ID        one session'], ...
            %     ['  ' a ' QuickTrack\         the live track'], ...
            %     [' ' a ' TDT recording        photometry, any name'], ...
            %     [a ' TMS                   the TMS day''s recordings']}, ...
            %     'tip', { ...
            %     'The experiment folder, its date and then its name, e.g. 2026-11-30_SST.hM4Di.IT.CGaMP_PMA_TMS', ...
            %     'condition_day from the Experiment ID, e.g. tms_TrainD1 (HabD2 when the ID has no sham/tms)', ...
            %     'One folder per session, named with the whole Experiment ID', ...
            %     'QuickTrack holds the live track (.csv, .mat) the Behavior view reads, the track map, and the box photo', ...
            %     ['A TDT recording (the block folder Synapse makes), dropped into the Day folder next to the ' ...
            %      'sessions, for the Photometry view. Any name works'], ...
            %     ['A folder whose name starts with TMS (TMS, TmsD1 ...), with the TMS day''s TDT recordings dropped ' ...
            %      'straight in, for Photometry''s TMS events']});
            % to this (Sam: "you may also need to update the folder structure graphic in plot": the TMS day with TMS
            % anywhere in its name and its optional Tms1 / Sham10 folders, since 1.2.0, and the two DeepLabCut places,
            % a .csv in the session folder or one DLC Data folder, since 1.2.0):
            % SV, December 9, 2026: I changed
            % L = struct('text', { ...
            %     ['YYYY-MM-DD_experiment   ' char(8592) ' open this one'], ...
            %     [a ' condition_day         e.g. tms_TrainD1, HabD2'], ...
            %     [' ' a ' Experiment ID        one session'], ...
            %     ['  ' a ' QuickTrack\         the live track'], ...
            %     ['  ' a ' DLC .csv            DeepLabCut, optional'], ...
            %     [' ' a ' TDT recording        photometry, any name'], ...
            %     [a ' TMS day               TMS in its name'], ...
            %     [' ' a ' Tms1, Sham10 ...     optional, session + group'], ...
            %     [a ' DLC Data\             DeepLabCut, optional']}, ...
            %     'tip', { ...
            %     'The experiment folder, its date and then its name, e.g. 2026-11-30_SST.hM4Di.IT.CGaMP_PMA_TMS', ...
            %     'condition_day from the Experiment ID, e.g. tms_TrainD1 (HabD2 when the ID has no sham/tms)', ...
            %     'One folder per session, named with the whole Experiment ID', ...
            %     'QuickTrack holds the live track (.csv, .mat) the Behavior view reads, the track map, and the box photo', ...
            %     ['A DeepLabCut .csv for this session, next to its video (where DeepLabCut saves it). Optional. With ' ...
            %      'one, the Tracking switch offers DeepLabCut instead of QuickTrack'], ...
            %     ['A TDT recording (the block folder Synapse makes), dropped into the Day folder next to the ' ...
            %      'sessions, for the Photometry view. Any name works'], ...
            %     ['A folder with TMS anywhere in its name (TMS, TmsD1, PVFP_TmsSham_photometry ...), next to the Day ' ...
            %      'folders, with the TMS day''s TDT recordings, for Photometry''s TMS events'], ...
            %     ['Optional folders inside the TMS day named Tms or Sham and the session number (Tms1, Tms10, Sham1, ' ...
            %      'Sham10). Each recording''s session and group then come from them. Without them, drop the ' ...
            %      'recordings straight into the TMS day'], ...
            %     ['One folder for every session''s DeepLabCut .csv, next to the Day folders, each matched to its ' ...
            %      'session by the camera_YYYY-MM-DD_HH-MM-SS in its name. Optional']});
            % to this (FCXD_Plot_SVv1.5.0: your own day tags too, e.g. OFT, in the condition_day line and its tip):
            L = struct('text', { ...
                ['YYYY-MM-DD_experiment   ' char(8592) ' open this one'], ...
                [a ' condition_day         e.g. tms_TrainD1, HabD2, OFT'], ...
                [' ' a ' Experiment ID        one session'], ...
                ['  ' a ' QuickTrack\         the live track'], ...
                ['  ' a ' DLC .csv            DeepLabCut, optional'], ...
                [' ' a ' TDT recording        photometry, any name'], ...
                [a ' TMS day               TMS in its name'], ...
                [' ' a ' Tms1, Sham10 ...     optional, session + group'], ...
                [a ' DLC Data\             DeepLabCut, optional']}, ...
                'tip', { ...
                'The experiment folder, its date and then its name, e.g. 2026-11-30_SST.hM4Di.IT.CGaMP_PMA_TMS', ...
                ['condition_day from the Experiment ID, e.g. tms_TrainD1 (HabD2 when the ID has no sham/tms), or ' ...
                 'your own day tag such as OFT or tms_EZM (letters and digits, starting with a letter)'], ...
                'One folder per session, named with the whole Experiment ID', ...
                'QuickTrack holds the live track (.csv, .mat) the Behavior view reads, the track map, and the box photo', ...
                ['A DeepLabCut .csv for this session, next to its video (where DeepLabCut saves it). Optional. With ' ...
                 'one, the Tracking switch offers DeepLabCut instead of QuickTrack'], ...
                ['A TDT recording (the block folder Synapse makes), dropped into the Day folder next to the ' ...
                 'sessions, for the Photometry view. Any name works'], ...
                ['A folder with TMS anywhere in its name (TMS, TmsD1, PVFP_TmsSham_photometry ...), next to the Day ' ...
                 'folders, with the TMS day''s TDT recordings, for Photometry''s TMS events'], ...
                ['Optional folders inside the TMS day named Tms or Sham and the session number (Tms1, Tms10, Sham1, ' ...
                 'Sham10). Each recording''s session and group then come from them. Without them, drop the ' ...
                 'recordings straight into the TMS day'], ...
                ['One folder for every session''s DeepLabCut .csv, next to the Day folders, each matched to its ' ...
                 'session by the camera_YYYY-MM-DD_HH-MM-SS in its name. Optional']});
            %
            %
        end

        % SV, December 9, 2026: I added (FCXD_Plot_SVv1.5.0, free day tags; the folder template's example, Sam's
        % mock-up B, "Plot folder diagram, free day tags - options A B C (2026-12-09)", picked in his place after
        % 5 minutes)
        function X = folderExample()
            % an experiment with two free day tags, drawn under the folder template
            a = char(9492);
            X = struct('text', { ...
                '2026-12-09_OpenField_EZM', ...
                [a ' OFT'], ...
                [' ' a ' Mouse_01_OFT_SV_Dec9'], ...
                ['  ' a ' QuickTrack\'], ...
                [a ' tms_EZM'], ...
                [' ' a ' Mouse_01_tms_EZM_SV_Dec9']}, ...
                'tip', { ...
                'An experiment with two days, each with its own day tag', ...
                'A Day folder named with the day tag, letters and digits with no _', ...
                'A session, named with the whole Experiment ID. The day tag sits just before the initials and the date', ...
                'The live track the Behavior view reads', ...
                'A Day folder with a group in front of the day tag (sham_ or tms_)', ...
                'A session of the tms group on the EZM day'});
        end
        %

        function [kind, up] = whichFolder(root)
            % what a picked folder looks like, so a wrong pick can say which folder to open instead:
            % 'session' (it holds QuickTrack), 'day' (its subfolders do), else 'other'; up = the experiment folder
            kind = 'other'; up = '';
            if isempty(root) || ~isfolder(root), return; end
            if isfolder(fullfile(root, 'QuickTrack'))
                kind = 'session'; up = fileparts(fileparts(root));
                return;
            end
            s = dir(root);
            s = s([s.isdir] & ~startsWith({s.name}, '.'));
            for i = 1:numel(s)
                if isfolder(fullfile(root, s(i).name, 'QuickTrack'))
                    % SV, December 9, 2026: I changed
                    % kind = 'day'; up = fileparts(root);
                    % to this (FCXD_Plot_SVv1.5.0: sessions saved straight in a folder that is not a Day folder, as with
                    % Folders from the ID off, are 'flat'; the folder above has no Day folders either):
                    [par, nm, ex] = fileparts(root);
                    if isempty(fplot.day_folder(par, [nm ex]))
                        kind = 'flat';
                    else
                        kind = 'day'; up = par;
                    end
                    %
                    return;
                end
            end
        end
        %
    end

    methods
        function obj = FCXD_Plot_SVv1(varargin)
            here = fileparts(mfilename('fullpath'));
            if ~contains([path pathsep], [here pathsep]), addpath(here); end
            if nargin >= 1 && ischar(varargin{1}) && strcmp(varargin{1}, '__attach__')
                obj.Host = varargin{2};
                obj.Info = varargin{3};
                obj.Fig = ancestor(obj.Host, 'figure');
                obj.OwnsFigure = false;
            else
                % SV, November 20, 2026: I changed
                % obj.Fig = uifigure('Name', ['FCXD_Plot_SVv1 ' FCXD_Plot_SVv1.VERSION], ...
                %     'Position', [80 80 1360 820]);
                % to this (room for the plots):
                % SV, November 21, 2026: I changed
                % obj.Fig = uifigure('Name', ['FCXD_Plot_SVv1 ' FCXD_Plot_SVv1.VERSION], ...
                %     'Position', [60 60 1440 900]);
                % to this (Sam's version name, FCXD_Plot_SVv1.0.1):
                obj.Fig = uifigure('Name', FCXD_Plot_SVv1.versionName(), 'Position', [60 60 1440 900]);
                %
                %
                obj.Host = uipanel(uigridlayout(obj.Fig, [1 1], 'Padding', 0), 'BorderType', 'none');
                obj.OwnsFigure = true;
                obj.Fig.CloseRequestFcn = @(~, ~) delete(obj);
            end
            obj.build();
            obj.buildProgress();                         % SV, November 21, 2026: I added (Calculate's progress line)
            obj.loadColours();                           % SV, November 20, 2026: I added (Sam's group colours)
            root = '';
            if nargin >= 1 && ischar(varargin{1}) && ~strcmp(varargin{1}, '__attach__'), root = varargin{1}; end
            if isempty(root) && isfield(obj.Info, 'dataDir'), root = obj.Info.dataDir; end
            if ~isempty(root) && isfolder(root), obj.openRoot(root); end
            % SV, December 4, 2026: I added (no folder open yet: the folder template, as in the Run tab)
            if isempty(obj.E), obj.folderGuide('Open the experiment folder to plot it.'); end
            %
        end

        function delete(obj)
            obj.closeInfo();                             % SV, November 26, 2026: I added (its window goes too)
            if obj.OwnsFigure && ~isempty(obj.Fig) && isvalid(obj.Fig)
                obj.Fig.CloseRequestFcn = '';
                delete(obj.Fig);
            end
        end

        function onShown(obj)
            % the core shows the Plot tab
            if obj.busy(), obj.status('Recording: Plot waits until the session ends.'); return; end
            % SV, November 20, 2026: I added (a folder read while recording, or not drawn yet: draw now)
            if isempty(obj.E) && ~isempty(obj.Root), obj.openRoot(obj.Root); return; end
            % SV, November 20, 2026: I changed
            % % (sessions recorded since the folder was read: read it again)
            % if ~isempty(obj.E) && ~isempty(obj.Root) && ~strcmp(fplot.data_stamp(obj.Root), obj.Stamp)
            %     obj.openRoot(obj.Root);
            %     return;
            % end
            % to this: only say so; Sam reads it in with Recalculate ("it shouldn't incorperate the data live while
            % the experiment is happening. but if the plot tab gets open and i hit the recalculate button and it sees
            % new data from a new day, then yes that should go into it")
            if ~isempty(obj.E) && ~isempty(obj.Root) && ~strcmp(fplot.data_stamp(obj.Root), obj.Stamp)
                obj.markStale('New sessions since this folder was read: click Calculate to include them.');
                % SV, November 26, 2026: I added (the views remembered so far lack them: not shown again)
                obj.Views = containers.Map();
                %
            end
            %
            % SV, November 20, 2026: I changed
            % if ~isempty(obj.E) && ~isempty(obj.E.days) && isempty(obj.V), obj.redraw(); end
            % to this: nothing is calculated on show (Sam: "i only want it to calculate when i go to that behavior
            % tab and click 'calculate'")
            %
        end

        function onHidden(obj) %#ok<MANU>
            % the core hides the Plot tab (nothing to stop yet)
        end

        % SV, November 20, 2026: I changed
        % function openRoot(obj, root)
        %     if obj.busy()
        %         obj.status('Recording: Plot waits until the session ends.');
        %         return;
        %     end
        %     obj.status(sprintf('Reading %s ...', root));
        %     drawnow;
        %     obj.E = fplot.load_experiment(root);
        %     obj.Root = root;
        %     obj.U.path.Text = root;
        %     n = cellfun(@numel, obj.E.runs);
        %     parts = arrayfun(@(i) sprintf('%s %d', obj.E.days{i}, n(i)), 1:numel(n), 'UniformOutput', false);
        %     obj.status(sprintf('%d days, %d sessions: %s', numel(n), sum(n), strjoin(parts, ' · ')));
        %     obj.U.notes.Value = [{'Placeholder until Sam picks a layout (mock-ups A, B, C).'; ''}; obj.E.notes];
        %     obj.say(sprintf('Plot: opened %s (%d sessions)', root, sum(n)));
        % end
        % to this (fills the day menu and the mice, then draws):
        function openRoot(obj, root)
            if obj.busy()
                obj.Root = root;                         % read when the tab is shown after the session
                obj.status('Recording: Plot waits until the session ends.');
                return;
            end
            obj.status(sprintf('Looking in %s ...', root));
            drawnow;
            prevRoot = obj.Root;                         % the same folder again (Calculate found new sessions)
            % SV, December 5, 2026: I changed
            % obj.Stamp = fplot.data_stamp(root);          % before reading: a session saved meanwhile shows as new
            % % only the folder listing: no session file is opened until Calculate (Sam: "protect cpu usage for the
            % % ongoing experiment, so we should be intentional about when we're using cpu")
            % obj.E = fplot.load_experiment(root, [], 'none');
            % to this (1.1.5, Sam's pick B: the loading bar while the Day folders are listed, with Stop; not when
            % Calculate calls this for new sessions, its own bar is up then):
            ownBar = ~obj.Calculating;
            if ownBar, obj.openStart(); end
            try
                if ownBar
                    stamp = fplot.data_stamp(root, @(k, n, day, nS, sec) obj.openProgress(root, k, n, day, nS, sec));
                else
                    stamp = fplot.data_stamp(root);
                end
                % only the folder listing: no session file is opened until Calculate (Sam: "protect cpu usage for the
                % ongoing experiment, so we should be intentional about when we're using cpu")
                listed = fplot.load_experiment(root, [], 'none');   % the same folders again: listed, so quick now
            catch err
                if ownBar, obj.openEnd(); end
                if strcmp(err.identifier, 'fplot:stopped')
                    why = 'Stopped';
                    if ~isempty(obj.StopWhy), why = sprintf('Stopped (%s)', obj.StopWhy); end
                    obj.status(sprintf('%s opening %s. What was shown stays.', why, root));
                    if ~isempty(obj.Root), obj.U.status.Tooltip = obj.Root; end
                    return;
                end
                rethrow(err);
            end
            if ownBar, obj.openEnd(); end
            obj.Stamp = stamp;                           % taken before the listing: a session saved meanwhile shows as new
            obj.E = listed;
            obj.showTracking(root);                      % SV, December 5, 2026: I added (1.2.0, the Tracking switch)
            %
            obj.Root = root;
            obj.Cache = containers.Map();
            obj.Views = containers.Map();                % SV, November 26, 2026: I added
            obj.V = [];
            obj.closeInfo(); obj.U.infoBtn.Enable = 'off';   % SV, November 26, 2026: I added (nothing shown yet)
            obj.U.path.Text = root;
            obj.U.path.Tooltip = root;                   % SV, December 5, 2026: I added (the whole path on hover, Sam)
            n = cellfun(@(L) numel(unique({L([L.live]).mouse})), obj.E.list);
            parts = arrayfun(@(i) sprintf('%s %d', obj.E.days{i}, n(i)), 1:numel(n), 'UniformOutput', false);
            obj.status(sprintf('%d days, %d sessions: %s', numel(n), sum(n), strjoin(parts, ' · ')));
            obj.U.notesBtn.Text = sprintf('Notes (%d)', numel(obj.E.notes));
            obj.U.notesBtn.Enable = onOff(~isempty(obj.E.notes));
            obj.say(sprintf('Plot: opened %s (%d sessions)', root, sum(n)));
            obj.fillDays();
            if ~strcmp(root, prevRoot), obj.Highlight = ''; end   % SV, November 29, 2026: I added (other mice)
            % SV, December 7, 2026: I added (Sam's pick B: the Photometry view forgets the last folder first, moved up
            % from below; then every mouse's group from the TMS day, else the first conflict day naming one, before the
            % Mice panel is filled; a mismatch is said in the status line)
            if ~isempty(obj.Phot)
                obj.Phot.onRoot();
                obj.applyGroups();
                obj.sayGroupBad();
            end
            %
            off = {};                                    % mice unticked before a Recalculate stay unticked
            if ~isempty(obj.U.mice) && strcmp(root, prevRoot)
                off = arrayfun(@(c) c.UserData.mouse, obj.U.mice(~[obj.U.mice.Value]), 'UniformOutput', false);
            end
            obj.fillMice();
            for i = 1:numel(obj.U.mice)
                if any(strcmp(off, obj.U.mice(i).UserData.mouse)), obj.U.mice(i).Value = false; end
            end
            % SV, December 2, 2026: I added (the Photometry view forgets the last folder; when it is the view shown, it
            % lists this folder's recordings now, from folder names and Notes.txt only)
            % SV, December 7, 2026: I changed
            % if ~isempty(obj.Phot)
            %     obj.Phot.onRoot();
            %     if strcmp(obj.Mode, 'photometry') && ~isempty(obj.E.days), obj.Phot.onShown(); obj.photChanged(); end
            % end
            % to this (onRoot now runs above, before the groups):
            if ~isempty(obj.Phot)
                if strcmp(obj.Mode, 'photometry') && ~isempty(obj.E.days), obj.Phot.onShown(); obj.photChanged(); end
            end
            %
            %
            % SV, December 5, 2026: I added (a folder with no PMA days but a TMS day, e.g. an experiment whose first
            % recordings are the TMS day's: straight to Photometry, TMS train; Sam: "when the dose is over, ill drop the
            % traces into a tms day folder on box, and i want to be able to plot them immediately")
            if isempty(obj.E.days) && ~isempty(obj.Phot) && ~isempty(fphot.tms_find(root))
                obj.Phot.setEvent('tms_train');
                obj.setMode('photometry');
                obj.status('No PMA days here, a TMS day: Photometry, TMS train.');
                return;
            end
            %
            if isempty(obj.E.days)
                % SV, December 4, 2026: I changed
                % delete(obj.U.plotArea.Children);
                % to this (the folder template, and a button for the experiment folder when a Day or session folder
                % was picked; Sam: "so people understand which folder to point this app at"):
                [kind, up] = FCXD_Plot_SVv1.whichFolder(root);
                switch kind
                    case 'day',     msg = 'This looks like a Day folder. Open the experiment folder above it.';
                    case 'session', msg = 'This looks like a session folder. Open the experiment folder two levels up.';
                    % SV, December 9, 2026: I added (FCXD_Plot_SVv1.5.0, sessions saved without Day folders)
                    case 'flat',    msg = 'These sessions sit straight in this folder. Put them in Day folders to plot them.';
                    %
                    otherwise,      msg = 'No Day folders with live QuickTrack data here. Open the experiment folder.';
                end
                obj.folderGuide(msg, up);
                %
                % SV, December 9, 2026: I changed
                % obj.status('No sessions with live QuickTrack data in this folder (it needs Day folders, e.g. TrainD1).');
                % to this (FCXD_Plot_SVv1.5.0, free day tags):
                obj.status('No sessions with live QuickTrack data in this folder (it needs Day folders, e.g. TrainD1 or OFT).');
                %
                return;
            end
            obj.U.calcBtn.Enable = 'on';
            % SV, November 29, 2026: I changed
            % obj.hint('Pick a behavior, the day, bins and zone, then click Calculate.');
            % to this (the Days panel; Sam's Oxford comma):
            obj.hint('Pick a behavior, the days, bins, and zone, then click Calculate.');
            %
            obj.markStale('');
        end
        %

        % SV, December 2, 2026: I added (FCXD_Plot_SVv1.1.0; Sam: "Yes, look B")
        function setMode(obj, m)
            % 'behavior' or 'photometry': which view the tab shows. Days and Mice stay; the Behavior panel and the
            % behaviour plots swap with the Event panel and the photometry plots. Nothing is calculated here.
            if obj.Calculating, pick(obj.U.mode, obj.Mode); return; end
            obj.Mode = m;
            pick(obj.U.mode, m);
            isP = strcmp(m, 'photometry');
            obj.U.behPanel.Visible = onOff(~isP);
            obj.U.right.Visible = onOff(~isP);
            obj.Phot.U.left.Visible = onOff(isP);
            obj.Phot.U.right.Visible = onOff(isP);
            if isP
                obj.Phot.onShown();
                obj.hideDays(obj.Phot.isTmsEvent());     % SV, December 7, 2026: I added (no Days beside a TMS event)
                obj.photChanged();
            else
                obj.hideDays(false);                     % SV, December 7, 2026: I added (the Behavior view always has Days)
                obj.U.saveBtn.Enable = onOff(~isempty(obj.V));
                obj.U.copyBtn.Enable = onOff(~isempty(obj.V));
                if ~isempty(obj.E)
                    obj.U.notesBtn.Text = sprintf('Notes (%d)', numel(obj.E.notes));
                    obj.U.notesBtn.Enable = onOff(~isempty(obj.E.notes));
                end
            end
        end
        %

        % SV, November 20, 2026: I added the methods below (the layouts Sam asked for on 2026-11-20).
        function setView(obj, varargin)
            % Set what is shown: 'id', 'day' ('All days' or a day), 'bins' ('each'/'three'/'all'), 'zone' ('',
            % 'platform', 'reward', '*' = every zone), 'showMice', 'showTable' (true/false). Moves the controls too.
            % SV, November 29, 2026: I added: 'day' also takes a group name ('All conflict days') and ticks its days;
            % 'days' takes the ticked days themselves ({'TrainD1', 'Retr'}, {} = none), as the Days panel does.
            % SV, November 20, 2026: I changed
            % obj.syncControls();
            % obj.redraw();
            % to this: a change of what is calculated only lights up Calculate; a change of how it looks (each mouse,
            % the numbers) is drawn at once from the numbers already calculated
            % SV, November 21, 2026: I added (while Calculate runs, the choices wait: the controls go back to what is
            % being calculated; Stop first to change them)
            if obj.Calculating, obj.syncControls(); return; end
            %
            % SV, November 29, 2026: I changed
            % for k = 1:2:numel(varargin), obj.Sel.(varargin{k}) = varargin{k + 1}; end
            % to this ('day' and 'days' set both the ticked days and their name, Sam's Days panel):
            for k = 1:2:numel(varargin)
                if strcmp(varargin{k}, 'day')
                    [obj.Sel.days, obj.Sel.day] = obj.resolveDay(varargin{k + 1});
                elseif strcmp(varargin{k}, 'days')
                    [obj.Sel.days, obj.Sel.day] = obj.resolveDay(cellstr(varargin{k + 1}));
                else
                    obj.Sel.(varargin{k}) = varargin{k + 1};
                end
            end
            %
            % SV, December 17, 2026: I added (the bins belong to the tab, Sam: "other tabs may select different bins
            % so the right and left plots in those tabs should align to that selected bin in that tab". Changing
            % behavior loads that tab's own pick, so leaving a page on tones 4-6 and coming back finds 4-6 again)
            ki = find(strcmp(varargin(1:2:end), 'id'), 1, 'last');
            if ~isempty(ki) && ~any(strcmp(varargin(1:2:end), 'binPick'))
                obj.Sel.binPick = obj.binPickFor(varargin{2 * ki});
            end
            %
            % SV, November 30, 2026: I added (the zone Sam picks is kept apart from the zone shown, see ZonePick)
            kz = find(strcmp(varargin(1:2:end), 'zone'), 1, 'last');
            if ~isempty(kz)
                obj.ZonePick = varargin{2 * kz};
                if any(strcmp(obj.ZonePick, {'platform', 'reward'})), obj.ZonePlace = obj.ZonePick; end
            end
            %
            obj.zoneRule();
            obj.syncControls();
            changed = varargin(1:2:end);
            if all(ismember(changed, {'showMice', 'showTable'}))
                if ismember('showTable', changed), obj.toggleNumbers(obj.Sel.showTable); end
                if ismember('showMice', changed) && ~isempty(obj.V), obj.drawOnly(); end
            % SV, November 29, 2026: I added (no day ticked: nothing to calculate, say so)
            elseif ~isempty(obj.E) && ~isempty(obj.E.days) && isempty(obj.viewDays())
                obj.markStale('Tick at least one day.');
            %
            else
                % SV, November 26, 2026: I changed
                % obj.markStale('');
                % to this (choices calculated before: that view is shown again, no Calculate):
                if ~obj.showCalculated(), obj.markStale(''); end
                %
            end
            %
        end

        % SV, November 21, 2026: I changed
        % function calculate(obj)
        %     % Sam's Calculate button: read the days this view needs (once each), calculate this one view, draw it.
        %     % New sessions in the folder since it was listed are picked up here, never on their own.
        %     if isempty(obj.E) && isempty(obj.Root), return; end
        %     if obj.busy(), obj.status('Recording: Plot waits until the session ends.'); return; end
        %     if ~isempty(obj.Root) && ~strcmp(fplot.data_stamp(obj.Root), obj.Stamp)
        %         obj.openRoot(obj.Root);                  % list again (choices kept); days are read below
        %     end
        %     if isempty(obj.E) || isempty(obj.E.days), return; end
        %     days = obj.viewDays();
        %     if isfield(obj.E, 'loaded')
        %         need = days(~obj.E.loaded(ismember(obj.E.days, days)));
        %         if ~isempty(need) && ~isempty(obj.Root)
        %             obj.U.viewNote.Text = sprintf('Reading %s ...', strjoin(need, ', '));
        %             drawnow;
        %             Ed = fplot.load_experiment(obj.Root, [], need);
        %             for k = 1:numel(need)
        %                 d = find(strcmp(obj.E.days, need{k}), 1);
        %                 j = find(strcmpi(Ed.days, need{k}), 1);
        %                 if ~isempty(j), obj.E.runs{d} = Ed.runs{j}; end
        %                 obj.E.loaded(d) = true;
        %             end
        %             obj.E.notes = unique([obj.E.notes; Ed.notes], 'stable');
        %             obj.U.notesBtn.Text = sprintf('Notes (%d)', numel(obj.E.notes));
        %             obj.U.notesBtn.Enable = onOff(~isempty(obj.E.notes));
        %         end
        %     end
        %     obj.redraw();
        %     obj.U.calcBtn.FontWeight = 'normal';
        %     obj.U.calcBtn.BackgroundColor = [0.96 0.96 0.96];
        % end
        % to this (a progress bar with the step beside it, and Stop; Sam, 2026-11-21: "when i hit calculate, there
        % needs to be a loading bar so i can see progress, and ... the step that is happening could appear near the
        % loading bar so if it gets stuck i can see which step its on"; his picks: the status line, a Stop button):
        function calculate(obj)
            % Sam's Calculate button: read the days this view needs (once each), calculate this one view, draw it.
            % New sessions in the folder since it was listed are picked up here, never on their own.
            % The progress line shows four steps: 1 look for new sessions, 2 read the sessions, 3 calculate per tone,
            % 4 draw. Stop (or a recording starting) ends it at the next session or panel; the plots shown stay.
            if isempty(obj.E) && isempty(obj.Root), return; end
            if obj.busy(), obj.status('Recording: Plot waits until the session ends.'); return; end
            if obj.Calculating, return; end
            % SV, November 29, 2026: I added (no day ticked in the Days panel: nothing is read or calculated)
            if ~isempty(obj.E) && ~isempty(obj.E.days) && isempty(obj.viewDays())
                obj.markStale('Tick at least one day.');
                if isempty(obj.V), obj.hint('Tick at least one day, then click Calculate.'); end
                return;
            end
            %
            obj.progStart();
            try
                obj.progress(1, 0, 'Looking for new sessions in the folder');
                if ~isempty(obj.Root) && ~strcmp(fplot.data_stamp(obj.Root), obj.Stamp)
                    obj.progress(1, 0.5, ['New sessions found  ' char(183) '  listing the folder again']);
                    obj.openRoot(obj.Root);              % list again (choices kept); days are read below
                end
                if isempty(obj.E) || isempty(obj.E.days), obj.progEnd(); return; end
                days = obj.viewDays();
                need = {};
                % SV, November 29, 2026: I changed
                % if isfield(obj.E, 'loaded'), need = days(~obj.E.loaded(ismember(obj.E.days, days))); end
                % to this (+ the Hab days in the folder when the Hab baseline band is drawn, ticked or not):
                readDays = days;
                [~, band] = obj.habEffective(days);
                if band, readDays = obj.E.days(ismember(obj.E.days, days) | startsWith(lower(obj.E.days), 'hab')); end
                if isfield(obj.E, 'loaded'), need = readDays(~obj.E.loaded(ismember(obj.E.days, readDays))); end
                %
                if ~isempty(need) && ~isempty(obj.Root)
                    nS = 0;                              % session folders to read, for "19 of 46 folders"
                    if isfield(obj.E, 'list')
                        for k = 1:numel(need), nS = nS + numel(obj.E.list{strcmp(obj.E.days, need{k})}); end
                    end
                    obj.progress(2, 0, ['Reading ' strjoin(need, ', ')]);
                    % SV, December 5, 2026: I changed
                    % Ed = fplot.load_experiment(obj.Root, @(f, txt) obj.progressRead(f, txt, nS), need);
                    % to this (the Tracking switch, 1.2.0):
                    Ed = fplot.load_experiment(obj.Root, @(f, txt) obj.progressRead(f, txt, nS), need, obj.Tracking);
                    %
                    for k = 1:numel(need)
                        d = find(strcmp(obj.E.days, need{k}), 1);
                        j = find(strcmpi(Ed.days, need{k}), 1);
                        if ~isempty(j), obj.E.runs{d} = Ed.runs{j}; end
                        obj.E.loaded(d) = true;
                    end
                    obj.E.notes = unique([obj.E.notes; Ed.notes], 'stable');
                    obj.U.notesBtn.Text = sprintf('Notes (%d)', numel(obj.E.notes));
                    obj.U.notesBtn.Enable = onOff(~isempty(obj.E.notes));
                    obj.applyGroups();                   % SV, December 7, 2026: I added (the days just read, Sam's pick B)
                else
                    obj.progress(2, 1, 'These days are read already');
                end
                obj.redraw(true);                        % steps 3 and 4
            catch e
                obj.progEnd();
                where = sprintf('step %d of 4  %s  %s', obj.StepNo, char(183), obj.StepWhat);
                old = '';
                if ~isempty(obj.V), old = ' The plots shown are the old ones.'; end
                if strcmp(e.identifier, 'fplot:stopped') && isempty(obj.StopWhy)
                    obj.status(sprintf('Stopped at %s.%s Click Calculate to start again.', where, old));
                elseif strcmp(e.identifier, 'fplot:stopped')
                    obj.status(sprintf('Stopped at %s, because %s.%s', where, obj.StopWhy, old));
                % SV, November 29, 2026: I added (every day chosen has no readable session: say so, not "failed")
                elseif strcmp(e.identifier, 'fplot:noReadable')
                    obj.status([e.message old]);
                    if isempty(obj.V), obj.hint(e.message); end
                %
                else
                    obj.status(sprintf('Calculate failed at %s with "%s".%s', where, e.message, old));
                    obj.say(sprintf('Plot: Calculate failed at %s: %s', where, e.message));
                end
                obj.markStale('');
                return;
            end
            obj.progEnd();
            % SV, November 29, 2026: I changed
            % if startsWith(obj.U.status.Text, {'Stopped at', 'Calculate failed'})   % the folder line again
            % to this (+ "Nothing to plot", fplot:noReadable):
            if startsWith(obj.U.status.Text, {'Stopped at', 'Calculate failed', 'Nothing to plot'})   % the folder line again
            %
                obj.U.status.Text = obj.U.status.UserData;
            end
            if obj.StaleWhileCalc                        % a mouse box changed meanwhile: still to calculate
                % SV, November 26, 2026: I changed
                % obj.markStale('');
                % to this (unless those mice were calculated before: that view is shown again)
                if ~obj.showCalculated(), obj.markStale(''); end
                %
            else
                obj.U.calcBtn.FontWeight = 'normal';
                obj.U.calcBtn.BackgroundColor = [0.96 0.96 0.96];
            end
        end
        %

        function setIconColour(obj, colourName)
            % the icons' accent colour (a palette name), kept for next time; redraws, calculates nothing
            obj.IconColour = colourName;
            try
                if ~isfolder(obj.SettingsDir), mkdir(obj.SettingsDir); end
                fid = fopen(fullfile(obj.SettingsDir, 'icon_colour.txt'), 'w');
                fprintf(fid, '%s', colourName);
                fclose(fid);
            catch e
                obj.say(sprintf('Plot: icon colour not saved (%s)', e.message));
            end
            if isfield(obj.U, 'colourPop') && ~isempty(obj.U.colourPop) && isvalid(obj.U.colourPop)
                delete(obj.U.colourPop);
            end
            % SV, December 17, 2026: I added (the greys' list opens beside the menu, so it closes with it)
            if isfield(obj.U, 'greyPop') && ~isempty(obj.U.greyPop) && isvalid(obj.U.greyPop)
                delete(obj.U.greyPop);
            end
            %
            obj.styleIconButton();
            if ~isempty(obj.V), obj.drawOnly(); end
        end

        function loadColours(obj)
            % Sam's group colours from SettingsDir\group_colours.json (none yet = the defaults)
            obj.GroupColours = containers.Map();
            f = fullfile(obj.SettingsDir, 'group_colours.json');
            % SV, November 20, 2026: I changed
            % if ~isfile(f), return; end
            % to this (the icon colour is read below even without a group colours file):
            if ~isfile(f), f = ''; end
            %
            if ~isempty(f)
            try
                s = jsondecode(fileread(f));
                for k = 1:numel(s), obj.GroupColours(lower(s(k).group)) = s(k).colour; end
            catch e
                obj.say(sprintf('Plot: could not read %s (%s); default colours used', f, e.message));
            end
            end
            % SV, November 20, 2026: I added (the icons' accent colour, Cajal Brown unless Sam picked another)
            fi = fullfile(obj.SettingsDir, 'icon_colour.txt');
            if isfile(fi)
                c = strtrim(fileread(fi));
                if any(strcmp(fplot.palette(), c)), obj.IconColour = c; end
            end
            if isfield(obj.U, 'iconBtn'), obj.styleIconButton(); end
            %
            % SV, November 29, 2026: I added (Sam's Y max per behavior, kept like the colours)
            obj.YMax = containers.Map();
            fy = fullfile(obj.SettingsDir, 'y_max.json');
            if isfile(fy)
                try
                    s = jsondecode(fileread(fy));
                    for fn = fieldnames(s)'
                        v = s.(fn{1});
                        if isnumeric(v) && isscalar(v) && v > 0, obj.YMax(fn{1}) = double(v); end
                    end
                catch e
                    obj.say(sprintf('Plot: could not read %s (%s); Y max automatic', fy, e.message));
                end
            end
            if isfield(obj.U, 'yMax'), obj.syncYMax(); end
            %
        end

        % SV, November 29, 2026: I added (Sam's Y max box: "for pokes # there is one crazy outlier, can we account
        % for this and set max on y axis to 50?"; his picks: in the Behavior panel, one top for every axis,
        % remembered per behavior, empty = automatic. The view only: nothing is recalculated)
        % SV, December 16, 2026: I added the three methods below (Sam, 2026-12-16: "can i chose what to plot on each
        % axis? i can have some common coparisons to preselect"). The picks are kept per behavior in Sel and go on
        % the Calculate side, since they change the numbers.
        function setAxis(obj, which, id)
            obj.Sel.(which) = id;
            obj.setView(which, id);
        end

        function setPair(obj, pairId)
            if isempty(pairId), obj.syncControls(); return; end
            [~, PR] = fplot.axis_list();
            k = find(strcmp({PR.id}, pairId), 1);
            if isempty(k), return; end
            obj.setView('xAxis', PR(k).x, 'yAxis', PR(k).y);
        end

        function syncAxisMenus(obj)
            % the Compare, X and Y menus, in the Bins and Zone cells, for a scatter behavior only
            if ~isfield(obj.U, 'xAxis'), return; end
            L = fplot.metric_list();
            it = L(strcmp({L.id}, obj.Sel.id));
            on = ~isempty(it) && isfield(it, 'scatter') && it.scatter;
            [AX, PR] = fplot.axis_list();
            if ~isfield(obj.Sel, 'xAxis') || isempty(obj.Sel.xAxis), obj.Sel.xAxis = PR(1).x; end
            if ~isfield(obj.Sel, 'yAxis') || isempty(obj.Sel.yAxis), obj.Sel.yAxis = PR(1).y; end
            if ~any(strcmp({AX.id}, obj.Sel.xAxis)), obj.Sel.xAxis = PR(1).x; end
            if ~any(strcmp({AX.id}, obj.Sel.yAxis)), obj.Sel.yAxis = PR(1).y; end
            obj.U.xAxis.Value = obj.Sel.xAxis;
            obj.U.yAxis.Value = obj.Sel.yAxis;
            k = find(strcmp({PR.x}, obj.Sel.xAxis) & strcmp({PR.y}, obj.Sel.yAxis), 1);
            if isempty(k), obj.U.cmp.Value = ''; else, obj.U.cmp.Value = PR(k).id; end
            % SV, December 17, 2026: I changed (the six controls live in obj.U.axisBar now, so the bar is what shows
            % or hides, and column 6 is the spare room it borrows; see the ColumnWidth note in buildUI)
            obj.U.axisBar.Visible = onOff(on);
            p0 = obj.U.axisBar.Parent;
            w = p0.ColumnWidth; w{6} = 0;
            if on, w{6} = 160; end
            p0.ColumnWidth = w;
            %
            set([obj.U.bins.group, obj.U.zone.group, obj.U.binsLblB, obj.U.zoneLblB], 'Visible', onOff(~on));
            % SV, December 17, 2026: I added (Avoidance vs reward hides the Bins cell, so the bin buttons go too;
            % syncBinPick decides which of the two pickers that cell shows the rest of the time)
            if on, obj.U.binPick.panel.Visible = 'off'; else, obj.syncBinPick(); end
            %
        end
        %

        function setYMax(obj, value)
            % value: a number above 0, or '' / [] for automatic; for the behavior shown, kept for next time
            if ischar(value) || isstring(value)
                txt = strtrim(char(value));
                if isempty(txt), value = []; else, value = str2double(txt); end
            end
            if ~isempty(value) && ~(isscalar(value) && isfinite(value) && value > 0)
                obj.U.viewNote.Text = 'Y max must be a number above 0, or empty for automatic.';
                obj.syncYMax();
                return;
            end
            if isempty(obj.YMax), obj.YMax = containers.Map(); end
            id = obj.Sel.id;
            if isempty(value)
                if isKey(obj.YMax, id), remove(obj.YMax, id); end
            else
                obj.YMax(id) = double(value);
            end
            try
                if ~isfolder(obj.SettingsDir), mkdir(obj.SettingsDir); end
                s = struct();
                for k = keys(obj.YMax), s.(k{1}) = obj.YMax(k{1}); end
                fid = fopen(fullfile(obj.SettingsDir, 'y_max.json'), 'w');
                fprintf(fid, '%s', jsonencode(s));
                fclose(fid);
            catch e
                obj.say(sprintf('Plot: Y max not saved (%s)', e.message));
            end
            obj.syncYMax();
            if ~isempty(obj.V) && strcmp(obj.V.item.id, id), obj.drawOnly(); end
        end

        % SV, November 29, 2026: I added (Sam's "combine them" of B and C: each mouse its own style with a key in the
        % Mice panel; a click on a mouse, its name there or its line, highlights it; again or the background clears)
        function toggleHighlight(obj, mouse)
            % '' clears; the mouse highlighted already clears too
            if isempty(mouse) || strcmp(obj.Highlight, mouse), obj.Highlight = ''; else, obj.Highlight = mouse; end
            obj.styleMouseKeys();
            if ~isempty(obj.V), obj.drawOnly(); end
            % SV, December 4, 2026: I added (Sam: "the function where i can chose individual mice to see is broken in
            % the photometry section": the Photometry view highlights the same mouse)
            if ~isempty(obj.Phot) && strcmp(obj.Mode, 'photometry'), obj.Phot.highlightChanged(); end
            %
        end

        function op = drawOpts(obj)
            % what fplot.draw_view needs besides V: each mouse's place in the Mice panel, the highlight, the clicks
            op = struct('styleIdx', [], 'highlight', obj.Highlight, 'onMouse', @(m) obj.deferHighlight(m));
            if ~isempty(obj.V)
                op.styleIdx = cellfun(@(m) max([0, find(strcmp(obj.MouseOrder, m), 1)]), obj.V.mice);
            end
        end

        function deferHighlight(obj, mouse)
            % a click on a plotted line: redraw just after the click (the line itself is redrawn)
            t = timer('StartDelay', 0.05, 'TimerFcn', @(~, ~) obj.toggleHighlight(mouse), 'StopFcn', @(s, ~) delete(s));
            start(t);
        end

        function styleMouseKeys(obj)
            % the Mice panel key: the highlighted mouse's row in bold on light orange
            if ~isfield(obj.U, 'mouseKeys'), return; end
            for i = 1:numel(obj.U.mouseKeys)
                b = obj.U.mouseKeys(i);
                if ~isvalid(b), continue; end
                on = ~isempty(obj.Highlight) && strcmp(b.UserData.mouse, obj.Highlight);
                if on
                    b.BackgroundColor = [0.99 0.90 0.78]; b.FontWeight = 'bold'; b.FontColor = [0.827 0.329 0];
                else
                    b.BackgroundColor = [0.94 0.94 0.94]; b.FontWeight = 'normal'; b.FontColor = [0 0 0];
                end
            end
        end
        %

        function v = yMaxFor(obj, id)
            % the Y max kept for a behavior ([] = automatic)
            v = [];
            if ~isempty(obj.YMax) && isKey(obj.YMax, id), v = obj.YMax(id); end
        end

        function syncYMax(obj)
            % the box shows the behavior's Y max (empty = automatic)
            v = obj.yMaxFor(obj.Sel.id);
            if isempty(v), obj.U.yMax.Value = ''; else, obj.U.yMax.Value = num2str(v); end
        end
        %

        function setGroupColour(obj, group, colourName)
            % one group's colour (a palette name), kept for every experiment; redraws. SV, December 17, 2026: any
            % group now, control groups included (it used to say "one experimental group's")
            obj.GroupColours(lower(group)) = colourName;
            obj.saveColours();
            if isfield(obj.U, 'colourPop') && ~isempty(obj.U.colourPop) && isvalid(obj.U.colourPop)
                delete(obj.U.colourPop);
            end
            % SV, December 17, 2026: I added (the greys' list opens beside the menu, so it closes with it)
            if isfield(obj.U, 'greyPop') && ~isempty(obj.U.greyPop) && isvalid(obj.U.greyPop)
                delete(obj.U.greyPop);
            end
            %
            [pn, prgb] = fplot.palette();
            c = prgb(strcmp(pn, colourName), :);
            if isempty(c), return; end
            b = findobj(obj.U.miceGrid, 'Type', 'uibutton');
            for k = 1:numel(b)
                if strcmpi(b(k).UserData, group)
                    b(k).Text = [colourName ' ' char(9662)];
                    b(k).BackgroundColor = c; b(k).FontColor = textOn(c);
                end
            end
            for k = 1:numel(obj.U.groupBoxes)
                if strcmpi(obj.U.groupBoxes(k).UserData, group), obj.U.groupBoxes(k).FontColor = c; end
            end
            % SV, November 20, 2026: I changed
            % obj.redraw();
            % to this: only the colours change, so the plots shown are redrawn, nothing is calculated
            if ~isempty(obj.V)
                [~, obj.V.colours] = fplot.group_style(obj.V.groups, obj.GroupColours);
                obj.drawOnly();
            end
            %
        end

        function openColourMenu(obj, group)
            % open a group's colour menu (as clicking its button does); for mock-ups. '__icons__' = the icon colour menu
            if strcmp(group, '__icons__'), obj.colourMenu(obj.U.iconBtn); return; end
            b = findobj(obj.U.miceGrid, 'Type', 'uibutton');
            k = find(arrayfun(@(x) strcmpi(x.UserData, group), b), 1);
            if ~isempty(k), obj.colourMenu(b(k)); end
        end

        % SV, December 17, 2026: I added (open the greys' list from a check, as hovering its row does)
        function openGreyMenu(obj)
            if ~isfield(obj.U, 'colourPop') || isempty(obj.U.colourPop) || ~isvalid(obj.U.colourPop), return; end
            % SV, December 17, 2026: the greys' row is a uibutton (see colourMenu), found by the family it carries
            row = findall(obj.U.colourPop, 'Type', 'uibutton', '-function', ...
                @(h) isstruct(h.UserData) && isfield(h.UserData, 'names'));
            if ~isempty(row), obj.greyMenu(row(1)); end
        end

        function useExperiment(obj, E)
            % show an experiment read elsewhere (fplot.load_experiment result), e.g. for mock-ups
            obj.E = E;
            obj.Highlight = '';                          % SV, November 29, 2026: I added (other mice)
            obj.Cache = containers.Map();
            obj.Views = containers.Map();                % SV, November 26, 2026: I added
            obj.V = [];
            obj.closeInfo(); obj.U.infoBtn.Enable = 'off';   % SV, November 26, 2026: I added (nothing shown yet)
            n = cellfun(@numel, E.runs);
            obj.status(sprintf('%d days, %d sessions (%s)', numel(n), sum(n), E.root));
            obj.fillDays();
            obj.fillMice();
            % SV, November 20, 2026: I changed
            % if ~isempty(E.days), obj.redraw(); end
            % to this: nothing is calculated until Calculate
            obj.U.calcBtn.Enable = onOff(~isempty(E.days));
            % SV, November 29, 2026: I changed
            % obj.hint('Pick a behavior, the day, bins and zone, then click Calculate.');
            % to this (the Days panel; Sam's Oxford comma):
            obj.hint('Pick a behavior, the days, bins, and zone, then click Calculate.');
            %
            obj.markStale('');
            %
        end

        % SV, November 21, 2026: I changed
        % function redraw(obj)
        % to this (Calculate passes true: steps 3 and 4 on the progress line, Stop between panels):
        function redraw(obj, withProgress)
            if nargin < 2, withProgress = false; end
        %
            if isempty(obj.E) || isempty(obj.E.days), return; end
            if obj.busy(), obj.status('Recording: Plot waits until the session ends.'); return; end
            obj.zoneRule();
            obj.syncControls();
            days = obj.viewDays();
            o = struct('id', obj.Sel.id, 'days', {days}, 'zone', obj.Sel.zone, 'bins', obj.Sel.bins, ...
                'mice', {obj.checkedMice()}, 'cache', obj.Cache, 'groupColours', obj.GroupColours);
            [o.silentHab, o.habBand] = obj.habEffective(days);     % SV, November 29, 2026: I added
            % SV, December 17, 2026: I added (Sam's "Normalize conflict days to habituation": on only where the box is
            % both ticked and usable, the same rule syncHabBoxes greys it by, so a tick left over from another
            % behavior cannot quietly change the numbers on one that has no habituation baseline)
            o.binPick = obj.Sel.binPick;   % SV, December 17, 2026: I added (which tones the Preference pages use)
            o.normHab = logical(obj.Sel.normHab) && o.habBand && ...
                ~any(strcmp(obj.Sel.id, {'reward_tone_iti', 'zone_tone_vs_iti', 'reward_tone_vs_iti', ...
                'platform_tone_vs_iti', 'avoid_vs_reward'}));
            %
            % SV, December 16, 2026: I added (Avoidance vs reward's two axes, fplot.axis_list ids)
            o.xAxis = obj.Sel.xAxis; o.yAxis = obj.Sel.yAxis;
            %
            key = obj.viewKey(days, o.mice);             % SV, November 26, 2026: I added (the choices now, see Views)
            if withProgress, o.progressFcn = @(f, what) obj.progress(3, f, what); end   % SV, November 21, 2026: I added
            obj.U.viewNote.Text = 'Calculating...';
            drawnow limitrate;
            % SV, November 21, 2026: I changed
            % obj.V = fplot.view_data(obj.E, o);
            % to this (the new numbers replace the old ones only when all are there, so a Stop keeps the old plots;
            % + the Day menu's name for several days, the numbers' title):
            vw = fplot.view_data(obj.E, o);
            if withProgress, obj.progress(4, 0, 'Drawing the plots'); end
            if numel(vw.days) > 1
                vw.dayLabel = obj.Sel.day;
                if isempty(vw.dayLabel), vw.dayLabel = 'All days'; end
            end
            obj.V = vw;
            %
            % SV, November 26, 2026: I added (remembered: these choices again show it with no Calculate)
            if isempty(obj.Views), obj.Views = containers.Map(); end
            obj.Views(key) = vw;
            %
            obj.drawOnly();
        end

        function drawOnly(obj)
            % draw obj.V (already calculated): plots, day names, the numbers
            obj.V.iconColour = obj.IconColour;           % SV, November 20, 2026: I added (the icons' accent colour)
            obj.V.yCap = obj.yMaxFor(obj.V.item.id);     % SV, November 29, 2026: I added (Sam's Y max, view only)
            obj.H = [];                                  % no relabel of the old plots while the layout moves
            obj.placeTable();                            % first: the plots' final size sets the day names
            % SV, November 29, 2026: I changed
            % obj.H = fplot.draw_view(obj.U.plotArea, obj.V, obj.Sel.showMice);
            % to this (+ each mouse's own style, the highlighted mouse and clicks on the lines):
            obj.H = fplot.draw_view(obj.U.plotArea, obj.V, obj.Sel.showMice, 'screen', obj.drawOpts());
            %
            % the window can still be settling its layout on the first draw: place the day names once more
            t = timer('StartDelay', 0.5, 'TimerFcn', @(~, ~) obj.relabel(), 'StopFcn', @(s, ~) delete(s));
            start(t);
            obj.U.viewNote.Text = obj.V.note;
            obj.U.viewNote.Tooltip = obj.V.note;         % SV, November 29, 2026: I added (a long note is cut off)
            obj.fillTableMenu();
            if obj.Sel.showTable, obj.fillTable(); end
            obj.U.saveBtn.Enable = 'on';
            obj.U.copyBtn.Enable = 'on';
            % SV, November 26, 2026: I added (the info always describes the plots shown)
            obj.U.infoBtn.Enable = 'on';
            if ~isempty(obj.InfoFig) && isvalid(obj.InfoFig), obj.fillInfo(); end
            %
        end

        % SV, November 26, 2026: I added (Sam: "there needs to be another button that opens an info tab on how that
        % data was calculated ... 1 explaining what freezing % means and how it is calculated, 1 explaining how the 3
        % tone bins are found and used for the calculations, and 1 explaining how all zones in calculated"; his pick
        % of the three mock-ups: A, its own window)
        function showInfo(obj)
            % open (or bring forward) the window saying how the plots shown were calculated (fplot.explain); while
            % it is open it follows the plots: a new Calculate or a view shown again rewrites it
            if isempty(obj.V), return; end
            if isempty(obj.InfoFig) || ~isvalid(obj.InfoFig)
                fp = obj.Fig.Position;
                w = 640; h = min(840, max(480, fp(4) - 80));
                obj.InfoFig = uifigure('Name', 'How these plots were calculated', 'Color', 'w', ...
                    'Position', [fp(1) + max(0, fp(3) - w - 30), fp(2) + max(0, fp(4) - h - 110), w, h]);
                obj.fillInfo();
                obj.InfoFig.AutoResizeChildren = 'off';  % else MATLAB skips SizeChangedFcn
                obj.InfoFig.SizeChangedFcn = @(~, ~) obj.fillInfo();     % a wider or narrower window re-wraps
            else
                obj.fillInfo();
            end
            try figure(obj.InfoFig); catch, end         % to the front
        end
        %

        function txt = copyAll(obj, toClipboard)
            % every table of the view, one block each (Copy numbers)
            if nargin < 2, toClipboard = true; end
            % SV, December 2, 2026: I added (the Photometry view copies its own numbers)
            if strcmp(obj.Mode, 'photometry') && ~isempty(obj.Phot), txt = obj.Phot.copyText(toClipboard); return; end
            %
            txt = '';
            for k = 1:size(obj.TableKeys, 1)
                txt = [txt, obj.tableText(k), newline]; %#ok<AGROW>
            end
            if toClipboard && ~isempty(txt), clipboard('copy', txt); end
        end

        % SV, November 20, 2026: I changed
        % function saveFigure(obj, file)
        %     % the plots exactly as shown, row names included, as a PNG (the window picture, cut to the plots).
        %     % R2020b's exportgraphics drops the row names (they are labels, not axes text) and fails on this panel.
        %     tmp = [tempname '.png'];
        %     exportapp(obj.Fig, tmp);
        %     img = imread(tmp);
        %     delete(tmp);
        %     fp = obj.Fig.Position;
        %     pp = getpixelposition(obj.U.plotArea, true);
        %     s = size(img, 2) / fp(3);                    % screen scaling (e.g. 1.5 on a 150% display)
        %     r = max(1, round((fp(4) - pp(2) - pp(4)) * s) + 1):min(size(img, 1), round((fp(4) - pp(2)) * s));
        %     c = max(1, round(pp(1) * s) + 1):min(size(img, 2), round((pp(1) + pp(3)) * s));
        %     imwrite(img(r, c, :), file);
        %     obj.say(sprintf('Plot: saved %s', file));
        % end
        % to this (Sam: "maybe a PDF instead. it needs to be a vectorized file that i can send to my professors and
        % the assets can adjusted in illustrator"):
        function saveFigure(obj, file)
            % the plots shown, redrawn on a hidden 11 x 8.5 in page (landscape) and printed: .pdf = vector (lines and
            % text stay editable in Illustrator), .png = 300 dpi. The page size is pinned (PaperPosition), the way
            % pma_extractor_SVv12 makes its report pages, so print does not crop or squash it.
            if isempty(obj.V), return; end
            pg = [11 8.5];
            f = figure('Visible', 'off', 'Color', 'w', 'Units', 'pixels', 'Position', [40 40 pg * 96], ...
                'PaperUnits', 'inches', 'PaperSize', pg, 'PaperPositionMode', 'manual', 'PaperPosition', [0 0 pg]);
            cl = onCleanup(@() close(f));
            if exist('theme', 'file') == 2, try theme(f, 'light'); catch, end, end   % R2025a+ dark theme
            % SV, November 29, 2026: I changed
            % fplot.draw_view(f, obj.V, obj.Sel.showMice, 'print');
            % to this (each mouse's own style and the highlighted mouse on the page too; no clicks there):
            op = obj.drawOpts();
            op.onMouse = [];
            fplot.draw_view(f, obj.V, obj.Sel.showMice, 'print', op);
            %
            [~, ~, ext] = fileparts(file);
            if strcmpi(ext, '.png')
                print(f, file, '-dpng', '-r300');
            else
                print(f, file, '-dpdf', '-painters');
            end
            obj.say(sprintf('Plot: saved %s', file));
        end
        %
        %
    end

    methods (Access = private)
        % SV, November 20, 2026: I changed
        % function build(obj)
        %     g = uigridlayout(obj.Host, [3 1]);
        %     g.RowHeight = {30, 22, '1x'};
        %     g.Padding = [8 8 8 8];
        %     top = uigridlayout(g, [1 3], 'Padding', 0);
        %     top.ColumnWidth = {110, '1x', 230};
        %     uibutton(top, 'Text', 'Open folder...', 'ButtonPushedFcn', @(~, ~) obj.pickRoot());
        %     obj.U.path = uilabel(top, 'Text', '', 'FontColor', [0.42 0.45 0.50]);
        %     uilabel(top, 'Text', ['Plot add-on ' FCXD_Plot_SVv1.VERSION], 'HorizontalAlignment', 'right', ...
        %         'FontColor', [0.42 0.45 0.50]);
        %     obj.U.status = uilabel(g, 'Text', 'Open an experiment folder.');
        %     obj.U.notes = uitextarea(g, 'Editable', 'off', 'Value', {''});
        % end
        % to this (the layout of mock-ups A, B and C in one tab):
        function build(obj)
            muted = [0.42 0.45 0.50];
            g = uigridlayout(obj.Host, [3 1]);
            g.RowHeight = {30, 18, '1x'};
            g.Padding = [8 8 8 8];
            g.RowSpacing = 6;
            % SV, November 29, 2026: I changed
            % top = uigridlayout(g, [1 8], 'Padding', 0, 'ColumnSpacing', 8);
            % top.ColumnWidth = {110, '1x', 30, 120, 86, 110, 110, 170};
            % to this (the Day menu leaves the top bar for the Days panel on the left, Sam's pick A):
            % SV, December 2, 2026: I changed
            % top = uigridlayout(g, [1 6], 'Padding', 0, 'ColumnSpacing', 8);
            % top.ColumnWidth = {110, '1x', 86, 110, 110, 170};
            % to this (+ the Behavior | Photometry switch after Open folder, Sam's look B):
            % SV, December 4, 2026: I changed
            % top = uigridlayout(g, [1 7], 'Padding', 0, 'ColumnSpacing', 8);
            % top.ColumnWidth = {110, 206, '1x', 86, 110, 110, 170};
            % to this (+ a "?" after Open folder, as the Run tab's beside Copy to Box):
            % SV, December 5, 2026: I changed
            % top = uigridlayout(g, [1 8], 'Padding', 0, 'ColumnSpacing', 8);
            % top.ColumnWidth = {110, 22, 206, '1x', 86, 110, 110, 170};
            % to this (+ the Tracking switch after the folder name, 0 px wide until the folder has DLC files; 1.2.0):
            top = uigridlayout(g, [1 9], 'Padding', 0, 'ColumnSpacing', 8);
            top.ColumnWidth = {110, 22, 206, '1x', 0, 86, 110, 110, 170};
            obj.U.top = top;
            %
            %
            %
            %
            uibutton(top, 'Text', 'Open folder...', 'ButtonPushedFcn', @(~, ~) obj.pickRoot());
            % SV, December 4, 2026: I added (Sam, 2026-12-04: "the same path instructions stuff i just did in run, we need
            % that here in plot so people understand which folder to point this app at": the text on hover, and in a
            % message box on a click)
            obj.U.folderHelp = uibutton(top, 'Text', '?', 'FontSize', 11, 'FontWeight', 'bold', ...
                'Tooltip', FCXD_Plot_SVv1.folderHelpText(), 'ButtonPushedFcn', @(~, ~) obj.showFolderHelp());
            %
            % SV, December 2, 2026: I added (the switch; the Photometry view is built at the end of build)
            obj.U.mode = segmented(top, {'Behavior', 'Photometry'}, {'behavior', 'photometry'}, 100, ...
                @(v) obj.setMode(v));
            %
            obj.U.path = uilabel(top, 'Text', '', 'FontColor', muted);
            % SV, December 5, 2026: I added (1.2.0, Sam: "if users want to use DLC data instead of Quicktrack ...";
            % his mock-up: a Tracking QuickTrack | DeepLabCut switch, shown only when the folder has DLC files)
            tk = uigridlayout(top, [1 2], 'Padding', 0, 'ColumnSpacing', 6, 'Visible', 'off');
            tk.ColumnWidth = {56, '1x'};
            uilabel(tk, 'Text', 'Tracking', 'FontWeight', 'bold');
            obj.U.tracking = segmented(tk, {'QuickTrack', 'DeepLabCut'}, {'quicktrack', 'dlc'}, 96, ...
                @(v) obj.setTracking(v));
            obj.U.trackingBox = tk;
            %
            % SV, November 29, 2026: I changed
            % uilabel(top, 'Text', 'Day', 'FontWeight', 'bold', 'HorizontalAlignment', 'right');
            % obj.U.day = uidropdown(top, 'Items', {'(no folder)'}, 'Enable', 'off', ...
            %     'ValueChangedFcn', @(s, ~) obj.setView('day', s.Value));
            % to this (Sam, 2026-11-29: "i want the day dropdown menu to be check boxes to i can select as many or
            % as few as i want to plot"; his pick of the mock-ups: A, a Days panel on the left; built in fillDays):
            obj.U.dayBoxes = gobjects(0);
            obj.U.dayQuick = gobjects(0);
            %
            obj.U.notesBtn = uibutton(top, 'Text', 'Notes', 'Enable', 'off', 'ButtonPushedFcn', @(~, ~) obj.showNotes());
            obj.U.saveBtn = uibutton(top, 'Text', 'Save figure...', 'Enable', 'off', ...
                'ButtonPushedFcn', @(~, ~) obj.pickSave());
            obj.U.copyBtn = uibutton(top, 'Text', 'Copy numbers', 'Enable', 'off', ...
                'ButtonPushedFcn', @(~, ~) obj.copyAll(true));
            % SV, November 21, 2026: I changed
            % uilabel(top, 'Text', ['Plot add-on ' FCXD_Plot_SVv1.VERSION], 'HorizontalAlignment', 'right', ...
            %     'FontColor', muted);
            % to this (Sam's version name, FCXD_Plot_SVv1.0.1):
            uilabel(top, 'Text', FCXD_Plot_SVv1.versionName(), 'HorizontalAlignment', 'right', 'FontColor', muted);
            %
            obj.U.status = uilabel(g, 'Text', 'Open an experiment folder.', 'FontColor', muted);

            body = uigridlayout(g, [1 2], 'Padding', 0, 'ColumnSpacing', 8);
            % SV, December 17, 2026: I changed
            % body.ColumnWidth = {220, '1x'};
            % to this (Sam's own wording for the new box, "Normalize conflict days to habituation", ran off the end of
            % a 220 px panel and read "...to habitua…". The words are his, so the panel gives them the room)
            body.ColumnWidth = {250, '1x'};
            %
            % SV, November 29, 2026: I changed
            % left = uigridlayout(body, [2 1], 'Padding', 0, 'RowSpacing', 8);
            % left.RowHeight = {'1x', 230};
            % to this (+ the Days panel between Behavior and Mice; fillDays sets its height):
            left = uigridlayout(body, [3 1], 'Padding', 0, 'RowSpacing', 8);
            left.RowHeight = {'1x', 82, 230};
            obj.U.left = left;
            %
            bp = uipanel(left, 'Title', 'Behavior', 'FontWeight', 'bold');
            obj.U.behPanel = bp;                         % SV, December 2, 2026: I added (hidden in the Photometry view)
            % SV, November 20, 2026: I changed
            % bg = uigridlayout(bp, [2 1], 'Padding', [4 4 4 4], 'RowSpacing', 2);
            % bg.RowHeight = {'1x', 16};
            % to this (+ a row for the icon colour menu, the same kind of menu as the group colours):
            % SV, November 29, 2026: I changed
            % bg = uigridlayout(bp, [3 1], 'Padding', [4 4 4 4], 'RowSpacing', 2);
            % bg.RowHeight = {'1x', 24, 16};
            % to this (+ a row for Sam's Y max, under Icon colour: his pick A):
            bg = uigridlayout(bp, [4 1], 'Padding', [4 4 4 4], 'RowSpacing', 2);
            bg.RowHeight = {'1x', 24, 24, 16};
            %
            %
            obj.U.tree = uitree(bg, 'SelectionChangedFcn', @(~, ev) obj.onBehaviour(ev.SelectedNodes));
            L = fplot.metric_list();
            % SV, December 17, 2026: I added (Sam, in the Rm C thread: "now you can also get rid of the tabs this was
            % designed to replace: reward, tone vs iti and platform, tone v iti". A hidden item gets no node, and no
            % empty section is drawn either; everything behind it still works, because Tone vs ITI is built from those
            % two pages, fplot.metric_list hidden)
            L = L(~[L.hidden]);
            %
            secs = unique({L.section}, 'stable');
            for s = 1:numel(secs)
                sn = uitreenode(obj.U.tree, 'Text', secs{s});
                for k = find(strcmp({L.section}, secs{s}))
                    uitreenode(sn, 'Text', sprintf('%s  (%s)', L(k).name, L(k).unit), 'NodeData', L(k).id);
                end
            end
            expand(obj.U.tree);
            % SV, November 20, 2026: I added (Sam: "change the accent color of the graphics from cajal brown to any of
            % the palette colors"; the menu "should mirror the one we already have", i.e. the group colour menu)
            ig = uigridlayout(bg, [1 2], 'Padding', 0, 'ColumnSpacing', 6);
            ig.ColumnWidth = {'fit', '1x'};
            uilabel(ig, 'Text', 'Icon colour', 'FontWeight', 'bold');
            obj.U.iconBtn = uibutton(ig, 'Text', '', 'FontSize', 11, 'ButtonPushedFcn', @(s, ~) obj.colourMenu(s));
            obj.U.iconBtn.UserData = '__icons__';
            obj.styleIconButton();
            %
            % SV, November 29, 2026: I added (Sam's Y max, his pick A of the mock-ups: under Icon colour)
            yg = uigridlayout(bg, [1 3], 'Padding', 0, 'ColumnSpacing', 6);
            yg.ColumnWidth = {'fit', 50, '1x'};
            uilabel(yg, 'Text', 'Y max', 'FontWeight', 'bold');
            obj.U.yMax = uieditfield(yg, 'text', 'Value', '', 'HorizontalAlignment', 'right', ...
                'Tooltip', ['Top of every y axis for this behavior, kept for next time. Points above it show as a ' ...
                'triangle with their value. Empty = automatic'], 'ValueChangedFcn', @(s, ~) obj.setYMax(s.Value));
            uilabel(yg, 'Text', 'empty = automatic', 'FontSize', 10, 'FontAngle', 'italic', 'FontColor', muted);
            %
            uilabel(bg, 'Text', 'BK''s script + your report (to confirm)', 'FontSize', 10, 'FontAngle', 'italic', ...
                'FontColor', muted);
            % SV, November 29, 2026: I added (Sam's Days panel, pick A: quick buttons, then a box per day)
            dp = uipanel(left, 'Title', 'Days', 'FontWeight', 'bold');
            obj.U.daysGrid = uigridlayout(dp, [2 2], 'Padding', [4 4 4 4], 'RowSpacing', 2, 'ColumnSpacing', 6);
            %
            mp = uipanel(left, 'Title', 'Mice', 'FontWeight', 'bold');
            obj.U.miceGrid = uigridlayout(mp, [1 2], 'Padding', [4 4 4 4], 'RowSpacing', 2, 'ColumnSpacing', 6);
            try obj.U.miceGrid.Scrollable = 'on'; catch, end
            obj.U.mice = gobjects(0);

            right = uigridlayout(body, [3 2], 'Padding', 0, 'RowSpacing', 6, 'ColumnSpacing', 8);
            right.RowHeight = {30, '1x', 0};             % numbers hidden until asked for (Sam, 2026-11-20)
            right.ColumnWidth = {'1x', 0};
            obj.U.right = right;
            % SV, November 26, 2026: I changed
            % ctl = uigridlayout(right, [1 8], 'Padding', 0, 'ColumnSpacing', 8);
            % ctl.Layout.Row = 1; ctl.Layout.Column = [1 2];
            % ctl.ColumnWidth = {96, 34, 246, 40, 260, 130, 130, '1x'};     % zone: 3 buttons since 2026-11-20
            % to this (+ the "How it's calculated" button after Show numbers, Sam's pick A):
            ctl = uigridlayout(right, [1 9], 'Padding', 0, 'ColumnSpacing', 8);
            ctl.Layout.Row = 1; ctl.Layout.Column = [1 2];
            % SV, December 9, 2026: I changed
            % ctl.ColumnWidth = {96, 34, 246, 40, 260, 130, 130, 160, '1x'};
            % to this (four Bins buttons of 66 px, FCXD_Plot_SVv1.5.0):
            % SV, December 17, 2026: I changed
            % ctl.ColumnWidth = {96, 34, 268, 40, 260, 130, 130, 160, '1x'};
            % to this (Sam, on an Avoidance vs reward screenshot: "formatting is a bit off here". Column 6 held "Show
            % each mouse", which moved to the Days panel this afternoon, and every control after it slid one column
            % left, so the Compare / X / Y menus landed on top of Show numbers and the Compare label was cut to "Co…".
            % Column 6 is now spare room that only Avoidance vs reward opens, syncAxisMenus, and EVERY child below
            % names its own column, so removing one can never shift the others again)
            ctl.ColumnWidth = {96, 34, 268, 40, 260, 0, 130, 160, '1x'};
            %
            %
            %
            % Sam, 2026-11-20: "i only want it to calculate when i go to that behavior tab and click 'calculate'"
            % (also reads new days: never on its own, never while recording)
            obj.U.calcBtn = uibutton(ctl, 'Text', 'Calculate', 'Enable', 'off', 'FontWeight', 'bold', ...
                'Tooltip', 'Read the days this plot needs (new sessions too) and calculate this plot only', ...
                'ButtonPushedFcn', @(~, ~) obj.calculate());
            % SV, December 16, 2026: I changed
            % uilabel(ctl, 'Text', 'Bins', 'FontWeight', 'bold');
            % to this (kept, so Avoidance vs reward can hide it and put Compare there: syncAxisMenus):
            obj.U.binsLblB = uilabel(ctl, 'Text', 'Bins', 'FontWeight', 'bold');
            %
            % SV, December 9, 2026: I changed
            % obj.U.bins = segmented(ctl, {'Each tone', '3 tones', 'All tones'}, {'each', 'three', 'all'}, 80, ...
            %     @(v) obj.setView('bins', v));
            % to this (FCXD_Plot_SVv1.5.0: + Session, the whole recording as one window, for days without tones such
            % as OFT; Sam's mock-up A picked in his place after 5 minutes. 66 px buttons, so the four take about the
            % room the three did):
            obj.U.bins = segmented(ctl, {'Each tone', '3 tones', 'All tones', 'Session'}, ...
                {'each', 'three', 'all', 'session'}, 66, @(v) obj.setView('bins', v));
            obj.U.bins.buttons(4).Tooltip = 'The whole recording as one window, so days without tones work too';
            %
            % SV, December 17, 2026: I added (Sam's pick B of the bin-picker mock-ups: on the Preference pages the
            % Bins cell holds buttons that TOGGLE, several at a time, saying which tones go into the numbers. Default
            % 1-3, his precedent. It sits in the same cell as the Bins picker and only one of the two is shown,
            % syncBinPick below, because on those pages the old picker changed nothing at all, which is the rule he
            % gave the same afternoon: a control that cannot change the analysis is greyed or gone)
            obj.U.binPick = multiToggle(ctl, {'1-3', '4-6', '7-9'}, 62, @(k, v) obj.onBinPick(k, v));
            % it shares the Bins cell with the picker above, so the toolbar keeps its columns whichever is shown
            obj.U.binPick.panel.Layout.Row = obj.U.bins.group.Layout.Row;
            obj.U.binPick.panel.Layout.Column = obj.U.bins.group.Layout.Column;
            for q = 1:numel(obj.U.binPick.buttons)
                obj.U.binPick.buttons(q).Tooltip = ['Which tones go into every number on this page. Several can be ' ...
                    'on at once; at least one stays on'];
            end
            %
            % SV, December 16, 2026: I changed
            % uilabel(ctl, 'Text', 'Zone', 'FontWeight', 'bold');
            % to this (kept, as the Bins label above):
            obj.U.zoneLblB = uilabel(ctl, 'Text', 'Zone', 'FontWeight', 'bold');
            %
            % SV, November 20, 2026: I changed
            % obj.U.zone = segmented(ctl, {'Whole box', 'Platform', 'Reward', 'Every zone'}, ...
            %     {'', 'platform', 'reward', '*'}, 84, @(v) obj.setView('zone', v));
            % to this (Sam: "for zone, the buttons should be platform, reward, all zones"; "All zones" = the whole box;
            % the every-zone grid is no longer offered, its code stays in fplot.view_data / draw_view):
            obj.U.zone = segmented(ctl, {'Platform', 'Reward', 'All zones'}, ...
                {'platform', 'reward', ''}, 84, @(v) obj.setView('zone', v));
            %
            % SV, December 17, 2026: I removed the "Show each mouse" box from this toolbar (Sam: "you can move the show
            % each mouse checkbox here too", meaning the Days panel, where buildDays now creates it under the
            % habituation boxes). It is the same obj.U.showMice, so syncControls and setView are unchanged.
            % obj.U.showMice = uicheckbox(ctl, 'Text', 'Show each mouse', 'Value', true, ...
            %     'ValueChangedFcn', @(s, ~) obj.setView('showMice', s.Value));
            %
            % Sam, 2026-11-20: "The raw data table doesn't need to show up automatically ... a button that drops it down"
            obj.U.numbersBtn = uibutton(ctl, 'state', 'Text', ['Show numbers ' char(9662)], 'Value', false, ...
                'ValueChangedFcn', @(s, ~) obj.toggleNumbers(s.Value));
            % SV, November 26, 2026: I added (Sam: "another button that opens an info tab on how that data was
            % calculated"; his pick of the mock-ups: A, its own window)
            obj.U.infoBtn = uibutton(ctl, 'Text', ['How it''s calculated ' char(8599)], 'Enable', 'off', ...
                'Tooltip', 'How the plots shown were calculated: the behavior, the bins and the zone', ...
                'ButtonPushedFcn', @(~, ~) obj.showInfo());
            %
            % SV, December 16, 2026: I added (Sam, on Avoidance vs reward: "can i chose what to plot on each axis? i
            % can have some common coparisons to preselect". Compare, X and Y sit in the Bins and Zone cells, which do
            % nothing for this behavior; syncControls shows one set or the other)
            [AXL, PRL] = fplot.axis_list();
            obj.U.cmpLbl = uilabel(ctl, 'Text', 'Compare', 'FontWeight', 'bold', 'Visible', 'off');
            obj.U.cmp = uidropdown(ctl, 'Items', [{'(your own)'}, {PRL.name}], 'ItemsData', [{''}, {PRL.id}], ...
                'Visible', 'off', 'Tooltip', 'A ready-made pair of axes', ...
                'ValueChangedFcn', @(s, ~) obj.setPair(s.Value));
            obj.U.xLbl = uilabel(ctl, 'Text', 'X', 'FontWeight', 'bold', 'Visible', 'off');
            obj.U.xAxis = uidropdown(ctl, 'Items', {AXL.name}, 'ItemsData', {AXL.id}, 'Visible', 'off', ...
                'Tooltip', 'What the across axis shows, one number per mouse per day', ...
                'ValueChangedFcn', @(s, ~) obj.setAxis('xAxis', s.Value));
            obj.U.yLbl = uilabel(ctl, 'Text', 'Y', 'FontWeight', 'bold', 'Visible', 'off');
            obj.U.yAxis = uidropdown(ctl, 'Items', {AXL.name}, 'ItemsData', {AXL.id}, 'Visible', 'off', ...
                'Tooltip', 'What the up axis shows, one number per mouse per day', ...
                'ValueChangedFcn', @(s, ~) obj.setAxis('yAxis', s.Value));
            % SV, December 17, 2026: I changed
            % cells = {obj.U.cmpLbl, 2; obj.U.cmp, 3; obj.U.xLbl, 4; obj.U.xAxis, 5; obj.U.yLbl, 6; obj.U.yAxis, 7};
            % for q = 1:size(cells, 1), cells{q, 1}.Layout.Row = 1; cells{q, 1}.Layout.Column = cells{q, 2}; end
            % to this (the six scatter controls sit in their own bar spanning the Bins and Zone cells plus the spare
            % column, instead of taking cells 2 to 7 one by one, which ran into Show numbers. Inside it the labels
            % take what they need and the three menus share the rest, so none of them is cut off)
            obj.U.axisBar = uigridlayout(ctl, [1 6], 'Padding', 0, 'ColumnSpacing', 6, 'Visible', 'off');
            obj.U.axisBar.ColumnWidth = {'fit', '1x', 'fit', '1x', 'fit', '1x'};
            obj.U.axisBar.Layout.Row = 1; obj.U.axisBar.Layout.Column = [2 6];
            axKids = [obj.U.cmpLbl, obj.U.cmp, obj.U.xLbl, obj.U.xAxis, obj.U.yLbl, obj.U.yAxis];
            for q = 1:numel(axKids)
                axKids(q).Parent = obj.U.axisBar;
                % a child keeps the Layout it had under the old parent, so cells 2 to 7 came across into a
                % six-column bar and the menus landed on top of each other (seen on the first screenshot)
                axKids(q).Layout.Row = 1;
                axKids(q).Layout.Column = q;
                axKids(q).Visible = 'on';   % the bar itself carries the showing and hiding now
            end
            %
            % every toolbar child names its own column (see the note on ColumnWidth above)
            obj.U.calcBtn.Layout.Column = 1;
            obj.U.binsLblB.Layout.Column = 2;
            obj.U.bins.group.Layout.Column = 3;
            obj.U.binPick.panel.Layout.Column = 3;
            obj.U.zoneLblB.Layout.Column = 4;
            obj.U.zone.group.Layout.Column = 5;
            obj.U.numbersBtn.Layout.Column = 7;
            obj.U.infoBtn.Layout.Column = 8;
            %
            obj.U.viewNote = uilabel(ctl, 'Text', '', 'FontAngle', 'italic', 'FontColor', muted);
            try obj.U.viewNote.WordWrap = 'on'; catch, end   % SV, November 29, 2026: I added (two lines fit the row)
            obj.U.plotArea = uipanel(right, 'BorderType', 'none');
            obj.U.plotArea.Layout.Row = 2; obj.U.plotArea.Layout.Column = [1 2];
            obj.U.tablePanel = uipanel(right);
            obj.U.tablePanel.Layout.Row = 3; obj.U.tablePanel.Layout.Column = [1 2];
            tg = uigridlayout(obj.U.tablePanel, [3 3], 'Padding', [6 4 6 4], 'RowSpacing', 4, 'ColumnSpacing', 6);
            tg.RowHeight = {24, 18, '1x'};
            tg.ColumnWidth = {270, 64, '1x'};
            obj.U.tableWhich = uidropdown(tg, 'Items', {' '}, 'ValueChangedFcn', @(~, ~) obj.fillTable());
            uibutton(tg, 'Text', 'Copy', 'ButtonPushedFcn', @(~, ~) obj.copyTable());
            obj.U.tableTitle = uilabel(tg, 'Text', '', 'FontWeight', 'bold');
            obj.U.tableTitle.Layout.Row = 2; obj.U.tableTitle.Layout.Column = [1 3];
            obj.U.table = uitable(tg, 'RowName', {}, 'FontSize', 11);
            obj.U.table.Layout.Row = 3; obj.U.table.Layout.Column = [1 3];
            % day names and bolts are placed in pixels: place them again when the plots change size
            obj.U.plotArea.AutoResizeChildren = 'off';
            obj.U.plotArea.SizeChangedFcn = @(~, ~) obj.relabel();
            obj.syncControls();
            % SV, December 2, 2026: I added (FCXD_Plot_SVv1.1.0: the Photometry view in the same two cells, hidden until
            % the switch says Photometry; the grids are trimmed back to their own rows afterwards, since a component
            % added to a full grid makes it grow)
            obj.Phot = fphot.View(obj.photHost(), left, [1 1], body, [1 2]);
            left.RowHeight = left.RowHeight(1:3);
            body.RowHeight = body.RowHeight(1);
            %
        end
        %
        % SV, December 2, 2026: I added the three methods below (the Photometry view).
        function h = photHost(obj)
            % what the Photometry view may ask the shell for (it shares the folder, Days, Mice and group colours)
            % SV, December 3, 2026: I changed
            % h = struct('root', @() obj.Root, 'listing', @() obj.E, 'days', @() obj.viewDays(), ...
            %     'mice', @() obj.checkedMice(), 'groupStyle', @(g) fplot.group_style(g, obj.GroupColours), ...
            %     'busy', @() obj.busy(), 'status', @(m) obj.status(m), 'say', @(m) obj.say(m), ...
            %     'changed', @() obj.photChanged());
            % to this (+ the icon colour, so the Photometry rows' icons match the Behavior view's):
            % SV, December 3, 2026: I changed
            % h = struct('root', @() obj.Root, 'listing', @() obj.E, 'days', @() obj.viewDays(), ...
            %     'mice', @() obj.checkedMice(), 'groupStyle', @(g) fplot.group_style(g, obj.GroupColours), ...
            %     'busy', @() obj.busy(), 'status', @(m) obj.status(m), 'say', @(m) obj.say(m), ...
            %     'changed', @() obj.photChanged(), 'iconColour', @() obj.IconColour);
            % to this (+ the settings folder, where the Photometry Y axis boxes are kept, like the Behavior Y max):
            % SV, December 4, 2026: I changed
            % h = struct('root', @() obj.Root, 'listing', @() obj.E, 'days', @() obj.viewDays(), ...
            %     'mice', @() obj.checkedMice(), 'groupStyle', @(g) fplot.group_style(g, obj.GroupColours), ...
            %     'busy', @() obj.busy(), 'status', @(m) obj.status(m), 'say', @(m) obj.say(m), ...
            %     'changed', @() obj.photChanged(), 'iconColour', @() obj.IconColour, ...
            %     'settingsDir', @() obj.SettingsDir);
            % to this (+ the Silent tones box: Hab only pools the entries and exits, Sam 2026-12-04):
            % SV, December 5, 2026: I changed
            % h = struct('root', @() obj.Root, 'listing', @() obj.E, 'days', @() obj.viewDays(), ...
            %     'mice', @() obj.checkedMice(), 'groupStyle', @(g) fplot.group_style(g, obj.GroupColours), ...
            %     'busy', @() obj.busy(), 'status', @(m) obj.status(m), 'say', @(m) obj.say(m), ...
            %     'changed', @() obj.photChanged(), 'iconColour', @() obj.IconColour, ...
            %     'settingsDir', @() obj.SettingsDir, 'silentHab', @() logical(obj.Sel.silentHab), ...
            %     'highlight', @() obj.Highlight);
            % to this (+ tracking, the Tracking switch, 1.2.0):
            % SV, December 7, 2026: I changed
            % h = struct('root', @() obj.Root, 'listing', @() obj.E, 'days', @() obj.viewDays(), ...
            %     'mice', @() obj.checkedMice(), 'groupStyle', @(g) fplot.group_style(g, obj.GroupColours), ...
            %     'busy', @() obj.busy(), 'status', @(m) obj.status(m), 'say', @(m) obj.say(m), ...
            %     'changed', @() obj.photChanged(), 'iconColour', @() obj.IconColour, ...
            %     'settingsDir', @() obj.SettingsDir, 'silentHab', @() logical(obj.Sel.silentHab), ...
            %     'highlight', @() obj.Highlight, 'tracking', @() obj.Tracking);
            % to this (+ hideDays: the TMS events fold the Days panel away, Sam: "for the TMS photometry this window
            % doesn't make any sense"):
            h = struct('root', @() obj.Root, 'listing', @() obj.E, 'days', @() obj.viewDays(), ...
                'mice', @() obj.checkedMice(), 'groupStyle', @(g) fplot.group_style(g, obj.GroupColours), ...
                'busy', @() obj.busy(), 'status', @(m) obj.status(m), 'say', @(m) obj.say(m), ...
                'changed', @() obj.photChanged(), 'iconColour', @() obj.IconColour, ...
                'settingsDir', @() obj.SettingsDir, 'silentHab', @() logical(obj.Sel.silentHab), ...
                'highlight', @() obj.Highlight, 'tracking', @() obj.Tracking, 'hideDays', @(tf) obj.hideDays(tf), ...
                'groupsChanged', @() obj.groupsChanged());   % SV, December 7, 2026: I added groupsChanged (Sam's pick B)
            %
            %
            %
            %
            %
        end

        function photChanged(obj)
            % the Photometry view drew or found something: Save figure, Copy numbers and Notes follow it
            if ~strcmp(obj.Mode, 'photometry') || isempty(obj.Phot), return; end
            obj.U.saveBtn.Enable = onOff(obj.Phot.hasPlot());
            obj.U.copyBtn.Enable = onOff(obj.Phot.hasPlot());
            n = numel(obj.allNotes());
            obj.U.notesBtn.Text = sprintf('Notes (%d)', n);
            obj.U.notesBtn.Enable = onOff(n > 0);
        end

        function c = allNotes(obj)
            c = cell(0, 1);
            if ~isempty(obj.E) && isfield(obj.E, 'notes'), c = obj.E.notes(:); end
            if ~isempty(obj.Phot), c = [c; obj.Phot.Notes(:)]; end
        end
        %

        function pickRoot(obj)
            start = obj.Root;
            if isempty(start), start = pwd; end
            if obj.Calculating, return; end              % SV, November 21, 2026: I added (Stop Calculate first)
            d = uigetdir(start, 'Experiment folder (holds the Day folders)');
            if ischar(d), obj.openRoot(d); end
        end

        function tf = busy(obj)
            tf = isfield(obj.Info, 'isBusy') && isa(obj.Info.isBusy, 'function_handle') && obj.Info.isBusy();
        end

        function status(obj, msg)
            % SV, December 7, 2026: I changed
            % if isfield(obj.U, 'status') && isvalid(obj.U.status), obj.U.status.Text = msg; end
            % to this (the group mismatch line is red and bold, Sam: "if there is any mismatch there is a problem";
            % every other line in the usual grey):
            if isfield(obj.U, 'status') && isvalid(obj.U.status)
                obj.U.status.Text = msg;
                if contains(msg, 'Group mismatch')
                    obj.U.status.FontColor = [0.80 0.15 0.10]; obj.U.status.FontWeight = 'bold';
                else
                    obj.U.status.FontColor = [0.42 0.45 0.50]; obj.U.status.FontWeight = 'normal';
                end
            end
            %
        end

        function say(obj, msg)
            if isfield(obj.Info, 'say') && isa(obj.Info.say, 'function_handle'), obj.Info.say(msg); end
        end

        % SV, November 20, 2026: I added the methods below.
        % SV, November 29, 2026: I changed
        % function fillDays(obj)
        %     d = obj.E.days;
        %     if isempty(d)
        %         obj.U.day.Items = {'(no days)'}; obj.U.day.Enable = 'off';
        %         return;
        %     end
        %     % SV, November 21, 2026: I changed
        %     % if numel(d) > 1, items = [d, {'All days'}]; else, items = d; end
        %     % to this (+ the day groups after the single days, All days last; Sam picked these names):
        %     items = d;
        %     if numel(d) > 1, items = [d, FCXD_Plot_SVv1.dayGroups(d), {'All days'}]; end
        %     %
        %     obj.U.day.Items = items;
        %     obj.U.day.Enable = 'on';
        %     if ~any(strcmp(items, obj.Sel.day)), obj.Sel.day = items{end}; end    % All days first (layout C)
        %     obj.U.day.Value = obj.Sel.day;
        % end
        % to this (Sam, 2026-11-29: "i want the day dropdown menu to be check boxes to i can select as many or as few
        % as i want to plot"; his pick A: a Days panel on the left. Hab / Conflict / All / None tick the old menu's
        % groups. Every day is ticked when a folder opens, as All days was; the same folder again keeps the ticks):
        function fillDays(obj)
            d = {};
            if ~isempty(obj.E), d = obj.E.days; end
            % the ticks: a name (All days, a group, one day) is worked out again for these days; a list keeps the days
            % still there (none left = All days)
            [gn, ~] = FCXD_Plot_SVv1.dayGroups(d);
            if isempty(obj.Sel.day) || strcmp(obj.Sel.day, 'All days') || isempty(d)
                [obj.Sel.days, obj.Sel.day] = obj.resolveDay('All days');
            elseif any(strcmp([gn, d], obj.Sel.day))
                [obj.Sel.days, obj.Sel.day] = obj.resolveDay(obj.Sel.day);
            else
                [obj.Sel.days, obj.Sel.day] = obj.resolveDay(obj.Sel.days);
                if isempty(obj.Sel.days), [obj.Sel.days, obj.Sel.day] = obj.resolveDay('All days'); end
            end
            % two columns: habituation days | the others (no habituation days: the days in order, top to bottom)
            hab = d(startsWith(lower(d), 'hab'));
            rest = d(~startsWith(lower(d), 'hab'));
            if ~isempty(hab) && ~isempty(rest)
                cols = {hab, rest};
            else
                h = ceil(numel(d) / 2);
                cols = {d(1:h), d(h + 1:end)};
            end
            nRows = max(1, max(cellfun(@numel, cols)));
            g = obj.U.daysGrid;
            delete(g.Children);
            g.RowHeight = [{24}, repmat({22}, 1, nRows)];
            g.ColumnWidth = {'1x', '1x'};
            q = uigridlayout(g, [1 4], 'Padding', 0, 'ColumnSpacing', 4);
            q.Layout.Row = 1; q.Layout.Column = [1 2];
            q.ColumnWidth = {'fit', 'fit', 'fit', 'fit'};
            names = {'Hab', 'Conflict', 'All', 'None'};
            targets = {'All habituation days', 'All conflict days', 'All days', {}};
            tips = {'Tick all habituation days', 'Tick all conflict days (training and retrieval)', 'Tick every day', ...
                'Untick every day'};
            obj.U.dayQuick = gobjects(0);
            for k = 1:numel(names)
                b = uibutton(q, 'Text', names{k}, 'FontSize', 11, 'Tooltip', tips{k}, ...
                    'ButtonPushedFcn', @(~, ~) obj.onDayQuick(targets{k}));
                on = ~isempty(d);
                if k <= 2, on = any(strcmp(gn, targets{k})); end   % a group with no days: its button is off
                b.Enable = onOff(on);
                obj.U.dayQuick(k) = b;
            end
            obj.U.dayBoxes = gobjects(0);
            for c = 1:2
                for i = 1:numel(cols{c})
                    cb = uicheckbox(g, 'Text', cols{c}{i}, 'Value', any(strcmp(obj.Sel.days, cols{c}{i})), ...
                        'ValueChangedFcn', @(~, ~) obj.onDayBox());
                    cb.Layout.Row = 1 + i; cb.Layout.Column = c;
                    cb.UserData = cols{c}{i};
                    obj.U.dayBoxes(end + 1) = cb;
                end
            end
            % SV, November 29, 2026: I changed
            % obj.U.left.RowHeight{2} = 58 + 24 * nRows;  % title, padding, the buttons, a row per day
            % to this (+ Sam's two boxes under the days, his pick A: "Silent tones during habituation" and the Hab
            % baseline band, both ticked by default; syncControls greys out the one that changes nothing):
            g.RowHeight = [g.RowHeight, {22, 22}];
            % SV, December 4, 2026: I changed
            % obj.U.silentBox = uicheckbox(g, 'Text', 'Silent tones during habituation', 'Value', obj.Sel.silentHab, ...
            %     'Tooltip', ['Habituation tones are set but silent. Ticked: on habituation days the percent, per-minute ' ...
            %     'and speed behaviors pool each tone with the ITI after it (the same number in both rows), and counts ' ...
            %     'and times keep the silent tone windows and ITIs apart, marked'], ...
            %     'ValueChangedFcn', @(s, ~) obj.setView('silentHab', s.Value));
            % to this (Sam, 2026-12-04: with only habituation days ticked, every behavior and the Photometry entries
            % and exits pool each silent tone with its ITI in one row; the Photometry view follows the box too):
            obj.U.silentBox = uicheckbox(g, 'Text', 'Silent tones during habituation', 'Value', obj.Sel.silentHab, ...
                'Tooltip', ['Habituation tones are set but silent. Ticked, with only habituation days ticked, every ' ...
                'behavior pools each silent tone with the ITI after it in one row (Photometry, the entries and exits ' ...
                'too). With other days ticked as well, the percent, per-minute, and speed behaviors pool them on the ' ...
                'habituation days (the same number in both rows), and counts and times keep them apart'], ...
                'ValueChangedFcn', @(s, ~) obj.onSilentBox(s.Value));
            %
            obj.U.silentBox.Layout.Row = nRows + 2; obj.U.silentBox.Layout.Column = [1 2];
            obj.U.bandBox = uicheckbox(g, 'Text', 'Hab baseline band', 'Value', obj.Sel.habBand, ...
                'Tooltip', ['The habituation days'' mean (SEM band, dashed line) behind the other days, worked out ' ...
                'from the habituation days in the folder even when they are not ticked'], ...
                'ValueChangedFcn', @(s, ~) obj.setView('habBand', s.Value));
            obj.U.bandBox.Layout.Row = nRows + 3; obj.U.bandBox.Layout.Column = [1 2];
            % SV, December 17, 2026: I added (Sam, in the Rm C thread, picking where the switch goes: "i like 1. and you
            % can move the show each mouse checkbox here too", then "just specify normalize conflict days to
            % habituation". So two more boxes under the Hab ones: the normalization, and Show each mouse, which leaves
            % the top toolbar. syncHabBoxes greys the normalization out when no habituation day is ticked or the
            % behavior has no habituation baseline)
            g.RowHeight = [g.RowHeight, {22, 22}];
            obj.U.normBox = uicheckbox(g, 'Text', 'Normalize conflict days to habituation', ...
                'Value', obj.Sel.normHab, ...
                'Tooltip', ['Each mouse''s own habituation mean becomes its 0, and the conflict days show the change ' ...
                'from it. The same number the Hab baseline band is drawn from, per mouse, zone and row'], ...
                'ValueChangedFcn', @(s, ~) obj.setView('normHab', s.Value));
            obj.U.normBox.Layout.Row = nRows + 4; obj.U.normBox.Layout.Column = [1 2];
            obj.U.showMice = uicheckbox(g, 'Text', 'Show each mouse', 'Value', obj.Sel.showMice, ...
                'ValueChangedFcn', @(s, ~) obj.setView('showMice', s.Value));
            obj.U.showMice.Layout.Row = nRows + 5; obj.U.showMice.Layout.Column = [1 2];
            obj.U.left.RowHeight{2} = 58 + 24 * nRows + 96;  % title, padding, the buttons, a row per day, 4 boxes
            %
            %
            % SV, December 7, 2026: I added (folded away while a TMS event is shown, hideDays)
            if obj.DaysHidden, obj.U.left.RowHeight{2} = 0; end
            %
        end

        % SV, December 7, 2026: I added (Sam, on the Days panel beside a TMS plot: "for the TMS photometry this window
        % doesn't make any sense, so you might need to update it". The TMS day panel picks the recordings, so the Days
        % panel folds away while a TMS event is shown and comes back for every other view; its ticks are kept)
        function hideDays(obj, tf)
            tf = logical(tf) && strcmp(obj.Mode, 'photometry');   % (the Behavior view always shows them)
            if tf == obj.DaysHidden, return; end
            obj.DaysHidden = tf;
            dp = obj.U.daysGrid.Parent;
            dp.Visible = onOff(~tf);
            if tf
                obj.U.left.RowHeight{2} = 0;
            else
                obj.fillDays();
            end
        end
        %

        % SV, November 29, 2026: I added the functions below (silent habituation tones and the Hab baseline band)
        function [silent, band] = habEffective(obj, days)
            % what the two boxes do for these days: silent = a ticked Hab day is shown as silent tones; band = the
            % Hab baseline band is drawn (Hab days in the folder, a non-Hab day shown, and silent tones on or no Hab
            % day ticked, since without the box ticked a Hab day is today's plot)
            if nargin < 2, days = obj.viewDays(); end
            allDays = {};
            if ~isempty(obj.E), allDays = obj.E.days; end
            habTicked = any(startsWith(lower(days), 'hab'));
            silent = logical(obj.Sel.silentHab) && habTicked;
            band = logical(obj.Sel.habBand) && any(startsWith(lower(allDays), 'hab')) && ...
                any(~startsWith(lower(days), 'hab')) && (logical(obj.Sel.silentHab) || ~habTicked);
        end

        % SV, December 4, 2026: I added (Sam, 2026-12-04: Hab only = tone + ITI pooled, one row; fplot.view_data habOnly)
        function tf = habOnlyView(obj)
            % only Hab days ticked and Silent tones during habituation ticked
            days = obj.viewDays();
            tf = ~isempty(days) && all(startsWith(lower(days), 'hab')) && logical(obj.Sel.silentHab);
        end
        %

        function syncHabBoxes(obj)
            % the boxes show Sel; one that changes nothing for the days ticked is greyed out
            if ~isfield(obj.U, 'silentBox') || ~isvalid(obj.U.silentBox), return; end
            days = obj.viewDays();
            allDays = {};
            if ~isempty(obj.E), allDays = obj.E.days; end
            habTicked = any(startsWith(lower(days), 'hab'));
            obj.U.silentBox.Value = logical(obj.Sel.silentHab);
            obj.U.bandBox.Value = logical(obj.Sel.habBand);
            obj.U.silentBox.Enable = onOff(habTicked);
            obj.U.bandBox.Enable = onOff(any(startsWith(lower(allDays), 'hab')) && ...
                any(~startsWith(lower(days), 'hab')) && (logical(obj.Sel.silentHab) || ~habTicked));
            % SV, December 17, 2026: I added (the normalization needs the same thing the band needs, a habituation day
            % in the folder and a conflict day to show the change on, and a behavior that HAS a habituation baseline.
            % Tone preference and the tone vs ITI pages have none, since no tone played then)
            if isfield(obj.U, 'normBox') && isvalid(obj.U.normBox)
                L = fplot.metric_list();
                it = L(strcmp({L.id}, obj.Sel.id));
                canNorm = ~isempty(it) && ~any(strcmp(obj.Sel.id, {'reward_tone_iti', 'zone_tone_vs_iti', ...
                    'reward_tone_vs_iti', 'platform_tone_vs_iti', 'avoid_vs_reward'}));
                obj.U.normBox.Value = logical(obj.Sel.normHab);
                obj.U.normBox.Enable = onOff(canNorm && strcmp(obj.U.bandBox.Enable, 'on'));
            end
            %
        end
        %

        % SV, December 17, 2026: I added (Sam's bin buttons, his pick B. The Bins cell shows ONE of the two pickers:
        % the Preference pages use the toggles, because on them the old Each tone / 3 tones / All tones / Session
        % picker changed nothing, and every other behavior keeps the old picker, because there the toggles would.
        % That is his rule of the same afternoon, a control that cannot change the analysis does not sit there live)
        % SV, December 17, 2026: I added (the timecourse Preference pages, where only Each tone and 3 tones apply)
        % SV, December 17, 2026: I added (this tab's own bins, the default being tones 1-3, his precedent)
        function p = binPickFor(obj, id)
            p = [true false false];
            if isempty(obj.BinPicks), obj.BinPicks = containers.Map(); end
            if isKey(obj.BinPicks, id)
                q = logical(obj.BinPicks(id));
                if numel(q) == numel(p) && any(q), p = q; end
            end
        end

        function tf = binsLimited(obj)
            tf = any(strcmp(obj.Sel.id, {'reward_pref', 'reward_tone_iti'}));
        end

        function tf = binsArePick(obj)
            % SV, December 17, 2026: I changed this list (it held the two timecourse pages as well until Sam said of
            % Place preference "we only need each tone and 3 tones, with 3 tones as default", which is the grouping
            % picker, not the filter. So the toggles live on the PAIRED pages, whose bars are one number per day)
            tf = any(strcmp(obj.Sel.id, {'platform_vs_reward', 'zone_tone_vs_iti', 'reward_tone_vs_iti', ...
                'platform_tone_vs_iti'}));
        end

        function syncBinPick(obj)
            if ~isfield(obj.U, 'binPick') || ~isvalid(obj.U.binPick.panel), return; end
            on = obj.binsArePick();
            obj.U.binPick.panel.Visible = onOff(on);
            obj.U.bins.group.Visible = onOff(~on);
            obj.U.binsLblB.Text = 'Bins';
            % SV, December 17, 2026: I added (Sam, on the Place preference page: "we only need each tone and 3 tones,
            % with 3 tones as default". It is a timecourse, so All tones and Session would draw one point per day,
            % which is what Platform vs reward's bars already are. They are greyed rather than taken away, his rule of
            % the same afternoon, and the tooltip says where that number lives)
            if ~on
                lim = obj.binsLimited();
                for q = 3:4
                    obj.U.bins.buttons(q).Enable = onOff(~lim);
                    if lim
                        obj.U.bins.buttons(q).Tooltip = ['This page is a timecourse. For one number per day use ' ...
                            'Platform vs reward, whose bars are the day'];
                    end
                end
                if lim && any(strcmp(obj.Sel.bins, {'all', 'session'})), obj.Sel.bins = 'three'; pick(obj.U.bins, 'three'); end
            end
            %
            if on
                p = obj.Sel.binPick;
                if numel(p) ~= numel(obj.U.binPick.buttons), p = [true, false(1, numel(obj.U.binPick.buttons) - 1)]; end
                for k = 1:numel(obj.U.binPick.buttons), obj.U.binPick.buttons(k).Value = logical(p(k)); end
            end
        end

        function onBinPick(obj, k, v)
            % one bin button: at least one stays on, so unticking the last one puts it straight back
            % SV, December 17, 2026: the name is bp, not p: checkcode read "p" as assigned and unused, because the
            % early return below leaves it so on the one path that puts a button back
            bp = logical(obj.Sel.binPick);
            if numel(bp) ~= numel(obj.U.binPick.buttons), bp = [true, false(1, numel(obj.U.binPick.buttons) - 1)]; end
            bp(k) = v;
            if ~any(bp)
                obj.U.binPick.buttons(k).Value = true;
                obj.status('At least one bin stays on: the page needs some tones to average.');
                return;
            end
            if isempty(obj.BinPicks), obj.BinPicks = containers.Map(); end
            obj.BinPicks(obj.Sel.id) = bp;         % this tab's own bins, kept while the window is open
            obj.setView('binPick', bp);
        end
        %

        % SV, December 4, 2026: I added (the Silent tones box changes the Photometry view's Hab-only rows too)
        function onSilentBox(obj, v)
            obj.setView('silentHab', v);
            if ~isempty(obj.Phot), obj.Phot.selectionChanged(); end
        end
        %

        function onDayBox(obj)
            % a day's box: the ticked days, in experiment order (Calculate lights, or a view calculated before comes back)
            b = obj.U.dayBoxes;
            obj.setView('days', arrayfun(@(c) c.UserData, b([b.Value]), 'UniformOutput', false));
            if ~isempty(obj.Phot), obj.Phot.selectionChanged(); end   % SV, December 2, 2026: I added
        end

        function onDayQuick(obj, target)
            % Hab / Conflict / All tick a group of days (the old menu's names); None unticks every day
            if iscell(target), obj.setView('days', target); else, obj.setView('day', target); end
            if ~isempty(obj.Phot), obj.Phot.selectionChanged(); end   % SV, December 2, 2026: I added
        end

        function [days, label] = resolveDay(obj, x)
            % the days and the name for x: 'All days', a group ('All conflict days'), one day, or a list of days.
            % days come back in experiment order; a list gets its name from dayLabel
            allDays = {};
            if ~isempty(obj.E), allDays = obj.E.days; end
            if iscell(x)
                days = allDays(ismember(allDays, x));
                label = obj.dayLabel(days);
                return;
            end
            [gn, gm] = FCXD_Plot_SVv1.dayGroups(allDays);
            if isempty(x) || strcmp(x, 'All days')
                days = allDays; label = 'All days';
            elseif any(strcmp(gn, x))
                days = gm{strcmp(gn, x)}; label = x;
            else
                days = allDays(strcmp(allDays, x)); label = x;
            end
        end

        function s = dayLabel(obj, days)
            % the name of a set of ticked days: All days, a group's name, the one day, or the days ("TrainD1,
            % TrainD4, and Retr"); it titles the numbers and the "How it's calculated" line
            allDays = {};
            if ~isempty(obj.E), allDays = obj.E.days; end
            [gn, gm] = FCXD_Plot_SVv1.dayGroups(allDays);
            k = find(cellfun(@(m) isequal(m, days), gm), 1);
            if isempty(days)
                s = '';
            elseif numel(days) == 1
                s = days{1};
            elseif isequal(days, allDays)
                s = 'All days';
            elseif ~isempty(k)
                s = gn{k};
            else
                s = dayListText(days);
            end
        end
        %

        function fillMice(obj)
            delete(obj.U.miceGrid.Children);
            mice = {}; grp = {};
            % SV, November 20, 2026: I changed (the list from the folder names when nothing is read yet)
            % for d = 1:numel(obj.E.runs)
            %     R = obj.E.runs{d};
            % to this:
            for d = 1:numel(obj.E.days)
                if isfield(obj.E, 'list'), R = obj.E.list{d}; R = R([R.live]); else, R = obj.E.runs{d}; end
            %
                for i = 1:numel(R)
                    if ~any(strcmp(mice, R(i).mouse)), mice{end + 1} = R(i).mouse; grp{end + 1} = R(i).group; end %#ok<AGROW>
                end
            end
            % one block per group, control first (Sam, 2026-11-20: a control group and one or more experimental
            % groups, usually Sham and TMS); a group's own box shows or hides all its mice
            ug = unique(grp);
            % Sam, 2026-11-20: "let me chose the color for each experimental group" (A, a menu on each group)
            % SV, December 17, 2026: I changed
            % [gNames, gCols, gRank, gPal, gCtrl] = fplot.group_style(ug, obj.GroupColours);
            % [~, go] = sort(gRank);
            % ug = ug(go); gNames = gNames(go); gCols = gCols(go, :); gPal = gPal(go); gCtrl = gCtrl(go);
            % to this (gCtrl is gone: the control group has a colour menu like every other group now, below)
            [gNames, gCols, gRank, gPal] = fplot.group_style(ug, obj.GroupColours);
            [~, go] = sort(gRank);
            ug = ug(go); gNames = gNames(go); gCols = gCols(go, :); gPal = gPal(go);
            %
            multi = ~(numel(ug) == 1 && isempty(ug{1}));
            inG = cell(1, numel(ug));
            heights = {};
            for k = 1:numel(ug)
                in = find(strcmp(grp, ug{k}));
                [~, o] = sort(mice(in));
                inG{k} = in(o);
                if multi, heights{end + 1} = 22; end %#ok<AGROW>
                % SV, November 29, 2026: I changed
                % heights = [heights, repmat({18}, 1, ceil(numel(in) / 2))]; %#ok<AGROW>
                % to this (one mouse per row, with its key: Sam's "combine them" of B and C):
                heights = [heights, repmat({20}, 1, numel(in))]; %#ok<AGROW>
                %
            end
            if isempty(heights), heights = {18}; end
            obj.U.miceGrid.RowHeight = heights;
            % SV, November 29, 2026: I changed
            % obj.U.miceGrid.ColumnWidth = {'1x', '1x'};
            % to this (the mouse's box, then its name with its line sample, which highlights it on a click):
            obj.U.miceGrid.ColumnWidth = {16, '1x', '1x'};
            obj.U.mouseKeys = gobjects(0);
            obj.MouseOrder = {};
            %
            obj.U.mice = gobjects(0);
            obj.U.groupBoxes = gobjects(0);
            row = 0;
            for k = 1:numel(ug)
                if multi
                    row = row + 1;
                    gb = uicheckbox(obj.U.miceGrid, 'Text', sprintf('%s (n=%d)', gNames{k}, numel(inG{k})), ...
                        'Value', true, 'FontWeight', 'bold', 'FontColor', gCols(k, :), ...
                        'ValueChangedFcn', @(s, ~) obj.onGroupBox(s));
                    gb.UserData = ug{k};
                    % SV, November 29, 2026: I changed
                    % gb.Layout.Row = row; gb.Layout.Column = 1;
                    % to this (3 columns now):
                    gb.Layout.Row = row; gb.Layout.Column = [1 2];
                    %
                    obj.U.groupBoxes(end + 1) = gb;
                    % SV, December 17, 2026: I changed
                    % if gCtrl(k)                          % the control group keeps Control Grey
                    %     lb = uilabel(obj.U.miceGrid, 'Text', 'Control Grey', 'FontSize', 11, ...
                    %         'FontColor', [0.42 0.45 0.50]);
                    %     lb.Layout.Row = row; lb.Layout.Column = 3;   % SV, November 29, 2026: was column 2
                    % else                                 % a colour menu: click, pick a name from the palette
                    %     cbtn = uibutton(...);
                    %     ...
                    % end
                    % to this (Sam: "let me always chose the color of sham on all my behavior and photometry plots,
                    % though default it to control grey". Every group, control or not, gets the same colour menu now;
                    % fplot.group_style gives a control group Control Grey until he picks another)
                    if isempty(ug{k})                    % mice with no group in their IDs: nothing to keep a pick under
                        lb = uilabel(obj.U.miceGrid, 'Text', gPal{k}, 'FontSize', 11, 'FontColor', [0.42 0.45 0.50]);
                        lb.Layout.Row = row; lb.Layout.Column = 3;
                    else
                        cbtn = uibutton(obj.U.miceGrid, 'Text', [gPal{k} ' ' char(9662)], 'FontSize', 11, ...
                            'BackgroundColor', gCols(k, :), 'FontColor', textOn(gCols(k, :)), ...
                            'ButtonPushedFcn', @(s, ~) obj.colourMenu(s));
                        cbtn.UserData = lower(ug{k});
                        cbtn.Layout.Row = row; cbtn.Layout.Column = 3;   % SV, November 29, 2026: was column 2
                    end
                    %
                end
                for j = 1:numel(inG{k})
                    % SV, November 29, 2026: I changed
                    % if mod(j, 2) == 1, row = row + 1; end
                    % to this (one mouse per row):
                    row = row + 1;
                    %
                    i = inG{k}(j);
                    % SV, November 21, 2026: I changed
                    % cb = uicheckbox(obj.U.miceGrid, 'Text', mice{i}, 'Value', true, ...
                    %     'ValueChangedFcn', @(~, ~) obj.markStale(''));     % SV, November 20, 2026: was obj.redraw()
                    % to this (a change while Calculate runs keeps Calculate lit afterwards):
                    % SV, November 29, 2026: I changed
                    % cb = uicheckbox(obj.U.miceGrid, 'Text', mice{i}, 'Value', true, ...
                    %     'ValueChangedFcn', @(~, ~) obj.onMouseBox());
                    % to this (the name goes on the key button beside it, so a click there highlights instead of unticking):
                    cb = uicheckbox(obj.U.miceGrid, 'Text', '', 'Value', true, 'Tooltip', ['Include ' mice{i}], ...
                        'ValueChangedFcn', @(~, ~) obj.onMouseBox());
                    %
                    %
                    cb.UserData = struct('mouse', mice{i}, 'group', ug{k});
                    % SV, November 29, 2026: I changed
                    % cb.Layout.Row = row; cb.Layout.Column = 2 - mod(j, 2);
                    % to this (+ the key: the mouse's name and its own line style and marker; a click highlights it):
                    cb.Layout.Row = row; cb.Layout.Column = 1;
                    obj.MouseOrder{end + 1} = mice{i};
                    st = fplot.mouse_style(numel(obj.MouseOrder));
                    kb = uibutton(obj.U.miceGrid, 'Text', mice{i}, 'HorizontalAlignment', 'left', 'FontSize', 11, ...
                        'BackgroundColor', [0.94 0.94 0.94], 'Tag', 'mouseKey', ...
                        'Tooltip', sprintf('%s: click to highlight it on the plots, again to clear', mice{i}), ...
                        'ButtonPushedFcn', @(s, ~) obj.toggleHighlight(s.UserData.mouse));
                    if ~isempty(st.icon), kb.Icon = st.icon; kb.IconAlignment = 'right'; end
                    kb.UserData = struct('mouse', mice{i});
                    kb.Layout.Row = row; kb.Layout.Column = [2 3];
                    obj.U.mouseKeys(end + 1) = kb;
                    %
                    obj.U.mice(end + 1) = cb;
                end
            end
            obj.styleMouseKeys();        % SV, November 29, 2026: I added (a highlight kept across a re-read)
            if multi, t = sprintf('Mice (%d groups)', numel(ug)); else, t = 'Mice (one group)'; end
            obj.U.miceGrid.Parent.Title = t;
        end

        function m = checkedMice(obj)
            m = {};
            for i = 1:numel(obj.U.mice)
                if obj.U.mice(i).Value, m{end + 1} = obj.U.mice(i).UserData.mouse; end %#ok<AGROW>
            end
        end

        function colourMenu(obj, btn)
            % Sam's menu (option A), each name shown on its own colour (his idea, 2026-11-20: "you could highlight
            % the names with the color"); R2020b's dropdown can't colour single items, so this is a small list of
            % coloured buttons dropped from the group's button. A second click on the button closes it.
            if isfield(obj.U, 'colourPop') && ~isempty(obj.U.colourPop) && isvalid(obj.U.colourPop)
                same = isequal(obj.U.colourPop.UserData, btn.UserData);
                delete(obj.U.colourPop);
                % SV, December 17, 2026: I added (the greys' list belongs to the menu it opened from)
                if isfield(obj.U, 'greyPop') && ~isempty(obj.U.greyPop) && isvalid(obj.U.greyPop)
                    delete(obj.U.greyPop);
                end
                %
                if same, return; end
            end
            [pn, prgb] = fplot.palette();
            % SV, December 17, 2026: I added (Sam: "in the color popup, when i hover over control grey, have another
            % list that appears next to it with all the available grey colors". The greys are found by their colour,
            % not by their names, so any grey he adds to the palette joins the list with no code change: a colour whose
            % red, green and blue are within 6/255 of each other. Control Grey stands for the family in the main list)
            [pn, prgb, greyN, greyC] = greyFamily(pn, prgb);
            %
            n = numel(pn); rowH = 20; w = 150; h = n * (rowH + 1) + 6;
            bp = getpixelposition(btn, true);
            y = bp(2) - h;                               % under the button if it fits, else above it
            if y < 4, y = min(bp(2) + bp(4), obj.Fig.Position(4) - h - 4); end
            p = uipanel(obj.Fig, 'Position', [bp(1), y, w, h], 'BackgroundColor', [1 1 1]);
            p.UserData = btn.UserData;
            gl = uigridlayout(p, [n 1], 'Padding', [3 3 3 3], 'RowSpacing', 1);
            gl.RowHeight = repmat({rowH}, 1, n);
            cur = strtrim(erase(btn.Text, char(9662)));
            for k = 1:n
                wt = 'normal';
                if strcmp(pn{k}, cur) || (strcmp(pn{k}, 'Control Grey') && any(strcmp(greyN, cur))), wt = 'bold'; end
                % SV, December 17, 2026: I changed (the greys' row opens the list beside it on hover, and on click as
                % well, since a hover alone is easy to miss and R2020b sends no hover to a uibutton: the row is a small
                % panel with a label on it, which does have a mouse-entered callback)
                % uibutton(gl, 'Text', pn{k}, ...);
                if strcmp(pn{k}, 'Control Grey') && ~isempty(greyN)
                    % SV, December 17, 2026: I changed this row from a uipanel with a uilabel on it to a uibutton like
                    % every other row. R2020b's uilabel has no ButtonDownFcn ("Unrecognized property 'ButtonDownFcn'
                    % for class matlab.ui.control.Label", caught by check_plot_tab), and a label covering a panel
                    % swallows the panel's clicks anyway. A button opens the list on click everywhere, and the hover
                    % below is tried on top of that for the MATLAB releases that have it.
                    row = uibutton(gl, 'Text', ['Greys  ' char(9654)], 'BackgroundColor', prgb(k, :), ...
                        'FontColor', textOn(prgb(k, :)), 'FontWeight', wt, 'HorizontalAlignment', 'left', ...
                        'FontSize', 11, 'Tooltip', ['The greys, dark to light: ' strjoin(greyN, ', ')]);
                    row.UserData = struct('names', {greyN}, 'rgb', greyC, 'target', btn.UserData);
                    row.ButtonPushedFcn = @(s, ~) obj.greyMenu(s);
                    try
                        row.MouseEnteredFcn = @(s, ~) obj.greyMenu(s);   % R2023a and later; R2020b has no such event
                    catch
                    end
                    continue;
                end
                %
                uibutton(gl, 'Text', pn{k}, 'BackgroundColor', prgb(k, :), 'FontColor', textOn(prgb(k, :)), ...
                    'FontWeight', wt, 'HorizontalAlignment', 'left', 'FontSize', 11, ...
                    'ButtonPushedFcn', @(~, ~) obj.pickColour(btn.UserData, pn{k}));   % SV, 2026-11-20: was setGroupColour
            end
            obj.U.colourPop = p;
        end

        % SV, December 17, 2026: I added (the greys' own list, beside the "Greys" row of the colour menu)
        function greyMenu(obj, row)
            if isfield(obj.U, 'greyPop') && ~isempty(obj.U.greyPop) && isvalid(obj.U.greyPop), delete(obj.U.greyPop); end
            u = row.UserData;
            n = numel(u.names); rowH = 20; w = 150; h = n * (rowH + 1) + 6;
            rp = getpixelposition(row, true);
            x = rp(1) + rp(3) + 2;
            if x + w > obj.Fig.Position(3) - 4, x = max(4, rp(1) - w - 2); end   % off the right edge: open to the left
            y = min(max(4, rp(2) + rp(4) - h), obj.Fig.Position(4) - h - 4);
            p = uipanel(obj.Fig, 'Position', [x, y, w, h], 'BackgroundColor', [1 1 1]);
            gl = uigridlayout(p, [n 1], 'Padding', [3 3 3 3], 'RowSpacing', 1);
            gl.RowHeight = repmat({rowH}, 1, n);
            for k = 1:n
                uibutton(gl, 'Text', u.names{k}, 'BackgroundColor', u.rgb(k, :), 'FontColor', textOn(u.rgb(k, :)), ...
                    'HorizontalAlignment', 'left', 'FontSize', 11, ...
                    'ButtonPushedFcn', @(~, ~) obj.pickColour(u.target, u.names{k}));
            end
            obj.U.greyPop = p;
        end

        function styleIconButton(obj)
            % the icon colour button looks like the group colour buttons: its colour, its name, a down arrow
            [pn, prgb] = fplot.palette();
            c = prgb(strcmp(pn, obj.IconColour), :);
            if isempty(c), return; end
            obj.U.iconBtn.Text = [obj.IconColour ' ' char(9662)];
            obj.U.iconBtn.BackgroundColor = c;
            obj.U.iconBtn.FontColor = textOn(c);
            obj.U.iconBtn.FontWeight = 'bold';
        end

        function pickColour(obj, target, colourName)
            % the colour menu's choice: a group's colour, or the icons' accent colour (target '__icons__')
            if strcmp(target, '__icons__'), obj.setIconColour(colourName); else, obj.setGroupColour(target, colourName); end
        end

        function saveColours(obj)
            k = keys(obj.GroupColours);
            s = struct('group', k, 'colour', values(obj.GroupColours, k));
            try
                if ~isfolder(obj.SettingsDir), mkdir(obj.SettingsDir); end
                fid = fopen(fullfile(obj.SettingsDir, 'group_colours.json'), 'w');
                fprintf(fid, '%s', jsonencode(s));
                fclose(fid);
            catch e
                obj.say(sprintf('Plot: group colours not saved (%s)', e.message));
            end
        end

        function onGroupBox(obj, box)
            % a group's box: all its mice on or off together
            for i = 1:numel(obj.U.mice)
                if strcmp(obj.U.mice(i).UserData.group, box.UserData), obj.U.mice(i).Value = box.Value; end
            end
            obj.onMouseBox();                            % SV, November 21, 2026: was obj.markStale('') (2026-11-20: was obj.redraw())
        end

        % SV, November 21, 2026: I added the methods below (Calculate's progress line and Stop).
        function onMouseBox(obj)
            if obj.Calculating, obj.StaleWhileCalc = true; end
            % SV, November 26, 2026: I changed
            % obj.markStale('');
            % to this (these mice calculated before: that view is shown again, no Calculate)
            if obj.Calculating || ~obj.showCalculated(), obj.markStale(''); end
            %
            if ~isempty(obj.Phot), obj.Phot.selectionChanged(); end   % SV, December 2, 2026: I added
        end

        function buildProgress(obj)
            % Calculate's progress line, in the status line's place while Calculate runs (Sam's pick, 2026-11-21):
            % the bar, the percent, Stop, then the step in words
            g = obj.U.status.Parent;
            rh = g.RowHeight;
            pp = uipanel(g, 'BorderType', 'none', 'Visible', 'off');
            pp.Layout.Row = 2; pp.Layout.Column = 1;
            rh{2} = 22;                                  % room for the Stop button
            g.RowHeight = rh;                            % (a 4th child in a full grid adds a row: take it back)
            % SV, December 5, 2026: I changed
            % pr = uigridlayout(pp, [1 4], 'Padding', 0, 'ColumnSpacing', 10);
            % to this (a second, grey line under the bar for Open folder's "Box is fetching" note, Sam's pick B; its
            % row is 0 px high until it is needed):
            po = uigridlayout(pp, [2 1], 'Padding', 0, 'RowSpacing', 2);
            po.RowHeight = {22, 0};
            pr = uigridlayout(po, [1 4], 'Padding', 0, 'ColumnSpacing', 10);
            obj.U.progNote = uilabel(po, 'Text', '', 'FontSize', 11, 'FontAngle', 'italic', 'FontColor', [0.42 0.45 0.50]);
            obj.U.progOuter = po;
            %
            pr.ColumnWidth = {280, 36, 64, '1x'};
            grey = [0.90 0.91 0.93];
            bar = uipanel(pr, 'BorderType', 'none', 'BackgroundColor', grey);
            obj.U.progBar = uigridlayout(bar, [1 2], 'Padding', 0, 'ColumnSpacing', 0);
            obj.U.progBar.ColumnWidth = {'0.0001x', '1x'};
            uipanel(obj.U.progBar, 'BorderType', 'none', 'BackgroundColor', [135 107 57] / 255);   % Cajal Brown
            uipanel(obj.U.progBar, 'BorderType', 'none', 'BackgroundColor', grey);
            obj.U.progPct = uilabel(pr, 'Text', '0%', 'FontWeight', 'bold');
            obj.U.stopBtn = uibutton(pr, 'Text', 'Stop', 'Tooltip', 'Stop Calculate; the plots shown stay as they are', ...
                'ButtonPushedFcn', @(~, ~) obj.requestStop());
            obj.U.progStep = uilabel(pr, 'Text', '');
            obj.U.prog = pp;
        end

        function progStart(obj)
            obj.Calculating = true;
            obj.StopAsked = false;
            obj.StopWhy = '';
            obj.StaleWhileCalc = false;
            obj.StepNo = 0;
            obj.StepWhat = '';
            obj.ProgressLog = {};
            % SV, November 29, 2026: I changed
            % if ~startsWith(obj.U.status.Text, {'Stopped at', 'Calculate failed'})
            % to this (+ "Nothing to plot", fplot:noReadable, is not the folder line either):
            if ~startsWith(obj.U.status.Text, {'Stopped at', 'Calculate failed', 'Nothing to plot'})
            %
                obj.U.status.UserData = obj.U.status.Text;   % the folder line, shown again afterwards
            end
            obj.U.status.Visible = 'off';
            obj.U.stopBtn.Enable = 'on';
            obj.U.prog.Visible = 'on';
            obj.U.calcBtn.Enable = 'off';
            obj.U.calcBtn.Text = 'Calculating';
        end

        function progEnd(obj)
            obj.Calculating = false;
            obj.U.prog.Visible = 'off';
            obj.U.status.Visible = 'on';
            obj.U.calcBtn.Enable = onOff(~isempty(obj.E) && ~isempty(obj.E.days));
            obj.U.calcBtn.Text = 'Calculate';
        end

        function progress(obj, k, f, what)
            % Calculate's progress line: step k of 4, f = how far into that step (0-1), what = the step in words.
            % Each step has a share of the bar (reading the sessions takes the longest). Stop is acted on here.
            share = [0 0.05; 0.05 0.70; 0.70 0.93; 0.93 1];
            t = share(k, 1) + max(0, min(1, f)) * (share(k, 2) - share(k, 1));
            obj.StepNo = k;
            obj.StepWhat = what;
            txt = sprintf('Step %d of 4  %s  %s', k, char(183), what);
            obj.ProgressLog{end + 1, 1} = txt;
            obj.U.progBar.ColumnWidth = {sprintf('%.4fx', max(t, 1e-4)), sprintf('%.4fx', max(1 - t, 1e-4))};
            obj.U.progPct.Text = sprintf('%d%%', round(100 * t));
            obj.U.progStep.Text = txt;
            if k == obj.StopAtStep, obj.StopAsked = true; end      % checks only
            drawnow limitrate;                                     % show it; a Stop click is handled here
            if ~obj.StopAsked && obj.busy()                        % a recording started: the experiment comes first
                obj.StopAsked = true;
                obj.StopWhy = 'a recording started';
            end
            if obj.StopAsked, error('fplot:stopped', 'Stopped'); end
        end

        function progressRead(obj, f, txt, nS)
            % fplot.load_experiment's progress, called before each session folder ('Reading <folder>', f = c / n)
            folder = regexprep(txt, '^Reading ', '');
            [dayDir, sess, ext] = fileparts(folder);
            sess = [sess ext];                           % session names hold dots (Fib.PMA_01_...)
            [~, day, ext] = fileparts(dayDir);
            day = [day ext];
            mouse = fplot.parse_id(sess);
            if isempty(mouse), mouse = sess; end
            n = max(nS, 1);
            c = min(n, max(1, round(f * n)));
            cnt = '';
            if nS > 0, cnt = sprintf(' (%d of %d folders)', c, n); end   % session folders (some hold no data)
            obj.progress(2, (c - 1) / n, sprintf('Reading %s  %s  %s%s', day, char(183), mouse, cnt));
        end

        % SV, December 5, 2026: I added the three methods below (1.1.5, Sam's pick B: "we need a loading bar to know
        % what is happening" while Open folder lists the experiment). The Calculate bar and Stop, filled Day folder by
        % Day folder, plus a grey line once a folder takes over 2 s (Box Drive fetching its list from the cloud).
        function openStart(obj)
            obj.Calculating = true;                      % the same guard as Calculate: no other action meanwhile
            obj.StopAsked = false;
            obj.StopWhy = '';
            obj.U.status.Visible = 'off';
            obj.U.stopBtn.Enable = 'on';
            obj.U.stopBtn.Tooltip = 'Stop opening this folder; what is shown stays as it was';
            obj.U.progNote.Text = ''; obj.U.progNote.Tooltip = '';
            obj.setNoteRow(false);
            obj.U.progBar.ColumnWidth = {'0.0001x', '1x'};
            obj.U.progPct.Text = '0%';
            obj.U.progStep.Text = 'Opening the folder';
            obj.U.prog.Visible = 'on';
            obj.U.calcBtn.Enable = 'off';
            drawnow limitrate;
        end

        function openEnd(obj)
            obj.Calculating = false;
            obj.U.prog.Visible = 'off';
            obj.setNoteRow(false);
            obj.U.stopBtn.Tooltip = 'Stop Calculate; the plots shown stay as they are';
            obj.U.status.Visible = 'on';
            obj.U.calcBtn.Enable = onOff(~isempty(obj.E) && ~isempty(obj.E.days));
        end

        function openProgress(obj, root, k, n, day, nSess, slowSec)
            % fplot.data_stamp's progress: k of n Day folders listed, the sessions so far, how long that folder took
            t = k / max(n, 1);
            obj.U.progBar.ColumnWidth = {sprintf('%.4fx', max(t, 1e-4)), sprintf('%.4fx', max(1 - t, 1e-4))};
            obj.U.progPct.Text = sprintf('%d%%', round(100 * t));
            obj.U.progStep.Text = sprintf('Opening the folder  %s  %s (%d of %d days)  %s  %d sessions so far', ...
                char(183), day, k, n, char(183), nSess);
            obj.U.progStep.Tooltip = fullfile(root, day);
            if slowSec > obj.SlowFolderSec
                obj.U.progNote.Text = sprintf(['Box is fetching the folder lists from the cloud (%s took %.0f s). ' ...
                    'Slow the first time only.'], day, slowSec);
                obj.U.progNote.Tooltip = fullfile(root, day);
                obj.setNoteRow(true);
            end
            drawnow limitrate;                           % show it; a Stop click is handled here
            if ~obj.StopAsked && obj.busy()              % a recording started: the experiment comes first
                obj.StopAsked = true;
                obj.StopWhy = 'a recording started';
            end
            if obj.StopAsked, error('fplot:stopped', 'Stopped'); end
        end

        % SV, December 5, 2026: I added the methods below (1.2.0, the Tracking switch, Sam's mock-up)
        function showTracking(obj, root)
            % shown only when the folder has DeepLabCut files (or BehaviorDEPOT); the choice is kept per experiment
            has = isfield(obj.E, 'hasDlc') && obj.E.hasDlc;
            cw = obj.U.top.ColumnWidth;
            if has
                obj.Tracking = obj.savedTracking(root);
                cw{5} = 262;
                obj.U.trackingBox.Visible = 'on';
                pick(obj.U.tracking, obj.Tracking);
                [nDlc, nAll] = obj.dlcCount();
                tip = sprintf(['DeepLabCut found for %d of %d sessions. Sessions without the track picked use the ' ...
                    'other one (Notes says which).'], nDlc, nAll);
                for b = obj.U.tracking.buttons(:)', b.Tooltip = tip; end
            else
                obj.Tracking = 'quicktrack';
                cw{5} = 0;
                obj.U.trackingBox.Visible = 'off';
            end
            obj.U.top.ColumnWidth = cw;
            obj.E.tracking = obj.Tracking;
        end

        function [nDlc, nAll] = dlcCount(obj)
            nDlc = 0; nAll = 0;
            if ~isfield(obj.E, 'list'), return; end
            for d = 1:numel(obj.E.list)
                L = obj.E.list{d};
                if isempty(L), continue; end
                nAll = nAll + sum([L.live]);
                if isfield(L, 'dlc'), nDlc = nDlc + sum([L.dlc] | [L.bdepot]); end
            end
        end

        function setTracking(obj, v)
            if obj.Calculating || strcmp(v, obj.Tracking), pick(obj.U.tracking, obj.Tracking); return; end
            obj.Tracking = v;
            obj.saveTracking(obj.Root, v);
            % read again with the other track: the folder listing is quick, and every view and cache starts over
            if ~isempty(obj.Root), obj.openRoot(obj.Root); end
            obj.status(sprintf('%s  Tracking: %s.', obj.U.status.Text, ...
                ternaryText(strcmp(v, 'dlc'), 'DeepLabCut', 'QuickTrack')));
        end

        function v = savedTracking(obj, root)
            v = 'quicktrack';
            f = fullfile(obj.SettingsDir, 'tracking.json');
            if ~isfile(f), return; end
            try
                s = jsondecode(fileread(f));
                [~, nm, ex] = fileparts(root); key = [nm ex];
                k = find(strcmp({s.experiment}, key), 1);
                if ~isempty(k) && any(strcmp(s(k).tracking, {'quicktrack', 'dlc'})), v = s(k).tracking; end
            catch
            end
        end

        function saveTracking(obj, root, v)
            if isempty(root), return; end
            f = fullfile(obj.SettingsDir, 'tracking.json');
            s = struct('experiment', {}, 'tracking', {});
            if isfile(f)
                try s = jsondecode(fileread(f)); s = s(:)'; catch, end
            end
            [~, nm, ex] = fileparts(root); key = [nm ex];
            k = find(strcmp({s.experiment}, key), 1);
            if isempty(k), k = numel(s) + 1; end
            s(k).experiment = key; s(k).tracking = v;
            try
                if ~isfolder(obj.SettingsDir), mkdir(obj.SettingsDir); end
                fid = fopen(f, 'w'); fprintf(fid, '%s', jsonencode(s)); fclose(fid);
            catch
            end
        end
        %

        function setNoteRow(obj, on)
            g = obj.U.status.Parent;
            rh = g.RowHeight;
            if on, rh{2} = 40; obj.U.progOuter.RowHeight = {22, 16};
            else, rh{2} = 22; obj.U.progOuter.RowHeight = {22, 0}; end
            g.RowHeight = rh;
        end
        %

        function requestStop(obj)
            % the Stop button: Calculate ends at its next session or panel (never half-drawn)
            if ~obj.Calculating, return; end
            obj.StopAsked = true;
            obj.U.stopBtn.Enable = 'off';
            obj.U.progStep.Text = [obj.U.progStep.Text '  ' char(183) '  stopping'];
        end
        %

        % SV, December 7, 2026: I added the three methods below (Sam's pick B: "the rest of the experiments Days should
        % match what is assigned in B and if there is any mismatch there is a problem"; each mouse's group comes from
        % the TMS day, else the first conflict day naming one, fphot.View.tmsAssignment and fplot.apply_groups)
        function applyGroups(obj)
            if isempty(obj.E) || isempty(obj.Phot), return; end
            [obj.E, obj.GroupBad] = fplot.apply_groups(obj.E, obj.Phot.tmsAssignment());
            obj.U.notesBtn.Text = sprintf('Notes (%d)', numel(obj.E.notes));
            obj.U.notesBtn.Enable = onOff(~isempty(obj.E.notes));
        end

        function sayGroupBad(obj)
            % a mismatch is a problem (Sam): said in the status line, each one in Notes
            if isempty(obj.GroupBad), return; end
            obj.status(sprintf(['%s Group mismatch in %d session(s): a Day folder names another group than the ' ...
                'mouse''s TMS day (or its first conflict day). See Notes.'], char(9888), numel(obj.GroupBad)));
        end

        function groupsChanged(obj)
            % the TMS mice ticked again, another TMS day, or new Tms / Sham folders: every view's groups again
            if isempty(obj.E) || isempty(obj.E.days), return; end
            off = {};
            if ~isempty(obj.U.mice)
                off = arrayfun(@(c) c.UserData.mouse, obj.U.mice(~[obj.U.mice.Value]), 'UniformOutput', false);
            end
            obj.applyGroups();
            obj.fillMice();
            for i = 1:numel(obj.U.mice)
                if any(strcmp(off, obj.U.mice(i).UserData.mouse)), obj.U.mice(i).Value = false; end
            end
            obj.Views = containers.Map();                % (views calculated with the old groups)
            obj.markStale('');
            obj.sayGroupBad();
        end
        %

        function markStale(obj, msg)
            % what is shown no longer matches the choices: light up Calculate (nothing is calculated here)
            if isempty(obj.E) || isempty(obj.E.days), return; end
            obj.U.calcBtn.BackgroundColor = [1 0.93 0.62];
            obj.U.calcBtn.FontWeight = 'bold';
            if isempty(msg)
                if isempty(obj.V), msg = ''; else, msg = 'Changed: click Calculate to update the plots.'; end
            end
            obj.U.viewNote.Text = msg;
        end

        % SV, November 26, 2026: I added (Sam: "i want plots i have already hit calculate for to remain there when i
        % click back to those settings ... i already calculated it so that plot should just repopulate without having
        % to recalculate")
        function k = viewKey(obj, days, mice)
            % the choices that decide what Calculate computes: behavior, Day menu entry and its days, zone, bins, mice
            if nargin < 2, days = obj.viewDays(); end
            if nargin < 3, mice = obj.checkedMice(); end
            % SV, November 29, 2026: I changed
            % k = strjoin({obj.Sel.id, obj.Sel.day, strjoin(days, ','), obj.Sel.zone, obj.Sel.bins, strjoin(mice, ',')}, '|');
            % to this (+ what the two Hab boxes do for these days):
            [silent, band] = obj.habEffective(days);
            % SV, December 16, 2026: I changed
            % k = strjoin({obj.Sel.id, obj.Sel.day, strjoin(days, ','), obj.Sel.zone, obj.Sel.bins, strjoin(mice, ','), ...
            %     sprintf('silent%d band%d', silent, band)}, '|');
            % to this (+ the two axis picks, so changing one calculates again instead of showing the old plot):
            k = strjoin({obj.Sel.id, obj.Sel.day, strjoin(days, ','), obj.Sel.zone, obj.Sel.bins, strjoin(mice, ','), ...
                sprintf('silent%d band%d norm%d bins%s', silent, band, logical(obj.Sel.normHab), ...
                sprintf('%d', logical(obj.Sel.binPick))), ...
                obj.Sel.xAxis, obj.Sel.yAxis}, '|');   % SV, December 17, 2026: + norm, it changes the numbers
            %
        end

        function ok = showCalculated(obj)
            % The choices match a view calculated since the folder was read: draw it again (nothing is calculated or
            % read) and Calculate goes back to plain. false = never calculated: the caller lights up Calculate.
            ok = false;
            if isempty(obj.Views) || obj.Views.Count == 0 || isempty(obj.E) || isempty(obj.E.days), return; end
            obj.zoneRule();
            k = obj.viewKey();
            if ~isKey(obj.Views, k), return; end
            if obj.busy(), return; end                   % recording: the tab waits, as before
            vw = obj.Views(k);
            if isfield(vw, 'groups') && ~isempty(obj.GroupColours)     % colours picked since it was calculated
                [~, vw.colours] = fplot.group_style(vw.groups, obj.GroupColours);
            end
            obj.V = vw;
            obj.drawOnly();
            obj.U.calcBtn.FontWeight = 'normal';
            obj.U.calcBtn.BackgroundColor = [0.96 0.96 0.96];
            ok = true;
        end
        %

        % SV, December 5, 2026: I added (1.2.0)
        function txt = trackingText(obj)
            % '' when every session read used QuickTrack; else how many used which track, and each track's rules
            txt = '';
            if ~isfield(obj.E, 'runs'), return; end
            src = {};
            for d = 1:numel(obj.E.runs)
                R = obj.E.runs{d};
                if ~isempty(R) && isfield(R, 'tracking'), src = [src, {R.tracking}]; end %#ok<AGROW>
            end
            if isempty(src) || all(strcmp(src, 'QuickTrack')), return; end
            kinds = unique(src, 'stable');
            counts = cellfun(@(k) sum(strcmp(src, k)), kinds);
            parts = arrayfun(@(i) sprintf('%d by %s', counts(i), kinds{i}), 1:numel(kinds), 'UniformOutput', false);
            lines = {sprintf('Sessions read so far were tracked %s.', dayListText(parts))};
            if any(strcmp(kinds, 'DeepLabCut'))
                lines{end + 1} = ['DeepLabCut sessions use the Mid-Back point of their DLC .csv, every frame, where ' ...
                    'DLC''s likelihood is 0.6 or more. The zones are the Run tab''s saved outlines, as for QuickTrack. ' ...
                    'Speed and freezing follow QuickTrack''s own rule, speed over the last 0.25 s and freezing once ' ...
                    'it stays under 0.52 cm/s (10 of 32 frames) for 0.9 s.'];
            end
            if any(strcmp(kinds, 'DeepLabCut (BehaviorDEPOT)'))
                lines{end + 1} = ['Old FCXD app sessions are read through BehaviorDEPOT, as Sam''s BehDEPOT_Analysis_SVv5 ' ...
                    'does. The Mid-Back is BehaviorDEPOT''s smoothed track, the zones its saved outlines, and freezing ' ...
                    'its own call. Tones, shocks, and the reward clock come from the rig file.'];
            end
            txt = strjoin(lines, newline);
        end

        % SV, November 26, 2026: I added (the "How it's calculated" window, Sam's pick A)
        function fillInfo(obj)
            % write fplot.explain's sections for obj.V into the info window, fitted to its width (R2020b has no
            % 'fit' rows, so each row's height comes from its text length)
            f = obj.InfoFig;
            if isempty(f) || ~isvalid(f) || isempty(obj.V), return; end
            [secs, head] = fplot.explain(obj.V, obj.infoLengths());
            % SV, December 5, 2026: I added (1.2.0: say where the tracks came from when any is not QuickTrack's)
            trackText = obj.trackingText();
            if ~isempty(trackText), secs(end + 1) = struct('title', 'The track', 'text', trackText); end
            %
            delete(f.Children);
            tw = max(200, f.Position(3) - 54);           % the text column: the window less padding and a scroll bar
            items = {'How these plots were calculated', 17, 'bold', [0 0 0]; head, 12, 'normal', [0.42 0.45 0.50]};
            for s = 1:numel(secs)
                items(end + 1, :) = {secs(s).title, 14, 'bold', [0.33 0.23 0.13]}; %#ok<AGROW>
                paras = strsplit(secs(s).text, newline);
                for q = 1:numel(paras), items(end + 1, :) = {paras{q}, 12, 'normal', [0.13 0.13 0.13]}; end %#ok<AGROW>
            end
            n = size(items, 1);
            rows = cell(1, n);
            for k = 1:n
                if items{k, 2} == 14, rows{k} = 32; else, rows{k} = infoTextHeight(items{k, 1}, tw, items{k, 2}); end
            end
            g = uigridlayout(f, [n 2], 'Padding', [16 10 16 12], 'RowSpacing', 6, 'BackgroundColor', 'w');
            try g.Scrollable = 'on'; catch, end
            g.RowHeight = rows;
            g.ColumnWidth = {tw, '1x'};
            for k = 1:n
                va = 'top';
                if items{k, 2} == 14, va = 'bottom'; end     % a heading sits on its text, the gap above it
                lab = uilabel(g, 'Text', items{k, 1}, 'FontSize', items{k, 2}, 'FontWeight', items{k, 3}, ...
                    'FontColor', items{k, 4}, 'VerticalAlignment', va);
                try lab.WordWrap = 'on'; catch, end
                lab.Layout.Row = k; lab.Layout.Column = 1;
            end
        end

        function o = infoLengths(obj)
            % the tone and shock lengths (s) of the sessions shown, for the Retr window in the Shocks avoided text
            o = struct();
            if isempty(obj.E) || isempty(obj.V) || ~isfield(obj.E, 'runs'), return; end
            for d = find(ismember(obj.E.days, obj.V.days))
                R = obj.E.runs{d};
                if isempty(R) || ~isfield(R, 'csDur'), continue; end
                for i = 1:numel(R)
                    if isfinite(R(i).csDur) && isfinite(R(i).usDur)
                        o.csDur = R(i).csDur; o.usDur = R(i).usDur;
                        return;
                    end
                end
            end
        end

        function closeInfo(obj)
            if ~isempty(obj.InfoFig) && isvalid(obj.InfoFig), delete(obj.InfoFig); end
            obj.InfoFig = [];
        end
        %

        function hint(obj, msg)
            % a line in the middle of the empty plot area
            delete(obj.U.plotArea.Children);
            obj.H = [];
            hg = uigridlayout(obj.U.plotArea, [1 1]);
            uilabel(hg, 'Text', msg, 'FontSize', 14, 'FontColor', [0.42 0.45 0.50], 'HorizontalAlignment', 'center');
        end

        % SV, December 4, 2026: I added the two functions below (Sam: "so people understand which folder to point this
        % app at"; the Run tab's folder template)
        function folderGuide(obj, msg, up)
            % the empty plot area before a folder is open, or after a pick with no Day folders: the message, the folder
            % template (each line's full text on hover), and, when the pick was a Day or session folder, a button that
            % opens the experiment folder above it
            if nargin < 3, up = ''; end
            muted = [0.42 0.45 0.50];
            delete(obj.U.plotArea.Children);
            obj.H = [];
            hg = uigridlayout(obj.U.plotArea, [5 3], 'RowSpacing', 8);
            % SV, December 5, 2026: I changed
            % hg.RowHeight = {'1x', 24, 132, 28 * ~isempty(up), '1x'};
            % to this (the box fits the template's lines, 6 since the TMS folder line):
            % SV, December 9, 2026: I changed
            % L = FCXD_Plot_SVv1.folderTemplate();
            % hg.RowHeight = {'1x', 24, 17 * (numel(L) + 2) + 13, 28 * ~isempty(up), '1x'};
            % to this (FCXD_Plot_SVv1.5.0: + "For example" and an experiment with free day tags, Sam's mock-up B):
            L = FCXD_Plot_SVv1.folderTemplate();
            X = FCXD_Plot_SVv1.folderExample();
            nRow = numel(L) + 3 + numel(X);
            hg.RowHeight = {'1x', 24, 17 * nRow + 13, 28 * ~isempty(up), '1x'};
            %
            %
            hg.ColumnWidth = {'1x', 460, '1x'};
            h = uilabel(hg, 'Text', msg, 'FontSize', 14, 'FontColor', muted, 'HorizontalAlignment', 'center');
            h.Layout.Row = 2; h.Layout.Column = [1 3];
            % SV, December 9, 2026: I changed
            % bx = uigridlayout(hg, [numel(L) + 2, 1], 'Padding', [10 6 10 6], 'RowSpacing', 0);
            % bx.RowHeight = repmat({17}, 1, numel(L) + 2);
            % to this (the example's rows too):
            bx = uigridlayout(hg, [nRow, 1], 'Padding', [10 6 10 6], 'RowSpacing', 0);
            bx.RowHeight = repmat({17}, 1, nRow);
            %
            bx.BackgroundColor = [0.965 0.965 0.965];
            bx.Layout.Row = 3; bx.Layout.Column = 2;
            uilabel(bx, 'Text', 'Folder template', 'FontSize', 10, 'FontWeight', 'bold', 'FontColor', muted);
            for k = 1:numel(L)
                c = [0.2 0.2 0.2]; w = 'normal';
                if k == 1, c = [0.549 0.416 0.184]; w = 'bold'; end          % the folder to open, in Cajal Brown
                uilabel(bx, 'Text', L(k).text, 'FontName', 'Consolas', 'FontSize', 11, 'FontColor', c, ...
                    'FontWeight', w, 'Tooltip', L(k).tip);
            end
            % SV, December 7, 2026: I changed
            % uilabel(bx, 'Text', 'FCXD makes everything under the top folder from the Experiment ID.', 'FontSize', 10, ...
            %     'FontColor', muted);
            % to this (the TMS day and the DeepLabCut files are added by hand):
            uilabel(bx, 'Text', 'FCXD makes the Day and session folders. You add the TMS day and any DLC files.', ...
                'FontSize', 10, 'FontColor', muted);
            %
            % SV, December 9, 2026: I added (FCXD_Plot_SVv1.5.0: the example under the template, in blue as in the
            % mock-up)
            uilabel(bx, 'Text', 'For example, two days with your own day tags', 'FontSize', 10, 'FontWeight', 'bold', ...
                'FontColor', muted);
            for k = 1:numel(X)
                uilabel(bx, 'Text', X(k).text, 'FontName', 'Consolas', 'FontSize', 11, ...
                    'FontColor', [0.094 0.373 0.647], 'Tooltip', X(k).tip);
            end
            %
            if ~isempty(up)
                [~, nm, ex] = fileparts(up);
                b = uibutton(hg, 'Text', sprintf('Open %s', [nm ex]), 'Tooltip', up, ...
                    'ButtonPushedFcn', @(~, ~) obj.openRoot(up));
                b.Layout.Row = 4; b.Layout.Column = 2;
            end
        end

        function showFolderHelp(obj)
            % the "?" after Open folder: the same words in a message box
            uialert(obj.Fig, FCXD_Plot_SVv1.folderHelpText(), 'Which folder to open', 'Icon', 'info');
        end
        %

        function days = viewDays(obj)
            % SV, November 21, 2026: I changed
            % if strcmp(obj.Sel.day, 'All days') || isempty(obj.Sel.day), days = obj.E.days;
            % else, days = {obj.Sel.day}; end
            % to this (+ the day groups):
            % SV, November 29, 2026: I changed
            % [gn, gm] = FCXD_Plot_SVv1.dayGroups(obj.E.days);
            % if strcmp(obj.Sel.day, 'All days') || isempty(obj.Sel.day)
            %     days = obj.E.days;
            % elseif any(strcmp(gn, obj.Sel.day))
            %     days = gm{strcmp(gn, obj.Sel.day)};
            % else
            %     days = {obj.Sel.day};
            % end
            % to this (the ticked days of the Days panel, in experiment order):
            days = {};
            if ~isempty(obj.E), days = obj.E.days(ismember(obj.E.days, obj.Sel.days)); end
            %
            %
        end

        function zoneRule(obj)
            % SV, November 30, 2026: I changed
            % % a behavior that only makes sense in a zone moves off Whole box (to the platform)
            % if isempty(obj.E), return; end
            % L = fplot.metric_list();
            % it = L(strcmp({L.id}, obj.Sel.id));
            % avail = obj.zonesInData();
            % if ~isempty(it) && it.needsZone && isempty(obj.Sel.zone) && ~isempty(avail), obj.Sel.zone = avail{1}; end
            % to this (Sam, 2026-11-30, look A): a behavior locked to All zones shows All zones; one that allows every
            % zone shows the zone Sam last picked; one that needs a zone shows his pick, else his last Platform or
            % Reward, else the first zone in the data (the platform), as before
            L = fplot.metric_list();
            it = L(strcmp({L.id}, obj.Sel.id));
            if isempty(it), return; end
            if it.allZonesOnly
                obj.Sel.zone = '';
                return;
            end
            if ~it.needsZone
                obj.Sel.zone = obj.ZonePick;
                return;
            end
            if isempty(obj.E) || strcmp(obj.ZonePick, '*'), return; end
            % SV, December 4, 2026: I added (Hab only: All zones picked = Platform and Reward as rows, kept)
            if isempty(obj.ZonePick) && obj.habOnlyView(), obj.Sel.zone = ''; return; end
            %
            avail = obj.zonesInData();
            z = obj.ZonePick;
            if ~any(strcmp(avail, z)), z = obj.ZonePlace; end
            if ~any(strcmp(avail, z)) && ~isempty(avail), z = avail{1}; end
            if any(strcmp(avail, z)), obj.Sel.zone = z; end
            %
        end

        function z = zonesInData(obj)
            present = {};
            % SV, November 20, 2026: I added (before any day is read the zones aren't known: offer both)
            if isfield(obj.E, 'loaded') && ~any(obj.E.loaded), z = {'platform', 'reward'}; return; end
            %
            for d = 1:numel(obj.E.runs)
                R = obj.E.runs{d};
                for i = 1:numel(R), present = [present, lower(R(i).zones)]; end %#ok<AGROW>
            end
            cand = {'platform', 'reward'};
            z = cand(ismember(cand, present));
        end

        function onBehaviour(obj, nodes)
            if isempty(nodes), return; end
            node = nodes(1);
            if isempty(node.NodeData)                    % a section heading: take its first behaviour
                node = node.Children(1);
                obj.U.tree.SelectedNodes = node;
            end
            obj.setView('id', node.NodeData);
        end

        function syncControls(obj)
            % controls show obj.Sel; zone buttons the data can't use are greyed
            secs = obj.U.tree.Children;
            nodes = vertcat(secs.Children);
            k = find(arrayfun(@(n) isequal(n.NodeData, obj.Sel.id), nodes), 1);
            if ~isempty(k), obj.U.tree.SelectedNodes = nodes(k); end
            pick(obj.U.bins, obj.Sel.bins);
            obj.syncBinPick();   % SV, December 17, 2026: I added
            pick(obj.U.zone, obj.Sel.zone);
            obj.U.showMice.Value = logical(obj.Sel.showMice);
            obj.U.numbersBtn.Value = logical(obj.Sel.showTable);
            if obj.Sel.showTable, obj.U.numbersBtn.Text = ['Hide numbers ' char(9652)];
            else, obj.U.numbersBtn.Text = ['Show numbers ' char(9662)]; end
            % SV, November 29, 2026: I changed
            % if ~isempty(obj.E) && any(strcmp(obj.U.day.Items, obj.Sel.day)), obj.U.day.Value = obj.Sel.day; end
            % to this (the Days panel's boxes show the ticked days):
            for i = 1:numel(obj.U.dayBoxes)
                obj.U.dayBoxes(i).Value = any(strcmp(obj.Sel.days, obj.U.dayBoxes(i).UserData));
            end
            %
            % SV, November 29, 2026: I added (the two Hab boxes and the behavior's Y max)
            obj.syncHabBoxes();
            if isfield(obj.U, 'yMax'), obj.syncYMax(); end
            %
            obj.syncAxisMenus();     % SV, December 16, 2026: I added (Avoidance vs reward's Compare, X and Y menus)
            L = fplot.metric_list();
            it = L(strcmp({L.id}, obj.Sel.id));
            avail = {};
            if ~isempty(obj.E), avail = obj.zonesInData(); end
            b = obj.U.zone.buttons;
            % SV, November 20, 2026: I changed (button order Platform | Reward | All zones)
            % b(1).Enable = onOff(isempty(it) || ~it.needsZone);
            % b(2).Enable = onOff(isempty(obj.E) || any(strcmp(avail, 'platform')));
            % b(3).Enable = onOff(isempty(obj.E) || any(strcmp(avail, 'reward')));
            % to this:
            % SV, November 30, 2026: I changed
            % b(1).Enable = onOff(isempty(obj.E) || any(strcmp(avail, 'platform')));
            % b(2).Enable = onOff(isempty(obj.E) || any(strcmp(avail, 'reward')));
            % to this (a behavior locked to All zones greys Platform and Reward, Sam's look A):
            locked = ~isempty(it) && it.allZonesOnly;
            b(1).Enable = onOff(~locked && (isempty(obj.E) || any(strcmp(avail, 'platform'))));
            b(2).Enable = onOff(~locked && (isempty(obj.E) || any(strcmp(avail, 'reward'))));
            %
            % SV, December 4, 2026: I changed
            % b(3).Enable = onOff(isempty(it) || ~it.needsZone);
            % to this (Hab only: All zones shows Platform and Reward as rows, so a behavior that needs a zone can pick it,
            % Sam: "you can show platform and reward ROIs at the same time"):
            b(3).Enable = onOff(isempty(it) || ~it.needsZone || obj.habOnlyView());
            %
            %
        end

        function placeTable(obj)
            % one zone: numbers under the plots (A, C); every zone: on the right (B)
            r = obj.U.right;
            show = obj.Sel.showTable;                    % hidden: the plots take the room (Sam, 2026-11-20)
            % SV, December 4, 2026: I changed
            % if numel(obj.V.zones) == 1
            % to this (Hab only with zones as rows has bars too, so its numbers go under the plots, as for one zone):
            if numel(obj.V.zones) == 1 || numel(obj.V.periods) == 1
            %
                r.RowHeight = {30, '1x', 235 * show};
                r.ColumnWidth = {'1x', 0};
                obj.U.plotArea.Layout.Row = 2; obj.U.plotArea.Layout.Column = [1 2];
                obj.U.tablePanel.Layout.Row = 3; obj.U.tablePanel.Layout.Column = [1 2];
            else
                r.RowHeight = {30, '1x', 0};
                r.ColumnWidth = {'1x', 380 * show};
                obj.U.plotArea.Layout.Row = [2 3]; obj.U.plotArea.Layout.Column = 1;
                obj.U.tablePanel.Layout.Row = 2; obj.U.tablePanel.Layout.Column = 2;
            end
        end

        function toggleNumbers(obj, show)
            % the numbers drop down under the plots (or on the right in "Every zone"); plots are not recalculated
            obj.Sel.showTable = logical(show);
            obj.U.numbersBtn.Value = obj.Sel.showTable;
            if obj.Sel.showTable
                obj.U.numbersBtn.Text = ['Hide numbers ' char(9652)];
            else
                obj.U.numbersBtn.Text = ['Show numbers ' char(9662)];
            end
            if isempty(obj.V), return; end
            obj.placeTable();
            if obj.Sel.showTable, obj.fillTable(); end
        end

        function fillTableMenu(obj)
            vw = obj.V;
            keys = zeros(0, 3); items = {};
            % SV, December 5, 2026: I added (Sam's paired items, Platform vs Reward and Reward, tone vs ITI: their tables
            % are the two numbers per mouse and day, key type 3, tableFor)
            if isfield(vw.item, 'paired') && vw.item.paired && isfield(vw.P, 'pair') && ~isempty(vw.P(1).pair)
                for p = 1:numel(vw.periods)
                    keys(end + 1, :) = [1 p 3]; %#ok<AGROW>
                    items{end + 1} = sprintf('%s · %s and %s (per day)', periodText(vw.periods{p}), ...
                        vw.P(1, p).pair.names{:}); %#ok<AGROW>
                end
                old = obj.U.tableWhich.Value;
                obj.TableKeys = keys;
                obj.U.tableWhich.Items = items;
                if any(strcmp(items, old)), obj.U.tableWhich.Value = old; else, obj.U.tableWhich.Value = items{1}; end
                return;
            end
            %
            % SV, December 16, 2026: I added (Avoidance vs reward: its table is the two axes per mouse and day,
            % key type 4, tableFor)
            if isfield(vw, 'XY') && ~isempty(vw.XY)
                obj.TableKeys = [1 1 4];
                obj.U.tableWhich.Items = {sprintf('%s and %s (per day)', vw.XY.yName, vw.XY.xName)};
                obj.U.tableWhich.Value = obj.U.tableWhich.Items{1};
                return;
            end
            %
            for z = 1:numel(vw.zones)
                for p = 1:numel(vw.periods)
                    keys(end + 1, :) = [z p 1]; %#ok<AGROW>
                    items{end + 1} = sprintf('%s · %s', zoneText(vw.zones{z}), periodText(vw.periods{p})); %#ok<AGROW>
                end
            end
            % SV, December 4, 2026: I changed
            % if numel(vw.zones) == 1
            %     for p = 1:numel(vw.periods)
            %         keys(end + 1, :) = [1 p 2]; %#ok<AGROW>
            %         items{end + 1} = sprintf('%s · %s · bars (per day)', zoneText(vw.zones{1}), periodText(vw.periods{p})); %#ok<AGROW>
            %     end
            % end
            % to this (Hab only with zones as rows: each zone has its bars too):
            if numel(vw.zones) == 1 || numel(vw.periods) == 1
                for z = 1:numel(vw.zones)
                    for p = 1:numel(vw.periods)
                        keys(end + 1, :) = [z p 2]; %#ok<AGROW>
                        items{end + 1} = sprintf('%s · %s · bars (per day)', zoneText(vw.zones{z}), ...
                            periodText(vw.periods{p})); %#ok<AGROW>
                    end
                end
            end
            %
            old = obj.U.tableWhich.Value;
            obj.TableKeys = keys;
            obj.U.tableWhich.Items = items;
            if any(strcmp(items, old)), obj.U.tableWhich.Value = old; else, obj.U.tableWhich.Value = items{1}; end
        end

        function k = whichTable(obj)
            k = find(strcmp(obj.U.tableWhich.Items, obj.U.tableWhich.Value), 1);
            if isempty(k), k = 1; end
        end

        function [T, rows, cols, title] = tableFor(obj, k)
            vw = obj.V;
            key = obj.TableKeys(k, :);
            pan = vw.P(key(1), key(2));
            rows = vw.mice;
            % SV, November 21, 2026: I changed
            % if numel(vw.days) == 1, dayTxt = vw.days{1}; else, dayTxt = 'All days'; end
            % to this (a day group's name, e.g. All conflict days):
            if numel(vw.days) == 1
                dayTxt = vw.days{1};
            elseif isfield(vw, 'dayLabel')
                dayTxt = vw.dayLabel;
            else
                dayTxt = 'All days';
            end
            %
            % SV, December 5, 2026: I changed
            % if key(3) == 1
            % to this (+ key type 3, a paired item's two numbers per mouse and day, below):
            if key(3) == 4
                % SV, December 16, 2026: I added (Avoidance vs reward: the two axes per mouse and day)
                T = []; cols = {};
                for d = 1:numel(vw.days)
                    T = [T, vw.XY.y(:, d), vw.XY.x(:, d)]; %#ok<AGROW>
                    cols = [cols, strcat(vw.short{d}, {' '}, {vw.XY.yName, vw.XY.xName})]; %#ok<AGROW>
                end
                what = 'mean over each day''s tones and ITIs';
            elseif key(3) == 3
                T = []; cols = {};
                for d = 1:numel(vw.days)
                    T = [T, pan.pair.a(:, d), pan.pair.b(:, d)]; %#ok<AGROW>
                    cols = [cols, strcat(vw.short{d}, {' '}, pan.pair.names)]; %#ok<AGROW>
                end
                what = 'mean over each day''s tones';
            elseif key(3) == 1
            %
                T = []; cols = {};
                for d = 1:numel(vw.days)
                    T = [T, pan.day{d}.M]; %#ok<AGROW>
                    lab = pan.day{d}.labels;
                    if numel(vw.days) > 1, lab = strcat(vw.short{d}, {' '}, lab); end
                    cols = [cols, lab]; %#ok<AGROW>
                end
                what = sprintf('%s bins', binText(vw.bins));
            else
                T = pan.summary; cols = vw.short;
                what = 'mean over each day''s tones';
            end
            title = sprintf('%s (%s) · %s · %s · %s · %s', vw.item.name, vw.item.unit, periodText(pan.period), ...
                zoneText(pan.zone), dayTxt, what);
        end

        function fillTable(obj)
            if isempty(obj.TableKeys), return; end
            [T, rows, cols, title] = obj.tableFor(obj.whichTable());
            [S, rn] = withStats(T, rows, obj.V);
            c = arrayfun(@(x) sprintf('%.1f', x), S, 'UniformOutput', false);
            isN = startsWith(rn(:), 'n');                % the n rows: whole numbers
            c(isN, :) = arrayfun(@(x) sprintf('%d', x), S(isN, :), 'UniformOutput', false);
            c(isnan(S)) = {''};
            obj.U.table.Data = [rn(:), c];
            obj.U.table.ColumnName = [{'Mouse'}, cols];
            w = 54;
            if numel(obj.V.days) > 1, w = 84; end        % full day names in the headers (TrainD1 1-3)
            % SV, December 16, 2026: I changed
            % if obj.TableKeys(obj.whichTable(), 3) == 3, w = 118; end   % SV, December 5, 2026: I added (TrainD1 Platform)
            % to this (+ Avoidance vs reward, whose headers are as long):
            if ismember(obj.TableKeys(obj.whichTable(), 3), [3 4]), w = 118; end
            %
            obj.U.table.ColumnWidth = [{110}, repmat({w}, 1, numel(cols))];
            obj.U.tableTitle.Text = title;
        end

        function txt = tableText(obj, k)
            [T, rows, cols, title] = obj.tableFor(k);
            vw = obj.V;
            if numel(vw.groups) <= 1
                txt = fplot.copy_text(T, rows, cols, title);
            else
                txt = '';
                for g = 1:numel(vw.groups)
                    r = strcmp(vw.group, vw.groups{g});
                    txt = [txt, fplot.copy_text(T(r, :), rows(r), cols, sprintf('%s · %s', title, vw.groups{g}))]; %#ok<AGROW>
                end
            end
        end

        function copyTable(obj)
            if isempty(obj.TableKeys), return; end
            clipboard('copy', obj.tableText(obj.whichTable()));
        end

        function pickSave(obj)
            if strcmp(obj.Mode, 'photometry') && ~isempty(obj.Phot), obj.Phot.pickSave(); return; end   % SV, December 2, 2026: I added
            vw = obj.V;
            if numel(vw.days) == 1, d = vw.days{1}; else, d = 'AllDays'; end
            z = 'EveryZone';
            if numel(vw.zones) == 1, z = strrep(zoneText(vw.zones{1}), ' ', ''); end
            name = sprintf('%s_%s_%s_%s.pdf', strrep(vw.item.name, ' ', ''), d, z, vw.bins);
            start = obj.Root;
            if isempty(start) || ~isfolder(start), start = pwd; end
            [f, p] = uiputfile({'*.pdf', 'PDF, vector (edit in Illustrator)'; '*.png', 'PNG picture (300 dpi)'}, ...
                'Save figure', fullfile(start, name));
            if ischar(f), obj.saveFigure(fullfile(p, f)); end
        end

        function relabel(obj)
            % SV, December 10, 2026: I changed
            % if ~isvalid(obj) || isempty(obj.H) || ~isstruct(obj.H) || ~all(isgraphics(obj.H.ax(:))), return; end
            % to this (a paired page has bars only, and they have labels to place too; day_labels skips what is gone):
            if ~isvalid(obj) || isempty(obj.H) || ~isstruct(obj.H), return; end
            % SV, December 16, 2026: I changed
            % axs = [obj.H.ax(:); obj.H.bars(:)];
            % to this (+ the preference index beside a paired row, whose group names and day sit the same way)
            axs = [obj.H.ax(:); obj.H.bars(:)];
            if isfield(obj.H, 'index'), axs = [axs; obj.H.index(:)]; end
            %
            if ~any(isgraphics(axs)), return; end
            %
            % SV, December 2, 2026: I added (the half-second relabel timer could fire while the window was being
            % closed and print "Invalid superclass name" from drawnow: 40 times in the 1.1.0 release checks, which
            % close windows right after drawing. A window going away needs no labels)
            if isempty(obj.Fig) || ~isvalid(obj.Fig) || strcmp(obj.Fig.BeingDeleted, 'on'), return; end
            %
            % SV, December 10, 2026: I changed
            % fplot.day_labels(obj.H.ax);
            % to this (+ the paired bars):
            fplot.day_labels(axs);
            %
        end

        % SV, December 2, 2026: I changed
        % function showNotes(obj)
        %     if isempty(obj.E) || isempty(obj.E.notes), return; end
        %     uialert(obj.Fig, strjoin(obj.E.notes, newline), 'Notes about this experiment', 'Icon', 'info');
        % end
        % to this (+ the Photometry view's notes: recordings not used, sessions left out, in that view):
        function showNotes(obj)
            c = {};
            if ~isempty(obj.E), c = obj.E.notes(:); end
            if strcmp(obj.Mode, 'photometry'), c = obj.allNotes(); end
            if isempty(c), return; end
            uialert(obj.Fig, strjoin(c, newline), 'Notes about this experiment', 'Icon', 'info');
        end
        %
        %
    end
end

% SV, November 20, 2026: I added the helpers below.
function s = segmented(parent, texts, values, w, cb)
% a row of toggle buttons, one pressed (the Bins / Zone pickers of the mock-ups)
s.group = uibuttongroup(parent, 'BorderType', 'none', ...
    'SelectionChangedFcn', @(~, ev) cb(ev.NewValue.UserData));
s.buttons = gobjects(1, numel(texts));
for k = 1:numel(texts)
    s.buttons(k) = uitogglebutton(s.group, 'Text', texts{k}, 'Position', [1 + (k - 1) * w, 2, w, 26]);
    s.buttons(k).UserData = values{k};
end
s.values = values;
end

% SV, December 17, 2026: I added (Sam's pick B: a row that looks like the segmented pickers but whose buttons toggle
% on their own, so several bins can be on at once. uibuttongroup would allow only one, so these are plain toggle
% buttons on a panel, and the callback carries which one changed)
function s = multiToggle(parent, texts, w, cb)
% SV, December 17, 2026: I changed uitogglebutton to a state uibutton here. **R2020b's ToggleButton has no
% ValueChangedFcn**, so the Plot tab would not open at all on the rig's MATLAB ("Unrecognized property
% ValueChangedFcn for class ToggleButton", found by the core thread's T31 against this source). A toggle button only
% answers its uibuttongroup's SelectionChangedFcn, which allows one pressed button, and Sam asked for several bins at
% once. uibutton(..., 'state') is the control that both toggles and reports its own change in R2020b, and the Show
% numbers button has used it since November.
s.panel = uipanel(parent, 'BorderType', 'none');
s.buttons = gobjects(1, numel(texts));
for k = 1:numel(texts)
    s.buttons(k) = uibutton(s.panel, 'state', 'Text', texts{k}, 'Position', [1 + (k - 1) * w, 2, w, 26], ...
        'Value', k == 1, 'ValueChangedFcn', @(src, ~) cb(k, src.Value));
end
s.texts = texts;
end

function pick(s, value)
k = find(strcmp(s.values, value), 1);
if ~isempty(k) && s.group.SelectedObject ~= s.buttons(k), s.group.SelectedObject = s.buttons(k); end
end

function c = textOn(bg)
% black text on light colours, white on dark ones
if 0.299 * bg(1) + 0.587 * bg(2) + 0.114 * bg(3) > 0.55, c = [0 0 0]; else, c = [1 1 1]; end
end

% SV, December 17, 2026: I added (Sam: "when i hover over control grey, have another list that appears next to it with
% all the available grey colors". A grey is a colour whose red, green and blue are within 6/255 of each other, so the
% list is found from the palette itself and any grey he adds later joins it. Control Grey stays in the main list and
% stands for the family, dark to light; it is also the one a control group gets by default)
function [names, rgb, greyNames, greyRgb] = greyFamily(names, rgb)
% SV, December 17, 2026: isGrey is transposed to a ROW on purpose. max(rgb, [], 2) gives a column, strcmp(names, ...)
% gives a row, and "column | row" expands into a square logical that indexes past the end of the list ("the logical
% indices contain a true value outside of the array bounds", which is how this first ran).
isGrey = ((max(rgb, [], 2) - min(rgb, [], 2)) <= 6 / 255)';
[~, ord] = sort(mean(rgb(isGrey, :), 2));                    % dark to light
ord = ord(:)';                                               % a row, so the names stay a 1 x n cell
greyNames = names(isGrey); greyNames = greyNames(ord);
greyRgb = rgb(isGrey, :); greyRgb = greyRgb(ord, :);
if numel(greyNames) < 2, greyNames = {}; greyRgb = zeros(0, 3); return; end
keep = ~isGrey | strcmp(names, 'Control Grey');              % one row for the whole family
if ~any(strcmp(names, 'Control Grey'))                       % no Control Grey in this palette: the darkest grey leads
    keep = ~isGrey | strcmp(names, greyNames{1});
end
names = names(keep); rgb = rgb(keep, :);
end

% SV, November 29, 2026: I added
function s = dayListText(c)
% 'TrainD1 and Retr', 'TrainD1, TrainD4, and Retr' (Sam's Oxford comma)
if numel(c) <= 1, s = strjoin(c, ''); return; end
if numel(c) == 2, s = [c{1} ' and ' c{2}]; return; end
s = [strjoin(c(1:end - 1), ', ') ', and ' c{end}];
end
%

function v = onOff(tf)
if tf, v = 'on'; else, v = 'off'; end
end

% SV, December 5, 2026: I added
function v = ternaryText(c, a, b)
if c, v = a; else, v = b; end
end

% SV, November 26, 2026: I added (the info window's rows, FCXD_Plot_SVv1.0.2)
function h = infoTextHeight(txt, W, fs)
% pixels a wrapped label of this text needs at width W and font size fs (word by word, Helvetica-ish widths)
cpl = max(20, floor(W / (0.50 * fs)));
nl = 1; len = 0;
words = strsplit(txt, ' ');
for i = 1:numel(words)
    if len > 0 && len + numel(words{i}) + 1 > cpl, nl = nl + 1; len = numel(words{i}); else, len = len + numel(words{i}) + 1; end
end
h = ceil(nl * fs * 1.38) + 2;
end
%

function [S, names] = withStats(T, rows, V)
% the table's mouse rows, then Mean, SEM and n (per group when there are two)
S = T; names = rows(:)';
gs = V.groups;
for g = 1:numel(gs)
    if numel(gs) > 1, r = strcmp(V.group, gs{g}); tag = [' ' gs{g}]; else, r = true(size(rows)); tag = ''; end
    X = T(r, :);
    n = sum(~isnan(X), 1);
    m = mean(X, 1, 'omitnan');
    e = std(X, 0, 1, 'omitnan') ./ sqrt(max(n, 1));
    e(n < 2) = NaN;
    S = [S; m; e; n]; %#ok<AGROW>
    names = [names, {['Mean' tag], ['SEM' tag], ['n' tag]}]; %#ok<AGROW>
end
end

function s = zoneText(z)
switch z
    case '',         s = 'All zones';                % SV, November 20, 2026: was 'Whole box' (Sam's button name)
    case 'platform', s = 'Platform';
    case 'reward',   s = 'Reward zone';
    otherwise,       s = z;
end
end

% SV, December 4, 2026: I changed
% function s = periodText(p)
% if strcmp(p, 'tone'), s = 'Tone ON'; else, s = 'Tone OFF'; end
% end
% to this (+ 'pooled': Hab only, each silent tone with the ITI after it):
% SV, December 5, 2026: I changed the function below (+ 'toneiti', Reward, tone - ITI and its paired item: one row)
function s = periodText(p)
switch p
    case 'tone',    s = 'Tone ON';
    case 'pooled',  s = 'Tone + ITI';
    case 'toneiti', s = ['Tone ' char(8722) ' ITI'];
    otherwise,      s = 'Tone OFF';
end
end
%
%

function s = binText(b)
switch b
    case 'each',  s = 'each-tone';
    case 'three', s = '3-tone';
    case 'session', s = 'whole-session';       % SV, December 9, 2026: I added (FCXD_Plot_SVv1.5.0, Session bins)
    otherwise,    s = 'all-tone';
end
end
%

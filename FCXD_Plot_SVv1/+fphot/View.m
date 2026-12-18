classdef View < handle
    % FPHOT.VIEW  The Photometry view of the Plot add-on (Plot > Behavior | Photometry), Sam's look B of 2026-12-02.
    %
    %   V = fphot.View(host, leftParent, rightParent)
    %   host   function handles from FCXD_Plot_SVv1 (so the view shares its folder, Days, Mice, group colours and
    %          recording guard): root(), listing(), days(), mice(), groupStyle(groups), busy(), status(msg), say(msg)
    %   leftParent    the grid cell of the Behavior panel (the Event panel goes there, shown instead of it)
    %   rightParent   the grid cell of the behaviour plots (the photometry plots go there, shown instead of them)
    %
    % Sam's rules for Plot hold here too: nothing is read or calculated until Calculate (recordings are only listed,
    % from the folder names and each block's Notes.txt, when the view is first shown), never while recording, and the
    % maths are his scripts' (fphot.session, fphot.events, fphot.trials, fphot.auc). A session's cleaned signal is
    % kept in a cache outside the data (CacheDir), so a second Calculate reads no recording again.
    %
    % Two kinds of plot:
    %   events          one row per side of the event (e.g. on vs off platform), one trace panel per ticked day
    %                   (group mean +- SEM across mice of each mouse's mean trace; grey baseline band, blue AUC band,
    %                   dashed line at the event), then the AUC per mouse across days (bars = group mean, dots = mice,
    %                   SEM, rank-sum p when there are two groups, as in Sam's report). A click on a trace panel opens
    %                   each mouse's trials as heatmaps.
    %   Whole session   one mouse, one day: the signal (z over the session) over its tone, shock, platform, reward
    %                   zone, freezing, poke and reward bands, the 465 with its 415 fit (the QC), and 2-min bins.
    %
    % SV, December 2, 2026: I added this file (FCXD_Plot_SVv1.1.0; Sam: "Yes, look B").

    properties
        Host = struct()
        U = struct()
        EventId = 'tone_platform'
        Win = []                    % containers.Map, event id -> struct(pre, post, base, auc, minBout, when)
        Tones = 'all'               % 'all', '1-3', '4-6', '7-9'
        Chan = 1                    % 1 = 465, 2 = 560
        % SV, December 3, 2026: I changed
        % ShowMice = false
        % to this (Sam, via FCXD_Run's thread: "also in the photometry tab, have the show each mouse option default
        % checked"):
        ShowMice = true
        %
        ShowTable = false           % SV, December 4, 2026: I added (the numbers under the plots, Show numbers)
        Blocks = []                 % fphot.find_blocks
        M = []                      % fphot.match
        Runs = []                   % containers.Map, day -> runs read by this view (days the Behavior view hasn't read)
        Res = []                    % last events result
        Sess = []                   % last whole-session result
        Notes = cell(0, 1)
        CacheDir = fullfile(getenv('LOCALAPPDATA'), 'FCXD_Plot_SVv1', 'photometry_cache')
        Reader = @fphot.read_block  % checks pass their own
        Busy = false                % true while Calculate runs: a second click (its status lines let clicks through) waits
        ChangedWhileBusy = false    % a choice changed during Calculate: Calculate stays lit afterwards
        Ignored = 0                 % Calculate clicks ignored because one was running (for the speed and glitch test)
        PMem = []                   % containers.Map, recording|session -> the light session data (sessionFor)
        Lay = []                    % the plots on screen (grid, axes) and their layout key: the same layout is reused
                                    % (cla) instead of built again, 0.13 s against ~1.4 s for 12 panels in R2020b
        Drag = []                   % SV, December 3, 2026: I added. A band being dragged (startDrag .. dragEnd)
        % SV, December 3, 2026: I added (Sam's Y axis boxes)
        YLim = []                   % containers.Map, event id -> [min max] (NaN = automatic); in phot_y_axis.json
        YFrom = []                  % the file YLim was read from (read again when the settings folder changes)
        %
        % SV, December 5, 2026: I added (the TMS events; Sam: "add a tab to only the photometry tab for traces collected
        % during TMS ... when the dose is over, ill drop the traces into a tms day folder on box, and i want to be able
        % to plot them immediately", then "i think you can add 'TMS' to the list of behaviors we can analyze in the
        % photometry tab. that seems like the most consistent way to integrate it": a TMS section in the event menu)
        FoundPma = ''               % the found line for the PMA events ("Photometry found for 5 of 5 sessions.")
        FoundTms = ''               % and for the TMS events ("TMS day TMS: 8 recordings, 4 mice ...")
        TmsDays = []                % fphot.tms_find (listed when the view is first shown)
        TmsDay = ''                 % the TMS day picked
        TmsW = []                   % last TMS Whole session result
        TMem = []                   % containers.Map, recording folder -> fphot.tms_block (read once)
        TmsPicks = []               % struct array (experiment, day, tms): Sam's TMS mice, SettingsDir\tms_groups.json
        TmsPickFrom = []            % the file TmsPicks was read from
        TmsListedRoot = ''          % SV, December 7, 2026: I added (the folder TmsDays was listed for, so a folder with no TMS day isn't listed again and again)
        %
        % SV, December 7, 2026: I added (1.4.0; Sam: "Yes, A, but I want to be able to change the bins, so just call it
        % binned. You can do 1min, 2min, 5min bins", then T2, a Measure menu for every bar, and "Trough" by name)
        TmsB = []                   % last TMS Binned or First 10 trains result (each mouse's trials, sets made at draw)
        Measure = 'auc'             % the Measure menu: 'auc', 'peak', 'trough', 'below' (TMS train, Binned, First 10)
        BinMin = 2                  % the Bins menu: 1, 2, or 5 minutes (Binned)
        %
    end

    properties (Constant)
        ThinScreen = 1500           % points per line on screen (min/max kept per stretch, so no peak is lost); the
        ThinPrint = 4000            % numbers always use every sample. Sam's pipeline thinned its plots too
        % SV, December 3, 2026: I added (the row labels: Sam's epoch icon at the Behavior view's 64 px, the name under it)
        IconSize = 64
        LabelWidth = 104
        %
        % SV, December 4, 2026: I added (Sam: "show all these plots at the same scale as i can see them now for habD1-3,
        % but have to scroll horizontally", "leave the summary bar chart on the right as-is"): a day's trace panel is
        % never narrower than this; more days than fit scroll left to right. Then, on his screenshot of HabD1-3 with a
        % -10 to 30 s trace: "this is a good size to look at photometry traces. i wouldn't want the x-axis to be any more
        % compressed than this": about 420 px a day, so at least 9.6 px per second of trace plus 36 px for the y axis
        MinPxPerSecond = 9.6
        DayAxisMargin = 36
        %
        TmsAucWidth = 200           % SV, December 7, 2026: I added (TMS train: each session's own AUC panel, px)
        TmsSetsSumWidth = 280       % SV, December 7, 2026: I added (TMS Binned / First 10 trains: the summaries' column, px)
        WholeXMaxMin = 11           % SV, December 7, 2026: I added (TMS Whole session: the x axis always reaches 11 min; Sam: 12, then "12 minutes is too long. Make it 11")
    end

    properties (Constant)
        WhenText = {'Any time', 'During tones', 'Between tones', 'Before tone 1', 'Before the shock', 'Shock'}
        WhenValue = {'whole_session', 'whole_tone', 'inter_tone_interval', 'pre_tone_baseline', 'tone_pre_shock', 'shock'}
        TonesText = {'All tones', 'Tones 1-3', 'Tones 4-6', 'Tones 7-9'}
        TonesValue = {'all', '1-3', '4-6', '7-9'}
        % SV, December 16, 2026: I added (Tone onset's Shock menu, Sam's pick A: his pipeline's shock-outcome filter)
        ShockText = {'All tones', 'Shocked', 'Avoided'}
        ShockValue = {'all', 'shocked', 'avoided'}
        %
        % SV, December 7, 2026: I added (1.4.0, the TMS Measure and Bins menus)
        MeasureText = {'Area (AUC)', 'Peak', 'Trough', 'Area below 0'}
        MeasureValue = {'auc', 'peak', 'trough', 'below'}
        BinText = {'1 min', '2 min', '5 min'}
        BinValue = {1, 2, 5}
        %
    end

    methods
        function obj = View(host, leftParent, leftCell, rightParent, rightCell)
            % leftCell, rightCell = [row column] of the grid cells the two panels share with the Behavior view
            obj.Host = host;
            obj.Runs = containers.Map();
            obj.resetWindows();
            obj.build(leftParent, rightParent);
            obj.U.left.Layout.Row = leftCell(1); obj.U.left.Layout.Column = leftCell(2);
            obj.U.right.Layout.Row = rightCell(1); obj.U.right.Layout.Column = rightCell(2);
        end

        function selectionChanged(obj)
            % a day or mouse box changed in the shared panels: Calculate lights, the Whole session menu follows
            if obj.isTmsEvent(), obj.markStale(''); return; end   % SV, December 5, 2026: I added (TMS: the Mice ticks)
            if isempty(obj.M), return; end
            obj.fillSessionMenus();
            obj.markStale('');
        end

        function onRoot(obj)
            % another folder (or the same one read again): forget what was found and calculated
            obj.Blocks = []; obj.M = []; obj.Res = []; obj.Sess = [];
            obj.Runs = containers.Map(); obj.Notes = cell(0, 1); obj.PMem = [];
            % SV, December 5, 2026: I added (the TMS days are forgotten too)
            obj.TmsDays = []; obj.TmsDay = ''; obj.TmsW = []; obj.TMem = []; obj.FoundPma = ''; obj.FoundTms = '';
            %
            obj.TmsListedRoot = '';                      % SV, December 7, 2026: I added
            obj.TmsB = [];                               % SV, December 7, 2026: I added (1.4.0)
            obj.clearPlots('Open the Photometry view to look for recordings.');
            obj.U.found.Text = '';
        end

        function onShown(obj)
            % the view is shown: list the recordings once (folder listing + Notes.txt, no recording is read)
            if isempty(obj.Host.root()), return; end
            if isempty(obj.M), obj.listBlocks(); end
            if isempty(obj.TmsDays), obj.listTms(); end   % SV, December 5, 2026: I added (and the TMS days)
            obj.fillSessionMenus();
        end

        % SV, December 5, 2026: I added the methods below (the TMS events)
        function tf = isTmsEvent(obj)
            tf = startsWith(obj.EventId, 'tms_');
        end

        function listTms(obj)
            % the TMS days and their recordings (folder listings + Notes.txt, nothing read)
            obj.TmsDays = fphot.tms_find(obj.Host.root());
            obj.TmsListedRoot = obj.Host.root();         % SV, December 7, 2026: I added (see tmsAssignment)
            names = {obj.TmsDays.name};
            if isempty(names)
                obj.U.tmsDay.Items = {'(none)'}; obj.U.tmsDay.ItemsData = {''};
                obj.TmsDay = '';
            else
                obj.U.tmsDay.Items = names; obj.U.tmsDay.ItemsData = names;
                if ~any(strcmp(names, obj.TmsDay)), obj.TmsDay = names{end}; end   % (the newest name last)
                obj.U.tmsDay.Value = obj.TmsDay;
            end
            for k = 1:numel(obj.TmsDays), obj.Notes = [obj.Notes; obj.TmsDays(k).notes]; end
            obj.Notes = unique(obj.Notes, 'stable');
            obj.fillTmsMice();
            obj.tmsDayTip();                             % SV, December 5, 2026: I added (the whole path on hover)
            D = obj.tmsDayInfo();
            if isempty(D)
                % SV, December 5, 2026: I changed
                % obj.FoundTms = ['No TMS day folder here. Make a folder whose name starts with TMS (e.g. TMS or TmsD1) ' ...
                %     'next to the Day folders, drop the day''s TDT recordings in it, then click Check again.'];
                % to this (1.1.5: TMS anywhere in the name, e.g. Sam's PVFP_TmsSham_SV_Aug25_photometry):
                obj.FoundTms = ['No TMS day folder here. Make a folder with TMS in its name (e.g. TMS, TmsD1 or ' ...
                    'PVFP_TmsSham_SV_Aug25_photometry) next to the Day folders, drop the day''s TDT recordings in it ' ...
                    '(or in Tms1, Tms10, Sham1, Sham10 inside it), then click Check again.'];
                %
            else
                per = arrayfun(@(m) sum(strcmp({D.blocks.mouse}, m{1})), D.mice);
                obj.FoundTms = sprintf('TMS day %s: %d recordings, %d mice (%s).', D.name, numel(D.blocks), ...
                    numel(D.mice), strjoin(D.labels, ', '));
                if any(per ~= max(per))
                    obj.FoundTms = sprintf('%s  Not every mouse has %d recordings (Notes).', obj.FoundTms, max(per));
                    for m = find(per ~= max(per))
                        obj.Notes{end + 1, 1} = sprintf('TMS %s: %s has %d recording(s), the others %d', D.name, ...
                            D.mice{m}, per(m), max(per));
                    end
                end
            end
            obj.showFound();
            if obj.isTmsEvent() && ~obj.hasPlot()
                if isempty(D)
                    obj.clearPlots(obj.FoundTms);
                % SV, December 5, 2026: I changed
                % else
                %     obj.clearPlots('Tick the TMS mice on the left (the rest are Sham), then click Calculate.');
                % end
                % to this (1.2.0: with Tms1 / Sham10 folder names the ticks are already there):
                elseif isfield(D, 'condition') && any(~cellfun(@isempty, D.condition))
                    obj.clearPlots(['TMS and Sham come from the Tms / Sham folder names (change the ticks on the ' ...
                        'left if needed), then click Calculate.']);
                else
                    obj.clearPlots('Tick the TMS mice on the left (the rest are Sham), then click Calculate.');
                end
                %
            end
            obj.markStale('');
            obj.Host.changed();
        end

        % SV, December 5, 2026: I added this method (Sam: "any path name i hover over i want to see the whole path")
        function tmsDayTip(obj)
            D = obj.tmsDayInfo();
            if isempty(D)
                obj.U.tmsDay.Tooltip = 'The TMS day folder (a folder with TMS in its name)';
            else
                obj.U.tmsDay.Tooltip = D.folder;
            end
        end

        function showFound(obj)
            % the found line under the controls: the TMS day's for a TMS event, the PMA recordings' otherwise
            if obj.isTmsEvent(), obj.U.found.Text = obj.FoundTms; else, obj.U.found.Text = obj.FoundPma; end
        end

        function setTmsDay(obj, name)
            obj.TmsDay = name;
            if any(strcmp(obj.U.tmsDay.ItemsData, name)), obj.U.tmsDay.Value = name; end
            obj.tmsDayTip();                             % SV, December 5, 2026: I added (the whole path on hover)
            obj.fillTmsMice();
            obj.markStale('');
            if isfield(obj.Host, 'groupsChanged'), obj.Host.groupsChanged(); end   % SV, December 7, 2026: I added (Sam's pick B)
        end

        function setTmsMice(obj, mice)
            % the TMS mice of the TMS day shown (the rest are Sham); kept for this experiment and day
            D = obj.tmsDayInfo();
            if isempty(D), return; end
            mice = intersect(cellstr(mice), D.mice);
            obj.loadPicks();
            key = obj.experimentName();
            k = find(strcmp({obj.TmsPicks.experiment}, key) & strcmp({obj.TmsPicks.day}, D.name), 1);
            if isempty(k), k = numel(obj.TmsPicks) + 1; end
            obj.TmsPicks(k).experiment = key; obj.TmsPicks(k).day = D.name; obj.TmsPicks(k).tms = mice(:)';
            obj.savePicks();
            obj.fillTmsMice();
            obj.markStale('');
            if isfield(obj.Host, 'groupsChanged'), obj.Host.groupsChanged(); end   % SV, December 7, 2026: I added (Sam's pick B)
        end

        function m = tmsMice(obj)
            % the TMS mice picked for the TMS day shown; none picked yet = those whose PMA sessions say tms
            m = {};
            D = obj.tmsDayInfo();
            if isempty(D), return; end
            obj.loadPicks();
            k = find(strcmp({obj.TmsPicks.experiment}, obj.experimentName()) & strcmp({obj.TmsPicks.day}, D.name), 1);
            if ~isempty(k), m = cellstr(obj.TmsPicks(k).tms); m = m(~cellfun(@isempty, m)); return; end
            % SV, December 5, 2026: I added (1.1.5: the TMS day's own Tms<n> / Sham<n> folder names come first)
            if isfield(D, 'condition') && any(~cellfun(@isempty, D.condition))
                m = D.mice(strcmp(D.condition, 'tms'));
                return;
            end
            %
            E = obj.Host.listing();
            if isempty(E) || ~isfield(E, 'list'), return; end
            for d = 1:numel(E.list)
                L = E.list{d};
                if isempty(L), continue; end
                % SV, December 7, 2026: I changed
                % m = [m, {L(strcmpi({L.group}, 'tms')).mouse}]; %#ok<AGROW>
                % to this (the folders' own groups, group0, once fplot.apply_groups has set the groups):
                if isfield(L, 'group0'), gg = {L.group0}; else, gg = {L.group}; end
                m = [m, {L(strcmpi(gg, 'tms')).mouse}]; %#ok<AGROW>
                %
            end
            m = intersect(unique(m), D.mice);
        end
        %

        % SV, December 7, 2026: I added (Sam's pick B: "the rest of the experiments Days should match what is assigned
        % in B and if there is any mismatch there is a problem", and "if for whatever reason the TMS day photometry is
        % not in the folder, you should still be able to determine which mice are on which day from the conflict days
        % after TMS")
        function A = tmsAssignment(obj)
            % each mouse's group for every day of the experiment, for fplot.apply_groups: the TMS day's (the ticks,
            % the rest Sham), then, for mice not on it or with no TMS day, the first conflict day that names one
            % (fplot.day_groups); [] when neither says anything
            A = [];
            root = obj.Host.root();
            if isempty(root), return; end
            if ~strcmp(obj.TmsListedRoot, root), obj.listTms(); end
            B = fplot.day_groups(obj.Host.listing());
            D = obj.tmsDayInfo();
            picks = {};
            if ~isempty(D), picks = obj.tmsMice(); end
            if ~isempty(D) && ~isempty(picks)
                g = repmat({'sham'}, 1, numel(D.mice));
                g(ismember(D.mice, picks)) = {'tms'};
                A = struct('mice', {D.mice}, 'groups', {g}, ...
                    'where', {repmat({sprintf('on the TMS day (%s)', D.name)}, 1, numel(D.mice))});
            end
            if isempty(B), return; end
            if isempty(A), A = B; return; end
            add = ~ismember(B.mice, A.mice);
            A.mice = [A.mice, B.mice(add)]; A.groups = [A.groups, B.groups(add)]; A.where = [A.where, B.where(add)];
        end

        function runs = withGroups(obj, runs, day)
            % one day's sessions with every mouse's group (tmsAssignment); the folder's own group stays in group0
            if isempty(runs), return; end
            Et = struct('days', {{day}}, 'runs', {{runs}}, 'notes', {cell(0, 1)});
            Et = fplot.apply_groups(Et, obj.tmsAssignment());
            runs = Et.runs{1};
        end
        %

        function listBlocks(obj)
            E = obj.Host.listing();
            if isempty(E) || ~isfield(E, 'list'), return; end
            obj.Blocks = fphot.find_blocks(obj.Host.root());
            obj.M = fphot.match(obj.Blocks, E);
            obj.Notes = obj.M.notes;
            n = arrayfun(@(d) sum([E.list{d}.live]), 1:numel(E.days));
            missing = {};
            for d = 1:numel(E.days)
                L = E.list{d};
                for i = find([L.live])
                    if ~isKey(obj.M.bySession, L(i).folder), missing{end + 1} = sprintf('%s %s', E.days{d}, L(i).mouse); end %#ok<AGROW>
                end
            end
            txt = sprintf('Photometry found for %d of %d sessions.', sum(obj.M.found), sum(n));
            if ~isempty(missing) && numel(missing) <= 6
                txt = sprintf('%s  Missing  %s.', txt, strjoin(missing, ', '));
            elseif ~isempty(missing)
                txt = sprintf('%s  Missing %d (Notes lists them).', txt, numel(missing));
                obj.Notes = [obj.Notes; strcat('No photometry for', {' '}, missing(:))];
            end
            % SV, December 5, 2026: I changed
            % obj.U.found.Text = txt;
            % if isempty(obj.Res) && isempty(obj.Sess)
            % to this (the line is the PMA events'; a TMS event shows the TMS day's, and its own empty-plot words):
            obj.FoundPma = txt;
            obj.showFound();
            if ~obj.hasPlot() && ~obj.isTmsEvent()
            %
                if sum(obj.M.found) == 0
                    obj.clearPlots(['No TDT recordings found for these sessions. Drop the TDT blocks into the Day ' ...
                        'folders (any name), then click Check again.']);
                else
                    obj.clearPlots('Pick an event, the days and the mice, then click Calculate.');
                end
            end
            obj.markStale('');
            obj.Host.changed();
        end

        function markStale(obj, msg)
            if obj.Busy, obj.ChangedWhileBusy = true; end
            obj.U.calc.BackgroundColor = [1 0.93 0.62];
            obj.U.calc.FontWeight = 'bold';
            if nargin < 2 || isempty(msg)
                % SV, December 5, 2026: I changed
                % if isempty(obj.Res) && isempty(obj.Sess), msg = ''; else, msg = 'Changed: click Calculate to update.'; end
                % to this (+ the TMS Whole session plot):
                if ~obj.hasPlot(), msg = ''; else, msg = 'Changed: click Calculate to update.'; end
                %
            end
            obj.U.note.Text = msg;
        end

        function calculate(obj)
            if obj.Busy, obj.Ignored = obj.Ignored + 1; return; end   % one Calculate at a time
            if obj.Host.busy(), obj.Host.status('Recording: Plot waits until the session ends.'); return; end
            if isempty(obj.Host.root()), return; end
            % SV, December 5, 2026: I changed
            % if isempty(obj.M), obj.listBlocks(); end        % (before Busy: its own markStale is no change of choice)
            % to this (a TMS event lists the TMS days):
            if obj.isTmsEvent()
                if isempty(obj.TmsDays), obj.listTms(); end
            elseif isempty(obj.M)
                obj.listBlocks();                         % (before Busy: its own markStale is no change of choice)
            end
            %
            obj.Busy = true; obj.ChangedWhileBusy = false;
            obj.U.calc.Enable = 'off';
            done = onCleanup(@() obj.endBusy());          % (runs when calculate returns, also after an error)
            try
                % SV, December 5, 2026: I changed
                % if strcmp(obj.EventId, 'session')
                %     obj.calcSession();
                % else
                %     obj.calcEvents();
                % end
                % to this (+ the two TMS events):
                switch obj.EventId
                    case 'session',     obj.calcSession();
                    case 'tms_train',   obj.calcTms();
                    % SV, December 7, 2026: I changed
                    % case 'tms_session', obj.calcTmsWhole();
                    % case {'tms_binned', 'tms_first'}, obj.calcTmsSets();   % SV, December 7, 2026: I added (1.4.0)
                    % to this (First 10 trains is one trace like Whole session, Sam: "more like the whole session Plot
                    % and less like the aggregated plot"):
                    case {'tms_session', 'tms_first'}, obj.calcTmsWhole();
                    case 'tms_binned', obj.calcTmsSets();
                    %
                    otherwise,          obj.calcEvents();
                end
                %
            catch e
                obj.Host.status(sprintf('Photometry: Calculate failed with "%s".', e.message));
                obj.Host.say(sprintf('Plot: photometry Calculate failed: %s', e.message));
                return;
            end
            obj.U.calc.BackgroundColor = [0.96 0.96 0.96];
            obj.U.calc.FontWeight = 'normal';
            obj.U.note.Text = '';
            obj.Host.changed();
        end

        function endBusy(obj)
            % Calculate ended (or failed): clicks work again; a choice changed meanwhile keeps Calculate lit
            obj.Busy = false;
            if isvalid(obj) && isfield(obj.U, 'calc') && isvalid(obj.U.calc)
                obj.U.calc.Enable = 'on';
                if obj.ChangedWhileBusy, obj.markStale(''); end
            end
        end

        % SV, December 4, 2026: I added (Sam: "the function where i can chose individual mice to see is broken in the
        % photometry section": a click on a mouse in the Mice panel highlights it here too, drawn again, not calculated)
        function highlightChanged(obj)
            % SV, December 5, 2026: I changed
            % if obj.Busy || isempty(obj.Res) || ~isempty(obj.Sess), return; end
            % to this (+ the TMS Whole session plot):
            % SV, December 7, 2026: I changed
            % if obj.Busy || (isempty(obj.Res) && isempty(obj.TmsW)) || ~isempty(obj.Sess), return; end
            % to this (+ TMS Binned and First 10 trains, 1.4.0):
            if obj.Busy || (isempty(obj.Res) && isempty(obj.TmsW) && isempty(obj.TmsB)) || ~isempty(obj.Sess), return; end
            %
            %
            obj.redraw();
        end
        %

        function setEvent(obj, id)
            % pick an event by id (the menu, and checks)
            obj.EventId = id;
            node = findobj(obj.U.tree, 'NodeData', id);
            if ~isempty(node), obj.U.tree.SelectedNodes = node(1); end
            obj.syncControls();
            obj.markStale('');
        end

        function setOption(obj, name, value)
            % 'tones' ('all', '1-3' ...), 'when' (a WhenValue), 'chan' (1 or 2), 'showMice', and the windows:
            % 'pre', 'post', 'base', 'auc', 'minBout' (for the event shown)
            w = obj.Win(obj.EventId);
            switch name
                case 'tones', obj.Tones = value;
                case 'when', w.when = value;
                case 'chan', obj.Chan = value;
                case 'showMice'
                    obj.ShowMice = logical(value);
                    obj.U.showMice.Value = obj.ShowMice;          % (the box follows when the change comes from code)
                    obj.redraw();
                    return;
                % SV, December 7, 2026: I added (1.4.0: the Measure and Bins menus only redraw, the trials are kept)
                case 'measure'
                    obj.Measure = value;
                    obj.U.measure.Value = value;
                    obj.redraw();
                    return;
                case 'bins'
                    obj.BinMin = value;
                    obj.U.bins.Value = value;
                    obj.redraw();
                    return;
                %
                otherwise, w.(name) = value;
            end
            obj.Win(obj.EventId) = w;
            obj.syncControls();
            obj.markStale('');
        end

        function txt = copyText(obj, toClipboard)
            % the numbers shown, tab separated (Copy numbers)
            if nargin < 2, toClipboard = true; end
            txt = '';
            % SV, December 7, 2026: I added (1.4.0: TMS Binned and First 10 trains, every mouse's number per panel)
            if ~isempty(obj.TmsB)
                txt = obj.tmsSetsCopyText();
                if toClipboard && ~isempty(txt), clipboard('copy', txt); end
                return;
            end
            %
            % SV, December 5, 2026: I added (the two TMS plots: every mouse's AUCs by session, or by 2-min bin)
            if ~isempty(obj.TmsW) || (~isempty(obj.Res) && isfield(obj.Res, 'isTms'))
                txt = obj.tmsCopyText();
                if toClipboard && ~isempty(txt), clipboard('copy', txt); end
                return;
            end
            %
            if ~isempty(obj.Sess)                       % (one of Sess and Res is shown, never both)
                s = obj.Sess;
                txt = sprintf('%s\t%s\twhole session, mean z in 2-min bins\nminutes from\tmean z\n', s.mouse, s.day);
                for k = 1:numel(s.binMean)
                    txt = [txt, sprintf('%g\t%.4f\n', s.binEdges(k), s.binMean(k))]; %#ok<AGROW>
                end
            elseif ~isempty(obj.Res)
                r = obj.Res;
                txt = sprintf(['%s\t%s\tTRANGE %g to %g s\tbaseline %g to %g s\tAUC %g to %g s\n' ...
                    'day\tside\tgroup\tmouse\ttrials\tAUC (mean of trials, z*s)\tAUC SEM\tAUC of mean trace\t' ...
                    'peak z\tpeak time (s)\n'], r.item.name, r.tonesText, -r.w.pre, r.w.post, r.w.base, r.w.auc);
                for d = 1:numel(r.days)
                    for s = 1:numel(r.sides)
                        C = r.cell{s, d};
                        for i = 1:numel(C)
                            txt = [txt, sprintf('%s\t%s\t%s\t%s\t%d\t%.4f\t%.4f\t%.4f\t%.4f\t%.3f\n', r.days{d}, ...
                                r.sides{s}, C(i).groupName, C(i).mouse, C(i).a.n, C(i).a.meanOfTrials, C(i).a.sem, ...
                                C(i).a.meanTrace, C(i).a.peak, C(i).a.peakTime)]; %#ok<AGROW>
                        end
                    end
                end
            end
            if toClipboard && ~isempty(txt), clipboard('copy', txt); end
        end

        function saveFigure(obj, file)
            % the plots shown, redrawn on a hidden 11 x 8.5 in page and printed (.pdf vector, .png 300 dpi), the way
            % the Behavior view saves
            % SV, December 5, 2026: I changed
            % if isempty(obj.Res) && isempty(obj.Sess), return; end
            % to this (+ the TMS Whole session plot):
            if ~obj.hasPlot(), return; end
            %
            pg = [11 8.5];
            f = figure('Visible', 'off', 'Color', 'w', 'Units', 'pixels', 'Position', [40 40 pg * 96], ...
                'PaperUnits', 'inches', 'PaperSize', pg, 'PaperPositionMode', 'manual', 'PaperPosition', [0 0 pg]);
            cl = onCleanup(@() close(f));
            if exist('theme', 'file') == 2, try theme(f, 'light'); catch, end, end
            % SV, December 7, 2026: I added (1.4.0: TMS Binned and First 10 trains, the panels in a row for each session,
            % the two summaries stacked at the right, as on screen)
            if ~isempty(obj.TmsB)
                [~, labs] = obj.tmsSetsAll();
                nS = numel(labs); nD = numel(obj.TmsB.days);
                tl = tiledlayout(f, 2 * nD, 2 * nS, 'TileSpacing', 'compact', 'Padding', 'compact');
                title(tl, {obj.tmsSetsTitle(), obj.TmsB.note}, 'FontSize', 11, 'Interpreter', 'none');
                obj.drawTmsSets(@(r, c) setsTile(tl, r, c, nS), true);
                [~, ~, ext] = fileparts(file);
                if strcmpi(ext, '.png'), print(f, file, '-dpng', '-r300'); else, print(f, file, '-dpdf', '-painters'); end
                obj.Host.say(sprintf('Plot: saved %s', file));
                return;
            end
            %
            % SV, December 5, 2026: I changed
            % if ~isempty(obj.Sess)
            % to this (the TMS Whole session page first: a trace and its 2-min bins for each session):
            if ~isempty(obj.TmsW)
                W = obj.TmsW;
                % SV, December 7, 2026: I changed
                % tl = tiledlayout(f, numel(W.S), 3, 'TileSpacing', 'compact', 'Padding', 'compact');
                % title(tl, {W.title, W.note}, 'FontSize', 11);
                % obj.drawTmsWhole(@(r, c) wholeTile(tl, r, c), true);    % (the trace two tiles wide, the bins one)
                % to this (First 10 trains: one trace per row across the page, until Sam picks where its numbers go):
                % SV, December 10, 2026: I changed
                % if W.first10
                %     tl = tiledlayout(f, numel(W.S), 1, 'TileSpacing', 'compact', 'Padding', 'compact');
                %     title(tl, {W.title, W.note}, 'FontSize', 11);
                %     obj.drawTmsWhole(@(r, c) nexttile(tl, r), true);
                % else
                %     tl = tiledlayout(f, numel(W.S), 3, 'TileSpacing', 'compact', 'Padding', 'compact');
                %     title(tl, {W.title, W.note}, 'FontSize', 11);
                %     obj.drawTmsWhole(@(r, c) wholeTile(tl, r, c), true);    % (the trace two tiles wide, the bins one)
                % end
                % to this (First 10 trains' page laid out as Whole session's, its chart at the right):
                tl = tiledlayout(f, numel(W.S), 3, 'TileSpacing', 'compact', 'Padding', 'compact');
                title(tl, {W.title, W.note}, 'FontSize', 11);
                obj.drawTmsWhole(@(r, c) wholeTile(tl, r, c), true);        % (the trace two tiles wide, the chart one)
                %
                %
                % SV, December 7, 2026: I added (the baseline strips in the events' look, once the page is laid out)
                kids = findobj(tl.Children, 'flat', 'Type', 'axes');
                tile = arrayfun(@(a) a.Layout.Tile, kids);
                % SV, December 7, 2026: I changed
                % wholeStrips(kids(mod(tile - 1, 3) == 0), W.blWin / 60, false);
                % to this (+ First 10 trains: every tile is a trace, in s):
                % SV, December 10, 2026: I changed
                % if W.first10
                %     wholeStrips(kids, W.blWin / W.xDiv, false);
                % else
                %     wholeStrips(kids(mod(tile - 1, 3) == 0), W.blWin / W.xDiv, false);
                % end
                % to this (First 10 trains' page has the same tiles as Whole session's; + its pulse lines):
                trace = kids(mod(tile - 1, 3) == 0);
                wholeStrips(trace, W.blWin / W.xDiv, false);
                if W.first10, placePulses(trace); end
                %
                %
                %
            elseif ~isempty(obj.Sess)
            %
                tl = tiledlayout(f, 4, 1, 'TileSpacing', 'compact', 'Padding', 'compact');
                title(tl, obj.Sess.qcText, 'FontSize', 9);
                obj.drawSession(@(r, c) nexttile(tl, r), true);
            else
                nR = numel(obj.Res.sides); nC = numel(obj.Res.days) + 1;
                tl = tiledlayout(f, nR, nC, 'TileSpacing', 'compact', 'Padding', 'compact');
                % SV, December 4, 2026: I changed
                % title(tl, obj.Res.title, 'FontSize', 11);
                % to this (Hab only: the banner's words under the title):
                if isfield(obj.Res, 'habOnly') && obj.Res.habOnly
                    title(tl, {obj.Res.title, obj.Res.note}, 'FontSize', 11);
                else
                    title(tl, obj.Res.title, 'FontSize', 11);
                end
                %
                % SV, December 3, 2026: I changed
                % obj.drawEvents(@(r, c) nexttile(tl, (r - 1) * nC + c), true);
                % to this (a left margin for Sam's icon and the row's name, as on screen):
                tl.OuterPosition = [0.11 0 0.89 1];
                % SV, December 7, 2026: I changed
                % obj.drawEvents(@(r, c) nexttile(tl, (r - 1) * nC + c), true);
                % kids = findobj(tl.Children, 'flat', 'Type', 'axes');
                % tile = arrayfun(@(a) a.Layout.Tile, kids);
                % firstAx = gobjects(1, nR);
                % for s = 1:nR, firstAx(s) = kids(tile == (s - 1) * nC + 1); end
                % obj.printLabels(f, firstAx);
                % % SV, December 4, 2026: I added (the strips' words, once the page is laid out)
                % trace = kids(mod(tile - 1, nC) + 1 < nC);
                % placeStripWords(trace, obj.Res.w, false);
                % to this (TMS train, Sam: "the session 10 plot could be just to the right of the AUC plot for session
                % one with its own AUC for session ten": each session 3 tiles of trace, then 1 of AUC, as on screen):
                if isfield(obj.Res, 'isTms')
                    nD = numel(obj.Res.days); nC = 4 * nD;
                    delete(tl);
                    tl = tiledlayout(f, nR, nC, 'TileSpacing', 'compact', 'Padding', 'compact');
                    title(tl, obj.Res.title, 'FontSize', 11);
                    tl.OuterPosition = [0.11 0 0.89 1];
                    obj.drawEvents(@(r, c) tmsTile(tl, r, c, nD), true);
                    kids = findobj(tl.Children, 'flat', 'Type', 'axes');
                    tile = arrayfun(@(a) a.Layout.Tile, kids);
                    trace = kids(mod(tile - 1, 4) == 0);
                else
                    obj.drawEvents(@(r, c) nexttile(tl, (r - 1) * nC + c), true);
                    kids = findobj(tl.Children, 'flat', 'Type', 'axes');
                    tile = arrayfun(@(a) a.Layout.Tile, kids);
                    trace = kids(mod(tile - 1, nC) + 1 < nC);
                end
                firstAx = gobjects(1, nR);
                for s = 1:nR, firstAx(s) = kids(tile == (s - 1) * nC + 1); end
                obj.printLabels(f, firstAx);
                placeStripWords(trace, obj.Res.w, false);
                %
                % (and the muted speaker on Hab days' tone lines, as on screen)
                ic = fphot.row_icon('silent', 1, obj.iconColour());
                for d = find(cellfun(@(x) silentTone(x, obj.Res.item), obj.Res.days))
                    for s = 1:nR, silentMark(kids(tile == (s - 1) * nC + d), ic, 18); end
                end
                %
            end
            % SV, December 7, 2026: I added (the page title as written: TeX made the "_p" of TmsSham_photometry, and of
            % mice like SDIG_03, a subscript on saved pages; found on the SDIG TMS day, 1.4.0)
            tl.Title.Interpreter = 'none';
            %
            [~, ~, ext] = fileparts(file);
            if strcmpi(ext, '.png'), print(f, file, '-dpng', '-r300'); else, print(f, file, '-dpdf', '-painters'); end
            obj.Host.say(sprintf('Plot: saved %s', file));
        end

        function pickSave(obj)
            % SV, December 5, 2026: I changed
            % if isempty(obj.Res) && isempty(obj.Sess), return; end
            % if ~isempty(obj.Sess)
            % to this (+ the TMS plots' names):
            if ~obj.hasPlot(), return; end
            % SV, December 7, 2026: I changed
            % if ~isempty(obj.TmsW)
            % to this (+ TMS Binned and First 10 trains, 1.4.0):
            if ~isempty(obj.TmsB)
                kinds = struct('binned', sprintf('Binned%gmin', obj.BinMin), 'first', 'First10');
                name = sprintf('Photometry_TMS_%s_%s.pdf', kinds.(obj.TmsB.kind), ...
                    regexprep(obj.TmsB.tmsDay, '[^A-Za-z0-9_-]+', ''));
            elseif ~isempty(obj.TmsW)
            %
                % SV, December 7, 2026: I changed
                % name = sprintf('Photometry_TMS_WholeSession_%s.pdf', regexprep(obj.TmsW.day, '[^A-Za-z0-9_-]+', ''));
                % to this (+ First 10 trains, drawn by the same code since Sam's "more like the whole session Plot"):
                kind = 'WholeSession';
                if obj.TmsW.first10, kind = 'First10'; end
                name = sprintf('Photometry_TMS_%s_%s.pdf', kind, regexprep(obj.TmsW.day, '[^A-Za-z0-9_-]+', ''));
                %
            elseif ~isempty(obj.Res) && isfield(obj.Res, 'isTms')
                name = sprintf('Photometry_TMS_Train_%s.pdf', regexprep(obj.Res.tmsDay, '[^A-Za-z0-9_-]+', ''));
            elseif ~isempty(obj.Sess)
            %
                name = sprintf('Photometry_WholeSession_%s_%s.pdf', obj.Sess.mouse, obj.Sess.day);
            else
                name = sprintf('Photometry_%s.pdf', regexprep(obj.Res.item.name, '[^A-Za-z0-9]+', ''));
            end
            start = obj.Host.root();
            if isempty(start) || ~isfolder(start), start = pwd; end
            [f, p] = uiputfile({'*.pdf', 'PDF, vector (edit in Illustrator)'; '*.png', 'PNG picture (300 dpi)'}, ...
                'Save figure', fullfile(start, name));
            if ischar(f), obj.saveFigure(fullfile(p, f)); end
        end

        function has = hasPlot(obj)
            % SV, December 5, 2026: I changed
            % has = ~isempty(obj.Res) || ~isempty(obj.Sess);
            % to this (+ the TMS Whole session plot):
            % SV, December 7, 2026: I changed
            % has = ~isempty(obj.Res) || ~isempty(obj.Sess) || ~isempty(obj.TmsW);
            % to this (+ TMS Binned and First 10 trains, 1.4.0):
            has = ~isempty(obj.Res) || ~isempty(obj.Sess) || ~isempty(obj.TmsW) || ~isempty(obj.TmsB);
            %
            %
        end

        % SV, December 3, 2026: I added (Sam: "similar to behavior, i need a y-axis max and min box too so i can zoom in")
        function setY(obj, which, str)
            % a Y axis box: which = 'min' or 'max', str = its text ('' = automatic). Kept per event and saved for next
            % time; the plot shown is redrawn, nothing is calculated again
            str = strtrim(char(str));
            v = str2double(str);
            if isempty(str)
                v = NaN;
            elseif ~isfinite(v)
                obj.U.note.Text = 'Y min and Y max must be numbers, or empty for automatic.';
                obj.syncY();
                return;
            end
            y = obj.yFor(obj.EventId);
            y(1 + strcmp(which, 'max')) = v;
            if all(isfinite(y)) && y(2) <= y(1)
                obj.U.note.Text = 'Y max must be above Y min.';
                obj.syncY();
                return;
            end
            obj.YLim(obj.EventId) = y;
            obj.saveY();
            obj.syncY();
            if ~isempty(obj.Res) && strcmp(obj.Res.item.id, obj.EventId), obj.redraw(); end
        end
        %

        % SV, December 3, 2026: I added the two methods below
        function dragBand(obj, kind, win)
            % a band let go at win (Sam's pick A, "recalculate when you let go"): the Windows boxes take the new
            % window and the plot is calculated again from the recordings in memory. kind = 'base' or 'auc'. The
            % mouse calls it through dragEnd; checks call it directly
            obj.setOption(kind, win);
            obj.calculate();
        end

        function openTrials(obj, sd)
            % Sam: "i like the plots that open when you click on the main screen plots, but its a bit annoying. can we
            % just have a button that opens those". One window for the plot shown, with a menu of its days and rows;
            % sd = [row day] to open at (default the first with trials)
            r = obj.Res;
            if isempty(r)
                obj.Host.status('Trials: calculate an event first (the trials are those of the plot shown).');
                return;
            end
            items = {}; where = {};
            for d = 1:numel(r.days)
                for s = 1:numel(r.sides)
                    if isempty(r.cell{s, d}), continue; end
                    items{end + 1} = sprintf('%s   %s   %s', r.days{d}, char(183), r.sides{s}); %#ok<AGROW>
                    where{end + 1} = [s d]; %#ok<AGROW>
                end
            end
            if isempty(items), return; end
            k = 1;
            if nargin >= 2, k = max(1, find(cellfun(@(x) isequal(x, sd), where), 1)); end
            f = uifigure('Name', ['Trials  ' char(183) '  ' r.item.name], 'Position', [120 80 1120 760]);
            g = uigridlayout(f, [2 1], 'RowSpacing', 6);
            g.RowHeight = {24, '1x'};
            dd = uidropdown(g, 'Items', items, 'ItemsData', 1:numel(items), 'Value', k);
            box = uipanel(g, 'BorderType', 'none');
            dd.ValueChangedFcn = @(s, ~) fillTrials(r, where{s.Value}, box);
            fillTrials(r, where{k}, box);
        end
        %

        % SV, December 7, 2026: I added the three methods below (1.4.0, TMS Binned and First 10 trains; public, so the
        % checks read the same panels and numbers the view draws)
        function t = tmsSetsTitle(obj)
            % the head line, with the Bins and Measure menus as they are now
            B = obj.TmsB;
            what = 'First 10 trains';
            % SV, December 10, 2026: I changed
            % if strcmp(B.kind, 'binned'), what = sprintf('Binned, %g-min bins', obj.BinMin); end
            % to this (Sam: "for the binned tab, call it TMS train binned"; the line starts with "TMS "):
            if strcmp(B.kind, 'binned'), what = sprintf('Train binned, %g-min bins', obj.BinMin); end
            %
            t = strjoin({['TMS ' lower(what)], measureName(obj.Measure), B.chanName, B.tmsDay}, '  ·  ');
        end

        function [S, labs] = tmsSetsAll(obj)
            % each mouse's panels for the Bins menu now (S{d}{i}{s}: indices into its trains), and the panels' names,
            % the longest list among the mice (a mouse whose trains stop earlier has its last panels empty)
            B = obj.TmsB;
            S = cell(1, numel(B.days)); labs = {};
            for d = 1:numel(B.days)
                C = B.cell{d};
                S{d} = cell(1, numel(C));
                for i = 1:numel(C)
                    [S{d}{i}, l] = fphot.tms_sets(C(i).trains, B.kind, obj.BinMin);
                    if numel(l) > numel(labs), labs = l; end
                end
            end
        end

        function V = tmsSetsValues(obj, d, k, S, nS)
            % session d, window k (1 = AUC, 2 = AUC 2): each mouse's number by the Measure menu in each panel (mice x nS)
            B = obj.TmsB; C = B.cell{d}; w = B.w;
            win = w.auc;
            if k == 2, win = w.auc2; end
            V = NaN(numel(C), nS);
            for i = 1:numel(C)
                for s = 1:min(nS, numel(S{d}{i}))
                    idx = S{d}{i}{s};
                    if ~isempty(idx), V(i, s) = fphot.tms_measure(C(i).Z(idx, :), w.pre, w.post, win, obj.Measure); end
                end
            end
        end
        %
    end

    methods (Access = private)
        % ------------------------------------------------------------------ building
        function build(obj, leftParent, rightParent)
            muted = [0.42 0.45 0.50];
            ep = uipanel(leftParent, 'Title', 'Event', 'FontWeight', 'bold', 'Visible', 'off');
            obj.U.left = ep;
            % SV, December 3, 2026: I changed
            % g = uigridlayout(ep, [3 1], 'Padding', [4 4 4 4], 'RowSpacing', 4);
            % g.RowHeight = {'1x', 150, 16};
            % to this (+ the Y axis boxes under the Windows boxes; Sam: "similar to behavior, i need a y-axis max and
            % min box too so i can zoom in"):
            % SV, December 5, 2026: I changed
            % g = uigridlayout(ep, [4 1], 'Padding', [4 4 4 4], 'RowSpacing', 4);
            % g.RowHeight = {'1x', 150, 50, 16};
            % to this (Sam: "add 'TMS' to the list of behaviors we can analyze in the photometry tab": under the menu,
            % the TMS day and its TMS mice, shown only while a TMS event is picked):
            g = uigridlayout(ep, [5 1], 'Padding', [4 4 4 4], 'RowSpacing', 4);
            g.RowHeight = {'1x', 0, 150, 50, 16};
            obj.U.leftGrid = g;
            %
            obj.U.tree = uitree(g, 'SelectionChangedFcn', @(~, ev) obj.onTree(ev.SelectedNodes));
            % SV, December 5, 2026: I changed
            % L = fphot.event_list();
            % secs = unique({L.section}, 'stable');
            % for s = 1:numel(secs)
            %     sn = uitreenode(obj.U.tree, 'Text', secs{s});
            %     for k = find(strcmp({L.section}, secs{s}))
            %         uitreenode(sn, 'Text', L(k).name, 'NodeData', L(k).id);
            %     end
            % end
            % expand(obj.U.tree);
            % to this (+ the TMS section, fillTree):
            obj.fillTree();
            % and the TMS day panel (TMS events only): its day, and the TMS mice ticked on the day (the rest Sham)
            tp = uipanel(g, 'Title', 'TMS day', 'BorderType', 'line');
            tg = uigridlayout(tp, [3 1], 'Padding', [4 2 4 2], 'RowSpacing', 2);
            tg.RowHeight = {22, 16, '1x'};
            % SV, December 7, 2026: I changed
            % obj.U.tmsDay = uidropdown(tg, 'Items', {'(none)'}, 'ItemsData', {''}, ...
            %     'Tooltip', 'The TMS day folder (a folder whose name starts with TMS)', ...
            %     'ValueChangedFcn', @(s, ~) obj.setTmsDay(s.Value));
            % to this (since 1.2.0 a TMS day is a folder with TMS anywhere in its name):
            obj.U.tmsDay = uidropdown(tg, 'Items', {'(none)'}, 'ItemsData', {''}, ...
                'Tooltip', 'The TMS day folder (a folder with TMS in its name)', ...
                'ValueChangedFcn', @(s, ~) obj.setTmsDay(s.Value));
            %
            uilabel(tg, 'Text', 'TMS mice (the rest are Sham)', 'FontSize', 11, 'FontColor', muted);
            obj.U.tmsMice = uigridlayout(tg, [1 2], 'Padding', 0, 'RowSpacing', 0, 'ColumnSpacing', 4, 'Scrollable', 'on');
            obj.U.tmsMice.RowHeight = {20};
            %
            wp = uipanel(g, 'Title', 'Windows (s)', 'BorderType', 'line');
            % SV, December 5, 2026: I changed
            % wg = uigridlayout(wp, [6 3], 'Padding', [4 2 4 2], 'RowSpacing', 2, 'ColumnSpacing', 4);
            % wg.RowHeight = {14, 20, 20, 20, 20, 20};
            % to this (+ an AUC 2 row, the TMS train's second window, Sam's v8 AUC_WIN2; 0 high for the PMA events,
            % which have Min bout there instead):
            wg = uigridlayout(wp, [7 3], 'Padding', [4 2 4 2], 'RowSpacing', 2, 'ColumnSpacing', 4);
            wg.RowHeight = {14, 20, 20, 20, 0, 20, 20};
            obj.U.wGrid = wg;
            %
            wg.ColumnWidth = {'1x', 46, 46};
            uilabel(wg, 'Text', ''); uilabel(wg, 'Text', 'from', 'FontColor', muted); uilabel(wg, 'Text', 'to', 'FontColor', muted);
            obj.U.w = struct();
            [obj.U.w.pre, obj.U.w.post] = obj.pairRow(wg, 'Trace', 'pre', 'post');
            [obj.U.w.b0, obj.U.w.b1] = obj.pairRow(wg, 'Baseline', 'base', 'base');
            [obj.U.w.a0, obj.U.w.a1] = obj.pairRow(wg, 'AUC', 'auc', 'auc');
            [obj.U.w.c0, obj.U.w.c1] = obj.pairRow(wg, 'AUC 2', 'auc2', 'auc2');   % SV, December 5, 2026: I added
            uilabel(wg, 'Text', 'Min bout');
            obj.U.w.minBout = uieditfield(wg, 'numeric', 'Limits', [0 600], 'ValueChangedFcn', ...
                @(s, ~) obj.setOption('minBout', s.Value));
            uilabel(wg, 'Text', '');
            rb = uibutton(wg, 'Text', 'Reset to defaults', 'ButtonPushedFcn', @(~, ~) obj.resetEventWindows());
            % SV, December 5, 2026: I changed
            % rb.Layout.Row = 6; rb.Layout.Column = [1 3];
            % to this (one row lower, under the AUC 2 row):
            rb.Layout.Row = 7; rb.Layout.Column = [1 3];
            %
            % SV, December 7, 2026: I added (Sam's TMS Whole session baseline, his pick C: the tick and a second
            % from/to pair on the Baseline row, pooled with the first into one mean and SD. Columns 4 to 6 are 0 wide
            % except for the TMS Whole session: baseRowLook)
            wg.ColumnWidth = {'1x', 46, 46, 0, 0, 0};
            rb.Layout.Column = [1 6];
            obj.U.w.base2On = uicheckbox(wg, 'Text', '', 'Tooltip', ...
                'Add a second baseline segment (s from the first train), pooled with the first', ...
                'ValueChangedFcn', @(s, ~) obj.setOption('base2On', s.Value));
            obj.U.w.base2On.Layout.Row = 3; obj.U.w.base2On.Layout.Column = 4;
            obj.U.w.d0 = uieditfield(wg, 'numeric', 'ValueChangedFcn', @(~, ~) obj.onWindowEdit('base2', 'base2'));
            obj.U.w.d0.Layout.Row = 3; obj.U.w.d0.Layout.Column = 5;
            obj.U.w.d1 = uieditfield(wg, 'numeric', 'ValueChangedFcn', @(~, ~) obj.onWindowEdit('base2', 'base2'));
            obj.U.w.d1.Layout.Row = 3; obj.U.w.d1.Layout.Column = 6;
            %
            % SV, December 3, 2026: I added (Sam's Y axis boxes, like the Behavior view's Y max: empty = automatic, kept
            % per event for next time, the trace panels only, a redraw and no recalculation)
            yp = uipanel(g, 'Title', 'Y axis (z), empty = auto', 'BorderType', 'line');
            yg = uigridlayout(yp, [1 5], 'Padding', [4 2 4 2], 'ColumnSpacing', 4);
            yg.ColumnWidth = {'fit', 46, 'fit', 46, '1x'};
            tip = 'The y axis of every trace panel, kept for this event. Empty = automatic';
            uilabel(yg, 'Text', 'min');
            obj.U.yMin = uieditfield(yg, 'text', 'Value', '', 'HorizontalAlignment', 'right', 'Tooltip', tip, ...
                'ValueChangedFcn', @(s, ~) obj.setY('min', s.Value));
            uilabel(yg, 'Text', 'max');
            obj.U.yMax = uieditfield(yg, 'text', 'Value', '', 'HorizontalAlignment', 'right', 'Tooltip', tip, ...
                'ValueChangedFcn', @(s, ~) obj.setY('max', s.Value));
            uilabel(yg, 'Text', '');                    % (the hint is in the title: the panel is too narrow for it)
            %
            obj.U.winNote = uilabel(g, 'Text', 'Sam''s defaults (2026-08-13)', 'FontSize', 10, 'FontAngle', 'italic', ...
                'FontColor', muted);

            rp = uipanel(rightParent, 'BorderType', 'none', 'Visible', 'off');
            obj.U.right = rp;
            % SV, December 4, 2026: I changed
            % rg = uigridlayout(rp, [3 1], 'Padding', 0, 'RowSpacing', 6);
            % rg.RowHeight = {30, 18, '1x'};
            % to this (+ a fourth row for the numbers, 0 high until Show numbers, as in the Behavior view):
            rg = uigridlayout(rp, [4 1], 'Padding', 0, 'RowSpacing', 6);
            rg.RowHeight = {30, 18, '1x', 0};
            %
            ctl = uigridlayout(rg, [1 13], 'Padding', 0, 'ColumnSpacing', 6);
            ctl.ColumnWidth = {96, 46, 96, 42, 120, 56, 90, 120, 46, 180, 96, 150, '1x'};
            obj.U.calc = uibutton(ctl, 'Text', 'Calculate', 'FontWeight', 'bold', ...
                'Tooltip', 'Read the recordings this plot needs (once; kept in a cache) and calculate this plot only', ...
                'ButtonPushedFcn', @(~, ~) obj.calculate());
            uilabel(ctl, 'Text', 'Tones', 'FontWeight', 'bold', 'HorizontalAlignment', 'right');
            obj.U.tones = uidropdown(ctl, 'Items', obj.TonesText, 'ItemsData', obj.TonesValue, 'Value', 'all', ...
                'ValueChangedFcn', @(s, ~) obj.setOption('tones', s.Value));
            uilabel(ctl, 'Text', 'When', 'FontWeight', 'bold', 'HorizontalAlignment', 'right');
            obj.U.when = uidropdown(ctl, 'Items', obj.WhenText, 'ItemsData', obj.WhenValue, ...
                'ValueChangedFcn', @(s, ~) obj.setOption('when', s.Value));
            uilabel(ctl, 'Text', 'Channel', 'FontWeight', 'bold', 'HorizontalAlignment', 'right');
            obj.U.chan = uidropdown(ctl, 'Items', {'465', '560'}, 'ItemsData', {1, 2}, 'Value', 1, ...
                'ValueChangedFcn', @(s, ~) obj.setOption('chan', s.Value));
            % SV, December 3, 2026: I changed
            % obj.U.showMice = uicheckbox(ctl, 'Text', 'Show each mouse', 'Value', false, ...
            %     'ValueChangedFcn', @(s, ~) obj.setOption('showMice', s.Value));
            % to this (ticked at the start, Sam's default; the box follows ShowMice):
            obj.U.showMice = uicheckbox(ctl, 'Text', 'Show each mouse', 'Value', obj.ShowMice, ...
                'ValueChangedFcn', @(s, ~) obj.setOption('showMice', s.Value));
            %
            uilabel(ctl, 'Text', 'Mouse', 'FontWeight', 'bold', 'HorizontalAlignment', 'right');
            obj.U.sessMouse = uidropdown(ctl, 'Items', {'(none)'}, 'ValueChangedFcn', @(~, ~) obj.markStale(''));
            uibutton(ctl, 'Text', 'Check again', 'Tooltip', 'Look for TDT recordings in the folder again', ...
                'ButtonPushedFcn', @(~, ~) obj.checkAgain());
            uibutton(ctl, 'Text', ['How it''s calculated ' char(8599)], 'Tooltip', ...
                'How the photometry plots are calculated, for the event picked', 'ButtonPushedFcn', @(~, ~) obj.showInfo());
            % SV, December 3, 2026: I added (Sam: "i like the plots that open when you click on the main screen plots,
            % but its a bit annoying. can we just have a button that opens those"; a click on a panel no longer opens
            % them). The bar gets one more column for it:
            ctl.ColumnWidth = {96, 46, 96, 42, 120, 56, 90, 120, 46, 180, 96, 150, 80, '1x'};
            obj.U.trialsBtn = uibutton(ctl, 'Text', ['Trials ' char(8599)], 'Tooltip', ...
                'Each mouse''s trials as heatmaps, for a day and row of the plot shown', ...
                'ButtonPushedFcn', @(~, ~) obj.openTrials());
            %
            % SV, December 4, 2026: I added (Sam: "for photometry could you also have a show numbers button like for
            % behavior?": the same button, the numbers drop down under the plots; the Mouse menu is a little
            % narrower to make room)
            ctl.ColumnWidth = {96, 46, 96, 42, 120, 56, 90, 120, 46, 140, 88, 138, 76, 116, '1x'};   % (fits a 1600 px window)
            obj.U.numbersBtn = uibutton(ctl, 'state', 'Text', ['Show numbers ' char(9662)], 'Value', false, ...
                'Tooltip', 'The numbers behind the plots, in a table under them (Copy puts the table on the clipboard)', ...
                'ValueChangedFcn', @(s, ~) obj.toggleNumbers(s.Value));
            %
            obj.U.note = uilabel(ctl, 'Text', '', 'FontAngle', 'italic', 'FontColor', muted);
            % SV, December 7, 2026: I added (1.4.0: the Measure and Bins menus, in the cells of Tones and When, which do
            % nothing for the TMS events; syncControls shows one pair or the other. Sam's pick T2, Measure for every
            % bar, and "be able to change the bins ... 1min, 2min, 5min")
            obj.U.measureLbl = uilabel(ctl, 'Text', 'Measure', 'FontWeight', 'bold', 'HorizontalAlignment', 'right', ...
                'Visible', 'off');
            obj.U.measure = uidropdown(ctl, 'Items', obj.MeasureText, 'ItemsData', obj.MeasureValue, 'Value', 'auc', ...
                'Visible', 'off', 'Tooltip', ['What each bar and dot shows for the AUC and AUC 2 windows: the area, ' ...
                'or the highest or lowest point of the mouse''s mean trace, or the area below 0'], ...
                'ValueChangedFcn', @(s, ~) obj.setOption('measure', s.Value));
            obj.U.binsLbl = uilabel(ctl, 'Text', 'Bins', 'FontWeight', 'bold', 'HorizontalAlignment', 'right', ...
                'Visible', 'off');
            obj.U.bins = uidropdown(ctl, 'Items', obj.BinText, 'ItemsData', obj.BinValue, 'Value', 2, 'Visible', 'off', ...
                'Tooltip', 'Minutes of trains in each panel, from the first train', ...
                'ValueChangedFcn', @(s, ~) obj.setOption('bins', s.Value));
            cells = {obj.U.measureLbl, 2; obj.U.measure, 3; obj.U.binsLbl, 4; obj.U.bins, 5};
            for k = 1:size(cells, 1), cells{k, 1}.Layout.Row = 1; cells{k, 1}.Layout.Column = cells{k, 2}; end
            % SV, December 16, 2026: I added (Tone onset's Shock menu, Sam's pick A, in the cells of When, which does
            % nothing for a tone event; syncControls shows one or the other)
            obj.U.shockLbl = uilabel(ctl, 'Text', 'Shock', 'FontWeight', 'bold', 'HorizontalAlignment', 'right', ...
                'Visible', 'off');
            obj.U.shock = uidropdown(ctl, 'Items', obj.ShockText, 'ItemsData', obj.ShockValue, 'Value', 'all', ...
                'Visible', 'off', 'Tooltip', ['Only the tones the mouse was shocked on, or only the tones it avoided ' ...
                '(the Shocks avoided call, with your shock review). Train and Retr days only'], ...
                'ValueChangedFcn', @(s, ~) obj.setOption('shock', s.Value));
            obj.U.shockLbl.Layout.Row = 1; obj.U.shockLbl.Layout.Column = 4;
            obj.U.shock.Layout.Row = 1; obj.U.shock.Layout.Column = 5;
            %
            ctl.RowHeight = {'1x'};
            %
            obj.U.found = uilabel(rg, 'Text', '', 'FontColor', muted);
            obj.U.plotArea = uipanel(rg, 'BorderType', 'none');
            % SV, December 4, 2026: I added (the numbers panel, the Behavior view's look: which table, Copy, its
            % title, the table)
            obj.U.tablePanel = uipanel(rg);
            obj.U.tablePanel.Layout.Row = 4;
            tg = uigridlayout(obj.U.tablePanel, [3 3], 'Padding', [6 4 6 4], 'RowSpacing', 4, 'ColumnSpacing', 6);
            tg.RowHeight = {24, 18, '1x'};
            tg.ColumnWidth = {300, 64, '1x'};
            obj.U.tableWhich = uidropdown(tg, 'Items', {' '}, 'ValueChangedFcn', @(~, ~) obj.fillNumbers());
            uibutton(tg, 'Text', 'Copy', 'ButtonPushedFcn', @(~, ~) obj.copyNumbers());
            obj.U.tableTitle = uilabel(tg, 'Text', '', 'FontWeight', 'bold');
            obj.U.tableTitle.Layout.Row = 2; obj.U.tableTitle.Layout.Column = [1 3];
            obj.U.table = uitable(tg, 'RowName', {}, 'FontSize', 11);
            obj.U.table.Layout.Row = 3; obj.U.table.Layout.Column = [1 3];
            %
            % SV, December 3, 2026: I added (the muted speakers on Hab panels are sized in pixels, so they are placed
            % again when the plots change size, as the Behavior view's day names are)
            obj.U.plotArea.AutoResizeChildren = 'off';
            % SV, December 4, 2026: I changed
            % obj.U.plotArea.SizeChangedFcn = @(~, ~) obj.placeSilent();
            % to this (the day panels' widths follow the window too: scrolling only when they don't fit):
            obj.U.plotArea.SizeChangedFcn = @(~, ~) obj.onPlotResize();
            %
            %
            obj.syncControls();
        end

        function [a, b] = pairRow(obj, wg, label, fa, fb)
            uilabel(wg, 'Text', label);
            a = uieditfield(wg, 'numeric', 'ValueChangedFcn', @(~, ~) obj.onWindowEdit(fa, fb));
            b = uieditfield(wg, 'numeric', 'ValueChangedFcn', @(~, ~) obj.onWindowEdit(fa, fb));
        end

        function onWindowEdit(obj, fa, fb)
            u = obj.U.w;
            switch fa
                case 'pre', obj.setOption('pre', max(0, -u.pre.Value)); obj.setOption('post', u.post.Value);
                case 'base', obj.setOption('base', sort([u.b0.Value u.b1.Value]));
                case 'auc', obj.setOption('auc', sort([u.a0.Value u.a1.Value]));
                case 'auc2', obj.setOption('auc2', sort([u.c0.Value u.c1.Value]));   % SV, December 5, 2026: I added
                case 'base2', obj.setOption('base2', sort([u.d0.Value u.d1.Value])); % SV, December 7, 2026: I added
            end
            if ~strcmp(fa, fb), return; end
        end

        function resetWindows(obj)
            obj.Win = containers.Map();
            L = fphot.event_list('all');                 % SV, December 5, 2026: I changed (was event_list(), + TMS)
            for k = 1:numel(L)
                obj.Win(L(k).id) = defaultsFor(L(k));
            end
        end

        function resetEventWindows(obj)
            L = fphot.event_list('all');                 % SV, December 5, 2026: I changed (was event_list(), + TMS)
            obj.Win(obj.EventId) = defaultsFor(L(strcmp({L.id}, obj.EventId)));
            obj.syncControls();
            obj.markStale('');
        end

        function onTree(obj, nodes)
            if isempty(nodes) || isempty(nodes(1).NodeData), return; end
            obj.EventId = nodes(1).NodeData;
            obj.syncControls();
            obj.markStale('');
        end

        function syncControls(obj)
            L = fphot.event_list('all');                 % SV, December 5, 2026: I changed (was event_list(), + TMS)
            it = L(strcmp({L.id}, obj.EventId));
            w = obj.Win(obj.EventId);
            % SV, December 5, 2026: I changed
            % isSess = strcmp(it.id, 'session');
            % to this (+ the TMS Whole session, which has no windows either):
            isSess = any(strcmp(it.id, {'session', 'tms_session'}));
            isTms = strcmp(it.tab, 'tms');
            %
            u = obj.U.w;
            u.pre.Value = 0 - w.pre; u.post.Value = w.post;              % (0 - 0 = 0, not -0)
            u.b0.Value = w.base(1); u.b1.Value = w.base(2);
            u.a0.Value = w.auc(1); u.a1.Value = w.auc(2);
            u.minBout.Value = w.minBout;
            onoff = {'off', 'on'};
            for f = {'pre', 'post', 'b0', 'b1', 'a0', 'a1'}, u.(f{1}).Enable = onoff{1 + ~isSess}; end
            % SV, December 3, 2026: I changed
            % u.minBout.Enable = onoff{1 + any(strcmp(it.id, {'platform', 'reward_zone'}))};
            % to this (+ the entries and exits split by tones):
            u.minBout.Enable = onoff{1 + (any(strcmp(it.id, {'platform', 'reward_zone'})) || splitByTones(it.id))};
            %
            % SV, December 3, 2026: I added (Sam's Y axis boxes show this event's; not for Whole session)
            obj.syncY();
            obj.U.yMin.Enable = onoff{1 + ~isSess};
            obj.U.yMax.Enable = onoff{1 + ~isSess};
            %
            obj.U.tones.Value = obj.Tones;
            obj.U.tones.Enable = onoff{1 + ~isSess};
            obj.U.when.Value = w.when;
            obj.U.when.Enable = onoff{1 + (it.when && ~isSess)};
            obj.U.chan.Value = obj.Chan;
            % SV, December 5, 2026: I changed
            % obj.U.showMice.Enable = onoff{1 + ~isSess};
            % obj.U.sessMouse.Enable = onoff{1 + isSess};
            % if isSess, obj.fillSessionMenus(); end
            % if strcmp(w.source, 'Claude')
            %     obj.U.winNote.Text = 'Windows picked 2026-12-02, to confirm';
            % else
            %     obj.U.winNote.Text = 'Sam''s defaults (2026-08-13)';
            % end
            % to this (the TMS events: no tones, no When, no PMA Mouse menu; Show each mouse for the TMS Whole session
            % too; AUC 2 for TMS train; the note names his TMS script; the TMS day panel and found line follow):
            obj.U.showMice.Enable = onoff{1 + (~isSess || strcmp(it.id, 'tms_session'))};
            obj.U.sessMouse.Enable = onoff{1 + strcmp(it.id, 'session')};
            if isTms
                obj.U.tones.Enable = 'off';
                obj.U.when.Enable = 'off';
                u.minBout.Enable = 'off';
            end
            % SV, December 7, 2026: I added (the TMS Whole session: its Baseline row is on, with the tick and the
            % second segment's boxes, Sam's pick C)
            isTW = strcmp(it.id, 'tms_session');
            if isTW
                u.b0.Enable = 'on'; u.b1.Enable = 'on';
                on2 = isfield(w, 'base2On') && w.base2On;
                u.base2On.Value = on2;
                if isfield(w, 'base2'), u.d0.Value = w.base2(1); u.d1.Value = w.base2(2); end
                u.d0.Enable = onoff{1 + on2}; u.d1.Enable = onoff{1 + on2};
            end
            obj.baseRowLook(isTW);
            %
            % SV, December 7, 2026: I added (First 10 trains is one trace like Whole session: no Trace row and no Y
            % axis boxes, as Whole session; its Baseline, AUC, and AUC 2 rows are its own)
            if strcmp(it.id, 'tms_first')
                u.pre.Enable = 'off'; u.post.Enable = 'off';
                obj.U.yMin.Enable = 'off'; obj.U.yMax.Enable = 'off';
            end
            %
            % SV, December 7, 2026: I added (1.4.0: Measure in place of Tones for TMS train, Binned, and First 10 trains;
            % Bins in place of When for Binned; the first column widens for the word Measure)
            hasM = any(strcmp(it.id, {'tms_train', 'tms_binned', 'tms_first'}));
            hasB = strcmp(it.id, 'tms_binned');
            ctlGrid = obj.U.tones.Parent;
            tLbl = findobj(ctlGrid, 'Type', 'uilabel', 'Text', 'Tones');
            wLbl = findobj(ctlGrid, 'Type', 'uilabel', 'Text', 'When');
            set([obj.U.tones; tLbl(:)], 'Visible', onoff{1 + ~hasM});
            set([obj.U.measure, obj.U.measureLbl], 'Visible', onoff{1 + hasM});
            set([obj.U.when; wLbl(:)], 'Visible', onoff{1 + ~hasB});
            set([obj.U.bins, obj.U.binsLbl], 'Visible', onoff{1 + hasB});
            % SV, December 16, 2026: I added (Tone onset: the Shock menu in place of When)
            hasS = strcmp(it.id, 'tone_platform');
            if hasS, set([obj.U.when; wLbl(:)], 'Visible', 'off'); end
            set([obj.U.shock, obj.U.shockLbl], 'Visible', onoff{1 + hasS});
            if isfield(w, 'shock'), obj.U.shock.Value = w.shock; end
            %
            if hasM, ctlGrid.ColumnWidth{2} = 60; else, ctlGrid.ColumnWidth{2} = 46; end
            obj.U.measure.Value = obj.Measure;
            obj.U.bins.Value = obj.BinMin;
            %
            hasA2 = ~isempty(it.auc2) && isfield(w, 'auc2') && ~isempty(w.auc2);
            if hasA2, u.c0.Value = w.auc2(1); u.c1.Value = w.auc2(2); end
            u.c0.Enable = onoff{1 + hasA2}; u.c1.Enable = onoff{1 + hasA2};
            if strcmp(it.id, 'session'), obj.fillSessionMenus(); end
            if isTms
                % SV, December 7, 2026: I changed
                % obj.U.winNote.Text = 'Sam''s TMS windows (v8, 2026-09)';
                % to this (his new TMS train defaults; Whole session's baseline starts at v8's 5 s):
                obj.U.winNote.Text = 'Sam''s TMS windows (2026-12-07)';
                %
            elseif strcmp(w.source, 'Claude')
                obj.U.winNote.Text = 'Windows picked 2026-12-02, to confirm';
            else
                obj.U.winNote.Text = 'Sam''s defaults (2026-08-13)';
            end
            obj.syncTmsLook();
            obj.showFound();
            %
        end

        % SV, December 5, 2026: I added the methods below (the TMS events)
        function fillTree(obj)
            % the menu: every event by section, the TMS section last
            delete(obj.U.tree.Children);
            L = fphot.event_list('all');
            secs = unique({L.section}, 'stable');
            for s = 1:numel(secs)
                sn = uitreenode(obj.U.tree, 'Text', secs{s});
                for k = find(strcmp({L.section}, secs{s}))
                    uitreenode(sn, 'Text', L(k).name, 'NodeData', L(k).id);
                end
            end
            expand(obj.U.tree);
            node = findobj(obj.U.tree, 'NodeData', obj.EventId);
            if ~isempty(node), obj.U.tree.SelectedNodes = node(1); end
        end

        % SV, December 7, 2026: I added the two methods below (Sam's TMS Whole session baseline, pick C)
        function baseRowLook(obj, on)
            % the Windows panel's columns: the tick and the second from/to pair only for the TMS Whole session, the
            % boxes narrowed so the Baseline row fits the left panel's width
            u = obj.U.w; wg = obj.U.wGrid;
            set([u.base2On u.d0 u.d1], 'Visible', on);
            if ~on
                wg.ColumnWidth = {'1x', 46, 46, 0, 0, 0};
                wg.ColumnSpacing = 4;
                return;
            end
            inner = wg.Parent.InnerPosition(3) - wg.Padding(1) - wg.Padding(3);
            if inner < 100, inner = 200; end                 % (not laid out yet)
            labW = 52; tickW = 16; gap = 2;
            bw = max(28, floor((inner - labW - tickW - 5 * gap) / 4));
            wg.ColumnSpacing = gap;
            wg.ColumnWidth = {labW, bw, bw, tickW, bw, bw};
        end

        % SV, December 7, 2026: I changed
        % function b = tmsBaseSpec(obj)
        % to this (+ First 10 trains, which has its own Baseline row; Whole session's when no id is given):
        function b = tmsBaseSpec(obj, id)
        %
            % the TMS Whole session's baseline as fphot.tms_whole takes it: v8's number when it is one window ending
            % at the first train (so v8's words stay), else the window(s) in s from the first train
            % SV, December 7, 2026: I changed
            % w = obj.Win('tms_session');
            % to this:
            if nargin < 2, id = 'tms_session'; end
            w = obj.Win(id);
            %
            b1 = sort(w.base);
            if isfield(w, 'base2On') && w.base2On
                b = struct('win', [b1; sort(w.base2)]);
            elseif b1(2) == 0 && b1(1) < 0
                b = -b1(1);
            else
                b = struct('win', b1);
            end
        end
        %

        function syncTmsLook(obj)
            % a TMS event shows the TMS day panel and the AUC 2 row; the PMA events show Min bout there instead
            isT = obj.isTmsEvent();
            nM = 0;
            D = obj.tmsDayInfo();
            if isT && ~isempty(D), nM = numel(D.mice); end
            obj.U.leftGrid.RowHeight{2} = isT * min(220, 64 + 20 * ceil(max(nM, 1) / 2));
            obj.U.wGrid.RowHeight{5} = 20 * isT;         % AUC 2
            obj.U.wGrid.RowHeight{6} = 20 * ~isT;        % Min bout
            % SV, December 7, 2026: I added (Sam: the Days panel "doesn't make any sense" for TMS: folded away)
            if isfield(obj.Host, 'hideDays'), obj.Host.hideDays(isT); end
            %
        end

        function fillTmsMice(obj)
            % one box per mouse of the TMS day shown, ticked = TMS (Sam assigns TMS and sham on the day)
            g = obj.U.tmsMice;
            delete(g.Children);
            D = obj.tmsDayInfo();
            if isempty(D), obj.syncTmsLook(); return; end
            picks = obj.tmsMice();
            n = numel(D.mice);
            g.RowHeight = repmat({20}, 1, ceil(n / 2));
            for i = 1:n
                cb = uicheckbox(g, 'Text', D.mice{i}, 'Value', any(strcmp(picks, D.mice{i})), ...
                    'Tooltip', 'Ticked = this mouse got TMS today; unticked = Sham', ...
                    'ValueChangedFcn', @(~, ~) obj.onTmsMouse());
                cb.Layout.Row = ceil(i / 2); cb.Layout.Column = 2 - mod(i, 2);
            end
            obj.syncTmsLook();
        end

        function onTmsMouse(obj)
            cbs = findobj(obj.U.tmsMice, 'Type', 'uicheckbox');
            obj.setTmsMice({cbs([cbs.Value]).Text});
        end

        function D = tmsDayInfo(obj)
            D = [];
            if isempty(obj.TmsDays), return; end
            k = find(strcmp({obj.TmsDays.name}, obj.TmsDay), 1);
            if ~isempty(k), D = obj.TmsDays(k); end
        end

        function n = experimentName(obj)
            [~, n] = fileparts(char(obj.Host.root()));
        end

        function loadPicks(obj)
            % SettingsDir\tms_groups.json, read once (again if the settings folder changed, as the checks do)
            f = obj.picksFile();
            if isstruct(obj.TmsPicks) && isequal(f, obj.TmsPickFrom), return; end
            obj.TmsPickFrom = f;
            obj.TmsPicks = struct('experiment', {}, 'day', {}, 'tms', {});
            if isempty(f) || ~isfile(f), return; end
            try
                s = jsondecode(fileread(f));
                for k = 1:numel(s)
                    t = s(k).tms;
                    if isempty(t), t = {}; end
                    obj.TmsPicks(end + 1) = struct('experiment', s(k).experiment, 'day', s(k).day, 'tms', {cellstr(t)'});
                end
            catch e
                obj.Host.say(sprintf('Plot: could not read %s (%s); no TMS mice picked', f, e.message));
            end
        end

        function savePicks(obj)
            f = obj.picksFile();
            if isempty(f), return; end
            try
                d = fileparts(f);
                if ~isfolder(d), mkdir(d); end
                s = obj.TmsPicks;
                for k = 1:numel(s), if isempty(s(k).tms), s(k).tms = {}; end, end
                fid = fopen(f, 'w');
                fprintf(fid, '%s', jsonencode(s));
                fclose(fid);
            catch e
                obj.Host.say(sprintf('Plot: TMS mice not saved (%s)', e.message));
            end
        end

        function f = picksFile(obj)
            f = '';
            if isfield(obj.Host, 'settingsDir'), f = fullfile(obj.Host.settingsDir(), 'tms_groups.json'); end
        end
        %

        function checkAgain(obj)
            obj.Blocks = []; obj.M = []; obj.PMem = [];
            obj.listBlocks();
            obj.fillSessionMenus();
            % SV, December 5, 2026: I added (the TMS days again too: a recording dropped in since is found; one changed
            % since is read again, the cache is keyed on each recording's files)
            obj.TmsDays = []; obj.TMem = [];
            obj.listTms();
            %
            if isfield(obj.Host, 'groupsChanged'), obj.Host.groupsChanged(); end   % SV, December 7, 2026: I added (new Tms / Sham folders)
        end

        function fillSessionMenus(obj)
            % the Whole session menu: every ticked day x ticked mouse with a recording ("TrainD2  Fib.PMA_03")
            items = {'(none)'};
            data = {''};
            E = obj.Host.listing();
            if ~isempty(obj.M) && ~isempty(E) && isfield(E, 'list')
                days = obj.Host.days(); mice = obj.Host.mice();
                for d = find(ismember(E.days, days))
                    L = E.list{d};
                    for i = find([L.live])
                        if ismember(L(i).mouse, mice) && isKey(obj.M.bySession, L(i).folder)
                            items{end + 1} = sprintf('%s  %s', E.days{d}, L(i).mouse); %#ok<AGROW>
                            data{end + 1} = sprintf('%s|%s', E.days{d}, L(i).mouse); %#ok<AGROW>
                        end
                    end
                end
            end
            if numel(items) > 1, items(1) = []; data(1) = []; end
            old = obj.U.sessMouse.Value;
            obj.U.sessMouse.Items = items;
            obj.U.sessMouse.ItemsData = data;
            if any(strcmp(data, old)), obj.U.sessMouse.Value = old; end
        end

        % ------------------------------------------------------------------ data
        function runs = runsFor(obj, day)
            % the day's sessions: from the Behavior view when it read them, else read here once
            E = obj.Host.listing();
            d = find(strcmp(E.days, day), 1);
            runs = [];
            if isempty(d), return; end
            % SV, December 7, 2026: I changed
            % if isfield(E, 'loaded') && E.loaded(d) && ~isempty(E.runs{d}), runs = E.runs{d}; return; end
            % if isKey(obj.Runs, day), runs = obj.Runs(day); return; end
            % to this (every mouse's group from the TMS day or the conflict days, Sam's pick B, withGroups):
            if isfield(E, 'loaded') && E.loaded(d) && ~isempty(E.runs{d}), runs = obj.withGroups(E.runs{d}, day); return; end
            if isKey(obj.Runs, day), runs = obj.withGroups(obj.Runs(day), day); return; end
            %
            obj.Host.status(sprintf('Photometry: reading the %s sessions ...', day)); drawnow;
            % SV, December 5, 2026: I changed
            % Ed = fplot.load_experiment(obj.Host.root(), [], {day});
            % to this (the Behavior view's Tracking switch, 1.2.0; 'quicktrack' when the host has none):
            trk = 'quicktrack';
            if isfield(obj.Host, 'tracking'), trk = obj.Host.tracking(); end
            Ed = fplot.load_experiment(obj.Host.root(), [], {day}, trk);
            %
            j = find(strcmpi(Ed.days, day), 1);
            if ~isempty(j), runs = Ed.runs{j}; end
            obj.Runs(day) = runs;
            runs = obj.withGroups(runs, day);            % SV, December 7, 2026: I added (Sam's pick B)
        end

        function P = sessionFor(obj, S, light)
            % light = true: only what fphot.trials needs (frame2fp, corrected, corrected2), kept in memory after the
            % first time (about 0.8 MB a session), so Calculate again doesn't load the cache files (0.66 s for 45)
            if nargin < 3, light = false; end
            blk = obj.M.blocks(obj.M.bySession(S.folder)).folder;
            key = [blk '|' S.folder];
            if light && ~isempty(obj.PMem) && isKey(obj.PMem, key), P = obj.PMem(key); return; end
            P = fphot.session(S, blk, struct('cacheDir', obj.CacheDir, 'reader', obj.Reader));
            if isempty(obj.PMem), obj.PMem = containers.Map(); end
            % SV, December 4, 2026: I changed
            % obj.PMem(key) = struct('frame2fp', P.frame2fp, 'corrected', P.corrected, 'corrected2', P.corrected2);
            % to this (+ firstSample, so fphot.trials skips the recording's first 3 s):
            obj.PMem(key) = struct('frame2fp', P.frame2fp, 'corrected', P.corrected, 'corrected2', P.corrected2, ...
                'firstSample', P.firstSample);
            %
            if light, P = obj.PMem(key); end
        end

        function calcEvents(obj)
            L = fphot.event_list();
            it = L(strcmp({L.id}, obj.EventId));
            w = obj.Win(obj.EventId);
            E = obj.Host.listing();
            days = obj.Host.days();
            days = E.days(ismember(E.days, days));
            note = '';
            if it.conflictOnly && any(startsWith(lower(days), 'hab'))
                days = days(~startsWith(lower(days), 'hab'));
                note = 'Habituation days are left out (no shocks to avoid).';
            end
            % SV, December 16, 2026: I added (Tone onset with Shocked or Avoided picked: Hab days have no shocks)
            shockPick = isfield(w, 'shock') && strcmp(it.id, 'tone_platform') && ~strcmp(w.shock, 'all');
            if shockPick && any(startsWith(lower(days), 'hab'))
                days = days(~startsWith(lower(days), 'hab'));
                note = 'Habituation days are left out (no shocks to avoid).';
            end
            %
            if isempty(days)
                obj.Res = []; obj.Sess = [];
                if isempty(note)
                    obj.clearPlots('Tick at least one day (with photometry).');
                else
                    obj.clearPlots(sprintf('%s needs a Train or Retr day. %s', it.name, note));
                end
                return;
            end
            mice = obj.Host.mice();
            tonesNum = toneNumbers(obj.Tones);
            prm = struct('pre', w.pre, 'post', w.post, 'tones', tonesNum, 'when', w.when, 'minBout', w.minBout);
            if shockPick, prm.shock = w.shock; end          % SV, December 16, 2026: I added (Tone onset's Shock menu)
            % SV, December 4, 2026: I changed
            % nS = numel(it.rows);
            % to this (Sam, 2026-12-04, "pool tone1-3 and iti1-3 in one plot ... show platform and reward ROIs at the
            % same time ... this also applies to the photometry data tab": with only Hab days ticked and Silent tones
            % ticked, an entry or exit event pools each silent tone with the ITI after it, and its two rows become the
            % platform and the reward area, each pooled; a banner says so)
            habOnly = splitByTones(it.id) && all(startsWith(lower(days), 'hab')) && obj.hostSilent();
            rows = it.rows;
            icons = arrayfun(@(k) {it.id, k}, 1:numel(rows), 'UniformOutput', false);
            word = '';
            if habOnly && any(strcmp(it.id, {'reward_given', 'pokes'}))     % (one row: every reward or poke)
                rows = {it.name};
                icons = {{it.id, 2}};
            elseif habOnly
                word = 'entry';
                if endsWith(it.id, '_exit'), word = 'exit'; end
                rows = {['Platform ' word], ['Reward ' word]};
                icons = {{['platform_' word], 2}, {['reward_' word], 2}};   % the speaker crossed out: silent
            end
            nS = numel(rows);
            %
            cellData = cell(nS, numel(days));
            keepDay = false(1, numel(days));
            % SV, December 16, 2026: I added (Sam, on the Shocked vs avoided plots: "we need to be more clear about
            % tone onset and shock. this is how i previously plotted the data", with his old slide's two dashed lines.
            % The shock's place in a tone-aligned trace comes from the session itself, cs_dur - us_dur to cs_dur, per
            % day, so a day with another tone length marks its own)
            shockAt = NaN(numel(days), 2);
            %
            nDone = 0;
            tShown = tic;
            nAll = 0;                                   % sessions to do, for "12 of 45" (a first read takes ~0.6 s each)
            for d = 1:numel(days)
                Lq = E.list{strcmp(E.days, days{d})};
                for i = 1:numel(Lq)
                    nAll = nAll + (Lq(i).live && ismember(Lq(i).mouse, mice) && isKey(obj.M.bySession, Lq(i).folder));
                end
            end
            for d = 1:numel(days)
                runs = obj.runsFor(days{d});
                for i = 1:numel(runs)
                    S = runs(i);
                    if ~ismember(S.mouse, mice) || ~isKey(obj.M.bySession, S.folder), continue; end
                    % SV, December 16, 2026: I added (where the shock sits in this day's tones, for the markers)
                    if isnan(shockAt(d, 1)) && isfield(S, 'csDur') && isfield(S, 'usDur') && ...
                            isfinite(S.csDur) && isfinite(S.usDur) && S.usDur > 0 && ~isempty(S.shocks)
                        shockAt(d, :) = [S.csDur - S.usDur, S.csDur];
                    end
                    %
                    nDone = nDone + 1;
                    % the status line at most 4 times a second: R2026a's window refresh cost ~0.1 s each, 4 s of a
                    % 5.8 s Calculate when it came after every one of 45 sessions (speed_phot_view, 2026-12-02)
                    if nDone == 1 || toc(tShown) > 0.25
                        obj.Host.status(sprintf('Photometry: %d of %d  %s  %s %s', nDone, max(nAll, nDone), char(183), ...
                            days{d}, S.mouse));
                        drawnow limitrate;
                        tShown = tic;
                    end
                    try
                        P = obj.sessionFor(S, true);
                        if obj.Chan == 2 && isempty(P.corrected2), error('fphot:chan', 'no 560 signal in this recording'); end
                        % SV, December 4, 2026: I changed
                        % ev = fphot.events(S, it.id, prm);
                        % to this (Hab only: the platform's and the reward area's, each silent tone + its ITI):
                        if habOnly && isempty(word)
                            ev = {pooledSide(S, it.id, prm)};
                        elseif habOnly
                            ev = {pooledSide(S, ['platform_' word], prm), pooledSide(S, ['reward_' word], prm)};
                        else
                            ev = fphot.events(S, it.id, prm);
                        end
                        %
                    catch e
                        obj.Notes{end + 1, 1} = sprintf('Photometry %s %s: %s (left out)', days{d}, S.mouse, e.message);
                        continue;
                    end
                    for s = 1:nS
                        if isempty(ev{s}), continue; end
                        % SV, December 4, 2026: I changed
                        % Z = fphot.trials(P, ev{s}, w.pre, w.post, w.base, S.fps, obj.Chan);
                        % to this (a note when trials in the recording's first 3 s, or before it, are left out):
                        [Z, zInfo] = fphot.trials(P, ev{s}, w.pre, w.post, w.base, S.fps, obj.Chan);
                        if isfield(zInfo, 'n_start') && zInfo.n_start > 0
                            % SV, December 4, 2026: I changed (rows: Hab only has its own, above)
                            % obj.Notes{end + 1, 1} = sprintf(['Photometry %s %s: %d %s trial(s) start before the ' ...
                            %     'recording or in its first 3 s (left out)'], days{d}, S.mouse, zInfo.n_start, it.rows{s});
                            % to this:
                            obj.Notes{end + 1, 1} = sprintf(['Photometry %s %s: %d %s trial(s) start before the ' ...
                                'recording or in its first 3 s (left out)'], days{d}, S.mouse, zInfo.n_start, rows{s});
                            %
                        end
                        %
                        if isempty(Z), continue; end
                        a = fphot.auc(Z, w.pre, w.post, w.auc);
                        c = struct('mouse', S.mouse, 'group', S.group, 'groupName', '', 'Z', Z, ...
                            'trace', mean(Z, 1, 'omitnan'), 'a', a);
                        if isempty(cellData{s, d}), cellData{s, d} = c; else, cellData{s, d}(end + 1) = c; end
                        keepDay(d) = true;
                    end
                end
            end
            obj.Notes = unique(obj.Notes, 'stable');      % (a second Calculate doesn't repeat the same note)
            obj.Host.status(obj.foundLine());
            if ~any(keepDay)
                obj.Res = []; obj.Sess = [];
                obj.clearPlots(['No trials for this event on the ticked days and mice (with photometry). ' note]);
                return;
            end
            groups = {};
            for k = 1:numel(cellData), if ~isempty(cellData{k}), groups = [groups, {cellData{k}.group}]; end, end %#ok<AGROW>
            groups = unique(groups, 'stable');
            [gNames, gCol, rank] = obj.Host.groupStyle(groups);
            [~, o] = sort(rank); groups = groups(o); gNames = gNames(o); gCol = gCol(o, :);
            for k = 1:numel(cellData)
                for i = 1:numel(cellData{k})
                    cellData{k}(i).groupName = gNames{strcmp(groups, cellData{k}(i).group)};
                end
            end
            r = struct();
            % SV, December 4, 2026: I changed
            % r.item = it; r.w = w; r.days = days(keepDay); r.sides = it.rows;
            % to this (+ each row's icon, and Hab only):
            r.item = it; r.w = w; r.days = days(keepDay); r.sides = rows;
            r.icons = icons; r.habOnly = habOnly;
            %
            r.cell = cellData(:, keepDay);
            % SV, December 16, 2026: I added (the shock markers, Sam 2026-12-16: one pair per day kept, [] on a day
            % with no shock. Only a tone event is aligned so that the shock has a fixed place in the trace)
            r.shockAt = shockAt(keepDay, :);
            if ~it.tones, r.shockAt = NaN(nnz(keepDay), 2); end
            %
            r.groups = groups; r.groupNames = gNames; r.colours = gCol;
            r.tonesText = obj.TonesText{strcmp(obj.TonesValue, obj.Tones)};
            r.whenText = '';
            if it.when, r.whenText = obj.WhenText{strcmp(obj.WhenValue, w.when)}; end
            chanName = '465';
            if obj.Chan == 2, chanName = '560'; end
            parts = {it.name, chanName};
            % SV, December 3, 2026: I changed
            % if it.tones || ~strcmp(w.when, 'whole_session'), parts{end + 1} = r.tonesText; end
            % to this (the entries and exits split by tones use the Tones menu too):
            if it.tones || ~strcmp(w.when, 'whole_session') || splitByTones(it.id), parts{end + 1} = r.tonesText; end
            %
            if ~isempty(r.whenText), parts{end + 1} = lower(r.whenText); end
            % SV, December 16, 2026: I added (Tone onset's Shock menu, named in the title and on the saved page)
            if shockPick, parts{end + 1} = [lower(obj.ShockText{strcmp(obj.ShockValue, w.shock)}) ' tones only']; end
            %
            r.title = strjoin(parts, '  ·  ');
            r.note = note;
            % SV, December 4, 2026: I added (Hab only: the banner, in the note's place, as the Behavior view's)
            if habOnly
                r.note = strtrim([char(9888) '  Only habituation days are plotted. No tone plays on them, so each ' ...
                    'silent tone and the ITI after it are pooled. ' note]);
            end
            %
            obj.Res = r;
            obj.Sess = [];
            % SV, December 7, 2026: I added (redraw draws a TMS result first, so a PMA event calculated after the TMS
            % Whole session stayed hidden behind it; found while adding Binned, 1.4.0)
            obj.TmsW = []; obj.TmsB = [];
            %
            obj.redraw();
        end

        function calcSession(obj)
            v = obj.U.sessMouse.Value;
            if isempty(v), obj.Res = []; obj.Sess = []; obj.clearPlots('Pick a mouse and day (Mouse menu).'); return; end
            p = strsplit(v, '|');
            runs = obj.runsFor(p{1});
            S = runs(strcmp({runs.mouse}, p{2}));
            if isempty(S), obj.clearPlots('That session is not in the folder any more.'); return; end
            S = S(1);
            obj.Host.status(sprintf('Photometry: %s %s ...', p{1}, p{2})); drawnow;
            P = obj.sessionFor(S);
            s = struct('day', p{1}, 'mouse', p{2}, 'S', S, 'P', P);
            fps = S.fps;
            k = 1:P.nSamples;
            tTDT = k / P.fs;                                  % the scripts' sample time (frame2fp / fs)
            frame = (tTDT - P.clock(2)) / P.clock(1);
            s.x = (frame - 1) / fps / 60;                     % minutes from the first video frame
            % SV, December 4, 2026: I changed
            % keep = s.x >= 0 & s.x <= (S.nFrames - 1) / fps / 60;
            % to this (Sam: not the recording's first 3 s, its start spike set the y range and the session's z):
            keep = s.x >= 0 & s.x <= (S.nFrames - 1) / fps / 60 & k >= P.firstSample;
            %
            sig = P.corrected;
            if obj.Chan == 2 && ~isempty(P.corrected2), sig = P.corrected2; end
            sig = double(sig);
            s.keep = keep;
            s.z = (sig - mean(sig(keep))) / std(sig(keep));
            s.binEdges = 0:2:ceil(max(s.x(keep)) / 2) * 2;
            s.binMean = NaN(1, numel(s.binEdges) - 1);
            for b = 1:numel(s.binMean)
                in = keep & s.x >= s.binEdges(b) & s.x < s.binEdges(b + 1);
                if any(in), s.binMean(b) = mean(s.z(in)); end
            end
            s.binEdges = s.binEdges(1:end - 1);
            q = P.qc;
            s.qcText = sprintf(['Tone marks %d of %d lined up (worst %.3f s).  415 fit r = %.2f.  Recorded %.0f s ' ...
                'after the session, not used for the fit.'], q.nPaired, q.nTones, q.maxMiss, q.fitR, max(0, q.after));
            if q.fitR < 0.7
                s.qcText = sprintf('%s  %s The 415 follows the 465 poorly here (r = %.2f).', s.qcText, char(9888), q.fitR);
            end
            % SV, December 4, 2026: I added (a recording started after the video leaves the session's start empty)
            if q.sessionStart < 0 && any(keep)
                s.qcText = sprintf('%s  The recording started %.0f s after the video, so the signal begins at %.1f min.', ...
                    s.qcText, -q.sessionStart, min(s.x(keep)));
            end
            %
            obj.Sess = s;
            obj.Res = [];
            obj.TmsW = []; obj.TmsB = [];                % SV, December 7, 2026: I added (as calcEvents, 1.4.0)
            obj.Host.status(obj.foundLine());
            obj.redraw();
        end

        % SV, December 5, 2026: I added the methods below (the TMS events' Calculate). The maths are Sam's
        % Photometry_Analysis_TMS_SVv8 (fphot.tms_block, tms_trials, tms_whole; fphot.auc = his trapz on the same
        % time axis); dev\check_tms_engine compares them with his own v8 run
        function T = tmsFor(obj, folder)
            % one TMS recording, cleaned; from memory after the first time, else the cache, else the recording
            if isempty(obj.TMem), obj.TMem = containers.Map(); end
            if isKey(obj.TMem, folder), T = obj.TMem(folder); return; end
            T = fphot.tms_block(folder, struct('cacheDir', obj.CacheDir, 'reader', obj.Reader));
            obj.TMem(folder) = T;
        end

        function [B, mice, picks] = tmsBlocksToDo(obj, D)
            % the TMS day's recordings of the mice to plot: a mouse listed in the Mice panel (it has PMA sessions)
            % counts only when ticked there; a mouse only on the TMS day always counts
            listed = {};
            E = obj.Host.listing();
            if ~isempty(E) && isfield(E, 'list')
                for d = 1:numel(E.list)
                    if ~isempty(E.list{d}), listed = [listed, {E.list{d}.mouse}]; end %#ok<AGROW>
                end
            end
            ticked = obj.Host.mice();
            mice = D.mice(~ismember(D.mice, listed) | ismember(D.mice, ticked));
            B = D.blocks(ismember({D.blocks.mouse}, mice));
            picks = obj.tmsMice();
        end

        function g = tmsGroup(~, mouse, picks)
            % 'tms' or 'sham' once any mouse is picked; '' (one group) before
            g = '';
            if isempty(picks), return; end
            g = 'sham';
            if any(strcmp(picks, mouse)), g = 'tms'; end
        end

        function calcTms(obj)
            D = obj.tmsDayInfo();
            if isempty(D)
                % SV, December 7, 2026: I changed
                % obj.Res = []; obj.TmsW = [];
                % to this (+ TMS Binned and First 10 trains, 1.4.0):
                obj.Res = []; obj.TmsW = []; obj.TmsB = [];
                %
                % SV, December 7, 2026: I changed
                % obj.clearPlots('No TMS day folder with recordings here (a folder whose name starts with TMS).');
                % to this (TMS anywhere in the name since 1.2.0):
                obj.clearPlots('No TMS day folder with recordings here (a folder with TMS in its name).');
                %
                return;
            end
            L = fphot.event_list('tms');
            it = L(strcmp({L.id}, 'tms_train'));
            w = obj.Win('tms_train');
            [B, ~, picks] = obj.tmsBlocksToDo(D);
            labels = D.labels;
            cellData = cell(1, numel(labels));
            keepDay = false(1, numel(labels));
            pulses = []; stores = {};
            tShown = tic;
            for k = 1:numel(B)
                b = B(k);
                if k == 1 || toc(tShown) > 0.25
                    obj.Host.status(sprintf('Photometry TMS: %d of %d  %s  %s %s', k, numel(B), char(183), b.label, b.mouse));
                    drawnow limitrate;
                    tShown = tic;
                end
                try
                    T = obj.tmsFor(b.folder);
                    sig = T.corrected;
                    if obj.Chan == 2
                        if isempty(T.corrected2), error('fphot:chan', 'no 560 signal in this recording'); end
                        sig = T.corrected2;
                    end
                    Z = fphot.tms_trials(sig, T.fs, T.trains, w.pre, w.post, w.base);
                    if isempty(Z), error('fphot:tms', 'no train has room for the trace window'); end
                    a = fphot.auc(Z, w.pre, w.post, w.auc);
                    a2 = fphot.auc(Z, w.pre, w.post, w.auc2);
                catch e
                    obj.Notes{end + 1, 1} = sprintf('TMS %s %s %s: %s (left out)', D.name, b.mouse, b.label, e.message);
                    continue;
                end
                if numel(T.trains) < 40 || numel(T.trains) > 80
                    obj.Notes{end + 1, 1} = sprintf('TMS %s %s %s: %d trains (an aiTBS session has 40-80)', D.name, ...
                        b.mouse, b.label, numel(T.trains));
                end
                c = struct('mouse', b.mouse, 'group', obj.tmsGroup(b.mouse, picks), 'groupName', '', 'Z', Z, ...
                    'trace', mean(Z, 1, 'omitnan'), 'a', a, 'a2', a2, 'nTrains', numel(T.trains));
                d = find(strcmp(labels, b.label), 1);
                if isempty(cellData{d}), cellData{d} = c; else, cellData{d}(end + 1) = c; end
                keepDay(d) = true;
                pulses = [pulses; T.pulseRel(:)]; %#ok<AGROW>
                stores{end + 1} = T.epoc; %#ok<AGROW>
            end
            obj.Notes = unique(obj.Notes, 'stable');
            obj.Host.status(obj.foundLine());
            if ~any(keepDay)
                % SV, December 7, 2026: I changed
                % obj.Res = []; obj.TmsW = [];
                % to this (+ TMS Binned and First 10 trains, 1.4.0):
                obj.Res = []; obj.TmsW = []; obj.TmsB = [];
                %
                obj.clearPlots('No TMS trains in the recordings of the mice ticked (Notes says why).');
                return;
            end
            r = obj.tmsGroups(cellData(keepDay));
            r.item = it; r.w = w; r.days = labels(keepDay); r.sides = it.rows; r.habOnly = false;
            r.tonesText = ''; r.whenText = '';
            chanName = '465';
            if obj.Chan == 2, chanName = '560'; end
            r.title = strjoin({'TMS train', chanName, D.name}, '  ·  ');
            r.note = sprintf('Pulses from %s.', strjoin(unique(stores), ', '));
            if isempty(picks), r.note = [r.note ' Tick the TMS mice on the left to split TMS and Sham.']; end
            r.isTms = true; r.tmsDay = D.name;
            r.pulses = unique(round(pulses * 1000) / 1000);
            obj.Res = r; obj.Sess = []; obj.TmsW = [];
            obj.TmsB = [];                               % SV, December 7, 2026: I added (1.4.0)
            obj.redraw();
        end

        function r = tmsGroups(obj, cellData)
            % the groups in a TMS result, control (Sham) first, with names and colours from the shell
            groups = {};
            for k = 1:numel(cellData), if ~isempty(cellData{k}), groups = [groups, {cellData{k}.group}]; end, end %#ok<AGROW>
            groups = unique(groups, 'stable');
            [gNames, gCol, rank] = obj.Host.groupStyle(groups);
            [~, o] = sort(rank); groups = groups(o); gNames = gNames(o); gCol = gCol(o, :);
            gNames(strcmp(groups, '')) = {'All mice'};
            for k = 1:numel(cellData)
                for i = 1:numel(cellData{k})
                    cellData{k}(i).groupName = gNames{strcmp(groups, cellData{k}(i).group)};
                end
            end
            r = struct('cell', {cellData}, 'groups', {groups}, 'groupNames', {gNames}, 'colours', gCol);
        end

        function calcTmsWhole(obj)
            % v8's whole-session page: each recording z-scored to the 5 s before its first train, the mean +- SEM
            % across mice on one time grid (0.05 s), and the AUC of that baseline and of each 2-min bin
            D = obj.tmsDayInfo();
            if isempty(D)
                % SV, December 7, 2026: I changed
                % obj.Res = []; obj.TmsW = [];
                % to this (+ TMS Binned and First 10 trains, 1.4.0):
                obj.Res = []; obj.TmsW = []; obj.TmsB = [];
                %
                % SV, December 7, 2026: I changed
                % obj.clearPlots('No TMS day folder with recordings here (a folder whose name starts with TMS).');
                % to this (TMS anywhere in the name since 1.2.0):
                obj.clearPlots('No TMS day folder with recordings here (a folder with TMS in its name).');
                %
                return;
            end
            % SV, December 7, 2026: I changed
            % blSec = 5; binMin = 0:2:10; smoothSec = 0.2; prePad = 30; post = 8; step = 0.05;   % v8's numbers
            % to this (the baseline is Sam's, from the Baseline row; 5 = v8's):
            % SV, December 7, 2026: I changed
            % blSec = obj.tmsBaseSpec(); binMin = 0:2:10; smoothSec = 0.2; prePad = 30; post = 8; step = 0.05;   % v8's numbers
            % to this (post went with the 12-min x axis):
            blSec = obj.tmsBaseSpec(); binMin = 0:2:10; smoothSec = 0.2; prePad = 30; step = 0.05;   % v8's numbers
            %
            %
            % SV, December 7, 2026: I added (First 10 trains, Sam: "Don't they all come right after each other so they
            % can all go on one plot and a longer baseline at the beginning?": the same trace, z-scored to its own
            % Baseline row, cut to 5 s before the baseline through the 10th train's windows)
            first10 = strcmp(obj.EventId, 'tms_first');
            nFirst = 10;
            if first10
                blSec = obj.tmsBaseSpec('tms_first');
                wF = obj.Win('tms_first');
            end
            %
            [B, ~, picks] = obj.tmsBlocksToDo(D);
            labels = D.labels;
            per = cell(1, numel(labels));
            pulses = [];                                 % SV, December 10, 2026: I added (First 10 trains' pulse lines)
            tShown = tic;
            for k = 1:numel(B)
                b = B(k);
                if k == 1 || toc(tShown) > 0.25
                    obj.Host.status(sprintf('Photometry TMS: %d of %d  %s  %s %s', k, numel(B), char(183), b.label, b.mouse));
                    drawnow limitrate;
                    tShown = tic;
                end
                try
                    T = obj.tmsFor(b.folder);
                    if obj.Chan == 2 && isempty(T.corrected2), error('fphot:chan', 'no 560 signal in this recording'); end
                    W = fphot.tms_whole(T, blSec, binMin, smoothSec, obj.Chan == 2);
                    if ~W.ok, error('fphot:tms', '%s', W.why); end
                catch e
                    obj.Notes{end + 1, 1} = sprintf('TMS %s %s %s whole session: %s (left out)', D.name, b.mouse, ...
                        b.label, e.message);
                    continue;
                end
                if W.nDropped > 0
                    obj.Notes{end + 1, 1} = sprintf(['TMS %s %s %s whole session: %d lone pulse(s) before the regular ' ...
                        'trains ignored'], D.name, b.mouse, b.label, W.nDropped);
                end
                e = struct('mouse', b.mouse, 'group', obj.tmsGroup(b.mouse, picks), 'groupName', '', 'W', W);
                pulses = [pulses; T.pulseRel(:)]; %#ok<AGROW>   % SV, December 10, 2026: I added
                d = find(strcmp(labels, b.label), 1);
                if isempty(per{d}), per{d} = e; else, per{d}(end + 1) = e; end
            end
            obj.Notes = unique(obj.Notes, 'stable');
            obj.Host.status(obj.foundLine());
            keep = ~cellfun(@isempty, per);
            if ~any(keep)
                % SV, December 7, 2026: I changed
                % obj.Res = []; obj.TmsW = [];
                % to this (+ TMS Binned and First 10 trains, 1.4.0):
                obj.Res = []; obj.TmsW = []; obj.TmsB = [];
                %
                obj.clearPlots('No whole sessions to plot (Notes says why).');
                return;
            end
            g = obj.tmsGroups(per(keep));
            per = g.cell;
            labels = labels(keep);
            % SV, December 7, 2026: I changed
            % S = struct('label', {}, 'mice', {}, 'groups', {}, 'tGrid', {}, 'traces', {}, 'onsets', {}, 'auc', {});
            % to this (+ vals, First 10 trains' numbers for each train, by window and measure; [] for Whole session):
            S = struct('label', {}, 'mice', {}, 'groups', {}, 'tGrid', {}, 'traces', {}, 'onsets', {}, 'auc', {}, ...
                'vals', {});
            %
            for d = 1:numel(per)
                P = per{d};
                % SV, December 7, 2026: I changed
                % lastOn = median(arrayfun(@(p) p.W.onsets(end), P));
                % to this (nothing: the plotted span no longer depends on the last train, see below)
                %
                % SV, December 7, 2026: I changed
                % tEnd = max(binMin(end) * 60, lastOn + post);
                % tEnd = min([tEnd, arrayfun(@(p) p.W.t(end), P)]);
                % tGrid = -(blSec + prePad):step:tEnd;
                % to this (the plot reaches every baseline window, before or after the trains; the whole session
                % shows the whole trace the mice share; v8's 5 s gives the same -35 s start as before):
                tFirst = max(arrayfun(@(p) p.W.t(1), P));
                tLast = min(arrayfun(@(p) p.W.t(end), P));
                % SV, December 7, 2026: I changed
                % if P(1).W.blWhole
                %     t0 = tFirst; tEnd = tLast;
                % else
                %     bw = P(1).W.blWin;
                %     tEnd = min(max([binMin(end) * 60, lastOn + post, max(bw(:, 2)) + post]), tLast);
                %     t0 = max(min(bw(:, 1)) - prePad, tFirst);
                % end
                % to this (Sam: "for whole session, I want the x-axis to extend to 12 minutes, even if there's no
                % data": the trace runs to the end of the stretch every mouse has, up to WholeXMaxMin; drawTmsWhole
                % sets the axis to WholeXMaxMin):
                tEnd = min(tLast, obj.WholeXMaxMin * 60);
                if P(1).W.blWhole
                    t0 = tFirst;
                else
                    bw = P(1).W.blWin;
                    t0 = max(min(bw(:, 1)) - prePad, tFirst);
                end
                %
                % SV, December 7, 2026: I added (First 10 trains: from 5 s before its baseline, or before the first
                % train if the baseline comes later, to the end of the 10th train's later window)
                if first10
                    t0 = -5;
                    if ~P(1).W.blWhole, t0 = min(min(P(1).W.blWin(:, 1)), 0) - 5; end
                    t0 = max(t0, tFirst);
                    lastOn = max(arrayfun(@(p) p.W.onsets(min(nFirst, numel(p.W.onsets))), P));
                    tEnd = min(tLast, lastOn + max([wF.auc(2), wF.auc2(2)]) + 1);
                end
                %
                tGrid = t0:step:tEnd;
                %
                X = NaN(numel(P), numel(tGrid));
                for i = 1:numel(P), X(i, :) = interp1(P(i).W.t, P(i).W.z, tGrid, 'linear'); end
                on = NaN(numel(P), max(arrayfun(@(p) numel(p.W.onsets), P)));
                for i = 1:numel(P), on(i, 1:numel(P(i).W.onsets)) = P(i).W.onsets; end
                % SV, December 7, 2026: I changed
                % S(d) = struct('label', labels{d}, 'mice', {{P.mouse}}, 'groups', {{P.group}}, 'tGrid', tGrid, ...
                %     'traces', X, 'onsets', median(on, 1, 'omitnan'), 'auc', cell2mat(arrayfun(@(p) p.W.auc, P(:), ...
                %     'UniformOutput', false)));
                % to this (+ vals; First 10 trains: its first ten onsets, and auc = each train's AUC):
                aucs = cell2mat(arrayfun(@(p) p.W.auc, P(:), 'UniformOutput', false));
                onM = median(on, 1, 'omitnan');
                vals = [];
                if first10
                    vals = firstTrainValues(P, nFirst, {wF.auc, wF.auc2});
                    aucs = vals(1).auc;
                    onM = onM(1:min(nFirst, numel(onM)));
                end
                S(d) = struct('label', labels{d}, 'mice', {{P.mouse}}, 'groups', {{P.group}}, 'tGrid', tGrid, ...
                    'traces', X, 'onsets', onM, 'auc', aucs, 'vals', vals);
                %
            end
            chanName = '465';
            if obj.Chan == 2, chanName = '560'; end
            % SV, December 7, 2026: I changed
            % W = struct('day', D.name, 'S', S, 'binLabels', {per{1}(1).W.binLabels}, 'groups', {g.groups}, ...
            %     'groupNames', {g.groupNames}, 'colours', g.colours, 'blSec', blSec, ...
            %     'title', strjoin({'TMS whole session', chanName, D.name}, '  ·  '), ...
            %     'note', sprintf('z-scored to the %g s before each recording''s first train; AUC of that baseline and of each 2-min bin', blSec));
            % to this (+ the baseline's windows for the strips, blWin, and its words, blText; v8's note unchanged):
            [blWin, blText] = tmsBaseText(blSec, per{1}(1).W, S(1).tGrid);
            % SV, December 7, 2026: I changed
            % W = struct('day', D.name, 'S', S, 'binLabels', {per{1}(1).W.binLabels}, 'groups', {g.groups}, ...
            %     'groupNames', {g.groupNames}, 'colours', g.colours, 'blWin', blWin, 'blText', blText, ...
            %     'title', strjoin({'TMS whole session', chanName, D.name}, '  ·  '), ...
            %     'note', sprintf('z-scored to %s; AUC of that baseline and of each 2-min bin', blText));
            % to this (+ first10, xDiv = the x axis's unit in s, and w = First 10 trains' two windows):
            W = struct('day', D.name, 'S', S, 'binLabels', {per{1}(1).W.binLabels}, 'groups', {g.groups}, ...
                'groupNames', {g.groupNames}, 'colours', g.colours, 'blWin', blWin, 'blText', blText, ...
                'title', strjoin({'TMS whole session', chanName, D.name}, '  ·  '), ...
                'note', sprintf('z-scored to %s; AUC of that baseline and of each 2-min bin', blText), ...
                'first10', first10, 'xDiv', 60, 'w', [], 'trainDur', NaN);
            % SV, December 10, 2026: I added (First 10 trains' pulse lines: every mouse's pulses, s from their train's
            % start, pooled as TMS train pools them)
            W.pulses = unique(round(pulses * 1000) / 1000);
            %
            if first10
                W.binLabels = arrayfun(@(k) sprintf('Train %d', k), 1:nFirst, 'UniformOutput', false);
                W.xDiv = 1;
                durs = cellfun(@(P) arrayfun(@(p) p.W.trainDur, P), per, 'UniformOutput', false);
                W.trainDur = median([durs{:}], 'omitnan');
                W.w = struct('auc', wF.auc, 'auc2', wF.auc2);
                W.title = strjoin({'TMS first 10 trains', chanName, D.name}, '  ·  ');
                W.note = sprintf('z-scored to %s. Each train''s AUC %g-%g s and AUC 2 %g-%g s are taken on this trace', ...
                    blText, wF.auc, wF.auc2);
            end
            %
            %
            if isempty(picks), W.note = [W.note '. Tick the TMS mice on the left to split TMS and Sham.']; end
            obj.TmsW = W; obj.Res = []; obj.Sess = [];
            obj.TmsB = [];                               % SV, December 7, 2026: I added (1.4.0)
            obj.redraw();
        end

        function txt = tmsCopyText(obj)
            % the TMS plot's numbers, tab separated: each mouse's AUCs by session (TMS train) or by 2-min bin (Whole
            % session)
            % SV, December 7, 2026: I added (First 10 trains: each mouse's number for each train, both windows, the
            % Measure menu's number)
            if ~isempty(obj.TmsW) && obj.TmsW.first10
                W = obj.TmsW;
                [mName, unit] = measureName(obj.Measure);
                txt = sprintf('%s\n%s\nsession\tgroup\tmouse\twindow\t%s\n', W.title, W.note, ...
                    strjoin(W.binLabels, sprintf('\t')));
                for d = 1:numel(W.S)
                    for kw = 1:2
                        win = W.w.auc;
                        if kw == 2, win = W.w.auc2; end
                        wTxt = sprintf('%s %g to %g s (%s)', mName, win, unit);
                        V = W.S(d).vals(kw).(obj.Measure);
                        for i = 1:numel(W.S(d).mice)
                            g = W.groupNames{strcmp(W.groups, W.S(d).groups{i})};
                            txt = [txt, sprintf('%s\t%s\t%s\t%s%s\n', W.S(d).label, g, W.S(d).mice{i}, wTxt, ...
                                sprintf('\t%.4f', V(i, :)))]; %#ok<AGROW>
                        end
                    end
                end
                return;
            end
            %
            if ~isempty(obj.TmsW)
                W = obj.TmsW;
                txt = sprintf('%s\n%s\nsession\tgroup\tmouse\t%s\n', W.title, W.note, strjoin(W.binLabels, sprintf('\t')));
                for d = 1:numel(W.S)
                    for i = 1:numel(W.S(d).mice)
                        g = W.groupNames{strcmp(W.groups, W.S(d).groups{i})};
                        txt = [txt, sprintf('%s\t%s\t%s%s\n', W.S(d).label, g, W.S(d).mice{i}, ...
                            sprintf('\t%.4f', W.S(d).auc(i, :)))]; %#ok<AGROW>
                    end
                end
                return;
            end
            r = obj.Res;
            txt = sprintf(['%s\tTRANGE %g to %g s\tbaseline %g to %g s\n' ...
                'session\tgroup\tmouse\ttrains\tAUC %g to %g s (mean of trains, z*s)\tAUC %g to %g s (mean of trains, z*s)\t' ...
                'peak z\tpeak time (s)\n'], r.title, -r.w.pre, r.w.post, r.w.base, r.w.auc, r.w.auc2);
            % SV, December 7, 2026: I changed
            % for d = 1:numel(r.days)
            %     C = r.cell{1, d};
            %     for i = 1:numel(C)
            %         txt = [txt, sprintf('%s\t%s\t%s\t%d\t%.4f\t%.4f\t%.4f\t%.3f\n', r.days{d}, C(i).groupName, ...
            %             C(i).mouse, C(i).a.n, C(i).a.meanOfTrials, C(i).a2.meanOfTrials, C(i).a.peak, C(i).a.peakTime)]; %#ok<AGROW>
            %     end
            % end
            % to this (1.4.0: with Peak, Trough, or Area below 0 in the Measure menu, two more columns, that number for
            % each window; the columns before are unchanged):
            m = obj.Measure;
            if ~strcmp(m, 'auc')
                [mName, unit] = measureName(m);
                txt = regexprep(txt, '\n$', sprintf('\t%s %g to %g s (%s)\t%s %g to %g s (%s)\n', mName, r.w.auc, unit, ...
                    mName, r.w.auc2, unit));
            end
            for d = 1:numel(r.days)
                C = r.cell{1, d};
                for i = 1:numel(C)
                    txt = [txt, sprintf('%s\t%s\t%s\t%d\t%.4f\t%.4f\t%.4f\t%.3f', r.days{d}, C(i).groupName, ...
                        C(i).mouse, C(i).a.n, C(i).a.meanOfTrials, C(i).a2.meanOfTrials, C(i).a.peak, C(i).a.peakTime)]; %#ok<AGROW>
                    if ~strcmp(m, 'auc')
                        txt = [txt, sprintf('\t%.4f\t%.4f', fphot.tms_measure(C(i).Z, r.w.pre, r.w.post, r.w.auc, m), ...
                            fphot.tms_measure(C(i).Z, r.w.pre, r.w.post, r.w.auc2, m))]; %#ok<AGROW>
                    end
                    txt = [txt, newline]; %#ok<AGROW>
                end
            end
            %
        end
        %

        % SV, December 7, 2026: I added the methods below (1.4.0, TMS Binned and First 10 trains; Sam: "Yes, A, but I
        % want to be able to change the bins, so just call it binned. You can do 1min, 2min, 5min bins", option A of
        % tms_new_metrics_where_mockups_A-C, and T2, the Measure menu)
        function calcTmsSets(obj)
            % each mouse's trains exactly as TMS train has them (each z-scored to its own baseline), kept whole, so
            % the Bins and Measure menus only redraw (tmsSetsAll groups the trains, drawTmsSets draws)
            D = obj.tmsDayInfo();
            if isempty(D)
                obj.Res = []; obj.TmsW = []; obj.TmsB = [];
                obj.clearPlots('No TMS day folder with recordings here (a folder with TMS in its name).');
                return;
            end
            L = fphot.event_list('tms');
            it = L(strcmp({L.id}, obj.EventId));
            w = obj.Win(obj.EventId);
            [Bk, ~, picks] = obj.tmsBlocksToDo(D);
            labels = D.labels;
            cellData = cell(1, numel(labels));
            pulses = [];                                 % SV, December 10, 2026: I added (the panels' pulse lines)
            tShown = tic;
            for k = 1:numel(Bk)
                b = Bk(k);
                if k == 1 || toc(tShown) > 0.25
                    obj.Host.status(sprintf('Photometry TMS: %d of %d  %s  %s %s', k, numel(Bk), char(183), b.label, b.mouse));
                    drawnow limitrate;
                    tShown = tic;
                end
                try
                    T = obj.tmsFor(b.folder);
                    sig = T.corrected;
                    if obj.Chan == 2
                        if isempty(T.corrected2), error('fphot:chan', 'no 560 signal in this recording'); end
                        sig = T.corrected2;
                    end
                    % the trains with room for the trace window, the ones fphot.tms_trials keeps, so row k of Z is
                    % train k of on
                    on = T.trains(:)';
                    oi = round(on * T.fs) + 1;
                    on = on(oi - round(w.pre * T.fs) >= 1 & oi + round(w.post * T.fs) <= numel(sig));
                    Z = fphot.tms_trials(sig, T.fs, on, w.pre, w.post, w.base);
                    if isempty(Z), error('fphot:tms', 'no train has room for the trace window'); end
                catch e
                    obj.Notes{end + 1, 1} = sprintf('TMS %s %s %s: %s (left out)', D.name, b.mouse, b.label, e.message);
                    continue;
                end
                [~, ~, nDrop] = fphot.tms_sets(on, 'first');
                if nDrop > 0
                    obj.Notes{end + 1, 1} = sprintf('TMS %s %s %s: %d lone pulse(s) before the regular trains ignored', ...
                        D.name, b.mouse, b.label, nDrop);
                end
                c = struct('mouse', b.mouse, 'group', obj.tmsGroup(b.mouse, picks), 'groupName', '', 'Z', Z, ...
                    'trains', on, 'nTrains', numel(T.trains));
                pulses = [pulses; T.pulseRel(:)]; %#ok<AGROW>   % SV, December 10, 2026: I added
                d = find(strcmp(labels, b.label), 1);
                if isempty(cellData{d}), cellData{d} = c; else, cellData{d}(end + 1) = c; end
            end
            obj.Notes = unique(obj.Notes, 'stable');
            obj.Host.status(obj.foundLine());
            keep = ~cellfun(@isempty, cellData);
            if ~any(keep)
                obj.Res = []; obj.TmsW = []; obj.TmsB = [];
                obj.clearPlots('No TMS trains in the recordings of the mice ticked (Notes says why).');
                return;
            end
            r = obj.tmsGroups(cellData(keep));
            kinds = struct('tms_binned', 'binned', 'tms_first', 'first');
            r.kind = kinds.(obj.EventId); r.item = it; r.w = w; r.days = labels(keep); r.tmsDay = D.name;
            % SV, December 10, 2026: I added (Sam: "put the blue lines denoting the pulse on each of those plots in the
            % binned tab too": every mouse's pulses, pooled as TMS train pools them)
            r.pulses = unique(round(pulses * 1000) / 1000);
            %
            r.chanName = '465';
            if obj.Chan == 2, r.chanName = '560'; end
            r.note = sprintf('Each train z-scored to %g to %g s before it, as in TMS train', -w.base(2), -w.base(1));
            if w.base(2) > 0, r.note = sprintf('Each train z-scored to %g to %g s, as in TMS train', w.base); end
            if isempty(picks), r.note = [r.note '. Tick the TMS mice on the left to split TMS and Sham.']; end
            obj.TmsB = r; obj.Res = []; obj.Sess = []; obj.TmsW = [];
            obj.redraw();
        end


        function drawTmsSets(obj, mk, forPrint)
            % for each session (a row): a panel per bin or train, the group mean and SEM across mice of each mouse's
            % mean of those trains (Show each mouse adds a thin line per mouse), then the Measure of the AUC and AUC 2
            % windows across the panels, a dot per mouse and the group mean and SEM. One y range for every trace
            % panel (the Y axis boxes, else the traces), one for each window's summaries
            B = obj.TmsB; w = B.w; nD = numel(B.days); nG = numel(B.groups);
            [S, labs] = obj.tmsSetsAll();
            nS = numel(labs);
            nW = 1 + (isfield(w, 'auc2') && ~isempty(w.auc2));
            hl = obj.hostHighlight();
            fs = 8 + forPrint;
            aTr = gobjects(nD, nS); aSum = gobjects(nD, nW);
            xLab = 'train';
            if strcmp(B.kind, 'binned'), xLab = 'min from the first train'; end
            for d = 1:nD
                C = B.cell{d};
                t = linspace(-w.pre, w.post, size(C(1).Z, 2));
                for s = 1:nS
                    a = mk(d, s); aTr(d, s) = a; hold(a, 'on');
                    for g = 1:nG
                        in = find(strcmp({C.group}, B.groups{g}));
                        X = NaN(numel(in), numel(t));
                        for q = 1:numel(in)
                            i = in(q);
                            if s <= numel(S{d}{i}) && ~isempty(S{d}{i}{s})
                                X(q, :) = mean(C(i).Z(S{d}{i}{s}, :), 1, 'omitnan');
                            end
                        end
                        ok = ~all(isnan(X), 2);
                        X = X(ok, :); mv = {C(in(ok)).mouse};
                        if isempty(X), continue; end
                        col = B.colours(g, :);
                        if obj.ShowMice
                            for q = 1:size(X, 1)
                                plot(a, t, X(q, :), 'Color', col + (1 - col) * 0.6, 'LineWidth', 0.5, 'HitTest', 'off');
                            end
                        end
                        mu = mean(X, 1, 'omitnan');
                        if size(X, 1) > 1
                            se = std(X, 0, 1, 'omitnan') / sqrt(size(X, 1));
                            fill(a, [t fliplr(t)], [mu + se, fliplr(mu - se)], col, 'FaceAlpha', 0.2, 'EdgeColor', 'none', ...
                                'HitTest', 'off');
                        end
                        plot(a, t, mu, 'Color', col, 'LineWidth', 1.1, 'HitTest', 'off');
                        if ~isempty(hl) && any(strcmp(mv, hl))
                            plot(a, t, X(find(strcmp(mv, hl), 1), :), 'Color', HL_ORANGE, 'LineWidth', 1.2, ...
                                'Tag', 'fphotHighlight');
                        end
                    end
                    if d == 1, title(a, labs{s}, 'FontWeight', 'normal', 'FontSize', fs + 1); end
                    if s == 1, ylabel(a, sprintf('%s   z', B.days{d}), 'FontSize', fs + 1); end
                    if d == nD, xlabel(a, 's', 'FontSize', fs); end
                    xlim(a, [-w.pre w.post]);
                    a.XTick = unique([0 w.post]);                      % (the train's start and the end: -2 and 0 crowd)
                    if d < nD && ~forPrint, a.XTickLabel = []; end
                    a.FontSize = fs; a.TickDir = 'out'; box(a, 'off');
                end
                for k = 1:nW
                    a = mk(d, nS + k); aSum(d, k) = a; hold(a, 'on');
                    V = obj.tmsSetsValues(d, k, S, nS);
                    for g = 1:nG
                        in = strcmp({C.group}, B.groups{g});
                        Vg = V(in, :); mv = {C(in).mouse};
                        if isempty(Vg), continue; end
                        col = B.colours(g, :);
                        x = (1:nS) + (g - (nG + 1) / 2) * 0.18;
                        for q = 1:size(Vg, 1)
                            scatter(a, x, Vg(q, :), 10, 'MarkerEdgeColor', col, 'MarkerFaceColor', 'w', 'LineWidth', 0.7, ...
                                'HitTest', 'off');
                        end
                        n = sum(isfinite(Vg), 1);
                        mu = mean(Vg, 1, 'omitnan');
                        se = std(Vg, 0, 1, 'omitnan') ./ sqrt(max(n, 1)); se(n < 2) = NaN;
                        errorbar(a, x, mu, se, 'o-', 'Color', col, 'MarkerFaceColor', col, 'MarkerSize', 4, 'CapSize', 0, ...
                            'LineWidth', 1, 'HitTest', 'off');
                        if ~isempty(hl) && any(strcmp(mv, hl))
                            scatter(a, x, Vg(find(strcmp(mv, hl), 1), :), 26, 'MarkerEdgeColor', HL_ORANGE, ...
                                'MarkerFaceColor', HL_ORANGE, 'Tag', 'fphotHighlight');
                        end
                    end
                    plot(a, [0.5 nS + 0.5], [0 0], 'Color', [0.6 0.6 0.6], 'HitTest', 'off');
                    xlim(a, [0.5 nS + 0.5]);
                    a.XTick = 1:nS; a.XTickLabel = regexprep(regexprep(labs, ' min$', ''), '^Train ', '');
                    win = w.auc;
                    if k == 2, win = w.auc2; end
                    title(a, windowName(obj.Measure, k, win), 'FontWeight', 'normal', 'FontSize', fs);
                    [mName, unit] = measureName(obj.Measure);
                    ylabel(a, sprintf('%s (%s)', mName, unit), 'FontSize', fs);
                    if d == nD && k == nW, xlabel(a, xLab, 'FontSize', fs); end
                    a.FontSize = fs; a.TickDir = 'out'; box(a, 'off');
                end
            end
            yb = obj.yFor(obj.EventId);
            yl = cell2mat(arrayfun(@(h) ylim(h), aTr(:), 'UniformOutput', false));
            lim = [min(yl(:, 1)) max(yl(:, 2))];
            % SV, December 10, 2026: I added (room at the top for the pulse lines)
            if isfield(B, 'pulses') && ~isempty(B.pulses), lim(2) = lim(2) + 0.08 * diff(lim); end
            %
            if isfinite(yb(1)), lim(1) = yb(1); end
            if isfinite(yb(2)), lim(2) = yb(2); end
            if lim(2) <= lim(1), lim = lim(1) + [-1 1]; end
            for d = 1:nD
                for s = 1:nS
                    a = aTr(d, s);
                    ylim(a, lim);
                    plot(a, [0 0], lim, 'k:', 'HitTest', 'off');
                    if s > 1, a.YTickLabel = []; end
                end
            end
            % SV, December 10, 2026: I added (the pulses along the top of each panel, TMS train's blue lines)
            if isfield(B, 'pulses'), notePulses(aTr, 0, B.pulses, 'TMS'); placePulses(aTr); end
            %
            for k = 1:nW
                ys = cell2mat(arrayfun(@(h) ylim(h), aSum(:, k), 'UniformOutput', false));
                for a = aSum(:, k)', ylim(a, [min(ys(:, 1)) max(ys(:, 2))]); end
            end
        end

        function txt = tmsSetsCopyText(obj)
            % Binned / First 10 trains, tab separated: for each window, every mouse's number in each panel by session
            B = obj.TmsB;
            [S, labs] = obj.tmsSetsAll();
            nS = numel(labs);
            nW = 1 + (isfield(B.w, 'auc2') && ~isempty(B.w.auc2));
            txt = sprintf('%s\n%s\n', obj.tmsSetsTitle(), B.note);
            for k = 1:nW
                win = B.w.auc;
                if k == 2, win = B.w.auc2; end
                [~, unit] = measureName(obj.Measure);
                txt = [txt, sprintf('\n%s (%s), from each mouse''s trains in each panel\nsession\tgroup\tmouse\t%s\n', ...
                    windowName(obj.Measure, k, win), unit, strjoin(labs, sprintf('\t')))]; %#ok<AGROW>
                for d = 1:numel(B.days)
                    V = obj.tmsSetsValues(d, k, S, nS);
                    C = B.cell{d};
                    for i = 1:numel(C)
                        txt = [txt, sprintf('%s\t%s\t%s%s\n', B.days{d}, C(i).groupName, C(i).mouse, ...
                            sprintf('\t%.4f', V(i, :)))]; %#ok<AGROW>
                    end
                end
            end
            txt = regexprep(txt, '\tNaN(?=[\t\n])', '\t');           % (a panel the mouse has no train in: empty)
        end
        %

        function t = foundLine(obj)
            t = obj.U.found.Text;
            if isempty(t), t = 'Photometry'; end
        end

        % ------------------------------------------------------------------ drawing
        function clearPlots(obj, msg)
            delete(obj.U.plotArea.Children);
            obj.Lay = [];
            hg = uigridlayout(obj.U.plotArea, [1 1]);
            lb = uilabel(hg, 'Text', msg, 'HorizontalAlignment', 'center', 'FontColor', [0.42 0.45 0.50]);
            try lb.WordWrap = 'on'; catch, end
            obj.fillNumbers();                           % SV, December 4, 2026: I added (nothing shown, no numbers)
        end

        function redraw(obj)
            % SV, December 5, 2026: I changed
            % if isempty(obj.Res) && isempty(obj.Sess), return; end
            % if ~isempty(obj.Sess)
            % to this (+ the TMS Whole session: a trace and its 2-min bins for each session, the head as for events):
            if ~obj.hasPlot(), return; end
            % SV, December 7, 2026: I changed
            % if ~isempty(obj.TmsW)
            % to this (TMS Binned and First 10 trains first, 1.4.0: a row for each session, its panels, then the two
            % windows' summaries; the head as for the other TMS plots):
            if ~isempty(obj.TmsB)
                B = obj.TmsB;
                [~, labs] = obj.tmsSetsAll();
                ax = obj.layout('tmsb', numel(B.days), numel(labs) + 2);
                delete(obj.Lay.head.Children);
                hg = obj.Lay.head;
                hg.ColumnWidth = [{'fit'}, repmat({'fit'}, 1, numel(B.groups)), {'1x'}];
                uilabel(hg, 'Text', obj.tmsSetsTitle(), 'FontWeight', 'bold', 'FontColor', [0.53 0.42 0.22]);
                for g = 1:numel(B.groups)
                    uilabel(hg, 'Text', sprintf('%s %s (n=%d)', char(9632), B.groupNames{g}, nMice(B, g)), ...
                        'FontColor', B.colours(g, :));
                end
                uilabel(hg, 'Text', B.note, 'FontAngle', 'italic', 'FontColor', [0.42 0.45 0.50]);
                obj.drawTmsSets(@(row, col) ax(row, col), false);
            elseif ~isempty(obj.TmsW)
            %
                W = obj.TmsW;
                % SV, December 7, 2026: I changed
                % ax = obj.layout('tmsw', numel(W.S), 2);
                % to this (First 10 trains: the trace only, the full width, until Sam picks where its numbers go):
                % SV, December 10, 2026: I changed
                % ax = obj.layout('tmsw', numel(W.S), 2 - W.first10);
                % to this (First 10 trains has its chart of each train's AUC at the right, as Whole session):
                ax = obj.layout('tmsw', numel(W.S), 2);
                %
                %
                delete(obj.Lay.head.Children);
                hg = obj.Lay.head;
                hg.ColumnWidth = [{'fit'}, repmat({'fit'}, 1, numel(W.groups)), {'1x'}];
                uilabel(hg, 'Text', W.title, 'FontWeight', 'bold', 'FontColor', [0.53 0.42 0.22]);
                allM = [W.S.mice]; allG = [W.S.groups];
                for g = 1:numel(W.groups)
                    n = numel(unique(allM(strcmp(allG, W.groups{g}))));
                    uilabel(hg, 'Text', sprintf('%s %s (n=%d)', char(9632), W.groupNames{g}, n), 'FontColor', W.colours(g, :));
                end
                uilabel(hg, 'Text', W.note, 'FontAngle', 'italic', 'FontColor', [0.42 0.45 0.50]);
                obj.drawTmsWhole(@(row, col) ax(row, col), false);
                % SV, December 7, 2026: I changed
                % wholeStrips(ax(:, 1), W.blWin / 60, true);    % SV, December 7, 2026: I added (the events' strip look)
                % to this (First 10 trains in s):
                wholeStrips(ax(:, 1), W.blWin / W.xDiv, true);
                if W.first10, placePulses(ax(:, 1)); end     % SV, December 10, 2026: I added (the pulse lines)
                %
            elseif ~isempty(obj.Sess)
            %
                ax = obj.layout('sess', 4, 1);
                obj.Lay.head.Text = obj.Sess.qcText;
                obj.drawSession(@(r, c) ax(r, c), false);
            else
                r = obj.Res;
                nR = numel(r.sides); nC = numel(r.days);
                % SV, December 7, 2026: I changed
                % ax = obj.layout('ev', nR, nC + 1);
                % to this (TMS train: each session's own AUC panel right after its trace, 'evt'):
                if isfield(r, 'isTms')
                    ax = obj.layout('evt', nR, 2 * nC);
                else
                    ax = obj.layout('ev', nR, nC + 1);
                end
                %
                % the title, then each group in its own colour with its n (labels: R2020b's uilabel has no html)
                delete(obj.Lay.head.Children);
                hg = obj.Lay.head;
                hg.ColumnWidth = [{'fit'}, repmat({'fit'}, 1, numel(r.groups)), {'1x'}];
                uilabel(hg, 'Text', r.title, 'FontWeight', 'bold', 'FontColor', [0.53 0.42 0.22]);
                for g = 1:numel(r.groups)
                    uilabel(hg, 'Text', sprintf('%s %s (n=%d)', char(9632), r.groupNames{g}, nMice(r, g)), ...
                        'FontColor', r.colours(g, :));
                end
                % SV, December 4, 2026: I changed
                % uilabel(hg, 'Text', r.note, 'FontAngle', 'italic', 'FontColor', [0.42 0.45 0.50]);
                % to this (Hab only: the note is the banner, in the Behavior view's banner look):
                if isfield(r, 'habOnly') && r.habOnly
                    uilabel(hg, 'Text', r.note, 'FontWeight', 'bold', 'FontColor', [0.549 0.416 0.184], ...
                        'BackgroundColor', [0.984 0.949 0.871], 'Tag', 'fphotHabBanner');
                else
                    uilabel(hg, 'Text', r.note, 'FontAngle', 'italic', 'FontColor', [0.42 0.45 0.50]);
                end
                %
                obj.fillLabels(r);                       % SV, December 3, 2026: I added (Sam's icon on each row)
                obj.drawEvents(@(row, col) ax(row, col), false);
                obj.placeSilent();                       % SV, December 3, 2026: I added (muted speakers, Hab days)
                % SV, December 7, 2026: I changed
                % placeStripWords(ax(:, 1:end - 1), r.w, true);   % SV, December 4, 2026: I added
                % to this (the trace panels are the first nC in both layouts):
                placeStripWords(ax(:, 1:nC), r.w, true);
                %
            end
            obj.fillNumbers();                           % SV, December 4, 2026: I added (when they are shown)
        end

        % SV, December 4, 2026: I added the five methods below (Sam: "for photometry could you also have a show numbers
        % button like for behavior?"). Tables: for each row of the plot, each mouse's AUC (the mean of its trials, the
        % dots of the AUC plot) by day, and its number of trials by day, then each group's mean, SEM, and n; for Whole
        % session, the 2-min bins
        function toggleNumbers(obj, show)
            obj.ShowTable = logical(show);
            obj.U.numbersBtn.Value = obj.ShowTable;
            if obj.ShowTable
                obj.U.numbersBtn.Text = ['Hide numbers ' char(9652)];
            else
                obj.U.numbersBtn.Text = ['Show numbers ' char(9662)];
            end
            rg = obj.U.plotArea.Parent;
            rg.RowHeight{4} = 235 * obj.ShowTable;
            obj.fillNumbers();
        end

        function items = numberItems(obj)
            items = {};
            % SV, December 5, 2026: I changed
            % if ~isempty(obj.Sess)
            %     items = {'Whole session · mean z in 2-min bins'};
            % elseif ~isempty(obj.Res)
            %     for s = 1:numel(obj.Res.sides)
            %         items{end + 1} = sprintf('%s · AUC per mouse', obj.Res.sides{s}); %#ok<AGROW>
            %         items{end + 1} = sprintf('%s · trials per mouse', obj.Res.sides{s}); %#ok<AGROW>
            %     end
            % end
            % to this (+ TMS train's AUC 2, and the TMS Whole session's bins for each session):
            % SV, December 7, 2026: I added (1.4.0: TMS Binned and First 10 trains, a table for each session and window)
            if ~isempty(obj.TmsB)
                B = obj.TmsB;
                for d = 1:numel(B.days)
                    items{end + 1} = sprintf('%s · %s', B.days{d}, windowName(obj.Measure, 1, B.w.auc)); %#ok<AGROW>
                    if ~isempty(B.w.auc2)
                        items{end + 1} = sprintf('%s · %s', B.days{d}, windowName(obj.Measure, 2, B.w.auc2)); %#ok<AGROW>
                    end
                end
                return;
            end
            %
            % SV, December 7, 2026: I changed
            % if ~isempty(obj.TmsW)
            % to this (First 10 trains: a table for each session and window, the Measure menu's number, each train):
            if ~isempty(obj.TmsW) && obj.TmsW.first10
                W = obj.TmsW;
                for d = 1:numel(W.S)
                    items{end + 1} = sprintf('%s · %s', W.S(d).label, windowName(obj.Measure, 1, W.w.auc)); %#ok<AGROW>
                    items{end + 1} = sprintf('%s · %s', W.S(d).label, windowName(obj.Measure, 2, W.w.auc2)); %#ok<AGROW>
                end
            elseif ~isempty(obj.TmsW)
            %
                items = arrayfun(@(s) sprintf('%s · AUC per 2-min bin', s.label), obj.TmsW.S, 'UniformOutput', false);
            elseif ~isempty(obj.Sess)
                items = {'Whole session · mean z in 2-min bins'};
            elseif ~isempty(obj.Res)
                for s = 1:numel(obj.Res.sides)
                    items{end + 1} = sprintf('%s · AUC per mouse', obj.Res.sides{s}); %#ok<AGROW>
                    if hasAuc2(obj.Res), items{end + 1} = sprintf('%s · AUC 2 per mouse', obj.Res.sides{s}); end %#ok<AGROW>
                    items{end + 1} = sprintf('%s · trials per mouse', obj.Res.sides{s}); %#ok<AGROW>
                end
            end
            %
        end

        function [T, rows, cols, title, grp, fmt] = numbersFor(obj, k)
            % table k of numberItems: T mice x columns, their names and groups, the column names, a title, the format
            % SV, December 7, 2026: I added (1.4.0: TMS Binned and First 10 trains, each mouse's number in each panel)
            if ~isempty(obj.TmsB)
                B = obj.TmsB;
                nW = 1 + ~isempty(B.w.auc2);
                d = ceil(k / nW); kw = mod(k - 1, nW) + 1;
                [S, labs] = obj.tmsSetsAll();
                T = obj.tmsSetsValues(d, kw, S, numel(labs));
                C = B.cell{d};
                rows = {C.mouse}; grp = {C.group}; cols = labs; fmt = '%.2f';
                [~, gRank] = ismember(grp, B.groups);
                [~, byName] = sort(rows);
                pos = zeros(1, numel(rows)); pos(byName) = 1:numel(rows);
                [~, o] = sortrows([gRank(:), pos(:)]);
                T = T(o, :); rows = rows(o); grp = grp(o);
                win = B.w.auc;
                if kw == 2, win = B.w.auc2; end
                [~, unit] = measureName(obj.Measure);
                title = sprintf('%s · %s · %s (%s), from each mouse''s trains in each panel', obj.tmsSetsTitle(), ...
                    B.days{d}, windowName(obj.Measure, kw, win), unit);
                return;
            end
            %
            % SV, December 7, 2026: I added (First 10 trains: session d, window kw, the Measure menu's number for each
            % train, measured on the trace drawn)
            if ~isempty(obj.TmsW) && obj.TmsW.first10
                W = obj.TmsW;
                d = ceil(k / 2); kw = mod(k - 1, 2) + 1;
                S = W.S(d);
                T = S.vals(kw).(obj.Measure); rows = S.mice; grp = S.groups; cols = W.binLabels; fmt = '%.2f';
                [~, gRank] = ismember(grp, W.groups);
                [~, o] = sortrows([gRank(:), (1:numel(rows))']);
                T = T(o, :); rows = rows(o); grp = grp(o);
                win = W.w.auc;
                if kw == 2, win = W.w.auc2; end
                [~, unit] = measureName(obj.Measure);
                title = sprintf('%s · %s · %s (%s) of each train, on the trace z-scored to %s', W.title, S.label, ...
                    windowName(obj.Measure, kw, win), unit, W.blText);
                return;
            end
            %
            % SV, December 5, 2026: I added (the TMS Whole session: each mouse's AUC in the baseline and each bin)
            if ~isempty(obj.TmsW)
                W = obj.TmsW; S = W.S(k);
                T = S.auc; rows = S.mice; grp = S.groups; cols = W.binLabels; fmt = '%.2f';
                [~, gRank] = ismember(grp, W.groups);
                [~, o] = sortrows([gRank(:), (1:numel(rows))']);
                T = T(o, :); rows = rows(o); grp = grp(o);
                % SV, December 7, 2026: I changed
                % title = sprintf('%s · %s · AUC (z·s) of the %g s baseline (BL) and each 2-min bin', W.title, S.label, W.blSec);
                % to this (Sam's own baseline, said in words):
                title = sprintf('%s · %s · AUC (z·s) of the baseline (BL, %s) and each 2-min bin', W.title, S.label, ...
                    W.blText);
                %
                return;
            end
            %
            if ~isempty(obj.Sess)
                s = obj.Sess;
                T = s.binMean(:)'; rows = {s.mouse}; grp = {''}; fmt = '%.3f';
                cols = arrayfun(@(e) sprintf('%g-%g min', e, e + 2), s.binEdges, 'UniformOutput', false);
                title = sprintf('%s %s · whole session · mean z in 2-min bins', s.mouse, s.day);
                return;
            end
            r = obj.Res;
            % SV, December 5, 2026: I changed
            % s = ceil(k / 2); trials = mod(k, 2) == 0;
            % to this (three tables a row when there is an AUC 2: AUC, AUC 2, trials):
            nk = 2 + hasAuc2(r);
            s = ceil(k / nk); q = mod(k - 1, nk) + 1;
            trials = q == nk; second = nk == 3 && q == 2;
            %
            rows = {}; grp = {};
            for d = 1:numel(r.days)
                C = r.cell{s, d};
                for i = 1:numel(C)
                    if ~any(strcmp(rows, C(i).mouse)), rows{end + 1} = C(i).mouse; grp{end + 1} = C(i).group; end %#ok<AGROW>
                end
            end
            [~, gRank] = ismember(grp, r.groups);                 % by group (control first), then by name
            [~, byName] = sort(rows);
            pos = zeros(1, numel(rows));
            pos(byName) = 1:numel(rows);
            [~, o] = sortrows([gRank(:), pos(:)]);
            rows = rows(o); grp = grp(o);
            T = NaN(numel(rows), numel(r.days));
            for d = 1:numel(r.days)
                C = r.cell{s, d};
                for i = 1:numel(C)
                    j = strcmp(rows, C(i).mouse);
                    % SV, December 5, 2026: I changed
                    % if trials, T(j, d) = C(i).a.n; else, T(j, d) = C(i).a.meanOfTrials; end
                    % to this (+ AUC 2):
                    if trials
                        T(j, d) = C(i).a.n;
                    elseif second
                        T(j, d) = C(i).a2.meanOfTrials;
                    else
                        T(j, d) = C(i).a.meanOfTrials;
                    end
                    %
                    % SV, December 7, 2026: I added (1.4.0, TMS train: the Measure menu's number, as the bars show)
                    if ~trials && isfield(r, 'isTms') && ~strcmp(obj.Measure, 'auc')
                        win = r.w.auc;
                        if second, win = r.w.auc2; end
                        T(j, d) = fphot.tms_measure(C(i).Z, r.w.pre, r.w.post, win, obj.Measure);
                    end
                    %
                end
            end
            cols = r.days;
            % SV, December 7, 2026: I added (1.4.0, TMS train with Peak, Trough, or Area below 0: its own title)
            if ~trials && isfield(r, 'isTms') && ~strcmp(obj.Measure, 'auc')
                win = r.w.auc;
                if second, win = r.w.auc2; end
                [~, unit] = measureName(obj.Measure);
                fmt = '%.2f';
                title = sprintf('%s · %s · %s (%s), from each mouse''s mean trace', r.title, r.sides{s}, ...
                    windowName(obj.Measure, 1 + second, win), unit);
                return;
            end
            %
            if trials
                fmt = '%d';
                title = sprintf('%s · %s · trials per mouse', r.title, r.sides{s});
            % SV, December 5, 2026: I added (AUC 2)
            elseif second
                fmt = '%.2f';
                title = sprintf('%s · %s · AUC 2, %g to %g s (z·s), the mean of each mouse''s trials', r.title, ...
                    r.sides{s}, r.w.auc2);
            %
            else
                fmt = '%.2f';
                title = sprintf('%s · %s · AUC %g to %g s (z·s), the mean of each mouse''s trials', r.title, ...
                    r.sides{s}, r.w.auc);
            end
        end

        function fillNumbers(obj)
            if ~obj.ShowTable || ~isfield(obj.U, 'table') || ~isvalid(obj.U.table), return; end
            items = obj.numberItems();
            if isempty(items)
                obj.U.tableWhich.Items = {' '}; obj.U.table.Data = {}; obj.U.tableTitle.Text = '';
                return;
            end
            old = obj.U.tableWhich.Value;
            obj.U.tableWhich.Items = items;
            if any(strcmp(items, old)), obj.U.tableWhich.Value = old; else, obj.U.tableWhich.Value = items{1}; end
            k = find(strcmp(items, obj.U.tableWhich.Value), 1);
            [T, rows, cols, title, grp, fmt] = obj.numbersFor(k);
            % each group's mean, SEM, and n under its mice (one group: no name before them)
            names = rows(:); V = T;
            ug = unique(grp, 'stable');
            for g = 1:numel(ug)
                X = T(strcmp(grp, ug{g}), :);
                n = sum(~isnan(X), 1);
                m = mean(X, 1, 'omitnan');
                e = std(X, 0, 1, 'omitnan') ./ sqrt(max(n, 1)); e(n < 2) = NaN;
                pre = '';
                if numel(ug) > 1 || ~isempty(ug{g}), pre = [ug{g} ' ']; end
                names = [names; {[pre 'mean']; [pre 'SEM']; [pre 'n']}]; %#ok<AGROW>
                V = [V; m; e; n]; %#ok<AGROW>
            end
            c = arrayfun(@(x) sprintf(fmt, x), V, 'UniformOutput', false);
            isN = endsWith(names, ' n') | strcmp(names, 'n');
            c(isN, :) = arrayfun(@(x) sprintf('%d', x), V(isN, :), 'UniformOutput', false);
            c(isnan(V)) = {''};
            obj.U.table.Data = [names, c];
            obj.U.table.ColumnName = [{'Mouse'}, cols(:)'];
            obj.U.table.ColumnWidth = [{120}, repmat({84}, 1, numel(cols))];
            obj.U.tableTitle.Text = title;
        end

        function copyNumbers(obj)
            % the table shown, tab separated, one block per group (fplot.copy_text adds Mean, SEM and n)
            items = obj.numberItems();
            if isempty(items), return; end
            k = find(strcmp(items, obj.U.tableWhich.Value), 1);
            if isempty(k), k = 1; end
            [T, rows, cols, title, grp] = obj.numbersFor(k);
            ug = unique(grp, 'stable');
            txt = '';
            for g = 1:numel(ug)
                in = strcmp(grp, ug{g});
                t = title;
                if numel(ug) > 1, t = sprintf('%s · %s', title, ug{g}); end
                txt = [txt, fplot.copy_text(T(in, :), rows(in), cols, t)]; %#ok<AGROW>
            end
            clipboard('copy', txt);
        end
        %

        function ax = layout(obj, kind, nR, nC)
            % the plot grid for kind 'ev' (nR rows of trace panels + the AUC column) or 'sess' (4 rows). The same
            % layout as last time is reused, its plots emptied; another one is built.
            key = sprintf('%s|%d|%d', kind, nR, nC);
            % SV, December 3, 2026: I changed
            % if ~isempty(obj.Lay) && strcmp(obj.Lay.key, key) && all(isvalid(obj.Lay.ax(:))) && isvalid(obj.Lay.gl)
            % to this (+ the row labels, Sam's icon and the row's name, in a first column of the events grid):
            if ~isempty(obj.Lay) && strcmp(obj.Lay.key, key) && all(isvalid(obj.Lay.ax(:))) && isvalid(obj.Lay.gl) ...
                    && all(isvalid(obj.Lay.lab))
            %
                ax = obj.Lay.ax;
                for a = ax(:)'
                    cla(a); title(a, ''); xlabel(a, ''); ylabel(a, '');
                    a.ButtonDownFcn = ''; a.YDir = 'normal'; a.XTickMode = 'auto'; a.XTickLabelMode = 'auto';
                    a.YTickMode = 'auto'; a.YTickLabelMode = 'auto';
                    hold(a, 'on');
                end
                obj.fitDays();                           % SV, December 4, 2026: I added (a new trace window)
                return;
            end
            delete(obj.U.plotArea.Children);
            % SV, December 5, 2026: I added (the TMS Whole session: a row for each session, its trace over the whole
            % session and its 2-min-bin AUCs to the right, like the events' AUC column; the head as for events)
            lc = 0; lab = gobjects(1, 0);
            % SV, December 7, 2026: I changed
            % if strcmp(kind, 'tmsw')
            % to this (+ 'tmsb', TMS Binned and First 10 trains, 1.4.0: a row for each session; nC = its panels + 2,
            % the panels in a grid on the left, the two windows' summaries stacked in a column on the right):
            if strcmp(kind, 'tmsb')
                gl = uigridlayout(obj.U.plotArea, [nR + 1, 2], 'Padding', [4 2 4 4], 'RowSpacing', 6, 'ColumnSpacing', 14);
                gl.RowHeight = [{18}, repmat({'1x'}, 1, nR)];
                gl.ColumnWidth = {'1x', obj.TmsSetsSumWidth};
                head = uigridlayout(gl, [1 3], 'Padding', 0, 'ColumnSpacing', 12);
                head.Layout.Row = 1; head.Layout.Column = [1 2];
            elseif strcmp(kind, 'tmsw')
            %
                gl = uigridlayout(obj.U.plotArea, [nR + 1, 2], 'Padding', [4 2 4 4], 'RowSpacing', 6, 'ColumnSpacing', 10);
                gl.RowHeight = [{18}, repmat({'1x'}, 1, nR)];
                % SV, December 7, 2026: I changed
                % gl.ColumnWidth = {'1x', 340};
                % to this (one column = First 10 trains' trace alone):
                if nC == 1, gl.ColumnWidth = {'1x', 0}; else, gl.ColumnWidth = {'1x', 340}; end
                %
                head = uigridlayout(gl, [1 3], 'Padding', 0, 'ColumnSpacing', 12);
                head.Layout.Row = 1; head.Layout.Column = [1 2];
            elseif strcmp(kind, 'sess')
            %
                gl = uigridlayout(obj.U.plotArea, [5 1], 'Padding', [4 4 4 4], 'RowSpacing', 6);
                gl.RowHeight = {18, '2x', '1x', '2x', '1x'};
                head = uilabel(gl, 'Text', '', 'FontColor', [0.25 0.25 0.25]);
            % SV, December 3, 2026: I changed
            % else
            %     gl = uigridlayout(obj.U.plotArea, [nR + 1, nC], 'Padding', [4 2 4 4], 'RowSpacing', 6, ...
            %         'ColumnSpacing', 6);
            %     gl.RowHeight = [{18}, repmat({'1x'}, 1, nR)];
            %     gl.ColumnWidth = [repmat({'1x'}, 1, nC - 1), {max(240, 70 * (nC - 1))}];
            %     head = uigridlayout(gl, [1 3], 'Padding', 0, 'ColumnSpacing', 12);
            %     head.Layout.Row = 1; head.Layout.Column = [1 nC];
            % end
            % ax = gobjects(nR, nC);
            % for r = 1:nR
            %     for c = 1:nC
            %         ax(r, c) = mkAx(gl, r + 1, c);
            %         hold(ax(r, c), 'on');
            %     end
            % end
            % obj.Lay = struct('key', key, 'gl', gl, 'head', head, 'ax', ax);
            % to this (a first column for the row labels: Sam's epoch icon above the row's name, as the Behavior
            % view's rows; Sam, 2026-12-03, "include the logo icons that match the behavior"):
                lc = 0; lab = gobjects(1, 0);
            % SV, December 4, 2026: I changed
            % else
            %     gl = uigridlayout(obj.U.plotArea, [nR + 1, nC + 1], 'Padding', [4 2 4 4], 'RowSpacing', 6, ...
            %         'ColumnSpacing', 6);
            %     gl.RowHeight = [{18}, repmat({'1x'}, 1, nR)];
            %     gl.ColumnWidth = [{obj.LabelWidth}, repmat({'1x'}, 1, nC - 1), {max(240, 70 * (nC - 1))}];
            %     head = uigridlayout(gl, [1 3], 'Padding', 0, 'ColumnSpacing', 12);
            %     head.Layout.Row = 1; head.Layout.Column = [1 nC + 1];
            %     lc = 1; lab = gobjects(1, nR);
            %     for r = 1:nR
            %         lab(r) = uigridlayout(gl, [2 1], 'Padding', [0 4 0 0], 'RowSpacing', 4);
            %         lab(r).RowHeight = {obj.IconSize, '1x'};
            %         lab(r).Layout.Row = r + 1; lab(r).Layout.Column = 1;
            %     end
            % end
            % ax = gobjects(nR, nC);
            % for r = 1:nR
            %     for c = 1:nC
            %         ax(r, c) = mkAx(gl, r + 1, c + lc);
            %         hold(ax(r, c), 'on');
            %     end
            % end
            % obj.Lay = struct('key', key, 'gl', gl, 'head', head, 'ax', ax, 'lab', lab);
            % to this (Sam, 2026-12-04: "show all these plots at the same scale as i can see them now for habD1-3, but
            % have to scroll horizontally", "leave the summary bar chart on the right as-is": the day panels sit in
            % their own scrolling grid, tr, between the row labels and the AUC column; fitDays sets their widths):
            else
                gl = uigridlayout(obj.U.plotArea, [nR + 1, 3], 'Padding', [4 2 4 4], 'RowSpacing', 6, ...
                    'ColumnSpacing', 6);
                gl.RowHeight = [{18}, repmat({'1x'}, 1, nR)];
                gl.ColumnWidth = {obj.LabelWidth, '1x', max(240, 70 * (nC - 1))};
                if strcmp(kind, 'evt'), gl.ColumnWidth{3} = 0; end   % SV, December 7, 2026: I added (AUCs beside each session)
                head = uigridlayout(gl, [1 3], 'Padding', 0, 'ColumnSpacing', 12);
                head.Layout.Row = 1; head.Layout.Column = [1 3];
                lc = 1; lab = gobjects(1, nR);
                for r = 1:nR
                    lab(r) = uigridlayout(gl, [2 1], 'Padding', [0 4 0 0], 'RowSpacing', 4);
                    lab(r).RowHeight = {obj.IconSize, '1x'};
                    lab(r).Layout.Row = r + 1; lab(r).Layout.Column = 1;
                end
            end
            ax = gobjects(nR, nC);
            tr = [];
            % SV, December 7, 2026: I added (1.4.0, 'tmsb': ax(r, 1:nC - 2) the panels, ax(r, nC - 1:nC) the summaries;
            % no tr, so fitDays leaves it alone)
            if strcmp(kind, 'tmsb')
                nS = nC - 2;
                pg = uigridlayout(gl, [nR, nS], 'Padding', 0, 'RowSpacing', 6, 'ColumnSpacing', 4);
                pg.Layout.Row = unique([2 nR + 1]); pg.Layout.Column = 1;
                sg = uigridlayout(gl, [2 * nR, 1], 'Padding', 0, 'RowSpacing', 10);
                sg.Layout.Row = unique([2 nR + 1]); sg.Layout.Column = 2;
                for r = 1:nR
                    for c = 1:nS, ax(r, c) = mkAx(pg, r, c); end
                    ax(r, nS + 1) = mkAx(sg, 2 * r - 1, 1);
                    ax(r, nS + 2) = mkAx(sg, 2 * r, 1);
                end
                for a = ax(:)', hold(a, 'on'); end
            elseif any(strcmp(kind, {'sess', 'tmsw'}))
            %
            % SV, December 5, 2026: I changed (was strcmp(kind, 'sess'))
                for r = 1:nR
                    for c = 1:nC
                        ax(r, c) = mkAx(gl, r + 1, c + lc);
                        hold(ax(r, c), 'on');
                    end
                end
            % SV, December 7, 2026: I added (TMS train, 'evt': nC = 2 x the sessions; in the scrolling grid each
            % session's trace, then its own AUC panel, Sam's "the session 10 plot could be just to the right of the AUC
            % plot for session one with its own AUC for session ten"; ax(:, 1:nD) the traces, ax(:, nD + 1:end) the AUCs)
            elseif strcmp(kind, 'evt')
                nD = nC / 2;
                tr = uigridlayout(gl, [nR, nC], 'Padding', 0, 'RowSpacing', 6, 'ColumnSpacing', 6, 'Scrollable', 'on');
                tr.Layout.Row = unique([2 nR + 1]); tr.Layout.Column = 2;
                tr.RowHeight = repmat({'1x'}, 1, nR);
                for r = 1:nR
                    for d = 1:nD
                        ax(r, d) = mkAx(tr, r, 2 * d - 1);
                        ax(r, nD + d) = mkAx(tr, r, 2 * d);
                        hold(ax(r, d), 'on'); hold(ax(r, nD + d), 'on');
                    end
                end
            %
            else
                tr = uigridlayout(gl, [nR, nC - 1], 'Padding', 0, 'RowSpacing', 6, 'ColumnSpacing', 6, ...
                    'Scrollable', 'on');
                tr.Layout.Row = unique([2 nR + 1]); tr.Layout.Column = 2;   % (one row: 2, not [2 2])
                tr.RowHeight = repmat({'1x'}, 1, nR);
                for r = 1:nR
                    for c = 1:nC - 1
                        ax(r, c) = mkAx(tr, r, c);
                        hold(ax(r, c), 'on');
                    end
                    ax(r, nC) = mkAx(gl, r + 1, 3);
                    hold(ax(r, nC), 'on');
                end
            end
            obj.Lay = struct('key', key, 'gl', gl, 'head', head, 'ax', ax, 'lab', lab, 'tr', tr);
            obj.fitDays();
            %
        end

        % SV, December 4, 2026: I added the two methods below (the day panels scroll when they don't fit)
        function fitDays(obj)
            % the day panels fill the width, or, when they would be narrower than MinDayWidth, keep that width and
            % scroll left to right (the row labels and the AUC column stay put)
            if isempty(obj.Lay) || ~isfield(obj.Lay, 'tr') || isempty(obj.Lay.tr) || ~isvalid(obj.Lay.tr), return; end
            % SV, December 7, 2026: I added (TMS train: each session's trace, then its AUC panel, TMS_AUC_W wide)
            if startsWith(obj.Lay.key, 'evt')
                nD = size(obj.Lay.ax, 2) / 2;
                avail = obj.U.plotArea.Position(3) - 8 - obj.LabelWidth - 2 * 6;
                secs = 10;
                if ~isempty(obj.Res), secs = obj.Res.w.pre + obj.Res.w.post; end
                minW = round(obj.MinPxPerSecond * secs) + obj.DayAxisMargin;
                trW = {'1x'};
                if nD * (minW + obj.TmsAucWidth) + (2 * nD - 1) * 6 > 1.03 * avail, trW = {minW}; end
                obj.Lay.tr.ColumnWidth = repmat([trW, {obj.TmsAucWidth}], 1, nD);
                return;
            end
            %
            nD = size(obj.Lay.ax, 2) - 1;
            pw = obj.U.plotArea.Position(3);
            avail = pw - 8 - obj.LabelWidth - obj.Lay.gl.ColumnWidth{3} - 2 * 6;
            secs = 40;                                   % (Sam's -10 to 30 s when nothing is calculated)
            if ~isempty(obj.Res), secs = obj.Res.w.pre + obj.Res.w.post; end
            minW = round(obj.MinPxPerSecond * secs) + obj.DayAxisMargin;
            % (3% slack: Sam's own HabD1-3 picture, 3 days at about 423 px, sits right at the limit and must not scroll)
            if nD * minW + (nD - 1) * 6 > 1.03 * avail
                obj.Lay.tr.ColumnWidth = repmat({minW}, 1, nD);
            else
                obj.Lay.tr.ColumnWidth = repmat({'1x'}, 1, nD);
            end
        end

        function onPlotResize(obj)
            obj.fitDays();
            obj.placeSilent();
            % SV, December 7, 2026: I added (the strips are sized in pixels, so they are placed again)
            if ~isempty(obj.Res) && isempty(obj.TmsW) && isempty(obj.Sess) && ~isempty(obj.Lay) && isfield(obj.Lay, 'ax') && ...
                    all(isvalid(obj.Lay.ax(:))) && size(obj.Lay.ax, 2) > numel(obj.Res.days)
                placeStripWords(obj.Lay.ax(:, 1:numel(obj.Res.days)), obj.Res.w, true);
            end
            if ~isempty(obj.TmsW) && ~isempty(obj.Lay) && isfield(obj.Lay, 'ax') && all(isvalid(obj.Lay.ax(:)))
                % SV, December 7, 2026: I changed
                % wholeStrips(obj.Lay.ax(:, 1), obj.TmsW.blWin / 60, true);   % (TMS Whole session's strips too)
                % to this (First 10 trains in s):
                wholeStrips(obj.Lay.ax(:, 1), obj.TmsW.blWin / obj.TmsW.xDiv, true);
                %
            end
            % SV, December 10, 2026: I added (the pulse lines of First 10 trains and TMS train binned, in pixels too)
            if (~isempty(obj.TmsB) || (~isempty(obj.TmsW) && obj.TmsW.first10)) && ~isempty(obj.Lay) && ...
                    isfield(obj.Lay, 'ax') && all(isvalid(obj.Lay.ax(:)))
                placePulses(obj.Lay.ax);                 % (the panels without pulses are left alone)
            end
            %
            %
        end
        %

        % SV, December 3, 2026: I added the three methods below (Sam's epoch icon on each row, on screen and on the page)
        function fillLabels(obj, r)
            % the label column: each row's icon (fphot.row_icon, in the Behavior view's icon colour) above its name
            for s = 1:numel(obj.Lay.lab)
                g = obj.Lay.lab(s);
                delete(g.Children);
                % SV, December 4, 2026: I changed
                % f = fphot.row_icon(r.item.id, s, obj.iconColour());
                % to this (each row's own icon, Hab only has the platform's and the reward area's):
                f = rowIconFor(r, s, obj.iconColour());
                %
                if ~isempty(f)
                    im = uiimage(g, 'ImageSource', f, 'ScaleMethod', 'fit', 'HorizontalAlignment', 'left');
                    im.Layout.Row = 1;
                end
                t = uilabel(g, 'Text', r.sides{s}, 'FontWeight', 'bold', 'FontSize', 12, 'VerticalAlignment', 'top');
                try t.WordWrap = 'on'; catch, end
                t.Layout.Row = 2;
            end
        end

        function printLabels(obj, f, firstAx)
            % the same labels on the saved page: the icon (a picture; swap in the .svg from Graphics in Illustrator)
            % and the row's name, in the margin left of each row's first panel
            r = obj.Res;
            drawnow;
            fp = getpixelposition(f);
            ov = axes(f, 'Units', 'pixels', 'Position', [0 0 fp(3:4)], 'Visible', 'off', 'XLim', [0 fp(3)], ...
                'YLim', [0 fp(4)], 'HitTest', 'off');
            sz = obj.IconSize;
            for s = 1:numel(firstAx)
                p = getpixelposition(firstAx(s), true);
                top = p(2) + p(4);
                x = 10;
                % SV, December 4, 2026: I changed
                % ic = fphot.row_icon(r.item.id, s, obj.iconColour());
                % to this (each row's own icon):
                ic = rowIconFor(r, s, obj.iconColour());
                %
                if ~isempty(ic)
                    [im, ~, al] = imread(ic);
                    ia = axes(f, 'Units', 'pixels', 'Position', [x, top - sz, sz, sz]);
                    image(ia, im, 'AlphaData', double(al) / 255);
                    axis(ia, 'image', 'off');
                    top = top - sz - 6;
                end
                text(ov, x, top, wrapWords(r.sides{s}, 15), 'FontWeight', 'bold', 'FontSize', 9, ...
                    'VerticalAlignment', 'top', 'Interpreter', 'none');
            end
        end

        function c = iconColour(obj)
            % the Behavior view's Icon colour (a palette name); '' (the brown originals) from an older shell
            c = '';
            if isfield(obj.Host, 'iconColour'), c = obj.Host.iconColour(); end
        end
        %

        % SV, December 4, 2026: I added the two functions below
        function tf = hostSilent(obj)
            % the Days panel's "Silent tones during habituation" box (false from an older shell: rows as before)
            tf = isfield(obj.Host, 'silentHab') && logical(obj.Host.silentHab());
        end

        function m = hostHighlight(obj)
            % the mouse clicked in the Mice panel ('' = none, or from an older shell)
            m = '';
            if isfield(obj.Host, 'highlight'), m = char(obj.Host.highlight()); end
        end
        %

        % SV, December 3, 2026: I added the methods below (Sam's Y axis boxes, kept like the Behavior view's Y max)
        function y = yFor(obj, id)
            % [min max] for an event (NaN = automatic)
            obj.loadY();
            y = [NaN NaN];
            if isKey(obj.YLim, id), y = obj.YLim(id); end
        end

        function loadY(obj)
            % read SettingsDir\phot_y_axis.json once (again if the settings folder changed, as the checks do)
            f = obj.yFile();
            if isa(obj.YLim, 'containers.Map') && isequal(f, obj.YFrom), return; end
            obj.YFrom = f;
            obj.YLim = containers.Map();
            if isempty(f) || ~isfile(f), return; end
            try
                s = jsondecode(fileread(f));
                for fn = fieldnames(s)'
                    v = s.(fn{1});
                    if isnumeric(v) && numel(v) == 2, obj.YLim(fn{1}) = double(v(:))'; end
                end
            catch e
                obj.Host.say(sprintf('Plot: could not read %s (%s); Y axis automatic', f, e.message));
            end
        end

        function saveY(obj)
            f = obj.yFile();
            if isempty(f), return; end
            try
                s = struct();
                for k = keys(obj.YLim), s.(k{1}) = obj.YLim(k{1}); end
                d = fileparts(f);
                if ~isfolder(d), mkdir(d); end
                fid = fopen(f, 'w');
                fprintf(fid, '%s', jsonencode(s));
                fclose(fid);
            catch e
                obj.Host.say(sprintf('Plot: Y axis not saved (%s)', e.message));
            end
        end

        function f = yFile(obj)
            f = '';
            if isfield(obj.Host, 'settingsDir'), f = fullfile(obj.Host.settingsDir(), 'phot_y_axis.json'); end
        end

        function syncY(obj)
            % the boxes show the event's Y axis (empty = automatic)
            y = obj.yFor(obj.EventId);
            t = {'', ''};
            for k = 1:2
                if isfinite(y(k)), t{k} = num2str(y(k)); end
            end
            obj.U.yMin.Value = t{1};
            obj.U.yMax.Value = t{2};
        end
        %

        % SV, December 3, 2026: I added the methods below (Sam: "drag the baseline period around on the actual plot
        % to see how the plot gets recalculated. and also drag the AUC period around", his pick A: the band follows
        % the mouse, the plot is calculated again when it is let go; and the muted speaker on Hab days' tone lines)
        function startDrag(obj, a, kind)
            % a press on a band: move it, or stretch it when the press is within 7 pixels of an edge
            if obj.Busy || isempty(obj.Res) || ~isempty(obj.Drag), return; end
            if ~strcmp(obj.EventId, obj.Res.item.id)
                obj.Host.status('Calculate first: the plot shown is not the event picked on the left.');
                return;
            end
            f = ancestor(a, 'figure');
            w = obj.Res.w;
            x = a.CurrentPoint(1, 1);
            ip = a.InnerPosition;
            tol = 7 * diff(a.XLim) / max(ip(3), 1);
            win = w.(kind);
            mode = 0;
            if abs(x - win(1)) <= tol, mode = 1; elseif abs(x - win(2)) <= tol, mode = 2; end
            names = struct('base', 'baseline', 'auc', 'AUC', 'auc2', 'AUC 2');   % SV, December 5, 2026: I changed (+ auc2)
            tg = text(a, mean(win), a.YLim(2), '', 'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', ...
                'FontWeight', 'bold', 'FontSize', 9, 'Color', 'w', 'BackgroundColor', [0.16 0.16 0.16], 'Margin', 3, ...
                'HitTest', 'off', 'PickableParts', 'none');
            set(findobj(a, 'Tag', 'fphotGrip'), 'Visible', 'off');
            % SV, December 4, 2026: I changed
            % obj.Drag = struct('ax', a, 'fig', f, 'kind', kind, 'name', names.(kind), 'mode', mode, 'x0', x, ...
            %     'win0', win, 'win', win, 'band', findobj(a, 'Tag', ['fphotBand_' kind]), 'tag', tg, ...
            %     'lim', [-w.pre w.post], 'motion', {f.WindowButtonMotionFcn}, 'up', {f.WindowButtonUpFcn});
            % to this (the thin strip drawn and its click area move together):
            bandObjs = [findobj(a, 'Tag', ['fphotBand_' kind]); findobj(a, 'Tag', ['fphotStrip_' kind])];
            obj.Drag = struct('ax', a, 'fig', f, 'kind', kind, 'name', names.(kind), 'mode', mode, 'x0', x, ...
                'win0', win, 'win', win, 'band', bandObjs, 'tag', tg, ...
                'lim', [-w.pre w.post], 'motion', {f.WindowButtonMotionFcn}, 'up', {f.WindowButtonUpFcn});
            %
            obj.showDragTag();
            f.WindowButtonMotionFcn = @(~, ~) obj.dragMove();
            f.WindowButtonUpFcn = @(~, ~) obj.dragEnd();
            p = {'fleur', 'left', 'right'};
            try f.Pointer = p{mode + 1}; catch, end
        end

        function dragMove(obj)
            D = obj.Drag;
            if isempty(D) || ~isvalid(D.ax), return; end
            obj.Drag.win = fphot.drag_window(D.win0, D.ax.CurrentPoint(1, 1) - D.x0, D.mode, D.lim);
            set(D.band, 'XData', obj.Drag.win([1 2 2 1]));
            obj.showDragTag();
        end

        function showDragTag(obj)
            D = obj.Drag;
            if ~isvalid(D.tag), return; end
            D.tag.Position(1) = mean(D.win);
            D.tag.String = sprintf('%s  %g to %g s', D.name, D.win(1), D.win(2));
        end

        function dragEnd(obj)
            D = obj.Drag;
            obj.Drag = [];
            if isempty(D), return; end
            if isvalid(D.fig)
                D.fig.WindowButtonMotionFcn = D.motion;
                D.fig.WindowButtonUpFcn = D.up;
                try D.fig.Pointer = 'arrow'; catch, end
            end
            if isvalid(D.tag), delete(D.tag); end
            if isequal(D.win, D.win0)
                if isvalid(D.ax), set(findobj(D.ax, 'Tag', 'fphotGrip'), 'Visible', 'on'); end
                return;
            end
            obj.dragBand(D.kind, D.win);
        end

        function placeSilent(obj)
            % Sam's muted speaker (icon 7) at the top of every Hab panel's tone line. It is sized in pixels, so it
            % is placed again whenever the plots change size (the plot area's SizeChangedFcn)
            if isempty(obj.Res) || isempty(obj.Lay) || ~isfield(obj.Lay, 'ax') || ~all(isvalid(obj.Lay.ax(:))), return; end
            r = obj.Res;
            days = find(cellfun(@(d) silentTone(d, r.item), r.days));
            if isempty(days), return; end
            ic = fphot.row_icon('silent', 1, obj.iconColour());
            if isempty(ic), return; end
            drawnow;                                     % (the panels' sizes in pixels)
            for d = days
                for s = 1:size(obj.Lay.ax, 1), silentMark(obj.Lay.ax(s, d), ic, 20); end
            end
        end
        %

        function drawEvents(obj, mk, forPrint)
            r = obj.Res;
            nR = numel(r.sides); nD = numel(r.days);
            w = r.w;
            % pass 1: each group's mean, SEM and mice per panel, and one y range for every trace panel (Sam's report
            % matches the y span across panels)
            G = cell(nR, nD);
            yl = [Inf -Inf];
            for s = 1:nR
                for d = 1:nD
                    C = r.cell{s, d};
                    if isempty(C), continue; end
                    for g = 1:numel(r.groups)
                        Cg = C(strcmp({C.group}, r.groups{g}));
                        if isempty(Cg), continue; end
                        n = min(cellfun(@numel, {Cg.trace}));
                        T = cell2mat(cellfun(@(v) v(1:n), {Cg.trace}', 'UniformOutput', false));
                        % SV, December 4, 2026: I changed
                        % q = struct('g', g, 'x', linspace(-w.pre, w.post, n), 'm', mean(T, 1, 'omitnan'), 'se', [], 'T', T);
                        % to this (+ each row's mouse, for the highlight):
                        q = struct('g', g, 'x', linspace(-w.pre, w.post, n), 'm', mean(T, 1, 'omitnan'), 'se', [], ...
                            'T', T, 'mice', {{Cg.mouse}});
                        %
                        if size(T, 1) > 1, q.se = std(T, 0, 1, 'omitnan') / sqrt(size(T, 1)); end
                        lo = q.m; hi = q.m;
                        if ~isempty(q.se), lo = q.m - q.se; hi = q.m + q.se; end
                        if obj.ShowMice, lo = min(lo, min(T, [], 1)); hi = max(hi, max(T, [], 1)); end
                        yl = [min(yl(1), min(lo)), max(yl(2), max(hi))];
                        if isempty(G{s, d}), G{s, d} = q; else, G{s, d}(end + 1) = q; end
                    end
                end
            end
            if ~all(isfinite(yl)), yl = [-1 1]; end
            % SV, December 4, 2026: I changed
            % yl = yl + [-0.05 0.08] * max(diff(yl), 1);
            % to this (room under the traces for the baseline and AUC strips, below; the thin strips need less):
            % SV, December 7, 2026: I changed
            % yl = yl + [-0.09 0.08] * max(diff(yl), 1);
            % to this (more room with AUC 2's second lane, TMS train):
            yl = yl + [-0.09 - 0.05 * hasAuc2(r), 0.08] * max(diff(yl), 1);
            %
            %
            % SV, December 3, 2026: I added (Sam's Y axis boxes: an end that is set is used, the other stays automatic;
            % the AUC column keeps its own scale, z*s)
            yu = obj.yFor(r.item.id);
            ya = yl;
            if isfinite(yu(1)), yl(1) = yu(1); end
            if isfinite(yu(2)), yl(2) = yu(2); end
            if yl(2) <= yl(1), yl = ya; end
            %
            % SV, December 4, 2026: I added (the mouse clicked in the Mice panel, '' = none)
            hl = obj.hostHighlight();
            %
            % pass 2: the bands first (behind), then the traces
            for s = 1:nR
                for d = 1:nD
                    a = mk(s, d);
                    hold(a, 'on');
                    % SV, December 3, 2026: I changed
                    % patch(a, w.base([1 2 2 1]), yl([1 1 2 2]), [0.86 0.86 0.86], 'EdgeColor', 'none', 'HitTest', 'off');
                    % patch(a, w.auc([1 2 2 1]), yl([1 1 2 2]), [0.86 0.91 0.96], 'EdgeColor', 'none', 'HitTest', 'off');
                    % plot(a, [0 0], yl, '--', 'Color', [0.45 0.45 0.45], 'HitTest', 'off');
                    % if ~forPrint, a.ButtonDownFcn = @(~, ~) obj.showTrials(s, d); end
                    % if isempty(G{s, d})
                    %     text(a, 0.5, 0.5, 'no trials', 'Units', 'normalized', 'HorizontalAlignment', 'center', ...
                    %         'Color', [0.5 0.5 0.5], 'HitTest', 'off');
                    % end
                    % ... and every trace drawn with 'HitTest', 'off'
                    % to this. Sam, 2026-12-03:
                    % - "drag the baseline period around on the actual plot to see how the plot gets recalculated. and
                    %   also drag the AUC period around" (his pick A, recalculate when the band is let go): on screen
                    %   the bands take the clicks (startDrag) and everything drawn over them lets clicks through
                    %   (PickableParts 'none'); a grip marks each band edge.
                    % - "tones don't play for habituation days": on a Hab day a tone's line is dotted, with his muted
                    %   speaker at its top (placeSilent; "instead of the text saying silent tone time, you could find
                    %   the icon that has the speaker muted").
                    % - "a button that opens those": a click on a panel no longer opens the trials (Trials button).
                    band = {'HitTest', 'off'};
                    through = {'HitTest', 'off'};
                    if ~forPrint
                        through = {'HitTest', 'off', 'PickableParts', 'none'};
                        band = {'HitTest', 'on', 'PickableParts', 'visible'};
                    end
                    % SV, December 4, 2026: I changed
                    % hb = patch(a, w.base([1 2 2 1]), yl([1 1 2 2]), [0.86 0.86 0.86], 'EdgeColor', 'none', band{:}, ...
                    %     'Tag', 'fphotBand_base');
                    % ha = patch(a, w.auc([1 2 2 1]), yl([1 1 2 2]), [0.86 0.91 0.96], 'EdgeColor', 'none', band{:}, ...
                    %     'Tag', 'fphotBand_auc');
                    % to this (Sam, 2026-12-04: "i dont think i like that the baseline windows and the AUC windows cover
                    % so much of the plot and data. it would be better if they were rectangles like that red rectangle
                    % i drew", a strip along the bottom about 6% of the panel high; still dragged the same way):
                    % (then "make the bars even thinner. like 75% thinner": the strip drawn is 1.5% high, and on
                    % screen a see-through patch 7% high over it takes the clicks)
                    ys = stripY(yl);
                    % SV, December 7, 2026: I changed
                    % patch(a, w.base([1 2 2 1]), ys([1 1 2 2]), [0.62 0.62 0.62], 'EdgeColor', 'none', ...
                    %     'HitTest', 'off', 'PickableParts', 'none', 'Tag', 'fphotStrip_base');
                    % patch(a, w.auc([1 2 2 1]), ys([1 1 2 2]), [0.45 0.63 0.83], 'EdgeColor', 'none', ...
                    %     'HitTest', 'off', 'PickableParts', 'none', 'Tag', 'fphotStrip_auc');
                    % to this (a shade darker, for the white words inside them; their height and lane are set in
                    % pixels by stripWords once the panel has its size):
                    patch(a, w.base([1 2 2 1]), ys([1 1 2 2]), STRIP_GREY, 'EdgeColor', 'none', ...
                        'HitTest', 'off', 'PickableParts', 'none', 'Tag', 'fphotStrip_base');
                    patch(a, w.auc([1 2 2 1]), ys([1 1 2 2]), STRIP_AUC, 'EdgeColor', 'none', ...
                        'HitTest', 'off', 'PickableParts', 'none', 'Tag', 'fphotStrip_auc');
                    %
                    hy = hitY(yl);
                    if forPrint, hy = ys; end
                    hb = patch(a, w.base([1 2 2 1]), hy([1 1 2 2]), 'w', 'FaceColor', 'none', 'EdgeColor', 'none', ...
                        band{:}, 'Tag', 'fphotBand_base');
                    ha = patch(a, w.auc([1 2 2 1]), hy([1 1 2 2]), 'w', 'FaceColor', 'none', 'EdgeColor', 'none', ...
                        band{:}, 'Tag', 'fphotBand_auc');
                    if ~forPrint, set([hb ha], 'PickableParts', 'all'); end
                    %
                    if ~forPrint
                        hb.ButtonDownFcn = @(~, ~) obj.startDrag(a, 'base');
                        ha.ButtonDownFcn = @(~, ~) obj.startDrag(a, 'auc');
                    end
                    % SV, December 5, 2026: I added (TMS train: the AUC 2 strip, dragged the same way, and the TMS
                    % pulses as ticks along the top, as v8 marked them under its traces; every pulse time of every
                    % train, pooled, so the marks show what the TTL line recorded, not an ideal protocol)
                    if hasAuc2(r)
                        patch(a, w.auc2([1 2 2 1]), ys([1 1 2 2]), AUC2_BLUE, 'EdgeColor', 'none', ...
                            'HitTest', 'off', 'PickableParts', 'none', 'Tag', 'fphotStrip_auc2');
                        hc = patch(a, w.auc2([1 2 2 1]), hy([1 1 2 2]), 'w', 'FaceColor', 'none', ...
                            'EdgeColor', 'none', band{:}, 'Tag', 'fphotBand_auc2');
                        if ~forPrint
                            set(hc, 'PickableParts', 'all');
                            hc.ButtonDownFcn = @(~, ~) obj.startDrag(a, 'auc2');
                        end
                    end
                    if isfield(r, 'pulses') && ~isempty(r.pulses)
                        R = diff(yl); p = r.pulses(:)';
                        plot(a, reshape([p; p; NaN(size(p))], 1, []), ...
                            reshape(repmat([yl(2) - 0.045 * R; yl(2) - 0.01 * R; NaN], 1, numel(p)), 1, []), ...
                            'Color', TMS_PULSE, 'LineWidth', 0.75, 'Tag', 'fphotPulses', through{:});
                        text(a, max(p), yl(2) - 0.028 * R, '  TMS', 'Color', TMS_PULSE, 'FontSize', 8, ...
                            'VerticalAlignment', 'middle', through{:});
                    end
                    %
                    if silentTone(r.days{d}, r.item)
                        plot(a, [0 0], yl, ':', 'Color', [0.45 0.45 0.45], 'LineWidth', 1, through{:});
                    else
                        plot(a, [0 0], yl, '--', 'Color', [0.45 0.45 0.45], through{:});
                    end
                    % SV, December 16, 2026: I added (Sam: "for the shocked avoided plots, we need to be more clear
                    % about tone onset and shock", with his old slide: the tone's line named, and the shock's own two
                    % dashed lines named, taken from the day's cs_dur and us_dur)
                    markEvents(a, r, d, yl, w, through);
                    %
                    if isempty(G{s, d})
                        text(a, 0.5, 0.5, 'no trials', 'Units', 'normalized', 'HorizontalAlignment', 'center', ...
                            'Color', [0.5 0.5 0.5], through{:});
                    end
                    nMax = obj.ThinScreen;
                    if forPrint, nMax = obj.ThinPrint; end
                    for q = G{s, d}
                        col = r.colours(q.g, :);
                        % SV, December 4, 2026: I changed
                        % if obj.ShowMice
                        %     light = col + (1 - col) * 0.6;          % (no see-through lines: the PDF keeps them)
                        %     for i = 1:size(q.T, 1)
                        %         [xx, yy] = thinMinMax(q.x, q.T(i, :), nMax);
                        %         plot(a, xx, yy, 'Color', light, 'LineWidth', 0.5, through{:});
                        %     end
                        % end
                        % to this (the mouse clicked in the Mice panel: orange, thicker, named, drawn over the others,
                        % even with Show each mouse off; the others light grey, as in the Behavior view):
                        light = col + (1 - col) * 0.6;              % (no see-through lines: the PDF keeps them)
                        if ~isempty(hl), light = [0.769 0.769 0.769]; end
                        for i = 1:size(q.T, 1)
                            if ~obj.ShowMice || strcmp(q.mice{i}, hl), continue; end
                            [xx, yy] = thinMinMax(q.x, q.T(i, :), nMax);
                            plot(a, xx, yy, 'Color', light, 'LineWidth', 0.5, through{:});
                        end
                        %
                        if ~isempty(q.se)
                            [xb, lo, hi] = thinBand(q.x, q.m - q.se, q.m + q.se, nMax);
                            fill(a, [xb fliplr(xb)], [hi, fliplr(lo)], col, 'FaceAlpha', 0.2, ...
                                'EdgeColor', 'none', through{:});
                        end
                        [xx, yy] = thinMinMax(q.x, q.m, nMax);
                        plot(a, xx, yy, 'Color', col, 'LineWidth', 1.2, through{:});
                    end
                    % SV, December 4, 2026: I added (the clicked mouse on top of everything, named at its line's end)
                    for q = G{s, d}
                        i = find(strcmp(q.mice, hl), 1);
                        if isempty(i), continue; end
                        [xx, yy] = thinMinMax(q.x, q.T(i, :), nMax);
                        plot(a, xx, yy, 'Color', HL_ORANGE, 'LineWidth', 1.6, 'Tag', 'fphotHighlight', through{:});
                        text(a, q.x(end), q.T(i, end), [hl ' '], 'Color', HL_ORANGE, 'FontWeight', 'bold', ...
                            'FontSize', 9, 'HorizontalAlignment', 'right', 'VerticalAlignment', 'bottom', ...
                            'Interpreter', 'none', through{:});
                    end
                    %
                    if ~forPrint, grips(a, w, yl); end
                    % (the words "baseline" and "AUC" are put on after drawing, when the panels have their size:
                    % placeStripWords)
                    %
                    xlim(a, [-w.pre w.post]); ylim(a, yl);
                    if s == 1, title(a, dayTitle(r.days{d}, r.item), 'FontWeight', 'normal', 'FontSize', 10, 'Interpreter', 'none'); end
                    % SV, December 3, 2026: I changed
                    % if d == 1, ylabel(a, {r.sides{s}, 'z'}, 'FontSize', 10, 'Interpreter', 'none'); end
                    % to this (the row's name now sits under its icon, left of the row):
                    if d == 1, ylabel(a, 'z', 'FontSize', 10); end
                    %
                    % SV, December 5, 2026: I changed
                    % if s == nR, xlabel(a, 's from the event', 'FontSize', 9); end
                    % to this (TMS train: from the train's start):
                    if s == nR && isfield(r, 'isTms')
                        xlabel(a, 's from the train''s start', 'FontSize', 9);
                    elseif s == nR
                        xlabel(a, 's from the event', 'FontSize', 9);
                    end
                    %
                    a.FontSize = 9; a.TickDir = 'out'; box(a, 'off');
                end
            end
            % AUC across days (one y range for every row, like the traces)
            % SV, December 5, 2026: I changed the AUC column (lines below) to this: with an AUC 2 (TMS train) the
            % column holds both windows side by side, each with its sessions, and a thin line joins each mouse's dots
            % across the sessions (v8's paired First -> Tenth lines). Without one, the same column as before
            % SV, December 7, 2026: I added (TMS train, Sam: "the session 10 plot could be just to the right of the AUC
            % plot for session one with its own AUC for session ten": each session's AUC and AUC 2 in its own panel,
            % mk(s, nD + d), right after its trace; bars and dots by group as before, the rank-sum of TMS vs Sham for
            % each window above it, one y range for every AUC panel. The lines joining a mouse's sessions need both
            % sessions in one panel, so they are left out)
            if isfield(r, 'isTms')
                nW = 1 + hasAuc2(r);
                nG = numel(r.groups);
                bw = 0.8 / max(nG, 1);
                % SV, December 7, 2026: I changed
                % wName = {sprintf('AUC %g-%g s', w.auc)};
                % if nW == 2, wName{2} = sprintf('AUC 2 %g-%g s', w.auc2); end
                % pName = {'AUC', 'AUC 2'};
                % to this (1.4.0, Sam's pick T2: the Measure menu sets what every bar shows; Area keeps the old names):
                wName = {windowName(obj.Measure, 1, w.auc)};
                if nW == 2, wName{2} = windowName(obj.Measure, 2, w.auc2); end
                pName = {'AUC', 'AUC 2'};
                if ~strcmp(obj.Measure, 'auc'), pName = {sprintf('%g-%g s', w.auc), sprintf('%g-%g s', w.auc2)}; end
                wins = {w.auc, w.auc2};
                %
                aAuc = gobjects(nR, nD);
                for s = 1:nR
                    for d = 1:nD
                        a = mk(s, nD + d);
                        aAuc(s, d) = a;
                        hold(a, 'on');
                        C = r.cell{s, d};
                        ptxt = {};
                        for k = 1:nW
                            vals = cell(1, nG);
                            for g = 1:nG
                                if isempty(C), continue; end
                                Cg = C(strcmp({C.group}, r.groups{g}));
                                if isempty(Cg), continue; end
                                if k == 1, v = arrayfun(@(c) c.a.meanOfTrials, Cg); else, v = arrayfun(@(c) c.a2.meanOfTrials, Cg); end
                                % SV, December 7, 2026: I added (1.4.0: Peak, Trough, or Area below 0 of each mouse's
                                % mean trace in the window, fphot.tms_measure; Area stays the number above)
                                if ~strcmp(obj.Measure, 'auc')
                                    v = arrayfun(@(c) fphot.tms_measure(c.Z, w.pre, w.post, wins{k}, obj.Measure), Cg);
                                end
                                %
                                vals{g} = v(isfinite(v));
                                mv = {Cg(isfinite(v)).mouse};
                                if isempty(vals{g}), continue; end
                                xg = k + (g - (nG + 1) / 2) * bw;
                                col = r.colours(g, :);
                                bar(a, xg, mean(vals{g}), bw * 0.9, 'FaceColor', col, 'FaceAlpha', 0.25, 'EdgeColor', 'none');
                                if numel(vals{g}) > 1
                                    errorbar(a, xg, mean(vals{g}), std(vals{g}) / sqrt(numel(vals{g})), 'Color', col, ...
                                        'LineWidth', 1, 'CapSize', 3);
                                end
                                nv = numel(vals{g});
                                jit = ((1:nv) - (nv + 1) / 2) / max(nv, 1) * bw * 0.5;
                                scatter(a, xg + jit, vals{g}, 12, 'MarkerEdgeColor', col, 'MarkerFaceColor', 'w', 'LineWidth', 0.8);
                                if ~isempty(hl) && any(strcmp(mv, hl))
                                    j = find(strcmp(mv, hl), 1);
                                    scatter(a, xg + jit(j), vals{g}(j), 28, 'MarkerEdgeColor', HL_ORANGE, ...
                                        'MarkerFaceColor', HL_ORANGE, 'Tag', 'fphotHighlight');
                                end
                            end
                            if nG == 2 && numel(vals{1}) >= 2 && numel(vals{2}) >= 2
                                ptxt{end + 1} = sprintf('%s p=%.2g', pName{k}, ranksum(vals{1}, vals{2})); %#ok<AGROW>
                            end
                        end
                        xr = [0.4, nW + 0.6];
                        xlim(a, xr);
                        a.XTick = 1:nW; a.XTickLabel = wName;
                        plot(a, xr, [0 0], 'Color', [0.6 0.6 0.6], 'HitTest', 'off');
                        % SV, December 7, 2026: I changed
                        % ylabel(a, 'AUC (z·s)', 'FontSize', 9);
                        % to this (the Measure menu's word and unit, 1.4.0):
                        [mName, mUnit] = measureName(obj.Measure);
                        ylabel(a, sprintf('%s (%s)', mName, mUnit), 'FontSize', 9);
                        %
                        if ~isempty(ptxt)
                            title(a, ['rank-sum  ' strjoin(strtrim(ptxt), ', ')], 'FontWeight', 'normal', 'FontSize', 8);
                        elseif s == 1
                            title(a, ' ', 'FontSize', 8);        % (the trace's title row, kept level)
                        end
                        a.FontSize = 8; a.TickDir = 'out'; box(a, 'off');
                    end
                end
                yy = cell2mat(arrayfun(@(h) ylim(h), aAuc(:), 'UniformOutput', false));
                for a = aAuc(:)', ylim(a, [min(yy(:, 1)) max(yy(:, 2))]); end
                return;
            end
            %
            aAuc = gobjects(1, nR);
            nW = 1 + hasAuc2(r);
            for s = 1:nR
                a = mk(s, nD + 1);
                aAuc(s) = a;
                hold(a, 'on');
                nG = numel(r.groups);
                bw = 0.8 / max(nG, 1);
                ptxt = {};
                for k = 1:nW
                d0 = (k - 1) * (nD + 0.6);
                pts = containers.Map();                  % mouse -> [x y; ...] for the paired lines (TMS)
                for d = 1:nD
                    C = r.cell{s, d};
                    vals = cell(1, nG);
                    for g = 1:nG
                        if isempty(C), continue; end
                        Cg = C(strcmp({C.group}, r.groups{g}));
                        if isempty(Cg), continue; end
                        % v = arrayfun(@(c) c.a.meanOfTrials, Cg);
                        if k == 1, v = arrayfun(@(c) c.a.meanOfTrials, Cg); else, v = arrayfun(@(c) c.a2.meanOfTrials, Cg); end
                        vals{g} = v(isfinite(v));
                        % xg = d + (g - (nG + 1) / 2) * bw;
                        xg = d0 + d + (g - (nG + 1) / 2) * bw;
                        col = r.colours(g, :);
                        if isempty(vals{g}), continue; end
                        bar(a, xg, mean(vals{g}), bw * 0.9, 'FaceColor', col, 'FaceAlpha', 0.25, 'EdgeColor', 'none');
                        if numel(vals{g}) > 1
                            errorbar(a, xg, mean(vals{g}), std(vals{g}) / sqrt(numel(vals{g})), 'Color', col, ...
                                'LineWidth', 1, 'CapSize', 3);
                        end
                        nv = numel(vals{g});
                        jit = ((1:nv) - (nv + 1) / 2) / max(nv, 1) * bw * 0.5;   % the same spread every redraw
                        scatter(a, xg + jit, vals{g}, 12, 'MarkerEdgeColor', col, 'MarkerFaceColor', 'w', 'LineWidth', 0.8);
                        % SV, December 4, 2026: I added (the mouse clicked in the Mice panel: its dot in orange, as in
                        % the Behavior view; Sam: "the function where i can chose individual mice to see is broken in the
                        % photometry section")
                        mv = {Cg(isfinite(v)).mouse};
                        if ~isempty(hl) && any(strcmp(mv, hl))
                            j = find(strcmp(mv, hl), 1);
                            scatter(a, xg + jit(j), vals{g}(j), 28, 'MarkerEdgeColor', HL_ORANGE, ...
                                'MarkerFaceColor', HL_ORANGE, 'Tag', 'fphotHighlight');
                        end
                        %
                        if nW == 2                       % (the paired lines, TMS train)
                            for j = 1:nv
                                key = [r.groups{g} '|' mv{j}];
                                p0 = [xg + jit(j), vals{g}(j)];
                                if isKey(pts, key), pts(key) = [pts(key); p0]; else, pts(key) = p0; end
                            end
                        end
                    end
                    if nG == 2 && numel(vals{1}) >= 2 && numel(vals{2}) >= 2
                        % ptxt{end + 1} = sprintf('%s p=%.2g', r.days{d}, ranksum(vals{1}, vals{2})); %#ok<AGROW>
                        if nW == 2                       % (two windows: "AUC S1 p=1, S10 p=0.33   AUC 2 S1 p=0.67 ...")
                            pre = '';
                            if k == 1 && isempty(ptxt), pre = 'AUC '; end
                            if k == 2 && ~any(startsWith(ptxt, 'AUC 2')), pre = 'AUC 2 '; end
                            ptxt{end + 1} = sprintf('%s%s p=%.2g', pre, strrep(r.days{d}, 'Session ', 'S'), ...
                                ranksum(vals{1}, vals{2})); %#ok<AGROW>
                        else
                            ptxt{end + 1} = sprintf('%s p=%.2g', r.days{d}, ranksum(vals{1}, vals{2})); %#ok<AGROW>
                        end
                    end
                end
                for key = keys(pts)
                    P = pts(key{1});
                    if size(P, 1) < 2, continue; end
                    g = find(strcmp(r.groups, extractBefore(key{1}, '|')), 1);
                    lc2 = r.colours(g, :) + (1 - r.colours(g, :)) * 0.5;
                    m = extractAfter(key{1}, '|');
                    if strcmp(m, hl), lc2 = HL_ORANGE; end
                    plot(a, P(:, 1), P(:, 2), '-', 'Color', lc2, 'LineWidth', 0.6, 'HitTest', 'off');
                end
                end
                % xlim(a, [0.4 nD + 0.6]);
                % a.XTick = 1:nD; a.XTickLabel = r.days;
                % plot(a, [0.4 nD + 0.6], [0 0], 'Color', [0.6 0.6 0.6]);
                % ylabel(a, sprintf('AUC %g to %g s (z·s)', w.auc), 'FontSize', 9);
                xr = [0.4, (nW - 1) * (nD + 0.6) + nD + 0.6];
                xlim(a, xr);
                tk = 1:nD;
                if nW == 2, tk = [tk, nD + 0.6 + (1:nD)]; end %#ok<AGROW>
                a.XTick = tk;
                a.XTickLabel = repmat(r.days, 1, nW);
                plot(a, xr, [0 0], 'Color', [0.6 0.6 0.6]);
                if nW == 2
                    ylabel(a, 'AUC (z·s)', 'FontSize', 9);
                    if ~isempty(ptxt)                    % (one line per window: the column is narrow)
                        j = find(startsWith(ptxt, 'AUC 2'), 1);
                        if isempty(j), j = numel(ptxt) + 1; end
                        tl2 = {strjoin(ptxt(1:j - 1), ', '), strjoin(ptxt(j:end), ', ')};
                        tl2 = tl2(~cellfun(@isempty, tl2));
                        tl2{1} = ['rank-sum  ' tl2{1}];
                        title(a, tl2, 'FontWeight', 'normal', 'FontSize', 8);
                    end
                    ptxt = {};
                else
                    ylabel(a, sprintf('AUC %g to %g s (z·s)', w.auc), 'FontSize', 9);
                end
                %
                if ~isempty(ptxt), title(a, ['rank-sum ' strjoin(ptxt, ', ')], 'FontWeight', 'normal', 'FontSize', 8); end
                a.FontSize = 8; a.TickDir = 'out'; box(a, 'off');
            end
            yy = cell2mat(arrayfun(@(h) ylim(h), aAuc(:), 'UniformOutput', false));
            % SV, December 5, 2026: I changed
            % for a = aAuc, ylim(a, [min(yy(:, 1)) max(yy(:, 2))]); end
            % to this (+ a dotted line between AUC and AUC 2, TMS train, drawn once the range is set):
            for a = aAuc
                ylim(a, [min(yy(:, 1)) max(yy(:, 2))]);
                if nW == 2
                    plot(a, [nD + 0.8, nD + 0.8], [min(yy(:, 1)) max(yy(:, 2))], ':', 'Color', [0.6 0.6 0.6], ...
                        'HitTest', 'off');
                    text(a, (1 + nD) / 2, max(yy(:, 2)), sprintf('AUC %g to %g s', w.auc), 'FontSize', 8, ...
                        'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', 'Color', [0.22 0.38 0.56], ...
                        'HitTest', 'off');
                    text(a, nD + 0.6 + (1 + nD) / 2, max(yy(:, 2)), sprintf('AUC 2 %g to %g s', w.auc2), 'FontSize', 8, ...
                        'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', 'Color', AUC2_BLUE * 0.8, ...
                        'HitTest', 'off');
                end
            end
            %
        end

        function drawSession(obj, mk, forPrint)
            s = obj.Sess; S = s.S; P = s.P;
            fps = S.fps;
            toMin = @(f) (double(f) - 1) / fps / 60;
            xr = [0, (S.nFrames - 1) / fps / 60];
            x = s.x(s.keep); z = s.z(s.keep);
            nMax = 2 * obj.ThinScreen;                   % (a session panel is wide: twice a trace panel's points)
            if forPrint, nMax = 2 * obj.ThinPrint; end
            % 1. the signal
            a1 = mk(1, 1); hold(a1, 'on');
            yl = [min(z) max(z)] + [-0.05 0.1] * diff([min(z) max(z)]);
            band(a1, mean(yl), toMin(S.tones(:, 1)), toMin(S.tones(:, 2)), [0.94 0.91 0.85], diff(yl) / 2);
            [xx, yy] = thinMinMax(x, z, nMax);
            plot(a1, xx, yy, 'Color', [0.13 0.38 0.53], 'LineWidth', 0.5);
            if ~isempty(S.shocks)
                xs = toMin(S.shocks(:, 1))';
                plot(a1, reshape([xs; xs; NaN(size(xs))], 1, []), reshape(repmat([yl(2) - 0.08 * diff(yl); yl(2); NaN], ...
                    1, numel(xs)), 1, []), 'Color', [0.84 0.14 0.16], 'LineWidth', 2);
            end
            ylim(a1, yl); xlim(a1, xr);
            ylabel(a1, {'corrected', 'z (session)'}, 'FontSize', 9);
            title(a1, sprintf('%s  ·  %s  ·  whole session', s.mouse, s.day), 'FontWeight', 'normal', 'FontSize', 10, ...
                'Interpreter', 'none');
            % 2. the QC: 465 and its 415 fit
            a2 = mk(2, 1); hold(a2, 'on');
            xa = s.x(s.keep); r = double(P.raw(s.keep)); f = double(P.fit(s.keep));
            [xx, yy] = thinMinMax(xa, r, nMax);
            plot(a2, xx, yy, 'Color', [0.13 0.38 0.53], 'LineWidth', 0.5);
            [xx, yy] = thinMinMax(xa, f, nMax);
            plot(a2, xx, yy, 'Color', [0.38 0.38 0.38], 'LineWidth', 0.8);
            xlim(a2, xr); ylabel(a2, {'465 and', '415 fit (mV)'}, 'FontSize', 9);
            % 3. the behaviour bands
            a3 = mk(3, 1); hold(a3, 'on');
            names = {'Tone', 'Shock', 'Platform', 'Reward zone', 'Freezing', 'Pokes', 'Rewards'};
            band(a3, 1, toMin(S.tones(:, 1)), toMin(S.tones(:, 2)), [0.79 0.71 0.56]);
            if ~isempty(S.shocks), band(a3, 2, toMin(S.shocks(:, 1)), toMin(S.shocks(:, 2)), [0.84 0.14 0.16]); end
            for zz = {{'platform', 3, [0.38 0.38 0.38]}, {'reward', 4, [0.53 0.42 0.22]}}
                j = find(strcmpi(S.zones, zz{1}{1}), 1);
                if isempty(j), continue; end
                [a0, b0] = runsOf(S.inZone(:, j));
                band(a3, zz{1}{2}, toMin(S.frame(a0)), toMin(S.frame(b0) + S.w(b0) - 1), zz{1}{3});
            end
            [a0, b0] = runsOf(S.frz);
            band(a3, 5, toMin(S.frame(a0)), toMin(S.frame(b0) + S.w(b0) - 1), [0.18 0.44 0.56]);
            ticks(a3, 6, toMin(S.pokes(isfinite(S.pokes))), [0.13 0.13 0.13]);
            ticks(a3, 7, toMin(S.rewards(isfinite(S.rewards))), [0.33 0.45 0.06]);
            ylim(a3, [0.5 numel(names) + 0.5]); xlim(a3, xr);
            a3.YDir = 'reverse'; a3.YTick = 1:numel(names); a3.YTickLabel = names;
            % 4. 2-min bins
            a4 = mk(4, 1); hold(a4, 'on');
            bar(a4, s.binEdges + 1, s.binMean, 0.85, 'FaceColor', [0.13 0.38 0.53], 'FaceAlpha', 0.35, 'EdgeColor', 'none');
            xlim(a4, xr); ylabel(a4, {'mean z', '2-min bins'}, 'FontSize', 9);
            xlabel(a4, 'minutes from the session''s first video frame', 'FontSize', 9);
            for a = [a1 a2 a3 a4], a.FontSize = 8; a.TickDir = 'out'; box(a, 'off'); end
            try linkaxes([a1 a2 a3 a4], 'x'); catch, end
        end

        % SV, December 5, 2026: I added (the TMS Whole session plot: Sam's v8 whole-session page drawn in the events'
        % look. For each session a row: each group's mean +- SEM, each mouse light with Show each mouse, the mouse
        % clicked in the Mice panel in orange, a thin grey line at every train, the baseline strip; to the right each
        % mouse's AUC of the baseline (BL) and of each 2-min bin as bars and dots, like the events' AUC column)
        function drawTmsWhole(obj, mk, forPrint)
            W = obj.TmsW;
            hl = obj.hostHighlight();
            nMax = 2 * obj.ThinScreen;
            if forPrint, nMax = 2 * obj.ThinPrint; end
            nS = numel(W.S); nG = numel(W.groups); nB = numel(W.binLabels);
            % one y range for every trace row and one for every bins panel (as the events view does)
            Q = cell(nS, nG);
            yl = [Inf -Inf]; yb = [Inf -Inf];
            for d = 1:nS
                S = W.S(d);
                for g = 1:nG
                    in = strcmp(S.groups, W.groups{g});
                    if ~any(in), continue; end
                    X = S.traces(in, :);
                    m = mean(X, 1, 'omitnan');
                    n = sum(~isnan(X), 1);
                    se = std(X, 0, 1, 'omitnan') ./ sqrt(max(n, 1));
                    se(n < 2) = NaN;
                    % SV, December 10, 2026: I changed
                    % A = S.auc(in, :);
                    % to this (First 10 trains' chart: the Measure menu's number for each train):
                    A = S.auc(in, :);
                    if W.first10, A = S.vals(1).(obj.Measure)(in, :); end
                    %
                    Q{d, g} = struct('m', m, 'se', se, 'X', X, 'mice', {S.mice(in)}, 'A', A);
                    lo = m; hi = m;
                    ok = ~isnan(se); lo(ok) = m(ok) - se(ok); hi(ok) = m(ok) + se(ok);
                    if obj.ShowMice, lo = min(lo, min(X, [], 1)); hi = max(hi, max(X, [], 1)); end
                    yl = [min(yl(1), min(lo)), max(yl(2), max(hi))];
                    yb = [min(yb(1), min(A(:))), max(yb(2), max(A(:)))];
                end
            end
            if ~all(isfinite(yl)), yl = [-1 1]; end
            % SV, December 7, 2026: I changed
            % yl = yl + [-0.09 0.08] * max(diff(yl), 1);
            % to this (First 10 trains: room at the top for the trains' numbers):
            if W.first10, yl = yl + [-0.09 0.14] * max(diff(yl), 1); else, yl = yl + [-0.09 0.08] * max(diff(yl), 1); end
            %
            if ~all(isfinite(yb)), yb = [-1 1]; end
            yb = yb + [-0.08 0.08] * max(diff(yb), 1);
            for d = 1:nS
                S = W.S(d);
                % SV, December 7, 2026: I changed
                % x = S.tGrid / 60;
                % to this (First 10 trains in s, Whole session in min):
                x = S.tGrid / W.xDiv;
                %
                % the trace
                a = mk(d, 1);
                hold(a, 'on');
                % SV, December 7, 2026: I changed
                % on = S.onsets(isfinite(S.onsets)) / 60;
                % if ~isempty(on)
                % to this (First 10 trains: each train a grey band as long as the train, numbered at the top, Sam's
                % mock-ups A to C of tms_first10_continuous_mockups):
                on = S.onsets(isfinite(S.onsets)) / W.xDiv;
                if W.first10 && ~isempty(on)
                    dur = W.trainDur;
                    if ~isfinite(dur) || dur <= 0, dur = 0.01 * (x(end) - x(1)); end
                    % SV, December 10, 2026: I changed
                    % for k = 1:numel(on)
                    %     patch(a, on(k) + [0 dur dur 0], yl([1 1 2 2]), [0.88 0.88 0.88], 'EdgeColor', 'none', ...
                    %         'HitTest', 'off');
                    %     text(a, on(k) + dur / 2, yl(2), sprintf('%d', k), 'HorizontalAlignment', 'center', ...
                    %         'VerticalAlignment', 'top', 'FontSize', 10, 'FontWeight', 'bold', 'Color', [0.3 0.3 0.3], ...
                    %         'HitTest', 'off');
                    % end
                    % to this (Sam: "could you also just make them lighter grey"; the number sits under the train's
                    % pulse lines, placed in pixels by pulseLines):
                    for k = 1:numel(on)
                        patch(a, on(k) + [0 dur dur 0], yl([1 1 2 2]), TRAIN_GREY, 'EdgeColor', 'none', ...
                            'HitTest', 'off', 'Tag', 'fphotTrainBand');
                        text(a, on(k) + dur / 2, yl(2), sprintf('%d', k), 'HorizontalAlignment', 'center', ...
                            'VerticalAlignment', 'top', 'FontSize', 10, 'FontWeight', 'bold', 'Color', [0.3 0.3 0.3], ...
                            'HitTest', 'off', 'Tag', 'fphotTrainNo');
                    end
                    %
                elseif ~isempty(on)
                %
                    plot(a, reshape([on; on; NaN(size(on))], 1, []), ...
                        reshape(repmat([yl(1); yl(2); NaN], 1, numel(on)), 1, []), 'Color', [0.87 0.87 0.87], ...
                        'LineWidth', 0.5, 'HitTest', 'off');
                end
                ys = stripY(yl);
                % SV, December 7, 2026: I changed
                % patch(a, [-W.blSec 0 0 -W.blSec] / 60, ys([1 1 2 2]), [0.62 0.62 0.62], 'EdgeColor', 'none', ...
                %     'HitTest', 'off', 'Tag', 'fphotStrip_base');
                % text(a, -W.blSec / 60, mean(ys), 'baseline ', 'HorizontalAlignment', 'right', ...
                %     'VerticalAlignment', 'middle', 'FontSize', 8, 'Color', [0.35 0.35 0.35], 'HitTest', 'off');
                % to this (a strip for each of Sam's baseline windows; the word left of the first one, or just above
                % it when it starts at the plot's left edge, as the whole session's does):
                % SV, December 7, 2026: I changed
                % bw = W.blWin / 60;
                % to this (First 10 trains in s):
                bw = W.blWin / W.xDiv;
                %
                % SV, December 7, 2026: I changed
                % for k = 1:size(bw, 1)
                %     patch(a, bw(k, [1 2 2 1]), ys([1 1 2 2]), [0.62 0.62 0.62], 'EdgeColor', 'none', ...
                %         'HitTest', 'off', 'Tag', 'fphotStrip_base');
                % end
                % if bw(1, 1) - x(1) >= 0.04 * (x(end) - x(1))     % (v8's: 30 s of room on a 10.7-min plot)
                %     text(a, bw(1, 1), mean(ys), 'baseline ', 'HorizontalAlignment', 'right', ...
                %         'VerticalAlignment', 'middle', 'FontSize', 8, 'Color', [0.35 0.35 0.35], 'HitTest', 'off');
                % else
                %     text(a, max(bw(1, 1), x(1)), ys(2), ' baseline', 'HorizontalAlignment', 'left', ...
                %         'VerticalAlignment', 'bottom', 'FontSize', 8, 'Color', [0.35 0.35 0.35], 'HitTest', 'off');
                % end
                % to this (Sam: "you didn't apply the bar choices we made for TMS train to this plot. The point was
                % for you to apply that to every plot that has these bars": the events' strip, STRIP_GREY, its
                % height and its white word set in pixels by wholeStrips once the panel has its size):
                for k = 1:size(bw, 1)
                    patch(a, bw(k, [1 2 2 1]), ys([1 1 2 2]), STRIP_GREY, 'EdgeColor', 'none', ...
                        'HitTest', 'off', 'Tag', 'fphotStrip_base');
                end
                %
                %
                % SV, December 7, 2026: I changed
                % plot(a, [0 0], yl, '--', 'Color', [0.45 0.45 0.45], 'HitTest', 'off');
                % to this (First 10 trains: no dashed line, train 1's band marks 0; each train's AUC window a blue
                % strip in the baseline's lane, placed in pixels by wholeStrips as the baseline's):
                if W.first10
                    for k = 1:numel(on)
                        patch(a, on(k) + W.w.auc([1 2 2 1]), ys([1 1 2 2]), STRIP_AUC, 'EdgeColor', 'none', ...
                            'HitTest', 'off', 'Tag', 'fphotStrip_trainAuc');
                    end
                else
                    plot(a, [0 0], yl, '--', 'Color', [0.45 0.45 0.45], 'HitTest', 'off');
                end
                %
                for g = 1:nG
                    q = Q{d, g};
                    if isempty(q), continue; end
                    col = W.colours(g, :);
                    light = col + (1 - col) * 0.6;
                    if ~isempty(hl), light = [0.769 0.769 0.769]; end
                    for i = 1:size(q.X, 1)
                        if ~obj.ShowMice || strcmp(q.mice{i}, hl), continue; end
                        [xx, yy] = thinMinMax(x, q.X(i, :), nMax);
                        plot(a, xx, yy, 'Color', light, 'LineWidth', 0.5, 'HitTest', 'off');
                    end
                    ok = ~isnan(q.se);
                    if any(ok)
                        [xb, lo, hi] = thinBand(x(ok), q.m(ok) - q.se(ok), q.m(ok) + q.se(ok), nMax);
                        fill(a, [xb fliplr(xb)], [hi, fliplr(lo)], col, 'FaceAlpha', 0.2, 'EdgeColor', 'none', ...
                            'HitTest', 'off');
                    end
                    [xx, yy] = thinMinMax(x, q.m, nMax);
                    plot(a, xx, yy, 'Color', col, 'LineWidth', 1.2, 'HitTest', 'off');
                end
                for g = 1:nG                             % the clicked mouse on top, named at its line's end
                    q = Q{d, g};
                    if isempty(q), continue; end
                    i = find(strcmp(q.mice, hl), 1);
                    if isempty(i), continue; end
                    [xx, yy] = thinMinMax(x, q.X(i, :), nMax);
                    plot(a, xx, yy, 'Color', HL_ORANGE, 'LineWidth', 1.6, 'Tag', 'fphotHighlight', 'HitTest', 'off');
                    j = find(isfinite(q.X(i, :)), 1, 'last');
                    if ~isempty(j)
                        text(a, x(j), q.X(i, j), [hl ' '], 'Color', HL_ORANGE, 'FontWeight', 'bold', 'FontSize', 9, ...
                            'HorizontalAlignment', 'right', 'VerticalAlignment', 'bottom', 'Interpreter', 'none', ...
                            'HitTest', 'off');
                    end
                end
                % SV, December 7, 2026: I changed
                % xlim(a, x([1 end])); ylim(a, yl);
                % to this (Sam: "I want the x-axis to extend to 12 minutes, even if there's no data"):
                % SV, December 7, 2026: I changed
                % xlim(a, [x(1), max(x(end), obj.WholeXMaxMin)]); ylim(a, yl);
                % to this (First 10 trains: the span of its trace, in s):
                if W.first10
                    xlim(a, x([1 end])); ylim(a, yl);
                    % SV, December 10, 2026: I added (Sam: "put in the repeated blue lines denoting the pulses we've
                    % been using": each train's pulses along the top of its band)
                    notePulses(a, on, W.pulses, '');     % (placePulses draws them, once the panel has its size)
                    a.Layer = 'top';                     % (the train bands no longer cut the x axis line)
                    %
                else
                    xlim(a, [x(1), max(x(end), obj.WholeXMaxMin)]); ylim(a, yl);
                end
                %
                %
                title(a, S.label, 'FontWeight', 'normal', 'FontSize', 10, 'Interpreter', 'none');
                ylabel(a, 'z', 'FontSize', 10);
                % SV, December 7, 2026: I changed
                % if d == nS, xlabel(a, 'minutes from the first train', 'FontSize', 9); end
                % a.FontSize = 9; a.TickDir = 'out'; box(a, 'off');
                % to this (First 10 trains in s; its numbers panel waits for Sam's pick of A, B, or C, so only the
                % trace for now):
                xWord = 'minutes from the first train';
                if W.first10, xWord = 'seconds from the first train'; end
                if d == nS, xlabel(a, xWord, 'FontSize', 9); end
                a.FontSize = 9; a.TickDir = 'out'; box(a, 'off');
                % SV, December 10, 2026: I changed
                % if W.first10, continue; end
                % to this (nothing: First 10 trains has its chart too, each train's number, Sam: "is there an AUC
                % calculated for each of them? that would be cool and i would like to see it"; look A of
                % tms_first10_auc_mockups_A-C):
                %
                %
                % the bins
                b = mk(d, 2);
                hold(b, 'on');
                bw = 0.8 / max(nG, 1);
                for g = 1:nG
                    q = Q{d, g};
                    if isempty(q), continue; end
                    col = W.colours(g, :);
                    % SV, December 10, 2026: I changed
                    % for j = 1:nB
                    %     v = q.A(:, j);
                    %     ok = isfinite(v);
                    %     if ~any(ok), continue; end
                    %     vv = v(ok); mv = q.mice(ok);
                    %     xg = j + (g - (nG + 1) / 2) * bw;
                    %     bar(b, xg, mean(vv), bw * 0.9, 'FaceColor', col, 'FaceAlpha', 0.25, 'EdgeColor', 'none');
                    %     if numel(vv) > 1
                    %         errorbar(b, xg, mean(vv), std(vv) / sqrt(numel(vv)), 'Color', col, 'LineWidth', 1, ...
                    %             'CapSize', 3);
                    %     end
                    %     nv = numel(vv);
                    %     jit = ((1:nv) - (nv + 1) / 2) / max(nv, 1) * bw * 0.5;
                    %     scatter(b, xg + jit, vv, 12, 'MarkerEdgeColor', col, 'MarkerFaceColor', 'w', 'LineWidth', 0.8);
                    %     k = find(strcmp(mv, hl), 1);
                    %     if ~isempty(k)
                    %         scatter(b, xg + jit(k), vv(k), 28, 'MarkerEdgeColor', HL_ORANGE, ...
                    %             'MarkerFaceColor', HL_ORANGE, 'Tag', 'fphotHighlight');
                    %     end
                    % end
                    % to this (the same bars, SEMs, and dots, one object of each for a group instead of one for each bar:
                    % with First 10 trains' 10 trains the plot took 2.7 s to draw again):
                    xs = (1:nB) + (g - (nG + 1) / 2) * bw;
                    nv = sum(isfinite(q.A), 1);
                    mu = mean(q.A, 1, 'omitnan');
                    se = std(q.A, 0, 1, 'omitnan') ./ sqrt(max(nv, 1));
                    bar(b, xs, mu, bw * 0.9, 'FaceColor', col, 'FaceAlpha', 0.25, 'EdgeColor', 'none');
                    has = nv > 1;
                    if any(has)
                        errorbar(b, xs(has), mu(has), se(has), 'LineStyle', 'none', 'Color', col, 'LineWidth', 1, ...
                            'CapSize', 3);
                    end
                    rank = cumsum(isfinite(q.A), 1);             % (a mouse's place among the dots of its bar)
                    xd = xs + (rank - (nv + 1) / 2) ./ max(nv, 1) * bw * 0.5;
                    okD = isfinite(q.A);
                    if any(okD(:))
                        scatter(b, xd(okD), q.A(okD), 12, 'MarkerEdgeColor', col, 'MarkerFaceColor', 'w', 'LineWidth', 0.8);
                    end
                    k = find(strcmp(q.mice, hl), 1);
                    if ~isempty(k) && any(okD(k, :))
                        scatter(b, xd(k, okD(k, :)), q.A(k, okD(k, :)), 28, 'MarkerEdgeColor', HL_ORANGE, ...
                            'MarkerFaceColor', HL_ORANGE, 'Tag', 'fphotHighlight');
                    end
                    %
                end
                xlim(b, [0.4 nB + 0.6]);
                b.XTick = 1:nB; b.XTickLabel = W.binLabels;
                plot(b, [0.4 nB + 0.6], [0 0], 'Color', [0.6 0.6 0.6]);
                ylim(b, yb);
                % SV, December 10, 2026: I changed
                % ylabel(b, 'AUC (z·s)', 'FontSize', 9);
                % if d == nS, xlabel(b, 'baseline (BL), then min from the first train', 'FontSize', 9); end
                % to this (First 10 trains: the Measure menu's name and window, and the trains' numbers):
                if W.first10
                    [~, unit] = measureName(obj.Measure);
                    b.XTickLabel = regexprep(W.binLabels, '^Train ', '');
                    ylabel(b, sprintf('%s (%s)', windowName(obj.Measure, 1, W.w.auc), unit), 'FontSize', 9);
                    if d == nS, xlabel(b, 'train', 'FontSize', 9); end
                else
                    ylabel(b, 'AUC (z·s)', 'FontSize', 9);
                    if d == nS, xlabel(b, 'baseline (BL), then min from the first train', 'FontSize', 9); end
                end
                %
                b.FontSize = 8; b.TickDir = 'out'; box(b, 'off');
            end
        end
        %

        function showInfo(obj)
            % "How it's calculated" for the event picked, in its own window (like the Behavior view's, Sam's pick A)
            [secs, head] = fphot.explain(obj.EventId, obj.Win(obj.EventId));
            txt = {};
            for k = 1:numel(secs)
                txt = [txt, {upper(secs(k).title)}, {secs(k).text}, {''}]; %#ok<AGROW>
            end
            f = uifigure('Name', ['How it''s calculated  ' char(183) '  ' head], 'Position', [160 160 620 520]);
            g = uigridlayout(f, [1 1]);
            uitextarea(g, 'Value', txt, 'Editable', 'off', 'FontSize', 13);
        end

        % SV, December 3, 2026: I changed
        % function showTrials(obj, s, d)
        %     % each mouse's trials for one day and side, as heatmaps (one row per trial)
        %     r = obj.Res;
        %     if isempty(r) || isempty(r.cell{s, d}), return; end
        %     C = r.cell{s, d};
        %     n = numel(C);
        %     f = uifigure('Name', sprintf('Trials  ·  %s  ·  %s', r.sides{s}, r.days{d}), 'Position', [120 120 360 * min(n, 3) + 40, 260 * ceil(n / 3) + 30]);
        %     gl = uigridlayout(f, [ceil(n / 3), min(n, 3)]);
        %     ... (the heatmaps, now in the local function fillTrials below, unchanged)
        % end
        % to this: the Trials button (openTrials, above) opens one window with a menu of the plot's days and rows
        %
    end
end

% SV, December 3, 2026: I added (moved out of showTrials, the heatmaps unchanged; the window holds a menu above them)
function fillTrials(r, sd, box)
% each mouse's trials for one day and side of the plot r, as heatmaps (one row per trial), in the panel box
delete(box.Children);
s = sd(1); d = sd(2);
C = r.cell{s, d};
n = numel(C);
gl = uigridlayout(box, [ceil(n / 3), min(n, 3)]);
lim = max(cellfun(@(Z) prctile(abs(Z(:)), 99), {C.Z}));
if ~isfinite(lim) || lim == 0, lim = 3; end
for i = 1:n
    a = uiaxes(gl);
    try disableDefaultInteractivity(a); catch, end   % before the labels (1.3 s for 9 titles otherwise)
    Z = C(i).Z;
    imagesc(a, [-r.w.pre r.w.post], [1 size(Z, 1)], Z);
    caxis(a, [-lim lim]); colormap(a, blueWhiteRed());
    xline(a, 0, '--', 'Color', [0.2 0.2 0.2]);
    title(a, sprintf('%s  (%s, %d)', C(i).mouse, C(i).groupName, size(Z, 1)), 'FontWeight', 'normal', ...
        'FontSize', 9, 'Interpreter', 'none');
    xlabel(a, 's'); ylabel(a, 'trial');
    a.YDir = 'reverse'; axis(a, 'tight');
    if i == n, cb = colorbar(a); cb.Label.String = 'z'; end   % one scale for all (same limits)
end
end

% SV, December 3, 2026: I added the two functions below
% SV, December 4, 2026: I changed
% function grips(a, w, yl)
% % a thin line and a small square at each band edge: the handles to drag (on screen only, never on the page)
% e = [w.base(:); w.auc(:)]';
% X = [e; e; NaN(1, 4)];
% Y = repmat([yl(1); yl(2); NaN], 1, 4);
% plot(a, X(:), Y(:), 'Color', [0.45 0.45 0.45], 'LineWidth', 0.75, 'HitTest', 'off', 'PickableParts', 'none', ...
%     'Tag', 'fphotGrip');
% plot(a, e, repmat(mean(yl), 1, 4), 's', 'LineStyle', 'none', 'MarkerSize', 6, 'MarkerFaceColor', 'w', ...
%     'MarkerEdgeColor', [0.35 0.35 0.35], 'HitTest', 'off', 'PickableParts', 'none', 'Tag', 'fphotGrip');
% end
% to this (the bands are strips along the bottom now, Sam 2026-12-04: the handles sit on the strips, and each strip
% says what it is; on screen the words hide while a strip is dragged, as the handles do)
function grips(a, w, yl)
% a small square at each strip edge: the handles to drag (on screen only, never on the page)
ys = stripY(yl);
e = [w.base(:); w.auc(:)]';
% SV, December 5, 2026: I changed
% plot(a, e, repmat(mean(ys), 1, 4), 's', 'LineStyle', 'none', 'MarkerSize', 6, 'MarkerFaceColor', 'w', ...
%     'MarkerEdgeColor', [0.35 0.35 0.35], 'HitTest', 'off', 'PickableParts', 'none', 'Tag', 'fphotGrip');
% to this (+ the AUC 2 strip's edges, TMS train):
if isfield(w, 'auc2') && ~isempty(w.auc2), e = [e, w.auc2(:)']; end
plot(a, e, repmat(mean(ys), 1, numel(e)), 's', 'LineStyle', 'none', 'MarkerSize', 6, 'MarkerFaceColor', 'w', ...
    'MarkerEdgeColor', [0.35 0.35 0.35], 'HitTest', 'off', 'PickableParts', 'none', 'Tag', 'fphotGrip');
%
end

function placeStripWords(axs, w, onScreen)
% the strips' words on every trace panel, after a drawnow so each panel's width in pixels is known
drawnow;
for a = axs(:)'
    if isgraphics(a), stripWords(a, w, a.YLim, onScreen); end
end
end

% SV, December 7, 2026: I changed
% function stripWords(a, w, yl, onScreen)
% % "baseline" and "AUC" just above their strips, each only when its strip is wide enough for it (on narrow day panels
% % the two words ran together, 2026-12-04)
% ys = stripY(yl);
% tg = '';
% if onScreen, tg = 'fphotGrip'; end
% if isa(a, 'matlab.ui.control.UIAxes'), ip = a.InnerPosition; else, ip = getpixelposition(a); end
% pxs = ip(3) / max(w.pre + w.post, eps);                 % pixels per second of trace
% known = ip(3) > 10;                                     % (a panel not laid out yet: show both)
% if ~known || diff(w.base) * pxs >= 44
%     text(a, mean(w.base), ys(2), 'baseline', 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
%         'FontSize', 8, 'Color', [0.35 0.35 0.35], 'HitTest', 'off', 'PickableParts', 'none', 'Tag', tg);
% end
% if ~known || diff(w.auc) * pxs >= 24
%     text(a, mean(w.auc), ys(2), 'AUC', 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
%         'FontSize', 8, 'Color', [0.22 0.38 0.56], 'HitTest', 'off', 'PickableParts', 'none', 'Tag', tg);
% end
% % SV, December 5, 2026: I added (TMS train's second AUC window)
% if isfield(w, 'auc2') && ~isempty(w.auc2) && (~known || diff(w.auc2) * pxs >= 36)
%     text(a, mean(w.auc2), ys(2), 'AUC 2', 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
%         'FontSize', 8, 'Color', AUC2_BLUE * 0.8, 'HitTest', 'off', 'PickableParts', 'none', 'Tag', tg);
% end
% %
% end
% to this (Sam, 2026-12-07, his picks from the mock-ups: AUC 2 in its own lane just above the others, so two
% windows that overlap both show their span, "two lanes"; each strip's name inside it in white, "smaller as the bar
% narrows" and left off when even the smallest size doesn't fit, his look A; "make the bars a little less thick":
% STRIP_PX high. Sizes are pixels, so the strips, their click areas and handles are placed here, once the panel has
% its size, and again when the plots change size)
function stripWords(a, w, yl, onScreen)
if isa(a, 'matlab.ui.control.UIAxes'), ip = a.InnerPosition; else, ip = getpixelposition(a); end
if ip(3) <= 10 || ip(4) <= 10, return; end            % (a panel not laid out yet: the strips stay as drawn)
py = diff(yl) / ip(4);                                % data units per pixel, up
px = diff(a.XLim) / ip(3);                            % seconds per pixel
has2 = isfield(w, 'auc2') && ~isempty(w.auc2);
y1 = yl(1) + [STRIP_BOTTOM, STRIP_BOTTOM + STRIP_PX] * py;
y2 = y1 + (STRIP_PX + STRIP_GAP) * py;
setY(a, 'fphotStrip_base', y1); setY(a, 'fphotStrip_auc', y1); setY(a, 'fphotStrip_auc2', y2);
if has2
    h1 = [yl(1), y1(2) + 1 * py]; h2 = [h1(2), y2(2) + 4 * py];
else
    h1 = [yl(1), max(y1(2) + 4 * py, yl(1) + 0.07 * diff(yl))]; h2 = h1;
end
setY(a, 'fphotBand_base', h1); setY(a, 'fphotBand_auc', h1); setY(a, 'fphotBand_auc2', h2);
tg = '';
if onScreen
    tg = 'fphotGrip';
    delete(findobj(a, 'Tag', 'fphotGrip'));           % (the handles and words placed before)
    e1 = [w.base(:); w.auc(:)]';
    plot(a, e1, repmat(mean(y1), 1, numel(e1)), 's', 'LineStyle', 'none', 'MarkerSize', 5, 'MarkerFaceColor', 'w', ...
        'MarkerEdgeColor', [0.35 0.35 0.35], 'HitTest', 'off', 'PickableParts', 'none', 'Tag', tg);
    if has2
        plot(a, w.auc2, repmat(mean(y2), 1, 2), 's', 'LineStyle', 'none', 'MarkerSize', 5, 'MarkerFaceColor', 'w', ...
            'MarkerEdgeColor', [0.35 0.35 0.35], 'HitTest', 'off', 'PickableParts', 'none', 'Tag', tg);
    end
end
stripWord(a, w.base, mean(y1), 'baseline', px, tg);
stripWord(a, w.auc, mean(y1), 'AUC', px, tg);
if has2, stripWord(a, w.auc2, mean(y2), 'AUC 2', px, tg); end
end

function stripWord(a, win, y, txt, px, tg)
% the strip's name in white inside it, the largest of STRIP_FONTS that fits its visible part, else none
lo = max(win(1), a.XLim(1)); hi = min(win(2), a.XLim(2));
if hi - lo <= 0, return; end
h = text(a, (lo + hi) / 2, y, txt, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
    'Color', 'w', 'FontWeight', 'bold', 'HitTest', 'off', 'PickableParts', 'none', 'Tag', tg, 'Clipping', 'on');
for fs = STRIP_FONTS
    h.FontSize = fs;
    ex = h.Extent;
    if ex(3) + 4 * px <= hi - lo, return; end
end
delete(h);
end

% SV, December 7, 2026: I added (the TMS Whole session's baseline strips in the events' look, Sam: "apply that to
% every plot that has these bars"; x in minutes, one or two windows, no dragging)
function wholeStrips(axs, bwMin, onScreen)
% SV, December 10, 2026: I changed
% drawnow;
% to this (a new panel's real size, not the one it reports before the window lays it out):
waitLaidOut(axs);
%
for a = axs(:)'
    if ~isgraphics(a), continue; end
    if isa(a, 'matlab.ui.control.UIAxes'), ip = a.InnerPosition; else, ip = getpixelposition(a); end
    if ip(3) <= 10 || ip(4) <= 10, continue; end
    yl = a.YLim;
    py = diff(yl) / ip(4);
    px = diff(a.XLim) / ip(3);
    y1 = yl(1) + [STRIP_BOTTOM, STRIP_BOTTOM + STRIP_PX] * py;
    setY(a, 'fphotStrip_base', y1);
    setY(a, 'fphotStrip_trainAuc', y1);              % SV, December 7, 2026: I added (First 10 trains' AUC strips)
    tg = '';
    if onScreen, tg = 'fphotStripWord'; delete(findobj(a, 'Tag', tg)); end
    for k = 1:size(bwMin, 1), stripWord(a, bwMin(k, :), mean(y1), 'baseline', px, tg); end
    % SV, December 10, 2026: I added (First 10 trains: each train's blue strip says AUC, as TMS train's does; Sam: "why
    % do you have the blue AUC bars still on the plot?")
    for p = findobj(a, 'Tag', 'fphotStrip_trainAuc')'
        stripWord(a, [min(p.XData) max(p.XData)], mean(y1), 'AUC', px, tg);
    end
    %
end
end
%

% SV, December 10, 2026: I added the functions below (Sam: "put in the repeated blue lines denoting the pulses
% we've been using" in First 10 trains, and "put the blue lines denoting the pulse on each of those plots in the binned
% tab too")
function notePulses(axs, onsets, pulses, word)
% notes on each panel which pulses to draw (pulses, s from their train's start) at which trains (onsets, s on its x
% axis), and the word after the last line ('' = none), for placePulses
pulses = reshape(sort(pulses), 1, []);
for a = axs(:)'
    if isgraphics(a), setappdata(a, 'fphotPulses', struct('on', onsets, 'pulses', pulses, 'word', word)); end
end
end

function waitLaidOut(axs)
% a new panel reports a made-up size (400 x 300, R2020b) until the window has laid it out, 0.1 to 0.5 s after drawnow:
% wait for its real one, so what is sized in pixels fits it
drawnow;
t = tic;
while toc(t) < 1.5
    isNew = arrayfun(@(a) isgraphics(a) && isa(a, 'matlab.ui.control.UIAxes') && ...
        isequal(round(a.OuterPosition), [10 10 400 300]), axs(:)');
    if ~any(isNew), return; end
    pause(0.05);
end
end

function placePulses(axs)
% the pulse lines along the top of each panel notePulses has seen, 10 pixels high, and the train numbers just under
% them. The lines are too close together here to draw every pulse (TMS train, with its wider seconds, does): one line
% for each burst (pulses under 0.1 s apart), or for every second, third... burst until they are PULSE_PX pixels apart
% and show as separate lines. Pixels, so it runs once the panel has its size, and again when the plots change size
waitLaidOut(axs);
for a = axs(:)'
    if ~isgraphics(a), continue; end
    P = getappdata(a, 'fphotPulses');
    delete(findobj(a, 'Tag', 'fphotPulses'));
    if isempty(P) || isempty(P.pulses) || isempty(P.on), continue; end
    minPx = PULSE_PX; lw = 0.75;
    if isa(a, 'matlab.ui.control.UIAxes')
        ip = a.InnerPosition;
    else
        ip = getpixelposition(a);
        minPx = PULSE_PX / 2; lw = 0.4;                % (a saved page is drawn finer than the screen)
    end
    if ip(3) <= 10 || ip(4) <= 10, continue; end
    yl = a.YLim;
    py = diff(yl) / ip(4);
    b = P.pulses([true, diff(P.pulses) > 0.1]);
    if numel(b) > 1
        nth = max(1, ceil(minPx / (median(diff(b)) * ip(3) / diff(a.XLim))));
        b = b(1:nth:end);
    end
    x = reshape(b(:) + P.on(:)', 1, []);
    plot(a, reshape([x; x; NaN(size(x))], 1, []), ...
        reshape(repmat([yl(2) - 12 * py; yl(2) - 2 * py; NaN], 1, numel(x)), 1, []), 'Color', TMS_PULSE, ...
        'LineWidth', lw, 'HitTest', 'off', 'PickableParts', 'none', 'Tag', 'fphotPulses');
    if ~isempty(P.word)
        text(a, max(x), yl(2) - 7 * py, ['  ' P.word], 'Color', TMS_PULSE, 'FontSize', 8, 'VerticalAlignment', 'middle', ...
            'HitTest', 'off', 'PickableParts', 'none', 'Tag', 'fphotPulses');
    end
    for h = findobj(a, 'Tag', 'fphotTrainNo')', h.Position(2) = yl(2) - 13 * py; end
end
end

function n = PULSE_PX
n = 3;                                                % pixels between two pulse lines, so they don't run together
end

function c = TRAIN_GREY
c = [0.95 0.95 0.95];                                 % First 10 trains' bands (was 0.88, Sam: "lighter grey")
end
%

function setY(a, tag, y)
for p = findobj(a, 'Tag', tag)', p.YData = y([1 1 2 2]); end
end

function n = STRIP_PX
% the strips' height in pixels (Sam: "a little less thick" than the mock-up's 14)
n = 10;
end

function n = STRIP_GAP
n = 2;                                                % pixels between the two lanes
end

function n = STRIP_BOTTOM
n = 3;                                                % pixels from the panel's bottom edge
end

function f = STRIP_FONTS
f = [7 6.5 6];                                        % points, largest first; below 6 white on a strip can't be read
end

function c = STRIP_GREY
c = [0.55 0.55 0.55];                                 % the baseline strip, dark enough for white words (was 0.62)
end

function c = STRIP_AUC
c = [0.35 0.54 0.77];                                 % the AUC strip, likewise (was 0.45 0.63 0.83)
end
%

% SV, December 5, 2026: I added the functions below (the TMS events)
function c = AUC2_BLUE
% TMS train's AUC 2 strip: a darker blue than the AUC strip's, so the two touching windows read apart
c = [0.20 0.36 0.58];
end

function c = TMS_PULSE
% the TMS pulse ticks (v8's blue marks)
c = [0.23 0.47 0.74];
end

function tf = hasAuc2(r)
% a result with a second AUC window (TMS train)
tf = isfield(r, 'w') && isfield(r.w, 'auc2') && ~isempty(r.w.auc2) && isfield(r, 'isTms');
end

% SV, December 7, 2026: I added (Sam's own TMS Whole session baseline)
function [win, txt] = tmsBaseText(bl, W1, tGrid)
% the baseline's windows for the strips (s from the first train; the whole session = the plotted span) and its words
% for the note and the numbers' title (v8's 5 s keeps v8's words)
if isnumeric(bl) && isscalar(bl)
    win = [-bl 0];
    txt = sprintf('the %g s before each recording''s first train', bl);
elseif W1.blWhole
    win = tGrid([1 end]);
    txt = 'the whole session (each recording''s own mean and SD)';
else
    win = W1.blWin;
    parts = arrayfun(@(k) sprintf('%g to %g s', win(k, 1), win(k, 2)), 1:size(win, 1), 'UniformOutput', false);
    txt = [strjoin(parts, ' and '), ' from the first train'];
end
end
%

% SV, December 7, 2026: I added (the saved TMS train page: session d's trace 3 tiles wide, then its AUC panel)
function a = tmsTile(tl, r, c, nD)
nC = 4 * nD;
if c <= nD
    a = nexttile(tl, (r - 1) * nC + 4 * (c - 1) + 1, [1 3]);
else
    a = nexttile(tl, (r - 1) * nC + 4 * (c - nD));
end
end
%

% SV, December 7, 2026: I added the three functions below (1.4.0, the Measure menu and TMS Binned / First 10 trains)
function [name, unit] = measureName(kind)
% the Measure menu's word for a bar's y axis and the head line, and its unit
switch kind
    case 'peak',   name = 'Peak';         unit = 'z';
    case 'trough', name = 'Trough';       unit = 'z';
    case 'below',  name = 'Area below 0'; unit = 'z·s';
    otherwise,     name = 'AUC';          unit = 'z·s';
end
end

function s = windowName(kind, k, win)
% a window's name under its bars: as before 1.4.0 for the area (AUC 0-8 s, AUC 2 0-4 s), else the measure and span
if strcmp(kind, 'auc')
    if k == 1, s = sprintf('AUC %g-%g s', win); else, s = sprintf('AUC 2 %g-%g s', win); end
else
    s = sprintf('%s, %g-%g s', measureName(kind), win);
end
end

% SV, December 7, 2026: I added (First 10 trains as one trace, Sam: "more like the whole session Plot")
function V = firstTrainValues(P, nT, wins)
% each mouse's number for each of the first nT trains in each window (s from the train's start), on its Whole session
% trace: the area under z (unsmoothed, as Whole session's bins), and the Peak, Trough, and Area below 0 of the plotted
% 0.2 s line, so each number is what the line shows; a window the recording doesn't cover stays NaN
V = struct('auc', {}, 'peak', {}, 'trough', {}, 'below', {});
for kw = 1:numel(wins)
    win = wins{kw};
    A = NaN(numel(P), nT); Pk = A; Tr = A; Bl = A;
    for i = 1:numel(P)
        t = P(i).W.t; zr = P(i).W.zRaw; zs = P(i).W.z;
        on = P(i).W.onsets;
        for k = 1:min(nT, numel(on))
            a = on(k) + win(1); b = on(k) + win(2);
            if a < t(1) || b > t(end), continue; end
            m = t >= a & t <= b;
            if nnz(m) < 2, continue; end
            A(i, k) = trapz(t(m), zr(m));
            Pk(i, k) = max(zs(m));
            Tr(i, k) = min(zs(m));
            Bl(i, k) = trapz(t(m), min(zs(m), 0));
        end
    end
    V(kw) = struct('auc', A, 'peak', Pk, 'trough', Tr, 'below', Bl);
end
end
%

function a = setsTile(tl, r, c, nS)
% the saved Binned / First 10 trains page: each session two tile rows, its panels across the first (two tile columns
% each), the two windows' summaries side by side under them (half the width each), so 10 panels keep a readable width
nCol = 2 * nS;
if c <= nS
    a = nexttile(tl, (2 * r - 2) * nCol + 2 * c - 1, [1 2]);
else
    a = nexttile(tl, (2 * r - 1) * nCol + (c - nS - 1) * nS + 1, [1 nS]);
end
end

function a = wholeTile(tl, r, c)
% the saved TMS Whole session page: the trace two tiles wide, the bins one
if c == 1, a = nexttile(tl, (r - 1) * 3 + 1, [1 2]); else, a = nexttile(tl, (r - 1) * 3 + 3); end
end
%

function ys = stripY(yl)
% the baseline and AUC strips: along the bottom of a trace panel, about 1.5% of its height (Sam's red rectangle, then
% "make the bars even thinner. like 75% thinner": 6% -> 1.5%)
R = diff(yl);
ys = yl(1) + [0.012 0.0265] * R;
end

function ys = hitY(yl)
% the strips' click area, taller than the strip so a thin strip is still easy to grab (the 6% strip's height)
R = diff(yl);
ys = yl(1) + [0 0.07] * R;
end
%

function silentMark(ax, file, sz)
% Sam's muted speaker, sz pixels square, just right of the tone line (x = 0) at the top of the panel, whatever the
% panel's shape (worked out from its size in pixels, as fplot.day_labels does)
delete(findobj(ax, 'Tag', 'fphotSilent'));
if isa(ax, 'matlab.ui.control.UIAxes'), ip = ax.InnerPosition; else, ip = getpixelposition(ax); end
if ip(3) <= 0 || ip(4) <= 0, return; end
[im, ~, al] = imread(file);
k = max(1, floor(size(im, 1) / (3 * sz)));             % (3 picture pixels per screen pixel is plenty)
im = im(1:k:end, 1:k:end, :);
al = al(1:k:end, 1:k:end);
xl = ax.XLim; yl = ax.YLim;
px = diff(xl) / ip(3); py = diff(yl) / ip(4);
x0 = 3 * px; y0 = yl(2) - 2 * py;
image(ax, 'XData', [x0, x0 + sz * px], 'YData', [y0, y0 - sz * py], 'CData', im, 'AlphaData', double(al) / 255, ...
    'Tag', 'fphotSilent', 'HitTest', 'off', 'PickableParts', 'none');
end
%

% ======================================================================== helpers
% SV, December 4, 2026: I added (the Behavior view's highlight orange, #d35400)
function c = HL_ORANGE
c = [0.827 0.329 0];
end
%

function w = defaultsFor(it)
% SV, December 5, 2026: I changed
% w = struct('pre', it.pre, 'post', it.post, 'base', it.base, 'auc', it.auc, 'minBout', 5, ...
%     'when', 'whole_session', 'source', 'Sam');
% to this (+ the second AUC window, [] except for TMS train):
w = struct('pre', it.pre, 'post', it.post, 'base', it.base, 'auc', it.auc, 'minBout', 5, ...
    'when', 'whole_session', 'source', 'Sam', 'auc2', it.auc2);
%
% SV, December 7, 2026: I added (the TMS Whole session's second baseline segment, off until ticked; 600 to 650 s is
% just after the trains, inside every PVFP and SDIG recording kept so far)
% SV, December 7, 2026: I changed
% if strcmp(it.id, 'tms_session'), w.base2 = [600 650]; w.base2On = false; end
% to this (Sam's second segment, 600 to 660 s, still off until ticked: "set these baselines as default"):
if strcmp(it.id, 'tms_session'), w.base2 = [600 660]; w.base2On = false; end
%
%
if any(strcmp(it.id, {'platform', 'reward_zone'})), w.when = 'inter_tone_interval'; end
if startsWith(it.source, 'new: windows picked'), w.source = 'Claude'; end
w.shock = 'all';                % SV, December 16, 2026: I added (Tone onset's Shock menu, every tone by default)
end

function n = toneNumbers(v)
switch v
    case '1-3', n = 1:3;
    case '4-6', n = 4:6;
    case '7-9', n = 7:9;
    otherwise, n = 1:99;
end
end

function t = wrapWords(s, n)
% SV, December 3, 2026: I added. s on lines of about n characters, broken between words (for the page's row names)
w = strsplit(s, ' ');
t = {}; cur = '';
for k = 1:numel(w)
    if isempty(cur), cur = w{k};
    elseif numel(cur) + 1 + numel(w{k}) <= n, cur = [cur ' ' w{k}]; %#ok<AGROW>
    else, t{end + 1} = cur; cur = w{k}; %#ok<AGROW>
    end
end
if ~isempty(cur), t{end + 1} = cur; end
end

function a = mkAx(gl, r, c)
a = uiaxes(gl);
a.Layout.Row = r; a.Layout.Column = c;
try a.Toolbar.Visible = 'off'; catch, end
try disableDefaultInteractivity(a); catch, end
end

function t = dayTitle(day, it)
t = day;
% SV, December 3, 2026: I changed
% if startsWith(lower(day), 'hab') && it.tones, t = [day ' (silent tones)']; end
% to this (Sam: "tones don't play for habituation days ... this isn't super clear"; his pick A, say it on the panel;
% also for the entries and exits split by tones):
if startsWith(lower(day), 'hab') && (it.tones || splitByTones(it.id)), t = [day ': silent, no tone plays']; end
%
end

% SV, December 4, 2026: I added the two functions below (Hab only, Sam 2026-12-04)
function e = pooledSide(S, id, prm)
% one side of an entry or exit event (e.g. 'platform_entry') in the silent tones and the ITIs after them together:
% his During tones and Between tones epochs, joined, each event once, in time order
p = fphot.events(S, id, prm);
e = unique([p{1}; p{2}], 'rows');
end

function f = rowIconFor(r, s, colour)
% row s's icon: r.icons{s} = {event id, row} when the rows were changed (Hab only), else the event's own row s
if isfield(r, 'icons') && numel(r.icons) >= s
    f = fphot.row_icon(r.icons{s}{1}, r.icons{s}{2}, colour);
else
    f = fphot.row_icon(r.item.id, s, colour);
end
end
%

% SV, December 3, 2026: I added the two functions below
% SV, December 4, 2026: I changed
% function tf = splitByTones(id)
% % the entry and exit events whose rows are During tones and Between tones (Sam, 2026-12-03)
% tf = any(strcmp(id, {'platform_entry', 'platform_exit', 'reward_entry', 'reward_exit'}));
% end
% to this (+ Reward given, Sam 2026-12-04: "on conflict days, reward given can be seperated into tone and iti"):
function tf = splitByTones(id)
% the events whose rows are During tones and Between tones: the entries and exits (Sam, 2026-12-03), Reward given
tf = any(strcmp(id, {'platform_entry', 'platform_exit', 'reward_entry', 'reward_exit', 'reward_given', 'pokes'}));
end
%

function tf = silentTone(day, it)
% a tone event on a Hab day: the speaker stays off, only the time is marked
tf = startsWith(lower(day), 'hab') && it.tones;
end
%

% SV, December 16, 2026: I added (Sam, 2026-12-16: "for the shocked avoided plots, we need to be more clear about tone
% onset and shock. this is how i previously plotted the data". His old slide names the tone's line and puts a dashed
% line on each side of the shock. The shock's seconds come from the day itself, cs_dur - us_dur to cs_dur, so nothing
% is assumed about the tone's length; a day without shocks (habituation, retrieval) is left unmarked)
function markEvents(a, r, d, yl, w, through)
R = diff(yl);
if isempty(R) || ~isfinite(R) || R <= 0, R = 1; end
if r.item.tones
    text(a, 0, yl(2) - 0.02 * R, ' tone', 'FontSize', 8, 'Color', [0.35 0.35 0.35], ...
        'VerticalAlignment', 'top', 'Tag', 'fphotMarkTone', through{:});
end
if ~isfield(r, 'shockAt') || size(r.shockAt, 1) < d, return; end
s = r.shockAt(d, :);
if any(~isfinite(s)) || s(2) <= -w.pre || s(1) >= w.post, return; end
for q = 1:2
    plot(a, [s(q) s(q)], yl, '--', 'Color', [0.45 0.45 0.45], 'Tag', 'fphotMarkShock', through{:});
end
text(a, s(2), yl(2) - 0.02 * R, ' shock', 'FontSize', 8, 'Color', [0.70 0.23 0.18], 'FontWeight', 'bold', ...
    'VerticalAlignment', 'top', 'Tag', 'fphotMarkShock', through{:});
end
%

function n = nMice(r, g)
% mice of group g with any trial in the plots
mice = {};
for k = 1:numel(r.cell)
    C = r.cell{k};
    if isempty(C), continue; end
    mice = [mice, {C(strcmp({C.group}, r.groups{g})).mouse}]; %#ok<AGROW>
end
n = numel(unique(mice));
end

function band(a, row, x0, x1, col, half)
% every bout of one row as ONE patch (a freezing row can have hundreds of bouts: one object each was slow)
if nargin < 6, half = 0.32; end
if isempty(x0), return; end
x0 = x0(:)'; x1 = x1(:)';
patch(a, [x0; x1; x1; x0], repmat(row + [-half; -half; half; half], 1, numel(x0)), col, 'EdgeColor', 'none');
end

function ticks(a, row, x, col)
% every tick of one row as ONE line (NaN between ticks)
if isempty(x), return; end
x = x(:)';
plot(a, reshape([x; x; NaN(size(x))], 1, []), reshape(repmat(row + [-0.3; 0.3; NaN], 1, numel(x)), 1, []), ...
    'Color', col, 'LineWidth', 0.8);
end

function [xd, yd] = thinMinMax(x, y, nMax)
% at most nMax points for the screen or the page: each stretch keeps its lowest and highest sample, in time order, so
% no peak or dip is lost (decimateMinMax in Sam's PMA_photometry_complete_SVv1 does the same for its plots)
n = numel(y);
if n <= nMax, xd = x; yd = y; return; end
b = ceil(n / floor(nMax / 2));
m = floor(n / b);
Y = reshape(double(y(1:m * b)), b, m);
[~, i0] = min(Y, [], 1); [~, i1] = max(Y, [], 1);
idx = sort([i0; i1], 1) + (0:m - 1) * b;
idx = [idx(:); (m * b + 1:n)'];                     % (the few samples left over at the end, as they are)
xd = x(idx); yd = y(idx);
xd = xd(:)'; yd = yd(:)';
end

function [xb, lo, hi] = thinBand(x, lo, hi, nMax)
% the SEM band with at most nMax points per edge: the lowest lower edge and highest upper edge per stretch
n = numel(lo);
if n <= nMax, xb = x; return; end
b = ceil(n / nMax);
m = floor(n / b);
xb = mean(reshape(x(1:m * b), b, m), 1);
lo = min(reshape(lo(1:m * b), b, m), [], 1);
hi = max(reshape(hi(1:m * b), b, m), [], 1);
end

function [st, en] = runsOf(x)
d = diff([false; logical(x(:)); false]);
st = find(d == 1);
en = find(d == -1) - 1;
end

function c = blueWhiteRed()
n = 128;
up = linspace(0, 1, n)';
c = [[up up ones(n, 1)]; [ones(n, 1) flipud(up) flipud(up)]];
end

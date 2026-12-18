classdef FcxdRetrack < handle
    %FCXDRETRACK  The Run tab's Re-track panel (v1.7.1): recorded sessions tracked again with the live tracker,
    %   faster than live, several at a time, each in its own MATLAB in the background (fcxd_retrack_session).
    %   Sam (2026-11-20): "make the background jobs section a bit shorter ... to make room for another window that
    %   re-runs videos through quicktrack and the ROIs that have already been recorded, but the quicktracking messed
    %   up"; "this window needs to read the computer specs and offer to run videos (at a quicker speed than live) as
    %   many at a time that the computer can reliably track"; layout pick A (stacked under Video jobs); tracker: the
    %   live tracker; "dont delete the old quicktrack data ... make a folder inside the quicktrack folder called
    %   outdated" (the worker does that). Mock-up: the inline widget of 2026-11-20 (Cajal thread).
    %
    %   How many at a time: from this PC's cores and memory (a first guess), then a speed test (Speed test button):
    %   one worker alone, then the guess all together, on the queued sessions' raw videos (the first 30 s, nothing
    %   written). The most that each still tracks at least MinSpeedX times live is kept (P.rtWorkers).
    %   Never while a session records: the workers wait (hold.flag) from Launch until the session has ended; Hold
    %   does the same by hand. After a session is re-tracked, its video job runs again as "Upload again" (the map
    %   gets the video's bars, QuickTrack\ goes to Box, the activity-map PDF is redone), as after a live session.
    %   Files: <CtlDir>\retrack\ (one .json per queued session, its progress .json, hold.flag, cancel flags).
    %
    % SV, November 20, 2026: I added this file.

    properties (Constant)
        MinSpeedX = 1.5          % each worker at least this many times live, or fewer run at once
        TestFrames = 1500        % the speed test: the first 30 s of each video
        StartSec = 300           % a worker that has not reported after this long failed to start
    end

    properties
        App                      % the FCXD_SVv1 app
        Dir = ''                 % <CtlDir>\retrack
        Q = struct('key', {}, 'id', {}, 'sessDir', {}, 'jobFile', {}, 'progress', {}, 'cancel', {}, ...
            'state', {}, 'launched', {}, 'pid', {}, 'msg', {}, 'upload', {})
        U = struct()             % panel controls
        Spec = struct('cores', NaN, 'ramGB', NaN, 'guess', 1)
        Test = struct('phase', 0, 'keys', {{}}, 'n0', 1, 'fps1', NaN, 'msg', '')
        Timer = []
        LastHold = []
        % SV, November 25, 2026: I added
        % (v1.7.4) Ticking: a tick() is running (a second one returns at once); LastTick: when one last started or
        % ended (watchdog() restarts the timer when it has gone quiet)
        Ticking = false
        LastTick = 0
        %
        % SV, December 2, 2026: I added
        % (v1.7.5) The key of the queue row that Run opened in the Run tab, so watchSaved marks that row and not
        % another row for the same session. '' = the Run tab is showing a Watch Sam opened himself, or none.
        WatchKey = ''
        %
        % SV, December 8, 2026: I added
        % (v1.7.8) What show() last drew: the PC line, its tip, Run/Hold, the rows and their colors. show() skips the
        % drawing when they are the same (idle CPU, Sam)
        ShowSig = {}
        %
    end

    methods
        function obj = FcxdRetrack(app, parent)
            obj.App = app;
            obj.Dir = fullfile(app.CtlDir, 'retrack');
            if ~isfolder(obj.Dir), mkdir(obj.Dir); end
            obj.Spec = FcxdRetrack.pcSpecs();
            obj.build(parent);
            obj.load();
            obj.syncHold();
            obj.show();
            % SV, November 25, 2026: I changed
            % obj.Timer = timer('ExecutionMode', 'fixedSpacing', 'Period', 2, 'BusyMode', 'drop', ...
            %     'TimerFcn', @(~, ~) obj.tick(), 'Name', 'FCXD_SVv1 re-track');
            % start(obj.Timer);
            % to this:  (v1.7.4: the same timer, made in startTimer() so watchdog() can make it again)
            obj.startTimer();
            %
        end

        % SV, November 25, 2026: I added
        function startTimer(obj)
            % (v1.7.4) the panel's 2-s tick (a stopped or silent one is deleted first)
            try stop(obj.Timer); delete(obj.Timer); catch, end
            obj.Timer = timer('ExecutionMode', 'fixedSpacing', 'Period', 2, 'BusyMode', 'drop', ...
                'TimerFcn', @(~, ~) obj.tick(), 'Name', 'FCXD_SVv1 re-track');
            obj.LastTick = now;
            start(obj.Timer);
        end

        function watchdog(obj)
            % (v1.7.4) called every 2 s by the app's Video jobs timer. If this panel's own timer has stopped, or has not
            % run a tick for 20 s, it is made again and the log says so. On 2026-11-24 (headless, 9 sessions) every row
            % stayed "starting" for 4 h although the workers had finished: the tick no longer ran. Why the timer went
            % quiet is not known; this brings it back and leaves a line in the log when it happens.
            if obj.Ticking, return; end
            quiet = (now - obj.LastTick) * 86400;
            alive = ~isempty(obj.Timer) && isvalid(obj.Timer) && strcmp(obj.Timer.Running, 'on');
            if alive && quiet < 20, return; end
            r = 'deleted'; n = NaN;
            try r = obj.Timer.Running; n = obj.Timer.TasksExecuted; catch, end
            obj.App.logMsg(sprintf(['Re-track: the panel''s timer had gone quiet (running %s, %g runs, last tick %.0f s ' ...
                'ago); started again.'], r, n, quiet));
            obj.startTimer();
        end
        %

        function delete(obj)
            try stop(obj.Timer); delete(obj.Timer); catch, end
        end

        % ------------------------------------------------------------------ the panel (pick A)
        function build(obj, p)
            g = uigridlayout(p, [3 1]); g.RowHeight = {22, '1x', 26}; g.RowSpacing = 4; g.Padding = [8 6 8 6];
            % SV, December 2, 2026: I changed
            % top = uigridlayout(g, [1 2]); top.Padding = [0 0 0 0]; top.ColumnWidth = {'1x', 84}; top.ColumnSpacing = 6;
            % obj.U.pc = uilabel(top, 'Text', '', 'FontColor', [0.35 0.35 0.35]);
            % to this. (v1.7.5) The choice goes in this row, not the button row, which has no space left and would
            % clip "Clear finished" on a narrow panel.
            top = uigridlayout(g, [1 3]); top.Padding = [0 0 0 0]; top.ColumnWidth = {'1x', 128, 84}; top.ColumnSpacing = 6;
            obj.U.pc = uilabel(top, 'Text', '', 'FontColor', [0.35 0.35 0.35]);
            obj.U.inRunTab = uicheckbox(top, 'Text', 'Show in Run tab', 'Value', obj.isWatchMode(), ...
                'Tooltip', ['Run shows each session being tracked in the Run tab, saves it and goes on to the next, ' ...
                'so the tracking can be checked as it goes. Off = all of them in the background, with no picture.'], ...
                'ValueChangedFcn', @(s, ~) obj.setWatchMode(s.Value));
            %
            obj.U.test = uibutton(top, 'Text', 'Speed test', 'ButtonPushedFcn', @(~, ~) obj.speedTest(), 'Tooltip', ...
                ['Measures how many videos this PC tracks at once, each at least ' num2str(FcxdRetrack.MinSpeedX) ...
                'x live: one alone, then several together, on the queued sessions (first 30 s, nothing saved). ~2-3 min.']);
            obj.U.tbl = uitable(g, 'ColumnName', {'Session', 'Re-track'}, 'RowName', {}, 'Data', cell(0, 2), ...
                'ColumnWidth', {190, 'auto'}, 'ColumnEditable', [false false]);
            % SV, November 21, 2026: I changed
            % b = uigridlayout(g, [1 4]); b.Padding = [0 0 0 0]; b.ColumnSpacing = 6;
            % b.ColumnWidth = {110, 112, 70, '1x'};
            % to this:  (v1.7.3: + Watch, Sam: "an option to track just 1 video at a time to accomodate this manual
            % troubleshooting process")
            b = uigridlayout(g, [1 5]); b.Padding = [0 0 0 0]; b.ColumnSpacing = 6;
            b.ColumnWidth = {104, 104, 54, 64, '1x'};
            %
            uibutton(b, 'Text', 'Add sessions...', 'ButtonPushedFcn', @(~, ~) obj.addSessions(), 'Tooltip', ...
                'Pick recorded sessions to track again (their videos, ROIs, empty box photo and tracking settings)');
            obj.U.sw = uigridlayout(b, [1 2]); obj.U.sw.Padding = [0 0 0 0]; obj.U.sw.ColumnSpacing = 0;
            uibutton(obj.U.sw, 'Text', 'Run', 'ButtonPushedFcn', @(~, ~) obj.setRun(true));
            uibutton(obj.U.sw, 'Text', 'Hold', 'ButtonPushedFcn', @(~, ~) obj.setRun(false));
            uibutton(b, 'Text', 'Stop', 'ButtonPushedFcn', @(~, ~) obj.stopSelected(), 'Tooltip', ...
                'Stop the selected session (nothing is written; its old files stay)');
            % SV, November 21, 2026: I added
            obj.U.watch = uibutton(b, 'Text', 'Watch', 'FontWeight', 'bold', 'ButtonPushedFcn', @(~, ~) obj.watchSelected(), ...
                'Tooltip', ['Re-track the selected session here, in the Run tab: see the tracking as it goes, Stop, change ' ...
                'the settings from any point, then Save track']);
            %
            uibutton(b, 'Text', 'Clear finished', 'ButtonPushedFcn', @(~, ~) obj.clearFinished());
        end

        function show(obj)
            % the PC line, the switch and the list
            P = obj.App.P; S = obj.Spec;
            n = obj.workers();
            if isfield(P, 'rtTested') && ~isempty(P.rtTested) && isfinite(P.rtSpeedX)
                how = sprintf('%d at a time, ~%.1fx live each', n, P.rtSpeedX);
                tip = sprintf('Speed test of %s: %d videos at once, each tracked ~%.1fx faster than live.', P.rtTested, n, P.rtSpeedX);
            else
                how = sprintf('%d at a time (estimate)', n);
                tip = sprintf(['Estimated from this PC''s %d cores and %.0f GB: one per 2 cores, ~2.5 GB each. ' ...
                    'Speed test measures it.'], S.cores, S.ramGB);
            end
            if obj.Test.phase > 0, how = obj.Test.msg; tip = 'Speed test running (nothing is saved).'; end
            % SV, December 8, 2026: I changed
            % obj.U.pc.Text = sprintf('This PC: %d cores, %.0f GB  %s  %s', S.cores, S.ramGB, char(183), how);
            % obj.U.pc.Tooltip = tip;
            % run = obj.isRun();
            % kids = obj.U.sw.Children; tr = kids(strcmp({kids.Text}, 'Run')); th = kids(strcmp({kids.Text}, 'Hold'));
            % tr.BackgroundColor = FCXD_SVv1.ifelse(run, [0.80 0.89 1.00], [0.96 0.96 0.96]);
            % th.BackgroundColor = FCXD_SVv1.ifelse(run, [0.96 0.96 0.96], [1.00 0.89 0.66]);
            % tr.FontWeight = FCXD_SVv1.ifelse(run, 'bold', 'normal'); th.FontWeight = FCXD_SVv1.ifelse(run, 'normal', 'bold');
            % n = numel(obj.Q); D = cell(n, 2); col = zeros(n, 3);
            % for k = 1:n
            %     [D{k, 2}, col(k, :)] = obj.stateText(k);
            %     D{k, 1} = obj.Q(k).id;
            % end
            % to this (v1.7.8, idle CPU: the 2-s tick called this every time and redrew the whole list, its colors and
            % the Run/Hold switch, ~65 ms of drawing per tick with nothing queued. Sam OK'd making the timers cheap when
            % idle, but "i like that it constantly reads the CPU". So the texts are worked out as before, and the drawing
            % is skipped when they are the same as last time):
            pcText = sprintf('This PC: %d cores, %.0f GB  %s  %s', S.cores, S.ramGB, char(183), how);
            run = obj.isRun();
            n = numel(obj.Q); D = cell(n, 2); col = zeros(n, 3);
            for k = 1:n
                [D{k, 2}, col(k, :)] = obj.stateText(k);
                D{k, 1} = obj.Q(k).id;
            end
            sig = {pcText, tip, run, D, col, obj.U.tbl};   % the table itself too: a rebuilt panel is always drawn
            if isequal(sig, obj.ShowSig) && isvalid(obj.U.tbl), return; end
            obj.ShowSig = sig;
            obj.U.pc.Text = pcText;
            obj.U.pc.Tooltip = tip;
            kids = obj.U.sw.Children; tr = kids(strcmp({kids.Text}, 'Run')); th = kids(strcmp({kids.Text}, 'Hold'));
            tr.BackgroundColor = FCXD_SVv1.ifelse(run, [0.80 0.89 1.00], [0.96 0.96 0.96]);
            th.BackgroundColor = FCXD_SVv1.ifelse(run, [0.96 0.96 0.96], [1.00 0.89 0.66]);
            tr.FontWeight = FCXD_SVv1.ifelse(run, 'bold', 'normal'); th.FontWeight = FCXD_SVv1.ifelse(run, 'normal', 'bold');
            %
            t = obj.U.tbl;
            try removeStyle(t); catch, end
            t.Data = D;
            for c = unique(col, 'rows')'
                r = find(ismember(col, c', 'rows'));
                if ~isempty(r) && any(c), try addStyle(t, uistyle('FontColor', c'), 'cell', [r, 2 * ones(numel(r), 1)]); catch, end, end
            end
        end

        function [s, c] = stateText(obj, k)
            q = obj.Q(k);
            % SV, December 2, 2026: I added
            % (v1.7.5) The session on screen in the Run tab keeps its queue state ('waiting') until it saves, so say
            % where it is instead of leaving the row reading "waiting" while Sam watches it being tracked.
            ws = ''; try ws = obj.App.watchingDir(); catch, end
            if ~isempty(ws) && strcmpi(q.sessDir, ws) && ~ismember(q.state, {'done', 'failed', 'cancelled'})
                sp = '';
                try
                    W = obj.App.Watch;
                    if isfinite(W.SpeedX) && W.SpeedX > 0
                        sp = sprintf(' %s %.1fx live', char(183), W.SpeedX);
                    end
                    s = sprintf('in the Run tab %s %.0f%%%s', char(183), ...
                        100 * max(0, W.Next - 1) / max(1, W.nFrames()), sp);
                catch
                    s = 'in the Run tab';
                end
                c = [0.10 0.35 0.75];
                return;
            end
            %
            switch q.state
                case 'waiting', s = 'waiting'; c = [0.45 0.45 0.45];
                case 'starting', s = 'starting MATLAB...'; c = [0.45 0.45 0.45];
                case 'held', s = 'on hold'; c = [0.62 0.42 0.00];
                case 'tracking'
                    P = obj.readProgress(q);
                    s = 'tracking';
                    if ~isempty(P) && isfield(P, 'nFrames') && P.nFrames > 0
                        s = sprintf('%.0f%%', 100 * P.frame / P.nFrames);
                        if isfield(P, 'speedX') && isfinite(P.speedX) && P.speedX > 0
                            s = sprintf('%s %s %.1fx live %s %s left (%s)', s, char(183), P.speedX, char(183), ...
                                FcxdRetrack.mmss(P.secLeft), P.source);
                        end
                    end
                    c = [0.10 0.35 0.75];
                case 'saving', s = 'saving'; c = [0.10 0.35 0.75];
                % SV, November 25, 2026: I changed
                % case 'done', s = ['done ' char(10003) ' ' q.msg]; c = [0.10 0.50 0.20];
                % to this:  (v1.7.4: a failed "Upload again" shows in the row, in orange)
                case 'done'
                    s = ['done ' char(10003) ' ' q.msg]; c = [0.10 0.50 0.20];
                    if startsWith(q.upload, 'failed'), s = [s ' ' char(183) ' Upload again ' q.upload]; c = [0.80 0.40 0.00]; end
                %
                case 'cancelled', s = 'stopped (nothing written)'; c = [0.45 0.45 0.45];
                otherwise, s = ['failed: ' q.msg]; c = [0.80 0.15 0.15];
            end
        end

        % ------------------------------------------------------------------ the queue
        function enqueue(obj, dirs)
            for k = 1:numel(dirs)
                d = dirs{k};
                if any(strcmpi({obj.Q.sessDir}, d) & ~ismember({obj.Q.state}, {'done', 'failed', 'cancelled'}))
                    continue;           % already waiting or running
                end
                [~, id] = fileparts(d);
                key = sprintf('%s_%s', datestr(now, 'yyyymmdd_HHMMSSFFF'), regexprep(id, '[^\w.-]', '_'));
                q = struct('key', key, 'id', id, 'sessDir', d, 'jobFile', fullfile(obj.Dir, [key '.json']), ...
                    'progress', fullfile(obj.Dir, [key '_progress.json']), 'cancel', fullfile(obj.Dir, [key '.cancel']), ...
                    'state', 'waiting', 'launched', 0, 'pid', 0, 'msg', '', 'upload', '');
                obj.Q(end + 1) = q;
                obj.saveItem(numel(obj.Q));
                pause(0.002);
            end
            obj.App.logMsg(sprintf('Re-track: %d session(s) queued.', numel(dirs)));
            obj.tick();
        end

        function tick(obj)
            % every 2 s: hold while recording, workers' states, start the next ones, the speed test, uploads after
            % SV, November 25, 2026: I added
            % (v1.7.4) one tick at a time: a tick called while one runs returns at once. On 2026-11-24 (headless) the
            % timer's tick ran INSIDE enqueue's own tick (the log's scroll lets a due timer run) while the first worker
            % was starting, and both ticks started every 'waiting' session: 2 workers per session, 18 for 9. Reproduced
            % on Cajal 2026-11-25 (dev\v174_plumbing); the log order matches 11-24 line for line.
            if obj.Ticking, return; end
            obj.Ticking = true; obj.LastTick = now;
            cl = onCleanup(@() FcxdRetrack.untick(obj));
            %
            try
                obj.syncHold();
                for k = 1:numel(obj.Q), obj.refresh(k); end
                if obj.Test.phase > 0
                    obj.testTick();
                elseif obj.isRun() && ~obj.App.Running
                    free = obj.workers() - nnz(ismember({obj.Q.state}, {'starting', 'tracking', 'held', 'saving'}));
                    w = find(strcmp({obj.Q.state}, 'waiting'));
                    % SV, November 21, 2026: I added  (v1.7.3: never the session being watched in the Run tab)
                    ws = obj.App.watchingDir();
                    if ~isempty(ws), w = w(~strcmpi({obj.Q(w).sessDir}, ws)); end
                    %
                    % SV, December 2, 2026: I added
                    % (v1.7.5) Sam, 2026-12-02: "when I am re-tracking videos I don't want to have to hit watch. When
                    % re-tracking, I want to see the tracking happen in real time which should happen in the run tab."
                    % So with "Show in Run tab" on, Run opens the first waiting session in the Run tab itself and plays
                    % it (watchStart ends with play()). watchEnded saves it and closes, which frees this branch to open
                    % the next one at the following tick, so a whole list runs through without a button being pressed.
                    % One at a time on purpose: the point is to watch it, and his earlier ask was "an option to track
                    % just 1 video at a time to accomodate this manual troubleshooting process". No background worker
                    % starts in this mode, so the picture is never competing with hidden re-tracks for the disk.
                    if obj.isWatchMode()
                        % SV, December 2, 2026: I added
                        % (v1.7.5) Never take the Run tab from a live camera. The queue is saved to disk and Run is
                        % remembered, so a session left waiting when the app closed is opened again at the next
                        % start, and watchStart stops the camera's idle preview to borrow its view. On a PC with a
                        % camera that would kill the preview Sam is setting up with. Background mode never had this,
                        % because it never touched the Run tab. It waits instead, and opens once the camera is idle.
                        camBusy = false;
                        try camBusy = obj.App.H.cam.IdleLive || obj.App.H.cam.Recording; catch, end
                        if camBusy, ws = 'camera'; end
                        %
                        if isempty(ws) && ~isempty(w)
                            k = w(1);
                            if strcmp(obj.Q(k).state, 'waiting')
                                % SV, December 2, 2026: I added
                                % (v1.7.5) Remember WHICH row this is, by its key, so watchSaved marks this one and
                                % not another row for the same session. A session can legitimately be in the queue
                                % twice (enqueue only skips one that is still waiting or running, so a finished one
                                % can be queued again on purpose). watchSaved searched by sessDir and took the
                                % first match, which could be the older, already-done row: the row actually being
                                % watched then stayed 'waiting', and with Run opening sessions by itself the next
                                % tick started the very same session again, over and over. Seen in
                                % dev\retrack_qc\test_auto_watch_chain.m on 2026-12-02.
                                obj.WatchKey = obj.Q(k).key;
                                %
                                obj.App.watchStart(obj.Q(k).sessDir, true);
                            end
                        end
                        obj.uploads();
                        if isvalid(obj.U.tbl), obj.show(); end
                        return;
                    end
                    %
                    % SV, November 25, 2026: I changed
                    % for k = w(1:min(end, max(0, free))), obj.launch(k, struct()); end
                    % to this:  (v1.7.4: each one still 'waiting' right before it starts)
                    for k = w(1:min(end, max(0, free)))
                        if strcmp(obj.Q(k).state, 'waiting'), obj.launch(k, struct()); end
                    end
                    %
                end
                obj.uploads();
                if isvalid(obj.U.tbl), obj.show(); end
            catch e
                try obj.App.logMsg(['Re-track: ' e.message]); catch, end
            end
        end

        function refresh(obj, k)
            q = obj.Q(k);
            if ~ismember(q.state, {'starting', 'tracking', 'held', 'saving'}), return; end
            P = obj.readProgress(q);
            if isempty(P)
                if (now - q.launched) * 86400 > FcxdRetrack.StartSec
                    obj.Q(k).state = 'failed'; obj.Q(k).msg = 'MATLAB did not start the re-track (no word after 5 min)';
                    obj.saveItem(k);
                end
                return;
            end
            if isfield(P, 'pid') && P.pid > 0, obj.Q(k).pid = P.pid; end
            st = P.state; if strcmp(st, 'starting'), st = 'tracking'; end
            switch st
                case 'done'
                    obj.Q(k).state = 'done'; obj.Q(k).msg = FcxdRetrack.shortDone(P.message);
                    if isempty(obj.Q(k).upload), obj.Q(k).upload = 'pending'; end
                    obj.App.logMsg(['Re-track done: ' P.message]);
                    obj.saveItem(k);
                case {'failed', 'cancelled'}
                    obj.Q(k).state = st; obj.Q(k).msg = P.message;
                    obj.App.logMsg(sprintf('Re-track %s: %s (%s)', st, q.id, P.message));
                    obj.saveItem(k);
                otherwise
                    obj.Q(k).state = st;
                    if ~FcxdRetrack.alive(obj.Q(k).pid)
                        obj.Q(k).state = 'failed'; obj.Q(k).msg = 'its MATLAB stopped unexpectedly (nothing written if it was still tracking)';
                        obj.saveItem(k);
                    end
            end
        end

        function launch(obj, k, extra)
            % one background MATLAB for the session (below-normal priority, minimised)
            q = obj.Q(k);
            job = struct('progress', q.progress, 'holdFlag', fullfile(obj.Dir, 'hold.flag'), 'cancelFlag', q.cancel, ...
                'ctlDir', obj.App.CtlDir, 'source', 'auto', 'write', true, 'maxFrames', Inf);
            for f = fieldnames(extra)', job.(f{1}) = extra.(f{1}); end
            if isinf(job.maxFrames), job.maxFrames = []; end
            jf = q.jobFile; if isfield(extra, 'jobFile'), jf = extra.jobFile; job = rmfield(job, 'jobFile'); end
            fid = fopen(jf, 'w'); fwrite(fid, jsonencode(job), 'char'); fclose(fid);
            if isfile(job.progress), delete(job.progress); end
            % SV, November 25, 2026: I changed
            % obj.startWorker(q.sessDir, jf);
            % obj.Q(k).state = 'starting'; obj.Q(k).launched = now; obj.Q(k).pid = 0;
            % if ~isfield(extra, 'jobFile'), obj.saveItem(k); end
            % to this:  (v1.7.4: marked 'starting' (and saved) BEFORE its worker starts, so nothing that runs meanwhile
            % sees it still 'waiting' and starts a second worker)
            obj.Q(k).state = 'starting'; obj.Q(k).launched = now; obj.Q(k).pid = 0;
            if ~isfield(extra, 'jobFile'), obj.saveItem(k); end
            obj.startWorker(q.sessDir, jf);
            %
        end

        function startWorker(obj, sessDir, jobFile)
            appDir = fileparts(which('FCXD_SVv1'));
            esc = @(s) strrep(s, '''', '''''');
            cmd = sprintf('addpath(''%s''); fcxd_retrack_session(''%s'', ''%s'');', esc(appDir), esc(sessDir), esc(jobFile));
            exe = fullfile(matlabroot, 'bin', computer('arch'), 'MATLAB.exe');
            if ~isfile(exe), exe = fullfile(matlabroot, 'bin', 'matlab.exe'); end
            system(sprintf('start "FCXD_SVv1 re-track" /MIN /BELOWNORMAL "%s" -batch "%s"', exe, cmd));
            obj.App.logMsg(sprintf('Re-track started: %s', sessDir));
        end

        function uploads(obj)
            % after a re-track: the session's video job again as "Upload again" (map with the video's bars, QuickTrack\
            % to Box, the activity-map PDF), when no session records and the session has its .mp4
            if obj.App.Running, return; end
            for k = find(strcmp({obj.Q.upload}, 'pending'))
                q = obj.Q(k);
                mp4 = dir(fullfile(q.sessDir, '*_preprocessed.mp4'));
                if isempty(mp4) || isempty(obj.App.Tools.ffmpeg)
                    obj.Q(k).upload = 'none';
                    obj.App.logMsg(sprintf('Re-track %s: no .mp4 (or no ffmpeg), so the map keeps no video bars and nothing goes to Box.', q.id));
                elseif obj.App.sessionJobBusy(q.id)
                    continue;           % its video job is still running: next tick
                else
                    try
                        % SV, November 25, 2026: I changed
                        % obj.App.requeueSession(q.sessDir, 'upload');
                        % obj.Q(k).upload = 'queued';
                        % to this:  (v1.7.4: 'queued' only when the video job really was queued, else 'failed: <why>' in
                        % the row and the log. v1.7.3 said 'queued' after "ffprobe failed ... No such file")
                        [okq, why] = obj.App.requeueSession(q.sessDir, 'upload');
                        if okq
                            obj.Q(k).upload = 'queued';
                        else
                            obj.Q(k).upload = ['failed: ' why];
                            obj.App.logMsg(sprintf('Re-track %s: Upload again not queued: %s', q.id, why));
                        end
                        %
                    catch e
                        obj.Q(k).upload = 'none'; obj.App.logMsg(['Re-track: upload again not queued: ' e.message]);
                    end
                end
                obj.saveItem(k);
            end
        end

        % ------------------------------------------------------------------ buttons
        function setRun(obj, tf)
            obj.App.setP('rtRun', logical(tf));
            obj.syncHold();
            obj.App.logMsg(sprintf('Re-track: %s.', FCXD_SVv1.ifelse(tf, 'Run', 'Hold (running ones wait, nothing new starts)')));
            obj.show(); obj.tick();
        end

        function stopSelected(obj)
            s = obj.U.tbl.Selection;
            if isempty(s), obj.App.say('Pick a session in the Re-track list first.', 'Re-track'); return; end
            for k = unique(s(:, 1))'
                q = obj.Q(k);
                if ismember(q.state, {'starting', 'tracking', 'held', 'saving'})
                    fid = fopen(q.cancel, 'w'); if fid > 0, fclose(fid); end
                    obj.App.logMsg(['Re-track: stopping ' q.id]);
                elseif strcmp(q.state, 'waiting')
                    obj.Q(k).state = 'cancelled'; obj.saveItem(k);
                end
            end
            obj.show();
        end

        % SV, November 21, 2026: I added
        function watchSelected(obj)
            % v1.7.3: the selected session, re-tracked in the Run tab (Re-track Watch, one at a time)
            s = obj.U.tbl.Selection;
            if isempty(s), obj.App.say('Pick one session in the Re-track list first (Add sessions... adds it).', 'Watch'); return; end
            k = s(1, 1);
            if numel(unique(s(:, 1))) > 1
                obj.App.say('Watch takes one session at a time: pick just one.', 'Watch'); return;
            end
            q = obj.Q(k);
            if ismember(q.state, {'starting', 'tracking', 'held', 'saving'})
                obj.App.say(sprintf('%s is being re-tracked in the background now. Stop it first, then Watch.', q.id), 'Watch');
                return;
            end
            obj.App.watchStart(q.sessDir);
        end

        function watchSaved(obj, sessDir, msg)
            % v1.7.3: a watched session was saved: its row says so (no background run needed any more)
            % SV, December 2, 2026: I changed
            % k = find(strcmpi({obj.Q.sessDir}, sessDir) & ~ismember({obj.Q.state}, {'starting', 'tracking', 'held', 'saving'}), 1);
            % to this. Searching by folder took the FIRST row for that session, which is the wrong one when the
            % session is in the queue twice (enqueue skips only a row still waiting or running, so a finished one
            % can be queued again on purpose). The row actually being watched then stayed 'waiting', and because
            % Run now opens sessions by itself, the next tick started the same session again, and again. The key
            % names the exact row Run opened. Falls back to the old search for a Watch Sam opened himself, which
            % has no key.
            k = [];
            if ~isempty(obj.WatchKey)
                k = find(strcmp({obj.Q.key}, obj.WatchKey), 1);
                obj.WatchKey = '';
            end
            if isempty(k)
                k = find(strcmpi({obj.Q.sessDir}, sessDir) & ~ismember({obj.Q.state}, {'starting', 'tracking', 'held', 'saving', 'done'}), 1);
            end
            if isempty(k)
                k = find(strcmpi({obj.Q.sessDir}, sessDir) & ~ismember({obj.Q.state}, {'starting', 'tracking', 'held', 'saving'}), 1);
            end
            %
            if isempty(k), return; end
            obj.Q(k).state = 'done'; obj.Q(k).msg = msg;
            obj.Q(k).upload = 'pending';        % uploads() queues "Upload again" at the next tick, as after a background run
            obj.saveItem(k); obj.show();
        end
        %

        % SV, December 2, 2026: I added
        % (v1.7.5) A Watch that Run opened was closed without saving: Sam stopped it because the tracking looked
        % wrong. Its row says so and the queue goes on to the next session, instead of opening this one again on
        % the next tick. Nothing was written, so the session's files are exactly as they were.
        function watchCancelled(obj, sessDir)
            k = [];
            if ~isempty(obj.WatchKey)
                k = find(strcmp({obj.Q.key}, obj.WatchKey), 1);
                obj.WatchKey = '';
            end
            if isempty(k)
                k = find(strcmpi({obj.Q.sessDir}, sessDir) & strcmp({obj.Q.state}, 'waiting'), 1);
            end
            if isempty(k), return; end
            obj.Q(k).state = 'cancelled'; obj.Q(k).msg = '';
            obj.saveItem(k);
            try obj.show(); catch, end
            obj.App.logMsg(sprintf('Re-track: %s stopped in the Run tab, nothing written. Pick it again to retry.', ...
                obj.Q(k).id));
        end
        %

        function clearFinished(obj)
            fin = ismember({obj.Q.state}, {'done', 'failed', 'cancelled'}) & ~strcmp({obj.Q.upload}, 'pending');
            d = fullfile(obj.Dir, 'cleared'); if ~isfolder(d), mkdir(d); end
            for k = find(fin)
                % SV, December 8, 2026: I changed
                % for f = {obj.Q(k).jobFile, obj.Q(k).progress}
                % to this (Sam: "when i hit clear jobs both in video jobs and retrack, that means clear. the next time i
                % open fcxd i dont want to see them back in the window." The row's own <key>.item.json, which load()
                % reads at start-up, stayed behind, so every cleared row came back. It moves now, with its .cancel note):
                for f = {obj.Q(k).jobFile, obj.Q(k).progress, fullfile(obj.Dir, [obj.Q(k).key '.item.json']), obj.Q(k).cancel}
                %
                    if isfile(f{1}), try movefile(f{1}, d, 'f'); catch, end, end
                end
            end
            obj.Q(fin) = [];
            obj.show();
        end

        % ------------------------------------------------------------------ add sessions (a window)
        function addSessions(obj)
            A = obj.App;
            root = A.P.dataDir;
            f = uifigure('Name', 'Re-track sessions', 'Position', [200 150 820 540], 'WindowStyle', 'modal');
            g = uigridlayout(f, [4 1]); g.RowHeight = {26, 32, '1x', 30}; g.Padding = [12 10 12 10];
            r1 = uigridlayout(g, [1 3]); r1.Padding = [0 0 0 0]; r1.ColumnWidth = {110, '1x', 80};
            uilabel(r1, 'Text', 'Experiment folder', 'FontWeight', 'bold');
            ed = uieditfield(r1, 'Value', root, 'Editable', 'off');
            uibutton(r1, 'Text', 'Browse...', 'ButtonPushedFcn', @(~, ~) browse());
            note = uilabel(g, 'Text', '', 'FontColor', [0.4 0.4 0.4], 'WordWrap', 'on', 'VerticalAlignment', 'top');
            t = uitable(g, 'ColumnName', {'', 'Session', 'Tracked live', 'Mouse found', 'Video', 'Re-tracked'}, ...
                'RowName', {}, 'ColumnEditable', [true false false false false false], ...
                'ColumnWidth', {28, 260, 90, 90, 80, 'auto'}, 'CellEditCallback', @(~, ~) count());
            r3 = uigridlayout(g, [1 4]); r3.Padding = [0 0 0 0]; r3.ColumnWidth = {'1x', 110, 150, 80};
            uilabel(r3, 'Text', '');
            uibutton(r3, 'Text', 'Pick the red ones', 'ButtonPushedFcn', @(~, ~) pickRed());
            go = uibutton(r3, 'Text', 'Re-track 0 sessions', 'ButtonPushedFcn', @(~, ~) ok(), 'Enable', 'off');
            uibutton(r3, 'Text', 'Cancel', 'ButtonPushedFcn', @(~, ~) delete(f));
            L = [];
            fill(root);

            function fill(d)
                ed.Value = d; note.Text = 'Looking for sessions...'; drawnow;
                ed.Tooltip = d;   % SV, December 5, 2026: I added (v1.7.6, Sam: "any path name i hover over i want to see the whole path")
                L = FcxdRetrack.scanExperiment(d);
                n = numel(L); D = cell(n, 6);
                for k = 1:n
                    D(k, :) = {false, L(k).id, FcxdRetrack.pct(L(k).coverage), FcxdRetrack.pct(L(k).found), L(k).video, L(k).retracked};
                end
                t.Data = D;
                try removeStyle(t); catch, end
                bad = find([L.bad]);
                if ~isempty(bad), try addStyle(t, uistyle('FontColor', [0.80 0.15 0.15]), 'row', bad); catch, end, end
                note.Text = sprintf(['%d sessions. Red: tracked live, or mouse found, under 90%%. "none": no video on this PC. ' ...
                    'Each is re-tracked with its own ROIs, empty box photo and tracking settings; its old results move to ' ...
                    'QuickTrack\\outdated\\.'], n);
                count();
            end
            function browse()
                d = uigetdir(ed.Value, 'Pick the experiment folder (the one that holds the <group>_<Day> folders)');
                figure(f);
                if ~isequal(d, 0), fill(d); end
            end
            function pickRed()
                if isempty(L), return; end
                D = t.Data; D(:, 1) = num2cell([L.bad]' & ~strcmp({L.video}', 'none')); t.Data = D; count();
            end
            function count()
                if isempty(t.Data), n = 0; else, n = nnz([t.Data{:, 1}]); end
                go.Text = sprintf('Re-track %d session%s', n, FCXD_SVv1.ifelse(n == 1, '', 's'));
                go.Enable = FCXD_SVv1.ifelse(n > 0, 'on', 'off');
            end
            function ok()
                sel = [t.Data{:, 1}];
                noVid = sel & strcmp({L.video}, 'none');
                if any(noVid)
                    uialert(f, sprintf('%d picked session(s) have no video on this PC, so they cannot be re-tracked.', nnz(noVid)), 'Re-track');
                    return;
                end
                dirs = {L(sel).dir};
                delete(f);
                obj.enqueue(dirs);
            end
        end

        % ------------------------------------------------------------------ speed test
        function speedTest(obj)
            A = obj.App;
            if obj.Test.phase > 0, return; end
            if A.Running, A.say('Not while a session records.', 'Speed test'); return; end
            if any(ismember({obj.Q.state}, {'starting', 'tracking', 'saving'}))
                A.say('Wait until the running re-tracks have finished (or press Hold and wait for them), then test.', 'Speed test');
                return;
            end
            w = find(strcmp({obj.Q.state}, 'waiting'));
            ok = false(size(w));
            for j = 1:numel(w)
                try [R, ~, why] = FCXD_SVv1.sessionFiles(obj.Q(w(j)).sessDir); ok(j) = isempty(why) && isfile(R.aviPath); catch, end
            end
            w = w(ok);
            if isempty(w)
                A.say('Add the sessions to re-track first (Add sessions...): the test runs on their raw videos.', 'Speed test');
                return;
            end
            n0 = obj.Spec.guess;
            pick = w(mod(0:n0 - 1, numel(w)) + 1);       % n0 videos, the same one again if there are fewer
            obj.Test = struct('phase', 1, 'keys', {{}}, 'n0', n0, 'fps1', NaN, 'msg', 'Speed test: 1 alone...');
            obj.Test.pick = pick;
            obj.testLaunch(pick(1), 1);
            obj.show();
        end

        function testLaunch(obj, k, tag)
            q = obj.Q(k);
            jf = fullfile(obj.Dir, sprintf('speedtest_%d_%d.json', obj.Test.phase, tag));
            pg = fullfile(obj.Dir, sprintf('speedtest_%d_%d_progress.json', obj.Test.phase, tag));
            if isfile(pg), delete(pg); end
            job = struct('progress', pg, 'holdFlag', '', 'cancelFlag', fullfile(obj.Dir, 'speedtest.cancel'), ...
                'ctlDir', '', 'source', 'raw', 'write', false, 'maxFrames', FcxdRetrack.TestFrames);
            fid = fopen(jf, 'w'); fwrite(fid, jsonencode(job), 'char'); fclose(fid);
            obj.startWorker(q.sessDir, jf);
            obj.Test.keys{end + 1} = pg; obj.Test.t0 = now;
        end

        function testTick(obj)
            T = obj.Test;
            P = cellfun(@(f) FcxdRetrack.readJson(f), T.keys, 'UniformOutput', false);
            done = cellfun(@(p) ~isempty(p) && any(strcmp(p.state, {'done', 'failed', 'cancelled'})), P);
            if (now - T.t0) * 86400 > FcxdRetrack.StartSec + 600
                obj.endTest('the speed test took too long; nothing changed'); return;
            end
            if ~all(done), return; end
            fps = cellfun(@(p) FCXD_SVv1.ifelse(strcmp(p.state, 'done'), p.fps, NaN), P);
            if any(isnan(fps))
                bad = P{find(isnan(fps), 1)};
                obj.endTest(['the speed test failed: ' bad.message]); return;
            end
            if T.phase == 1
                obj.Test.fps1 = fps(1);
                if T.n0 <= 1
                    obj.finishTest(1, fps(1)); return;
                end
                obj.Test.phase = 2; obj.Test.keys = {};
                obj.Test.msg = sprintf('Speed test: %d together...', T.n0);
                for j = 1:T.n0, obj.testLaunch(T.pick(j), j); end
            else
                live = 49.972; need = FcxdRetrack.MinSpeedX * live;
                agg = sum(fps); each = min(fps);
                if each >= need
                    n = T.n0; sx = each / live;
                else
                    n = max(1, min(T.n0 - 1, floor(agg / need)));
                    sx = FCXD_SVv1.ifelse(n == 1, T.fps1, agg / n) / live;
                end
                obj.finishTest(n, sx * live);
            end
        end

        function finishTest(obj, n, fps)
            A = obj.App;
            A.setP('rtWorkers', n); A.setP('rtSpeedX', fps / 49.972); A.setP('rtTested', datestr(now, 'yyyy-mm-dd'));
            A.logMsg(sprintf('Re-track speed test: %d at a time, ~%.1fx live each (alone %.1fx).', n, fps / 49.972, obj.Test.fps1 / 49.972));
            obj.endTest('');
        end

        function endTest(obj, msg)
            obj.Test = struct('phase', 0, 'keys', {{}}, 'n0', 1, 'fps1', NaN, 'msg', '');
            if ~isempty(msg), obj.App.logMsg(['Re-track: ' msg]); end
            obj.show();
        end

        % ------------------------------------------------------------------ state
        function n = workers(obj)
            P = obj.App.P;
            if isfield(P, 'rtWorkers') && isfinite(P.rtWorkers) && P.rtWorkers >= 1, n = P.rtWorkers; else, n = obj.Spec.guess; end
        end

        function tf = isRun(obj)
            tf = ~isfield(obj.App.P, 'rtRun') || logical(obj.App.P.rtRun);
        end

        % SV, December 2, 2026: I added
        % (v1.7.5) Sam, 2026-12-02: "when I am re-tracking videos I don't want to have to hit watch. When re-tracking,
        % I want to see the tracking happen in real time which should happen in the run tab."
        function tf = isWatchMode(obj)
            tf = ~isfield(obj.App.P, 'rtWatch') || logical(obj.App.P.rtWatch);
        end

        function setWatchMode(obj, tf)
            obj.App.setP('rtWatch', logical(tf));
            obj.App.logMsg(sprintf('Re-track: %s.', FCXD_SVv1.ifelse(tf, ...
                'each session is shown in the Run tab, then saved, then the next one', ...
                'every session in the background, no picture')));
            obj.show(); obj.tick();
        end
        %

        function syncHold(obj)
            % hold.flag = Hold, or a session recording (the workers wait between chunks)
            hold = ~obj.isRun() || obj.App.Running;
            f = fullfile(obj.Dir, 'hold.flag');
            try
                if hold && ~isfile(f)
                    fid = fopen(f, 'w'); if fid > 0, fprintf(fid, 'hold %s', datestr(now)); fclose(fid); end
                elseif ~hold && isfile(f)
                    delete(f);
                end
            catch
            end
            obj.LastHold = hold;
        end

        function P = readProgress(~, q)
            P = FcxdRetrack.readJson(q.progress);
        end

        function saveItem(obj, k)
            q = obj.Q(k);
            try
                fid = fopen(fullfile(obj.Dir, [q.key '.item.json']), 'w'); fwrite(fid, jsonencode(q), 'char'); fclose(fid);
            catch
            end
        end

        function load(obj)
            % the queue as it was (the app restarted): running workers carry on and report as before
            f = dir(fullfile(obj.Dir, '*.item.json'));
            for k = 1:numel(f)
                % SV, December 8, 2026: I added  (a row cleared before v1.7.7 left its .item.json here, with its job file
                % already in cleared\. Such a row stays cleared: its .item.json joins the rest in cleared\, never shown)
                key = regexprep(f(k).name, '\.item\.json$', '');
                cd0 = fullfile(obj.Dir, 'cleared');
                if isfile(fullfile(cd0, [key '.json'])) || isfile(fullfile(cd0, [key '_progress.json']))
                    for g = {fullfile(obj.Dir, f(k).name), fullfile(obj.Dir, [key '.cancel'])}
                        if isfile(g{1}), try movefile(g{1}, cd0, 'f'); catch, end, end
                    end
                    continue;
                end
                %
                try
                    q = jsondecode(fileread(fullfile(f(k).folder, f(k).name)));
                    if isempty(q.upload), q.upload = ''; end
                    obj.Q(end + 1) = orderfields(q, obj.Q);
                catch
                end
            end
        end
    end

    methods (Static)
        function S = pcSpecs()
            % cores and memory, and a first guess of how many at once: one per 2 cores, ~2.5 GB each with 6 GB left
            % for the rest, at most 6
            S = struct('cores', NaN, 'ramGB', NaN, 'guess', 1);
            try S.cores = feature('numcores'); catch, end
            try [~, m] = memory(); S.ramGB = m.PhysicalMemory.Total / 2^30; catch, end
            g = 6;
            if isfinite(S.cores), g = min(g, floor(S.cores / 2)); end
            if isfinite(S.ramGB), g = min(g, floor((S.ramGB - 6) / 2.5)); end
            S.guess = max(1, g);
        end

        function L = scanExperiment(expDir)
            % the sessions in <expDir>\<group>_<Day>\<session>\ (og_raw_vids and test runs left out), with what the
            % picker shows: tracked live % of the frames, mouse found %, video on this PC, last re-track
            L = struct('dir', {}, 'id', {}, 'coverage', {}, 'found', {}, 'video', {}, 'retracked', {}, 'bad', {});
            if isempty(expDir) || ~isfolder(expDir), return; end
            days = dir(expDir); days = days([days.isdir] & ~startsWith({days.name}, '.'));
            days = days(~ismember(lower({days.name}), lower({FCXD_SVv1.RawDir, FCXD_SVv1.OldRawDir, 'test_runs'})));
            for i = 1:numel(days)
                ss = dir(fullfile(expDir, days(i).name)); ss = ss([ss.isdir] & ~startsWith({ss.name}, '.'));
                for j = 1:numel(ss)
                    d = fullfile(expDir, days(i).name, ss(j).name);
                    if any(strcmpi(ss(j).name, {FCXD_SVv1.OldRawDir, FCXD_SVv1.QtDir})), continue; end
                    try
                        [R, ~, why] = FCXD_SVv1.sessionFiles(d);
                    catch
                        continue;
                    end
                    if isempty(R.matPath), continue; end
                    e = struct('dir', d, 'id', R.id, 'coverage', NaN, 'found', NaN, 'video', 'none', 'retracked', '', 'bad', false);
                    try
                        S = load(R.matPath, 'session_info'); si = S.session_info;
                        if isfield(si, 'live_tracking')
                            lt = si.live_tracking;
                            if isfield(lt, 'framesTracked') && isfield(lt, 'framesRecorded') && lt.framesRecorded > 0
                                e.coverage = 100 * lt.framesTracked / lt.framesRecorded;
                            end
                            if isfield(lt, 'pctFound'), e.found = lt.pctFound; end
                            if isfield(lt, 'retracked') && isfield(lt.retracked, 'date'), e.retracked = lt.retracked.date(1:16); end
                        end
                    catch
                    end
                    [~, an] = fileparts(R.aviPath);
                    if isempty(why) && isfile(R.aviPath)
                        e.video = 'raw .avi';
                    elseif isfile(fullfile(d, [an '_preprocessed.mp4']))
                        e.video = '.mp4';
                    end
                    e.bad = (isfinite(e.coverage) && e.coverage < 90) || (isfinite(e.found) && e.found < 90) || ...
                        (isnan(e.coverage) && isnan(e.found));
                    L(end + 1) = e; %#ok<AGROW>
                end
            end
        end

        function s = pct(v)
            if isfinite(v), s = sprintf('%.0f%%', v); else, s = 'not tracked'; end
        end

        function s = mmss(sec)
            if ~isfinite(sec), s = '?'; return; end
            sec = max(0, round(sec)); s = sprintf('%d:%02d', floor(sec / 60), mod(sec, 60));
        end

        function s = shortDone(msg)
            % "ID: 90000 frames, mouse tracked 98%, track 812 cm, 3.8x live." -> "mouse tracked 98%, 3.8x live"
            s = '';
            t = regexp(msg, 'mouse tracked \d+%', 'match', 'once'); if ~isempty(t), s = t; end
            x = regexp(msg, '[\d.]+x live', 'match', 'once'); if ~isempty(x), s = [s ', ' x]; end
        end

        function P = readJson(f)
            P = [];
            if isempty(f) || ~isfile(f), return; end
            try P = jsondecode(fileread(f)); catch, end
            % NaN is written as null, which comes back empty: back to NaN, so the number checks stay scalar
            if isstruct(P)
                for c = {'fps', 'speedX', 'secLeft', 'frame', 'nFrames', 'pid'}
                    if ~isfield(P, c{1}) || isempty(P.(c{1})), P.(c{1}) = NaN; end
                end
            end
        end

        % SV, November 25, 2026: I added
        function untick(obj)
            % (v1.7.4) the end of a tick (onCleanup in tick, so it runs even if the tick stops on an error)
            try obj.Ticking = false; obj.LastTick = now; catch, end
        end
        %

        function tf = alive(pid)
            tf = true;                      % unknown pid (not reported yet): assume it is starting
            if isempty(pid) || pid <= 0, return; end
            try
                p = System.Diagnostics.Process.GetProcessById(int32(pid));
                tf = ~p.HasExited;
            catch
                tf = false;
            end
        end
    end
end

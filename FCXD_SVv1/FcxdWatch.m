classdef FcxdWatch < handle
    %FCXDWATCH  Re-track Watch (v1.7.3): one recorded session re-tracked in the Run tab's camera view, faster than live,
    %   with Stop, a speed choice, a timeline and settings segments.
    %   Sam, 2026-11-21: "i want to see these videos being tracked at faster speed in the live view tab so i can check
    %   that the tracking is working properly for each video ... there needs to be a stop button so i can adjust the
    %   tracking settings and run it again"; "an option to track just 1 video at a time"; segments: "for certain
    %   segments where the tracking is wrong, i can adjust the settings for just the segment". Picks: settings for that
    %   session only; speed 1x / 2x / as fast as it can; layout A (the player under the video).
    %   Spec: Materials & Methods\PMA Software\FCXD Pipeline\FCXD_SVv1\design\v173 Re-track Watch mode (Sam 2026-11-21).md
    %
    %   The session is read and saved exactly as a background re-track (fcxd_retrack_prep / fcxd_retrack_save); the
    %   tracker is the live tracker. The track can go back: a checkpoint of the tracker every 50 frames
    %   (FcxdLiveTracker.checkpoint / rewind), so stepping back to any frame re-tracks at most 50 frames.
    %   Segments: Seg = [first frame, settings number] rows; settings 1 = the session's own, 2.. = Sam's. "Settings from
    %   here" at frame f: the track from f on is made again with the new settings (later segments are dropped: their
    %   frames are re-tracked anyway). "Back to session's settings" = the same with settings 1.
    %   Saved: QT.retrack.how = 'watch', .segments = [first last settings], .settingsList = the settings used.
    %
    % SV, November 21, 2026: I added this file.

    properties
        App                     % the FCXD_SVv1 app (display: its camera view, tiles, live bar)
        SessDir
        C                       % fcxd_retrack_prep's session
        L                       % the tracker
        Settings = {}           % 1 = the session's own, 2.. = from "Settings from here"
        Seg = [1 1]             % segment starts: [first frame, settings number], sorted
        Cps = {}                % tracker checkpoints, .frame = the last frame tracked (NaN = none yet)
        Next = 1                % the next frame to track
        Cur = 0                 % the frame on screen
        Speed = 3               % 1 = 1x, 2 = 2x, 3 = as fast as it can
        Playing = false
        SeekTo = NaN            % going forward to this frame without showing every frame
        Timer = []
        Dirty = false           % tracked since the last save
        Saved = false
        ActiveIdx = NaN         % the settings the tracker has now
        Acc = 0                 % 1x / 2x: frames owed to the video's clock
        TickT = uint64(0)
        SpeedX = NaN            % measured, x live
        MeasT = []; MeasK = []  % for SpeedX: times and frames of the last ticks
        ShowT = uint64(0)       % the last picture shown (Max: not more than ~20 pictures / s)
        % SV, December 2, 2026: I added
        % (v1.7.5) The last frame the tracker read, kept so showing a picture needs no second read. Max mode used to
        % call showCur(), which reads frame Cur AGAIN: on the .mp4 that is a backwards seek, so h265 re-decodes from
        % the previous keyframe. Measured on Cajal, SDIG_01 HabD1 (dev\retrack_qc\watch_speed_probe.m):
        % 96.45 ms EVERY PICTURE to re-read, against 0.07 ms to draw the frame already in hand. That one re-read was
        % most of Max mode's time, which is why "as fast as it can" ran slower than the 2x setting.
        LastFr = []             % the frame at LastFrK, as read (camera size, one plane)
        LastFrK = 0             % which frame LastFr is (0 = none)
        %
        % SV, December 2, 2026: I added
        % (v1.7.5) Max mode measures what a picture costs ON THIS SCREEN and spaces the pictures so drawing never
        % takes more than PicShare of the time. Sam's floor is 2x live, and the one cost that decides it, the app's
        % own draw, could not be measured from a headless test: there it came out at 2,580 ms a picture, which no
        % screen would show, and the only real evidence (this file's Nov 21 note that drawing every frame halved the
        % speed) puts it near 9 ms, right on the floor at a fixed 11 pictures a second. So the app finds out for
        % itself. A cheap draw keeps ~11 pictures a second; a dear one gives fewer pictures, never slower tracking.
        ShowMsAvg = NaN         % running average of one picture's cost here, ms (NaN = none drawn yet)
        PicGap = 1 / 11         % seconds between pictures in Max mode, worked out from ShowMsAvg
        %
        OnChange = []           % @(w) called after every shown frame / state change (the app's strip)
        OnEnd = []              % @(w) called when the last frame is tracked
        LastError = []          % the last error a tick caught (it stops playing and is logged)
        Busy = false            % a tick is running: a button pressed meanwhile waits for its end (Pending)
        Pending = {}
    end

    properties (Constant)
        CpEvery = 50            % frames between checkpoints
        % SV, December 2, 2026: I changed
        % MaxChunk = 25           % frames per tick at Max (a picture every tick)
        % to this. This, not MaxTrackSec, is what set the picture rate: the Max loop always tracks a whole chunk
        % before it looks at the clock, so 25 frames at ~8 ms each meant 200 ms between pictures, about 4.6 a
        % second, whatever MaxTrackSec said. 8 frames gives about 13 pictures a second, Biobserve Viewer III's own
        % standard. Reading 10 frames at a time costs 2.95 ms a frame against 2.87 at 25, so the smaller chunk is
        % paid for in read time and it is a small price (dev\retrack_qc\watch_chunk_and_rate.m, the curve 5 to 50).
        % Measured with the 10 ms timer gap: chunk 8 gives 13.2 pictures/s at 2.11x, chunk 10 gives 11.0 at 2.20x.
        % 10, not 8, because the blit to the screen is the one cost that cannot be measured headless, and at 13
        % pictures/s a blit of only 5 ms would take 2.11x down to about 1.97x, under the 2x Sam asked for. At 11
        % pictures/s the same blit leaves about 2.08x. 11 pictures/s still reads as moving video, and it is well
        % clear of the 4.6 it managed before.
        MaxChunk = 10           % frames per tick at Max (a picture every tick, ~11 pictures/s)
        %
        SeekChunk = 100         % frames per tick when going forward without showing
        % SV, December 2, 2026: I changed
        % MaxTrackSec = 0.25      % Max: tracking time per tick before a picture is shown (~4 pictures/s; Sam: "Faster, fewer pictures")
        % to this. 0.25 s bought back the 104 ms that each picture wasted re-reading its frame. That re-read is gone,
        % so a picture now costs 4.2 ms with the whole track drawn and 5.0 ms with the 10-s trail, and buying 4
        % pictures a second with a quarter-second of tracking is no longer a trade worth making.
        % 0.07 s gives about 13 pictures a second, which is what Biobserve Viewer III settles on as its own standard
        % ("a frame rate of around 14 pictures per second", its manual, d_acqui_display), and it still leaves
        % 94% of the time for tracking: measured 2.08x live with the whole track on, against 1.23x before.
        MaxTrackSec = 0.05      % Max: tracking time per tick before a picture is shown (one MaxChunk does it)
        % SV, December 2, 2026: I added
        % (v1.7.5) The adaptive picture rate (see ShowMsAvg). 6% leaves 94% of the time for tracking: the measured
        % 2.20x becomes about 2.07x at worst. A picture at least every PicGapMax seconds, however dear, so there is
        % always something to look at.
        PicShare = 0.06         % most of the time Max mode may spend drawing
        PicGapMax = 10          % s, the longest gap between pictures
        %
    end

    methods
        function obj = FcxdWatch(app, sessDir, source)
            if nargin < 3, source = 'auto'; end
            obj.App = app; obj.SessDir = sessDir;
            obj.C = fcxd_retrack_prep(sessDir, source);
            obj.Settings = {obj.C.T};
            obj.L = obj.C.tracker(obj.C.T);
            obj.ActiveIdx = 1;
            obj.Cps = {obj.L.checkpoint()};
            obj.ShowT = tic; obj.TickT = tic;
        end

        function delete(obj)
            obj.stopTimer();
            try obj.C.close(); catch, end
        end

        function n = nFrames(obj)
            n = obj.C.nAll;
        end

        function s = sec(obj, k)
            % frame k's time on the session's clock (s after the camera started)
            k = min(max(1, round(k)), obj.C.nAll);
            s = obj.C.ft(k);
        end

        % ------------------------------------------------------------------ playing
        function play(obj)
            if obj.Next > obj.C.nAll, obj.changed(); return; end
            obj.Playing = true; obj.Acc = 0; obj.TickT = tic; obj.MeasT = []; obj.MeasK = [];
            obj.startTimer();
            obj.changed();
        end

        function stop(obj)
            if obj.defer(@() obj.stop()), return; end
            obj.Playing = false; obj.SeekTo = NaN;
            obj.stopTimer();
            obj.changed();
        end

        function setSpeed(obj, s)
            obj.Speed = min(max(round(s), 1), 3); obj.Acc = 0;
            obj.changed();
        end

        function tick(obj)
            % one timer tick: track (and show) the next frames. A button pressed while it runs (the picture's update
            % can let it in) is done right after it (Pending), never in the middle of tracking
            % SV, December 2, 2026: I added
            % (v1.7.5) A tick already queued when this object was deleted (see changed() above) would read obj.Busy
            % on a dead object. The timer is stopped and deleted by the destructor, but a fire already in the queue
            % still arrives.
            if ~isvalid(obj), return; end
            %
            if obj.Busy, return; end
            obj.Busy = true;
            cleanup = onCleanup(@() obj.tickDone()); %#ok<NASGU>
            obj.tickBody();
        end

        function tickDone(obj)
            % SV, December 2, 2026: I added
            % (v1.7.5) The tick that reaches the last frame calls OnEnd, which in the queue's own Watch saves the
            % track and closes it, and closing deletes this object. The onCleanup in tick() then fired tickDone on
            % a deleted object, and MATLAB printed the caught error with a full stack into Sam's log every time a
            % session finished (seen in dev\retrack_qc\test_auto_watch_chain.m, 2026-12-02). Nothing was actually
            % broken, but an error trace after every session is not something to hand him. Once the object is
            % gone there is nothing to unwind: the Pending queue went with it.
            if ~isvalid(obj), return; end
            %
            obj.Busy = false;
            while ~isempty(obj.Pending)
                p = obj.Pending{1}; obj.Pending(1) = [];
                try p(); catch e, obj.LastError = e; end
            end
        end

        function later = defer(obj, fn)
            % true (and fn kept for after the tick) when a tick is running
            later = obj.Busy;
            if later, obj.Pending{end + 1} = fn; end
        end

        function tickBody(obj)
            try
                if ~isnan(obj.SeekTo)
                    m = min(obj.SeekChunk, obj.SeekTo - obj.Next + 1);
                    if m >= 1, obj.advance(m, false); end
                    if obj.Next > obj.SeekTo || obj.Next > obj.C.nAll
                        obj.SeekTo = NaN; obj.Playing = false; obj.stopTimer();
                        obj.showCur();
                    end
                    obj.changed();
                    return;
                end
                if ~obj.Playing, return; end
                dt = toc(obj.TickT); obj.TickT = tic;
                if obj.Speed < 3
                    obj.Acc = min(obj.Acc + dt * obj.C.LIVE_FPS * obj.Speed, 3 * obj.MaxChunk);
                    m = floor(obj.Acc); obj.Acc = obj.Acc - m;
                    if m >= 1
                        k0 = obj.Next;
                        obj.advance(m, true);
                        obj.measure(obj.Next - k0);
                    end
                else
                    % SV, December 2, 2026: I changed
                    % % Max: track for ~0.15 s, then one picture (drawing every frame halved the speed in the app)
                    % k0 = obj.Next; tw = tic;
                    % while obj.Next <= obj.C.nAll && toc(tw) < obj.MaxTrackSec
                    %     obj.advance(obj.MaxChunk, false);
                    % end
                    % obj.measure(obj.Next - k0);
                    % obj.showCur();
                    % to this. (v1.7.5) Track one short chunk every tick, so Stop and the other buttons still get in
                    % between ticks, but draw only when PicGap has passed since the last picture. PicGap comes from
                    % what pictures really cost on this screen (adaptPic), so drawing stays under PicShare of the time
                    % and the tracking keeps its speed whatever the screen costs. The last frame is always shown.
                    k0 = obj.Next; tw = tic;
                    while obj.Next <= obj.C.nAll && toc(tw) < obj.MaxTrackSec
                        obj.advance(obj.MaxChunk, false);
                    end
                    obj.measure(obj.Next - k0);
                    if toc(obj.ShowT) >= obj.PicGap || obj.Next > obj.C.nAll
                        ts = tic;
                        obj.showCur();
                        if ~isvalid(obj), return; end
                        obj.adaptPic(1000 * toc(ts));
                        obj.ShowT = tic;            % the gap is tracking time AFTER this picture, not including it
                    end
                    %
                end
                if obj.Next > obj.C.nAll
                    obj.Playing = false; obj.stopTimer();
                    obj.changed();
                    if ~isempty(obj.OnEnd), try obj.OnEnd(obj); catch, end, end
                end
            catch e
                obj.Playing = false; obj.SeekTo = NaN; obj.stopTimer();
                obj.LastError = e;
                try obj.App.logMsg(['Re-track Watch: ' e.message]); catch, end
                obj.changed();
            end
        end

        function advance(obj, m, show)
            % track the next m frames (split where a segment starts), keep checkpoints; show the last one
            k = obj.Next; last = min(obj.C.nAll, k + m - 1);
            fr = [];
            while k <= last
                [idx, segEnd] = obj.segAt(k);
                if idx ~= obj.ActiveIdx, obj.applySettings(idx); end
                e = min([last, segEnd, obj.nextCpFrame(k)]);
                fr = obj.C.read(k, e - k + 1);
                if isempty(fr), obj.Next = obj.C.nAll + 1; break; end
                e = k + size(fr, 4) - 1;
                obj.L.step(fr, obj.C.ft(k:e), (k:e)');
                k = e + 1; obj.Next = k;
                if mod(e, obj.CpEvery) == 0 || e == obj.C.nAll, obj.Cps{end + 1} = obj.L.checkpoint(); end
            end
            obj.Dirty = true; obj.Saved = false;
            % SV, December 2, 2026: I changed
            % if ~isempty(fr)
            %     obj.Cur = obj.Next - 1;
            %     if show && (obj.Speed < 3 || toc(obj.ShowT) > 0.05), obj.show(fr(:, :, 1, end), obj.Cur); end
            % end
            % to this. The last frame read is kept, so Max mode can show it without reading it again (104 ms on the
            % .mp4, measured). 1x and 2x already showed the frame in hand, which is why they ran faster than Max.
            if ~isempty(fr)
                obj.Cur = obj.Next - 1;
                obj.LastFr = fr(:, :, 1, end); obj.LastFrK = obj.Cur;
                if show && (obj.Speed < 3 || toc(obj.ShowT) > 0.05), obj.show(obj.LastFr, obj.Cur); end
            end
            %
        end

        function f = nextCpFrame(obj, k)
            % the next checkpoint's frame from k on (chunks end there, so checkpoints sit every CpEvery frames)
            f = ceil(k / obj.CpEvery) * obj.CpEvery;
        end

        % ------------------------------------------------------------------ the timeline
        function seek(obj, f)
            % the frame on screen becomes f (tracked through f): back = to the checkpoint before it and on; forward =
            % tracked on to it in the background (Stop ends that), shown when reached
            if obj.defer(@() obj.seek(f)), return; end
            f = min(max(1, round(f)), obj.C.nAll);
            obj.Playing = false; obj.stopTimer();
            if f < obj.Next
                obj.backTo(f - 1);
                if f >= obj.Next, obj.advance(f - obj.Next + 1, false); end
                obj.showCur();
                obj.changed();
            else
                obj.SeekTo = f;
                obj.startTimer();
                obj.changed();
            end
        end

        function backTo(obj, f)
            % the track kept through frame f (0 = nothing): to the last checkpoint at or before f, then on to f
            fr = cellfun(@(c) c.frame, obj.Cps); fr(isnan(fr)) = 0;
            j = find(fr <= f, 1, 'last'); if isempty(j), j = 1; end
            obj.L.rewind(obj.Cps{j});
            obj.Cps = obj.Cps(1:j);
            obj.Next = fr(j) + 1;
            obj.ActiveIdx = NaN;                     % the settings are applied again at the next frame
            if f >= obj.Next, obj.advance(f - obj.Next + 1, false); end
            obj.Cur = max(0, obj.Next - 1);
        end

        % ------------------------------------------------------------------ segments
        function [idx, segEnd] = segAt(obj, k)
            i = find(obj.Seg(:, 1) <= k, 1, 'last'); if isempty(i), i = 1; end
            idx = obj.Seg(i, 2);
            if i < size(obj.Seg, 1), segEnd = obj.Seg(i + 1, 1) - 1; else, segEnd = obj.C.nAll; end
        end

        function T = settingsAt(obj, k)
            T = obj.Settings{obj.segAt(max(1, k))};
        end

        function settingsFrom(obj, f, T)
            % new settings from frame f on (T = [] : the session's own again). The track before f stays; from f on it
            % is made again (Play)
            if nargin < 3, T = []; end
            if obj.defer(@() obj.settingsFrom(f, T)), return; end
            f = min(max(1, round(f)), obj.C.nAll);
            if nargin < 3 || isempty(T)
                idx = 1;
            else
                obj.Settings{end + 1} = T; idx = numel(obj.Settings);
            end
            S = obj.Seg(obj.Seg(:, 1) < f, :);
            if isempty(S) || S(end, 2) ~= idx, S(end + 1, :) = [f idx]; end
            if isempty(S), S = [1 idx]; end
            obj.Seg = S;
            obj.Playing = false; obj.stopTimer();
            if obj.Next > f, obj.backTo(f - 1); end
            obj.Cur = max(0, f - 1);
            obj.changed();
        end

        function applySettings(obj, idx)
            T = obj.Settings{idx}; trk = obj.L;
            for nm = {'K', 'MinContrast', 'RelContrast', 'MinArea', 'MaxJump', 'SmoothWin', 'Mode'}
                if isfield(T, nm{1}), trk.O.(nm{1}) = T.(nm{1}); end
            end
            trk.rebuild();
            if isfield(T, 'area') && size(T.area, 1) >= 3, trk.setArea(T.area); else, trk.setArea([]); end
            if isfield(T, 'exclude') && ~isempty(T.exclude), trk.setExclude(T.exclude); else, trk.setExclude(obj.C.exclude); end
            obj.ActiveIdx = idx;
        end

        function S = segTable(obj)
            % [first frame, last frame, settings number] per segment
            s = obj.Seg(:, 1); e = [s(2:end) - 1; obj.C.nAll];
            S = [s, e, obj.Seg(:, 2)];
        end

        % ------------------------------------------------------------------ saving
        function R = save(obj)
            % like a background re-track: old files to QuickTrack\outdated\, the new track, map and numbers
            if obj.Next <= obj.C.nAll
                error('fcxd:watch', 'Track the whole video first (Play to the end): %d of %d frames so far.', obj.Next - 1, obj.C.nAll);
            end
            obj.stop();
            ctl = ''; try ctl = obj.App.CtlDir; catch, end
            extra = struct('fps', obj.SpeedX * obj.C.LIVE_FPS, 'how', 'watch', 'segments', obj.segTable(), ...
                'settingsList', {obj.Settings});
            R = fcxd_retrack_save(obj.SessDir, obj.C, obj.L, ctl, extra);
            obj.Dirty = false; obj.Saved = true;
            obj.changed();
        end

        % ------------------------------------------------------------------ showing
        function showCur(obj)
            % SV, December 2, 2026: I changed
            % if obj.Cur < 1, return; end
            % fr = obj.C.read(obj.Cur, 1);
            % if ~isempty(fr), obj.show(fr(:, :, 1, 1), obj.Cur); end
            % to this. The frame wanted is almost always the one the tracker just read, so use it instead of reading
            % it again: 104 ms a picture on the .mp4 (a backwards seek re-decodes from the previous keyframe) against
            % 0.07 ms to draw what is already in hand. Stepping back or seeking still reads, as it must.
            if obj.Cur < 1, return; end
            if ~isempty(obj.LastFr) && obj.LastFrK == obj.Cur
                obj.show(obj.LastFr, obj.Cur); return;
            end
            fr = obj.C.read(obj.Cur, 1);
            if ~isempty(fr)
                obj.LastFr = fr(:, :, 1, 1); obj.LastFrK = obj.Cur;
                obj.show(obj.LastFr, obj.Cur);
            end
            %
        end

        function show(obj, fr, k)
            % the frame (with the track and the mouse), the tiles and the live bar, as during a session
            obj.ShowT = tic; obj.Cur = k;
            A = obj.App;
            if isempty(A), return; end
            t = obj.sec(k);
            try A.H.cam.Badge = obj.badge(t); catch, end
            try A.H.cam.showImage(fr); catch e, obj.LastError = e; end   % (showFrame is the camera's own, private)
            try A.updateTiles(false); catch, end
            try A.LiveBar.update(obj.barStatus(t)); catch, end
            obj.changed();
        end

        function B = badge(obj, t)
            % WATCHING <ID> · speed · time / total (the top-left label on the video)
            sp = {'1x', '2x', 'Max'};
            txt = sprintf('WATCHING  %s  %s  %s  %s  %s / %s', obj.C.Rf.id, char(183), sp{obj.Speed}, char(183), ...
                FcxdWatch.mmss(t), FcxdWatch.mmss(obj.sec(obj.C.nAll)));
            if obj.Speed == 3 && isfinite(obj.SpeedX), txt = sprintf('%s  (%.1fx live)', txt, obj.SpeedX); end
            it = struct('text', txt, 'color', [255 255 255], 'swatch', '', 'swatchColor', [], 'size', 11);
            [rgb, a] = fcxd_overlay_pill(it);
            B = struct('rgb', rgb, 'a', a);
        end

        function S = barStatus(obj, t)
            % a status like the session runner's (fcxd_run_session), from the session file, for the live bar
            ts = obj.C.S.ts;
            inW = @(W) any(t >= W(:, 1) & t < W(:, 2));
            tone = ~isempty(obj.C.tones) && inW(obj.C.tones);
            shock = ~obj.C.pretend && ~isempty(obj.C.shocks) && inW(obj.C.shocks);
            pins = struct('D3', double(tone), 'D4', double(shock), 'D5', 0, 'D6', 0, 'D7', 0, 'D9', 1, 'D13', 0);
            nEv = size(obj.C.tones, 1);
            S = struct('startClock', double(ts.camera_on(1, :)), 'elapsed', t, 'ts', ts, 'pumpTimes', [], ...
                'pokeTimes', [], 'pins', pins, 'pokeOn', false, 'pumpOn', false, ...
                'event', sum(obj.C.tones(:, 1) <= t), 'nEvents', nEv, ...
                'plan', struct('tone', obj.C.tones, 'shock', obj.C.shocks, 'total', obj.sec(obj.C.nAll)));
        end

        function measure(obj, n)
            % the speed now, x live (over the last ~2 s)
            obj.MeasT(end + 1) = now * 86400; obj.MeasK(end + 1) = n;
            keep = obj.MeasT >= obj.MeasT(end) - 2;
            obj.MeasT = obj.MeasT(keep); obj.MeasK = obj.MeasK(keep);
            if numel(obj.MeasT) >= 2
                obj.SpeedX = sum(obj.MeasK(2:end)) / max(obj.MeasT(end) - obj.MeasT(1), eps) / obj.C.LIVE_FPS;
            end
        end

        % SV, December 2, 2026: I added
        function adaptPic(obj, ms)
            % (v1.7.5) A picture just cost ms on this screen. Keep a running average and set the gap so drawing takes
            % at most PicShare of the time: share = draw / (gap + draw) <= PicShare  ->  gap >= draw*(1-s)/s.
            % At 3 ms a picture that is a 47 ms gap, so about 11 pictures a second once the 90 ms tick is counted;
            % at 9 ms it is 141 ms, about 7 a second; at 2.6 s (headless MATLAB) it is the 10 s cap.
            if ~isfinite(ms) || ms < 0, return; end
            if isnan(obj.ShowMsAvg), obj.ShowMsAvg = ms; else, obj.ShowMsAvg = 0.7 * obj.ShowMsAvg + 0.3 * ms; end
            gap = obj.ShowMsAvg / 1000 * (1 - obj.PicShare) / obj.PicShare;
            obj.PicGap = min(obj.PicGapMax, max(0, gap));
        end
        %

        function changed(obj)
            % SV, December 2, 2026: I added
            % (v1.7.5) This object can be deleted part-way through its own work: the tick that reaches the last
            % frame calls OnEnd, which for a Watch the queue opened saves the track and closes it, and closing
            % deletes this object. Anything that runs afterwards and touches a property throws "Invalid or deleted
            % object". tickDone was the first such path and this is the second (reached through play()); seen in
            % dev\retrack_qc\test_auto_watch_chain.m on 2026-12-02, where it stopped the test outright.
            if ~isvalid(obj), return; end
            %
            if ~isempty(obj.OnChange), try obj.OnChange(obj); catch, end, end
        end

        % ------------------------------------------------------------------ the timer
        function startTimer(obj)
            if isempty(obj.Timer) || ~isvalid(obj.Timer)
                % SV, December 2, 2026: I changed
                % obj.Timer = timer('ExecutionMode', 'fixedSpacing', 'Period', 0.03, 'BusyMode', 'drop', ...
                %     'TimerFcn', @(~, ~) obj.tick(), 'Name', 'FCXD_SVv1 re-track watch');
                % to this. fixedSpacing waits a whole Period AFTER each tick ends, so this was 30 ms of idle
                % between ticks. It did not matter at MaxChunk 25, where a tick was 250 ms of work, but it is what
                % stopped a smaller chunk from buying a faster picture rate: measured at chunk 5, 30 of every 74 ms
                % went on the gap, which is why 13 pictures/s came out at only 1.35x live
                % (dev\retrack_qc\watch_chunk_and_rate.m). 10 ms still leaves the event queue a window every tick,
                % which is what the Busy/Pending handling below is for.
                obj.Timer = timer('ExecutionMode', 'fixedSpacing', 'Period', 0.01, 'BusyMode', 'drop', ...
                    'TimerFcn', @(~, ~) obj.tick(), 'Name', 'FCXD_SVv1 re-track watch');
                %
            end
            if strcmp(obj.Timer.Running, 'off'), obj.TickT = tic; start(obj.Timer); end
        end

        function stopTimer(obj)
            try
                if ~isempty(obj.Timer) && isvalid(obj.Timer)
                    stop(obj.Timer); delete(obj.Timer);
                end
            catch
            end
            obj.Timer = [];
        end
    end

    methods (Static)
        function s = mmss(t)
            if ~isfinite(t), s = '--:--'; return; end
            s = sprintf('%02d:%02d', floor(t / 60), floor(mod(t, 60)));
        end
    end
end

classdef FcxdLiveTracker < handle
    %FCXDLIVETRACKER  Live mouse tracking in FCXD_SVv1 (v1.6.0), BIOBSERVE-style, built on QuickTrack.
    %   Sam (2026-11-12/13): track the mouse live during the session like BIOBSERVE: MidBack + head dots,
    %   live time in each ROI, track length, speed, freezing; sliders set before Launch on the live
    %   picture; a brush to black out areas; the whole track in the freezing-map style.
    %   Plan + picks: Materials & Methods\PMA Software\FCXD Pipeline\FCXD_SVv1\design\live_tracking_plan (2026-11-12).md
    %
    %   Method = QuickTrack's (fcxd_quick_track, 'Stage','functions'): empty-box background, gain
    %   correction, background minus frame, threshold (K noise SD / min contrast / animal filter),
    %   blobs >= min size, the thickest blob's body (opening) -> centre = MidBack, 16-direction head score.
    %   Live differences: the mouse is picked per frame (thickness + distance from the last position)
    %   instead of the offline best path, and the head direction is smoothed forwards in time only.
    %   Coordinates: camera px (MATLAB 1-based [x y]), the same frame as the Run tab ROIs.
    %   Freezing: PMA_Analysis's centroid rule (pma.freezing fallback): speed < 0.52 cm/s, at least 10 of
    %   the last 32 frames, bouts >= 0.9 s.
    %
    % SV, November 13, 2026: I added this file.

    properties
        F                       % QuickTrack building blocks
        O                       % options, QuickTrack names (MinArea, MaxJump in mp4 px)
        G                       % geometry (camera -> work grid)
        P                       % thresholds + background
        HasBg     = false
        CamSize   = [1024 768]  % [W H] camera px
        Exclude   = []          % H x W logical, true = never tracked (brush), [] = none
        Area      = []          % N x 2 polygon, camera px; [] = whole picture
        PxPerCm   = 28.8        % camera px per cm (= 18 mp4 px/cm until calibrated)
        Calibrated = false
        Rois      = struct('name', {}, 'poly', {}, 'ref', {})   % camera px; ref 'body' or 'head'
        MinStepCm = 0.5         % SV, November 13, 2026: I added (v1.6.4: track length dead band, cm; pathCum)
        UseHead   = false       % SV, November 13, 2026: I added (v1.6.4: no head dot, zones by MidBack; Sam)
        % SV, November 16, 2026: I added
        % (v1.6.5, Sam 2026-11-16: "i want to keep the port ROI so that we have it and can use it ni analysis posthoc
        % whenever we get the nose point figured out finally. for now, preserve all the code, but in the GUI just put
        % 'under construction' for port for now")
        % ROIs named here are still scored and saved (In, readouts.roi) but are left out of where the freezing
        % happened (they fall to the next ROI or "other") and of "FREEZING now on ..."; the app shows their tile
        % as "under construction"
        ZoneOff   = {}
        % SV, November 18, 2026: I added
        % (v1.6.8, Sam: "for ROI entries and exits, we need to be more stringent. i think they have to exit or enter for
        % at least 1sec for it to count as either"; picks: a setting, default 1 s; entries only, time in ROI stays exact)
        EntryMinSec = 1
        %
        %
        TrkS      = struct('n', 0, 'tot', 0, 'ax', NaN, 'ay', NaN, 'px', NaN, 'py', NaN)   % SV, November 13, 2026: I added (pathCum state)
        FrzThr    = 0.52        % cm/s
        FrzMinDur = 0.9         % s
        FrzWin    = 32          % frames (at 50 fps)
        FrzCount  = 10
        Fps       = 49.972
        PlannedSec = 1800       % session length, for the whole-track colours (start -> end)
        ShowDots  = true        % MidBack / head dots (off after the session: the track stays)
        % history, one row per tracked frame
        N = 0
        T; X; Y; HX; HY; OK; Fr; Spd; Cand; Frz; In
        RX; RY                  % SV, November 26, 2026: I added (v1.7.4: the raw centre of each frame, before smoothing)
        Last = struct()         % last frame's work images (setup views)
        HwTyp = NaN
        % SV, November 25, 2026: I added
        % (v1.7.4. Re-track check of Fib.PMA TrainD1, and Sam: "anytime there are straight lines that show up in the
        % track, this is cause for concern". The track jumped onto the fibre patch cord while the mouse sat in a corner
        % (PMA_02 9 times, PMA_04 4, PMA_09 once), and it held a wrong dark spot at the top edge for 47 s while the
        % mouse was in plain view (PMA_05 11:28). Shape cost = 3 x thinness + 2 x over-thickness - 0.8 x head cap, as
        % before; 0 = the mouse's usual half-width. Limits in cm, measured on TrainD1 against an independent finder
        % (dev\retrack_qc\analyze_cands.m, 4,717 candidates): a whole mouse has a half-width of 17-20 work px (~2 cm) and
        % a body of 1,600-2,200 work px^2; one half hidden in a corner 3.6-7.6 px; the fibre, tether, tail and rail
        % mostly 2-3 px. A first version earlier today used limits relative to HwTyp, but HwTyp drifted 4-9 fold within
        % a session (it learned from whatever was tracked), so "thin" meant something different minute to minute.)
        MinHalfCm   = 0.25      % a blob whose half-width (largest inscribed circle) is under this is never the mouse
                                % (0.38 lost PMA_02's half-hidden corner mouse, ~0.3 cm, for 12% of the session)
        HwRangeCm   = [1.4 2.4] % the mouse's usual half-width (HwTyp) is kept in this range: it can't drift to a cable's
        LostNearCm  = 6         % a blob farther than this from the last position must be a clear mouse (the mouse can't
                                % cover 6 cm between frames; PMA_09 19:46 and PMA_05's rail drift jumped 7-20 cm 1-3 frames
                                % after a loss)
        LostGapSec  = 0         % ... applied after this long without a position (0 = always; 0.1 s let those through)
        ClearShape  = 0.5       % a clear mouse: shape cost <= this
        ClearAreaCm2 = 10       % ... and a body of at least this many cm^2
        SwitchShape = 1.0       % the chosen blob's shape cost above this and a clear mouse elsewhere: take the clear mouse
        % (after the all-Days run, 2026-11-26 00:2x. TrainD2 PMA_09: the half-hidden mouse in a corner (half-width 0.9-1.4 cm,
        % 5-9 cm^2, compact) was refused for minutes because it was far from where the track was lost and not a "clear"
        % mouse; and the cable close to the camera looked thick and big enough to pass as "clear", pulling the track onto
        % it for 111 s. Elongation = body area / half-width^2: 3-10 for 95% of whole mice, 2-20 half-hidden, 20-84 cable)
        ClearElong  = 12        % a clear mouse is also compact (elongation <= this)
        LostLongSec = 1         % after this long without a position, a plausible mouse anywhere restarts the track:
        PlausHalfCm = 0.6       %   half-width >= this,
        PlausAreaCm2 = 3        %   body >= this many cm^2,
        PlausElong  = 12        %   and compact (elongation <= this)
        % SV, November 26, 2026: I added
        % (Fib.PMA PMA_08/09: at the lit reward port the mouse's fur turns white in the glare, and on the dark platform the
        % dark mouse is barely darker than the plate, so only pieces of it stay "darker than the empty box": its front and
        % its rear, 5-6 cm^2 each, 4-5 cm apart, taking turns one per frame at the detection threshold. The track hopped
        % between them and the map drew dozens of straight lines; Sam: "anytime you have a lot of straightlines that
        % terminate in the same area, more than likely there is a tracking bug in that area")
        MergeCm     = 5         % a chosen blob smaller than MergeFrac x MergeAreaCm2 takes in the other mouse-thick blobs
        MergeFrac   = 0.6       % (half-width >= PlausHalfCm) whose centres are within MergeCm, and the small pieces
        MergeAreaCm2 = 18       % chosen in the last MergeSec within MergeCm: the position is their area-weighted centre.
        MergeSec    = 0.2       % A whole mouse is 18-26 cm^2 (TrainD1, analyze_cands); fixed, as AreaTyp learns from the
                                % pieces themselves (Retr PMA_08: 6.6-9.4 cm^2). 0 = off (MergeCm 0)
        PieceBuf    = zeros(0, 4)   % recent small pieces: t, x, y, area (work px)
        MergeMinCm  = 1.5       % ... only pieces at least this far from the chosen one: another piece of the mouse, not
                                % the same blob a moment ago (full self-test T25, 2026-11-26: a lone small dot got
                                % averaged with its own last 0.2 s, which nudged a still dot's track length)
        %
        Check = struct()        % SV, November 26, 2026: I added (v1.7.4: the last tracking check, trackCheck)
        SmoothRaw = false       % SV, November 26, 2026: I added (v1.7.4: true = Smoothing averages the raw centres, see addFrame)
        AreaTyp = NaN           % (logged only) the mouse's usual body size, work px
        % (Sam 2026-11-25 on PMA_05 TrainD1's two wrong stretches: "no position") frames [first last; ...] that get no
        % position whatever the picture shows; Re-track's job field 'blank' sets it, QT.retrack.blankFrames records it
        BlankFrames = zeros(0, 2)
        LogCands = false        % true = keep every frame's candidates in CandLog (for tuning; off in the app)
        % SV, December 9, 2026: I added
        % (v1.7.8, the 5th Flr rig on 2026-12-09, and Sam's OK there to "set all the size rules from that mouse": "ok
        % this is probably good". The mouse rules above are in cm. In an EZM still on the FCXD box's scale the mouse
        % measured 2.6-3.7 cm2, under PlausAreaCm2 3 and far under ClearAreaCm2 10, so once lost it was never found
        % again: 6 of 8 test frames tracked, 8 of 8 at the right scale. When Auto measures a mouse smaller than any real
        % mouse at the current scale (RefMouseCm2), the scale must be off, and the SIZE rules (MinHalf, Plaus, Clear,
        % HwRange) use the scale the mouse implies instead: MouseScale = measured / RefMouseCm2. It is 1, i.e. no
        % change at all, for any mouse that measures RefMouseCm2 or more, as every FCXD box mouse does at the box's own
        % scale. It never makes a rule stricter. Distances, speed and the track length keep the calibrated scale.)
        MouseScale = 1
        RefMouseCm2 = 6         % a mouse seen from above is ~6.6-20 cm2 (the box's 2000-6000 mp4 px2 at 17.4 px/cm)
        CandLog = []            % one row per frame: frameNo best gap HwTyp AreaTyp, then per candidate (3): x y hw area Es dPerFrame
        CandN = 0               % rows of CandLog used
        %
        HeadAcc = zeros(1, 16)
        LastXY = [NaN NaN]; LastT = -Inf
        % drawing caches
        WholeRGB = []; WholeMask = []; FrzDrawn = 0; WholeN = 0; WholePrev = 0
        Pills = struct()
    end

    methods
        function obj = FcxdLiveTracker(camSize)
            if nargin > 0 && ~isempty(camSize), obj.CamSize = camSize; end
            if exist('fcxd_quick_track', 'file') ~= 2          % QuickTrack sits in the app's subfolder
                addpath(fullfile(fileparts(mfilename('fullpath')), 'QuickTrack'));
            end
            obj.F = fcxd_quick_track('', 'Stage', 'functions');
            obj.O = FcxdLiveTracker.defaultOptions();
            obj.rebuild();
            obj.reset();
        end

        function rebuild(obj)
            % geometry + thresholds from the options (keeps the background)
            o = obj.O; o.Mask = []; o.BarH = 76;
            obj.G = obj.F.makeGeom(obj.CamSize(1), obj.CamSize(2), false, o);
            if isempty(obj.P), obj.P = struct(); end
            obj.P = obj.F.makeParams(obj.G, o, obj.P);
            obj.P.mask = obj.workMask();
        end

        function setOption(obj, name, v)
            % slider names: K, MinContrast, RelContrast, MinArea, MaxJump, SmoothWin, Mode
            obj.O.(name) = v;
            obj.rebuild();
        end

        function setExclude(obj, ex)
            % brush mask (camera px, true = excluded)
            if isempty(ex) || ~any(ex(:)), obj.Exclude = []; else, obj.Exclude = logical(ex); end
            obj.P.mask = obj.workMask();
        end

        function setArea(obj, poly)
            obj.Area = poly;
            obj.P.mask = obj.workMask();
        end

        function setBackground(obj, frames)
            % frames: H x W x n uint8 (empty box), ideally ~25 frames over ~0.5 s
            n = size(frames, ndims(frames));
            if ismatrix(frames), n = 1; end
            fr = reshape(frames, size(frames, 1), size(frames, 2), 1, n);
            [B, BX] = obj.F.prepFrames(fr, obj.P);
            obj.P = obj.F.bgFromStack(B, BX, obj.P, struct('BgPrct', 90));
            obj.HasBg = true;
        end

        function setRois(obj, names, polys)
            % ROIs from the Run tab (camera px). Reward / port are scored by the head (BIOBSERVE's
            % per-zone reference point; head-poke ports), everything else by MidBack.
            obj.Rois = struct('name', {}, 'poly', {}, 'ref', {});
            for k = 1:numel(names)
                ref = 'body';
                % SV, November 13, 2026: I changed
                % if any(strcmpi(names{k}, {'reward', 'port'})), ref = 'head'; end
                % to this:
                % (v1.6.4, Sam: "the head tracking point is wrong almost the entire time, maybe we should just
                % get rid of it". Measured on 2 real Fib.PMA videos: the head dot jumped > 2 cm in one frame
                % 40-69 times a minute while the body was still. Every zone is scored by the MidBack now;
                % UseHead = true brings the head back)
                if obj.UseHead && any(strcmpi(names{k}, {'reward', 'port'})), ref = 'head'; end
                %
                obj.Rois(end + 1) = struct('name', names{k}, 'poly', double(polys{k}), 'ref', ref);
            end
            obj.In = false(size(obj.T, 1), numel(obj.Rois));
        end

        function reset(obj)
            % new session: clear the track (settings and background stay)
            n0 = 200000;
            obj.N = 0;
            obj.T = NaN(n0, 1); obj.X = obj.T; obj.Y = obj.T; obj.HX = obj.T; obj.HY = obj.T;
            obj.RX = obj.T; obj.RY = obj.T;   % SV, November 26, 2026: I added (v1.7.4 raw centre)
            obj.Spd = obj.T; obj.Fr = zeros(n0, 1);
            obj.OK = false(n0, 1); obj.Cand = obj.OK; obj.Frz = obj.OK;
            obj.In = false(n0, numel(obj.Rois));
            obj.HeadAcc = zeros(1, 16); obj.LastXY = [NaN NaN]; obj.LastT = -Inf;
            obj.PieceBuf = zeros(0, 4);   % SV, November 26, 2026: I added (the recent small pieces)
            obj.Check = struct();         % SV, November 26, 2026: I added (the tracking check)
            obj.WholeRGB = []; obj.WholeMask = []; obj.FrzDrawn = 0; obj.WholeN = 0; obj.WholePrev = 0;
            obj.PrevOn = false; obj.RunStart = 1; obj.FrzMarked = 0;
            obj.TrkS = FcxdLiveTracker.pathStart();   % SV, November 13, 2026: I added (v1.6.4)
        end

        % SV, November 21, 2026: I added
        % (v1.7.3, Re-track Watch, Sam: "for certain segments where the tracking is wrong, i can adjust the settings for
        % just the segment": the track can go back to an earlier frame and be tracked again from there)
        function c = checkpoint(obj)
            % the per-frame memory after the last tracked frame (small: no history copied; the history is append-only)
            c = struct('N', obj.N, 'HwTyp', obj.HwTyp, 'LastXY', obj.LastXY, 'LastT', obj.LastT, 'HeadAcc', obj.HeadAcc, ...
                'PrevOn', obj.PrevOn, 'RunStart', obj.RunStart, 'FrzMarked', obj.FrzMarked, 'frame', NaN);
            if obj.N > 0, c.frame = obj.Fr(obj.N); end
            c.PieceBuf = obj.PieceBuf;   % SV, November 26, 2026: I added (v1.7.4 merge of a mouse in pieces)
        end

        function rewind(obj, c)
            % back to checkpoint c: the rows after it are cleared, the freezing marks made after it undone (a freezing
            % run that was going on is marked again as it goes on), the cached whole-track picture redrawn
            n = c.N; e = numel(obj.T);
            if n < e
                obj.T(n + 1:e) = NaN; obj.X(n + 1:e) = NaN; obj.Y(n + 1:e) = NaN; obj.HX(n + 1:e) = NaN; obj.HY(n + 1:e) = NaN;
                obj.RX(n + 1:e) = NaN; obj.RY(n + 1:e) = NaN;   % SV, November 26, 2026: I added (v1.7.4 raw centre)
                obj.Spd(n + 1:e) = NaN; obj.Fr(n + 1:e) = 0;
                obj.OK(n + 1:e) = false; obj.Cand(n + 1:e) = false; obj.In(n + 1:e, :) = false;
            end
            obj.Frz(c.FrzMarked + 1:e) = false;
            obj.N = n; obj.HwTyp = c.HwTyp; obj.LastXY = c.LastXY; obj.LastT = c.LastT; obj.HeadAcc = c.HeadAcc;
            obj.PrevOn = c.PrevOn; obj.RunStart = c.RunStart; obj.FrzMarked = c.FrzMarked;
            % SV, November 26, 2026: I added (v1.7.4 merge of a mouse in pieces; a checkpoint from before v1.7.4 has none)
            if isfield(c, 'PieceBuf'), obj.PieceBuf = c.PieceBuf; else, obj.PieceBuf = zeros(0, 4); end
            %
            obj.WholeRGB = []; obj.WholeMask = []; obj.FrzDrawn = 0; obj.WholeN = 0; obj.WholePrev = 0;
            obj.TrkS = FcxdLiveTracker.pathStart();
        end
        %

        function r = step(obj, frames, times, frameNo, keepViews)
            % frames: H x W x n (or H x W x 1 x n) uint8; times: n x 1 s since the session start;
            % frameNo: n x 1 frame numbers (for the saved track). keepViews: keep the last frame's
            % filter images for the Setup views.
            if nargin < 4 || isempty(frameNo), frameNo = NaN(numel(times), 1); end
            if nargin < 5, keepViews = false; end
            r = struct('ok', false, 'xy', [NaN NaN], 'head', [NaN NaN]);
            if ~obj.HasBg || isempty(frames), return; end
            if ndims(frames) == 3, frames = reshape(frames, size(frames, 1), size(frames, 2), 1, []); end
            n = size(frames, 4);
            [S, Smax] = obj.F.prepFrames(frames, obj.P);
            if keepViews
                [M, ~, D, BW, bodies] = obj.F.processStack(S, obj.P, false, Smax);
                obj.Last = struct('S', S(:, :, end), 'D', D(:, :, end), 'BW', BW(:, :, end), 'body', bodies(end), ...
                    'thr', max(obj.P.K * obj.P.sigma, obj.P.minC));
            else
                M = obj.F.processStack(S, obj.P, false, Smax);
            end
            for k = 1:n
                r = obj.addFrame(M(k, :), times(k), frameNo(k));
            end
        end

        % SV, November 13, 2026: I changed
        % function R = readouts(obj, tones)
        %     % live numbers (tones: K x 2 [on off] s since the session start, for freezing per tone)
        %     if nargin < 2, tones = zeros(0, 2); end
        % to this:
        % (v1.6.2, Sam's tile row A: entries split into tone / ITI, shocks avoided, track in cm)
        function R = readouts(obj, tones, shocks)
            % live numbers. tones: K x 2 [on off] s since the camera start (every CS window, CS+ and CS-),
            % for freezing per tone and entries during tone; shocks: J x 2 [on off], for shocks avoided
            if nargin < 2, tones = zeros(0, 2); end
            if nargin < 3, shocks = zeros(0, 2); end
        %
            n = obj.N; R = struct();
            R.n = n;
            % SV, November 13, 2026: I added  (v1.6.2)
            % SV, November 13, 2026: I changed
            % R.shock = struct('done', 0, 'avoided', 0, 'unknown', 0);
            % to this:  (v1.6.4: + shocked, lost; see shockVerdict)
            R.shock = struct('done', 0, 'avoided', 0, 'unknown', 0, 'shocked', 0, 'lost', 0);
            %
            R.trackCm = 0;
            %
            % SV, November 16, 2026: I added
            % (v1.6.5, Sam 2026-11-16, port "under construction": its numbers below are still computed (by the
            % MidBack) and saved, but marked NOT valid here, so a saved readouts never passes for a real port count)
            R.notValid = obj.ZoneOff;
            %
            if n == 0
                % SV, November 13, 2026: I changed
                % R.elapsed = 0; R.roi = struct('name', {}, 'sec', {}, 'pct', {}, 'entries', {}, 'ref', {});
                % to this:
                R.elapsed = 0; R.roi = struct('name', {}, 'sec', {}, 'pct', {}, 'entries', {}, 'ref', {}, ...
                    'entriesTone', {}, 'entriesIti', {});
                %
                R.trackM = 0; R.speedNow = NaN; R.speedAvg = NaN; R.frzPct = 0; R.frzSec = 0; R.frzNow = false;   % SV, November 16, 2026: I added R.frzSec = 0 (v1.6.6)
                R.frzWhere = zeros(1, 0); R.frzNowWhere = ''; R.toneFrz = NaN(size(tones, 1), 1); R.pctFound = 0;
                R.frzInRoi = NaN(1, numel(obj.Rois)); R.frzTonePct = NaN; R.frzItiPct = NaN;   % SV, November 17, 2026: I added (v1.6.7)
                return;
            end
            t = obj.T(1:n); dt = [0; min(diff(t), 0.2)];
            % SV, November 13, 2026: I changed
            % el = max(t(end) - t(1), eps);
            % to this:
            % (v1.6.1, Sam's rig screenshot: PLATFORM 3085%, FREEZING 9213%. The camera's clock restarted 3.7 s
            % before the end (the Preview button restarted the camera, see FcxdCamera.previewIdle), so
            % last - first time was 3.7 s. The time tracked is now the sum of the frame steps: never > 100%)
            dt(dt < 0) = 0;
            el = max(sum(dt), eps);
            %
            R.elapsed = t(end);
            R.pctFound = 100 * mean(obj.OK(1:n));
            % SV, November 13, 2026: I changed
            % R.roi = struct('name', {}, 'sec', {}, 'pct', {}, 'entries', {}, 'ref', {});
            % for k = 1:numel(obj.Rois)
            %     in = obj.In(1:n, k);
            %     R.roi(k) = struct('name', obj.Rois(k).name, 'sec', sum(dt(in)), 'pct', 100 * sum(dt(in)) / el, ...
            %         'entries', sum(diff([false; in]) == 1), 'ref', obj.Rois(k).ref);
            % end
            % to this:
            % (v1.6.2, Sam: "n entries during tone and n entries during iti". An entry counts at the frame
            % it starts; tone = inside a CS window; ITI = all other time, baseline and post hold included)
            R.roi = struct('name', {}, 'sec', {}, 'pct', {}, 'entries', {}, 'ref', {}, 'entriesTone', {}, 'entriesIti', {});
            for k = 1:numel(obj.Rois)
                in = obj.In(1:n, k);
                % SV, November 18, 2026: I changed
                % s0 = find(diff([false; in]) == 1);
                % to this:  (v1.6.8, Sam: in or out for at least EntryMinSec (setting, default 1 s) to count; see visits)
                s0 = FcxdLiveTracker.visits(in, t, obj.EntryMinSec);
                %
                dur = false(size(s0));
                for q = 1:size(tones, 1), dur = dur | (t(s0) >= tones(q, 1) & t(s0) <= tones(q, 2)); end
                R.roi(k) = struct('name', obj.Rois(k).name, 'sec', sum(dt(in)), 'pct', 100 * sum(dt(in)) / el, ...
                    'entries', numel(s0), 'ref', obj.Rois(k).ref, 'entriesTone', sum(dur), 'entriesIti', sum(~dur));
            end
            % shocks avoided (Sam: "out of the shocks that have already played, what fraction of those did
            % quick track have the mouse in the platform ROI for the entire shock period"): a finished shock
            % counts as avoided if the MidBack is in the platform ROI on every tracked frame from shock on to
            % shock off. If tracking lost the mouse during it (no tracked frame, or a gap > 0.5 s), it is
            % "unknown" and counted neither way. PMA_Analysis has no such measure (checked 2026-11-13).
            pk = find(strcmpi({obj.Rois.name}, 'platform'), 1);
            % SV, November 13, 2026: I changed
            % for q = 1:size(shocks, 1)
            %     on = shocks(q, 1); off = shocks(q, 2);
            %     if ~isfinite(off) || t(end) < off, continue; end          % not over yet
            %     R.shock.done = R.shock.done + 1;
            %     ii = find(t >= on & t <= off & obj.OK(1:n));
            %     if isempty(pk) || isempty(ii) || max(diff([on; t(ii); off])) > 0.5
            %         R.shock.unknown = R.shock.unknown + 1;
            %     elseif all(obj.In(ii, pk))
            %         R.shock.avoided = R.shock.avoided + 1;
            %     end
            % end
            % to this:
            % (v1.6.4, Sam: "there was one trial where the mouse jumped in response to the shock so much that
            % the tracking lost it, and didn't count that as an unsuccessful avoid". Rule: shockVerdict)
            R.shock.lost = 0;
            onPlat = false(n, 1); if ~isempty(pk), onPlat = obj.In(1:n, pk); end
            for q = 1:size(shocks, 1)
                on = shocks(q, 1); off = shocks(q, 2);
                if ~isfinite(off) || t(end) < off, continue; end          % not over yet
                R.shock.done = R.shock.done + 1;
                v = FcxdLiveTracker.shockVerdict(t, obj.OK(1:n), onPlat, on, off, ~isempty(pk));
                R.shock.(v) = R.shock.(v) + 1;
            end
            %
            ok = obj.OK(1:n);
            x = obj.X(1:n); y = obj.Y(1:n);
            % SV, November 13, 2026: I changed
            % st = hypot(diff(x), diff(y)); st(~(ok(1:end - 1) & ok(2:end)) | isnan(st)) = 0;
            % st(st > obj.maxJumpCam()) = 0;
            % R.trackM = sum(st) / obj.PxPerCm / 100;
            % to this:
            % (v1.6.4, Sam: "when the mouse is stationary, the midback point still kind of vibrates over one
            % point, and that length is counted as tracklength". A step counts only once the MidBack is more
            % than MinStepCm from the last COUNTED point (not the previous frame, which would drop slow
            % walking). Measured on Fib.PMA HabD1 videos: see FcxdLiveTracker.pathCum)
            % (incremental: only the frames added since the last call, so it stays cheap all session)
            if obj.TrkS.n > n, obj.TrkS = FcxdLiveTracker.pathStart(); end
            [~, obj.TrkS] = FcxdLiveTracker.pathCum(x, y, ok, obj.maxJumpCam(), obj.MinStepCm * obj.PxPerCm, obj.TrkS);
            R.trackM = obj.TrkS.tot / obj.PxPerCm / 100;
            %
            R.trackCm = 100 * R.trackM;     % SV, November 13, 2026: I added (v1.6.2, Sam: "track should be in cm")
            sp = obj.Spd(1:n);
            recent = t >= t(end) - 0.5 & ~isnan(sp);
            R.speedNow = mean(sp(recent)); R.speedAvg = mean(sp(~isnan(sp)));
            fz = obj.Frz(1:n);
            R.frzPct = 100 * sum(dt(fz)) / el;
            R.frzSec = sum(dt(fz));   % SV, November 16, 2026: I added (v1.6.6, Sam 2026-11-16: "also the freezing counter can have a live time count same as the ROIs platform and reward")
            R.frzNow = fz(end);
            % where the freezing happened: each ROI (its own reference point), then "other"
            nf = max(sum(dt(fz)), eps);
            w = zeros(1, numel(obj.Rois) + 1); used = false(n, 1);
            for k = 1:numel(obj.Rois)
                if any(strcmpi(obj.Rois(k).name, obj.ZoneOff)), continue; end   % SV, November 16, 2026: I added (v1.6.5, port under construction)
                in = obj.In(1:n, k) & fz & ~used; w(k) = 100 * sum(dt(in)) / nf; used = used | in;
            end
            w(end) = 100 * sum(dt(fz & ~used)) / nf;
            R.frzWhere = w;
            R.frzNowWhere = '';
            if R.frzNow
                R.frzNowWhere = 'elsewhere';
                for k = 1:numel(obj.Rois)
                    % SV, November 16, 2026: I changed
                    % if obj.In(n, k), R.frzNowWhere = ['on ' obj.Rois(k).name]; break; end
                    % to this:  (v1.6.5, port under construction)
                    if obj.In(n, k) && ~any(strcmpi(obj.Rois(k).name, obj.ZoneOff)), R.frzNowWhere = ['on ' obj.Rois(k).name]; break; end
                    %
                end
            end
            R.toneFrz = NaN(size(tones, 1), 1);
            for k = 1:size(tones, 1)
                in = t >= tones(k, 1) & t <= tones(k, 2);
                if any(in), R.toneFrz(k) = 100 * sum(dt(in & fz)) / max(sum(dt(in)), eps); end
            end
            % SV, November 17, 2026: I added
            % (v1.6.7, Sam: "i want to see freezing quantified for platform and reward ROIs, and then tone and iti";
            % "% of that time": frzInRoi(k) = % of the time in ROI k (its own reference point) spent freezing, NaN
            % before the mouse was ever in it; frzTonePct = % of all tone time (every CS window) spent freezing;
            % frzItiPct = % of the other time (baseline and post hold included, as entriesIti); NaN before any)
            R.frzInRoi = NaN(1, numel(obj.Rois));
            for k = 1:numel(obj.Rois)
                in = obj.In(1:n, k);
                if any(dt(in) > 0), R.frzInRoi(k) = 100 * sum(dt(in & fz)) / sum(dt(in)); end
            end
            tn = false(n, 1);
            for k = 1:size(tones, 1), tn = tn | (t >= tones(k, 1) & t <= tones(k, 2)); end
            R.frzTonePct = NaN; R.frzItiPct = NaN;
            if any(dt(tn) > 0), R.frzTonePct = 100 * sum(dt(tn & fz)) / sum(dt(tn)); end
            if any(dt(~tn) > 0), R.frzItiPct = 100 * sum(dt(~tn & fz)) / sum(dt(~tn)); end
            %
        end

        % SV, November 13, 2026: I changed
        % function rgb = decorate(obj, rgb, whole)
        %     % draw the track onto a camera-size RGB frame: last 10 s trail or the whole session so far
        %     % (freezing-map style, pma.freezing_map: picture at 40% over white, MidBack coloured jet by
        %     % time, freezing as black squares), then the MidBack (green) and head (white) dots
        %     n = obj.N;
        %     if whole
        %         rgb = uint8(0.4 * double(rgb) + 0.6 * 255);
        %         obj.updateWhole(size(rgb));
        %         if ~isempty(obj.WholeMask)
        %             m = repmat(obj.WholeMask, 1, 1, 3);
        %             rgb(m) = obj.WholeRGB(m);
        %         end
        %     elseif n > 1
        %         t = obj.T(1:n);
        %         a = find(t >= t(end) - 10, 1);
        %         ii = a:n; ii = ii(obj.OK(ii));
        %         if numel(ii) > 1
        %             rgb = FcxdLiveTracker.polyline(rgb, [obj.X(ii) obj.Y(ii)], [70 140 255], 2, obj.maxJumpCam());
        %         end
        %     end
        %     if n > 0 && obj.OK(n) && obj.ShowDots
        %         C = fcxd_palette();
        %         rgb = FcxdLiveTracker.square(rgb, [obj.X(n) obj.Y(n)], C.pump, 6, true);
        %         if ~isnan(obj.HX(n)), rgb = FcxdLiveTracker.square(rgb, [obj.HX(n) obj.HY(n)], [255 255 255], 5, true); end
        %     end
        % end
        % to this:
        % (v1.6.1, Sam recording: "the live image should NOT be faded, it should be full ... the overlayed
        % tracklength can also be more faded ... the point is to be able to watch the mouse behavior live in
        % good resolution. everything else is extra." live = true while recording: the picture stays at full
        % contrast, the whole track is see-through (35%), the 10-s trail thin (1 px) and see-through (55%),
        % and the dots are bigger with a dark ring. After the session (live = false) the whole track is the
        % freezing-map style, as before.)
        function rgb = decorate(obj, rgb, whole, live)
            if nargin < 4, live = false; end
            n = obj.N;
            if whole
                if ~live, rgb = uint8(0.4 * double(rgb) + 0.6 * 255); end
                obj.updateWhole(size(rgb));
                % SV, December 2, 2026: I changed
                % if ~isempty(obj.WholeMask)
                %     m = repmat(obj.WholeMask, 1, 1, 3);
                %     if live
                %         % SV, November 13, 2026: I changed
                %         % rgb(m) = uint8(0.35 * double(obj.WholeRGB(m)) + 0.65 * double(rgb(m)));
                %         % to this:
                %         % (v1.6.2, Sam's pick B: 2-px line, half see-through)
                %         % rgb(m) = uint8(0.5 * double(obj.WholeRGB(m)) + 0.5 * double(rgb(m)));
                %         %
                %         % SV, November 13, 2026: I changed
                %         % rgb(m) = uint8(0.5 * double(obj.WholeRGB(m)) + 0.5 * double(rgb(m)));
                %         % to this:
                %         % (v1.6.4, Sam: "can you make the live tracklength line more transparent": 30% line)
                %         rgb(m) = uint8(0.3 * double(obj.WholeRGB(m)) + 0.7 * double(rgb(m)));
                %         %
                %     else
                %         rgb(m) = obj.WholeRGB(m);
                %     end
                % end
                % to this. SAME PIXELS, far less work. repmat built a 3-channel logical the size of the frame
                % (1024x768x3 = 2.4 million elements) and the masked blend walked all of it, every picture, to paint a
                % track that fills only 0.3-2% of the frame. Measured on Cajal, SDIG_01 HabD1
                % (dev\watch_whole_track_cost.m): 30-80 ms a picture, against 5 ms for the 10-s trail, which put
                % "Whole track" below 1.5x live and made it unwatchable at speed. Linear indices touch only the
                % track's own pixels instead. The arithmetic and the blend weights are unchanged, so the picture is
                % identical: rgb(repmat(mask,1,1,3)) is exactly [rgb(idx); rgb(idx+HW); rgb(idx+2*HW)].
                % Sam asked for Whole track to be on by default on 2026-12-02, which is what made this worth fixing.
                if ~isempty(obj.WholeMask)
                    idx = find(obj.WholeMask);
                    HW = size(rgb, 1) * size(rgb, 2);
                    for c = 1:3
                        ii = idx + (c - 1) * HW;
                        if live
                            % (v1.6.4, Sam: "can you make the live tracklength line more transparent": 30% line)
                            rgb(ii) = uint8(0.3 * double(obj.WholeRGB(ii)) + 0.7 * double(rgb(ii)));
                        else
                            rgb(ii) = obj.WholeRGB(ii);
                        end
                    end
                end
                %
            elseif n > 1
                t = obj.T(1:n);
                a = find(t >= t(end) - 10, 1);
                ii = a:n; ii = ii(obj.OK(ii));
                if numel(ii) > 1
                    if live
                        [~, idx] = FcxdLiveTracker.polyline(rgb, [obj.X(ii) obj.Y(ii)], [70 140 255], 1, obj.maxJumpCam());
                        cc = [70 140 255];
                        % SV, November 13, 2026: I changed
                        % for c = 1:3, ch = rgb(:, :, c); ch(idx) = uint8(0.55 * cc(c) + 0.45 * double(ch(idx))); rgb(:, :, c) = ch; end
                        % to this:  (v1.6.4, Sam: "more transparent": the 10-s trail too, 35%)
                        for c = 1:3, ch = rgb(:, :, c); ch(idx) = uint8(0.35 * cc(c) + 0.65 * double(ch(idx))); rgb(:, :, c) = ch; end
                        %
                    else
                        rgb = FcxdLiveTracker.polyline(rgb, [obj.X(ii) obj.Y(ii)], [70 140 255], 2, obj.maxJumpCam());
                    end
                end
            end
            if n > 0 && obj.OK(n) && obj.ShowDots
                C = fcxd_palette();
                if live
                    rgb = FcxdLiveTracker.square(rgb, [obj.X(n) obj.Y(n)], [0 0 0], 10, true);
                    rgb = FcxdLiveTracker.square(rgb, [obj.X(n) obj.Y(n)], C.pump, 8, true);
                    % SV, November 13, 2026: I changed
                    % if ~isnan(obj.HX(n))
                    % to this:  (v1.6.4: no head dot unless UseHead)
                    if obj.UseHead && ~isnan(obj.HX(n))
                    %
                        rgb = FcxdLiveTracker.square(rgb, [obj.HX(n) obj.HY(n)], [0 0 0], 8, true);
                        rgb = FcxdLiveTracker.square(rgb, [obj.HX(n) obj.HY(n)], [255 255 255], 6, true);
                    end
                else
                    rgb = FcxdLiveTracker.square(rgb, [obj.X(n) obj.Y(n)], C.pump, 6, true);
                    % SV, November 13, 2026: I changed
                    % if ~isnan(obj.HX(n)), rgb = FcxdLiveTracker.square(rgb, [obj.HX(n) obj.HY(n)], [255 255 255], 5, true); end
                    % to this:  (v1.6.4: no head dot unless UseHead)
                    if obj.UseHead && ~isnan(obj.HX(n)), rgb = FcxdLiveTracker.square(rgb, [obj.HX(n) obj.HY(n)], [255 255 255], 5, true); end
                    %
                end
            end
        end
        %

        function Q = trackTable(obj, barH, picWH)
            % the track so far in _preprocessed.mp4 px (MATLAB 1-based, bar included), like QuickTrack
            n = obj.N;
            sx = picWH(1) / obj.CamSize(1); sy = picWH(2) / obj.CamSize(2);
            toX = @(x) (x - 0.5) * sx + 0.5; toY = @(y) (y - 0.5) * sy + 0.5 + barH;
            Q = struct();
            Q.frame = obj.Fr(1:n); Q.t = obj.T(1:n);
            Q.MidBack = [toX(obj.X(1:n)) toY(obj.Y(1:n))]';
            Q.MidBackRaw = [toX(obj.RX(1:n)) toY(obj.RY(1:n))]';   % SV, November 26, 2026: I added (v1.7.4: before smoothing)
            Q.Head = [toX(obj.HX(1:n)) toY(obj.HY(1:n))]';
            Q.ok = obj.OK(1:n)'; Q.freezing = obj.Frz(1:n)'; Q.speed_cm_s = obj.Spd(1:n)';
            Q.barH = barH; Q.mp4Size = [picWH(1), picWH(2) + barH];
            Q.coords = 'mp4 px, MATLAB 1-based [x;y], bar included (same frame as rois.mp4)';
            Q.params = obj.O; Q.pxPerCmCamera = obj.PxPerCm; Q.calibrated = obj.Calibrated;
            Q.method = 'FcxdLiveTracker (live, per-frame choice) on fcxd_quick_track building blocks';
            % SV, November 13, 2026: I added
            % (v1.6.4) what the Run-tab tiles were computed from, so the video's bottom stats bar
            % (fcxd_stats_bar) gives the same numbers: per-frame "in ROI k" (each ROI's own reference
            % point), the ROI names and reference points, and the camera size (track length in cm)
            Q.In = obj.In(1:n, :); Q.roiNames = {obj.Rois.name}; Q.roiRefs = {obj.Rois.ref};
            Q.camSize = obj.CamSize;
            Q.minStepCm = obj.MinStepCm;     % track length dead band (pathCum)
            Q.zoneOff = obj.ZoneOff;         % SV, November 16, 2026: I added (v1.6.5: ROIs shown as "under construction")
            Q.entryMinSec = obj.EntryMinSec; % SV, November 18, 2026: I added (v1.6.8: the entry rule the tiles used)
            %
            % SV, November 26, 2026: I added  (v1.7.4, Sam's pick A: the tracking check, long straight lines and the spot
            % they end in, fcxd_track_check; camera px, the spot is circled on the map)
            try
                Q.check = obj.trackCheck();
            catch e
                Q.check = struct('text', ['Tracking check not done: ' e.message], 'flagged', false, 'spotFlag', false);
            end
            %
        end

        % SV, November 26, 2026: I added
        function R = trackCheck(obj)
            % (v1.7.4) fcxd_track_check on the track so far, camera px; kept in obj.Check for the map
            n = obj.N;
            R = fcxd_track_check(obj.Fr(1:n), obj.X(1:n), obj.Y(1:n), obj.OK(1:n), obj.T(1:n), obj.PxPerCm, obj.O.SmoothWin, ...
                struct('raw', [obj.RX(1:n) obj.RY(1:n)]));    % the raw centre (smoothing fix, 2026-11-26)
            R.coords = 'camera px';
            obj.Check = R;
        end
        %

        % SV, November 13, 2026: I added
        function R = autoLook(obj, frames)
            % (v1.6.5, Sam's pick B: Auto for Threshold, Animal filter and Min size, "watching 10 s") what the
            % mouse looks like against the empty-box background in these frames: how much darker than the
            % floor (median over its pixels, grey levels), the floor's brightness, its size (mp4 px^2).
            % Permissive detection (just above the camera noise, no Animal filter); the biggest blob per
            % frame counts as the mouse if it is >= 600 mp4 px^2 (under a third of the smallest mouse body,
            % ~2000). frames: H x W x n uint8, camera px
            % SV, December 9, 2026: I added
            % (v1.7.8: no longer the biggest blob. The darkest blob of at least 300 mp4 px2 is the mouse, see below)
            %
            R = struct('n', 0, 'found', 0, 'dark', NaN, 'floor', NaN, 'area', NaN, 'sigma', NaN);
            if ~obj.HasBg || isempty(frames), return; end
            if ndims(frames) == 3, frames = reshape(frames, size(frames, 1), size(frames, 2), 1, []); end
            n = size(frames, 4); R.n = n; R.sigma = obj.P.sigma;
            P2 = obj.P; P2.K = 0; P2.minC = max(3 * obj.P.sigma, 4); P2.relC = 0;
            [S, Smax] = obj.F.prepFrames(frames, P2);
            [~, ~, D, BW] = obj.F.processStack(S, P2, false, Smax);
            px2 = obj.G.pxs ^ 2;
            dk = NaN(n, 1); ar = NaN(n, 1);
            for k = 1:n
                cc = bwconncomp(BW(:, :, k), 8);
                if cc.NumObjects == 0, continue; end
                % SV, December 9, 2026: I changed
                % np = cellfun(@numel, cc.PixelIdxList); [m, j] = max(np);
                % if m * px2 < 600, continue; end
                % to this:
                % (v1.7.8, Zoe's real EZM video from the 5th Flr rig, 2026-12-09: that camera is about 4 x less noisy
                % than the OFT's, so this look's threshold fell to 4 grey levels, and the floor seen through the middle
                % of the ring, about 8 grey levels darker than in the empty box photo, became one 80,000 mp4 px2 blob
                % with the mouse joined to it. Taken as the mouse, it set Min size to 13,000 against a mouse of ~800.
                % The mouse is the darkest thing in the box, so the blob is now the one with the darkest pixels, not the
                % biggest. The size floor is 300 mp4 px2, since the EZM mouse there was only ~800.
                % "The darkest pixels" = the mean of its 20 darkest, the same count for every blob: self-test T49 showed
                % that a percentile of each blob (first version) ranks a huge joined blob below a small dark object,
                % since the mouse is only a sliver of the huge one)
                Dk = D(:, :, k);
                np = cellfun(@numel, cc.PixelIdxList) * px2;
                pk = zeros(1, cc.NumObjects);
                for q = find(np >= 300)
                    sv = sort(Dk(cc.PixelIdxList{q}), 'descend');
                    pk(q) = mean(sv(1:min(20, numel(sv))));
                end
                [mx, j] = max(pk);
                if mx <= 0, continue; end
                %
                % SV, November 16, 2026: I changed
                % Dk = D(:, :, k); dk(k) = median(Dk(cc.PixelIdxList{j})); ar(k) = m * px2;
                % to this:
                % (self-test T26, 2026-11-16: the permissive blob (just above the camera noise, after the smoothing)
                % also took in the blurred rim and the cable: 2.1 x the synthetic mouse's size, so Auto's Min size
                % came out at half a mouse and its "darker than the floor" too small. The mouse = the blob's pixels
                % at least half as dark as its darkest tenth (the body); its size and darkness from those)
                % SV, December 9, 2026: I changed
                % Dk = D(:, :, k); px = cc.PixelIdxList{j}; dv = Dk(px);
                % core = dv >= 0.5 * prctile(dv, 90);
                % dk(k) = median(dv(core)); ar(k) = nnz(core) * px2;
                % to this:
                % (v1.7.8, the same EZM video: the darkest tenth of the joined blob was the faint floor, so its "body"
                % was the floor too. The body is now found around the blob's darkest pixel: first the connected part
                % at least half as dark as the blob's darkest pixels, then, as before, the connected part at least
                % half as dark as THAT body's darkest tenth. The first step only finds which pixels are the body; the
                % second is the November 16 rule above applied to the body alone, so a mouse with nothing joined to it
                % measures as it did before)
                px = cc.PixelIdxList{j}; dv = Dk(px);
                [~, ip] = max(dv); thr = 0.5 * mx;
                for pass = 1:2
                    cm = false(size(Dk)); cm(px(dv >= thr)) = true;
                    c2 = bwconncomp(cm, 8);
                    q = find(cellfun(@(z) any(z == px(ip)), c2.PixelIdxList), 1);
                    core = c2.PixelIdxList{q};
                    thr = 0.5 * prctile(Dk(core), 90);
                end
                dk(k) = median(Dk(core)); ar(k) = numel(core) * px2;
                %
                %
            end
            ok = ~isnan(dk); R.found = nnz(ok);
            % SV, November 16, 2026: I changed
            % if R.found > 0, R.dark = median(dk(ok)); R.area = median(ar(ok)); end
            % bg = obj.P.bg; R.floor = median(bg(obj.P.mask));
            % to this:  (T26: double, the sliders refuse a single)
            if R.found > 0, R.dark = double(median(dk(ok))); R.area = double(median(ar(ok))); end
            bg = obj.P.bg; R.floor = double(median(bg(obj.P.mask)));
            R.sigma = double(R.sigma);
            %
        end

        function thr = thresholdUsed(obj)
            % (v1.6.5) the grey-level drop that really counts as mouse: max(K x camera noise, Threshold)
            s = NaN; if obj.HasBg, s = obj.P.sigma; end
            thr = max(obj.O.K * s, obj.O.MinContrast);
            if isnan(thr), thr = obj.O.MinContrast; end
        end

        function [found, area] = mouseIn(obj, img)
            % (v1.6.4, Confirm ROIs' guard: "if the app can tell something mouse-sized is in the box now")
            % the tracker's own detection on one frame against the current background: threshold, min
            % size, tracking area and brush mask, exactly as while tracking; nothing is added to the track.
            % img: H x W uint8. area = the biggest candidate's area (work px)
            found = false; area = 0;
            if ~obj.HasBg || isempty(img), return; end
            fr = reshape(img(:, :, 1), size(img, 1), size(img, 2), 1, 1);
            [S, Smax] = obj.F.prepFrames(fr, obj.P);
            M = obj.F.processStack(S, obj.P, false, Smax);
            found = M(1, 1) > 0;
            if found, area = M(1, 4); end
        end
        %

        function v = maxJumpCam(obj)
            v = obj.O.MaxJump * obj.CamSize(1) / 640;      % mp4 px per frame -> camera px
        end
    end

    methods (Access = private)
        function m = workMask(obj)
            % tracking area minus the brush, on the work grid
            gm = obj.G;
            m = true(gm.h, gm.w);
            f = gm.f;
            [U, V] = meshgrid(1:gm.w, 1:gm.h);
            cx = (U - 0.5) * f + 0.5; cy = (V - 0.5) * f + 0.5;
            if ~isempty(obj.Area) && size(obj.Area, 1) >= 3
                m = m & inpolygon(cx, cy, obj.Area(:, 1), obj.Area(:, 2));
            end
            if ~isempty(obj.Exclude)
                ex = obj.Exclude(gm.rows, gm.cols);
                ex = reshape(mean(mean(reshape(double(ex), f, gm.h, f, gm.w), 1), 3), gm.h, gm.w) >= 0.5;
                m = m & ~ex;
            end
        end

        function r = addFrame(obj, row, t, frameNo)
            % per-frame choice among the candidate blobs, then head, speed, ROIs, freezing
            NC = 28; K = (numel(row) - 1) / NC;
            f = obj.G.f; toCam = @(u) (u - 0.5) * f + 0.5;
            % SV, November 25, 2026: I added  (v1.7.4: frames set to "no position", BlankFrames)
            if ~isempty(obj.BlankFrames) && any(frameNo >= obj.BlankFrames(:, 1) & frameNo <= obj.BlankFrames(:, 2))
                row(1) = 0;
            end
            %
            best = 0; bestCost = Inf;
            hw = NaN(1, K);
            % SV, November 25, 2026: I changed
            % if row(1) > 0
            %     if isnan(obj.HwTyp)
            %         obj.HwTyp = row(1 + 4);                          % first thickest blob
            %     end
            %     sigma = obj.maxJumpCam() / f / 3;                    % work px per frame
            %     gap = t - obj.LastT;
            %     for j = 1:K
            %         v = row(1 + (j - 1) * NC + (1:NC));
            %         if isnan(v(1)), continue; end
            %         hw(j) = v(4);
            %         thin = max(0, 1 - v(4) / obj.HwTyp); thick = max(0, v(4) / obj.HwTyp - 1.5);
            %         E = 3 * thin + 2 * thick - 0.8 * (v(12) == 1);
            %         if all(isfinite(obj.LastXY)) && gap < 1
            %             d = hypot(v(1) - obj.LastXY(1), v(2) - obj.LastXY(2)) / max(1, gap * obj.Fps);
            %             E = E + min((d / sigma) ^ 2 / 2, 12);
            %         end
            %         if E < bestCost, bestCost = E; best = j; end
            %     end
            % end
            % to this:  (v1.7.4, limits in cm: a blob thinner than MinHalfCm never wins (fibre, tether, tail, rail);
            % HwTyp stays within HwRangeCm; after the mouse was lost, a blob far from where it was lost must be a clear
            % mouse; a clear mouse elsewhere replaces a poor blob)
            Es = Inf(1, K); clr = false(1, K);
            if row(1) > 0
                % SV, December 9, 2026: I changed
                % wpc = obj.PxPerCm / f;                               % work px per cm
                % to this:  (v1.7.8, see MouseScale: the mouse's own size, when it measures smaller than any mouse)
                wpc = obj.PxPerCm / f * sqrt(obj.MouseScale);        % work px per cm, for the size rules
                %
                hwLo = obj.HwRangeCm(1) * wpc; hwHi = obj.HwRangeCm(2) * wpc;
                if isnan(obj.HwTyp)
                    obj.HwTyp = min(max(row(1 + 4), hwLo), hwHi);    % first thickest blob, within a mouse's range
                end
                sigma = obj.maxJumpCam() / f / 3;                    % work px per frame
                gap = t - obj.LastT;
                had = all(isfinite(obj.LastXY)); near = had && gap < 1;
                for j = 1:K
                    v = row(1 + (j - 1) * NC + (1:NC));
                    if isnan(v(1)), continue; end
                    hw(j) = v(4);
                    if v(4) < obj.MinHalfCm * wpc, continue; end                      % fibre, tether, tail, rail
                    thin = max(0, 1 - v(4) / obj.HwTyp); thick = max(0, v(4) / obj.HwTyp - 1.5);
                    Es(j) = 3 * thin + 2 * thick - 0.8 * (v(12) == 1);
                    % SV, November 26, 2026: I changed
                    % clr(j) = Es(j) <= obj.ClearShape && v(3) / wpc ^ 2 >= obj.ClearAreaCm2;
                    % to this:  (+ compact: the cable near the camera is big and thick but long)
                    el = v(3) / max(v(4), 1) ^ 2;
                    clr(j) = Es(j) <= obj.ClearShape && v(3) / wpc ^ 2 >= obj.ClearAreaCm2 && el <= obj.ClearElong;
                    plaus = v(4) / wpc >= obj.PlausHalfCm && v(3) / wpc ^ 2 >= obj.PlausAreaCm2 && el <= obj.PlausElong;
                    %
                    E = Es(j);
                    dCm = Inf; if had, dCm = hypot(v(1) - obj.LastXY(1), v(2) - obj.LastXY(2)) / wpc; end
                    % SV, November 26, 2026: I changed
                    % if had && gap >= obj.LostGapSec && dCm > obj.LostNearCm && ~clr(j)
                    % to this:  (lost for LostLongSec or more: a plausible, compact mouse anywhere restarts the track)
                    if had && gap >= obj.LostGapSec && dCm > obj.LostNearCm && ~clr(j) && ~(gap >= obj.LostLongSec && plaus)
                    %
                        continue;                                    % far from the last position: only a clear mouse
                    end
                    if near
                        d = dCm * wpc / max(1, gap * obj.Fps);
                        E = E + min((d / sigma) ^ 2 / 2, 12);
                    end
                    if E < bestCost, bestCost = E; best = j; end
                end
                if best > 0 && Es(best) > obj.SwitchShape && ~clr(best) && any(clr)   % on a poor blob: a clear mouse wins
                    jc = find(clr); [~, q] = min(Es(jc)); best = jc(q); bestCost = Es(best);
                end
            end
            if obj.LogCands                                          % tuning only
                lg = [frameNo best t - obj.LastT obj.HwTyp obj.AreaTyp NaN(1, 6 * K)];
                for j = 1:K
                    v = row(1 + (j - 1) * NC + (1:NC)); if isnan(v(1)), continue; end
                    dj = NaN; if all(isfinite(obj.LastXY)), dj = hypot(v(1) - obj.LastXY(1), v(2) - obj.LastXY(2)) / max(1, (t - obj.LastT) * obj.Fps); end
                    lg(5 + (j - 1) * 6 + (1:6)) = [toCam(v(1)) toCam(v(2)) v(4) v(3) Es(j) dj];
                end
                if size(obj.CandLog, 1) <= obj.CandN, obj.CandLog = [obj.CandLog; NaN(50000, numel(lg))]; end
                obj.CandN = obj.CandN + 1; obj.CandLog(obj.CandN, :) = lg;
            end
            %
            n = obj.N + 1; obj.N = n;
            if n > numel(obj.T), obj.grow(); end
            obj.T(n) = t; obj.Fr(n) = frameNo;
            r = struct('ok', false, 'xy', [NaN NaN], 'head', [NaN NaN]);
            if best > 0 && bestCost < 6
                v = row(1 + (best - 1) * NC + (1:NC));
                % SV, November 25, 2026: I changed
                % obj.HwTyp = 0.98 * obj.HwTyp + 0.02 * v(4);          % slow update of the typical width
                % to this:  (v1.7.4: learned only from mouse-thick blobs, and kept in a mouse's range, HwRangeCm)
                % SV, December 9, 2026: I changed
                % wpc = obj.PxPerCm / f;
                % to this:  (v1.7.8: the same size scale as above, see MouseScale)
                wpc = obj.PxPerCm / f * sqrt(obj.MouseScale);
                %
                if v(4) >= 0.7 * obj.HwTyp
                    obj.HwTyp = min(max(0.98 * obj.HwTyp + 0.02 * v(4), obj.HwRangeCm(1) * wpc), obj.HwRangeCm(2) * wpc);
                end
                if Es(best) <= 0.5                                   % logged only
                    if isnan(obj.AreaTyp), obj.AreaTyp = v(3); else, obj.AreaTyp = 0.98 * obj.AreaTyp + 0.02 * v(3); end
                end
                %
                % SV, November 26, 2026: I added  (v1.7.4: a mouse in pieces takes the area-weighted centre of its pieces,
                % this frame's and those of the last MergeSec, see MergeCm)
                if obj.MergeCm > 0 && v(3) < obj.MergeFrac * obj.MergeAreaCm2 * wpc ^ 2
                    sx = v(1) * v(3); sy = v(2) * v(3); sa = v(3);
                    for j = 1:K
                        if j == best, continue; end
                        u = row(1 + (j - 1) * NC + (1:NC));
                        if isnan(u(1)) || u(4) < obj.PlausHalfCm * wpc, continue; end
                        if hypot(u(1) - v(1), u(2) - v(2)) / wpc <= obj.MergeCm
                            sx = sx + u(1) * u(3); sy = sy + u(2) * u(3); sa = sa + u(3);
                        end
                    end
                    B = obj.PieceBuf;
                    if ~isempty(B)
                        dt = t - B(:, 1);
                        B = B(dt >= 0 & dt <= obj.MergeSec & hypot(B(:, 2) - v(1), B(:, 3) - v(2)) / wpc <= obj.MergeCm, :);
                    end
                    obj.PieceBuf = [B; t v(1) v(2) v(3)];
                    % SV, November 26, 2026: I added  (only other pieces: at least MergeMinCm away, see MergeMinCm)
                    if ~isempty(B), B = B(hypot(B(:, 2) - v(1), B(:, 3) - v(2)) / wpc >= obj.MergeMinCm, :); end
                    %
                    if ~isempty(B)
                        sx = sx + sum(B(:, 2) .* B(:, 4)); sy = sy + sum(B(:, 3) .* B(:, 4)); sa = sa + sum(B(:, 4));
                    end
                    v(1) = sx / sa; v(2) = sy / sa;
                else
                    obj.PieceBuf = zeros(0, 4);                      % a whole mouse: start again
                end
                %
                obj.LastXY = v(1:2); obj.LastT = t;
                % causal smoothing of the centre (QuickTrack SmoothWin, backwards only)
                w = obj.O.SmoothWin; i0 = max(1, n - w + 1);
                % SV, November 26, 2026: I changed
                % xs = [obj.X(i0:n - 1); toCam(v(1))]; ys = [obj.Y(i0:n - 1); toCam(v(2))];
                % to this:  (v1.7.4. The raw centre of every frame is kept (RX, RY: the tracking check reads it, so a
                % jump can no longer hide in the smoothing). The smoothing itself averages the earlier SMOOTHED positions,
                % which feeds back: Smoothing 3 lags ~10 frames (0.2 s) instead of 3. SmoothRaw = true averages the raw
                % centres instead (what the slider says), but on 10 Fib.PMA sessions that took freezing 2.3-3.4 points
                % lower and the track 8-18% longer (more jitter gets through), so it stays off until Sam decides)
                obj.RX(n) = toCam(v(1)); obj.RY(n) = toCam(v(2));
                if obj.SmoothRaw
                    xs = obj.RX(i0:n); ys = obj.RY(i0:n);
                else
                    xs = [obj.X(i0:n - 1); toCam(v(1))]; ys = [obj.Y(i0:n - 1); toCam(v(2))];
                end
                %
                okw = [obj.OK(i0:n - 1); true];
                cx = mean(xs(okw), 'omitnan'); cy = mean(ys(okw), 'omitnan');
                obj.X(n) = cx; obj.Y(n) = cy; obj.OK(n) = true;
                % head: 16 direction scores, accumulated forwards (decay 0.8)
                hs = v(13:28);
                if any(hs ~= 0)
                    obj.HeadAcc = 0.8 * obj.HeadAcc + hs;
                    [~, b] = max(obj.HeadAcc); th = -pi + (b - 0.5) * 2 * pi / 16;
                    rr = 1.17 * v(4) * f;
                    obj.HX(n) = cx + rr * cos(th); obj.HY(n) = cy + rr * sin(th);
                end
                r = struct('ok', true, 'xy', [cx cy], 'head', [obj.HX(n) obj.HY(n)]);
            end
            % speed (cm/s) from the previous tracked frame
            % SV, November 13, 2026: I changed
            % if n > 1 && obj.OK(n) && obj.OK(n - 1)
            %     dtt = max(t - obj.T(n - 1), 1 / obj.Fps);
            %     obj.Spd(n) = hypot(obj.X(n) - obj.X(n - 1), obj.Y(n) - obj.Y(n - 1)) / dtt / obj.PxPerCm;
            % end
            % to this:
            % (v1.6.4, Sam: the dot's wobble on a still mouse "may also apply to freezing". PMA_Analysis
            % smooths positions with a 13-frame moving average before speed (pma.run_session smoothSpan 14);
            % the speed of a 13-frame moving average is the distance over the last 13 frames / their time,
            % so that is the speed now (~0.26 s back, by time, so a thinned-out live rate works too).
            % Measured on 2 Fib.PMA HabD1 videos: the old 1-frame speed read 2-4 points less freezing than
            % PMA_Analysis's smoothing on the same dot (62 vs 64%, 39 vs 43%)
            if n > 1 && obj.OK(n)
                a = max(1, n - 40);
                k = find(obj.T(a:n - 1) <= t - 0.25, 1, 'last');
                if isempty(k), k = 1; end
                k = a + k - 1;
                if obj.OK(k)
                    dtt = max(t - obj.T(k), 1 / obj.Fps);
                    obj.Spd(n) = hypot(obj.X(n) - obj.X(k), obj.Y(n) - obj.Y(k)) / dtt / obj.PxPerCm;
                end
            end
            %
            % ROIs (MidBack or head)
            % SV, November 13, 2026: I added
            % (v1.6.4, Sam: "the reward count says 0:00 but also 6 entries". The head point is the MidBack plus
            % a step in the head's direction, and that direction can flip for a frame or two, so the point
            % dips across a zone's edge and back: an "entry" of 0.02-0.04 s. PMA_Analysis averages every
            % point over 13 frames before scoring zones; here the head point for zones is its average over
            % the last 0.25 s (by time), so a real head dip still counts and a 1-frame flicker doesn't)
            hq = [obj.HX(n) obj.HY(n)];
            if ~isnan(hq(1))
                a = max(1, n - 40);
                w = a - 1 + find(obj.T(a:n) >= t - 0.25 & obj.OK(a:n) & ~isnan(obj.HX(a:n)));
                if ~isempty(w), hq = [mean(obj.HX(w)) mean(obj.HY(w))]; end
            end
            %
            for k = 1:numel(obj.Rois)
                p = obj.Rois(k).poly;
                % SV, November 13, 2026: I changed
                % if strcmp(obj.Rois(k).ref, 'head') && ~isnan(obj.HX(n)), q = [obj.HX(n) obj.HY(n)]; else, q = [obj.X(n) obj.Y(n)]; end
                % to this:
                if strcmp(obj.Rois(k).ref, 'head') && ~isnan(hq(1)), q = hq; else, q = [obj.X(n) obj.Y(n)]; end
                %
                obj.In(n, k) = obj.OK(n) && inpolygon(q(1), q(2), p(:, 1), p(:, 2));
            end
            % freezing (pma.freezing centroid rule, causal): candidate = speed < 0.52 cm/s; a frame
            % counts when >= 10 of the last 32 are candidates; runs >= 0.9 s are freezing
            obj.Cand(n) = ~isnan(obj.Spd(n)) && obj.Spd(n) < obj.FrzThr;
            i0 = max(1, n - obj.FrzWin + 1);
            on = sum(obj.Cand(i0:n)) >= obj.FrzCount;
            if on
                if ~obj.PrevOn, obj.RunStart = n; end
                if obj.T(n) - obj.T(obj.RunStart) >= obj.FrzMinDur
                    obj.Frz(max(obj.RunStart, obj.FrzMarked + 1):n) = true;
                    obj.FrzMarked = n;
                end
            end
            obj.PrevOn = on;
        end

        function grow(obj)
            k = numel(obj.T);
            obj.T(end + k) = NaN; obj.X(end + k) = NaN; obj.Y(end + k) = NaN;
            obj.RX(end + k) = NaN; obj.RY(end + k) = NaN;   % SV, November 26, 2026: I added (v1.7.4 raw centre)
            obj.HX(end + k) = NaN; obj.HY(end + k) = NaN; obj.Spd(end + k) = NaN; obj.Fr(end + k) = 0;
            obj.OK(end + k) = false; obj.Cand(end + k) = false; obj.Frz(end + k) = false;
            obj.In(end + k, :) = false;
        end

        function updateWhole(obj, sz)
            % add the newly tracked points (and new freezing squares) to the cached whole-track layer
            H = sz(1); W = sz(2);
            if isempty(obj.WholeRGB) || ~isequal(size(obj.WholeMask), [H W])
                obj.WholeRGB = zeros(H, W, 3, 'uint8'); obj.WholeMask = false(H, W); obj.WholeN = 0; obj.FrzDrawn = 0; obj.WholePrev = 0;
            end
            n = obj.N;
            if n == 0, return; end
            % colour = time in the session (jet: dark blue = start, dark red = the planned end), so a
            % point keeps its colour, like the freezing map's start -> end colour bar
            J = uint8(round(255 * jet(256)));
            idx = obj.WholeN + 1:n; idx = idx(obj.OK(idx));
            for i = idx
                c = J(1 + round(255 * min(1, max(0, obj.T(i) / max(obj.PlannedSec, 1)))), :);
                x = round(obj.X(i)); y = round(obj.Y(i));
                ys = max(1, y - 1):min(H, y + 1); xs = max(1, x - 1):min(W, x + 1);
                for ch = 1:3, obj.WholeRGB(ys, xs, ch) = c(ch); end
                obj.WholeMask(ys, xs) = true;
                % joined to the previous tracked point (frames thinned out when behind), so the track
                % is a continuous line like the freezing map's every-frame scatter
                j = obj.WholePrev;
                if j > 0 && obj.T(i) - obj.T(j) < 1
                    d = hypot(obj.X(i) - obj.X(j), obj.Y(i) - obj.Y(j));
                    if d > 2 && d < 3 * obj.maxJumpCam() * max(1, (obj.T(i) - obj.T(j)) * obj.Fps)
                        [obj.WholeRGB, pix] = FcxdLiveTracker.polyline(obj.WholeRGB, [obj.X(j) obj.Y(j); obj.X(i) obj.Y(i)], double(c), 2, Inf);
                        obj.WholeMask(pix) = true;
                    end
                end
                obj.WholePrev = i;
            end
            obj.WholeN = n;
            % freezing squares (every 12th freezing frame, like the map's black squares)
            fz = find(obj.Frz(1:n)); fz = fz(fz > obj.FrzDrawn & obj.OK(fz));
            for i = fz(1:12:end)'
                obj.WholeRGB = FcxdLiveTracker.square(obj.WholeRGB, [obj.X(i) obj.Y(i)], [0 0 0], 4, false);
                x = round(obj.X(i)); y = round(obj.Y(i));
                ys = max(1, y - 4):min(H, y + 4); xs = max(1, x - 4):min(W, x + 4);
                obj.WholeMask(ys, [xs(1) xs(end)]) = true; obj.WholeMask([ys(1) ys(end)], xs) = true;
            end
            if ~isempty(fz), obj.FrzDrawn = max(fz); end
        end
    end

    properties (Access = private)
        PrevOn = false          % freezing: last frame's "on"
        RunStart = 1            % freezing: first frame of the current "on" run
        FrzMarked = 0           % freezing: last frame marked
    end

    methods (Static)
        % SV, December 9, 2026: I added
        % (v1.7.8) the size scale a measured mouse implies, see MouseScale: 1 unless the mouse (mp4 px2, Auto's look)
        % measures under refCm2 at pxPerCmMp4; never above 1, never below 0.05
        function s = mouseScale(areaPx2, pxPerCmMp4, refCm2)
            if nargin < 3, refCm2 = 6; end
            s = 1;
            if ~(isfinite(areaPx2) && areaPx2 > 0 && isfinite(pxPerCmMp4) && pxPerCmMp4 > 0), return; end
            s = min(1, max(0.05, (areaPx2 / pxPerCmMp4 ^ 2) / refCm2));
        end

        % SV, November 13, 2026: I added
        function [v, why] = autoValue(name, R, pxPerCmMp4, fps)
            % (v1.6.5, Sam's pick B) the Auto value of one slider. R = autoLook's result (the mouse sliders).
            % Rules:
            %   Threshold (MinContrast, grey levels): 30% of how much darker the mouse is than the floor,
            %     at least 3 x the camera noise + 2 (a shadow is a small drop, the mouse a big one)
            %   Animal filter (RelContrast): half of the mouse's drop as a fraction of the floor ("halfway
            %     between the floor and the mouse")
            %   Min size (MinArea, mp4 px^2): a quarter of the mouse's size (a mouse curled up is about half
            %     of one stretched out; a quarter leaves room)
            %   Max speed (MaxJump, mp4 px per frame): 100 cm/s (faster than the mouse gallops in the box; a
            %     jump to a shadow is usually much further)
            %   Smoothing (SmoothWin, frames): 0.1 s of frames
            % SV, November 18, 2026: I changed
            % lim = struct('MinContrast', [4 60], 'RelContrast', [0.05 0.6], 'MinArea', [50 1500], ...
            %     'MaxJump', [10 120], 'SmoothWin', [1 15]);
            % to this:  (v1.6.8: the old slider ranges capped Auto too; the real limits are applied below)
            %
            v = NaN; why = '';
            switch name
                case 'MinContrast'
                    v = round(max(3 * R.sigma + 2, 0.3 * R.dark));
                    why = sprintf('the mouse is %.0f grey levels darker than the floor, camera noise %.1f', R.dark, R.sigma);
                case 'RelContrast'
                    v = round(100 * 0.5 * R.dark / R.floor) / 100;
                    why = sprintf('the mouse is %.0f%% darker than the floor', 100 * R.dark / R.floor);
                case 'MinArea'
                    v = round(0.25 * R.area / 10) * 10;
                    why = sprintf('the mouse is %.0f px%s', R.area, char(178));
                    if pxPerCmMp4 > 0, why = sprintf('%s (%.1f cm%s)', why, R.area / pxPerCmMp4 ^ 2, char(178)); end
                case 'MaxJump'
                    v = round(100 * pxPerCmMp4 / fps);
                    why = sprintf('100 cm/s at %.1f px/cm and %.2f frames/s', pxPerCmMp4, fps);
                case 'SmoothWin'
                    v = max(1, round(0.1 * fps));
                    why = sprintf('0.1 s at %.2f frames/s', fps);
            end
            v = double(v);   % SV, November 16, 2026: I added (T26: the sliders refuse a single)
            % SV, November 18, 2026: I changed
            % if isfinite(v), v = min(max(v, lim.(name)(1)), lim.(name)(2)); end
            % to this:  (v1.6.8: only the real limits; the slider's range follows the value, see sliderRecentre)
            lim = FcxdLiveTracker.sliderLimits();
            if isfinite(v), v = min(max(v, lim.(name)(1)), lim.(name)(2)); end
            %
        end

        function v = shockVerdict(t, ok, onPlat, on, off, hasPlatform)
            % (v1.6.4) one finished shock, looked at from 0.5 s before it starts to its end. Returns the
            % field it counts in: 'avoided', 'shocked', 'lost' (shocked: Sam, 2026-11-13, a mouse that jumps
            % at the shock hard enough for tracking to lose it was shocked) or 'unknown' ("?")
            %   no platform ROI, or no tracked frame at all in that time    -> 'unknown'
            %   any tracked frame off the platform                          -> 'shocked'
            %   on the platform whenever tracked, but tracking lost for
            %   more than 0.5 s during the shock (or not found in it)       -> 'lost'
            %   on the platform on every tracked frame, no gap > 0.5 s      -> 'avoided'
            ii = find(t >= on - 0.5 & t <= off & ok(:));
            if ~hasPlatform || isempty(ii), v = 'unknown'; return; end
            if ~all(onPlat(ii)), v = 'shocked'; return; end
            jj = ii(t(ii) >= on);
            if isempty(jj) || max(diff([on; t(jj); off])) > 0.5, v = 'lost'; return; end
            v = 'avoided';
        end

        % SV, November 19, 2026: I changed
        % function s = shockNote(S)
        %     % the tile's third line for shocks avoided (v1.6.4)
        %     parts = {};
        %     if isfield(S, 'lost') && S.lost > 0, parts{end + 1} = sprintf('%d lost = shocked', S.lost); end
        %     if S.unknown > 0, parts{end + 1} = sprintf('%d ? (not tracked)', S.unknown); end
        %     s = strjoin(parts, [' ' char(183) ' ']);
        % end
        % to this:
        % (v1.6.9, Retrieval: no real shocks, so a mouse lost there counts "not avoided"; with nothing to flag the
        % line says what was counted, Sam's wording B: "no real shocks" / "last 2 s of tone")
        function s = shockNote(S, pretend)
            % the tile's third line for shocks avoided (v1.6.4)
            if nargin < 2, pretend = false; end
            parts = {};
            lostTxt = 'lost = shocked'; if pretend, lostTxt = 'lost = not avoided'; end
            if isfield(S, 'lost') && S.lost > 0, parts{end + 1} = sprintf('%d %s', S.lost, lostTxt); end
            if S.unknown > 0, parts{end + 1} = sprintf('%d ? (not tracked)', S.unknown); end
            s = strjoin(parts, [' ' char(183) ' ']);
            if pretend && isempty(s), s = 'last 2 s of tone'; end
        end

        function tf = pretendShocks(expId, xd)
            % (v1.6.9, Sam: "count shocks avoided for retrieval even though there are no shocks. but we can use the same
            % 2sec period at the end of the tone to pretend there is") true for a Retrieval session (the ID's Day starts
            % with "Retr", the rule of the reward-schedule picker) whose design has no shock at all. Then the shocks-
            % avoided count uses pretendWindows; nothing else (SHOCK pill, timeline) shows a shock
            tf = false;
            try
                if nargin >= 2 && ~isempty(xd) && size(xd, 1) >= 3 && any(xd(3, :) == 1), return; end
                I = fcxd_parse_id(expId);
                % SV, December 9, 2026: I changed
                % tf = I.ok && ~I.isTest && startsWith(lower(I.day), 'retr');
                % to this:  (v1.7.8: a free Day tag that happens to start with "Retr" is not an FCXD Retrieval)
                tf = I.ok && ~I.isTest && ~(isfield(I, 'isFree') && I.isFree) && startsWith(lower(I.day), 'retr');
                %
            catch
            end
        end

        % SV, November 26, 2026: I changed
        % function w = pretendWindows(csPlus, usDur)
        %     % (v1.6.9) the last usDur s of each CS+ tone, [on off] in the tones' own clock; a tone still playing (off Inf)
        %     % gives an Inf window, counted once the tone has ended (as a shock still on is)
        %     if nargin < 2 || isempty(usDur) || ~isfinite(usDur) || usDur <= 0, usDur = 2; end
        %     w = zeros(0, 2);
        %     if isempty(csPlus), return; end
        %     off = csPlus(:, 2);
        %     w = [max(csPlus(:, 1), off - usDur), off];
        %     w(~isfinite(off), :) = Inf;
        % end
        % to this:  (v1.7.4, Sam: "the last 2 sec window of the tone during retrieval (which is when the shock would come
        % during training) should be match up with the clock in the plot tab and the video frames". The tone is one
        % cs_dur clip that stops by itself, but ts.csp_off is written after the wait and the writes, 0.03-0.52 s late
        % on Fib.PMA Retr (81 tones), so the window ended 1-26 frames late. In training the shock starts cs_dur - us_dur
        % after the tone starts, so the window is [on + csDur - usDur, on + csDur]. Without csDur: as before)
        function w = pretendWindows(csPlus, usDur, csDur)
            % the last usDur s of each CS+ tone, [on off] in the tones' own clock. With csDur: counted from the tone's
            % start. A tone still playing (off Inf) gives an Inf window, counted once the tone has ended (as a shock
            % still on is)
            if nargin < 2 || isempty(usDur) || ~isfinite(usDur) || usDur <= 0, usDur = 2; end
            if nargin < 3, csDur = []; end
            w = zeros(0, 2);
            if isempty(csPlus), return; end
            off = csPlus(:, 2);
            if ~isempty(csDur) && isfinite(csDur) && csDur > 0
                endT = csPlus(:, 1) + csDur;
                w = [max(csPlus(:, 1), endT - usDur), endT];
            else
                w = [max(csPlus(:, 1), off - usDur), off];
            end
            w(~isfinite(off), :) = Inf;
        end
        %
        %

        function s = pathStart()
            s = struct('n', 0, 'tot', 0, 'ax', NaN, 'ay', NaN, 'px', NaN, 'py', NaN);
        end

        function [c, s] = pathCum(x, y, ok, maxJump, minStep, s)
            % (v1.6.4) track length so far at each tracked frame (same units as x, y), without the dot's
            % wobble on a still mouse (Sam, 2026-11-13). A step counts once the point is more than minStep
            % from the last counted point; then that point becomes the new reference. Tracking lost =
            % start afresh at the next found point (nothing counted across the gap); a jump of more than
            % maxJump from the previous frame = start afresh too (the old rule dropped those steps).
            % Real video (Fib.PMA_1 HabD1, 8 min, live tracker): a still mouse added 9.6 cm per minute of
            % stillness with no dead band, 0.8 cm/min with 0.5 cm; walking kept ~98% of its path.
            % s (optional): the state after an earlier call on the first s.n points (live: incremental)
            if nargin < 6 || isempty(s), s = FcxdLiveTracker.pathStart(); end
            n = numel(x); c = zeros(n, 1); c(1:s.n) = NaN;
            tot = s.tot; ax = s.ax; ay = s.ay; px = s.px; py = s.py;
            for i = s.n + 1:n
                if ~ok(i) || isnan(x(i)), ax = NaN; px = NaN; c(i) = tot; continue; end
                if isnan(ax) || (~isnan(px) && hypot(x(i) - px, y(i) - py) > maxJump)
                    ax = x(i); ay = y(i);
                else
                    d = hypot(x(i) - ax, y(i) - ay);
                    if d > minStep, tot = tot + d; ax = x(i); ay = y(i); end
                end
                px = x(i); py = y(i); c(i) = tot;
            end
            s = struct('n', n, 'tot', tot, 'ax', ax, 'ay', ay, 'px', px, 'py', py);
        end
        %

        % SV, November 18, 2026: I added
        function s0 = visits(in, t, minSec)
            % Entry frames of the visits in a per-frame "in the ROI" series (v1.6.8, Sam: in or out for at least minSec
            % to count): a stay out shorter than minSec doesn't end a visit, and a visit shorter than minSec doesn't
            % count (a visit still going counts once it reaches minSec). minSec 0 = every out->in change, the rule
            % before v1.6.8. Time in the ROI is not changed by this (Sam: entries only).
            in = logical(in(:)); t = double(t(:));
            if nargin < 3 || isempty(minSec) || minSec <= 0 || isempty(in)
                s0 = find(diff([false; in]) == 1);
                return;
            end
            d = diff([false; in; false]);
            a = find(d == 1); b = find(d == -1) - 1;            % runs of "in": frames a(k)..b(k)
            if isempty(a), s0 = zeros(0, 1); return; end
            newVisit = [true; t(a(2:end)) - t(b(1:end - 1)) >= minSec];   % out long enough before run k
            g = cumsum(newVisit);
            va = a(newVisit);
            vb = accumarray(g, b, [], @max);
            s0 = va(t(vb) - t(va) >= minSec);
        end
        %

        function o = defaultOptions()
            % QuickTrack's defaults (fcxd_quick_track), same names
            % SV, November 16, 2026: I changed
            % o = struct('Mode', 'dark', 'K', 4, 'MinContrast', 10, 'RelContrast', 0.25, 'StrictContrast', 0.55, ...
            %     'MinArea', 250, 'MaxJump', 40, 'MaxGap', 25, 'SmoothWin', 5, 'WorkWidth', 320, 'BgPrct', 90);
            % to this:  (v1.6.5: + CapRef, the Animal filter's reference capped at the floor's brightness)
            % SV, November 18, 2026: I changed
            % o = struct('Mode', 'dark', 'K', 4, 'MinContrast', 10, 'RelContrast', 0.25, 'StrictContrast', 0.55, ...
            %     'MinArea', 250, 'MaxJump', 40, 'MaxGap', 25, 'SmoothWin', 5, 'WorkWidth', 320, 'BgPrct', 90, ...
            %     'CapRef', true);
            % to this:
            % (v1.6.8, Sam on the rig: "i really like the tracking metrics i set right now, they are tracking very well.
            % save whatever i have now as the default". The rig's settings as saved 2026-11-18 14:15 (copy in
            % notes\rig_settings\): K 3.6794 (from Auto), Threshold 14, Animal filter 0.5974, Min size 1312,
            % Max speed 114, Smoothing 3. The rest unchanged)
            o = struct('Mode', 'dark', 'K', 3.6794, 'MinContrast', 14, 'RelContrast', 0.5974, 'StrictContrast', 0.55, ...
                'MinArea', 1312, 'MaxJump', 114, 'MaxGap', 25, 'SmoothWin', 3, 'WorkWidth', 320, 'BgPrct', 90, ...
                'CapRef', true);
            %
            %
        end

        % SV, November 18, 2026: I added
        function nat = sliderLimits()
            % (v1.6.8) the real limits of each QuickTrack setup slider: what the setting can mean at all. Threshold
            % in grey levels (1-255), Animal filter a fraction of the floor's brightness (a spot can't be more than
            % 100% darker than the floor), sizes and speeds from 0 / 1 up. Nothing else caps them (Sam: "make sure
            % when i want to adjust it in the future, there is no ceiling or floor effect i might run into")
            nat = struct('MinContrast', [1 255], 'RelContrast', [0.01 1], 'MinArea', [0 Inf], ...
                'MaxJump', [1 Inf], 'SmoothWin', [1 Inf]);
        end

        function lim = sliderRange(name, v)
            % (v1.6.8, Sam: "since its the default, they should likely sit right in the middle of the slider range")
            % a slider's range, centred on v: as wide as the default is from its real floor (or ceiling, if that is
            % nearer), so the default sits exactly in the middle; moved in at a real limit, never past it
            d = FcxdLiveTracker.defaultOptions().(name);
            nat = FcxdLiveTracker.sliderLimits().(name);
            half = min(d - nat(1), nat(2) - d);
            if ~(half > 0), half = max(abs(d), 1); end
            lo = max(nat(1), v - half);
            hi = min(nat(2), lo + 2 * half);
            lo = max(nat(1), hi - 2 * half);
            lim = [lo hi];
        end

        function lim = sliderRecentre(name, v, lim)
            % (v1.6.8) the range again, centred on v, when v sits at (within 2% of) an end that is not a real limit,
            % or outside the range (Auto, saved settings); else the range as it was
            nat = FcxdLiveTracker.sliderLimits().(name);
            e = 0.02 * diff(lim);
            atTop = v >= lim(2) - e && lim(2) < nat(2);
            atBottom = v <= lim(1) + e && lim(1) > nat(1);
            if atTop || atBottom || v < lim(1) || v > lim(2)
                lim = FcxdLiveTracker.sliderRange(name, v);
            end
        end
        %

        function rgb = square(rgb, p, col, r, filled)
            if any(~isfinite(p)), return; end
            x = round(p(1)); y = round(p(2)); c8 = uint8(col(:)');
            H = size(rgb, 1); W = size(rgb, 2);
            ys = max(1, y - r):min(H, y + r); xs = max(1, x - r):min(W, x + r);
            if isempty(ys) || isempty(xs), return; end
            if filled
                yo = max(1, y - r - 1):min(H, y + r + 1); xo = max(1, x - r - 1):min(W, x + r + 1);
                rgb(yo, xo, :) = 0;                                        % thin dark edge
                for c = 1:3, rgb(ys, xs, c) = c8(c); end
            else
                for c = 1:3
                    rgb(ys, [xs(1) xs(end)], c) = c8(c); rgb([ys(1) ys(end)], xs, c) = c8(c);
                end
            end
        end

        function [rgb, idx] = polyline(rgb, p, col, w, maxStep)
            % 2-px line through the points (gaps longer than maxStep are not joined); idx = pixels painted
            H = size(rgb, 1); W = size(rgb, 2); c8 = uint8(col(:)');
            idx = [];
            for j = 1:size(p, 1) - 1
                d = max(abs(p(j + 1, :) - p(j, :)));
                if ~(d <= maxStep), continue; end
                n = max(2, ceil(d) + 1);
                xs = linspace(p(j, 1), p(j + 1, 1), n); ys = linspace(p(j, 2), p(j + 1, 2), n);
                for dx = 0:w - 1
                    for dy = 0:w - 1
                        xx = round(xs + dx); yy = round(ys + dy);
                        ok = xx >= 1 & xx <= W & yy >= 1 & yy <= H;
                        idx = [idx, sub2ind([H W], yy(ok), xx(ok))]; %#ok<AGROW>
                    end
                end
            end
            idx = unique(idx);
            for c = 1:3, ch = rgb(:, :, c); ch(idx) = c8(c); rgb(:, :, c) = ch; end
        end
    end
end

classdef FcxdLiveBar < handle
    %FCXDLIVEBAR  Live info bar in the app, same look as the video info bar
    %   (style "A2", chosen by the user): timeline with playhead, tone/shock
    %   windows, pump (green) and poke (blue) ticks; pills that light up
    %   (TONE, SHOCK, POKE, PUMP, + LASER / LIGHT / PORT when the protocol
    %   uses them); TRIAL, POKES, PUMPS, TIME.
    %   Drawn in a uiaxes using a 640 x 76 coordinate box.

    properties
        Ax
        C                     % palette, 0-1 RGB
        D = 60                % timeline length (s)
        Keys = {}             % pill keys, in order
        Pill = struct('rect', {}, 'txt', {}, 'key', {}, 'on', {})
        Play
        PumpLine
        PokeLine
        ToneRects
        ShockRects
        PlanTone              % planned windows, dim (user's pick A: dim, light up when they happen)
        PlanShock
        Plan = []
        PlanD = NaN
        Txt = struct()
        Scale = 1             % screen px per box px
        LastS = []
        % SV, November 12, 2026: I added
        Silent = false        % tones play silently: hollow tones + "SILENT" outline pill (M2, v1.5.6)
        %
    end

    % SV, November 16, 2026: I changed
    % properties (Constant)
    %     W = 640
    %     Hb = 92               % taller than the video bar: bigger text (user's pick)
    %     X0 = 16
    %     X1 = 470              % time read-out sits right of the timeline
    %     YC = 16
    %     TH = 6
    % end
    % to this:
    % (v1.6.6, Sam on the rig, 2026-11-16: "in the live view can you make the timeline have more space so i can see it
    % more precisely?" ... "basically make the live view info bar look more like the one we add to the recorded vid".
    % Spec: design\live_bar_like_video_bar (Sam 2026-11-16).md)
    % The video bar's own box (640 x 80), positions and text sizes; Sam then: "the recorded video one is better". The
    % app makes the bar's row 1/8 of the camera view's width (FCXD_SVv1.sizeLiveBar), so the box fills it like the
    % video bar fills its frame; if the shape is off, the box widens and the timeline with it.
    % SV, November 18, 2026: I changed
    % properties (Constant)
    %     Hb = 80               % the video bar's height
    % to this:  (v1.6.8: Hb is 80, or 92 with the ROI / freezing lanes, see Lanes)
    properties
        Hb = 80               % the video bar's height (92 with the lanes)
    end
    % SV, November 19, 2026: I changed
    % properties (Constant)
    % %
    %     X0 = 16
    %     YC = 14
    %     TH = 4
    %     WMin = 640            % the box is never narrower than the video bar's
    % end
    % to this:
    % (v1.6.9, Sam: pump and poke rows above the timeline, ROI and freezing rows below it, colour-coded labels on the
    % left; the geometry is fcxd_bar_layout's, shared with the video's top bar: "i always want them to match")
    properties (Constant)
        X0 = 46               % fcxd_bar_layout X0: the labels sit left of the timeline
        YC = 18               % fcxd_bar_layout YC
        TH = 4
        WMin = 640            % the box is never narrower than the video bar's
    end
    %
    properties
        W = 640               % box width, set in reset from the bar's shape on screen
        X1 = 624              % timeline end = W - 16
        % SV, November 18, 2026: I added
        % (Sam: "the tone indicator ... would light up yellow as it usually does, but then slowly empty like a loading
        % bar until the end of the tone"; pick A, "but drains to the right": the emptied part grows from the left)
        DrainImg = []         % picture over the TONE pill while a tone plays: lit right of the cut, unlit left of it
        DrainOn = []          % the lit pill (RGB, screen px)
        DrainOff = []         % the unlit pill
        DrainCut = -1         % columns shown unlit now
        DrainM = 1            % SV, November 20, 2026: I added (v1.7.1: the pictures' margin round the pill, screen px)
        PicCache = struct()   % the pictures, kept for the next Launch (pillPictures)
        % (Sam: "in the saved videos, i like the timeline bars on the bottom marking ROI time and freezing. can we put
        % this into the live view as well?"; pick B1: two thin lanes in the top bar under the timeline, the video's
        % colours, no labels, the timeline full width; "the roi that the mouse is in must be color coded")
        Lanes = false         % set before reset: draw the ROI and freezing lanes (live tracking on)
        LaneH = struct()      % the lanes' patches: plat, rew (lane 1, each in its ROI's colour) and frz (lane 2)
        %
    end
    % SV, November 18, 2026: I added
    % (the lanes' place in the box, from the B1 mock-up Sam picked: under the poke ticks and the playhead's end (y 24), the
    % lanes thinner than the timeline, then the pills and read-outs LaneDy lower)
    % SV, November 19, 2026: I changed
    % properties (Constant)
    %     LaneDy = 7            % the box grows by this with the lanes
    %     LaneY = [25 28.5]     % the lanes' tops
    %     LaneTH = 2.5          % the lanes' height
    % end
    % to this:  (v1.6.9: the lanes are the ROI and FREEZING rows under the timeline, marks as tall as the ticks, no grey
    % lane behind them; fcxd_bar_layout roiY / frzY / dy)
    properties (Constant)
        LaneDy = 12           % the box grows by this with the rows (fcxd_bar_layout dy)
        LaneY = [24 30]       % the rows' tops (fcxd_bar_layout roiY(1), frzY(1))
        LaneTH = 4            % the rows' height = the ticks'
    end
    properties
        LabelH = struct()     % the row labels (text): pump, poke, events, plat, rew, frz
    end
    %
    %
    %

    methods
        function obj = FcxdLiveBar(ax)
            obj.Ax = ax;
            obj.C = structfun(@(v) v / 255, fcxd_palette(), 'UniformOutput', false);
            obj.reset(60, {}, 0, 0, 0);
        end

        function reset(obj, D, extraKeys, nEvents, nTone, nShock)
            % D = expected session length (s); extraKeys from {'laser','light','port'}
            % nTone / nShock = how many CS / shock windows the protocol has
            % (shapes are made up front: uistack is not allowed in app
            % windows in R2020b, so drawing order is fixed at creation)
            if nargin < 5, nTone = nEvents; end
            if nargin < 6, nShock = nEvents; end
            ax = obj.Ax;
            C = obj.C;
            obj.D = max(D, 1);
            % SV, November 18, 2026: I added  (v1.6.8: room for the two lanes under the timeline; all below moves down)
            dy = obj.LaneDy * logical(obj.Lanes);
            obj.Hb = obj.boxHeight();
            obj.LaneH = struct();
            %
            cla(ax);
            hold(ax, 'on');
            ax.Color = C.bg;
            try ax.BackgroundColor = C.bg; catch, end
            % SV, November 16, 2026: I added  (v1.6.6: the box as wide as the bar is on screen, see properties)
            try
                ip = ax.InnerPosition;
                if ip(3) > 50 && ip(4) > 20, obj.W = min(2000, max(obj.WMin, round(obj.Hb * ip(3) / ip(4)))); end
            catch
            end
            obj.X1 = obj.W - 16;
            %
            ax.XLim = [0 obj.W]; ax.YLim = [0 obj.Hb];
            ax.YDir = 'reverse';
            ax.XColor = 'none'; ax.YColor = 'none';
            ax.XTick = []; ax.YTick = [];
            ax.DataAspectRatio = [1 1 1];
            try ax.Toolbar.Visible = 'off'; catch, end
            try disableDefaultInteractivity(ax); catch, end
            drawnow;
            try
                obj.Scale = max(0.5, min(3, ax.InnerPosition(3) / obj.W));
            catch
                obj.Scale = 1;
            end
            fs = @(px) max(7, px * obj.Scale * 0.75);   % box px -> points

            % timeline
            rectangle(ax, 'Position', [obj.X0, obj.YC - obj.TH/2, obj.X1 - obj.X0, obj.TH], ...
                'Curvature', [obj.TH / (obj.X1 - obj.X0), 1], 'FaceColor', C.track, 'EdgeColor', 'none');
            dim = @(c) C.bg * 0.7 + c * 0.3;
            obj.PlanTone = gobjects(1, nTone);
            for k = 1:nTone
                % SV, November 12, 2026: I changed
                % obj.PlanTone(k) = rectangle(ax, 'Position', [0 0 1 1], 'FaceColor', dim(C.tone), ...
                %     'EdgeColor', 'none', 'Visible', 'off');
                % to this:
                if obj.Silent
                    obj.PlanTone(k) = rectangle(ax, 'Position', [0 0 1 1], 'FaceColor', 'none', ...
                        'EdgeColor', dim(C.tone), 'LineWidth', 1, 'Visible', 'off');
                else
                    obj.PlanTone(k) = rectangle(ax, 'Position', [0 0 1 1], 'FaceColor', dim(C.tone), ...
                        'EdgeColor', 'none', 'Visible', 'off');
                end
                %
            end
            obj.PlanShock = gobjects(1, nShock);
            for k = 1:nShock
                obj.PlanShock(k) = rectangle(ax, 'Position', [0 0 1 1], 'FaceColor', dim(C.shock), ...
                    'EdgeColor', 'none', 'Visible', 'off');
            end
            obj.Plan = []; obj.PlanD = NaN;
            obj.ToneRects = gobjects(1, nTone);
            for k = 1:nTone
                % SV, November 12, 2026: I changed
                % obj.ToneRects(k) = rectangle(ax, 'Position', [0 0 1 1], 'FaceColor', C.tone, ...
                %     'EdgeColor', 'none', 'Visible', 'off');
                % to this:
                if obj.Silent
                    obj.ToneRects(k) = rectangle(ax, 'Position', [0 0 1 1], 'FaceColor', 'none', ...
                        'EdgeColor', C.tone, 'LineWidth', max(1, 1.5 * obj.Scale), 'Visible', 'off');
                else
                    obj.ToneRects(k) = rectangle(ax, 'Position', [0 0 1 1], 'FaceColor', C.tone, ...
                        'EdgeColor', 'none', 'Visible', 'off');
                end
                %
            end
            obj.ShockRects = gobjects(1, nShock);
            for k = 1:nShock
                obj.ShockRects(k) = rectangle(ax, 'Position', [0 0 1 1], 'FaceColor', C.shock, ...
                    'EdgeColor', 'none', 'Visible', 'off');
            end
            % SV, November 18, 2026: I added
            % (Sam's pick B1: two thin lanes under the timeline, full width, no labels, as on the video's bottom bar.
            % Lane 1 = the mouse in the platform or reward ROI, each in its ROI's colour ("the roi that the mouse is in
            % must be color coded"); lane 2 = freezing, red. Made before the ticks and the playhead, so the playhead is
            % drawn over them; filled by setLanes)
            if obj.Lanes
                % SV, November 19, 2026: I changed
                % for q = 1:2
                %     rectangle(ax, 'Position', [obj.X0, obj.LaneY(q), obj.X1 - obj.X0, obj.LaneTH], ...
                %         'Curvature', [obj.LaneTH / (obj.X1 - obj.X0), 1], 'FaceColor', C.track, 'EdgeColor', 'none');
                % end
                % to this:  (v1.6.9: no grey lane behind the ROI / freezing marks, like the pump / poke ticks)
                %
                nop = {'Faces', zeros(0, 4), 'Vertices', zeros(0, 2), 'EdgeColor', 'none', 'HitTest', 'off'};
                obj.LaneH.plat = patch(ax, nop{:}, 'FaceColor', C.track);
                obj.LaneH.rew  = patch(ax, nop{:}, 'FaceColor', C.track);
                obj.LaneH.frz  = patch(ax, nop{:}, 'FaceColor', C.shock);
            end
            %
            obj.PumpLine = line(ax, NaN, NaN, 'Color', C.pump, 'LineWidth', max(1, 1.6 * obj.Scale));
            obj.PokeLine = line(ax, NaN, NaN, 'Color', C.poke, 'LineWidth', max(1, 1.2 * obj.Scale));
            % SV, November 18, 2026: I changed
            % obj.Play = line(ax, [obj.X0 obj.X0], [obj.YC - 10, obj.YC + 10], 'Color', C.text, ...
            %     'LineWidth', max(1.5, 2 * obj.Scale));
            % to this:  (the playhead runs down through the lanes, as in the mock-up)
            % SV, November 19, 2026: I changed
            % yb = obj.YC + 10;
            % if obj.Lanes, yb = obj.LaneY(2) + obj.LaneTH; end
            % obj.Play = line(ax, [obj.X0 obj.X0], [obj.YC - 10, yb], 'Color', C.text, ...
            %     'LineWidth', max(1.5, 2 * obj.Scale));
            % to this:  (v1.6.9: from above the pump row to under the last row, fcxd_bar_layout)
            BL = fcxd_bar_layout();
            yb = obj.YC + BL.shockH / 2 + 1;
            if obj.Lanes, yb = obj.LaneY(2) + obj.LaneTH + 1; end
            obj.Play = line(ax, [obj.X0 obj.X0], [BL.playTop, yb], 'Color', C.text, ...
                'LineWidth', max(1.5, 2 * obj.Scale));
            % the row labels, right-aligned left of the timeline, each in its row's colour (EVENTS in the labels' grey;
            % PLAT / REW take the ROIs' colours in setLanes). Sam's size: 5 screen px at ~2 screen px per bar px
            lf = {'FontName', BL.labelFont, 'FontSize', max(BL.labelMinPt, BL.labelLive * obj.Scale * 0.75), ...
                'HorizontalAlignment', 'right', 'VerticalAlignment', 'middle', 'HitTest', 'off'};
            rc = BL.rowCentre;
            obj.LabelH = struct();
            obj.LabelH.pump = text(ax, BL.labelR, rc.pump, 'PUMP', 'Color', C.pump, lf{:});
            obj.LabelH.poke = text(ax, BL.labelR, rc.poke, 'POKE', 'Color', C.poke, lf{:});
            obj.LabelH.events = text(ax, BL.labelR, rc.events, 'EVENTS', 'Color', C.muted, lf{:});
            if obj.Lanes
                % "PLAT  REW": REW right-aligned at labelR, PLAT right-aligned left of it (placed after drawing)
                obj.LabelH.rew = text(ax, BL.labelR, rc.roi, 'REW', 'Color', FcxdLiveBar.roiDefault('reward'), lf{:});
                obj.LabelH.plat = text(ax, BL.labelR, rc.roi, 'PLAT', 'Color', FcxdLiveBar.roiDefault('platform'), lf{:});
                obj.LabelH.frz = text(ax, BL.labelR, rc.frz, 'FREEZING', 'Color', C.shock, lf{:});
                try
                    e = obj.LabelH.rew.Extent;          % data units: [x y w h]
                    obj.LabelH.plat.Position(1) = BL.labelR - e(3) - 1.5;
                catch
                    obj.LabelH.plat.Position(1) = BL.labelR - 9;
                end
            end
            %

            % pills
            obj.Keys = [{'tone', 'shock', 'poke', 'pump'}, extraKeys(:)'];
            n = numel(obj.Keys);
            % SV, November 16, 2026: I changed
            % gap = 8;
            % pw = min(92, (408 - 16 - (n - 1) * gap) / n);
            % ph = 40; py = 44;
            % to this:  (v1.6.6: the video bar's pills, x 16-298, y 38-62)
            gap = 6; pEnd = 298;
            pw = min(66, (pEnd - 16 - (n - 1) * gap) / n);
            % SV, November 18, 2026: I changed
            % ph = 24; py = 38;
            % to this:  (v1.6.8: dy lower with the lanes)
            ph = 24; py = 38 + dy;
            %
            %
            names = struct('tone', 'TONE', 'shock', 'SHOCK', 'poke', 'POKE', 'pump', 'PUMP', ...
                'laser', 'LASER', 'light', 'LIGHT', 'port', 'PORT');
            obj.Pill = struct('rect', {}, 'txt', {}, 'key', {}, 'on', {});
            for k = 1:n
                px = 16 + (k - 1) * (pw + gap);
                r = rectangle(ax, 'Position', [px py pw ph], 'Curvature', [min(1, ph / pw), 1], ...
                    'FaceColor', C.panel, 'EdgeColor', C.border, 'LineWidth', 0.75);
                t = text(ax, px + pw / 2, py + ph / 2, names.(obj.Keys{k}), ...
                    'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
                    'Color', C.muted, 'FontName', 'Segoe UI Semibold', 'FontSize', fs(12 * min(1, pw / 66)));   % SV, November 16, 2026: I changed fs(18 * min(1, pw / 92)) to this (v1.6.6, the video bar's size)
                obj.Pill(k) = struct('rect', r, 'txt', t, 'key', obj.Keys{k}, 'on', false);
            end
            % SV, November 18, 2026: I added
            % (the tone drain: the TONE pill's lit and unlit pictures, made once here (Launch), spliced in update)
            obj.DrainImg = []; obj.DrainCut = -1;
            if nTone > 0
                try
                    [obj.DrainOn, obj.DrainOff] = obj.pillPictures(1);
                    r1 = obj.Pill(1).rect.Position; [ih, iw, ~] = size(obj.DrainOn);
                    % SV, November 20, 2026: I changed
                    % obj.DrainImg = image('Parent', ax, 'CData', obj.DrainOn, 'Visible', 'off', 'HitTest', 'off', ...
                    %     'XData', r1(1) + r1(3) * [0.5, iw - 0.5] / iw, 'YData', r1(2) + r1(4) * [0.5, ih - 0.5] / ih);
                    % to this:  (v1.7.1, Sam: "what are these weird graphics? this isn't clean". The lit pill under the
                    % picture showed around it (its outline is drawn half outside the pill). Now the picture has a
                    % DrainM-px margin all round (the whole outline fits in it) and the pill under it hides while it
                    % shows (drainTone). Pick D1 of v171_labels_and_tone_drain_options.png)
                    mb = obj.DrainM / obj.Scale;                % the margin in bar px
                    x0 = r1(1) - mb; y0 = r1(2) - mb; wb = r1(3) + 2 * mb; hb = r1(4) + 2 * mb;
                    obj.DrainImg = image('Parent', ax, 'CData', obj.DrainOn, 'Visible', 'off', 'HitTest', 'off', ...
                        'XData', x0 + wb * [0.5, iw - 0.5] / iw, 'YData', y0 + hb * [0.5, ih - 0.5] / ih);
                    %
                catch
                    obj.DrainImg = [];      % no drain: the pill just lights, as before
                end
            end
            %
            % SV, November 16, 2026: I changed
            % line(ax, [420 420], [44 84], 'Color', C.border, 'LineWidth', 0.75);
            %
            % % read-outs
            % sx = [432 512 578];
            % lab = {'TRIAL', 'POKES', 'PUMPS'};
            % for k = 1:3
            %     text(ax, sx(k), 44, lab{k}, 'Color', C.muted, 'FontName', 'Segoe UI Semibold', ...
            %         'FontSize', fs(13), 'VerticalAlignment', 'top');
            % end
            % vf = {'FontName', 'Bahnschrift', 'FontSize', fs(28), 'VerticalAlignment', 'top', 'Color', C.text};
            % obj.Txt.trial = text(ax, sx(1) - 1, 58, sprintf('0/%d', nEvents), vf{:});
            % obj.Txt.pokes = text(ax, sx(2) - 1, 58, '0', vf{:});
            % obj.Txt.pumps = text(ax, sx(3) - 1, 58, '0', vf{:});
            % obj.Txt.time  = text(ax, 482, 3, '00:00', 'FontName', 'Bahnschrift', 'FontSize', fs(24), ...
            %     'VerticalAlignment', 'top', 'Color', C.text);
            % obj.Txt.total = text(ax, 560, 9, sprintf('/ %s', mmss(obj.D)), 'Color', C.muted, ...
            %     'FontName', 'Bahnschrift', 'FontSize', fs(16), 'VerticalAlignment', 'top');
            % to this:
            % (v1.6.6, as on the video bar: a divider after the pills, then TRIAL, POKES, PUMPS and TIME (now / total)
            % in one row under the full-width timeline)
            % SV, November 18, 2026: I changed
            % line(ax, [310 310], [38 62], 'Color', C.border, 'LineWidth', 0.75);
            % % read-outs (the video bar's columns: labels at y 33, numbers under them, "/ total" after TIME)
            % sx = [324 386 442 498];
            % lab = {'TRIAL', 'POKES', 'PUMPS', 'TIME'};
            % for k = 1:4
            %     text(ax, sx(k), 32, lab{k}, 'Color', C.muted, 'FontName', 'Segoe UI Semibold', ...
            %         'FontSize', fs(9), 'VerticalAlignment', 'top');
            % end
            % vf = {'FontName', 'Bahnschrift', 'FontSize', fs(22), 'VerticalAlignment', 'top', 'Color', C.text};
            % obj.Txt.trial = text(ax, sx(1) - 1, 42, sprintf('0/%d', nEvents), vf{:});
            % obj.Txt.pokes = text(ax, sx(2) - 1, 42, '0', vf{:});
            % obj.Txt.pumps = text(ax, sx(3) - 1, 42, '0', vf{:});
            % obj.Txt.time  = text(ax, sx(4) - 1, 42, '00:00', vf{:});
            % obj.Txt.total = text(ax, sx(4) + 56, 51, sprintf('/ %s', mmss(obj.D)), 'Color', C.muted, ...
            %     'FontName', 'Bahnschrift', 'FontSize', fs(11), 'VerticalAlignment', 'top');
            % to this:  (v1.6.8: all dy lower with the lanes; dy = 0 without them, as before)
            line(ax, [310 310], [38 62] + dy, 'Color', C.border, 'LineWidth', 0.75);
            % read-outs (the video bar's columns: labels at y 33, numbers under them, "/ total" after TIME)
            sx = [324 386 442 498];
            lab = {'TRIAL', 'POKES', 'PUMPS', 'TIME'};
            for k = 1:4
                text(ax, sx(k), 32 + dy, lab{k}, 'Color', C.muted, 'FontName', 'Segoe UI Semibold', ...
                    'FontSize', fs(9), 'VerticalAlignment', 'top');
            end
            vf = {'FontName', 'Bahnschrift', 'FontSize', fs(22), 'VerticalAlignment', 'top', 'Color', C.text};
            obj.Txt.trial = text(ax, sx(1) - 1, 42 + dy, sprintf('0/%d', nEvents), vf{:});
            obj.Txt.pokes = text(ax, sx(2) - 1, 42 + dy, '0', vf{:});
            obj.Txt.pumps = text(ax, sx(3) - 1, 42 + dy, '0', vf{:});
            obj.Txt.time  = text(ax, sx(4) - 1, 42 + dy, '00:00', vf{:});
            obj.Txt.total = text(ax, sx(4) + 56, 51 + dy, sprintf('/ %s', mmss(obj.D)), 'Color', C.muted, ...
                'FontName', 'Bahnschrift', 'FontSize', fs(11), 'VerticalAlignment', 'top');
            %
            %
            hold(ax, 'off');
            obj.LastS = [];
        end

        function update(obj, S)
            % S: status struct from fcxd_run_session (see sendStatus there)
            if isempty(obj.Ax) || ~isvalid(obj.Ax), return; end
            if ~isfield(S, 'startClock'), return; end
            C = obj.C;
            el = S.elapsed;
            if isempty(obj.Plan) && isfield(S, 'plan') && ~isempty(S.plan)
                obj.Plan = S.plan;                 % exact schedule: ITIs are drawn up front
                obj.D = max(S.plan.total, 1);
                obj.Txt.total.String = sprintf('/ %s', mmss(obj.D));
            end
            % SV, November 13, 2026: I changed
            % if el > obj.D * 0.98
            %     % session runs longer than planned: stretch the timeline
            %     obj.D = el * 1.15;
            %     obj.Txt.total.String = sprintf('/ %s', mmss(obj.D));
            % end
            % to this:
            % (v1.6.1, Sam: "why the end time is 25:36 when the actual run time was 22:53". The plan was
            % 22:43; at 98% of it (22:16) the timeline was stretched to 115% of that = 25:36. Now it grows
            % only past the plan, and only to the time so far)
            D2 = FcxdLiveBar.stretchTotal(obj.D, el);
            if D2 ~= obj.D
                obj.D = D2;
                obj.Txt.total.String = sprintf('/ %s', mmss(obj.D));
            end
            %
            t0 = datenum(S.startClock);
            sec = @(c) (datenum(c) - t0) * 86400;
            tpos = @(t) obj.X0 + max(0, min(t, obj.D)) / obj.D * (obj.X1 - obj.X0);

            obj.Play.XData = tpos(el) * [1 1];

            % planned tones / shocks (dim), redrawn if the timeline length changes
            if ~isempty(obj.Plan) && obj.PlanD ~= obj.D
                % SV, November 16, 2026: I changed
                % obj.drawWins(obj.PlanTone, obj.Plan.tone, tpos, obj.YC - obj.TH/2, obj.TH);
                % to this:  (v1.6.6: tones 8 high over the 4-high track, as on the video bar)
                obj.drawWins(obj.PlanTone, obj.Plan.tone, tpos, obj.YC - 4, 8);
                %
                obj.drawWins(obj.PlanShock, obj.Plan.shock, tpos, obj.YC - 5, 10);
                obj.PlanD = obj.D;
            end

            % tone + shock windows so far
            tw = [winSec(S.ts, 'csp', sec, el); winSec(S.ts, 'csm', sec, el)];
            % SV, November 16, 2026: I changed
            % obj.drawWins(obj.ToneRects, tw, tpos, obj.YC - obj.TH/2, obj.TH);
            % to this:  (v1.6.6, as above)
            obj.drawWins(obj.ToneRects, tw, tpos, obj.YC - 4, 8);
            %
            sw = winSec(S.ts, 'us', sec, el);
            obj.drawWins(obj.ShockRects, sw, tpos, obj.YC - 5, 10);

            % pump / poke ticks
            % SV, November 19, 2026: I changed
            % [xs, ys] = ticks(arrayfun(@(d) (d - t0) * 86400, S.pumpTimes), tpos, obj.YC - obj.TH/2 - [6 2]);
            % set(obj.PumpLine, 'XData', xs, 'YData', ys);
            % [xs, ys] = ticks(arrayfun(@(d) (d - t0) * 86400, S.pokeTimes), tpos, obj.YC + obj.TH/2 + [2 6]);
            % set(obj.PokeLine, 'XData', xs, 'YData', ys);
            % to this:  (v1.6.9, Sam: "put poke and pump on top of the timeline": each its own row, fcxd_bar_layout)
            BL = fcxd_bar_layout();
            [xs, ys] = ticks(arrayfun(@(d) (d - t0) * 86400, S.pumpTimes), tpos, BL.pumpY);
            set(obj.PumpLine, 'XData', xs, 'YData', ys);
            [xs, ys] = ticks(arrayfun(@(d) (d - t0) * 86400, S.pokeTimes), tpos, BL.pokeY);
            set(obj.PokeLine, 'XData', xs, 'YData', ys);
            %

            % pills
            p = S.pins;
            state = struct('tone', p.D3 == 1 || p.D5 == 1, 'shock', p.D4 == 1, ...
                'poke', logical(S.pokeOn), 'pump', logical(S.pumpOn), 'laser', p.D6 == 1, ...
                'light', p.D7 == 1, 'port', p.D9 == 0);
            for k = 1:numel(obj.Pill)
                on = state.(obj.Pill(k).key);
                if on ~= obj.Pill(k).on
                    % SV, November 12, 2026: I changed
                    % if on
                    %     obj.Pill(k).rect.FaceColor = C.(obj.Pill(k).key);
                    %     obj.Pill(k).rect.EdgeColor = C.(obj.Pill(k).key);
                    %     obj.Pill(k).txt.Color = C.dark;
                    % else
                    %     obj.Pill(k).rect.FaceColor = C.panel;
                    %     obj.Pill(k).rect.EdgeColor = C.border;
                    %     obj.Pill(k).txt.Color = C.muted;
                    % end
                    % to this:
                    if on && obj.Silent && strcmp(obj.Pill(k).key, 'tone')
                        obj.Pill(k).rect.FaceColor = C.panel;        % "SILENT" outline (M2)
                        obj.Pill(k).rect.EdgeColor = C.tone;
                        obj.Pill(k).rect.LineWidth = 2;
                        obj.Pill(k).txt.String = 'SILENT';
                        obj.Pill(k).txt.Color = C.tone;
                    elseif on
                        obj.Pill(k).rect.FaceColor = C.(obj.Pill(k).key);
                        obj.Pill(k).rect.EdgeColor = C.(obj.Pill(k).key);
                        obj.Pill(k).txt.Color = C.dark;
                    else
                        obj.pillOff(k);
                    end
                    %
                    obj.Pill(k).on = on;
                end
            end
            obj.drainTone(state.tone, tw, el);   % SV, November 18, 2026: I added (the TONE pill drains to the right)

            % read-outs
            obj.Txt.trial.String = sprintf('%d/%d', S.event, S.nEvents);
            obj.Txt.pokes.String = sprintf('%d', numel(S.pokeTimes));
            obj.Txt.pumps.String = sprintf('%d', numel(S.pumpTimes));
            obj.Txt.time.String  = mmss(el);
            obj.LastS = S;
        end

        function allOff(obj)
            % light nothing (after a session)
            for k = 1:numel(obj.Pill)
                % SV, November 12, 2026: I changed
                % obj.Pill(k).rect.FaceColor = obj.C.panel;
                % obj.Pill(k).rect.EdgeColor = obj.C.border;
                % obj.Pill(k).txt.Color = obj.C.muted;
                % to this:
                obj.pillOff(k);
                %
                obj.Pill(k).on = false;
            end
            obj.drainTone(false, [], 0);   % SV, November 18, 2026: I added (no drain picture after a session)
        end

        % SV, November 18, 2026: I added
        function drainTone(obj, on, tw, el)
            % (Sam's pick A, "but drains to the right") while a tone plays, the TONE pill shows unlit from the left up to
            % the part of the tone already played, lit for the rest. The tone's length comes from the session's exact
            % schedule (Plan.tone); with no schedule the pill just lights, as before.
            if isempty(obj.DrainImg) || ~isvalid(obj.DrainImg), return; end
            f = NaN;
            try
                if on && ~isempty(tw) && ~isempty(obj.Plan) && isfield(obj.Plan, 'tone') && ~isempty(obj.Plan.tone)
                    a = max(tw(:, 1));                                  % the playing tone's start (s)
                    [~, k] = min(abs(obj.Plan.tone(:, 1) - a));
                    len = obj.Plan.tone(k, 2) - obj.Plan.tone(k, 1);
                    if len > 0, f = max(0, min(1, (el - a) / len)); end
                end
            catch
            end
            % SV, November 20, 2026: I changed
            % if isnan(f)
            %     if strcmp(obj.DrainImg.Visible, 'on'), obj.DrainImg.Visible = 'off'; end
            %     obj.DrainCut = -1;
            %     return;
            % end
            % w = size(obj.DrainOn, 2);
            % cut = round(f * w);
            % to this:  (v1.7.1: the pill under the picture hides while the picture shows; the cut counts the margin)
            pr = obj.Pill(1).rect; pt = obj.Pill(1).txt;
            if isnan(f)
                if strcmp(obj.DrainImg.Visible, 'on'), obj.DrainImg.Visible = 'off'; end
                if ~strcmp(pr.Visible, 'on'), pr.Visible = 'on'; pt.Visible = 'on'; end
                obj.DrainCut = -1;
                return;
            end
            w = size(obj.DrainOn, 2); m = obj.DrainM;
            cut = round(m + f * (w - 2 * m));
            %
            if cut ~= obj.DrainCut                 % only when the edge moved a pixel (keeps the view light)
                im = obj.DrainOn;
                if cut > 0, im(:, 1:cut, :) = obj.DrainOff(:, 1:cut, :); end
                obj.DrainImg.CData = im;
                obj.DrainCut = cut;
            end
            % SV, November 20, 2026: I changed
            % if ~strcmp(obj.DrainImg.Visible, 'on'), obj.DrainImg.Visible = 'on'; end
            % to this:
            if ~strcmp(obj.DrainImg.Visible, 'on')
                obj.DrainImg.Visible = 'on';
                pr.Visible = 'off'; pt.Visible = 'off';
            end
            %
        end

        function [on, off] = pillPictures(obj, k)
            % pill k lit and unlit, drawn like the bar's own pill (same font, colours, curvature) at screen size.
            % One hidden figure, printed twice; kept for the next Launch when nothing about the pill changed (the
            % first picture costs ~1-2 s, so later Launches don't pay it again)
            C = obj.C; r = obj.Pill(k).rect.Position; t = obj.Pill(k).txt;
            names = struct('tone', 'TONE', 'shock', 'SHOCK', 'poke', 'POKE', 'pump', 'PUMP', ...
                'laser', 'LASER', 'light', 'LIGHT', 'port', 'PORT');
            key = obj.Pill(k).key;
            % SV, November 20, 2026: I changed
            % wpx = max(8, round(r(3) * obj.Scale)); hpx = max(4, round(r(4) * obj.Scale));
            % sig = sprintf('%s|%d|%d|%d|%g|%s', key, obj.Silent, wpx, hpx, t.FontSize, t.FontName);
            % to this:  (v1.7.1: DrainM px of margin all round, so the pill's whole outline is in the picture, drawn
            % where the real one is: the picture replaces the pill while it drains, nothing of the pill shows round it)
            m = obj.DrainM;
            wpx = max(8, round(r(3) * obj.Scale)) + 2 * m; hpx = max(4, round(r(4) * obj.Scale)) + 2 * m;
            mb = m / obj.Scale;
            sig = sprintf('v171|%s|%d|%d|%d|%g|%s', key, obj.Silent, wpx, hpx, t.FontSize, t.FontName);
            %
            if isfield(obj.PicCache, 'sig') && strcmp(obj.PicCache.sig, sig)
                on = obj.PicCache.on; off = obj.PicCache.off;
                return;
            end
            % SV, November 20, 2026: I changed
            % f = figure('Visible', 'off', 'Units', 'pixels', 'Position', [0 0 wpx hpx], 'Color', C.bg, ...
            %     'InvertHardcopy', 'off', 'MenuBar', 'none', 'ToolBar', 'none');
            % to this:  (v1.7.1: a window can't be narrower than ~128 px, so a smaller pill (a narrower bar on screen)
            % was printed wider than asked and squeezed back into the pill. Now the window is roomy, the pill drawn in
            % its bottom-left corner at exactly wpx x hpx, and that corner cut out of the print (shot, below))
            f = figure('Visible', 'off', 'Units', 'pixels', 'Position', [0 0 max(wpx, 320) max(hpx, 160)], 'Color', C.bg, ...
                'InvertHardcopy', 'off', 'MenuBar', 'none', 'ToolBar', 'none');
            %
            cl = onCleanup(@() delete(f));
            % SV, November 20, 2026: I changed
            % a = axes(f, 'Units', 'pixels', 'Position', [0 0 wpx hpx], 'XLim', [0 r(3)], 'YLim', [0 r(4)], ...
            %     'YDir', 'reverse', 'Visible', 'off', 'Color', C.bg);
            % rc = rectangle(a, 'Position', [0.4 0.4 r(3) - 0.8 r(4) - 0.8], 'Curvature', obj.Pill(k).rect.Curvature);
            % to this:  (v1.7.1: the margin round it; the pill at its real size, like the bar's own)
            a = axes(f, 'Units', 'pixels', 'Position', [0 0 wpx hpx], 'XLim', [-mb r(3) + mb], 'YLim', [-mb r(4) + mb], ...
                'YDir', 'reverse', 'Visible', 'off', 'Color', C.bg);
            rc = rectangle(a, 'Position', [0 0 r(3) r(4)], 'Curvature', obj.Pill(k).rect.Curvature);
            %
            tx = text(a, r(3) / 2, r(4) / 2, '', 'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
                'FontName', t.FontName, 'FontSize', t.FontSize);
            if obj.Silent && strcmp(key, 'tone')
                on = shot(C.panel, C.tone, 2, 'SILENT', C.tone);      % "SILENT" outline (M2)
            else
                on = shot(C.(key), C.(key), 0.75, names.(key), C.dark);
            end
            off = shot(C.panel, C.border, 0.75, names.(key), C.muted);
            if ~isequal(size(on), size(off)), off = imresize(off, [size(on, 1) size(on, 2)]); end
            delete(cl);
            obj.PicCache = struct('sig', sig, 'on', on, 'off', off);

            function im = shot(face, edge, lw, str, tc)
                set(rc, 'FaceColor', face, 'EdgeColor', edge, 'LineWidth', lw);
                set(tx, 'String', str, 'Color', tc);
                drawnow;
                im = print(f, '-RGBImage', '-r96');
                % SV, November 20, 2026: I added  (v1.7.1: the pill's corner of the roomy window, see above)
                if size(im, 1) >= hpx && size(im, 2) >= wpx, im = im(end - hpx + 1:end, 1:wpx, :); end
                %
            end
        end
        %

        % SV, November 12, 2026: I added
        function pillOff(obj, k)
            names = struct('tone', 'TONE', 'shock', 'SHOCK', 'poke', 'POKE', 'pump', 'PUMP', ...
                'laser', 'LASER', 'light', 'LIGHT', 'port', 'PORT');
            obj.Pill(k).rect.FaceColor = obj.C.panel;
            obj.Pill(k).rect.EdgeColor = obj.C.border;
            obj.Pill(k).rect.LineWidth = 0.75;
            obj.Pill(k).txt.String = names.(obj.Pill(k).key);
            obj.Pill(k).txt.Color = obj.C.muted;
        end
        %

        % SV, November 18, 2026: I added
        function h = boxHeight(obj)
            % the box's height: the video bar's 80, LaneDy more with the lanes (the app sizes the bar's row from it)
            h = 80 + obj.LaneDy * logical(obj.Lanes);
        end

        function setLanes(obj, t, platIn, rewIn, frz, platCol, rewCol)
            % (Sam's pick B1) fill the lanes. t = each tracked frame's time, s on the bar's session clock;
            % platIn / rewIn / frz = logical per frame ([] = none); platCol / rewCol = the ROIs' colours, 0-1 RGB
            if ~obj.Lanes || ~isfield(obj.LaneH, 'frz') || ~isvalid(obj.LaneH.frz), return; end
            tpos = @(s) obj.X0 + max(0, min(s, obj.D)) / obj.D * (obj.X1 - obj.X0);
            hs = {obj.LaneH.plat, obj.LaneH.rew, obj.LaneH.frz};
            on = {platIn, rewIn, frz};
            y = obj.LaneY([1 1 2]);
            for q = 1:3
                [V, F] = FcxdLiveBar.runQuads(t, on{q}, tpos, y(q), obj.LaneTH);
                set(hs{q}, 'Faces', zeros(0, 4));            % faces first: no face points past the new vertices
                set(hs{q}, 'Vertices', V, 'Faces', F);
            end
            if numel(platCol) == 3 && ~isequal(obj.LaneH.plat.FaceColor, platCol(:)'), obj.LaneH.plat.FaceColor = platCol; end
            if numel(rewCol) == 3 && ~isequal(obj.LaneH.rew.FaceColor, rewCol(:)'), obj.LaneH.rew.FaceColor = rewCol; end
            % SV, November 19, 2026: I added  (v1.6.9: the PLAT / REW labels in the ROIs' own colours)
            if isfield(obj.LabelH, 'plat') && isvalid(obj.LabelH.plat) && numel(platCol) == 3 && ...
                    ~isequal(obj.LabelH.plat.Color, platCol(:)'), obj.LabelH.plat.Color = platCol; end
            if isfield(obj.LabelH, 'rew') && isvalid(obj.LabelH.rew) && numel(rewCol) == 3 && ...
                    ~isequal(obj.LabelH.rew.Color, rewCol(:)'), obj.LabelH.rew.Color = rewCol; end
            %
        end
        %
    end

    methods (Access = private)
        function drawWins(obj, rects, w, tpos, y, h) %#ok<INUSL>
            for k = 1:min(size(w, 1), numel(rects))
                a = tpos(w(k, 1)); b = max(tpos(w(k, 2)), a + 1.5);
                pos = [a, y, b - a, h];
                if ~isequal(rects(k).Position, pos), rects(k).Position = pos; end
                if ~strcmp(char(rects(k).Visible), 'on'), rects(k).Visible = 'on'; end
            end
        end
    end

    % SV, November 13, 2026: I added
    methods (Static)
        function D = stretchTotal(D, el)
            % the timeline's end: the planned length (exact: the ITIs are drawn up front); once the
            % session runs past it (stopping, saving), the time so far (v1.6.1)
            if el > D, D = el; end
        end
        % SV, November 18, 2026: I added
        % SV, November 19, 2026: I added
        function c = roiDefault(name)
            % (v1.6.9) the ROI labels' colour until setLanes gives the session's own (FCXD_SVv1.roiColor's defaults)
            switch lower(name)
                case 'platform', c = [56 214 232] / 255;
                case 'reward',   c = [236 96 196] / 255;
                otherwise,       c = [184 226 68] / 255;
            end
        end
        %
        function [V, F] = runQuads(t, on, tpos, y, h)
            % one rectangle per run of true frames (from its first frame's time to its last's; a 1-frame run still
            % shows 0.6 box px), as patch vertices + faces; none -> empty
            on = logical(on(:)); t = double(t(:));
            n = min(numel(on), numel(t)); on = on(1:n); t = t(1:n);
            d = diff([false; on; false]); a = find(d == 1); b = find(d == -1) - 1;
            k = numel(a);
            if k == 0, V = zeros(0, 2); F = zeros(0, 4); return; end
            x1 = tpos(t(a)); x2 = max(tpos(t(b)), x1 + 0.6);
            V = [x1, y + zeros(k, 1); x2, y + zeros(k, 1); x2, y + h + zeros(k, 1); x1, y + h + zeros(k, 1)];
            F = (1:k)' + [0, k, 2 * k, 3 * k];
        end
        %
    end
    %
end

function w = winSec(ts, name, sec, el)
% [on off] seconds for ts.<name>_on/_off; an interval still running ends now
w = zeros(0, 2);
on = ts.([name '_on']);
off = ts.([name '_off']);
for k = 1:size(on, 1)
    a = sec(on(k, :));
    if k <= size(off, 1), b = sec(off(k, :)); else, b = el; end
    w(end+1, :) = [a b]; %#ok<AGROW>
end
end

function [xs, ys] = ticks(t, tpos, yr)
n = numel(t);
xs = NaN(1, 3 * n); ys = NaN(1, 3 * n);
for k = 1:n
    x = tpos(t(k));
    xs(3*k-2:3*k-1) = [x x];
    ys(3*k-2:3*k-1) = yr;
end
end

function s = mmss(t)
s = sprintf('%02d:%02d', floor(t / 60), floor(mod(t, 60)));
end

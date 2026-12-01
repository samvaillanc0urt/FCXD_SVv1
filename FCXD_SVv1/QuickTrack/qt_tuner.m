function qt_tuner(videos, varargin)
%QT_TUNER  Slider window for QuickTrack (like BIOBSERVE "Filters and Objects").
%
%   qt_tuner                                  % empty window: add videos or use the live camera
%   qt_tuner('D:\...\x_preprocessed.mp4')     % open one video
%   qt_tuner({'a.mp4', 'b.mp4'})              % several videos in the list
%   qt_tuner({}, 'LiveFolder', 'D:\live')     % live runs saved there without asking
%
%   Left column : source (video files / live camera), sliders, buttons, video list.
%   Right       : raw frame and what the filter sees (small), result (large),
%                 frame slider and timeline (green found, amber doubtful, red lost;
%                 click it to jump to that moment).
%   Drag the gaps between the panels to resize them.  Arrow keys: +-1 frame
%   (up/down: +-25).
%
%   Quick test      : checks the ~240 background frames (spread over the video) in seconds.
%   Run this video  : full tracking -> <video>_QuickTrack.csv (+ quicktrack\ .mat).
%   Run all         : every video in the list, one after another, all CPU cores.
%   Save settings   : .json; reuse with qt_batch(files, 'Settings', json) or
%                     fcxd_quick_track(video, 'Settings', json).
%   Live camera     : tracks the rig camera live (Point Grey, same settings as
%                     FCXD_SVv1; not while FCXD_SVv1 has the camera open).
%                     Stop writes <name>_QuickTrack.csv (+ the video if ticked).
%
%   See also fcxd_quick_track, qt_batch.

if nargin < 1, videos = {}; end
if ischar(videos) || isstring(videos), videos = cellstr(videos); end
ip = inputParser; ip.addParameter('LiveFolder', ''); ip.parse(varargin{:});
liveFolder = char(ip.Results.LiveFolder);

F = fcxd_quick_track('', 'Stage', 'functions');
here = fileparts(mfilename('fullpath'));
setDir = fullfile(here, 'settings');

% ---- settings (same defaults as fcxd_quick_track) ----------------------
o = struct('Mode', 'dark', 'K', 4, 'MinContrast', 10, 'RelContrast', 0.25, 'StrictContrast', 0.55, ...
    'MinArea', 250, 'MaxJump', 40, 'MaxGap', 25, 'SmoothWin', 5, 'Mask', [], ...
    'BarH', [], 'WorkWidth', 320, 'NBg', 240, 'BgPrct', []);
spec = { ...
    'K',              'Threshold (noise SD)',     1,    10,   0.1,  '%.1f', 'Lower = picks up a fainter animal (BIOBSERVE: background filter sensitivity)'; ...
    'MinContrast',    'Min contrast (grey)',      2,    40,   1,    '%.0f', 'Smallest darkening (grey levels) that counts as animal'; ...
    'RelContrast',    'Animal filter',            0.05, 0.6,  0.01, '%.2f', 'Darkening needed as a fraction of the floor brightness (BIOBSERVE: animal filter)'; ...
    'StrictContrast', 'Very dark (centre)',       0.2,  0.9,  0.01, '%.2f', 'Only this dark part is used for the centre: higher ignores grey cable / shadow'; ...
    'MinArea',        'Min size (px^2)',          50,   2000, 10,   '%.0f', 'Smallest blob that can be the mouse, preprocessed-video px (BIOBSERVE: min. animal size)'; ...
    'MaxJump',        'Max velocity (px/frame)',  10,   120,  1,    '%.0f', 'Bigger jumps are thrown out (BIOBSERVE: max. velocity)'; ...
    'MaxGap',         'Max gap (frames)',         0,    100,  1,    '%.0f', 'Gaps up to this many frames are filled in'; ...
    'SmoothWin',      'Smoothing (frames)',       1,    15,   2,    '%.0f', 'Moving median + mean window (BIOBSERVE: track correction)'};
nDet = 5;

% ---- state -------------------------------------------------------------
st = struct('files', {{}}, 'status', {{}}, 'found', [], 'secs', [], 'cur', 0, 'selRow', 0, ...
    'vf', '', 'v', [], 'n', 0, 'fps', NaN, 'M', [], 'G', [], 'P', [], 'k', 1, 'frame', [], ...
    'test', [], 'testS', [], 'testX', [], 'testVideo', '', 'track', [], 'tlMode', '', 'tlMap', [], ...
    'src', 'file', 'cam', [], 'timer', [], 'live', [], 'stopAll', false, 'lastDir', 'D:\');
st.models = containers.Map();
st.lastRender = tic;
L = struct('cw', 320, 'tw', 280, 'th', 34);   % resizable sizes (px)
drag = ''; dragStart = [0 0]; L0 = L; splits = struct('name', {}, 'rect', {}, 'cursor', {});

% ---- window ------------------------------------------------------------
fig = figure('Name', 'QuickTrack tuner', 'NumberTitle', 'off', 'MenuBar', 'none', 'ToolBar', 'none', ...
    'Units', 'pixels', 'Position', [60 60 1400 860], 'Color', [0.94 0.94 0.94], ...
    'WindowButtonDownFcn', @mDown, 'WindowButtonMotionFcn', @mMove, 'WindowButtonUpFcn', @mUp, ...
    'WindowKeyPressFcn', @keyPress, 'CloseRequestFcn', @onClose, 'Visible', 'off');
bgc = fig.Color;
h = struct();
hp = uipanel(fig, 'Units', 'pixels', 'BorderType', 'none', 'BackgroundColor', bgc);
txt = @(s, varargin) uicontrol(hp, 'Style', 'text', 'String', s, 'HorizontalAlignment', 'left', ...
    'BackgroundColor', bgc, 'Units', 'pixels', varargin{:});
btn = @(s, cb, varargin) uicontrol(hp, 'Style', 'pushbutton', 'String', s, 'Units', 'pixels', 'Callback', cb, varargin{:});

h.srcFile = uicontrol(hp, 'Style', 'togglebutton', 'String', 'Video files', 'Value', 1, 'Units', 'pixels', ...
    'Callback', @(~, ~) setSource('file'));
h.srcLive = uicontrol(hp, 'Style', 'togglebutton', 'String', 'Live camera', 'Value', 0, 'Units', 'pixels', ...
    'Callback', @(~, ~) setSource('live'));
h.mode = uicontrol(hp, 'Style', 'popupmenu', 'String', {'Dark animal / bright floor', 'Bright animal / dark floor'}, ...
    'Units', 'pixels', 'Callback', @onMode);
h.hdrDet = txt('Detection', 'FontWeight', 'bold');
h.hdrCln = txt('Cleanup', 'FontWeight', 'bold');
for i = 1:size(spec, 1)
    h.lab(i) = txt(spec{i,2}, 'TooltipString', spec{i,7});
    h.val(i) = uicontrol(hp, 'Style', 'edit', 'Units', 'pixels', 'Callback', @(~, ~) onEdit(i), ...
        'TooltipString', spec{i,7});
    rng_ = spec{i,4} - spec{i,3};
    h.sl(i) = uicontrol(hp, 'Style', 'slider', 'Units', 'pixels', 'Min', spec{i,3}, 'Max', spec{i,4}, ...
        'Value', o.(spec{i,1}), 'SliderStep', [spec{i,5}/rng_, min(1, 10*spec{i,5}/rng_)], ...
        'Callback', @(~, ~) onSlider(i, true), 'TooltipString', spec{i,7});
    addlistener(h.sl(i), 'ContinuousValueChange', @(~, ~) onSlider(i, false));
end
h.area = btn('Draw tracking area', @onDrawArea, 'TooltipString', 'Click corners on the result picture; double-click to finish');
h.areaClr = btn('Clear area', @onClearArea);
h.found = txt('Found: -', 'FontWeight', 'bold');
h.test = btn('Quick test', @onTest, 'TooltipString', 'Check ~240 frames spread over the whole video (a few seconds)');
h.run = btn('Run this video', @onRun, 'TooltipString', 'Track every frame and write <video>_QuickTrack.csv');
h.save = btn('Save settings...', @onSaveSettings);
h.load = btn('Load settings...', @onLoadSettings);
% file mode: video list
h.qHdr = txt('Videos', 'FontWeight', 'bold');
h.add = btn('Add videos...', @onAddVideos);
h.addDir = btn('Add folder...', @onAddFolder, 'TooltipString', 'Adds every *_preprocessed.mp4 in the folder and its subfolders');
h.runAll = btn('Run all', @onRunAll, 'TooltipString', 'Track every video in the list that is not done yet');
h.remove = btn('Remove', @onRemove);
h.q = uitable(hp, 'Units', 'pixels', 'ColumnName', {'Video', 'Status', 'Found %', 'Time'}, 'RowName', [], ...
    'Data', cell(0, 4), 'CellSelectionCallback', @onQueueSelect);
% live mode
h.lConnect = btn('Connect camera', @onConnect);
h.lEmpty = btn('Background: empty arena', @(~, ~) startBg('bg'), ...
    'TooltipString', 'Take the background from 1 s of video with NO mouse in the box (best)');
h.lLearn = btn('Background: learn 60 s', @(~, ~) startBg('learn'), ...
    'TooltipString', 'Mouse in the box and moving: background from 60 s of video');
h.lStart = btn('Start tracking', @onLiveStart);
h.lRec = uicontrol(hp, 'Style', 'checkbox', 'String', 'Also save the video (uncompressed AVI)', ...
    'Units', 'pixels', 'BackgroundColor', bgc, 'Value', 0);
h.lInfo = txt('Not connected.');
h.status = txt('Add videos (or switch to Live camera) to start.', 'ForegroundColor', [0.25 0.25 0.25]);

% ---- picture panels ----------------------------------------------------
[h.axRaw, h.imRaw] = mkAxes();
[h.axFil, h.imFil] = mkAxes();
[h.axRes, h.imRes] = mkAxes();
lbl = {'Color', 'w', 'BackgroundColor', 'k', 'VerticalAlignment', 'top', 'FontSize', 9, 'HitTest', 'off', 'Margin', 1};
h.xRaw = text(h.axRaw, 2, 2, 'Raw', lbl{:});
h.xFil = text(h.axFil, 2, 2, 'Filter', lbl{:});
hold(h.axRes, 'on');
h.oOther = line(h.axRes, NaN, NaN, 'Color', [1 0.65 0.15], 'LineWidth', 1, 'HitTest', 'off');
h.oBlob  = line(h.axRes, NaN, NaN, 'Color', [0.75 0.75 0.75], 'LineStyle', '--', 'LineWidth', 1, 'HitTest', 'off');
h.oSel   = line(h.axRes, NaN, NaN, 'Color', [0.15 0.85 0.65], 'LineWidth', 1.5, 'HitTest', 'off');
h.oAxis  = line(h.axRes, NaN, NaN, 'Color', [0.2 0.9 1], 'LineWidth', 1, 'HitTest', 'off');
h.oMask  = line(h.axRes, NaN, NaN, 'Color', [1 1 0], 'LineStyle', '--', 'LineWidth', 1, 'HitTest', 'off');
h.oTrail = line(h.axRes, NaN, NaN, 'Color', [1 0.35 1], 'LineWidth', 1, 'HitTest', 'off');
h.oCen   = line(h.axRes, NaN, NaN, 'LineStyle', 'none', 'Marker', 'o', 'MarkerSize', 7, ...
    'MarkerFaceColor', [0.55 0.9 0.2], 'MarkerEdgeColor', 'k', 'HitTest', 'off');
h.oTrk   = line(h.axRes, NaN, NaN, 'LineStyle', 'none', 'Marker', '+', 'MarkerSize', 14, ...
    'Color', [1 0.35 1], 'LineWidth', 2, 'HitTest', 'off');
h.oHead  = line(h.axRes, NaN, NaN, 'LineStyle', 'none', 'Marker', 'o', 'MarkerSize', 8, ...
    'MarkerFaceColor', 'w', 'MarkerEdgeColor', 'k', 'HitTest', 'off');
h.oTxt   = text(h.axRes, 2, 2, '', lbl{:});
h.oLeg   = text(h.axRes, 2, 10, {'green = body (used for the centre), white dot = head', 'grey dashed = ignored (cable, tail)', ...
    'orange = other dark blobs,  pink + = saved track'}, lbl{:}, 'VerticalAlignment', 'bottom', 'FontSize', 8);
h.prev = uicontrol(fig, 'Style', 'pushbutton', 'String', '<', 'Callback', @(~, ~) goFrame(st.k - 1));
h.next = uicontrol(fig, 'Style', 'pushbutton', 'String', '>', 'Callback', @(~, ~) goFrame(st.k + 1));
h.fsl = uicontrol(fig, 'Style', 'slider', 'Min', 1, 'Max', 2, 'Value', 1, 'Callback', @(s, ~) goFrame(round(s.Value)));
addlistener(h.fsl, 'ContinuousValueChange', @(s, ~) onFrameDrag(s));
h.fed = uicontrol(fig, 'Style', 'edit', 'String', '', 'Callback', @(s, ~) goFrame(str2double(s.String)));
h.axTl = axes(fig, 'Units', 'pixels', 'XTick', [], 'YTick', [], 'Box', 'on', 'XColor', [0.6 0.6 0.6], 'YColor', [0.6 0.6 0.6]);
h.imTl = image(h.axTl, repmat(reshape([0.85 0.85 0.85], 1, 1, 3), 1, 10), 'ButtonDownFcn', @onTimeline);
set(h.axTl, 'XTick', [], 'YTick', [], 'XLim', [0.5 10.5], 'YLim', [0.5 1.5]);
h.tlCur = line(h.axTl, [1 1], [0.5 1.5], 'Color', 'k', 'LineWidth', 2, 'HitTest', 'off');
quiet(h.axTl);
h.tTl = uicontrol(fig, 'Style', 'text', 'String', 'Timeline: run "Quick test" or "Run this video"', ...
    'HorizontalAlignment', 'left', 'BackgroundColor', bgc);

syncSliders();
fig.SizeChangedFcn = @(~, ~) relayout();
relayout();
fig.Visible = 'on';
if ~isempty(videos), addFiles(videos); end

%% ===================== layout ===========================================
    function [ax, im] = mkAxes()
        ax = axes(fig, 'Units', 'pixels', 'Color', [0.2 0.2 0.2]);
        im = image(ax, zeros(10, 10, 3, 'uint8'), 'HitTest', 'off');
        axis(ax, 'image'); axis(ax, 'off');
        quiet(ax);
    end

    function quiet(ax)
        try disableDefaultInteractivity(ax); catch, end
        try ax.Toolbar.Visible = 'off'; catch, end
    end

    function relayout()
        p = fig.Position; Wf = p(3); Hf = p(4); m = 8; g = 6; lh = 16;
        L.cw = min(max(L.cw, 270), max(270, Wf - 400));
        hp.Position = [m m L.cw Hf - 2*m];
        layoutColumn(L.cw, Hf - 2*m);
        x0 = m + L.cw + g; wImg = max(200, Wf - x0 - m);
        L.th = min(max(L.th, 16), 200);
        yTl = m; yTlT = yTl + L.th + 1;                 % timeline + its label
        yFr = yTlT + lh + g;  hFr = 22;                 % frame row
        yImg = yFr + hFr + g; hImg = max(100, Hf - m - yImg);
        top = yImg + hImg;
        asp = 0.75; if ~isempty(st.G), asp = st.G.h / st.G.w; end   % picture height / width
        % thumbnails: raw above filter, sized by the column width
        L.tw = min(max(L.tw, 80), max(80, wImg - 200));
        tw = min(L.tw, (hImg - g) / 2 / asp); th = tw * asp;
        h.axRaw.Position = [x0, top - th, tw, th];
        h.axFil.Position = [x0, top - 2*th - g, tw, th];
        % result: as large as fits, top-left aligned
        xr = x0 + L.tw + g; wAv = wImg - L.tw - g;
        wr = min(wAv, hImg / asp); hr = wr * asp;
        h.axRes.Position = [xr, top - hr, wr, hr];
        h.prev.Position = [x0, yFr, 26, hFr];
        h.fsl.Position = [x0 + 30, yFr + 2, wImg - 30 - 30 - 80, hFr - 4];
        h.next.Position = [x0 + wImg - 30 - 80 + 4, yFr, 26, hFr];
        h.fed.Position = [x0 + wImg - 76, yFr, 76, hFr];
        h.tTl.Position = [x0, yTlT, wImg, lh];
        h.axTl.Position = [x0, yTl, wImg, L.th];
        splits = struct('name', {'cw', 'tw', 'th'}, ...
            'rect', {[m + L.cw, m, g, Hf - 2*m], [x0 + L.tw, yImg, g, hImg], [x0, yFr - g, wImg, g]}, ...
            'cursor', {'left', 'left', 'top'});
    end

    function layoutColumn(w, hc)
        x = 4; ww = w - 8; y = hc;
        y = y - 26; h.srcFile.Position = [x y ww/2 - 2 24]; h.srcLive.Position = [x + ww/2 + 2 y ww/2 - 2 24];
        y = y - 30; h.mode.Position = [x y ww 24];
        y = y - 22; h.hdrDet.Position = [x y ww 16];
        lw = round(0.46 * ww); vw = 46;                 % label | slider | value on one line
        for k = 1:size(spec, 1)
            if k == nDet + 1, y = y - 22; h.hdrCln.Position = [x y ww 16]; end
            y = y - 24;
            h.lab(k).Position = [x y - 2 lw 18];
            h.sl(k).Position = [x + lw + 2, y + 1, ww - lw - vw - 6, 16];
            h.val(k).Position = [x + ww - vw, y, vw, 20];
        end
        y = y - 28; h.area.Position = [x y ww*0.6 - 2 24]; h.areaClr.Position = [x + ww*0.6 + 2 y ww*0.4 - 2 24];
        y = y - 26; h.found.Position = [x y ww 20];
        y = y - 28; h.test.Position = [x y ww/2 - 2 24]; h.run.Position = [x + ww/2 + 2 y ww/2 - 2 24];
        y = y - 28; h.save.Position = [x y ww/2 - 2 24]; h.load.Position = [x + ww/2 + 2 y ww/2 - 2 24];
        yTop = y - 10; yBot = 44;
        h.status.Position = [x 2 ww 38];
        % file mode: video list
        h.qHdr.Position = [x yTop - 16 ww 16];
        yb = yTop - 16 - 28; bw = ww/4;
        h.add.Position = [x yb bw - 3 24]; h.addDir.Position = [x + bw yb bw - 3 24];
        h.runAll.Position = [x + 2*bw yb bw - 3 24]; h.remove.Position = [x + 3*bw yb bw - 3 24];
        h.q.Position = [x yBot ww max(40, yb - 4 - yBot)];
        h.q.ColumnWidth = {max(60, ww - 175), 70, 52, 48};
        % live mode
        yl = yTop - 26;
        h.lConnect.Position = [x yl ww 24];
        yl = yl - 28; h.lEmpty.Position = [x yl ww/2 - 2 24]; h.lLearn.Position = [x + ww/2 + 2 yl ww/2 - 2 24];
        yl = yl - 28; h.lStart.Position = [x yl ww 24];
        yl = yl - 24; h.lRec.Position = [x yl ww 20];
        h.lInfo.Position = [x yBot ww max(20, yl - 4 - yBot)];
        isFile = strcmp(st.src, 'file');
        set([h.prev h.next h.fsl h.fed h.tTl h.axTl h.imTl h.tlCur], 'Visible', onoff(isFile));
        set([h.qHdr h.add h.addDir h.runAll h.remove h.q], 'Visible', onoff(isFile));
        set([h.lConnect h.lEmpty h.lLearn h.lStart h.lRec h.lInfo], 'Visible', onoff(~isFile));
        set([h.test h.run], 'Enable', onoff(isFile));
    end

    function s = onoff(tf), if tf, s = 'on'; else, s = 'off'; end, end

%% ===================== mouse: splitters ==================================
    function k = hitSplit(cp)
        k = 0;
        for j = 1:numel(splits)
            r = splits(j).rect;
            if cp(1) >= r(1) - 2 && cp(1) <= r(1) + r(3) + 2 && cp(2) >= r(2) - 2 && cp(2) <= r(2) + r(4) + 2
                k = j; return
            end
        end
    end

    function mDown(~, ~)
        k = hitSplit(fig.CurrentPoint);
        if k > 0, drag = splits(k).name; dragStart = fig.CurrentPoint; L0 = L; end
    end

    function mMove(~, ~)
        cp = fig.CurrentPoint;
        if isempty(drag)
            k = hitSplit(cp);
            if k > 0, want = splits(k).cursor; else, want = 'arrow'; end
            if ~strcmp(fig.Pointer, want) && ~strcmp(fig.Pointer, 'watch'), fig.Pointer = want; end
            return
        end
        d = cp - dragStart;
        switch drag
            case 'cw',  L.cw = L0.cw + d(1);
            case 'tw',  L.tw = L0.tw + d(1);
            case 'th',  L.th = L0.th + d(2);
        end
        relayout();
    end

    function mUp(~, ~), drag = ''; end

    function keyPress(~, ev)
        if strcmp(st.src, 'live') || isempty(st.v), return; end
        switch ev.Key
            case 'rightarrow', goFrame(st.k + 1);
            case 'leftarrow',  goFrame(st.k - 1);
            case 'uparrow',    goFrame(st.k + 25);
            case 'downarrow',  goFrame(st.k - 25);
        end
    end

%% ===================== settings ==========================================
    function syncSliders()
        for k = 1:size(spec, 1)
            v = o.(spec{k,1});
            h.sl(k).Value = min(max(v, spec{k,3}), spec{k,4});
            h.val(k).String = sprintf(spec{k,6}, v);
        end
        h.mode.Value = 1 + strcmpi(o.Mode, 'bright');
    end

    function v = cleanVal(k, v)
        v = min(max(v, spec{k,3}), spec{k,4});
        v = round(v / spec{k,5}) * spec{k,5};
        if strcmp(spec{k,1}, 'SmoothWin'), v = 2 * round((v - 1) / 2) + 1; end
        if spec{k,5} >= 1, v = round(v); end
    end

    function onSlider(k, final)
        v = cleanVal(k, h.sl(k).Value);
        o.(spec{k,1}) = v; h.val(k).String = sprintf(spec{k,6}, v);
        if final || toc(st.lastRender) > 0.08, applySettings(); end
    end

    function onEdit(k)
        v = str2double(h.val(k).String);
        if isnan(v), v = o.(spec{k,1}); end
        v = cleanVal(k, v); o.(spec{k,1}) = v;
        syncSliders(); applySettings();
    end

    function applySettings()
        if isempty(st.G) || isempty(st.P), return; end
        st.P = F.makeParams(st.G, o, st.P);
        render();
    end

    function onMode(~, ~)
        modes = {'dark', 'bright'}; newMode = modes{h.mode.Value};
        if strcmp(newMode, o.Mode), return; end
        o.Mode = newMode;
        st.models = containers.Map();                   % background depends on the mode
        if strcmp(st.src, 'file') && st.cur > 0
            selectVideo(st.cur);
        elseif strcmp(st.src, 'live') && ~isempty(st.cam)
            st.P = F.makeParams(st.G, o); setStatus('Mode changed: take the background again.');
        end
    end

    function s = settingsStruct()
        s = struct('Mode', o.Mode, 'K', o.K, 'MinContrast', o.MinContrast, 'RelContrast', o.RelContrast, ...
            'StrictContrast', o.StrictContrast, 'MinArea', o.MinArea, 'MaxJump', o.MaxJump, ...
            'MaxGap', o.MaxGap, 'SmoothWin', o.SmoothWin, 'Mask', o.Mask);
    end

    function c = settingsPairs()
        s = settingsStruct(); fn = fieldnames(s); c = cell(1, 2*numel(fn));
        for j = 1:numel(fn), c{2*j-1} = fn{j}; c{2*j} = s.(fn{j}); end
    end

    function onSaveSettings(~, ~)
        if ~isfolder(setDir), mkdir(setDir); end
        [f, d] = uiputfile('*.json', 'Save QuickTrack settings', fullfile(setDir, 'my_rig.json'));
        if isequal(f, 0), return; end
        fid = fopen(fullfile(d, f), 'w'); fprintf(fid, '%s', jsonencode(settingsStruct())); fclose(fid);
        setStatus(sprintf('Saved %s. Use it with qt_batch(files, ''Settings'', ''%s'').', f, fullfile(d, f)));
    end

    function onLoadSettings(~, ~)
        start = setDir; if ~isfolder(start), start = here; end
        [f, d] = uigetfile('*.json', 'Load QuickTrack settings', start);
        if isequal(f, 0), return; end
        s = jsondecode(fileread(fullfile(d, f)));
        oldMode = o.Mode;
        for fn = fieldnames(s)'
            if isfield(o, fn{1}), o.(fn{1}) = s.(fn{1}); end
        end
        if ~isempty(o.Mask), o.Mask = reshape(double(o.Mask), [], 2); end
        syncSliders();
        if ~strcmp(oldMode, o.Mode)
            st.models = containers.Map();
            if st.cur > 0 && strcmp(st.src, 'file'), selectVideo(st.cur); return; end
        end
        applySettings();
        setStatus(['Loaded ' f]);
    end

    function onDrawArea(~, ~)
        if isempty(st.G), return; end
        setStatus('Click the corners of the tracking area on the result picture; double-click to finish.');
        try
            roi = drawpolygon(h.axRes, 'Color', 'y');
            pos = roi.Position; delete(roi);
        catch
            return
        end
        if size(pos, 1) < 3, return; end
        [sx, sy] = contentScale();
        o.Mask = [(pos(:,1) - 0.5) * sx + 0.5, (pos(:,2) - 0.5) * sy + 0.5 + st.G.barH];
        applySettings(); setStatus('Tracking area set (yellow). Only blobs inside it count.');
    end

    function onClearArea(~, ~), o.Mask = []; applySettings(); end

    function [sx, sy] = contentScale()
        % mp4 px per content (source) px
        sx = st.G.s2mp4(1) / st.G.f; sy = st.G.s2mp4(2) / st.G.f;
    end

%% ===================== video list ========================================
    function onAddVideos(~, ~)
        [f, d] = uigetfile({'*.mp4;*.avi', 'Videos (*.mp4, *.avi)'}, 'Add videos', st.lastDir, 'MultiSelect', 'on');
        if isequal(f, 0), return; end
        st.lastDir = d; addFiles(fullfile(d, cellstr(f)));
    end

    function onAddFolder(~, ~)
        d = uigetdir(st.lastDir, 'Add every *_preprocessed.mp4 in this folder (and subfolders)');
        if isequal(d, 0), return; end
        st.lastDir = d;
        Lf = dir(fullfile(d, '**', '*_preprocessed.mp4'));
        if isempty(Lf), Lf = dir(fullfile(d, '**', '*.avi')); end
        if isempty(Lf), setStatus('No *_preprocessed.mp4 or .avi found there.'); return; end
        addFiles(fullfile({Lf.folder}, {Lf.name}));
    end

    function addFiles(list)
        list = cellstr(list); list = list(:)';
        new = list(~ismember(list, st.files) & cellfun(@isfile, list));
        for j = 1:numel(new)
            st.files{end+1} = new{j}; st.found(end+1) = NaN; st.secs(end+1) = NaN;
            [dd, nm] = fileparts(new{j});
            if isfile(fullfile(dd, [nm '_QuickTrack.csv'])), st.status{end+1} = 'has csv'; else, st.status{end+1} = 'queued'; end
        end
        refreshQueue();
        setStatus(sprintf('%d video(s) in the list.', numel(st.files)));
        if st.cur == 0 && ~isempty(st.files), selectVideo(1); end
    end

    function refreshQueue()
        n = numel(st.files); D = cell(n, 4);
        for j = 1:n
            [~, nm, ex] = fileparts(st.files{j});
            nm = regexprep([nm ex], '_preprocessed\.mp4$', '');
            if j == st.cur, nm = ['> ' nm]; end
            D(j, :) = {nm, st.status{j}, fmtNum(st.found(j), '%.1f'), fmtTime(st.secs(j))};
        end
        h.q.Data = D;
    end

    function s = fmtNum(v, f), if isnan(v), s = ''; else, s = sprintf(f, v); end, end
    function s = fmtTime(v), if isnan(v), s = ''; else, s = sprintf('%d:%02d', floor(v/60), round(mod(v, 60))); end, end

    function onQueueSelect(~, ev)
        if isempty(ev.Indices), return; end
        st.selRow = ev.Indices(1, 1);
        if st.selRow ~= st.cur, selectVideo(st.selRow); end
    end

    function onRemove(~, ~)
        j = st.selRow; if j < 1 || j > numel(st.files), j = st.cur; end
        if j < 1, return; end
        if isKey(st.models, st.files{j}), remove(st.models, st.files{j}); end
        st.files(j) = []; st.status(j) = []; st.found(j) = []; st.secs(j) = [];
        if st.cur == j, st.cur = 0; clearVideo(); elseif st.cur > j, st.cur = st.cur - 1; end
        st.selRow = 0; refreshQueue();
    end

    function clearVideo()
        st.vf = ''; st.v = []; st.n = 0; st.M = []; st.G = []; st.P = []; st.frame = [];
        st.track = []; st.test = []; st.tlMode = '';
        h.imRaw.CData = zeros(10, 10, 3, 'uint8'); h.imFil.CData = h.imRaw.CData; h.imRes.CData = h.imRaw.CData;
        drawTimeline();
    end

    function selectVideo(j)
        st.cur = j; refreshQueue();
        vf = st.files{j};
        busy(true, sprintf('Opening %s: building the background (about 20 s the first time)...', shortName(vf)));
        try
            st.vf = vf; st.v = VideoReader(vf); st.n = st.v.NumFrames; st.fps = st.v.FrameRate;
            if isKey(st.models, vf)
                M = st.models(vf);
            else
                M = fcxd_quick_track(vf, 'Stage', 'model', 'Verbose', false, 'Mode', o.Mode, 'BarH', o.BarH, ...
                    'WorkWidth', o.WorkWidth, 'NBg', o.NBg, 'BgPrct', o.BgPrct, 'K', o.K, ...
                    'MinContrast', o.MinContrast, 'RelContrast', o.RelContrast, 'MinArea', o.MinArea);
                st.models(vf) = M;
            end
            for kk = keys(st.models)                      % keep test frames only for the open video
                if ~strcmp(kk{1}, vf), Mk = st.models(kk{1}); Mk.sample = []; st.models(kk{1}) = Mk; end
            end
            st.M = M; st.G = M.G; st.P = F.makeParams(st.G, o, M.P);
            relayout();
            st.test = []; st.track = loadTrack(vf);
            if ~isempty(st.track), st.tlMode = 'track'; else, st.tlMode = ''; end
            h.fsl.Max = max(2, st.n); h.fsl.SliderStep = [1 / max(1, st.n - 1), min(1, 10 * st.fps / max(1, st.n - 1))];
            goFrame(round(st.n / 2));
            drawTimeline();
            busy(false, sprintf('%s: %d frames, %.1f fps, noise %.1f grey levels.', shortName(vf), st.n, st.fps, st.P.sigma));
        catch e
            busy(false, ['Could not open: ' e.message]);
        end
    end

    function QT = loadTrack(vf)
        QT = [];
        [d, nm] = fileparts(vf); f = fullfile(d, 'quicktrack', [nm '_quicktrack.mat']);
        if isfile(f)
            try S = load(f, 'QT'); QT = S.QT; catch, end
        end
    end

    function s = shortName(f), [~, s] = fileparts(f); s = regexprep(s, '_preprocessed$', ''); end

%% ===================== frames + drawing ==================================
    function onFrameDrag(s)
        if toc(st.lastRender) > 0.05, goFrame(round(s.Value)); end
    end

    function goFrame(k)
        if isempty(st.v) || isnan(k), return; end
        k = min(max(round(k), 1), st.n);
        st.k = k; st.frame = read(st.v, k);
        h.fsl.Value = k; h.fed.String = sprintf('%d', k);
        render(); moveCursor();
    end

    function render()
        st.lastRender = tic;
        if isempty(st.frame) || isempty(st.G), return; end
        G = st.G; P = st.P; f = G.f;
        fr = st.frame;
        if size(fr, 3) == 3, gch = fr(:,:,2); else, gch = fr(:,:,1); end
        content = gch(G.rows, G.cols);
        rgb = repmat(content, 1, 1, 3);
        setImg(h.axRaw, h.imRaw, rgb);
        if ~isfield(P, 'bg')                       % live camera before a background exists
            setImg(h.axRes, h.imRes, rgb); setImg(h.axFil, h.imFil, zeros(G.h, G.w, 3, 'uint8'));
            set([h.oOther h.oBlob h.oSel h.oAxis h.oCen h.oHead h.oTrk h.oTrail], 'XData', NaN, 'YData', NaN);
            h.oTxt.String = 'no background yet'; drawMask(); drawnow limitrate; return
        end
        [S1, X1] = F.prepFrames(fr, P);
        [Mr, ~, D, BW, bodies] = F.processStack(S1, P, false, X1);
        thr = max(P.K * P.sigma, P.minC);
        g8 = uint8(255 * min(1, max(0, D / (3 * thr))));
        fil = repmat(g8 / 2, 1, 1, 3);
        col = uint8([40 220 170]);
        for c = 1:3, ch = fil(:,:,c); ch(BW) = col(c); fil(:,:,c) = ch; end
        if ~all(P.mask(:)), fil(repmat(~P.mask, 1, 1, 3)) = fil(repmat(~P.mask, 1, 1, 3)) / 3; end
        setImg(h.axFil, h.imFil, fil);
        h.xFil.String = sprintf('Filter: green = darker than %.0f grey levels', thr);
        setImg(h.axRes, h.imRes, rgb);
        toC = @(u) (u - 0.5) * f + 0.5;
        % outlines: body used for the centre green; rest of that blob (cable,
        % tail) grey dashed; other dark blobs orange
        [Bd, Lb] = bwboundaries(BW, 8, 'noholes');
        nC = Mr(1); cx = Mr(2); cy = Mr(3);
        selLab = 0; bx_ = NaN; by_ = NaN;
        if nC > 0 && ~isempty(bodies{1})
            labs = Lb(bodies{1}); labs = labs(labs > 0);
            if ~isempty(labs), selLab = mode(labs); end
            bm = false(G.h, G.w); bm(bodies{1}) = true;
            Bb = bwboundaries(bm, 8, 'noholes');
            for j = 1:numel(Bb)
                bx_ = [bx_; NaN; toC(Bb{j}(:,2))]; by_ = [by_; NaN; toC(Bb{j}(:,1))]; %#ok<AGROW>
            end
        end
        areas = accumarray(Lb(Lb > 0), 1, [numel(Bd) 1]);
        [ox, oy] = deal(NaN); [sx_, sy_] = deal(NaN);
        for j = 1:numel(Bd)
            if j == selLab, sx_ = toC(Bd{j}(:,2)); sy_ = toC(Bd{j}(:,1)); continue; end
            if areas(j) < P.minArea, continue; end
            ox = [ox; NaN; toC(Bd{j}(:,2))]; oy = [oy; NaN; toC(Bd{j}(:,1))]; %#ok<AGROW>
        end
        set(h.oOther, 'XData', ox, 'YData', oy); set(h.oBlob, 'XData', sx_, 'YData', sy_);
        set(h.oSel, 'XData', bx_, 'YData', by_);
        h.oLeg.Position = [2, size(rgb, 1) - 2, 0];
        if nC > 0
            set(h.oCen, 'XData', toC(cx), 'YData', toC(cy));
            hs = Mr(14:29);                                   % 16 head-direction scores of this frame
            if any(hs ~= 0)
                [~, b] = max(hs); th = -pi + (b - 0.5) * 2*pi/16; rr = 1.17 * Mr(5);
                set(h.oHead, 'XData', toC(cx + rr * cos(th)), 'YData', toC(cy + rr * sin(th)));
                set(h.oAxis, 'XData', toC([cx, cx + rr * cos(th)]), 'YData', toC([cy, cy + rr * sin(th)]));
            else
                set([h.oHead h.oAxis], 'XData', NaN, 'YData', NaN);
            end
        else
            set([h.oCen h.oAxis h.oHead], 'XData', NaN, 'YData', NaN);
        end
        % position from the full run (pink +, last 2 s as a trail)
        [sx, sy] = contentScale();
        if ~isempty(st.track) && strcmp(st.src, 'file') && st.k <= size(st.track.MidBack, 2)
            q = st.track.MidBack; a = max(1, st.k - round(2 * st.fps)):st.k;
            set(h.oTrk, 'XData', (q(1, st.k) - 0.5) / sx + 0.5, 'YData', (q(2, st.k) - G.barH - 0.5) / sy + 0.5);
            set(h.oTrail, 'XData', (q(1, a) - 0.5) / sx + 0.5, 'YData', (q(2, a) - G.barH - 0.5) / sy + 0.5);
        else
            set([h.oTrk h.oTrail], 'XData', NaN, 'YData', NaN);
        end
        drawMask();
        if strcmp(st.src, 'live')
            h.oTxt.String = sprintf('live frame %d', st.k);
        else
            t = (st.k - 1) / st.fps;
            h.oTxt.String = sprintf('frame %d / %d   %d:%04.1f', st.k, st.n, floor(t / 60), mod(t, 60));
        end
        drawnow limitrate;
    end

    function drawMask()
        if isempty(o.Mask) || isempty(st.G), set(h.oMask, 'XData', NaN, 'YData', NaN); return; end
        [sx, sy] = contentScale(); mk = o.Mask([1:end 1], :);
        set(h.oMask, 'XData', (mk(:,1) - 0.5) / sx + 0.5, 'YData', (mk(:,2) - st.G.barH - 0.5) / sy + 0.5);
    end

    function setImg(ax, im, C)
        if ~isequal(size(im.CData), size(C))
            im.XData = [1 size(C, 2)]; im.YData = [1 size(C, 1)];
            ax.XLim = [0.5 size(C, 2) + 0.5]; ax.YLim = [0.5 size(C, 1) + 0.5];
        end
        im.CData = C;
    end

%% ===================== timeline ==========================================
    function drawTimeline()
        cols = [0.85 0.85 0.85; 0.55 0.8 0.3; 0.98 0.65 0.15; 0.88 0.28 0.28];
        if strcmp(st.tlMode, 'track') && ~isempty(st.track)
            T = st.track; N = numel(T.ok);
            cls = ones(1, N);
            cls(~T.ok) = 2;                                  % gap-filled / jump removed
            cls(isnan(T.MidBack(1, :))) = 3;                 % missing
            nb = min(N, 1500); bi = ceil((1:N) / N * nb);
            cb = accumarray(bi', cls', [nb 1], @max)';
            st.tlMap = round(((1:nb) - 0.5) / nb * N);
            h.tTl.String = sprintf('Whole video: found %.1f%%  (green found, amber filled in / jump removed, red missing). Click to jump.', T.pctFound);
            setFound(sprintf('Found: %.1f%% of frames (full run)', T.pctFound));
        elseif strcmp(st.tlMode, 'test') && ~isempty(st.test)
            cb = st.test.cls; st.tlMap = st.test.idx; nb = numel(cb);
            h.tTl.String = sprintf(['Test, %d frames: found %.1f%%, doubtful %.1f%%, lost %.1f%%  ' ...
                '(green / amber = thin or two similar blobs / red). Click to jump.'], ...
                nb, 100 * mean(cb == 1), 100 * mean(cb == 2), 100 * mean(cb == 3));
        else
            nb = 10; cb = zeros(1, nb); st.tlMap = [];
            h.tTl.String = 'Timeline: run "Quick test" or "Run this video".';
        end
        img = reshape(cols(cb + 1, :), 1, nb, 3);
        h.imTl.CData = img; h.imTl.XData = [1 nb]; h.axTl.XLim = [0.5 nb + 0.5];
        moveCursor();
    end

    function moveCursor()
        if isempty(st.tlMap), set(h.tlCur, 'XData', [NaN NaN]); return; end
        [~, b] = min(abs(st.tlMap - st.k));
        set(h.tlCur, 'XData', [b b]);
    end

    function onTimeline(~, ~)
        if isempty(st.tlMap) || strcmp(st.src, 'live'), return; end
        b = min(max(round(h.axTl.CurrentPoint(1, 1)), 1), numel(st.tlMap));
        goFrame(st.tlMap(b));
    end

    function setFound(s), h.found.String = s; end

%% ===================== test + run ========================================
    function onTest(~, ~)
        if isempty(st.v), setStatus('Open a video first.'); return; end
        busy(true, 'Testing frames spread over the video...');
        try
            if isfield(st.M, 'sample') && ~isempty(st.M.sample)     % the background frames: no extra reading
                idx = st.M.sample.idx;
                Mt = F.processStack(single(st.M.sample.B), st.P, false, single(st.M.sample.BX));
            else
                idx = unique(round(linspace(1, st.n, 302))); idx = idx(2:end-1);
                if ~strcmp(st.testVideo, st.vf) || isempty(st.testS)
                    useP = license('test', 'distrib_computing_toolbox');
                    nW = 1; if useP, nW = F.ensurePool([]); end
                    [st.testS, st.testX] = F.sampleFrames(st.vf, idx, st.P, useP, nW);
                    st.testVideo = st.vf;
                end
                Mt = F.processStack(st.testS, st.P, false, st.testX);
            end
            C = F.candidatesToMp4(Mt, st.G);
            hw1 = reshape(C(4, 1, :), 1, []); hw2 = reshape(C(4, 2, :), 1, []);
            hwTyp = median(hw1, 'omitnan');
            cls = ones(1, numel(idx));
            cls(~isnan(hw1) & (hw1 < 0.6 * hwTyp | hw2 > 0.8 * hw1)) = 2;
            cls(isnan(hw1)) = 3;
            st.test = struct('idx', idx, 'cls', cls); st.tlMode = 'test';
            drawTimeline();
            setFound(sprintf('Found: %.1f%% (test of %d frames)', 100 * mean(cls == 1), numel(cls)));
            busy(false, 'Test done. Amber/red parts of the timeline show where to look.');
        catch e
            busy(false, ['Test failed: ' e.message]);
        end
    end

    function onRun(~, ~)
        if isempty(st.v), setStatus('Open a video first.'); return; end
        runOne(st.cur);
        st.tlMode = 'track'; drawTimeline(); render();
    end

    function runOne(j)
        vf = st.files{j};
        st.status{j} = 'tracking...'; refreshQueue();
        busy(true, sprintf('Tracking %s (progress in the MATLAB command window)...', shortName(vf)));
        t = tic;
        try
            args = settingsPairs();
            if isKey(st.models, vf), args = [args, {'Model', st.models(vf)}]; end
            QT = fcxd_quick_track(vf, args{:});
            st.found(j) = QT.pctFound; st.status{j} = 'done';
            if j == st.cur, st.track = QT; end
            msg = sprintf('%s done: found %.1f%%.', shortName(vf), QT.pctFound);
            if ~isfield(QT, 'csvFile'), msg = [msg ' NOT saved (Box folder?)']; st.status{j} = 'done, not saved'; end
        catch e
            st.status{j} = 'error'; msg = sprintf('%s failed: %s', shortName(vf), e.message);
        end
        st.secs(j) = toc(t); refreshQueue(); busy(false, msg);
    end

    function onRunAll(~, ~)
        if strcmp(h.runAll.String, 'Stop')
            st.stopAll = true; h.runAll.String = 'Stopping...'; return
        end
        todo = find(~strcmp(st.status, 'done'));
        if isempty(todo), setStatus('Everything in the list is done.'); return; end
        st.stopAll = false; h.runAll.String = 'Stop';
        h.runAll.TooltipString = 'Stops after the current video';
        tAll = tic;
        for j = todo
            drawnow;
            if st.stopAll, break; end
            runOne(j);
        end
        h.runAll.String = 'Run all'; h.runAll.TooltipString = 'Track every video in the list that is not done yet';
        if st.cur > 0 && strcmp(st.status{st.cur}, 'done')
            st.track = loadTrack(st.vf); st.tlMode = 'track'; drawTimeline(); render();
        end
        setStatus(sprintf('Run all: %d done in %.1f min.', sum(strcmp(st.status(todo), 'done')), toc(tAll) / 60));
    end

%% ===================== live camera =======================================
    function setSource(s)
        h.srcFile.Value = strcmp(s, 'file'); h.srcLive.Value = strcmp(s, 'live');
        if strcmp(s, st.src), return; end
        if strcmp(s, 'file')
            liveDisconnect();
            st.src = 'file';
            if st.cur > 0, selectVideo(st.cur); else, clearVideo(); end
        else
            st.src = 'live'; st.G = []; st.P = []; st.frame = [];
            st.tlMode = ''; drawTimeline();
            setStatus('Live camera: Connect, take a background, then Start tracking.');
        end
        relayout();
    end

    function onConnect(~, ~)
        if ~isempty(st.cam), liveDisconnect(); h.lConnect.String = 'Connect camera'; return; end
        busy(true, 'Connecting to the camera...');
        vid = [];
        try
            vid = openCamera();
            rp = vid.ROIPosition; res = rp(3:4);     % (imaq objects allow no chained indexing)
            st.cam = vid; st.G = F.makeGeom(res(1), res(2), false, o); st.P = F.makeParams(st.G, o); relayout();
            st.live = struct('phase', 'preview', 'B', [], 'BX', [], 'need', 0, 'lastT', -Inf, 'tStart', [], ...
                'rows', [], 'ts', [], 'count', 0, 'done', 0, 'file', '', 'rec', false, 't0', tic);
            start(vid);
            st.timer = timer('Period', 0.1, 'ExecutionMode', 'fixedSpacing', 'BusyMode', 'drop', ...
                'TimerFcn', @(~, ~) liveTick(), 'ErrorFcn', @(~, e) setStatus(['Live error: ' e.Data.message]));
            start(st.timer);
            h.lConnect.String = 'Disconnect camera';
            h.lInfo.String = 'Connected. Next: take a background (empty arena is best).';
            busy(false, sprintf('Camera connected (%dx%d). Take a background next.', res(1), res(2)));
        catch e
            if ~isempty(st.timer) && isvalid(st.timer), stop(st.timer); delete(st.timer); end
            st.timer = [];
            if ~isempty(vid) && isvalid(vid), try stop(vid); catch, end, delete(vid); end
            st.cam = [];
            busy(false, ['Camera: ' e.message ' (Is FCXD_SVv1 open? Only one program can use the camera.)']);
        end
    end

    function vid = openCamera()
        try
            vid = videoinput('pointgrey', 1, 'F7_Mono8_1024x768_Mode1');   % same as FCXD_SVv1
        catch
            info = imaqhwinfo; vid = [];
            for a = info.InstalledAdaptors
                ai = imaqhwinfo(a{1});
                if ~isempty(ai.DeviceIDs), vid = videoinput(a{1}, ai.DeviceIDs{1}); break; end
            end
            if isempty(vid), error('No camera found.'); end
        end
        src = getselectedsource(vid);
        try src.ExposureMode = 'Auto'; catch, end
        try src.FrameRate = 50; catch, end
        try src.GainMode = 'Auto'; catch, end
        try src.ShutterMode = 'Auto'; catch, end
        vid.FramesPerTrigger = Inf; vid.ReturnedColorSpace = 'grayscale'; vid.LoggingMode = 'memory';
    end

    function startBg(kind)
        if isempty(st.cam), setStatus('Connect the camera first.'); return; end
        st.live.phase = kind; st.live.B = []; st.live.BX = []; st.live.lastT = -Inf;
        if strcmp(kind, 'bg')
            setStatus('Background: 1 s of the EMPTY arena...');
        else
            setStatus('Background: learning for 60 s (the mouse should move around)...');
        end
        st.live.tStart = tic;
    end

    function liveTick()
        if isempty(st.cam) || ~isvalid(fig), return; end
        vid = st.cam; n = vid.FramesAvailable;
        if n == 0, return; end
        [fr, ts] = getdata(vid, n, 'uint8');
        lv = st.live; first = lv.count + 1; lv.count = lv.count + n;
        switch lv.phase
            case 'bg'
                [S1, X1] = F.prepFrames(fr, st.P); lv.B = cat(3, lv.B, S1); lv.BX = cat(3, lv.BX, X1);
                if size(lv.B, 3) >= 50, lv = finishBg(lv); end
            case 'learn'
                for j = 1:n
                    if ts(j) - lv.lastT >= 0.5
                        [S1, X1] = F.prepFrames(fr(:,:,:,j), st.P);
                        lv.B = cat(3, lv.B, S1); lv.BX = cat(3, lv.BX, X1); lv.lastT = ts(j);
                    end
                end
                h.lInfo.String = sprintf('Learning background: %d / 120 frames', size(lv.B, 3));
                if size(lv.B, 3) >= 120, lv = finishBg(lv); end
            case 'track'
                j0 = first - lv.trackStart;              % 0-based index of fr(:,:,:,1) in this run
                need = j0 + n;
                if size(lv.rows, 1) < need
                    lv.rows = [lv.rows; NaN(max(need - size(lv.rows, 1), 3000), 37)];
                    lv.ts = [lv.ts; NaN(max(need - numel(lv.ts), 3000), 1)];
                end
                sel = 1:n;
                if n > 40, sel = unique([1:ceil(n / 25):n, n]); end   % falling behind: thin out
                [S1, X1] = F.prepFrames(fr(:,:,:,sel), st.P);
                lv.rows(j0 + sel, :) = F.processStack(S1, st.P, false, X1);
                lv.ts(j0 + (1:n)) = ts;
                lv.done = lv.done + numel(sel); lv.nTrack = need;
                h.lInfo.String = sprintf(['Tracking: %d frames (%.1f min), %.0f%% processed live.\n' ...
                    'Missed frames are filled in from neighbours; the saved video can be re-tracked later.'], ...
                    need, (ts(end) - lv.ts(1)) / 60, 100 * lv.done / need);
        end
        st.live = lv;
        st.frame = fr(:,:,:,end); st.k = lv.count;
        if toc(st.lastRender) > 0.1, render(); end
    end

    function lv = finishBg(lv)
        st.P = F.bgFromStack(lv.B, lv.BX, st.P, struct('BgPrct', bgPrct()));
        lv.B = []; lv.BX = []; lv.phase = 'preview';
        h.lInfo.String = sprintf('Background set (noise %.1f grey levels). Check the result picture, then Start tracking.', st.P.sigma);
        setStatus('Background set.');
    end

    function p = bgPrct()
        if isempty(o.BgPrct), if strcmpi(o.Mode, 'bright'), p = 10; else, p = 90; end, else, p = o.BgPrct; end
    end

    function onLiveStart(~, ~)
        if isempty(st.cam), setStatus('Connect the camera first.'); return; end
        if strcmp(st.live.phase, 'track'), liveStop(); return; end
        if ~isfield(st.P, 'bg'), setStatus('Take a background first.'); return; end
        stamp = datestr(now, 'yyyy-mm-dd_HH-MM-SS');
        if h.lRec.Value, f = ['live_' stamp '.avi']; else, f = ['live_' stamp '_QuickTrack.csv']; end
        if ~isempty(liveFolder)
            d = liveFolder; if ~isfolder(d), mkdir(d); end
        else
            [f, d] = uiputfile(['*' f(end-3:end)], 'Save live run as', fullfile('D:\', f));
            if isequal(f, 0), return; end
        end
        if contains(lower(d), [filesep 'box' filesep])
            setStatus('Pick a folder outside Box (e.g. D:\).'); return
        end
        vid = st.cam; stop(vid); flushdata(vid);
        if h.lRec.Value
            vw = VideoWriter(fullfile(d, f), 'Grayscale AVI'); vw.FrameRate = 50;
            vid.LoggingMode = 'disk&memory'; vid.DiskLogger = vw;
        else
            vid.LoggingMode = 'memory';
        end
        st.live.file = fullfile(d, f); st.live.rec = logical(h.lRec.Value);
        st.live.rows = []; st.live.ts = []; st.live.done = 0; st.live.nTrack = 0;
        st.live.count = 0; st.live.trackStart = 1; st.live.phase = 'track';
        start(vid);
        h.lStart.String = 'Stop tracking'; set([h.lEmpty h.lLearn h.lConnect h.lRec], 'Enable', 'off');
        setStatus(['Tracking live -> ' f]);
    end

    function liveStop()
        vid = st.cam; stop(vid);
        liveTick();                                    % frames still in memory
        st.live.phase = 'preview';
        if st.live.rec
            while vid.DiskLoggerFrameCount < vid.FramesAcquired, pause(0.2); end
            vid.LoggingMode = 'memory';
        end
        lv = st.live; n = lv.nTrack;
        busy(true, 'Saving the live track...');
        try
            Mall = lv.rows(1:n, :);
            oF = struct('MaxJump', o.MaxJump, 'MaxGap', o.MaxGap, 'SmoothWin', o.SmoothWin);
            QT = F.finishTrack(Mall, st.G, st.P, oF);
            tsr = lv.ts(1:n)'; QT.timestamps_s = tsr - tsr(1);
            QT.fps = (n - 1) / max(eps, tsr(end) - tsr(1));
            QT.nFrames = n; QT.frames = [1 n]; QT.params = settingsStruct(); QT.params.live = true;
            QT.pctProcessedLive = 100 * lv.done / max(1, n);
            [d, nm] = fileparts(lv.file);
            if lv.rec, QT.videoFile = lv.file; csv = fullfile(d, [nm '_QuickTrack.csv']); else, QT.videoFile = ''; csv = lv.file; nm = regexprep(nm, '_QuickTrack$', ''); end
            F.writeDlcCsv(csv, [1 n], {'Mid_Back'}, {QT.MidBack}, {QT.ok});
            sub = fullfile(d, 'quicktrack'); if ~isfolder(sub), mkdir(sub); end
            save(fullfile(sub, [nm '_quicktrack.mat']), 'QT', '-v7.3');
            msg = sprintf('Saved %s (%d frames, %.1f fps, found %.1f%%).', csv, n, QT.fps, QT.pctFound);
        catch e
            msg = ['Saving failed: ' e.message];
        end
        ws = warning('off', 'all'); start(vid); warning(ws);   % (stale DiskLogger warning in memory mode)
        h.lStart.String = 'Start tracking'; set([h.lEmpty h.lLearn h.lConnect h.lRec], 'Enable', 'on');
        busy(false, msg); h.lInfo.String = msg;
    end

    function liveDisconnect()
        if ~isempty(st.live) && isfield(st.live, 'phase') && strcmp(st.live.phase, 'track'), liveStop(); end
        if ~isempty(st.timer) && isvalid(st.timer), stop(st.timer); delete(st.timer); end
        st.timer = [];
        if ~isempty(st.cam) && isvalid(st.cam)
            try stop(st.cam); catch, end
            delete(st.cam);
        end
        st.cam = [];
        if isfield(h, 'lInfo') && isvalid(h.lInfo), h.lInfo.String = 'Not connected.'; end
    end

%% ===================== misc ==============================================
    function busy(tf, msg)
        if tf, fig.Pointer = 'watch'; else, fig.Pointer = 'arrow'; end
        if nargin > 1, setStatus(msg); end
        drawnow;
    end

    function setStatus(s), if isvalid(h.status), h.status.String = s; end, end

    function onClose(~, ~)
        try liveDisconnect(); catch, end
        delete(fig);
    end
end

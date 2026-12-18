function varargout = fcxd_shock_review(cmd, varargin)
%FCXD_SHOCK_REVIEW  Review each shock of a session from its video, and correct the avoided / shocked count (v1.7.8).
%   Sam, 2026-12-08: "i also want to be able to review the successful shock avoids at the end of the session if i chose
%   to ... pulling a 4sec clip of each 2sec shock (1sec before and 1 after) ... two buttons that say avoided or shocked,
%   and whichever the computer assigned previously would be highlighted, but i can select the other option if
%   necessary ... optional ... at the end of the session or at the end of the experiment or whenever. i need to be able
%   to have accurate shocks avoided counts." Then: a Review button on the Run tab's SHOCKS AVOIDED tile, "all shocks from
%   that session", normal speed ("not half speed"), and the .mp4 bar and map PDF keep the computer's count ("ok fine we
%   can fix later"). Layout B (every clip at once, click one to see it big) after the 5-minute timer; Sam leaned B.
%   Design: FCXD Pipeline\FCXD_SVv1\design\v178 Shock review (Sam 2026-12-08).md
%
%   R   = fcxd_shock_review('load', sessDir)       the session's shocks, the computer's verdicts and any saved review
%   R   = fcxd_shock_review('set', R, k, verdict)  verdict 'avoided' | 'shocked' | '' (back to the computer's)
%   R   = fcxd_shock_review('save', R, boxDir)     writes <session>\QuickTrack\shock_review.json; with boxDir, also into
%                                                  the session's Box folder when that folder is already there
%   C   = fcxd_shock_review('counts', R)           .avoided .of (with Sam's corrections), .computerAvoided .computerOf
%   F   = fcxd_shock_review('clips', R, tileSize)  the clips: F{k} = tileSize x tileSize x n uint8 (gray), 25 frames/s
%   fig = fcxd_shock_review('window', sessDir, opts)  the review window. opts: .boxDir, .onChange(C, R), .quiet (tests)
%
%   The computer's verdict is the Run tab's rule (FcxdLiveTracker.shockVerdict) on the session's live or re-tracked
%   track (QuickTrack\*_live_quicktrack.mat), shock times on the video's own timeline (frame times, as the video job
%   does). Retrieval without shocks: the last us_dur s of each tone (FcxdLiveTracker.pretendWindows), labeled
%   "Not avoided" instead of "Shocked". Nothing else is changed: the .mat, the .mp4 and the map PDF stay as they are.
%
%   shock_review.json (one per session; the Plot add-on reads it):
%     app, session, video, fps, pretend, rule, updated
%     shocks(k): n, tone (the CS+ it belongs to, 1-based), on_s, off_s (video time, s), on_frame, off_frame (1-based
%                video frames), computer ('avoided' | 'shocked' | 'lost' | 'unknown'), sam ('' | 'avoided' | 'shocked'),
%                final ('avoided' | 'shocked' | 'unknown'), reviewed_at
%     counts: avoided, of, computer_avoided, computer_of
%
% SV, December 8, 2026: I added this file.
switch cmd
    case 'load',   varargout{1} = loadSession(varargin{:});
    case 'set',    varargout{1} = setVerdict(varargin{:});
    case 'save',   varargout{1} = saveReview(varargin{:});
    case 'counts', varargout{1} = counts(varargin{:});
    case 'clips',  varargout{1} = readClips(varargin{:});
    case 'window', varargout{1} = openWindow(varargin{:});
    otherwise, error('fcxd:shockReview', 'Unknown command %s', cmd);
end
end

% ========================================================================= the session's shocks
function R = loadSession(sessDir)
R = struct('ok', false, 'msg', '', 'sessDir', char(sessDir), 'id', '', 'matPath', '', 'mp4', '', 'liveMat', '', ...
    'fps', 50, 'nFrames', 0, 'width', 0, 'height', 0, 'pretend', false, 'usDur', 2, 'crop', [], 'platPoly', [], ...
    'file', '', 'shocks', struct('n', {}, 'tone', {}, 'on_s', {}, 'off_s', {}, 'on_frame', {}, 'off_frame', {}, ...
    'computer', {}, 'sam', {}, 'final', {}, 'reviewed_at', {}));
d = char(sessDir);
if ~isfolder(d), R.msg = ['No such folder: ' d]; return; end
R.file = fullfile(d, 'QuickTrack', 'shock_review.json');
m = dir(fullfile(d, '*.mat'));
m = m(~contains(lower({m.name}), 'quicktrack'));
if isempty(m), R.msg = 'No session .mat in this folder. Pick the session folder itself (it holds the .mat and the video).'; return; end
[~, newest] = max([m.datenum]);
R.matPath = fullfile(d, m(newest).name);
v = dir(fullfile(d, '*_preprocessed.mp4'));
if isempty(v)
    R.msg = ['No _preprocessed.mp4 in this session folder yet. The video job makes it after the session ' ...
        '(Video jobs); review opens once it is done.'];
    return;
end
R.mp4 = fullfile(d, v(1).name);
q = dir(fullfile(d, 'QuickTrack', '*_live_quicktrack.mat'));
if ~isempty(q), R.liveMat = fullfile(q(1).folder, q(1).name); end
try
    D = load(R.matPath);
catch e
    R.msg = ['Could not read the session .mat: ' e.message]; return;
end
if ~isfield(D, 'ts'), R.msg = 'The session .mat has no event times (ts).'; return; end
if isfield(D, 'exp_ID'), R.id = char(string(D.exp_ID)); else, [~, R.id] = fileparts(d); end
try
    vr = VideoReader(R.mp4);
    R.fps = vr.FrameRate; R.width = vr.Width; R.height = vr.Height;
    R.nFrames = round(vr.Duration * vr.FrameRate);
    try R.nFrames = vr.NumFrames; catch, end
catch e
    R.msg = ['Could not open the video: ' e.message]; return;
end
usDur = 2; if isfield(D, 'us_dur'), usDur = double(D.us_dur); end
csDur = []; if isfield(D, 'cs_dur'), csDur = double(D.cs_dur); end
R.usDur = usDur;
% events in s after camera_on, then on the video's timeline through the real frame times (as fcxd_build_encode_job)
camOn = matVecToDt(D.ts.camera_on);
shocks = relIntervals(toIntervals(D.ts.us_on, D.ts.us_off), camOn);
csPlus = relIntervals(toIntervals(D.ts.csp_on, D.ts.csp_off), camOn);
ft = [];
try
    si = D.session_info;
    if isfield(si, 'frame_times') && isfield(si, 'frame_times_complete') && si.frame_times_complete && ...
            numel(si.frame_times) == R.nFrames
        ft = double(si.frame_times(:));
    end
catch
end
if ~isempty(ft)
    f = @(x) reshape(interp1(ft, (0:numel(ft) - 1)' / R.fps, x(:), 'linear', 'extrap'), size(x));
    shocks = f(shocks); csPlus = f(csPlus);
end
xd = []; if isfield(D, 'xd'), xd = D.xd; end
if isempty(shocks) && FcxdLiveTracker.pretendShocks(R.id, xd)
    R.pretend = true;
    shocks = FcxdLiveTracker.pretendWindows(csPlus, usDur, csDur);
end
shocks = shocks(all(isfinite(shocks), 2), :);
if isempty(shocks)
    R.msg = 'This session has no shocks to review.';
    return;
end
% the computer's verdicts: the Run tab's rule on the saved track (as fcxd_stats_bar)
[verdict, R.platPoly, picRows] = computerVerdicts(R, D, shocks);
R.crop = cropBox(R.platPoly, R.width, picRows);
for k = 1:size(shocks, 1)
    tone = find(csPlus(:, 1) <= shocks(k, 1) + 0.01 & csPlus(:, 2) >= shocks(k, 1) - 0.5, 1);
    if isempty(tone), tone = 0; end
    R.shocks(k) = struct('n', k, 'tone', tone, 'on_s', shocks(k, 1), 'off_s', shocks(k, 2), ...
        'on_frame', round(shocks(k, 1) * R.fps) + 1, 'off_frame', round(shocks(k, 2) * R.fps) + 1, ...
        'computer', verdict{k}, 'sam', '', 'final', '', 'reviewed_at', '');
end
% a review saved before: Sam's verdicts back, matched by order and time
if isfile(R.file)
    try
        S = jsondecode(fileread(R.file));
        old = S.shocks;
        for k = 1:numel(R.shocks)
            j = find([old.n] == k, 1);
            if ~isempty(j) && abs(old(j).on_s - R.shocks(k).on_s) < 0.5 && ~isempty(old(j).sam)
                R.shocks(k).sam = char(old(j).sam);
                R.shocks(k).reviewed_at = char(old(j).reviewed_at);
            end
        end
    catch e
        R.msg = ['The saved review could not be read and was not used: ' e.message];
    end
end
R = finals(R);
R.ok = true;
end

function [verdict, platPoly, picRows] = computerVerdicts(R, D, shocks)
n = size(shocks, 1);
verdict = repmat({'unknown'}, n, 1);
platPoly = [];
picRows = [1 R.height];
names = {}; polys = {};
if isfield(D, 'rois') && isstruct(D.rois) && isfield(D.rois, 'names')
    names = cellstr(D.rois.names); polys = D.rois.mp4;
    if isfield(D.rois, 'barH') && ~isempty(D.rois.barH), picRows(1) = double(D.rois.barH) + 1; end
    if isfield(D.rois, 'frameSize') && numel(D.rois.frameSize) >= 2, picRows(2) = min(R.height, double(D.rois.frameSize(2))); end
end
p = find(strcmpi(names, 'platform'), 1);
if ~isempty(p), platPoly = double(polys{p}); end
if isempty(R.liveMat), return; end
try
    S = load(R.liveMat, 'QT');
    Q = S.QT;
catch
    return;
end
if ~isfield(Q, 'frame') || isempty(Q.frame), return; end
if isfield(Q, 'barH') && isfield(Q, 'mp4Size'), picRows = [double(Q.barH) + 1, min(R.height, double(Q.mp4Size(2)))]; end
[tv, ord] = sort((double(Q.frame(:)) - 1) / R.fps);
ok = logical(Q.ok(ord)); ok = ok(:);
N = numel(tv);
if isfield(Q, 'In') && size(Q.In, 1) == N && isfield(Q, 'roiNames')
    qn = cellstr(Q.roiNames);
    pq = find(strcmpi(qn, 'platform'), 1);
    has = ~isempty(pq);
    platIn = false(N, 1); if has, platIn = logical(Q.In(ord, pq)); end
else
    has = ~isempty(platPoly);
    platIn = false(N, 1);
    if has
        X = Q.MidBack(1, ord)'; Y = Q.MidBack(2, ord)';
        platIn = ok & inpolygon(X, Y, platPoly(:, 1), platPoly(:, 2));
    end
end
for k = 1:n
    verdict{k} = FcxdLiveTracker.shockVerdict(tv, ok, platIn, shocks(k, 1), shocks(k, 2), has);
end
end

function c = cropBox(poly, W, picRows)
% a square around the platform ROI with a margin, inside the camera picture (not the info bars); no platform: the picture
y0 = picRows(1); y1 = picRows(2);
if isempty(poly)
    c = [1, y0, W, y1 - y0 + 1];
    return;
end
bx = [min(poly(:, 1)), max(poly(:, 1))]; by = [min(poly(:, 2)), max(poly(:, 2))];
side = round(max(diff(bx), diff(by)) * 3);   % (2.4 first: a mouse stepping off left the picture; 3 keeps it in view)
side = min([side, W, y1 - y0 + 1]);
cx = mean(bx); cy = mean(by);
x = round(cx - side / 2); y = round(cy - side / 2);
x = min(max(x, 1), W - side + 1); y = min(max(y, y0), y1 - side + 1);
c = [x, y, side, side];
end

function R = finals(R)
for k = 1:numel(R.shocks)
    s = R.shocks(k);
    if ~isempty(s.sam), f = s.sam;
    elseif strcmp(s.computer, 'avoided'), f = 'avoided';
    elseif any(strcmp(s.computer, {'shocked', 'lost'})), f = 'shocked';
    else, f = 'unknown';
    end
    R.shocks(k).final = f;
end
end

function R = setVerdict(R, k, verdict)
if ~any(strcmp(verdict, {'avoided', 'shocked', ''})), error('fcxd:shockReview', 'Verdict must be avoided, shocked or empty'); end
R.shocks(k).sam = verdict;
if isempty(verdict), R.shocks(k).reviewed_at = ''; else, R.shocks(k).reviewed_at = datestr(now, 'yyyy-mm-dd HH:MM:SS'); end
R = finals(R);
end

function C = counts(R)
fin = {R.shocks.final}; com = {R.shocks.computer};
C = struct('avoided', nnz(strcmp(fin, 'avoided')), 'of', nnz(~strcmp(fin, 'unknown')), ...
    'computerAvoided', nnz(strcmp(com, 'avoided')), 'computerOf', nnz(~strcmp(com, 'unknown')), ...
    'changed', nnz(arrayfun(@(s) ~isempty(s.sam) && ~strcmp(s.sam, computerFinal(s.computer)), R.shocks)), ...
    'n', numel(R.shocks));
end

function f = computerFinal(c)
% the computer's verdict as a final one: lost counts as shocked (the Run tab's rule), unknown stays unknown
if strcmp(c, 'avoided'), f = 'avoided'; elseif any(strcmp(c, {'shocked', 'lost'})), f = 'shocked'; else, f = 'unknown'; end
end

function msg = saveReview(R, boxDir)
% writes the review; returns a line for the log
if nargin < 2, boxDir = ''; end
C = counts(R);
S = struct('app', ['FCXD_SVv1 ' FCXD_SVv1.VERSION], 'session', R.id, 'video', '', 'fps', R.fps, ...
    'pretend', R.pretend, 'rule', ['computer = FcxdLiveTracker.shockVerdict: on the platform on every tracked frame ' ...
    'from 0.5 s before the shock to its end; lost = shocked; final = sam where Sam picked one'], ...
    'updated', datestr(now, 'yyyy-mm-dd HH:MM:SS'), 'shocks', R.shocks, ...
    'counts', struct('avoided', C.avoided, 'of', C.of, 'computer_avoided', C.computerAvoided, 'computer_of', C.computerOf));
[~, nm, ex] = fileparts(R.mp4); S.video = [nm ex];
if ~isfolder(fileparts(R.file)), mkdir(fileparts(R.file)); end
fid = fopen(R.file, 'w');
if fid < 0, error('fcxd:shockReview', 'Could not write %s', R.file); end
fwrite(fid, jsonencode(S), 'char'); fclose(fid);
msg = sprintf('Shock review saved: %d/%d avoided (computer %d/%d), %s.', C.avoided, C.of, C.computerAvoided, C.computerOf, R.id);
% the session's Box folder, only when it is already there (the video job made it); never for test runs
if isempty(boxDir), return; end
try
    I = fcxd_parse_id(R.id);
    if ~I.ok || I.isTest, return; end
    bs = fullfile(boxDir, I.condition, I.sessionName);
    if ~isfolder(bs), msg = [msg ' Not on Box yet (no Box session folder).']; return; end
    bq = fullfile(bs, 'QuickTrack'); if ~isfolder(bq), mkdir(bq); end
    copyfile(R.file, bq, 'f');
    msg = [msg ' Copied to Box.'];
catch e
    msg = [msg ' Box copy failed: ' e.message];
end
end

% ========================================================================= the clips
function F = readClips(R, ts)
% every shock from 1 s before to 1 s after, cropped around the platform, gray, ts x ts, 25 frames/s
if nargin < 2, ts = 180; end
F = cell(1, numel(R.shocks));
vr = VideoReader(R.mp4);
c = R.crop;
step = max(1, round(R.fps / 25));
for k = 1:numel(R.shocks)
    t0 = max(0, R.shocks(k).on_s - 1); t1 = min(vr.Duration, R.shocks(k).off_s + 1);
    nMax = ceil((t1 - t0) * R.fps / step) + 2;
    A = zeros(ts, ts, nMax, 'uint8'); n = 0; i = 0;
    try
        vr.CurrentTime = t0;
        while hasFrame(vr) && vr.CurrentTime <= t1 + 0.5 / R.fps
            fr = readFrame(vr); i = i + 1;
            if mod(i - 1, step), continue; end
            g = fr(c(2):c(2) + c(4) - 1, c(1):c(1) + c(3) - 1, :);
            if size(g, 3) == 3, g = rgb2gray(g); end
            n = n + 1; A(:, :, n) = imresize(g, [ts ts]);
            if n == nMax, break; end
        end
    catch
    end
    F{k} = A(:, :, 1:max(1, n));
end
end

% ========================================================================= the window
function fig = openWindow(sessDir, opts)
if nargin < 2, opts = struct(); end
quiet = isfield(opts, 'quiet') && opts.quiet;
old = findall(0, 'Type', 'figure', 'Tag', 'FCXD_SVv1_shock_review');
if ~isempty(old), delete(old); end
R = loadSession(sessDir);
if ~R.ok
    fig = [];
    if isfield(opts, 'onError')
        opts.onError(R.msg);
    elseif ~quiet
        f = uifigure('Name', 'Review shocks', 'Position', [300 300 460 170]);
        uialert(f, R.msg, 'Review shocks', 'CloseFcn', @(~, ~) delete(f));
    end
    return;
end
n = numel(R.shocks);
nc = min(5, n); nr = ceil(n / nc);
ss = get(0, 'ScreenSize');
TS = 180;                                    % tile size (px), smaller when many shocks must fit the screen
TS = min(TS, floor(min((ss(3) - 120) / nc - 14, (ss(4) - 220) / nr - 50)));
TS = max(TS, 110); cellW = TS + 14; cellH = TS + 50;   % a cell = tile + computer line + two buttons
barH = 22;                                   % the time bar at the top of the drawing
W = nc * cellW; H = barH + nr * cellH;
fig = uifigure('Name', ['Review shocks - ' R.id], 'Tag', 'FCXD_SVv1_shock_review', 'Visible', ~quiet, ...
    'Position', [80, max(40, ss(4) - H - 160), max(W + 40, 640), H + 110]);
g = uigridlayout(fig, [3 1]); g.RowHeight = {26, '1x', 18}; g.Padding = [12 8 12 8]; g.RowSpacing = 6;
hd = uigridlayout(g, [1 4]); hd.Padding = [0 0 0 0]; hd.ColumnWidth = {'1x', 'fit', 120, 90};
lbl = uilabel(hd, 'Text', 'Loading the clips...', 'FontWeight', 'bold', 'FontSize', 13);
lblNote = uilabel(hd, 'Text', '', 'FontColor', [0.40 0.40 0.40]);
back = uibutton(hd, 'Text', 'Back to all', 'Visible', 'off');
uibutton(hd, 'Text', 'Close', 'ButtonPushedFcn', @(~, ~) close(fig));
ax = uiaxes(g);
ax.XLim = [0 W]; ax.YLim = [0 H]; ax.YDir = 'reverse'; ax.DataAspectRatio = [1 1 1];
ax.XTick = []; ax.YTick = []; ax.Box = 'off'; ax.XColor = 'none'; ax.YColor = 'none'; ax.Color = fig.Color;
try ax.Toolbar.Visible = 'off'; catch, end
try disableDefaultInteractivity(ax); catch, end
colormap(ax, gray(256)); ax.CLim = [0 255];
hint = uilabel(g, 'FontColor', [0.45 0.45 0.45], 'FontSize', 11, 'Text', ...
    'All clips play at normal speed: 1 s before the shock to 1 s after (red border = shock on). Click a clip to see it big.');
drawnow;
F = readClips(R, TS);
st = struct('R', R, 'F', {F}, 'mode', 'grid', 'k', 1, 't0', tic, 'timer', [], 'G', struct(), ...
    'TS', TS, 'nc', nc, 'nr', nr, 'cellW', cellW, 'cellH', cellH, 'barH', barH, 'W', W, 'H', H);
fig.UserData = st;
back.ButtonPushedFcn = @(~, ~) showGrid(fig);
fig.WindowKeyPressFcn = @(~, e) onKey(fig, e);
fig.CloseRequestFcn = @(~, ~) onClose(fig);
setappdata(fig, 'ax', ax); setappdata(fig, 'lbl', lbl); setappdata(fig, 'note', lblNote); setappdata(fig, 'back', back);
setappdata(fig, 'hint', hint); setappdata(fig, 'opts', opts);
% what a click or key does, for the self-test (T40), which cannot click
setappdata(fig, 'api', struct('showBig', @(k) showBig(fig, k), 'showGrid', @() showGrid(fig), ...
    'pick', @(k, v) pick(fig, k, v), 'key', @(key) onKey(fig, struct('Key', key))));
showGrid(fig);
tm = timer('ExecutionMode', 'fixedRate', 'Period', 0.05, 'BusyMode', 'drop', 'Name', 'FCXD_SVv1 shock review', ...
    'TimerFcn', @(~, ~) onTick(fig));
st = fig.UserData; st.timer = tm; fig.UserData = st;
start(tm);
end

function showGrid(fig)
st = fig.UserData; ax = getappdata(fig, 'ax');
st.mode = 'grid';
cla(ax);
ax.XLim = [0 st.W]; ax.YLim = [0 st.H];
h_ = getappdata(fig, 'back'); h_.Visible = 'off';
h_ = getappdata(fig, 'hint'); h_.Text = ['All clips play at normal speed: 1 s before the shock to 1 s after (red border = shock ' ...
    'on). Click a clip to see it big.'];
M = repmat(uint8(240), st.H, st.W);
img = image('Parent', ax, 'CData', M, 'CDataMapping', 'scaled', 'XData', [0.5 st.W - 0.5], 'YData', [0.5 st.H - 0.5]);
img.ButtonDownFcn = @(~, ~) onGridClick(fig);
G = struct('img', img, 'M', M, 'border', gobjects(1, numel(st.R.shocks)), 'btnA', gobjects(1, numel(st.R.shocks)), ...
    'btnS', gobjects(1, numel(st.R.shocks)), 'txtA', gobjects(1, numel(st.R.shocks)), 'txtS', gobjects(1, numel(st.R.shocks)), ...
    'comp', gobjects(1, numel(st.R.shocks)), 'on', false(1, numel(st.R.shocks)));
G.bar = drawTimeBar(ax, st, 4, st.W - 8);
for k = 1:numel(st.R.shocks)
    [x, y] = tilePos(st, k);
    G.border(k) = rectangle(ax, 'Position', [x - 2, y - 2, st.TS + 4, st.TS + 4], 'EdgeColor', [0.75 0.75 0.75], ...
        'LineWidth', 2, 'HitTest', 'off');
    text(ax, x + 4, y + 10, sprintf('%d', k), 'Color', [1 1 0.6], 'FontWeight', 'bold', 'FontSize', 11, 'HitTest', 'off');
    G.comp(k) = text(ax, x, y + st.TS + 10, '', 'FontSize', 10, 'Color', [0.35 0.35 0.35], 'HitTest', 'off');
    bw = (st.TS - 6) / 2; by = y + st.TS + 18;
    G.btnA(k) = rectangle(ax, 'Position', [x, by, bw, 24], 'Curvature', 0.2, 'LineWidth', 1, ...
        'ButtonDownFcn', @(~, ~) pick(fig, k, 'avoided'));
    G.txtA(k) = text(ax, x + bw / 2, by + 12, 'Avoided', 'HorizontalAlignment', 'center', 'FontSize', 11, 'HitTest', 'off');
    G.btnS(k) = rectangle(ax, 'Position', [x + bw + 6, by, bw, 24], 'Curvature', 0.2, 'LineWidth', 1, ...
        'ButtonDownFcn', @(~, ~) pick(fig, k, 'shocked'));
    G.txtS(k) = text(ax, x + bw + 6 + bw / 2, by + 12, shockWord(st.R), 'HorizontalAlignment', 'center', 'FontSize', 11, ...
        'HitTest', 'off');
end
st.G = G;
fig.UserData = st;
setappdata(fig, 'borderOn', []);   % new borders: the next tick colors them
paintChoices(fig);
end

function showBig(fig, k)
st = fig.UserData; ax = getappdata(fig, 'ax');
st.mode = 'big'; st.k = k;
cla(ax);
S = min(st.W - 20, st.H - 70); S = max(S, 300);
ax.XLim = [0 max(st.W, S + 20)]; ax.YLim = [0 S + 96];   % room for the computer line and the 32-px buttons
x = (diff(ax.XLim) - S) / 2; y = 26;
h_ = getappdata(fig, 'back'); h_.Visible = 'on';
h_ = getappdata(fig, 'hint'); h_.Text = 'A = Avoided, S = Shocked, arrows = next / previous shock, Esc = back to all.';
img = image('Parent', ax, 'CData', st.F{k}(:, :, 1), 'CDataMapping', 'scaled', 'XData', [x + 0.5, x + S - 0.5], ...
    'YData', [y + 0.5, y + S - 0.5]);
G = struct('img', img, 'border', gobjects(1, 1), 'bar', drawTimeBar(ax, st, x, S), 'on', false);
G.border = rectangle(ax, 'Position', [x - 3, y - 3, S + 6, S + 6], 'EdgeColor', [0.75 0.75 0.75], 'LineWidth', 3, 'HitTest', 'off');
text(ax, x + 8, y + 18, sprintf('Shock %d of %d', k, numel(st.R.shocks)), 'Color', [1 1 0.6], 'FontWeight', 'bold', ...
    'FontSize', 13, 'HitTest', 'off');
G.comp = text(ax, x, y + S + 14, '', 'FontSize', 11, 'Color', [0.35 0.35 0.35], 'HitTest', 'off');
bw = (S - 10) / 2; by = y + S + 26;
G.btnA = rectangle(ax, 'Position', [x, by, bw, 32], 'Curvature', 0.2, 'LineWidth', 1, 'ButtonDownFcn', @(~, ~) pick(fig, k, 'avoided'));
G.txtA = text(ax, x + bw / 2, by + 16, 'Avoided (A)', 'HorizontalAlignment', 'center', 'FontSize', 13, 'HitTest', 'off');
G.btnS = rectangle(ax, 'Position', [x + bw + 10, by, bw, 32], 'Curvature', 0.2, 'LineWidth', 1, 'ButtonDownFcn', @(~, ~) pick(fig, k, 'shocked'));
G.txtS = text(ax, x + bw + 10 + bw / 2, by + 16, [shockWord(st.R) ' (S)'], 'HorizontalAlignment', 'center', 'FontSize', 13, 'HitTest', 'off');
st.G = G;
fig.UserData = st;
setappdata(fig, 'borderOn', []);   % new borders: the next tick colors them
paintChoices(fig);
end

function B = drawTimeBar(ax, st, x, w)
% the shared time bar: 1 s before, the shock (red), 1 s after; a line moves along it
d = 2 + st.R.usDur;
y = 6; h = 10;
B.x = x; B.w = w; B.dur = d;
rectangle(ax, 'Position', [x, y, w, h], 'FaceColor', [0.92 0.92 0.92], 'EdgeColor', [0.7 0.7 0.7], 'HitTest', 'off');
rectangle(ax, 'Position', [x + w / d, y, w * st.R.usDur / d, h], 'FaceColor', [0.95 0.55 0.55], 'EdgeColor', 'none', 'HitTest', 'off');
B.cursor = line(ax, [x x], [y - 2, y + h + 2], 'Color', [0.1 0.1 0.1], 'LineWidth', 2, 'HitTest', 'off');
end

function [x, y] = tilePos(st, k)
r = ceil(k / st.nc); c = k - (r - 1) * st.nc;
x = (c - 1) * st.cellW + 7; y = st.barH + (r - 1) * st.cellH + 6;
end

function w = shockWord(R)
if R.pretend, w = 'Not avoided'; else, w = 'Shocked'; end
end

function paintChoices(fig)
% the highlighted button = the final verdict (Sam's, else the computer's); the line above says what the computer said
st = fig.UserData; R = st.R;
C = counts(R);
lbl = getappdata(fig, 'lbl');
lbl.Text = sprintf('%s:  avoided %d/%d  (computer %d/%d)', R.id, C.avoided, C.of, C.computerAvoided, C.computerOf);
h_ = getappdata(fig, 'note'); h_.Text = FCXD_SVv1.ifelse(R.pretend, 'Retrieval: the last 2 s of each tone (no real shocks)', '');
if strcmp(st.mode, 'grid'), ks = 1:numel(R.shocks); else, ks = st.k; end
for i = 1:numel(ks)
    k = ks(i); s = R.shocks(k);
    if strcmp(st.mode, 'grid'), j = k; else, j = 1; end
    cw = s.computer; if strcmp(cw, 'lost'), cw = 'lost = shocked'; elseif strcmp(cw, 'unknown'), cw = '? not tracked'; end
    if R.pretend, cw = strrep(cw, 'shocked', 'not avoided'); end
    tag = '';
    if ~isempty(s.sam) && ~strcmp(s.sam, computerFinal(s.computer)), tag = ['   ' char(9998) ' changed by you']; end
    t = ['computer: ' cw tag];
    st.G.comp(j).String = t;
    st.G.comp(j).Color = FCXD_SVv1.ifelse(contains(t, 'changed'), [0.10 0.35 0.75], [0.35 0.35 0.35]);
    styleBtn(st.G.btnA(j), st.G.txtA(j), strcmp(s.final, 'avoided'), [0.86 0.95 0.80], [0.23 0.43 0.07]);
    styleBtn(st.G.btnS(j), st.G.txtS(j), strcmp(s.final, 'shocked'), [0.99 0.88 0.88], [0.64 0.18 0.18]);
end
end

function styleBtn(r, t, on, fillOn, dark)
if on
    r.FaceColor = fillOn; r.EdgeColor = dark; r.LineWidth = 2; t.Color = dark; t.FontWeight = 'bold';
else
    r.FaceColor = [1 1 1]; r.EdgeColor = [0.70 0.70 0.70]; r.LineWidth = 1; t.Color = [0.30 0.30 0.30]; t.FontWeight = 'normal';
end
end

function pick(fig, k, verdict)
st = fig.UserData; R = st.R;
% picking what the computer said = back to the computer's verdict (nothing of Sam's kept)
if strcmp(verdict, computerFinal(R.shocks(k).computer)), v = ''; else, v = verdict; end
% an unknown one: whatever Sam picks is kept
if strcmp(R.shocks(k).computer, 'unknown'), v = verdict; end
st.R = setVerdict(R, k, v);
fig.UserData = st;
paintChoices(fig);
opts = getappdata(fig, 'opts');
box = ''; if isfield(opts, 'boxDir'), box = opts.boxDir; end
try
    msg = saveReview(st.R, box);
    if isfield(opts, 'onChange'), opts.onChange(counts(st.R), st.R, msg); end
catch e
    h_ = getappdata(fig, 'note'); h_.Text = ['Not saved: ' e.message];
end
end

function onGridClick(fig)
st = fig.UserData; ax = getappdata(fig, 'ax');
p = ax.CurrentPoint(1, 1:2);
for k = 1:numel(st.R.shocks)
    [x, y] = tilePos(st, k);
    if p(1) >= x && p(1) <= x + st.TS && p(2) >= y && p(2) <= y + st.TS
        showBig(fig, k);
        return;
    end
end
end

function onKey(fig, e)
st = fig.UserData;
if ~strcmp(st.mode, 'big')
    return;
end
n = numel(st.R.shocks);
switch lower(e.Key)
    case 'a', pick(fig, st.k, 'avoided');
    case 's', pick(fig, st.k, 'shocked');
    case {'rightarrow', 'downarrow'}, showBig(fig, min(n, st.k + 1));
    case {'leftarrow', 'uparrow'}, showBig(fig, max(1, st.k - 1));
    case 'escape', showGrid(fig);
end
end

function onTick(fig)
% every 50 ms while the window is open: the frame for the time now in each clip (normal speed), the red borders
try
    if ~isvalid(fig), return; end
    st = fig.UserData;
    if ~isfield(st.G, 'img') || ~isvalid(st.G.img), return; end
    d = 2 + st.R.usDur;
    t = mod(toc(st.t0), d);
    on = t >= 1 && t <= 1 + st.R.usDur;
    if strcmp(st.mode, 'grid')
        M = st.G.M;
        for k = 1:numel(st.R.shocks)
            A = st.F{k}; i = min(size(A, 3), 1 + floor(t * 25));
            [x, y] = tilePos(st, k);
            M(y + 1:y + st.TS, x + 1:x + st.TS) = A(:, :, i);
        end
        st.G.img.CData = M;
    else
        A = st.F{st.k}; i = min(size(A, 3), 1 + floor(t * 25));
        st.G.img.CData = A(:, :, i);
    end
    % the borders only when the shock turns on or off; kept in appdata, so this timer never writes the window's state
    % (a click's verdict could otherwise be overwritten)
    if ~isequal(getappdata(fig, 'borderOn'), on)
        set(st.G.border, 'EdgeColor', FCXD_SVv1.ifelse(on, [0.85 0.15 0.15], [0.75 0.75 0.75]));
        setappdata(fig, 'borderOn', on);
    end
    B = st.G.bar; xx = B.x + B.w * t / B.dur;
    B.cursor.XData = [xx xx];
    drawnow limitrate;
catch
end
end

function onClose(fig)
% the timer runs only while the window is open (Sam: nothing keeps checking when nobody uses it)
try
    st = fig.UserData;
    if ~isempty(st.timer) && isvalid(st.timer), stop(st.timer); delete(st.timer); end
catch
end
delete(fig);
end

% ========================================================================= times (copied whole from fcxd_build_encode_job)
function dt = matVecToDt(vec)
%MATVECTODT [Y M D H Min S(fractional)] -> datetime.
vec = double(vec(:))';
dt = datetime(vec(1), vec(2), vec(3), vec(4), vec(5), vec(6));
end

function iv = toIntervals(onArr, offArr)
%TOINTERVALS Pair up on/off timestamp lists into an Nx2 datetime array.
onD  = toTimes(onArr);
offD = toTimes(offArr);
n = min(numel(onD), numel(offD));
if n == 0
    iv = NaT(0, 2);
    return;
end
iv = [onD(1:n), offD(1:n)];
end

function dts = toTimes(arr)
%TOTIMES Normalize a 'ts' field (empty, a single 6-vector, or an Nx6 array)
%   into a column of datetimes.
if isempty(arr)
    dts = NaT(0, 1);
    return;
end
if isvector(arr) && numel(arr) == 6
    arr = reshape(double(arr), 1, 6);
end
n = size(arr, 1);
dts = NaT(n, 1);
for i = 1:n
    dts(i) = matVecToDt(arr(i, :));
end
end

function rel = relIntervals(iv, cameraOn)
if isempty(iv)
    rel = zeros(0, 2);
    return;
end
rel = [seconds(iv(:,1) - cameraOn), seconds(iv(:,2) - cameraOn)];
end

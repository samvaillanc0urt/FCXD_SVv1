% SV, November 26, 2026: I changed
% function C = fcxd_retrack_prep(sessionDir, source)
% to this:  (v1.7.4: o.videoBg, the auto background, see below)
function C = fcxd_retrack_prep(sessionDir, source, o)
%
%FCXD_RETRACK_PREP  Everything a re-track needs from a recorded session, ready to track (v1.7.3).
%   C = fcxd_retrack_prep(sessionDir)            source 'auto' (raw .avi when it is on this PC, else the .mp4)
%   C = fcxd_retrack_prep(sessionDir, source)    'auto' | 'raw' | 'mp4'
%   C = fcxd_retrack_prep(sessionDir, source, o) o.videoBg (default true): a session without its own empty-box frames
%                                                is checked against the Day's photo (v1.7.4, C.videoBg says what was done)
%
%   Used by the background re-track (fcxd_retrack_session) and by Re-track Watch (FcxdWatch), so both track a
%   session the same way. Moved out of fcxd_retrack_session (v1.7.1) unchanged; what is new is C.read, which reads
%   any frames (Watch goes back and forth), and C.tracker, which makes a tracker set up with given settings.
%
%   C fields:
%     Rf          FCXD_SVv1.sessionFiles(sessionDir) (id, matPath, aviPath, ...)
%     S, si       the rig .mat and its session_info
%     rois        the session's ROIs (rois.names, rois.camera)
%     T, setFrom  the tracker settings the live session used (else the app's defaults) and where they came from
%     source, video, useRaw, mp4, an    which video is read ('raw' / 'mp4'), its path, the video's base name
%     camWH, barH, nAll                 camera frame size, the .mp4's top bar height, frames in the video
%     ft          frame times, s after ts.camera_on (one per frame, nAll)
%     bg, background, ph                the tracker's background, where it came from, the photo for the map
%     exclude     the session's exclusion mask (H x W logical, true = left out) or []
%     tones, shocks, pretend            CS and shock windows (s, same clock), Retrieval's pretend shocks
%     read        @(k, m) frames k .. k+m-1, camera size, H x W x 1 x m uint8 (fewer at the end)
%     tracker     @(T) a new FcxdLiveTracker with settings T, this session's background, mask and ROIs
%     close       @() closes the video
%
% SV, November 21, 2026: I added this file (the first part of fcxd_retrack_session, v1.7.1, moved here).
if nargin < 2 || isempty(source), source = 'auto'; end
if nargin < 3 || ~isstruct(o), o = struct(); end   % SV, November 26, 2026: I added (v1.7.4 options)
LIVE_FPS = 49.972;                                  % the camera's real rate (fcxd-camera-frame-rate)
if exist('FcxdLiveTracker', 'file') ~= 2, addpath(fileparts(mfilename('fullpath'))); end
C = struct();
% ---------------------------------------------------------------- the session's own files
[Rf, ~, why] = FCXD_SVv1.sessionFiles(sessionDir);
if ~isempty(why), error('fcxd:retrack', '%s', why); end
C.Rf = Rf;
S = load(Rf.matPath);
si = struct(); if isfield(S, 'session_info'), si = S.session_info; end
if ~isfield(S, 'rois') || ~isfield(S.rois, 'camera') || isempty(S.rois.names)
    error('fcxd:retrack', '%s has no ROIs saved, so there is nothing to score. Draw and confirm ROIs in the Run tab next time.', Rf.id);
end
C.S = S; C.si = si; C.rois = S.rois;
T = FCXD_SVv1.trkDefaults(); setFrom = 'the app''s defaults (this session was not tracked live)';
if isfield(si, 'live_tracking') && isfield(si.live_tracking, 'settings') && isstruct(si.live_tracking.settings)
    st = si.live_tracking.settings;
    for fs = fieldnames(st)', T.(fs{1}) = st.(fs{1}); end
    setFrom = 'as the live session used them';
end
C.T = T; C.setFrom = setFrom;
% ---------------------------------------------------------------- the video
[~, an] = fileparts(Rf.aviPath);
mp4 = fullfile(sessionDir, [an '_preprocessed.mp4']);
hasRaw = isfile(Rf.aviPath) && ~startsWith(Rf.aviPath, '\\'); hasMp4 = isfile(mp4);
switch lower(source)
    case 'raw', useRaw = hasRaw;
    case 'mp4', useRaw = false;
    otherwise,  useRaw = hasRaw;
end
if useRaw
    C.source = 'raw'; C.video = Rf.aviPath;
elseif hasMp4
    C.source = 'mp4'; C.video = mp4;
else
    error('fcxd:retrack', '%s: neither the raw .avi nor the .mp4 is on this PC (looked in the folder, og_large_vids, og_raw_vids and the day''s og_large_vids).', Rf.id);
end
C.useRaw = useRaw; C.mp4 = mp4; C.an = an;
vr = VideoReader(C.video);
% the raw .avi straight from the file (fcxd_avi_reader, ~4x faster than VideoReader), if its first frame is
% exactly VideoReader's; otherwise VideoReader
A = [];
if useRaw
    try
        A = fcxd_avi_reader(C.video); f1 = A.read(1); A.close();
        v1 = read(vr, 1);
        if isequal(f1(:, :, 1, 1), v1(:, :, 1)), A = fcxd_avi_reader(C.video); else, A = []; end
    catch
        A = [];
    end
end
camWH = [1024 768];
if isfield(C.rois, 'cameraFrameSize') && numel(C.rois.cameraFrameSize) == 2, camWH = double(C.rois.cameraFrameSize(:)'); end
if useRaw, camWH = [vr.Width vr.Height]; end
barH = 88; if isfield(C.rois, 'barH') && ~isempty(C.rois.barH), barH = double(C.rois.barH); end
nAll = vr.NumFrames;
C.camWH = camWH; C.barH = barH; C.nAll = nAll;
% ---------------------------------------------------------------- times, background, mask, windows
ft = [];
if isfield(si, 'frame_times'), ft = double(si.frame_times(:)); end
if numel(ft) < nAll                              % no times (or too few): the camera's rate after the last one
    last = -1 / LIVE_FPS; if ~isempty(ft), last = ft(end); end
    ft = [ft; last + (1:nAll - numel(ft))' / LIVE_FPS];
end
% SV, November 25, 2026: I added
% (v1.7.4. Fib.PMA_06 TrainD1's saved frame_times start at 1277.2 s, the session's own length, instead of ~0.05 s,
% and jump back 185 frames before the end. The map then coloured every point "end", and the tone and shock windows
% missed the track. Times that don't start near 0, go backwards, or don't span the frames at the camera's rate are
% rebuilt from the frame number)
C.ftNote = '';
if nAll > 1
    dft = diff(ft(1:nAll)); want = (nAll - 1) / LIVE_FPS; span = ft(nAll) - ft(1);
    if ft(1) < -1 || ft(1) > 5 || any(dft <= 0) || abs(span - want) > 0.02 * want + 2
        C.ftNote = sprintf(['the saved frame times were rebuilt from the frame number at %.3f frames/s (they ' ...
            'started at %.2f s, spanned %.1f s for %.1f s of frames, %d steps went backwards)'], LIVE_FPS, ft(1), ...
            span, want, nnz(dft <= 0));
        ft = (0:numel(ft) - 1)' / LIVE_FPS + 0.06;
    end
end
%
C.ft = ft;
ex = [];
exName = '';
if isfield(si, 'live_tracking') && isfield(si.live_tracking, 'exclude_mask'), exName = si.live_tracking.exclude_mask; end
if ~isempty(exName)
    exP = fullfile(sessionDir, exName); if ~isfile(exP), exP = fullfile(sessionDir, FCXD_SVv1.QtDir, exName); end
    if isfile(exP)
        m = imread(exP); m = m(:, :, 1);
        if isequal(size(m), [camWH(2) camWH(1)]), ex = m < 128; end   % white = tracked
    end
end
C.exclude = ex;
[C.bg, C.background, C.ph] = background(sessionDir, Rf.id, camWH);
[C.tones, C.shocks, C.pretend] = windows(S);
C.LIVE_FPS = LIVE_FPS;
C.read = @readFrames;
C.tracker = @makeTracker;
C.close = @closeIt;
% SV, November 26, 2026: I added
% (v1.7.4, Sam picked "Auto background in Re-track". Fib.PMA, QuickTrack guide card A: the Day's empty-box photo did not
% match the recordings (TrainD1 43% of the box apart), and Re-track locked onto the platform. A session without its own
% empty-box frames (recorded before v1.7.1) is checked against the photo; when they differ in 5% or more of the tracking
% area, a background made from the video is used (fcxd_video_background) and saved as QuickTrack\<ID>_empty_box_frames.mat,
% so the next re-track finds it at once. A mouse that sat still (found in under 3 of 4 frames) is in its own video's
% background (card F), so then the closest session of the same Day that has a saved background lends its own.)
C.videoBg = struct('checked', false, 'used', '');
if (~isfield(o, 'videoBg') || o.videoBg) && isempty(regexp(C.background, '_empty_box_frames\.mat$', 'once'))
    tArea = []; if isfield(T, 'area'), tArea = T.area; end
    [Bv, Rv] = fcxd_video_background(C.read, C.nAll, camWH, tArea, C.exclude, C.ph);
    Rv.checked = true; Rv.used = 'photo'; Rv.file = '';
    if isnan(Rv.pctMismatch) || Rv.pctMismatch >= 5
        Rv.used = 'video';
        % a mouse that sat still stays in its own video's background (TrainD2 PMA_02: found in 400 of 400 frames, yet
        % its spot was never seen empty). The test: a mouse-sized patch more than 25 grey levels darker than the
        % background of the same Day's closest session (same box and lights), then that one is used
        [Bb, fromB] = borrowedBackground(sessionDir, camWH);
        Rv.mouseInBackgroundPx = NaN;
        if ~isempty(Bb)
            vmask = true(camWH(2), camWH(1));
            if ~isempty(tArea) && size(tArea, 1) >= 3, vmask = poly2mask(double(tArea(:, 1)), double(tArea(:, 2)), camWH(2), camWH(1)); end
            if ~isempty(C.exclude), vmask = vmask & ~C.exclude; end
            dk = imopen((double(Bb) - double(Bv)) > 25 & vmask, strel('disk', 5));
            cc = bwconncomp(dk); big = 0; if cc.NumObjects, big = max(cellfun(@numel, cc.PixelIdxList)); end
            Rv.mouseInBackgroundPx = big;
            if big >= 500 * (camWH(1) / 640) * (camWH(2) / 480)          % 500 mp4 px^2, as the mouse in fcxd_video_background
                Bv = Bb; Rv.used = ['borrowed from ' fromB]; Rv.stillMouse = true;
            end
        end
        C.bg = Bv;
        C.background = sprintf('%s (the photo was %.0f%% of the box apart; %d frames, mouse found in %d)', ...
            Rv.used, Rv.pctMismatch, Rv.frames, Rv.mouseFound);
        try
            B = Bv;
            note = sprintf(['Made by FCXD_SVv1 %s Re-track (fcxd_video_background), %s: %s. Not the live tracker''s own ' ...
                'burst: this session has none, and the Day''s photo did not match its video.'], FCXD_SVv1.VERSION, ...
                datestr(now, 'yyyy-mm-dd HH:MM'), C.background);
            madeFrom = struct('video', C.video, 'pctMismatch', Rv.pctMismatch, 'frames', Rv.frames, ...
                'mouseFound', Rv.mouseFound, 'used', Rv.used);
            qd = fullfile(sessionDir, FCXD_SVv1.QtDir); if ~isfolder(qd), mkdir(qd); end
            Rv.file = fullfile(qd, [Rf.id '_empty_box_frames.mat']);
            if ~isfile(Rv.file), save(Rv.file, 'B', 'note', 'madeFrom'); end
        catch
            Rv.file = '';
        end
    end
    C.videoBg = Rv;
end
%

    function fr = readFrames(k, m)
        % frames k .. k+m-1 at camera size (the .mp4's picture under its top bar, scaled back)
        m = max(0, min(m, nAll - k + 1));
        if m == 0, fr = zeros(camWH(2), camWH(1), 1, 0, 'uint8'); return; end
        if ~isempty(A)
            if A.pos() ~= k, A.seek(k); end
            fr = A.read(m);
        else
            fr = read(vr, [k, k + m - 1]);
            fr = fr(:, :, 1, :);
            if ~useRaw
                fr = fr(barH + 1:barH + 480, :, 1, :);
                fr = reshape(imresize(squeeze(fr), [camWH(2) camWH(1)]), camWH(2), camWH(1), 1, size(fr, 4));
            end
        end
    end

    function L = makeTracker(T)
        % the live tracker, as the live session had it (or with T's settings)
        L = FcxdLiveTracker(camWH);
        for fo = {'K', 'MinContrast', 'RelContrast', 'MinArea', 'MaxJump', 'SmoothWin', 'Mode'}
            if isfield(T, fo{1}), L.O.(fo{1}) = T.(fo{1}); end
        end
        L.rebuild();
        if ~FCXD_SVv1.PortNumbers, L.ZoneOff = {'port'}; end
        if isfield(T, 'pxPerCmCam'), L.PxPerCm = T.pxPerCmCam; end
        if isfield(T, 'calibrated'), L.Calibrated = logical(T.calibrated); end
        if isfield(T, 'entryMinSec'), L.EntryMinSec = T.entryMinSec; end
        if isfield(T, 'area') && size(T.area, 1) >= 3, L.setArea(T.area); end
        if ~isempty(ex), L.setExclude(ex); end
        L.setBackground(C.bg);
        L.setRois(C.rois.names, C.rois.camera);
        L.Fps = LIVE_FPS;
        L.PlannedSec = max(60, nAll / LIVE_FPS);
    end

    function closeIt()
        if ~isempty(A), try A.close(); catch, end, end
    end
end

% ---------------------------------------------------------------------------------------------------------------
function [bg, from, ph] = background(sessionDir, id, camWH)
% the live tracker's background: its own burst (v1.7.1+), else the Day's empty box photo (Sam: "you can reuse the
% empty cage picture for that day"); ph = the photo for the map
qd = fullfile(sessionDir, FCXD_SVv1.QtDir);
bg = []; from = ''; ph = [];
fb = dir(fullfile(qd, '*_empty_box_frames.mat'));
if ~isempty(fb)
    B = load(fullfile(fb(1).folder, fb(1).name));
    if isfield(B, 'B'), bg = B.B; from = [FCXD_SVv1.QtDir '\' fb(1).name]; end
    if isfield(B, 'img'), ph = B.img; end
end
pp = [dir(fullfile(qd, '*_empty_box.png')); dir(fullfile(sessionDir, '*_empty_box.png'))];
if isempty(pp)
    % another session of the same Day in this experiment (<experiment>\<group>_<Day>\<session>\)
    dayDir = fileparts(sessionDir); expDir = fileparts(dayDir);
    I = fcxd_parse_id(id);
    cand = [dir(fullfile(dayDir, '*', FCXD_SVv1.QtDir, '*_empty_box.png')); dir(fullfile(dayDir, '*', '*_empty_box.png'))];
    if I.ok
        cand = [cand; dir(fullfile(expDir, ['*_' I.day], '*', FCXD_SVv1.QtDir, '*_empty_box.png'))];
    end
    pp = cand;
end
if isempty(ph) && ~isempty(pp)
    ph = imread(fullfile(pp(1).folder, pp(1).name));
    if isempty(bg), from = pp(1).name; end
end
if isempty(bg)
    if isempty(ph), error('fcxd:retrack', '%s: no empty box photo for this Day (not in this session, nor in another session of the same Day).', id); end
    g = ph(:, :, 1);
    if ~isequal(size(g), [camWH(2) camWH(1)]), g = imresize(g, [camWH(2) camWH(1)]); end
    bg = g;
end
if ~isempty(ph), ph = ph(:, :, 1); end
end

% SV, November 26, 2026: I added
function [B, from] = borrowedBackground(sessionDir, camWH)
% (v1.7.4) the saved background (QuickTrack\*_empty_box_frames.mat) of the session of the same Day recorded closest in
% time, for a mouse that sat still in its own video (Fib.PMA TrainD2 PMA_02 borrowed PMA_01's, QuickTrack guide card F)
B = []; from = '';
dayDir = fileparts(sessionDir);
t0 = recTime(sessionDir); if isnan(t0), return; end
cand = dir(fullfile(dayDir, '*', FCXD_SVv1.QtDir, '*_empty_box_frames.mat'));
best = Inf;
for k = 1:numel(cand)
    sd = fileparts(cand(k).folder);
    if strcmpi(sd, sessionDir), continue; end
    d = abs(recTime(sd) - t0); if isnan(d), continue; end
    if d < best
        try
            L = load(fullfile(cand(k).folder, cand(k).name), 'B');
            if isfield(L, 'B') && isequal(size(L.B, 1), camWH(2)) && isequal(size(L.B, 2), camWH(1))
                best = d; B = L.B; [~, nm, ext] = fileparts(sd); from = [nm ext];   % "Fib.PMA_..." has a dot
                if size(B, 3) > 1, B = uint8(median(double(B), 3)); end   % a live burst: its median frame
            end
        catch
        end
    end
end
end

function t = recTime(sd)
% when a session was recorded: the time in its video's name (<id>_camera_yyyy-mm-dd_HH-MM-SS...), not a file date
% (a re-track rewrites the session .mat)
t = NaN;
v = dir(fullfile(sd, '*_camera_*'));
for k = 1:numel(v)
    tk = regexp(v(k).name, '_camera_(\d{4}-\d\d-\d\d_\d\d-\d\d-\d\d)', 'tokens', 'once');
    if ~isempty(tk), t = datenum(tk{1}, 'yyyy-mm-dd_HH-MM-SS'); return; end
end
end
%

function [tones, shocks, pretend] = windows(S)
% every CS window (CS+ and CS-) and the shock windows, s after ts.camera_on (the frames' clock); Retrieval with no
% real shocks: the last us_dur s of each CS+ tone (FcxdLiveTracker.pretendWindows), as live
tones = zeros(0, 2); shocks = zeros(0, 2); pretend = false;
if ~isfield(S, 'ts') || ~isfield(S.ts, 'camera_on') || isempty(S.ts.camera_on), return; end
c0 = datenum(double(S.ts.camera_on(1, :)));
tw = [FCXD_SVv1.windowsSec(S.ts, 'csp_on', 'csp_off', c0); FCXD_SVv1.windowsSec(S.ts, 'csm_on', 'csm_off', c0)];
tones = sortrows(tw, 1);
xd = []; if isfield(S, 'xd'), xd = S.xd; end
try pretend = FcxdLiveTracker.pretendShocks(S.exp_ID, xd); catch, end
if pretend
    us = 2; if isfield(S, 'us_dur'), us = S.us_dur; end
    % SV, November 26, 2026: I changed
    % shocks = FcxdLiveTracker.pretendWindows(FCXD_SVv1.windowsSec(S.ts, 'csp_on', 'csp_off', c0), us);
    % to this:  (v1.7.4: counted from the tone's start, as the shock is in training; ts.csp_off is logged late)
    cs = []; if isfield(S, 'cs_dur'), cs = double(S.cs_dur); end
    shocks = FcxdLiveTracker.pretendWindows(FCXD_SVv1.windowsSec(S.ts, 'csp_on', 'csp_off', c0), us, cs);
    %
else
    shocks = FCXD_SVv1.windowsSec(S.ts, 'us_on', 'us_off', c0);
end
end

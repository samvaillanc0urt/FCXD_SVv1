function R = fcxd_retrack_session(sessionDir, job)
%FCXD_RETRACK_SESSION  Track a recorded session again with the live tracker, faster than live (v1.7.1).
%   R = fcxd_retrack_session(sessionDir)
%   R = fcxd_retrack_session(sessionDir, job)     job = struct or the path of a .json with these fields (all optional):
%     progress    file the progress goes to (json: state, frame, nFrames, fps, speedX, secLeft, message)
%     holdFlag    while this file exists the worker waits (the app sets it while a session records)
%     cancelFlag  when this file exists the worker stops, nothing written
%     ctlDir      the app's control folder: the map without its pill goes to <ctlDir>\work\maps (the video job adds
%                 the video's bars to it, as after a live session)
%     source      'auto' (raw .avi when it is on this PC, else the .mp4) | 'raw' | 'mp4'
%     maxFrames   track only this many frames (the speed test); Inf = all
%     write       false = track only, write nothing (the speed test)
%     chunk       frames read at a time (100)
%
%   Sam (2026-11-20): "another window that re-runs videos through quicktrack and the ROIs that have already been
%   recorded, but the quicktracking messed up"; "run videos (at a quicker speed than live) as many at a time that the
%   computer can reliably track"; tracker: "live tracker. and you can reuse the empty cage picture for that day".
%
%   What it uses, all from the session (nothing from the app's current settings):
%     tracker settings  session_info.live_tracking.settings (the sliders, px/cm, tracking area) as the live session
%                       used them; the exclusion mask <exclude_mask>.png; the ROIs (rois.camera)
%     background        QuickTrack\<ID>_empty_box_frames.mat (the live tracker's own background burst, v1.7.1+), else
%                       the Day's empty box photo (this session's QuickTrack\ or folder, else another session of the
%                       same Day in this experiment)
%     frames            the raw .avi (exactly what the camera gave the live tracker), else the _preprocessed.mp4's
%                       picture scaled back to camera size; every frame is tracked (live thins frames when behind)
%     times             session_info.frame_times (s after ts.camera_on); tone / shock windows from ts, same clock
%   Writes (like a live session, FCXD_SVv1.finishLiveSession): QuickTrack\<video>_live_quicktrack.mat (QT, plus
%   QT.retrack), _live_QuickTrack.csv, _track_freezing_map.png; the old ones first move to
%   QuickTrack\outdated\before re-track <date>\. session_info.live_tracking in the rig .mat is updated (retracked).
%
% SV, November 20, 2026: I added this file.
R = struct('ok', false, 'message', '', 'id', '', 'source', '', 'video', '', 'nFrames', 0, 'framesTracked', 0, ...
    'fps', NaN, 'speedX', NaN, 'outDir', '', 'background', '', 'pctFound', NaN);
J = struct('progress', '', 'holdFlag', '', 'cancelFlag', '', 'ctlDir', '', 'source', 'auto', 'maxFrames', Inf, ...
    'write', true, 'chunk', 100);
if nargin >= 2 && ~isempty(job)
    if ~isstruct(job), job = jsondecode(fileread(job)); end
    for f = fieldnames(job)', J.(f{1}) = job.(f{1}); end
end
if isempty(J.maxFrames), J.maxFrames = Inf; end
J.write = logical(J.write);
LIVE_FPS = 49.972;                                  % the camera's real rate (fcxd-camera-frame-rate)
t0 = tic; lastProg = -Inf;
progress('starting', 0, 0, NaN, 'Reading the session');
try
    % SV, November 21, 2026: I changed
    % if exist('FcxdLiveTracker', 'file') ~= 2, addpath(fileparts(mfilename('fullpath'))); end
    % % ---------------------------------------------------------------- the session's own files
    % [Rf, ~, why] = FCXD_SVv1.sessionFiles(sessionDir);
    % if ~isempty(why), error('fcxd:retrack', '%s', why); end
    % R.id = Rf.id;
    % S = load(Rf.matPath);
    % si = struct(); if isfield(S, 'session_info'), si = S.session_info; end
    % if ~isfield(S, 'rois') || ~isfield(S.rois, 'camera') || isempty(S.rois.names)
    %     error('fcxd:retrack', '%s has no ROIs saved, so there is nothing to score. Draw and confirm ROIs in the Run tab next time.', Rf.id);
    % end
    % rois = S.rois;
    % T = FCXD_SVv1.trkDefaults(); setFrom = 'the app''s defaults (this session was not tracked live)';
    % if isfield(si, 'live_tracking') && isfield(si.live_tracking, 'settings') && isstruct(si.live_tracking.settings)
    %     st = si.live_tracking.settings;
    %     for f = fieldnames(st)', T.(f{1}) = st.(f{1}); end
    %     setFrom = 'as the live session used them';
    % end
    % % ---------------------------------------------------------------- the video
    % [~, an] = fileparts(Rf.aviPath);
    % mp4 = fullfile(sessionDir, [an '_preprocessed.mp4']);
    % hasRaw = isfile(Rf.aviPath) && ~startsWith(Rf.aviPath, '\\'); hasMp4 = isfile(mp4);
    % switch lower(J.source)
    %     case 'raw', useRaw = hasRaw;
    %     case 'mp4', useRaw = false;
    %     otherwise,  useRaw = hasRaw;
    % end
    % if useRaw
    %     R.source = 'raw'; R.video = Rf.aviPath;
    % elseif hasMp4
    %     R.source = 'mp4'; R.video = mp4;
    % else
    %     error('fcxd:retrack', '%s: neither the raw .avi nor the .mp4 is on this PC (looked in the folder, og_raw_vids and og_large_vids).', Rf.id);
    % end
    % vr = VideoReader(R.video);
    % % the raw .avi straight from the file (fcxd_avi_reader, ~4x faster than VideoReader), if its first frame is
    % % exactly VideoReader's; otherwise VideoReader
    % A = [];
    % if useRaw
    %     try
    %         A = fcxd_avi_reader(R.video); f1 = A.read(1); A.close();
    %         v1 = read(vr, 1);
    %         if isequal(f1(:, :, 1, 1), v1(:, :, 1)), A = fcxd_avi_reader(R.video); else, A = []; end
    %     catch
    %         A = [];
    %     end
    % end
    % camWH = [1024 768];
    % if isfield(rois, 'cameraFrameSize') && numel(rois.cameraFrameSize) == 2, camWH = double(rois.cameraFrameSize(:)'); end
    % if useRaw, camWH = [vr.Width vr.Height]; end
    % barH = 88; if isfield(rois, 'barH') && ~isempty(rois.barH), barH = double(rois.barH); end
    % nAll = vr.NumFrames;
    % n = min(nAll, J.maxFrames);
    % R.nFrames = n;
    % % ---------------------------------------------------------------- the tracker, as the live session had it
    % L = FcxdLiveTracker(camWH);
    % for f = {'K', 'MinContrast', 'RelContrast', 'MinArea', 'MaxJump', 'SmoothWin', 'Mode'}
    %     if isfield(T, f{1}), L.O.(f{1}) = T.(f{1}); end
    % end
    % L.rebuild();
    % if ~FCXD_SVv1.PortNumbers, L.ZoneOff = {'port'}; end
    % if isfield(T, 'pxPerCmCam'), L.PxPerCm = T.pxPerCmCam; end
    % if isfield(T, 'calibrated'), L.Calibrated = logical(T.calibrated); end
    % if isfield(T, 'entryMinSec'), L.EntryMinSec = T.entryMinSec; end
    % if isfield(T, 'area') && size(T.area, 1) >= 3, L.setArea(T.area); end
    % ex = '';
    % if isfield(si, 'live_tracking') && isfield(si.live_tracking, 'exclude_mask'), ex = si.live_tracking.exclude_mask; end
    % if ~isempty(ex)
    %     exP = fullfile(sessionDir, ex); if ~isfile(exP), exP = fullfile(sessionDir, FCXD_SVv1.QtDir, ex); end
    %     if isfile(exP)
    %         m = imread(exP); m = m(:, :, 1);
    %         if isequal(size(m), [camWH(2) camWH(1)]), L.setExclude(m < 128); end   % white = tracked
    %     end
    % end
    % [bg, R.background, ph] = background(sessionDir, Rf.id, camWH);
    % L.setBackground(bg);
    % L.setRois(rois.names, rois.camera);
    % % times on the session's clock (s after ts.camera_on), as finishLiveSession's tone windows
    % ft = [];
    % if isfield(si, 'frame_times'), ft = double(si.frame_times(:)); end
    % if numel(ft) < n                                 % no times (or too few): the camera's rate after the last one
    %     last = -1 / LIVE_FPS; if ~isempty(ft), last = ft(end); end
    %     ft = [ft; last + (1:n - numel(ft))' / LIVE_FPS];
    % end
    % L.Fps = LIVE_FPS;
    % L.PlannedSec = max(60, nAll / LIVE_FPS);
    % [tones, shocks, pretend] = windows(S);
    % % ---------------------------------------------------------------- every frame, faster than live
    % progress('tracking', 0, n, NaN, sprintf('%s, %s', R.source, setFrom));
    % tTrack = tic; heldSec = 0; k = 0; ch = max(1, round(J.chunk));
    % while k < n
    %     waitIfHeld(k, n);
    %     if ~isempty(J.cancelFlag) && isfile(J.cancelFlag), error('fcxd:retrack:cancelled', 'Cancelled.'); end
    %     m = min(ch, n - k);
    %     if ~isempty(A)
    %         fr = A.read(m);
    %         if size(fr, 4) < m, error('fcxd:retrack', 'The raw .avi ended at frame %d of %d.', k + size(fr, 4), n); end
    %     else
    %         fr = read(vr, [k + 1, k + m]);
    %         fr = fr(:, :, 1, :);
    %     end
    %     if ~useRaw
    %         % the .mp4's picture (under barH rows of info bar, 480 rows) back to camera size
    %         fr = fr(barH + 1:barH + 480, :, 1, :);
    %         fr = reshape(imresize(squeeze(fr), [camWH(2) camWH(1)]), camWH(2), camWH(1), 1, m);
    %     end
    %     L.step(fr, ft(k + 1:k + m), (k + 1:k + m)');
    %     k = k + m;
    %     if toc(t0) - lastProg >= 1
    %         fps = k / max(toc(tTrack) - heldSec, eps);
    %         progress('tracking', k, n, fps, '');
    %     end
    % end
    % if ~isempty(A), A.close(); end
    % R.framesTracked = L.N;
    % secT = max(toc(tTrack) - heldSec, eps);           % tracking time, holds left out
    % R.fps = n / secT; R.speedX = R.fps / LIVE_FPS;
    % if ~J.write
    %     R.ok = true; R.message = sprintf('%d frames in %.1f s (%.0f frames/s, %.1fx live)', n, secT, R.fps, R.speedX);
    %     progress('done', n, n, R.fps, R.message);
    %     return;
    % end
    % % ---------------------------------------------------------------- the outputs, like a live session's
    % progress('saving', n, n, R.fps, 'Saving the track, the map and the session file');
    % qd = fullfile(sessionDir, FCXD_SVv1.QtDir); if ~isfolder(qd), mkdir(qd); end
    % % its own folder every time (two re-tracks in one minute must never move files over each other: nothing is lost)
    % stamp = datestr(now, 'yyyy-mm-dd HH-MM-SS');
    % od = fullfile(qd, 'outdated', ['before re-track ' stamp]);
    % q = 1;
    % while isfolder(od), q = q + 1; od = fullfile(qd, 'outdated', sprintf('before re-track %s (%d)', stamp, q)); end
    % old = {[an '_live_quicktrack.mat'], [an '_live_QuickTrack.csv'], [an '_track_freezing_map.png']};
    % for q = 1:numel(old)
    %     if isfile(fullfile(qd, old{q}))
    %         if ~isfolder(od), mkdir(od); end
    %         if isfile(fullfile(od, old{q})), error('fcxd:retrack', '%s is already in %s; nothing moved.', old{q}, od); end
    %         [okm, mm] = movefile(fullfile(qd, old{q}), od);
    %         if ~okm, error('fcxd:retrack', 'The old %s could not be moved to %s: %s', old{q}, od, mm); end
    %     end
    % end
    % if isfolder(od), R.outDir = od; end
    % Q = L.trackTable(barH, [640 480]);
    % Q.readouts = L.readouts(tones, shocks);
    % Q.videoFile = Rf.aviPath; Q.framesRecorded = nAll;
    % Q.retrack = struct('date', datestr(now, 'yyyy-mm-dd HH:MM:SS'), 'source', R.source, 'video', R.video, ...
    %     'tracker', 'live tracker (FcxdLiveTracker), every frame', 'settings', setFrom, 'background', R.background, ...
    %     'fps', R.fps, 'app', FCXD_SVv1.VERSION, 'oldFiles', R.outDir);
    % QT = Q;
    % matName = [an '_live_quicktrack.mat'];
    % save(fullfile(qd, matName), 'QT');
    % XY = NaN(2, nAll); OK = false(1, nAll);
    % okf = Q.frame >= 1 & Q.frame <= nAll;
    % XY(:, Q.frame(okf)) = Q.MidBack(:, okf); OK(Q.frame(okf)) = Q.ok(okf);
    % F = fcxd_quick_track('', 'Stage', 'functions');
    % csvName = [an '_live_QuickTrack.csv'];
    % F.writeDlcCsv(fullfile(qd, csvName), [1 nAll], {'Mid_Back'}, {XY}, {OK});
    % mapName = [an '_track_freezing_map.png'];
    % rm = struct('name', {}, 'v', {}, 'col', {});
    % for q = 1:numel(rois.names)
    %     rm(end + 1) = struct('name', rois.names{q}, 'v', rois.camera{q}, 'col', round(255 * roiCol(rois.names{q}, q))); %#ok<AGROW>
    % end
    % clean = '';
    % if ~isempty(J.ctlDir), clean = fullfile(J.ctlDir, 'work', 'maps', [an '_map_clean.png']); end
    % try
    %     fcxd_track_map(fullfile(qd, mapName), L, ph, rm, Q.readouts, Rf.id, pretend, clean);
    % catch e2
    %     mapName = ''; R.message = ['map not made: ' e2.message];
    % end
    % % session_info.live_tracking: the new numbers, the old ones kept under .retracked.before
    % lt = struct();
    % if isfield(si, 'live_tracking'), lt = si.live_tracking; end
    % before = struct();
    % for f = {'pctFound', 'framesTracked', 'trackCm', 'shocksAvoided'}
    %     if isfield(lt, f{1}), before.(f{1}) = lt.(f{1}); end
    % end
    % lt.mat = [FCXD_SVv1.QtDir '\' matName]; lt.csv = [FCXD_SVv1.QtDir '\' csvName];
    % lt.pctFound = Q.readouts.pctFound; lt.framesTracked = L.N; lt.framesRecorded = nAll;
    % lt.trackCm = Q.readouts.trackCm; lt.shocksAvoided = Q.readouts.shock;
    % if ~isempty(mapName), lt.trackMap = [FCXD_SVv1.QtDir '\' mapName]; end
    % if ~isfield(lt, 'settings'), lt.settings = T; end
    % rt = Q.retrack; rt.before = before;
    % lt.retracked = rt;
    % si.live_tracking = lt;
    % S2 = struct('session_info', si);
    % save(Rf.matPath, '-struct', 'S2', '-append');
    % R.pctFound = Q.readouts.pctFound;
    % R.ok = true;
    % R.message = strtrim(sprintf('%s: %d frames, mouse tracked %.0f%%, track %.0f cm, %.1fx live. %s', Rf.id, n, ...
    %     Q.readouts.pctFound, Q.readouts.trackCm, R.speedX, R.message));
    % progress('done', n, n, R.fps, R.message);
    % to this:
    % (v1.7.3: the same steps, the session part in fcxd_retrack_prep and the saving in fcxd_retrack_save, so Re-track
    % Watch (FcxdWatch) tracks and saves a session exactly as this background re-track does)
    C = fcxd_retrack_prep(sessionDir, J.source);
    R.id = C.Rf.id; R.source = C.source; R.video = C.video; R.background = C.background;
    nAll = C.nAll; n = min(nAll, J.maxFrames);
    R.nFrames = n;
    % SV, November 26, 2026: I changed
    % L = C.tracker(C.T);
    % to this:  (v1.7.4: job.settings = tracker settings for this re-track only, e.g. a tracking area that ends at the
    % floor's edge (Fib.PMA: the lit wall right of the reward port looked like a mouse whenever the mouse blocked the
    % light). The live session's own settings stay in session_info.live_tracking.settings; the changed ones are kept in
    % QT.retrack.settingsOverride)
    T2 = C.T;
    if isfield(J, 'settings') && isstruct(J.settings)
        for f = fieldnames(J.settings)', T2.(f{1}) = J.settings.(f{1}); end
    end
    L = C.tracker(T2);
    %
    % SV, November 25, 2026: I added  (v1.7.4: job.blank = [first last; ...] frames with no position, FcxdLiveTracker.BlankFrames)
    if isfield(J, 'blank') && ~isempty(J.blank), L.BlankFrames = reshape(double(J.blank), [], 2); end
    %
    progress('tracking', 0, n, NaN, sprintf('%s, %s', R.source, C.setFrom));
    tTrack = tic; heldSec = 0; k = 0; ch = max(1, round(J.chunk));
    while k < n
        waitIfHeld(k, n);
        if ~isempty(J.cancelFlag) && isfile(J.cancelFlag), error('fcxd:retrack:cancelled', 'Cancelled.'); end
        m = min(ch, n - k);
        fr = C.read(k + 1, m);
        if size(fr, 4) < m, error('fcxd:retrack', 'The video ended at frame %d of %d.', k + size(fr, 4), n); end
        L.step(fr, C.ft(k + 1:k + m), (k + 1:k + m)');
        k = k + m;
        if toc(t0) - lastProg >= 1
            fps = k / max(toc(tTrack) - heldSec, eps);
            progress('tracking', k, n, fps, '');
        end
    end
    C.close();
    R.framesTracked = L.N;
    secT = max(toc(tTrack) - heldSec, eps);           % tracking time, holds left out
    R.fps = n / secT; R.speedX = R.fps / LIVE_FPS;
    if ~J.write
        R.ok = true; R.message = sprintf('%d frames in %.1f s (%.0f frames/s, %.1fx live)', n, secT, R.fps, R.speedX);
        progress('done', n, n, R.fps, R.message);
        return;
    end
    progress('saving', n, n, R.fps, 'Saving the track, the map and the session file');
    % SV, November 25, 2026: I changed
    % Rs = fcxd_retrack_save(sessionDir, C, L, J.ctlDir, struct('fps', R.fps));
    % to this:  (v1.7.4: the frames set to no position go into QT.retrack.blankFrames)
    ex = struct('fps', R.fps); if ~isempty(L.BlankFrames), ex.blankFrames = L.BlankFrames; end
    if isfield(J, 'settings') && isstruct(J.settings), ex.settingsOverride = J.settings; end   % SV, November 26, 2026: I added
    if isfield(C, 'videoBg') && C.videoBg.checked, ex.videoBackground = C.videoBg; end      % SV, November 26, 2026: I added (v1.7.4 auto background)
    Rs = fcxd_retrack_save(sessionDir, C, L, J.ctlDir, ex);
    %
    R.outDir = Rs.outDir; R.pctFound = Rs.pctFound;
    R.ok = true;
    R.message = strtrim(sprintf('%s: %d frames, mouse tracked %.0f%%, track %.0f cm, %.1fx live. %s', R.id, n, ...
        Rs.Q.readouts.pctFound, Rs.Q.readouts.trackCm, R.speedX, Rs.message));
    % SV, November 26, 2026: I added  (v1.7.4, Sam's pick A: the tracking check in the session's Re-track row)
    if isfield(Rs, 'check') && isfield(Rs.check, 'text')
        R.check = Rs.check; R.message = sprintf('%s %s.', R.message, Rs.check.text);
    end
    %
    progress('done', n, n, R.fps, R.message);
    %
catch e
    R.ok = false; R.message = e.message;
    st = 'failed'; if strcmp(e.identifier, 'fcxd:retrack:cancelled'), st = 'cancelled'; end
    progress(st, 0, R.nFrames, NaN, e.message);
end

    function progress(state, k, n, fps, msg)
        % one small json the app reads (written whole, then renamed, so it is never half written)
        lastProg = toc(t0);
        if isempty(J.progress), return; end
        P = struct('state', state, 'id', R.id, 'frame', k, 'nFrames', n, 'fps', fps, 'speedX', fps / LIVE_FPS, ...
            'secLeft', (n - k) / max(fps, eps), 'source', R.source, 'message', msg, 'pid', feature('getpid'), ...
            'time', datestr(now, 'yyyy-mm-dd HH:MM:SS'));
        try
            tmp = [J.progress '.tmp'];
            fid = fopen(tmp, 'w'); fwrite(fid, jsonencode(P), 'char'); fclose(fid);
            movefile(tmp, J.progress, 'f');
        catch
        end
    end

    function waitIfHeld(k, n)
        % the app holds re-tracking while a session records (and on Hold); the worker waits between chunks
        said = false; th = tic;
        while ~isempty(J.holdFlag) && isfile(J.holdFlag)
            if ~said, progress('held', k, n, NaN, 'On hold'); said = true; end
            if ~isempty(J.cancelFlag) && isfile(J.cancelFlag), break; end
            pause(1);
        end
        if said, heldSec = heldSec + toc(th); progress('tracking', k, n, NaN, ''); end
    end
end

% SV, November 21, 2026: I changed
% (v1.7.3: background, windows and roiCol moved to fcxd_retrack_prep / fcxd_retrack_save, unchanged; kept here as they were)
% % ---------------------------------------------------------------------------------------------------------------
% function [bg, from, ph] = background(sessionDir, id, camWH)
% % the live tracker's background: its own burst (v1.7.1+), else the Day's empty box photo (Sam: "you can reuse the
% % empty cage picture for that day"); ph = the photo for the map
% qd = fullfile(sessionDir, FCXD_SVv1.QtDir);
% bg = []; from = ''; ph = [];
% fb = dir(fullfile(qd, '*_empty_box_frames.mat'));
% if ~isempty(fb)
%     B = load(fullfile(fb(1).folder, fb(1).name));
%     if isfield(B, 'B'), bg = B.B; from = [FCXD_SVv1.QtDir '\' fb(1).name]; end
%     if isfield(B, 'img'), ph = B.img; end
% end
% pp = [dir(fullfile(qd, '*_empty_box.png')); dir(fullfile(sessionDir, '*_empty_box.png'))];
% if isempty(pp)
%     % another session of the same Day in this experiment (<experiment>\<group>_<Day>\<session>\)
%     dayDir = fileparts(sessionDir); expDir = fileparts(dayDir);
%     I = fcxd_parse_id(id);
%     cand = [dir(fullfile(dayDir, '*', FCXD_SVv1.QtDir, '*_empty_box.png')); dir(fullfile(dayDir, '*', '*_empty_box.png'))];
%     if I.ok
%         cand = [cand; dir(fullfile(expDir, ['*_' I.day], '*', FCXD_SVv1.QtDir, '*_empty_box.png'))];
%     end
%     pp = cand;
% end
% if isempty(ph) && ~isempty(pp)
%     ph = imread(fullfile(pp(1).folder, pp(1).name));
%     if isempty(bg), from = pp(1).name; end
% end
% if isempty(bg)
%     if isempty(ph), error('fcxd:retrack', '%s: no empty box photo for this Day (not in this session, nor in another session of the same Day).', id); end
%     g = ph(:, :, 1);
%     if ~isequal(size(g), [camWH(2) camWH(1)]), g = imresize(g, [camWH(2) camWH(1)]); end
%     bg = g;
% end
% if ~isempty(ph), ph = ph(:, :, 1); end
% end
% 
% function [tones, shocks, pretend] = windows(S)
% % every CS window (CS+ and CS-) and the shock windows, s after ts.camera_on (the frames' clock); Retrieval with no
% % real shocks: the last us_dur s of each CS+ tone (FcxdLiveTracker.pretendWindows), as live
% tones = zeros(0, 2); shocks = zeros(0, 2); pretend = false;
% if ~isfield(S, 'ts') || ~isfield(S.ts, 'camera_on') || isempty(S.ts.camera_on), return; end
% c0 = datenum(double(S.ts.camera_on(1, :)));
% tw = [FCXD_SVv1.windowsSec(S.ts, 'csp_on', 'csp_off', c0); FCXD_SVv1.windowsSec(S.ts, 'csm_on', 'csm_off', c0)];
% tones = sortrows(tw, 1);
% xd = []; if isfield(S, 'xd'), xd = S.xd; end
% try pretend = FcxdLiveTracker.pretendShocks(S.exp_ID, xd); catch, end
% if pretend
%     us = 2; if isfield(S, 'us_dur'), us = S.us_dur; end
%     shocks = FcxdLiveTracker.pretendWindows(FCXD_SVv1.windowsSec(S.ts, 'csp_on', 'csp_off', c0), us);
% else
%     shocks = FCXD_SVv1.windowsSec(S.ts, 'us_on', 'us_off', c0);
% end
% end
% 
% function c = roiCol(name, k)
% % the ROI colours of FCXD_SVv1.roiColor (v1.6.8, pick 3), 0-1
% switch name
%     case 'platform', c = [56 214 232];
%     case 'reward',   c = [236 96 196];
%     case 'port',     c = [184 226 68];
%     otherwise
%         cs = [170 140 250; 250 150 100; 230 230 120];
%         c = cs(mod(k - 1, size(cs, 1)) + 1, :);
% end
% c = c / 255;
% end
% to this:  (nothing here: see fcxd_retrack_prep.m and fcxd_retrack_save.m)
%

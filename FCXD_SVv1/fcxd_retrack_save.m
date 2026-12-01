function R = fcxd_retrack_save(sessionDir, C, L, ctlDir, extra)
%FCXD_RETRACK_SAVE  Save a re-track's results like a live session's (v1.7.3).
%   R = fcxd_retrack_save(sessionDir, C, L, ctlDir, extra)
%     C       fcxd_retrack_prep's session; L the tracker after every frame was tracked
%     ctlDir  the app's control folder (the map without its pill goes to <ctlDir>\work\maps), '' = none
%     extra   fields added to QT.retrack / session_info.live_tracking.retracked: fps (tracking speed), and for Re-track
%             Watch: segments (one row per segment: first frame, last frame, settings number), settingsList (cell of
%             the settings used), how ('watch')
%   R: outDir (where the old files went), message, pctFound, mapName
%
%   Writes QuickTrack\<video>_live_quicktrack.mat (QT, plus QT.retrack), _live_QuickTrack.csv, _track_freezing_map.png;
%   the old ones first move to QuickTrack\outdated\before re-track <date>\ (its own folder every time: nothing is
%   overwritten). session_info.live_tracking in the rig .mat is updated (retracked; the old numbers kept).
%   Moved out of fcxd_retrack_session (v1.7.1) unchanged, with extra added.
%
% SV, November 21, 2026: I added this file (the second part of fcxd_retrack_session, v1.7.1, moved here).
if nargin < 5 || isempty(extra), extra = struct(); end
if ~isfield(extra, 'fps'), extra.fps = NaN; end
R = struct('outDir', '', 'message', '', 'pctFound', NaN, 'mapName', '');
an = C.an; nAll = C.nAll; Rf = C.Rf; rois = C.rois; si = C.si;
qd = fullfile(sessionDir, FCXD_SVv1.QtDir); if ~isfolder(qd), mkdir(qd); end
% its own folder every time (two re-tracks in one minute must never move files over each other: nothing is lost)
stamp = datestr(now, 'yyyy-mm-dd HH-MM-SS');
od = fullfile(qd, 'outdated', ['before re-track ' stamp]);
q = 1;
while isfolder(od), q = q + 1; od = fullfile(qd, 'outdated', sprintf('before re-track %s (%d)', stamp, q)); end
old = {[an '_live_quicktrack.mat'], [an '_live_QuickTrack.csv'], [an '_track_freezing_map.png']};
for q = 1:numel(old)
    if isfile(fullfile(qd, old{q}))
        if ~isfolder(od), mkdir(od); end
        if isfile(fullfile(od, old{q})), error('fcxd:retrack', '%s is already in %s; nothing moved.', old{q}, od); end
        [okm, mm] = movefile(fullfile(qd, old{q}), od);
        if ~okm, error('fcxd:retrack', 'The old %s could not be moved to %s: %s', old{q}, od, mm); end
    end
end
if isfolder(od), R.outDir = od; end
Q = L.trackTable(C.barH, [640 480]);
Q.readouts = L.readouts(C.tones, C.shocks);
Q.videoFile = Rf.aviPath; Q.framesRecorded = nAll;
Q.retrack = struct('date', datestr(now, 'yyyy-mm-dd HH:MM:SS'), 'source', C.source, 'video', C.video, ...
    'tracker', 'live tracker (FcxdLiveTracker), every frame', 'settings', C.setFrom, 'background', C.background, ...
    'fps', extra.fps, 'app', FCXD_SVv1.VERSION, 'oldFiles', R.outDir);
for f = setdiff(fieldnames(extra)', {'fps'})
    Q.retrack.(f{1}) = extra.(f{1});
end
% SV, November 25, 2026: I added  (v1.7.4: say when the saved frame times were rebuilt, fcxd_retrack_prep)
if isfield(C, 'ftNote') && ~isempty(C.ftNote), Q.retrack.frameTimes = C.ftNote; end
%
QT = Q;
matName = [an '_live_quicktrack.mat'];
save(fullfile(qd, matName), 'QT');
XY = NaN(2, nAll); OK = false(1, nAll);
okf = Q.frame >= 1 & Q.frame <= nAll;
XY(:, Q.frame(okf)) = Q.MidBack(:, okf); OK(Q.frame(okf)) = Q.ok(okf);
F = fcxd_quick_track('', 'Stage', 'functions');
csvName = [an '_live_QuickTrack.csv'];
F.writeDlcCsv(fullfile(qd, csvName), [1 nAll], {'Mid_Back'}, {XY}, {OK});
mapName = [an '_track_freezing_map.png'];
rm = struct('name', {}, 'v', {}, 'col', {});
for q = 1:numel(rois.names)
    rm(end + 1) = struct('name', rois.names{q}, 'v', rois.camera{q}, 'col', round(255 * roiCol(rois.names{q}, q))); %#ok<AGROW>
end
clean = '';
if ~isempty(ctlDir), clean = fullfile(ctlDir, 'work', 'maps', [an '_map_clean.png']); end
try
    fcxd_track_map(fullfile(qd, mapName), L, C.ph, rm, Q.readouts, Rf.id, C.pretend, clean);
catch e2
    mapName = ''; R.message = ['map not made: ' e2.message];
end
R.mapName = mapName;
% session_info.live_tracking: the new numbers, the old ones kept under .retracked.before
lt = struct();
if isfield(si, 'live_tracking'), lt = si.live_tracking; end
before = struct();
for f = {'pctFound', 'framesTracked', 'trackCm', 'shocksAvoided'}
    if isfield(lt, f{1}), before.(f{1}) = lt.(f{1}); end
end
lt.mat = [FCXD_SVv1.QtDir '\' matName]; lt.csv = [FCXD_SVv1.QtDir '\' csvName];
lt.pctFound = Q.readouts.pctFound; lt.framesTracked = L.N; lt.framesRecorded = nAll;
lt.trackCm = Q.readouts.trackCm; lt.shocksAvoided = Q.readouts.shock;
if ~isempty(mapName), lt.trackMap = [FCXD_SVv1.QtDir '\' mapName]; end
if isfield(Q, 'check'), lt.check = Q.check; R.check = Q.check; end   % SV, November 26, 2026: I added (v1.7.4 tracking check)
if ~isfield(lt, 'settings'), lt.settings = C.T; end
rt = Q.retrack; rt.before = before;
lt.retracked = rt;
si.live_tracking = lt;
S2 = struct('session_info', si);
save(Rf.matPath, '-struct', 'S2', '-append');
R.pctFound = Q.readouts.pctFound;
R.Q = Q;
end

function c = roiCol(name, k)
% the ROI colours of FCXD_SVv1.roiColor (v1.6.8, pick 3), 0-1
switch name
    case 'platform', c = [56 214 232];
    case 'reward',   c = [236 96 196];
    case 'port',     c = [184 226 68];
    otherwise
        cs = [170 140 250; 250 150 100; 230 230 120];
        c = cs(mod(k - 1, size(cs, 1)) + 1, :);
end
c = c / 255;
end

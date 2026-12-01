function fcxd_selftest_v161(o, chk)
%FCXD_SELFTEST_V161  T22 of fcxd_selftest: v1.6.1 (Sam on the rig, 2026-11-13).
%   A. Folders: a day-level og_large_vids (raw .avi, a TDT block, a tracking csv inside it) is never read
%      as a session by the Analyze tab, pma.find_sessions or fcxd_find_photometry.
%   B. The Setup screen's mouse handling (v1.6.0's brush did nothing on the rig): the app gets the
%      pointer from the click event (IntersectionPoint), the same as a real mouse on the rig. Checked:
%      the large view is an axes; Square / Circle show the empty-box photo (a still, live frames don't
%      change it); the brush outline follows the pointer at the brush size; press-drag-release paints
%      black on the photo and the tracker leaves it out; clicks on buttons never paint; Erase; pressing
%      the shape again = live picture; calibration by dragging along the ruler (BIOBSERVE); tracking area
%      by clicks; no error was caught on the way; the figure's mouse callbacks are the ones checked.
%      A real mouse on a real screen can't be used here (wd2la's screen is locked): that is the rig check.
%   C. The ROI-edit view shows every camera pixel when not recording (was half size).
%   D. Clear jobs (new experiment): Cancel keeps everything; Clear list removes only "done" rows, moves
%      their job notes to jobs\cleared\ (nothing deleted), and they stay gone after a restart.
%
% SV, November 13, 2026: I added this file.
fprintf('\n--- T22: v1.6.1 (brush on the photo, ROI view, Clear jobs, folders) ---\n');

% ---------------------------------------------------------------- A. folders
r2 = fullfile(o.dir, 't22_folders');
if isfolder(r2), rmdir(r2, 's'); end
day = fullfile(r2, 'sham_TrainD1'); ses = fullfile(day, 'X1_sham_TrainD1_SV_Nov13');
og = fullfile(day, 'og_large_vids');
mkdir(ses); mkdir(og); mkdir(fullfile(og, 'Subject1-261113-101500'));
touch(fullfile(ses, 'X1_sham_TrainD1_SV_Nov13_camera_2026-11-13_10-15-00_preprocessed.mp4'));
touch(fullfile(ses, 'X1_sham_TrainD1_SV_Nov13_camera_2026-11-13_10-15-00_preprocessedDLC_filtered.csv'));
touch(fullfile(og, 'X1_sham_TrainD1_SV_Nov13_camera_2026-11-13_10-15-00.avi'));
touch(fullfile(og, 'X1_sham_TrainD1_SV_Nov13_camera_2026-11-13_10-15-00DLC_filtered.csv'));
touch(fullfile(og, 'Subject1-261113-101500', 'Subject1-261113-101500.tsq'));
% SV, November 20, 2026: I changed
% Sa = FCXD_SVv1.anFindSessions(r2); Sd = FCXD_SVv1.anFindSessions(day);
% Sp = pma.find_sessions(r2, struct('Mode', 'full', 'Conditions', {{}}, 'OutRoot', ''));
% Fp = fcxd_find_photometry(r2);
% chk('T22 day-level og_large_vids is never a session (Analyze tab, pma.find_sessions) or a photometry block', ...
%     numel(Sa) == 1 && strcmp(Sa(1).name, 'X1_sham_TrainD1_SV_Nov13') && numel(Sd) == 1 && ...
%     numel(Sp) == 1 && strcmp(Sp(1).name, 'X1_sham_TrainD1_SV_Nov13') && isempty(Fp), ...
%     sprintf('Analyze %d + %d, pma %d, photometry %d', numel(Sa), numel(Sd), numel(Sp), numel(Fp)));
% to this:
% (v1.7.0: the Analyze tab, PMA_Analysis and the photometry finder left the app; nothing here lists sessions now)
%

if ~o.ui, fprintf('  (app part skipped: needs ''ui'')\n'); return; end
% ---------------------------------------------------------------- B. Setup screen mouse handling
app = FCXD_SVv1('simulate', 'quiet');
app.Fig.WindowState = 'normal'; app.Fig.Position = [1 41 1920 1009];
drawnow;
root = fullfile(o.dir, 't22'); if ~isfolder(root), mkdir(root); end
app.setP('dataDir', root); app.U.dataDir.Value = root;
cam = app.H.cam;
cam.SimScene = struct('on', true, 'empty', true);
app.emptyBoxPhoto();
app.showTrackingSetup(true);
cam.SimScene.empty = false;
app.clearExclude(); app.clearArea();
app.SetupT = uint64(0); app.onCamFrames(fcxd_live_scene(3), 3, NaN, false);
S = app.U.setup;
chk('T22 Setup opens on the live picture (axes view, colour), no drawing tool on', isa(S.resAx, 'matlab.ui.control.UIAxes') && ...
    strcmp(app.Brush.tool, 'view') && size(S.resImg.CData, 3) == 3 && ~S.bSquare.Value && ~S.bCircle.Value, app.Brush.tool);
wb = func2str(app.Fig.WindowButtonMotionFcn); wd = func2str(app.Fig.WindowButtonDownFcn); wu = func2str(app.Fig.WindowButtonUpFcn);
p = S.resAx.CurrentPoint;
chk('T22 the figure''s mouse callbacks pass the event to setupMouse; the axes'' CurrentPoint is readable', ...
    contains(wb, 'setupMouse(''move'',e)') && contains(wd, 'setupMouse(''down'',e)') && contains(wu, 'setupMouse(''up'',e)') && ...
    isnumeric(p) && size(p, 2) == 3, [wd ' | ' wb]);
ph = app.TrkPhoto.img;
app.setBrushSize(60);
S.bSquare.Value = true; app.setBrush('square', true);
app.SetupT = uint64(0); app.onCamFrames(fcxd_live_scene(4), 4, NaN, false);     % a live frame arrives
chk('T22 Square: the large view is the empty-box photo, a still (a new live frame does not change it)', ...
    strcmp(app.Brush.tool, 'brush') && ismatrix(S.resImg.CData) && isequal(S.resImg.CData, ph), '');
ev = @(x, y) struct('HitObject', S.resImg, 'IntersectionPoint', [x y 0]);
app.setupMouse('move', ev(400, 300));
cx = S.resCur.XData; cy = S.resCur.YData;
chk('T22 the brush outline is the cursor: a 60-px square centred on the pointer; pointer shown in the caption', ...
    numel(cx) == 5 && abs(min(cx) - 370) < 1e-9 && abs(max(cx) - 430) < 1e-9 && abs(min(cy) - 270) < 1e-9 && ...
    abs(max(cy) - 330) < 1e-9 && contains(S.cap.Text, 'Pointer 400, 300') && contains(S.cap.Text, 'empty-box photo'), S.cap.Text);
app.setupMouse('down', ev(400, 300));
app.setupMouse('move', ev(500, 300)); app.setupMouse('move', ev(600, 300));
app.setupMouse('up', ev(600, 300));
ex = app.Live.Exclude; C = S.resImg.CData;
f = app.Live.G.f; [U, V] = meshgrid(1:app.Live.G.w, 1:app.Live.G.h);
wx = (U - 0.5) * f + 0.5; wy = (V - 0.5) * f + 0.5;
nearPaint = wx > 385 & wx < 615 & wy > 285 & wy < 315;
chk('T22 press-drag-release paints black on the photo; the tracker leaves it out; kept as rig setting', ...
    ~isempty(ex) && ex(300, 500) && ex(300, 450) && ex(271, 371) && ~ex(300, 640) && ~ex(260, 500) && C(300, 500) == 0 && ...
    C(100, 100) == ph(100, 100) && ~any(app.Live.P.mask(nearPaint)) && nnz(app.P.trkExclude) > 14000, ...
    sprintf('%d px painted', nnz(ex)));
n0 = nnz(app.Live.Exclude);
app.setupMouse('down', struct('HitObject', S.calib, 'IntersectionPoint', [NaN NaN NaN]));
app.setupMouse('up', struct('HitObject', S.calib, 'IntersectionPoint', [NaN NaN NaN]));
chk('T22 a click on a button never paints', nnz(app.Live.Exclude) == n0, '');
S.bCircle.Value = true; app.setBrush('circle', true); app.setBrushErase(true);
app.setupMouse('move', ev(500, 300));
erDash = strcmp(S.resCur.LineStyle, '--') && numel(S.resCur.XData) == 65;
app.setupMouse('down', ev(500, 300)); app.setupMouse('up', ev(500, 300));
chk('T22 Circle + Erase: dashed round outline, erases a circle of paint', erDash && ~app.Live.Exclude(300, 500) && ...
    app.Live.Exclude(300, 420) && S.resImg.CData(300, 500) == ph(300, 500), '');
app.setBrushErase(false);
app.setupMouse('move', []);              % no event data: the axes' CurrentPoint is used
S.bCircle.Value = false; app.setBrush('circle', false);
chk('T22 pressing the shape again goes back to the live picture', strcmp(app.Brush.tool, 'view') && ...
    size(S.resImg.CData, 3) == 3 && all(isnan(S.resCur.XData)), app.Brush.tool);
app.setTool('calib');
app.setupMouse('down', ev(100, 100)); app.setupMouse('move', ev(100, 200));
midDrag = ismatrix(S.resImg.CData) && numel(S.resPts.XData) == 2;
app.setupMouse('up', ev(100, 310));
chk('T22 calibration: drag along the ruler and release (BIOBSERVE) -> 210 px = 7 cm = 30 camera px/cm', ...
    midDrag && abs(app.P.trk.pxPerCmCam - 30) < 1e-9 && app.P.trk.calibrated && strcmp(app.Brush.tool, 'view'), ...
    sprintf('%.2f px/cm', app.P.trk.pxPerCmCam));
% SV, November 13, 2026: I changed
% app.setTool('area');
% for q = [60 40; 960 40; 960 730; 60 730; 62 42]'
%     app.setupMouse('down', ev(q(1), q(2))); app.setupMouse('up', ev(q(1), q(2)));
% end
% chk('T22 tracking area by clicks on the photo, closed by clicking the first point', size(app.Live.Area, 1) == 4 && ...
%     ~app.Live.P.mask(1, 1) && numel(S.resArea.XData) == 5 && strcmp(app.Brush.tool, 'view'), '');
% to this:
% (v1.6.2, pick C: the tracking area is dragged, a rectangle or an ellipse; T23 checks both)
app.setTool('areaRect');
app.setupMouse('down', ev(60, 40)); app.setupMouse('move', ev(960, 730)); app.setupMouse('up', ev(960, 730));
chk('T22 tracking area dragged on the photo (rectangle)', size(app.Live.Area, 1) == 4 && ...
    ~app.Live.P.mask(1, 1) && numel(S.resArea.XData) == 5 && strcmp(app.Brush.tool, 'view'), '');
%
app.clearArea();
chk('T22 no error caught in the mouse handling on the way', isempty(app.PointerErr), app.PointerErr);
exportapp(app.Fig, fullfile(o.dir, 'v161_setup_brush.png'));
app.showTrackingSetup(false);

% ---------------------------------------------------------------- C. ROI-edit view
app.liveFast(false);
img = repmat(uint8(mod(1:1024, 256)), 768, 1);
cam.showImage(img);
full = size(app.U.camImg.CData);
app.liveFast(true);
chk('T22 ROI-edit view: every camera pixel when not recording (was half size)', isequal(full, [768 1024]), mat2str(full));

% ---------------------------------------------------------------- ROIs in the sharp view: outlines + labels
for k = numel(app.Rois):-1:1, if isvalid(app.Rois(k).h), delete(app.Rois(k).h); end, end
app.Rois = app.Rois([]);
app.roiMake('platform', 'rectangle', [300 300 200 150], false);
app.liveFast(true);
O = cam.Overlay;
okL = isfield(O, 'labels') && numel(O.labels) == 1 && O.labels(1).y + size(O.labels(1).rgb, 1) <= 300 && O.labels(1).x == 300;
chk('T22 ROIs in the sharp view: 2-px outline, no fill, a small label above it', okL && ...
    ~isempty(O.idx) && numel(O.idx) < 2 * 2 * (200 + 150) * 2 + 50, sprintf('%d outline px', numel(O.idx)));
% (Sam's video: flicker between the sharp view and the editing view under it, with an old frame and filled
% ROI shapes) under the sharp view: ROI shapes hidden, the picture kept current; editing shows them again
bare = @(h) h.FaceAlpha == 0 && strcmp(h.LabelVisible, 'off') && strcmp(h.Visible, 'on');   % outline only, not hidden
hid = bare(app.Rois(1).h);
img = repmat(uint8(mod((1:1024) * 3, 256)), 768, 1); cam.UnderN = 0; cam.showImage(img);
U2 = app.U.camImg.CData;      % the same finished picture (outline, label), quarter size
synced = isequal(size(U2), [192 256 3]) && isequal(squeeze(U2(175, 225, :))', repmat(img(697, 897), 1, 3)) && ...
    ~isequal(U2(:, :, 1), U2(:, :, 2));      % the coloured ROI outline is in it too
app.liveFast(false); shownEdit = app.Rois(1).h.FaceAlpha == 0.2 && strcmp(app.Rois(1).h.LabelVisible, 'on'); app.liveFast(true);
chk('T22 under the sharp view: ROI shapes as outlines only (no fill, no label) and the picture current (no old frame); editing shows the shapes again', ...
    hid && synced && shownEdit && bare(app.Rois(1).h), '');
chk('T22 live bar end time: the planned length until the session runs past it, then the time so far (was +15% at 98%)', ...
    FcxdLiveBar.stretchTotal(1363, 1335.6) == 1363 && FcxdLiveBar.stretchTotal(1363, 1373) == 1373, '');
% (Sam's rig session: the camera's count restarted 3.7 s before the end, ~6 s not written: the Preview
% button, active while recording, restarted the camera) a real-camera FcxdCamera that is recording must
% not touch the camera when Preview is pressed (without the guard it would try to open a camera here)
c2 = FcxdCamera(false); c2.Recording = true; okP = false;
try okP = c2.previewIdle() && isempty(c2.Vid) && ~c2.IdleLive; catch, okP = false; end
chk('T22 Preview during a recording leaves the camera alone (it used to stop the disk logging)', okP, '');

% ---------------------------------------------------------------- track while recording: full picture
tr = FcxdLiveTracker();
Bk = zeros(768, 1024, 25, 'uint8');
for k = 1:25, Bk(:, :, k) = fcxd_live_scene([], struct('seed', k)); end
tr.setBackground(Bk); tr.Fps = 50; tr.PlannedSec = 40;
for k = 1:200, tr.step(fcxd_live_scene((k - 1) / 50), (k - 1) / 50, k); end
% (Sam's screenshot: PLATFORM 3085%) the camera clock restarting near the end must not push % over 100
tr2 = FcxdLiveTracker(); tr2.setBackground(Bk); tr2.Fps = 50;
tr2.setRois({'platform'}, {[0 0; 1024 0; 1024 768; 0 768]});       % the whole picture: in it all the time
for k = 1:200, tr2.step(fcxd_live_scene((k - 1) / 50), (k - 1) / 50, k); end
for k = 1:20, tr2.step(fcxd_live_scene(4 + k / 50), k / 50, 200 + k); end       % clock restarts at 0
R2 = tr2.readouts();
chk('T22 live %: never over 100, also when the camera clock restarts', R2.roi(1).pct <= 100.01 && R2.frzPct <= 100.01, ...
    sprintf('platform %.0f%%, freezing %.0f%%', R2.roi(1).pct, R2.frzPct));
tr.ShowDots = true;
fr = fcxd_live_scene(4); rgbIn = repmat(fr, 1, 1, 3);
wl = tr.decorate(rgbIn, true, true);       % whole track, recording
wa = tr.decorate(rgbIn, true, false);      % whole track, after the session
tl = tr.decorate(rgbIn, false, true);      % 10-s trail, recording
far = [700 900]; n = tr.N; mb = round([tr.X(n) tr.Y(n)]); Cp = fcxd_palette();
chk('T22 recording: the picture stays at full contrast with the whole track on, bigger dots (after the session: freezing-map wash)', ...
    isequal(wl(far(1), far(2), :), rgbIn(far(1), far(2), :)) && mean(double(wa(:))) > mean(double(rgbIn(:))) + 30 && ...
    isequal(squeeze(wl(mb(2), mb(1) + 7, :))', uint8(Cp.pump)) && ...
    isequal(squeeze(tl(mb(2), mb(1) + 7, :))', uint8(Cp.pump)), sprintf('MidBack %s', mat2str(mb)));

% ---------------------------------------------------------------- CPU wording, Pop out while recording
ctl0 = app.CtlDir; app.CtlDir = fullfile(o.dir, 't22_ctl_empty'); if ~isfolder(app.CtlDir), mkdir(app.CtlDir); end
app.updateCpu(); idleTxt = app.U.cpuText.Text;
app.Running = true; app.updateCpu(); recTxt = app.U.cpuText.Text;
app.CtlDir = ctl0;
chk('T22 CPU line: "nothing compressing" (was "no video running"), "recording" while recording', ...
    endsWith(idleTxt, 'nothing compressing') && ~contains(idleTxt, 'recording') && endsWith(recTxt, 'recording'), ...
    [idleTxt ' | ' recTxt]);
app.setEditing(false);
popOn = strcmp(app.U.camPop.Enable, 'on');
% (Sam recording: "the live image should NOT be faded". A greyed (disabled) picture is drawn at ~35%,
% letting the view under it show through: the sharp camera view must stay enabled while recording)
chk('T22 while recording the sharp camera view is not greyed (a greyed picture is drawn see-through)', ...
    strcmp(app.U.camLive.Enable, 'on'), app.U.camLive.Enable);
app.camPopOut(); opened = cam.PopOpen && isvalid(cam.PopFig);
c1 = app.popOutGuard(50); stillOpen = isvalid(cam.PopFig);
c2 = app.popOutGuard(150); shut = ~isvalid(cam.PopFig) && ~cam.PopOpen;
app.setEditing(true); app.Running = false;
% SV, November 21, 2026: I changed
% chk('T22 Pop out works while recording; it closes itself (and says so) only if the camera is > 100 frames behind', ...
%     popOn && opened && ~c1 && stillOpen && c2 && shut && contains(app.U.log.Value{end}, 'Pop out closed'), app.U.log.Value{end});
% to this:  (v1.7.3, on purpose: the log is newest-first now, Sam: "make the most recent event always populate at the top")
chk('T22 Pop out works while recording; it closes itself (and says so) only if the camera is > 100 frames behind', ...
    popOn && opened && ~c1 && stillOpen && c2 && shut && contains(app.U.log.Value{1}, 'Pop out closed'), app.U.log.Value{1});
%

% ---------------------------------------------------------------- D. Clear jobs
jd = fullfile(app.CtlDir, 'work', 'jobs'); if ~isfolder(jd), mkdir(jd); end
tag = sprintf('T22c%04d', randi(9999));
st = {'done', 'failed', 'waiting to compress'};
for k = 1:3
    id = sprintf('%s_%d_20261113_120000', tag, k);
    sp = fullfile(jd, [id '_status.json']); jf = fullfile(jd, [id '_job.json']);
    wr(jf, jsonencode(struct('id', id, 'prefix', sprintf('%s_%d', tag, k), 'expectedFrames', 100, ...
        'outPath', '', 'progressPath', fullfile(jd, 'none.txt'))));
    wr(sp, jsonencode(struct('state', st{k}, 'message', st{k})));
    app.Jobs(end+1) = struct('statusPath', sp, 'progressPath', fullfile(jd, 'none.txt'), 'nFrames', 100, ...
        'prefix', sprintf('%s_%d', tag, k), 'outPath', '', 'jobFile', jf);
end
app.updateJobs();
chk('T22 the blank button is now "Clear jobs..." (full text "Clear jobs (new experiment)" in its tooltip)', ...
    strcmp(app.U.cajal.Text, ['Clear jobs' char(8230)]) && startsWith(app.U.cajal.Tooltip, 'Clear jobs (new experiment)'), app.U.cajal.Text);
n1 = app.clearJobs('Cancel');
kept = all(arrayfun(@(k) isfile(fullfile(jd, sprintf('%s_%d_20261113_120000_status.json', tag, k))), 1:3));
n2 = app.clearJobs('Clear list');
pf = {app.Jobs.prefix};
moved = isfile(fullfile(jd, 'cleared', sprintf('%s_1_20261113_120000_status.json', tag))) && ...
    isfile(fullfile(jd, 'cleared', sprintf('%s_1_20261113_120000_job.json', tag))) && ...
    isfile(fullfile(jd, sprintf('%s_2_20261113_120000_status.json', tag))) && isfile(fullfile(jd, sprintf('%s_3_20261113_120000_status.json', tag)));
chk('T22 Clear jobs: Cancel keeps all; Clear list removes only "done" rows (failed + waiting stay), notes moved to jobs\cleared', ...
    n1 == 0 && kept && n2 >= 1 && ~any(strcmp(pf, [tag '_1'])) && any(strcmp(pf, [tag '_2'])) && any(strcmp(pf, [tag '_3'])) && moved, ...
    sprintf('cancel %d, cleared %d', n1, n2));
app.Jobs = app.Jobs([]); app.scanOldJobs(); pf = {app.Jobs.prefix};
chk('T22 Clear jobs survives a restart (the job list is read again from the jobs folder)', ...
    ~any(strcmp(pf, [tag '_1'])) && any(strcmp(pf, [tag '_2'])) && any(strcmp(pf, [tag '_3'])), strjoin(pf, ', '));
% jobs of v1.6.0 or older, in the data folder's old _preprocess_work\jobs: unfinished ones stay listed
od = fullfile(app.P.dataDir, '_preprocess_work', 'jobs'); if ~isfolder(od), mkdir(od); end
for k = 1:2
    id = sprintf('%sold_%d_20261113_090000', tag, k);
    wr(fullfile(od, [id '_job.json']), jsonencode(struct('id', id, 'prefix', sprintf('%sold_%d', tag, k), ...
        'expectedFrames', 100, 'outPath', '')));
    wr(fullfile(od, [id '_status.json']), jsonencode(struct('state', st{k * 2 - 1}, 'message', '')));   % done, waiting
end
app.Jobs = app.Jobs([]); app.scanOldJobs(); pf = {app.Jobs.prefix};
chk('T22 v1.6.0 jobs not finished yet (old _preprocess_work in the data folder) stay in the list; finished ones don''t', ...
    any(strcmp(pf, [tag 'old_2'])) && ~any(strcmp(pf, [tag 'old_1'])), strjoin(pf, ', '));
rmdir(fullfile(app.P.dataDir, '_preprocess_work'), 's');     % the test's own old-style folder
for k = 2:3      % the test's own failed / waiting notes
    id = sprintf('%s_%d_20261113_120000', tag, k);
    for e = {'_status.json', '_job.json'}, if isfile(fullfile(jd, [id e{1}])), delete(fullfile(jd, [id e{1}])); end, end
end
exportapp(app.Fig, fullfile(o.dir, 'v161_run.png'));
delete(app.Fig);
end

% =========================================================================
function touch(p)
fid = fopen(p, 'w'); fclose(fid);
end

function wr(p, txt)
fid = fopen(p, 'w', 'n', 'UTF-8'); fwrite(fid, txt, 'char'); fclose(fid);
end

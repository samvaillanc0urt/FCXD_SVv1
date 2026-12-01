function fcxd_selftest_rois_videos(o, chk, ffmpeg, ffprobe)
%FCXD_SELFTEST_ROIS_VIDEOS  T18 of fcxd_selftest: do the saved ROIs sit on the right pixels of
%   all three videos? (v1.5.9, Sam: "make sure the ROIs are right for the raw .avi, the camera-only
%   .mp4 and the .mp4 with the info bar")
%   The simulated camera paints a bright target (FcxdCamera.SimTarget) and an ROI is set exactly on
%   it. One session runs through the app ("Info bar on top"); its video job makes the info-bar .mp4.
%   The same raw .avi is then made into a "Camera only" .mp4. In each video the target's edges are
%   measured (half-brightness crossings) and compared with the ROI outline for that video:
%     raw .avi           <-> rois.camera
%     info-bar .mp4      <-> rois.mp4 (saved in the rig .mat)
%     camera-only .mp4   <-> roiSessionStruct with "Camera only" (barH 0)
%     info-bar .mp4 with the bar cut off <-> the camera-only outline
%   plus pma.rois_for_video, which refits rois.camera to whichever .mp4 is really there.
%
% SV, November 12, 2026: I added this file.
fprintf('\n--- T18: ROIs on the raw .avi, the info-bar .mp4 and the camera-only .mp4 ---\n');
if ~o.ui || ~o.encode || isempty(ffmpeg)
    fprintf('  (skipped: needs ''ui'' and ''encode'' and ffmpeg)\n');
    return;
end
tgt = [150 500 200 150];                          % columns 150-349, rows 500-649 (camera px)
x0 = tgt(1) - 0.5; x1 = tgt(1) + tgt(3) - 0.5; y0 = tgt(2) - 0.5; y1 = tgt(2) + tgt(4) - 0.5;
cam = [x0 y0; x1 y0; x1 y1; x0 y1];                % the ROI exactly on the target's edges

app = FCXD_SVv1('simulate', 'quiet');
root = fullfile(o.dir, 't18');
if ~isfolder(root), mkdir(root); end
app.setP('dataDir', root); app.U.dataDir.Value = root;
app.setP('exp_ID', 'T18_sham_HabD1_SV_Nov12');
app.setP('cs_dur', 1); app.setP('us_dur', 0.5); app.setP('t_baseline', 0.5);
app.setP('min_trial_int', 1); app.setP('max_trial_int', 1); app.setP('postHoldTime', 0.5);
app.setP('run_PG', 1); app.setP('doReward', 0);
app.setP('boxDir', ''); app.setP('autoCopy', false); app.setP('compressNow', true);
% SV, November 16, 2026: I added
% (v1.6.5: one empty box photo per Day, so an earlier test's HabD1 photo is still there and this session is tracked
% live, which adds the stats bar under the picture (640 x 664). This test is about the top bar's sizes and ROIs;
% T25 tests the stats bar)
app.setP('statsBar', false);
%
app.setP('resolution', '640x480'); app.setP('codec', 'libx264'); app.setP('preset', 'veryfast');
if isfile(fullfile(app.CtlDir, 'pause.flag')), delete(fullfile(app.CtlDir, 'pause.flag')); end
app.clearEvents();
app.U.evCS.Value = 'CS+'; app.U.evShock.Value = 'No'; app.U.evRepeat.Value = 1;
app.addEvent();
app.checkDisk(true);
app.H.cam.SimTarget = tgt;
app.P.rois = struct('names', {{'target'}}, 'shapes', {{'rectangle'}}, 'params', {{[x0 y0 tgt(3) tgt(4)]}}, ...
    'camera', {{cam}}, 'frameSize', [1024 768]);
app.RoiConfirmed = true;
app.setVideoLook('Camera only');    Rn = app.roiSessionStruct();
app.setVideoLook('Info bar on top'); Rs = app.roiSessionStruct();
app.launch();
R = app.LastResult;
chk('T18 session with the bright target recorded', ~isempty(R) && R.ok && R.framesLogged > 20, '');
if isempty(R) || ~R.ok, delete(app.Fig); return; end
S = load(R.matPath, 'rois');
% SV, November 19, 2026: I changed
% chk('T18 rig .mat rois.mp4 = the "Info bar on top" outline (barH 76, 640 x 556)', isfield(S, 'rois') && ...
%     isequal(S.rois.mp4, Rs.mp4) && S.rois.barH == 76 && isequal(S.rois.frameSize, [640 556]), '');
% to this:  (v1.6.9, on purpose: the "Info bar on top" is 88 px, fcxd_bar_layout videoTopH, with Sam's timeline rows)
tb = fcxd_bar_layout().videoTopH; hv = 480 + tb;
chk(sprintf('T18 rig .mat rois.mp4 = the "Info bar on top" outline (barH %d, 640 x %d)', tb, hv), isfield(S, 'rois') && ...
    isequal(S.rois.mp4, Rs.mp4) && S.rois.barH == tb && isequal(S.rois.frameSize, [640 hv]), '');
%

% ---- wait for the app's video job (info bar), then make a camera-only .mp4 of the same raw video
j = app.Jobs(end);
st = waitJob(j.statusPath);
chk('T18 info-bar .mp4 made by the app''s video job', strcmp(st.state, 'done') && isfile(j.outPath), [st.state ': ' st.message]);
[~, an, ae] = fileparts(R.aviPath);
% SV, November 13, 2026: I added
% (v1.6.1, Sam: og_large_vids in the day folder; no _preprocess_work in the data folders; the job's
% scratch folder (per PC) gone once it is done, its notes kept for the Video jobs table)
dayDir = fileparts(fileparts(R.matPath));
Jj = jsondecode(FCXD_SVv1.readJson(j.jobFile));
pw = dir(fullfile(root, '**', '_preprocess_work'));
% SV, November 19, 2026: I changed
% chk('T18 v1.6.1: raw .avi in the day folder''s og_large_vids; no _preprocess_work in the data folder', ...
%     isfile(fullfile(dayDir, 'og_large_vids', [an ae])) && ~isfolder(fullfile(root, 'og_large_vids')) && ...
%     strcmp(Jj.archiveDir, fullfile(dayDir, 'og_large_vids')) && isempty(pw), Jj.archiveDir);
% to this:  (v1.6.9, on purpose: Sam's single og_raw_vids per experiment, in the Record-to folder; no day folder one)
% SV, November 21, 2026: I changed
% chk('T18 v1.6.9: raw .avi in the experiment''s og_raw_vids (none in the day folder); no _preprocess_work in the data folder', ...
%     isfile(fullfile(root, 'og_raw_vids', [an ae])) && ~isfolder(fullfile(dayDir, 'og_large_vids')) && ...
%     ~isfolder(fullfile(dayDir, 'og_raw_vids')) && strcmp(Jj.archiveDir, fullfile(root, 'og_raw_vids')) && isempty(pw), Jj.archiveDir);
% to this:  (v1.7.3, on purpose: Sam's one og_large_vids next to the experiments, <experiment>_og_large_vids\<Day>)
[~, dayName] = fileparts(dayDir);
lv = FCXD_SVv1.largeVidDir(root, dayName);
chk('T18 v1.7.3: raw .avi in og_large_vids\<experiment>_og_large_vids\<Day> next to the experiment (none in og_raw_vids or the day folder); no _preprocess_work', ...
    isfile(fullfile(lv, [an ae])) && ~isfolder(fullfile(dayDir, 'og_large_vids')) && ~isfolder(fullfile(root, 'og_raw_vids')) && ...
    ~isfolder(fullfile(dayDir, 'og_raw_vids')) && strcmp(Jj.archiveDir, lv) && isempty(pw), Jj.archiveDir);
%
%
% SV, November 16, 2026: I added
% (v1.6.6 release test: the job writes "done" and removes its scratch folder a moment later; checking at once was a
% race that this check lost once. Up to 15 s for the clean-up)
t1 = tic; while isfield(Jj, 'scratchDir') && isfolder(Jj.scratchDir) && toc(t1) < 15, pause(0.5); end
%
chk('T18 v1.6.1: job notes in the per-PC work\jobs folder, the job''s scratch folder removed when done', ...
    startsWith(j.statusPath, fullfile(app.CtlDir, 'work', 'jobs')) && isfield(Jj, 'scratchDir') && ...
    startsWith(Jj.scratchDir, fullfile(app.CtlDir, 'work')) && ~isfolder(Jj.scratchDir) && isfile(j.statusPath), Jj.scratchDir);
%
raw = R.aviPath;
% SV, November 13, 2026: I changed
% if ~isfile(raw), raw = fullfile(root, 'og_large_vids', [an ae]); end
% to this:
% (v1.6.1: og_large_vids is in the day folder, next to the session folder)
% SV, November 19, 2026: I changed
% if ~isfile(raw), raw = fullfile(fileparts(fileparts(R.matPath)), 'og_large_vids', [an ae]); end
% to this:  (v1.6.9: the experiment's og_raw_vids)
% SV, November 21, 2026: I changed
% if ~isfile(raw), raw = fullfile(root, 'og_raw_vids', [an ae]); end
% to this:  (v1.7.3: og_large_vids\<experiment>_og_large_vids\<Day>)
if ~isfile(raw), raw = fullfile(lv, [an ae]); end
%
%
%
d2 = fullfile(o.dir, 't18_camera_only');
if ~isfolder(d2), mkdir(d2); end
[~, mn, me] = fileparts(R.matPath);
copyfile(R.matPath, fullfile(d2, [mn me]));
s = struct('prefix', 'T18_camonly', 'mat', fullfile(d2, [mn me]), 'txt', '', 'avi', raw, ...
    'ffmpeg', ffmpeg, 'ffprobe', ffprobe, 'resolution', '640x480', 'codec', 'libx264', 'crf', 24, ...
    'preset', 'veryfast', 'readRate', 0, 'infoBarStyle', 'none', 'archiveDir', '', 'copyTo', '', ...
    'copyFiles', {{}}, 'copyRaw', false, 'expectedFrames', R.framesLogged, ...
    'controlDir', fullfile(o.dir, 'ctl_t18'));
job2 = fcxd_start_encode(s);
st2 = waitJob(job2.statusPath);
chk('T18 camera-only .mp4 made from the same raw .avi', strcmp(st2.state, 'done') && isfile(job2.outPath), [st2.state ': ' st2.message]);
delete(app.Fig);
if ~isfile(raw) || ~isfile(j.outPath) || ~isfile(job2.outPath), return; end

% ---- measure the target in each video (frame 20) and compare with the outlines
A = grabFrame(ffmpeg, raw, o.dir, 'raw');
B = grabFrame(ffmpeg, j.outPath, o.dir, 'bar');
C = grabFrame(ffmpeg, job2.outPath, o.dir, 'cam');
% SV, November 19, 2026: I changed
% chk('T18 video sizes: raw 1024 x 768, info bar 640 x 556, camera only 640 x 480', ...
%     isequal(size(A), [768 1024]) && isequal(size(B), [556 640]) && isequal(size(C), [480 640]), ...
%     sprintf('%s / %s / %s', mat2str(size(A)), mat2str(size(B)), mat2str(size(C))));
% to this:  (v1.6.9: the 88-px top bar)
chk(sprintf('T18 video sizes: raw 1024 x 768, info bar 640 x %d, camera only 640 x 480', hv), ...
    isequal(size(A), [768 1024]) && isequal(size(B), [hv 640]) && isequal(size(C), [480 640]), ...
    sprintf('%s / %s / %s', mat2str(size(A)), mat2str(size(B)), mat2str(size(C))));
%
[eA, dA] = edgeErr(A, cam);
[eB, dB] = edgeErr(B, S.rois.mp4{1});
[eC, dC] = edgeErr(C, Rn.mp4{1});
% SV, November 19, 2026: I changed
% [eD, dD] = edgeErr(B(77:end, :), Rs.mp4{1} - [0 76]);     % bar cut off
% to this:  (v1.6.9: the 88-px top bar)
[eD, dD] = edgeErr(B(tb + 1:end, :), Rs.mp4{1} - [0 tb]);     % bar cut off
%
chk('T18 raw .avi: rois.camera on the target edges (within 0.6 px)', eA <= 0.6, dA);
chk('T18 info-bar .mp4: rois.mp4 on the target edges (within 1 px)', eB <= 1, dB);
chk('T18 camera-only .mp4: its outline (barH 0) on the target edges (within 1 px)', eC <= 1, dC);
chk('T18 info-bar .mp4 with the bar cut off: rois.mp4 - barH on the target edges (within 1 px)', eD <= 1, dD);
% SV, November 20, 2026: I changed
% % ---- refit from rois.camera to whichever .mp4 is there (pma.rois_for_video, used by pma.run_session)
% pn = pma.rois_for_video(S.rois, 640, 480);
% ps = pma.rois_for_video(Rn, 640, hv);   % SV, November 19, 2026: I changed 556 to hv (v1.6.9: the 88-px top bar)
% chk('T18 pma.rois_for_video: info-bar ROIs refit to a camera-only video and back', ...
%     max(abs(pn{1}(:) - Rn.mp4{1}(:))) < 1e-9 && max(abs(ps{1}(:) - Rs.mp4{1}(:))) < 1e-9, '');
% to this:
% (v1.7.0: PMA_Analysis left the app with the Analyze tab, so pma.rois_for_video is no longer part of it)
%
end

% =========================================================================
function st = waitJob(statusPath)
t = tic; st = struct('state', 'queued', 'message', '');
while toc(t) < 600
    pause(2);
    try st = jsondecode(FCXD_SVv1.readJson(statusPath)); catch, end
    if any(strcmp(st.state, {'done', 'failed'})), break; end
end
end

function g = grabFrame(ffmpeg, f, dir0, tag)
png = fullfile(dir0, ['t18_frame_' tag '.png']);
system(sprintf('"%s" -v error -y -i "%s" -vf "select=eq(n\\,20)" -frames:v 1 "%s"', ffmpeg, f, png));
a = double(imread(png));
g = mean(a, 3);
end

function [err, txt] = edgeErr(g, poly)
% target edges (half-brightness crossings, pixel-centre coordinates) vs the outline's bounds
xr = [min(poly(:, 1)), max(poly(:, 1))]; yr = [min(poly(:, 2)), max(poly(:, 2))];
r = round(mean(yr)); c = round(mean(xr));
ex = crossings(g(r, :), xr); ey = crossings(g(:, c)', yr);
d = [ex - xr, ey - yr];
err = max(abs(d));
txt = sprintf('edges x %.2f-%.2f vs %.2f-%.2f, y %.2f-%.2f vs %.2f-%.2f', ex, xr, ey, yr);
end

function e = crossings(p, near)
% first and last half-maximum crossing of the bright block in profile p, looking only within
% 15 px of the outline (so the info bar or the moving "mouse" can't be mistaken for the target)
w = max(2, floor(near(1)) - 15):min(numel(p) - 1, ceil(near(2)) + 15);
lo = median(p); hi = max(p(w)); h = (lo + hi) / 2;
i = w(1) - 1 + find(p(w) >= h, 1, 'first'); k = w(1) - 1 + find(p(w) >= h, 1, 'last');
e1 = (i - 1) + (h - p(i - 1)) / (p(i) - p(i - 1));
e2 = k + (p(k) - h) / (p(k) - p(k + 1));
e = [e1 e2];
end

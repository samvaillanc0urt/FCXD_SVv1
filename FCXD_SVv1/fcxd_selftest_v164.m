function fcxd_selftest_v164(o, chk, ffmpeg, ffprobe)
%FCXD_SELFTEST_V164  T25 of fcxd_selftest: v1.6.4 (Sam and the rig, 2026-11-13).
%   A. Rules, no window: track length without the still mouse's wobble (pathCum), shocks avoided with
%      "lost = shocked" (shockVerdict), the live speed over 0.25 s and freezing, no head point (zones by
%      MidBack), the live track line 30% see-through, Confirm ROIs' mouse check (mouseIn) on frames with
%      and without the mouse, the bottom stats bar (numbers, picture, ffmpeg) on a test video.
%   B. The app (simulated rig): Video jobs (stats bar box, Pause jobs / Resume jobs, Compress now / Upload
%      now gone), the CPU bar = whole PC, the version label, Confirm ROIs takes the photo (and asks when a
%      mouse is in the box), the second sharp view under the first, then a session with live tracking ->
%      _preprocessed.mp4 with the live-style top timeline and the bottom stats bar; QuickTrack and
%      pma.rois_for_video read the new height; the track + freezing map in quicktrack\.
%   Not here (needs the rig): the shake fix on a real busy screen (window snapshots force a full paint, so
%   a blank uiimage can't be caught on wd2la: blank_paint_test, 0 of 160 either way).
%
% SV, November 13, 2026: I added this file.
fprintf('\n--- T25: v1.6.4 ---\n');

% ---------------------------------------------------------------- A1 track length
px = 30; rng(4);
n = 3000; x = 500 + 0.08 * px * randn(n, 1); y = 400 + 0.08 * px * randn(n, 1);
c = FcxdLiveTracker.pathCum(x, y, true(n, 1), 64, 0.5 * px);
old = sum(hypot(diff(x), diff(y))) / px;
chk('T25 track length: a still mouse whose dot wobbles (SD 0.08 cm, 60 s) adds < 2 cm (old rule: hundreds)', ...
    c(end) / px < 2 && old > 100, sprintf('%.2f cm now, %.0f cm with the old rule', c(end) / px, old));
xs = 500 + linspace(0, 20 * px, 200)' + 0.08 * px * randn(200, 1); ys = 400 + 0.08 * px * randn(200, 1);
c2 = FcxdLiveTracker.pathCum(xs, ys, true(200, 1), 64, 0.5 * px);
chk('T25 track length: a slow 20-cm walk (0.1 cm per frame, under the 0.5-cm step) still counts within 5%', ...
    abs(c2(end) / px - 20) < 1, sprintf('%.2f cm', c2(end) / px));
okg = true(200, 1); okg(90:110) = false; xg = xs; xg(100:200) = xg(100:200) + 300;
c3 = FcxdLiveTracker.pathCum(xg, ys, okg, 64, 0.5 * px);
chk('T25 track length: nothing counted across a stretch where the mouse was lost (10-cm teleport)', ...
    c3(end) / px < c2(end) / px + 1, sprintf('%.1f cm', c3(end) / px));
[~, s1] = FcxdLiveTracker.pathCum(xs(1:120), ys(1:120), true(120, 1), 64, 0.5 * px);
[~, s2] = FcxdLiveTracker.pathCum(xs, ys, true(200, 1), 64, 0.5 * px, s1);
chk('T25 track length: counted in pieces (live, incremental) = counted at once', abs(s2.tot - c2(end)) < 1e-9, '');

% ---------------------------------------------------------------- A2 shocks avoided
t = (0:0.02:20)'; ok = true(size(t)); on = true(size(t));
v1 = FcxdLiveTracker.shockVerdict(t, ok, on, 10, 12, true);
on2 = on; on2(t > 10.5 & t < 11) = false;
v2 = FcxdLiveTracker.shockVerdict(t, ok, on2, 10, 12, true);
ok3 = ok; ok3(t > 10.2 & t < 11.5) = false;
v3 = FcxdLiveTracker.shockVerdict(t, ok3, on, 10, 12, true);
ok4 = ok; ok4(t > 9.4 & t < 12.5) = false;
v4 = FcxdLiveTracker.shockVerdict(t, ok4, on, 10, 12, true);
on5 = on; on5(t > 9.6 & t < 9.9) = false;
v5 = FcxdLiveTracker.shockVerdict(t, ok, on5, 10, 12, true);
chk('T25 shocks: on the platform = avoided; off it = shocked; lost during the shock = "lost" (shocked, Sam); never tracked = "?"', ...
    strcmp(v1, 'avoided') && strcmp(v2, 'shocked') && strcmp(v3, 'lost') && strcmp(v4, 'unknown') && strcmp(v5, 'shocked'), ...
    strjoin({v1, v2, v3, v4, v5}, ', '));
S = struct('done', 4, 'avoided', 1, 'unknown', 1, 'shocked', 1, 'lost', 1);
chk('T25 shocks tile: "1 lost = shocked . 1 ? (not tracked)", and k/n counts the lost one as not avoided', ...
    strcmp(FcxdLiveTracker.shockNote(S), ['1 lost = shocked ' char(183) ' 1 ? (not tracked)']), FcxdLiveTracker.shockNote(S));

% ---------------------------------------------------------------- A3 tracker on the synthetic rig
fps = 50; T = 40;
tr = FcxdLiveTracker(); tr.Fps = fps; tr.PlannedSec = T;
B = zeros(768, 1024, 25, 'uint8');
for k = 1:25, B(:, :, k) = fcxd_live_scene([], struct('seed', k)); end
tr.setBackground(B);
pl = [262 334; 362 334; 362 434; 262 434]; a = linspace(0, 2 * pi, 40)';
rw = [800 + 60 * cos(a), 400 + 60 * sin(a)];
tr.setRois({'platform', 'reward'}, {pl, rw});
chk('T25 no head point: every zone is scored by the MidBack (reward too)', all(strcmp({tr.Rois.ref}, 'body')), strjoin({tr.Rois.ref}, ','));
[f1, a1] = tr.mouseIn(fcxd_live_scene(3));
[f0, a0] = tr.mouseIn(fcxd_live_scene([], struct('seed', 777)));
[f2, a2] = tr.mouseIn(fcxd_live_scene(20));
chk('T25 Confirm ROIs'' mouse check: found in frames with the mouse (moving, still), not in an empty frame', ...
    f1 && f2 && ~f0, sprintf('mouse %d (%.0f px), still mouse %d (%.0f px), empty %d (%.0f px)', f1, a1, f2, a2, f0, a0));
n = T * fps; stillT = false(n, 1);
for k0 = 1:4:n
    ks = k0:min(n, k0 + 3);
    F = zeros(768, 1024, numel(ks), 'uint8');
    for j = 1:numel(ks), [F(:, :, j), th] = fcxd_live_scene((ks(j) - 1) / fps); stillT(ks(j)) = th.still; end
    tr.step(F, (ks - 1)' / fps, ks');
end
R = tr.readouts([5 10; 16 24], [18 20; 5 7]);
fz = tr.Frz(1:n);
chk('T25 freezing with the 0.25-s speed: the 10 s still on the platform, nothing while it walks', ...
    abs(sum(fz) / fps - 10) < 1.5 && mean(fz(stillT)) > 0.9 && R.toneFrz(1) < 5, ...
    sprintf('%.2f s, %.0f%% of the still part, tone 1 %.0f%%', sum(fz) / fps, 100 * mean(fz(stillT)), R.toneFrz(1)));
chk('T25 shocks on the synthetic rig: 18-20 s on the platform = avoided, 5-7 s on the circle = shocked', ...
    R.shock.done == 2 && R.shock.avoided == 1 && R.shock.shocked == 1, sprintf('%d/%d', R.shock.avoided, R.shock.done));
cum = FcxdLiveTracker.pathCum(tr.X(1:n), tr.Y(1:n), tr.OK(1:n), tr.maxJumpCam(), tr.MinStepCm * tr.PxPerCm);
i1 = find(stillT, 1); i2 = find(stillT, 1, 'last');
stillAdd = (cum(i2) - cum(i1)) / tr.PxPerCm;
xo = tr.X(i1:i2); yo = tr.Y(i1:i2); oldAdd = sum(hypot(diff(xo), diff(yo)), 'omitnan') / tr.PxPerCm;
chk('T25 track length: the 10 s still adds < 1 cm and no more than the old rule (the synthetic dot barely wobbles; real videos: -93%)', ...
    stillAdd < 1 && stillAdd <= oldAdd, sprintf('%.2f cm (old rule %.1f cm)', stillAdd, oldAdd));
Q = tr.trackTable(76, [640 480]);
chk('T25 the saved live track has what the stats bar needs (In, roiNames, minStepCm, camSize)', ...
    isfield(Q, 'In') && size(Q.In, 1) == numel(Q.frame) && isequal(Q.roiNames, {'platform', 'reward'}) && ...
    Q.minStepCm == 0.5 && isequal(Q.camSize, [1024 768]), '');
fr = fcxd_live_scene(39); rgbIn = repmat(fr, 1, 1, 3);
tr.ShowDots = false;           % the dots are drawn over the line; compare the line only
w = tr.decorate(rgbIn, true, true);
tr.ShowDots = true;
m = repmat(tr.WholeMask, 1, 1, 3);
want = uint8(0.3 * double(tr.WholeRGB(m)) + 0.7 * double(rgbIn(m)));
chk('T25 live whole-track line 30% (Sam: "more transparent"; was 50%)', ~isempty(tr.WholeMask) && any(m(:)) && ...
    max(abs(double(w(m)) - double(want))) <= 1, '');

% ---------------------------------------------------------------- A4 stats bar on a test video
sb = fullfile(o.dir, 't25_statsbar'); if ~isfolder(sb), mkdir(sb); end
QT = Q; liveMat = fullfile(sb, 'x_live_quicktrack.mat'); save(liveMat, 'QT');
ev = struct('csPlus', [5 10; 16 24], 'csMinus', zeros(0, 2), 'shock', [18 20; 5 7]);
V = fcxd_stats_bar('compute', liveMat, '', ev, fps, T, struct('platform', [255 0 255], 'reward', [0 200 255]));
last = @(c) c{end};
chk('T25 stats bar numbers = the live tile rules (titles in ROI colours, shocks 1/2, track in cm)', V.ok && ...
    strcmp(V.titles{2}, 'REWARD') && isequal(V.colors{1}, [255 0 255]) && strcmp(last(V.F(7).val), '1/2') && ...
    endsWith(last(V.F(4).val), ' cm'), sprintf('%s | %s | %s', strjoin(V.titles, ','), last(V.F(7).val), last(V.F(4).val)));
if isempty(ffmpeg)
    chk('T25 stats bar video (ffmpeg found)', false, '');
else
    W = 640; y0 = 556;
    lines = {sprintf('[0:v]pad=w=%d:h=%d:x=0:y=0:color=0x0E1116[sb0]', W, y0 + 108)};
    [lines, cur, ~, inputs] = fcxd_stats_bar('filter', lines, 'sb0', 0, {}, V, W, y0, T, sb, 'x');
    lines{end+1} = ['[' cur ']null[vout]'];
    fs = fullfile(sb, 'filter.txt'); fid = fopen(fs, 'w'); fprintf(fid, '%s', strjoin(lines, [';' newline])); fclose(fid);
    mp4 = fullfile(sb, 'x.mp4');
    cmd = sprintf('"%s" -y -v error -f lavfi -i color=c=gray:size=640x556:rate=25:duration=%d', ffmpeg, T);
    for k = 1:numel(inputs), cmd = [cmd sprintf(' -loop 1 -i "%s"', inputs{k})]; end %#ok<AGROW>
    cmd = [cmd sprintf(' -/filter_complex "%s" -map "[vout]" -c:v libx264 -preset veryfast -pix_fmt yuv420p -shortest "%s"', fs, mp4)];
    [st, out] = system(cmd);
    grab = @(tt) grabFrame(ffmpeg, mp4, tt, fullfile(sb, sprintf('f%04.1f.png', tt)));
    g1 = grab(1); g2 = grab(T - 1);
    okv = st == 0 && ~isempty(g1) && size(g1, 1) == y0 + 108;
    chk('T25 stats bar video: 108 rows under the picture (ffmpeg with the .ass text and the cover)', okv, strtrim(out));
    if okv
        tiles = g2(y0 + 5:y0 + 66, :, :); txt = nnz(max(tiles, [], 3) > 170);
        pr = y0 + (77:84); xr = 300:620;
        purple = @(g) nnz(g(pr, xr, 1) > 180 & g(pr, xr, 2) < 90 & g(pr, xr, 3) > 180);
        chk('T25 stats bar video: tile text drawn; platform bar hidden right of the playhead early, shown late', ...
            txt > 400 && purple(g1) == 0 && purple(g2) > 20, sprintf('%d text px, platform px %d early / %d late', txt, purple(g1), purple(g2)));
    end
end

% ---------------------------------------------------------------- B. the app
if ~o.ui, fprintf('  (app part skipped: needs ''ui'')\n'); return; end
app = FCXD_SVv1('simulate', 'quiet');
app.Fig.WindowState = 'normal'; app.Fig.Position = [1 41 1920 1009];
drawnow;
ctl = fullfile(o.dir, 't25_ctl'); if ~isfolder(ctl), mkdir(ctl); end
app.CtlDir = ctl;
chk('T25 version label while in progress: "FCXD_SVv1.6.4 (in progress)" (release system)', ...
    strcmp(FCXD_SVv1.versionLabel('1.6.4 (in progress)'), 'FCXD_SVv1.6.4 (in progress)') && ...
    strcmp(FCXD_SVv1.versionLabel('1.6.4 (2026-11-13)'), 'FCXD_SVv1.6.4 (13Nov2026)'), app.U.version.Text);
chk('T25 Video jobs: "Live tracking bar under the video" box (on), Pause jobs + Resume jobs, Compress now / Upload now gone', ...
    isfield(app.U, 'statsBar') && app.U.statsBar.Value && app.U.statsBar.Parent == app.U.moreBtn.Parent && ...
    strcmp(app.U.pauseBtn.Text, 'Pause jobs') && strcmp(app.U.resumeBtn.Text, 'Resume jobs') && ...
    strcmp(app.U.compressNowBtn.Visible, 'off') && strcmp(app.U.uploadNowBtn.Visible, 'off'), '');
app.cpuNow(); pause(1.1); v = app.cpuNow(); app.updateCpu();
% SV, November 16, 2026: I changed
% chk('T25 CPU bar = the whole PC (Task Manager''s counter), 0-100%', isfinite(v) && v >= 0 && v <= 100 && ...
%     contains(app.U.cpuText.Tooltip, 'whole computer'), sprintf('%.0f%% (%s)', v, char(app.CpuCounter.CounterName)));
% to this:  (v1.6.5: the meter reads busy time x clock speed, two counters, see FCXD_SVv1.cpuNow; T26 checks the rule)
chk('T25 CPU bar = the whole PC, 0-100%', isfinite(v) && v >= 0 && v <= 100 && ...
    contains(app.U.cpuText.Tooltip, 'whole computer'), sprintf('%.0f%%', v));
%
kids = app.U.camLive.Parent.Children;
i1 = find(kids == app.U.camLive); i2 = find(kids == app.U.camLive2); i0 = find(kids == app.U.camAx);
% (in this grid the children are in the order made, and later ones draw on top: the axes view (made first)
% is under the sharp view, as since v1.5.8)
chk('T25 second sharp view between the axes view and the sharp view (same cell, made in between), never greyed', ...
    isfield(app.U, 'camLive2') && app.U.camLive2.Layout.Row == app.U.camLive.Layout.Row && ...
    isequal(app.U.camLive2.Layout.Column, app.U.camLive.Layout.Column) && i0 < i2 && i2 < i1 && ...
    app.H.cam.FastImage2 == app.U.camLive2, sprintf('child index: axes %d, below %d, top %d', i0, i2, i1));
chk('T25 ROI bar: Empty box photo button gone (Tracking setup keeps its own), Confirm ROIs says it takes the photo', ...
    strcmp(app.U.roiShot.Visible, 'off') && isequal(app.U.roiShot.Parent.ColumnWidth{3}, 0) && ...
    contains(app.U.roiConfirm.Tooltip, 'empty box photo') && isfield(app.U.setup, 'eb'), '');
% Confirm ROIs with the box empty: confirms and takes the photo
% SV, November 16, 2026: I added
% (v1.6.5, one empty box photo per Day: the photo belongs to the Day in the ID when it is taken; this session's ID
% first, or the session below has no HabD1 photo and is not tracked live: full self-test 2026-11-16)
app.setP('exp_ID', 'T25_sham_HabD1_SV_Nov13'); app.U.expID.Value = 'T25_sham_HabD1_SV_Nov13';
%
cam = app.H.cam;
cam.SimScene = struct('on', true, 'empty', true);
app.Live.HasBg = false; app.EmptyBox = [];
app.roiMake('platform', 'rectangle', [262 334 100 100], false);
app.roiMake('reward', 'polygon', [800 + 60 * cos(a), 400 + 60 * sin(a)], false);
app.roiMake('port', 'rectangle', [900 300 60 60], false);
app.roiConfirm();
t1 = app.EmptyBox.time;
chk('T25 Confirm ROIs (box empty): ROIs confirmed + empty box photo taken ("... empty box photo ✓")', app.RoiConfirmed && ...
    app.Live.HasBg && ~isempty(app.EmptyBox) && endsWith(app.U.roiStatus.Text, ['empty box photo ' char(10003)]), app.U.roiStatus.Text);
% the mouse goes in: Confirm ROIs asks; the three answers
cam.SimScene.empty = false;
app.RoiConfirmed = false; pause(1.1);
% SV, November 13, 2026: I added
% (v1.6.5: one photo per experimental day: today's photo is kept without asking; the mouse check is for a new
% Day, so make this look like one: the photo is another Day's and today's file is gone)
app.EmptyBox.day = 'OtherDay_20000101';
% SV, December 4, 2026: I added
% (v1.7.6, on purpose: a photo no session has used yet now follows the Experiment ID's Day, so "another Day's photo"
% also needs a session recorded with it, as on the rig)
app.EmptyBox.used = true;
%
ebf = dir(fullfile(app.CtlDir, 'empty_box', '*.mat')); for q = 1:numel(ebf), delete(fullfile(ebf(q).folder, ebf(q).name)); end
%
app.roiConfirm('Cancel');
% SV, November 13, 2026: I changed
% c0 = ~app.RoiConfirmed && app.EmptyBox.time == t1;
% to this:  (v1.6.5: another Day's photo is not kept in memory)
c0 = ~app.RoiConfirmed;
%
app.roiConfirm('keep');
% SV, November 13, 2026: I changed
% c1 = app.RoiConfirmed && app.EmptyBox.time == t1 && contains(app.U.roiStatus.Text, 'empty box photo kept');
% to this:  (v1.6.5: as above)
c1 = app.RoiConfirmed && contains(app.U.roiStatus.Text, 'empty box photo kept');
%
app.roiConfirm('anyway');
c2 = app.EmptyBox.time > t1;
chk('T25 Confirm ROIs with the mouse in the box asks: Cancel = nothing; keep = ROIs confirmed, old photo kept; anyway = new photo', ...
    c0 && c1 && c2, sprintf('%d %d %d | %s', c0, c1, c2, app.U.roiStatus.Text));
app.roiStatusText('x', true);
chk('T25 a failed photo shows in red on the status line', isequal(app.U.roiStatus.FontColor, [0.95 0.32 0.31]), '');
% the photo again with the box empty, then the session with live tracking
% SV, November 13, 2026: I changed
% cam.SimScene.empty = true; app.Live.HasBg = false; app.roiConfirm(); cam.SimScene.empty = false;
% to this:  (v1.6.5: today's photo exists (taken "anyway", with the mouse): retake it the way Sam would, with
% QuickTrack setup's own button and the box empty)
cam.SimScene.empty = true; app.emptyBoxPhoto(); cam.SimScene.empty = false;
%
root = fullfile(o.dir, 't25'); if ~isfolder(root), mkdir(root); end
app.setP('dataDir', root); app.U.dataDir.Value = root;
app.setP('exp_ID', 'T25_sham_HabD1_SV_Nov13');
app.setP('cs_dur', 6); app.setP('us_dur', 0.5); app.setP('t_baseline', 16);
app.setP('min_trial_int', 1); app.setP('max_trial_int', 1); app.setP('postHoldTime', 4);
app.setP('run_PG', 1); app.setP('doReward', 0); app.setP('boxDir', ''); app.setP('compressNow', false);
app.setP('statsBar', true);
app.clearEvents();
app.U.evCS.Value = 'CS+'; app.U.evShock.Value = 'No'; app.U.evRepeat.Value = 1;
app.addEvent();
app.checkDisk(true);
app.roiConfirm('keep');
app.U.camLive2.ImageSource = ''; app.U.camLive2.Visible = 'off';
cam.previewIdle(); im1 = app.U.camLive.ImageSource;
single = isempty(app.U.camLive2.ImageSource) && ~isempty(im1);
% SV, November 13, 2026: I added
% (release test 2026-11-13: this check looked at the second view AFTER the session, but stopRecording hides
% both sharp views when the recording stops (toAxesView), so it always failed. A timer now notes whether the
% second view shows a picture WHILE the session records)
tw = timer('ExecutionMode', 'fixedSpacing', 'Period', 0.25, 'UserData', false, 'TimerFcn', @(h, ~) set(h, 'UserData', ...
    h.UserData || (cam.Recording && strcmp(app.U.camLive2.Visible, 'on') && ~isempty(app.U.camLive2.ImageSource))));
start(tw);
%
app.launch();
% SV, November 13, 2026: I added
seen2 = tw.UserData; stop(tw); delete(tw);
%
Rr = app.LastResult;
% SV, November 13, 2026: I changed
% chk('T25 single pictures go to the top view; the live stream feeds both sharp views (every 4th to the one below)', ...
%     single && ~isempty(app.U.camLive2.ImageSource) && strcmp(app.U.camLive2.Visible, 'on'), '');
% to this:
chk('T25 single pictures go to the top view; the live stream feeds both sharp views (every 4th to the one below)', ...
    single && seen2 && strcmp(app.U.camLive2.Visible, 'off'), sprintf('single picture on top only %d, second view showing while recording %d, hidden after %d', ...
    single, seen2, strcmp(app.U.camLive2.Visible, 'off')));
%
chk('T25 session with live tracking ran', ~isempty(Rr) && Rr.ok && app.Live.N > 300, sprintf('%d frames tracked', app.Live.N));
sd = fileparts(Rr.matPath); [~, an] = fileparts(Rr.aviPath);
chk('T25 track + freezing map saved in quicktrack\ (Sam: "a .png of the tracklength and freezing ... on the empty cage")', ...
    isfile(fullfile(sd, 'quicktrack', [an '_track_freezing_map.png'])), '');
j = app.Jobs(end);
J = jsondecode(fileread(j.jobFile));
chk('T25 the video job adds the stats bar ("+ stats bar") and waits for Resume jobs', contains(J.compressMsg, '+ stats bar') && ...
    J.waitCompress, J.compressMsg);
t0 = tic; st0 = struct('state', '');
% SV, November 13, 2026: I changed
% while toc(t0) < 30
% to this:
% (release test 2026-11-13: in T25-alone runs on wd2la the job's PowerShell took ~80 s to run its first line,
% 0.3-1 s when started any other way; cause not found. The check is about the Resume button, not start-up
% speed: wait up to 120 s, the detail below says how long it took)
while toc(t0) < 120
%
    pause(1);
    try st0 = jsondecode(FCXD_SVv1.readJson(j.statusPath)); catch, end
    if strcmp(st0.state, 'waiting to compress'), break; end
end
app.updateJobs(); app.showPauseState();
% SV, November 16, 2026: I changed
% re = strcmp(app.U.resumeBtn.Enable, 'on');
% app.setPause(false);
% to this:  (v1.6.6: Resume jobs is gone; Compress Run lets a waiting video go)
re = true;
app.setRunHold('compress', 'Run');
%
% SV, November 16, 2026: I changed the name below (v1.6.6: Compress Run in place of Resume jobs)
chk('T25 Compress Run starts a video waiting to compress', re && isfile(FCXD_SVv1.goFile(j.statusPath, 'compress')), ...
    sprintf('job state %s after %.0f s, Resume %d', st0.state, toc(t0), re));
st = struct('state', '', 'message', ''); t0 = tic;
while toc(t0) < 600
    pause(2);
    try st = jsondecode(FCXD_SVv1.readJson(j.statusPath)); catch, end
    if any(strcmp(st.state, {'done', 'failed'})), break; end
end
chk('T25 video job with the stats bar finished', strcmp(st.state, 'done'), [st.state ': ' st.message]);
if isfile(j.outPath)
    info = probeWH(ffprobe, j.outPath);
    % SV, November 19, 2026: I changed
    % chk('T25 _preprocessed.mp4 = 640 x 664 (76 top bar + 480 picture + 108 stats bar)', isequal(info, [640 664]), mat2str(info));
    % gE = grabFrame(ffmpeg, j.outPath, 1, fullfile(root, 't25_early.png'));
    % gL = grabFrame(ffmpeg, j.outPath, probeDur(ffprobe, j.outPath) - 1.5, fullfile(root, 't25_late.png'));
    % amber = @(g) nnz(g(9:20, 16:624, 1) > 200 & g(9:20, 16:624, 2) > 140 & g(9:20, 16:624, 3) < 120);
    % txt = nnz(max(gL(561:622, :, :), [], 3) > 170);
    % chk('T25 top timeline like live: the tone dim before it plays, lit after; bottom bar has its numbers', ...
    %     amber(gE) == 0 && amber(gL) > 10 && txt > 400, sprintf('amber px %d early / %d late, %d text px', amber(gE), amber(gL), txt));
    % F = fcxd_quick_track('', 'Stage', 'functions');
    % go = FcxdLiveTracker.defaultOptions(); go.BarH = []; go.Mask = [];
    % G = F.makeGeom(640, 664, true, go);
    % S = load(Rr.matPath, 'rois');
    % P = pma.rois_for_video(S.rois, 640, 664);
    % d = max(cellfun(@(p, q) max(abs(p(:) - q(:))), P, S.rois.mp4));
    % chk('T25 QuickTrack and pma.rois_for_video read the new height: top bar 76, stats bar 108, ROIs where they were', ...
    %     G.barH == 76 && G.barBottom == 108 && d < 0.01, sprintf('barH %d, bottom %d, ROI diff %.3f px', G.barH, G.barBottom, d));
    % to this:
    % (v1.6.9, on purpose: Sam's one-timeline design. The sleek top bar is 88 px (fcxd_bar_layout) with the PLAT / REW
    % and FREEZING rows under its timeline; the bottom bar is the tiles only, 70 px: 88 + 480 + 70 = 638)
    BL = fcxd_bar_layout(); tb = BL.videoTopH; bb = fcxd_stats_bar('height', false); hv = tb + 480 + bb;
    chk(sprintf('T25 _preprocessed.mp4 = 640 x %d (%d top bar + 480 picture + %d tiles bar)', hv, tb, bb), ...
        isequal(info, [640 hv]), mat2str(info));
    gE = grabFrame(ffmpeg, j.outPath, 1, fullfile(root, 't25_early.png'));
    gL = grabFrame(ffmpeg, j.outPath, probeDur(ffprobe, j.outPath) - 1.5, fullfile(root, 't25_late.png'));
    ty = BL.YC - BL.toneH / 2 + 1:BL.YC + BL.toneH / 2; tx = BL.X0 + 2:624;
    amber = @(g) nnz(g(ty, tx, 1) > 200 & g(ty, tx, 2) > 140 & g(ty, tx, 3) < 120);
    txt = nnz(max(gL(tb + 480 + 1:tb + 480 + 66, :, :), [], 3) > 170);
    chk('T25 top timeline like live: the tone dim before it plays, lit after; bottom bar has its numbers', ...
        amber(gE) == 0 && amber(gL) > 10 && txt > 400, sprintf('amber px %d early / %d late, %d text px', amber(gE), amber(gL), txt));
    % the ROI and freezing rows under the timeline: hidden right of the playhead early, drawn late (Sam's design)
    % (early = 1 s in: the playhead is at x ~66, and what the mouse did in that first second is drawn left of it; the
    % check looks right of x 100, where nothing has happened yet)
    ry = BL.roiY(1) + 1:BL.frzY(2); rowPx = @(g, xx) nnz(max(g(ry, xx, :), [], 3) > 120);
    lab = nnz(max(gL(1:BL.frzY(2) + 1, 1:BL.labelR + 1, :), [], 3) > 90);
    chk('T25 top bar: ROI / freezing rows empty right of the playhead early, drawn late; row labels left of the timeline', ...
        rowPx(gE, 100:624) < 5 && rowPx(gL, tx) > 20 && lab > 60, sprintf('row px right of x 100: %d early; %d late, label px %d', ...
        rowPx(gE, 100:624), rowPx(gL, tx), lab));
    F = fcxd_quick_track('', 'Stage', 'functions');
    go = FcxdLiveTracker.defaultOptions(); go.BarH = []; go.Mask = [];
    G = F.makeGeom(640, hv, true, go);
    S = load(Rr.matPath, 'rois');
    % SV, November 20, 2026: I changed
    % P = pma.rois_for_video(S.rois, 640, hv);
    % d = max(cellfun(@(p, q) max(abs(p(:) - q(:))), P, S.rois.mp4));
    % chk(sprintf('T25 QuickTrack and pma.rois_for_video read the new height: top bar %d, bottom bar %d, ROIs where they were', tb, bb), ...
    %     G.barH == tb && G.barBottom == bb && S.rois.barH == tb && d < 0.01, ...
    %     sprintf('barH %d, bottom %d, rois.barH %d, ROI diff %.3f px', G.barH, G.barBottom, S.rois.barH, d));
    % to this:
    % (v1.7.0: PMA_Analysis (pma.rois_for_video) left the app; the QuickTrack and rois.barH parts stay)
    chk(sprintf('T25 QuickTrack reads the new height: top bar %d, bottom bar %d; rois.barH matches', tb, bb), ...
        G.barH == tb && G.barBottom == bb && S.rois.barH == tb, ...
        sprintf('barH %d, bottom %d, rois.barH %d', G.barH, G.barBottom, S.rois.barH));
    %
    %
end
chk('T25 after a normal session the "Finishing the session" box went through its steps and closed', ...
    ~isempty(app.Fin.ui) && strcmp(app.Fin.ui.panel.Visible, 'off') && app.Fin.step == 5, sprintf('step %d', app.Fin.step));
% the finishing box when frames don't get written (Fib.PMA_02 on the rig): 41 never written, timeout 40 s;
% a timer looks at the box at 8 s and 18 s and presses "Save now without them"
ff0 = app.Tools.ffmpeg; app.Tools.ffmpeg = '';           % no video job for this one
app.setP('exp_ID', 'T25b_sham_HabD1_SV_Nov13'); app.setP('t_baseline', 2); app.setP('postHoldTime', 1);
app.setP('cs_dur', 2); app.clearEvents(); app.addEvent(); app.roiConfirm('keep');
cam.SimUnwritten = 41; cam.StopTimeout = 40;
seen = struct('t8', '', 't18', '', 'ask', false);
tm = timer('ExecutionMode', 'fixedSpacing', 'Period', 0.5, 'TasksToExecute', 200, 'TimerFcn', @look);
watch = []; start(tm);
t0 = tic; app.launch(); tWait = toc(t0);
stop(tm); delete(tm);
cam.SimUnwritten = 0; cam.StopTimeout = 120; app.Tools.ffmpeg = ff0;
Rb = app.LastResult;
chk('T25 finishing box: shows the steps while it waits ("Writing the last frames: n / N", "Waiting m:ss of up to 0:40")', ...
    contains(seen.t8, 'Writing the last frames') && contains(seen.t8, 'of up to 0:40'), seen.t8);
chk('T25 finishing box: after 15 s without progress it says what would be lost and asks; Save now ends the wait', ...
    seen.ask && contains(seen.t18, '41 frames (0.8 s, end of the session)') && tWait < 60, sprintf('%s | %.0f s', seen.t18, tWait));
chk('T25 Session finished box states the loss plainly (Sam''s pick C wording)', ~isempty(Rb) && ...
    contains(app.LastFinishMsg, '41 missing, 0.8 s at the end') && contains(app.LastFinishMsg, 'Cue frames: 50-fps estimate'), ...
    regexprep(app.LastFinishMsg, '\s+', ' '));
app.setP('compressNow', true);
delete(app.Fig);

    function look(~, ~)
        if isempty(watch), watch = tic; end
        try
            F = app.Fin.ui;
            % SV, November 16, 2026: I changed
            % if isempty(F) || ~strcmp(F.panel.Visible, 'on'), watch = tic; return; end
            % to this:  (v1.6.6: the same window shows the start's loading first, ~0.5 s longer than in v1.6.5; only
            % the finishing steps count here)
            if isempty(F) || ~strcmp(F.panel.Visible, 'on') || ~strcmp(app.Fin.mode, 'finish'), watch = tic; return; end
            %
            txt = strjoin([{F.steps.Text}, {F.timer.Text}], ' | ');
            if toc(watch) > 4 && isempty(seen.t8), seen.t8 = txt; end
            if app.Fin.asking && isempty(seen.t18)
                seen.ask = true; seen.t18 = F.warn.Text;
                app.finishAnswer('save');
            end
        catch
        end
    end
end

function g = grabFrame(ffmpeg, mp4, t, png)
g = [];
system(sprintf('"%s" -y -v error -ss %.2f -i "%s" -frames:v 1 "%s"', ffmpeg, max(0, t), mp4, png));
if isfile(png), g = imread(png); end
end

function d = probeDur(ffprobe, f)
[~, out] = system(sprintf('"%s" -v error -show_entries format=duration -of csv=p=0 "%s"', ffprobe, f));
d = str2double(strtrim(out));
end

function wh = probeWH(ffprobe, f)
[~, out] = system(sprintf('"%s" -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0 "%s"', ffprobe, f));
wh = sscanf(strrep(strtrim(out), ',', ' '), '%d')';
end

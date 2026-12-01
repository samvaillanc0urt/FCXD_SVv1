function fcxd_selftest_v167(o, chk, ffmpeg, ffprobe) %#ok<INUSD>
%FCXD_SELFTEST_V167  T28 of fcxd_selftest: v1.6.7 (Sam, 2026-11-17).
%   A. Clear jobs: the pop-up's new "Clear finished + failed" / "Clear failed" answers.
%   B. Camera: a dash instead of MB/s with no camera; connect resets the camera driver once, then gives the first
%      error; Preview retries once, then red lamp + the error in the log. (Skipped if a real camera is found, so
%      the test never grabs or resets a camera in use.)
%   C. Browse opens the folder the field points to (or its nearest existing parent, else the Desktop).
%   D. QuickTrack setup: the top-left button is "< Back" and leaves without confirming.
%   E. Video settings pick V1: a grey line + a gear menu on the Compress and Upload steps; the Session panel's
%      video rows hidden; "Size, quality, speed..." folds out in a framed white box; gears grey while recording.
%   F. Live view log (lab-PC bug report "live view not smooth while recording"): liveStats numbers and one line
%      per recording in <CtlDir>\live_view_log.csv.
%   G. Freezing (picks L1 + I3 + "% of that time"): tracker % by platform / reward / tone / ITI, the Run tab tile
%      (lit red title while freezing) and the video's bottom bar (red title box; platform blue + reward green on
%      one strip).
%   H. Start-up window (pick S1): every step ticked with a time, the log line, startup_times.json, "Last start".
%   Pictures (looked at by eye, not part of this test): Graphics\Explainers - FCXD QuickTrack\v167_*.png.
%
% SV, November 17, 2026: I added this file (from the v1.6.7 piece checks in D:\FCXD_SVv1_selftest\v167).
fprintf('\n--- T28: v1.6.7 ---\n');
root = fullfile(o.dir, 't28'); if ~isfolder(root), mkdir(root); end
sf = dir(FCXD_SVv1.settingsFile()); sf0 = 0; if ~isempty(sf), sf0 = sf.datenum; end   % (must not change: see the end)

app = FCXD_SVv1('simulate', 'quiet');
cl = onCleanup(@() closeApp(app));
ctl = app.CtlDir;
chk('T28 the test app uses the test control folder and saves no settings', ...
    contains(ctl, 'FCXD_SVv1_ctl_test') && app.NoSave, ctl);
app.Fig.WindowState = 'normal'; app.Fig.Position = [1 41 1600 900]; drawnow;

% ---------------------------------------------------------------- A. Clear jobs
d = fullfile(root, 'clear');
    function mk(states)
        if isfolder(d), rmdir(d, 's'); end
        mkdir(d);
        app.Jobs = app.Jobs([]);
        for q = 1:numel(states)
            sp = fullfile(d, sprintf('c%d_status.json', q)); jf = fullfile(d, sprintf('c%d_job.json', q));
            fid = fopen(sp, 'w'); fprintf(fid, '%s', jsonencode(struct('state', states{q}, 'message', states{q}))); fclose(fid);
            fid = fopen(jf, 'w'); fprintf(fid, '{}'); fclose(fid);
            app.Jobs(end + 1) = struct('statusPath', sp, 'progressPath', fullfile(d, 'none.txt'), 'nFrames', 100, ...
                'prefix', sprintf('c%d_%s', q, states{q}), 'outPath', '', 'jobFile', jf);
        end
        app.updateJobs();
    end
    function s = left()
        s = strjoin(regexprep({app.Jobs.prefix}, '^c\d_', ''), ',');
    end
mk({'done', 'failed', 'done', 'failed', 'queued'});
n = app.clearJobs('Cancel');
chk('T28 Clear jobs: Cancel keeps all 5', n == 0 && numel(app.Jobs) == 5, sprintf('n %d, left %s', n, left()));
n = app.clearJobs('Clear finished');
chk('T28 Clear finished: the 2 finished go (status + job file moved to cleared\), failed + waiting stay', ...
    n == 2 && strcmp(left(), 'failed,failed,queued') && isfile(fullfile(d, 'cleared', 'c1_status.json')) ...
    && isfile(fullfile(d, 'cleared', 'c1_job.json')), sprintf('n %d, left %s', n, left()));
n = app.clearJobs('Clear failed');
chk('T28 Clear failed (no finished left): the 2 failed go, waiting stays', n == 2 && strcmp(left(), 'queued') ...
    && isfile(fullfile(d, 'cleared', 'c2_status.json')), sprintf('n %d, left %s', n, left()));
mk({'done', 'failed', 'queued', 'compressing'});
n = app.clearJobs('Clear finished + failed');
chk('T28 Clear finished + failed: finished + failed go, waiting + compressing stay', ...
    n == 2 && strcmp(left(), 'queued,compressing'), sprintf('n %d, left %s', n, left()));
mk({'done', 'failed', 'queued'});
n = app.clearJobs('Clear list');
chk('T28 the old answer "Clear list" (T22) still clears finished only', n == 1 && strcmp(left(), 'failed,queued'), ...
    sprintf('n %d, left %s', n, left()));
mk({'queued'});
n = app.clearJobs();
chk('T28 nothing to clear: 0, list unchanged', n == 0 && strcmp(left(), 'queued'), sprintf('n %d', n));
lg = strjoin(cellstr(app.U.log.Value), ' | ');
chk('T28 the log names how many finished and failed jobs were cleared', ...
    contains(lg, 'Cleared 1 finished and 1 failed job') || contains(lg, 'Cleared 0 finished and 2 failed jobs'), '');
[msg, opts] = FCXD_SVv1.clearJobsText(3, 2);
chk('T28 the pop-up (3 finished, 2 failed) offers Clear finished, Clear finished + failed, Cancel', ...
    any(strcmp(opts, 'Clear finished')) && any(strcmp(opts, 'Clear finished + failed')) && any(strcmp(opts, 'Cancel')), ...
    sprintf('%s | %s', strjoin(opts, ', '), msg));
app.Jobs = app.Jobs([]); app.updateJobs();
rmdir(d, 's');

% ---------------------------------------------------------------- B. camera
app.showCamRate();
chk('T28 simulated camera (connected): MB/s shown', endsWith(app.U.camRate.Text, 'MB/s'), app.U.camRate.Text);
realCam = false;
try
    hw = imaqhwinfo('pointgrey'); realCam = ~isempty(hw.DeviceIDs);
catch
end
if realCam
    fprintf('  (T28 camera connect checks skipped: a real camera is attached to this PC)\n');
else
    simCam = app.H.cam;
    app.H.cam = FcxdCamera(false);
    app.showCamRate();
    chk('T28 camera not connected: a dash, no MB/s number', strcmp(app.U.camRate.Text, char(8211)), app.U.camRate.Text);
    chk('T28 the MB/s tooltip says when the dash shows', contains(app.U.camRate.Tooltip, 'until the camera is connected'), '');
    haveImaq = ~isempty(ver('imaq'));
    msg = '';
    try
        app.H.cam.connect();
    catch e
        msg = e.message;
    end
    chk('T28 connect with no camera still fails with a message', ~isempty(msg), msg);
    if ~haveImaq
        chk('T28 no toolbox: the error is the first one (videoinput), not the reset''s', contains(msg, 'videoinput'), msg);
    end
    chk('T28 after a failed connect no camera object is left', ~app.H.cam.isConnected(), '');
    nb = nnz(contains(cellstr(app.U.log.Value), '  Camera: '));
    app.camAction('preview');
    lg = cellstr(app.U.log.Value); lg = lg(contains(lg, '  Camera: '));
    chk('T28 Preview with no camera: red lamp, dash, the error in the log', numel(lg) > nb ...
        && isequal(app.U.camLamp.Color, [0.9 0 0]) && strcmp(app.U.camRate.Text, char(8211)), strjoin(lg, ' | '));
    app.H.cam = simCam;
    app.camAction('preview');
    chk('T28 Preview with the (simulated) camera: green lamp, MB/s back', isequal(app.U.camLamp.Color, [0 0.8 0]) && ...
        endsWith(app.U.camRate.Text, 'MB/s'), app.U.camRate.Text);
end

% ---------------------------------------------------------------- C. Browse start folder
b = fullfile(root, 'browse'); if ~isfolder(b), mkdir(b); end
chk('T28 Browse: an existing folder opens itself', strcmp(FCXD_SVv1.browseStart(b), b), FCXD_SVv1.browseStart(b));
chk('T28 Browse: a folder not made yet opens its nearest existing parent', ...
    strcmp(FCXD_SVv1.browseStart(fullfile(b, 'not_yet', 'deeper')), b), FCXD_SVv1.browseStart(fullfile(b, 'not_yet', 'deeper')));
chk('T28 Browse: empty opens the Desktop', strcmp(FCXD_SVv1.browseStart(''), FCXD_SVv1.desktopDir()), FCXD_SVv1.browseStart(''));
chk('T28 Browse: a drive that is not there opens the Desktop', ...
    strcmp(FCXD_SVv1.browseStart('Q:\nothing\here'), FCXD_SVv1.desktopDir()), FCXD_SVv1.browseStart('Q:\nothing\here'));

% ---------------------------------------------------------------- D. QuickTrack setup Back
c0 = app.P.trk;
app.showTrackingSetup(true); drawnow;
B = app.U.setup.tabSetup;
chk('T28 QuickTrack setup: the top-left button is "< Back" (a push button)', ...
    strcmp(B.Text, [char(8249) ' Back']) && ~isprop(B, 'Value'), B.Text);
B.ButtonPushedFcn(B, []); drawnow;
chk('T28 Back leaves the setup without confirming it', strcmp(app.U.setupGrid.Visible, 'off') && ...
    strcmp(app.U.liveGrid.Visible, 'on') && isequal(app.P.trk, c0), ...
    sprintf('setup %s, live %s', char(app.U.setupGrid.Visible), char(app.U.liveGrid.Visible)));
app.showTrackingSetup(true); drawnow;
chk('T28 the setup opens again after Back', strcmp(app.U.setupGrid.Visible, 'on'), '');
app.showTrackingSetup(false); drawnow;

% ---------------------------------------------------------------- E. video settings, pick V1
U = app.U;
vg = U.videoGrid;
chk('T28 V1: the Session panel''s video rows are hidden', isequal(vg.RowHeight(3:6), {0, 0, 0, 0}) && ...
    strcmp(U.videoLook.Visible, 'off') && strcmp(U.copyRaw.Visible, 'off') && strcmp(U.moreBtn.Visible, 'off') ...
    && strcmp(U.videoLookLbl.Visible, 'off'), mat2str(cell2mat(vg.RowHeight)));
app.setP('boxDir', '');
chk('T28 V1: no Box folder: the Upload line says "Set Copy to Box first", the raw item is grey', ...
    startsWith(U.uploadSum.Text, 'Set Copy to Box first') && strcmp(U.rawItem.Enable, 'off'), U.uploadSum.Text);
app.setP('boxDir', fullfile(root, 'box')); app.setP('copyRaw', false);
chk('T28 V1: Box folder, no raw: ".mp4 + session files . raw .avi: no"', contains(U.uploadSum.Text, 'raw .avi: no') ...
    && strcmp(U.rawItem.Enable, 'on') && strcmp(U.rawItem.Checked, 'off'), U.uploadSum.Text);
U.rawItem.MenuSelectedFcn(U.rawItem, []);
chk('T28 V1: the raw item ticks it (copyRaw on, line says raw .avi (~50 GB))', app.P.copyRaw && ...
    contains(U.uploadSum.Text, 'raw .avi (~50 GB)') && strcmp(U.rawItem.Checked, 'on') && U.copyRaw.Value, U.uploadSum.Text);
U.rawItem.MenuSelectedFcn(U.rawItem, []);
chk('T28 V1: the raw item again turns it off', ~app.P.copyRaw && contains(U.uploadSum.Text, 'raw .avi: no'), U.uploadSum.Text);
it = U.lookItems(3); it.MenuSelectedFcn(it, []);
chk('T28 V1: Camera only from the gear menu: settings, line and tick', strcmpi(app.P.infoBarStyle, 'none') && ...
    ~app.P.statsBar && startsWith(U.compressSum.Text, 'Camera only') && strcmp(U.lookItems(3).Checked, 'on') && ...
    strcmp(U.lookItems(1).Checked, 'off'), U.compressSum.Text);
it = U.lookItems(1); it.MenuSelectedFcn(it, []);
chk('T28 V1: Info + tracking bars back', startsWith(U.compressSum.Text, 'Info + tracking bars') && app.P.statsBar && ...
    strcmp(U.lookItems(1).Checked, 'on'), U.compressSum.Text);
r0 = app.P.resolution;
app.setP('resolution', '800x600');
chk('T28 V1: a size change shows in the Compress line', contains(U.compressSum.Text, ['800' char(215) '600']), U.compressSum.Text);
app.setP('resolution', r0);
U.optsItem.MenuSelectedFcn(U.optsItem, []); drawnow;
s1 = U.optsPanel.Parent;
chk('T28 V1: "Size, quality, speed..." opens a framed white box under the Compress row (item ticked)', ...
    strcmp(U.videoOpts.Visible, 'on') && app.videoOptsOpen() && s1.RowHeight{3} > 80 && ...
    strcmp(U.optsPanel.BorderType, 'line') && isequal(U.optsPanel.BackgroundColor, [1 1 1]) && ...
    strcmp(U.optsItem.Checked, 'on'), sprintf('box %g px', s1.RowHeight{3}));
U.optsDone.ButtonPushedFcn(U.optsDone, []); drawnow;
chk('T28 V1: Done closes it', strcmp(U.videoOpts.Visible, 'off') && ~app.videoOptsOpen() && s1.RowHeight{3} == 0 ...
    && strcmp(U.optsItem.Checked, 'off'), '');
app.setEditing(false); drawnow;
chk('T28 V1: while recording both gears are grey', strcmp(U.compressGear.Enable, 'off') && strcmp(U.uploadGear.Enable, 'off'), '');
app.setEditing(true); drawnow;
chk('T28 V1: after recording the gears are back', strcmp(U.compressGear.Enable, 'on') && strcmp(U.uploadGear.Enable, 'on'), '');
app.setP('boxDir', '');

% ---------------------------------------------------------------- F. live view log
cam = app.H.cam;
cam.RecSec = 25; cam.ShownRec = 350;                                  % 10 s at 5/s, then 15 s at 20/s
cam.PicSec = [linspace(0, 9.99, 50)'; linspace(10, 24.99, 300)'];
cam.TrkMs = 1000; cam.TrkN = 500; cam.ShowMs = 600; cam.ShowN = 300;
S = cam.liveStats();
chk('T28 live view stats: 14/s on average, slowest 10 s = 5/s, 40% of seconds at the floor, 2 ms per frame and per picture', ...
    abs(S.mean - 14) < 1e-9 && abs(S.min10 - 5) < 0.2 && abs(S.floorPct - 40) < 0.1 && S.trkMs == 2 && S.picMs == 2, ...
    sprintf('mean %.2f, slowest 10 s %.2f, floor %.0f%%, tracker %.2f ms, picture %.2f ms (floor %d/s)', ...
    S.mean, S.min10, S.floorPct, S.trkMs, S.picMs, cam.LivePicHz));
f = fullfile(ctl, 'live_view_log.csv');
n0 = 0; if isfile(f), n0 = numel(splitlines(strtrim(fileread(f)))); end
id0 = app.P.exp_ID;
app.P.exp_ID = 'T28,live_view';
app.liveViewLog(S);
app.P.exp_ID = id0;
L = splitlines(strtrim(fileread(f)));
p = strsplit(L{end}, ',');
chk('T28 live_view_log.csv: one line more, 14 columns, the ID without its comma, the numbers', ...
    numel(L) == max(n0, 1) + 1 && numel(p) == 14 && strcmp(p{2}, 'T28 live_view') && strcmp(p{6}, '14.0') && ...
    strcmp(p{7}, '5.0') && strcmp(p{8}, '40'), L{end});
cam.RecSec = 0; cam.ShownRec = 0; cam.PicSec = zeros(0, 1); cam.TrkMs = 0; cam.TrkN = 0; cam.ShowMs = 0; cam.ShowN = 0;
S0 = cam.liveStats();
chk('T28 live view stats with no recording: NaN, no error', isnan(S0.mean) && isnan(S0.min10), '');
closeApp(app);

% ---------------------------------------------------------------- G. freezing: tracker, Run tab tile, video bar
out = fullfile(root, 'frz'); if ~isfolder(out), mkdir(out); end
Tsec = 40; fps = 50;
tr = FcxdLiveTracker([1024 768]);
Bg = zeros(768, 1024, 25, 'uint8');
for k = 1:25, Bg(:, :, k) = fcxd_live_scene([], struct('seed', k)); end
tr.setBackground(Bg);
pl = [262 334; 362 334; 362 434; 262 434]; a = linspace(0, 2 * pi, 40)';
rw = [800 + 60 * cos(a), 400 + 60 * sin(a)];
tr.setRois({'platform', 'reward'}, {pl, rw});
n = Tsec * fps;
for k0 = 1:4:n
    ks = k0:min(n, k0 + 3);
    F = zeros(768, 1024, numel(ks), 'uint8');
    for j = 1:numel(ks), F(:, :, j) = fcxd_live_scene((ks(j) - 1) / fps); end
    tr.step(F, (ks - 1)' / fps, ks');
end
tones = [5 10; 16 24];
R = tr.readouts(tones);
t = tr.T(1:n); dt = [0; min(diff(t), 0.2)]; dt(dt < 0) = 0;            % independent sums from the per-frame flags
fz = tr.Frz(1:n); inP = tr.In(1:n, 1); inR = tr.In(1:n, 2);
tn = (t >= 5 & t <= 10) | (t >= 16 & t <= 24);
eP = 100 * sum(dt(inP & fz)) / sum(dt(inP));
eT = 100 * sum(dt(tn & fz)) / sum(dt(tn)); eI = 100 * sum(dt(~tn & fz)) / sum(dt(~tn));
chk('T28 freezing: platform % = % of the time on the platform spent freezing (= summed from the frames)', ...
    abs(R.frzInRoi(1) - eP) < 1e-6 && R.frzInRoi(1) > 60, sprintf('%.1f%% (on the platform %.1f s)', R.frzInRoi(1), sum(dt(inP))));
chk('T28 freezing: tone % high (the still part is in the second tone), ITI % low', abs(R.frzTonePct - eT) < 1e-6 && ...
    abs(R.frzItiPct - eI) < 1e-6 && R.frzTonePct > 50 && R.frzItiPct < 15, sprintf('tone %.1f%%, ITI %.1f%%', R.frzTonePct, R.frzItiPct));
chk('T28 freezing: reward % = of the time in the reward zone (moving there: low)', isfinite(R.frzInRoi(2)) && R.frzInRoi(2) < 10, ...
    sprintf('%.1f%% of %.1f s', R.frzInRoi(2), sum(dt(inR))));
R0 = FcxdLiveTracker([1024 768]); R0.setRois({'platform', 'reward'}, {pl, rw}); R0 = R0.readouts(tones);
chk('T28 freezing: before any frame NaN (shown as a dash)', all(isnan(R0.frzInRoi)) && isnan(R0.frzTonePct) && isnan(R0.frzItiPct), '');

app = FCXD_SVv1('simulate', 'quiet');
cl2 = onCleanup(@() closeApp(app));
app.Fig.WindowState = 'normal'; app.Fig.Position = [1 41 1600 900]; drawnow;
app.U.midTabs.SelectedTab = app.U.liveTab; drawnow;
app.Live = tr; app.LiveTones = tones; app.LiveShocks = zeros(0, 2);
app.updateTiles(true); drawnow;
T6 = app.U.tiles(6);
chk('T28 Run tab tile: "Plat N% . Rew N%" (names in the ROI colours) and "Tone N% . ITI N%"', ...
    contains(T6.sub.Text, '>Plat</span>') && contains(T6.sub.Text, '>Rew</span>') && startsWith(T6.sub2.Text, 'Tone ') && ...
    contains(T6.sub2.Text, 'ITI '), sprintf('%s | %s', regexprep(T6.sub.Text, '<[^>]*>', ''), T6.sub2.Text));
chk('T28 Run tab tile: not freezing at the end, so the title is grey', isequal(T6.title.FontColor, fcxd_palette().muted / 255), '');
app.showFreezingNow(true); drawnow;
chk('T28 Run tab tile: freezing lights the title (white on red)', isequal(T6.title.FontColor, [1 1 1]) && ...
    isequal(T6.title.BackgroundColor, fcxd_palette().shock / 255), '');
closeApp(app);

QT = tr.trackTable(76, [640 480]); liveMat = fullfile(out, 'x_live_quicktrack.mat'); save(liveMat, 'QT');
ev = struct('csPlus', tones, 'csMinus', zeros(0, 2), 'shock', [18 20]);
V = fcxd_stats_bar('compute', liveMat, '', ev, fps, Tsec, struct('platform', [86 168 255], 'reward', [64 214 142]));
i20 = find(V.t >= 20, 1); i35 = find(V.t >= 35, 1);
chk('T28 video bar: the same two lines, ROI names in colour, title lit only while freezing', V.ok && ...
    contains(V.F(6).sub{end}, 'Plat') && contains(V.F(6).sub{end}, '{\c&H') && startsWith(V.F(6).sub2{end}, 'Tone ') && ...
    V.frzNow(i20) && ~V.frzNow(i35), sprintf('%s | %s', regexprep(V.F(6).sub{end}, '\{[^}]*\}', ''), V.F(6).sub2{end}));
pcs = regexp(regexprep(V.F(6).sub{end}, '\{[^}]*\}', ''), '(\d+)%', 'tokens');
chk('T28 video bar = the Run tab''s numbers at the end (platform %)', ~isempty(pcs) && ...
    abs(str2double(pcs{1}{1}) - round(R.frzInRoi(1))) <= 1, sprintf('%s vs %.0f', pcs{1}{1}, R.frzInRoi(1)));
if isempty(ffmpeg)
    fprintf('  (T28 video bar render skipped: no ffmpeg)\n');
else
    W = 640; y0 = 556;
    lines = {sprintf('[0:v]pad=w=%d:h=%d:x=0:y=0:color=0x0E1116[sb0]', W, y0 + 108)};
    [lines, cur, ~, inputs] = fcxd_stats_bar('filter', lines, 'sb0', 0, {}, V, W, y0, Tsec, out, 'x');
    lines{end+1} = ['[' cur ']null[vout]'];
    fs = fullfile(out, 'filter.txt'); fid = fopen(fs, 'w'); fprintf(fid, '%s', strjoin(lines, [';' newline])); fclose(fid);
    mp4 = fullfile(out, 'x.mp4');
    cmd = sprintf('"%s" -y -v error -f lavfi -i color=c=gray:size=640x556:rate=25:duration=%d', ffmpeg, Tsec);
    for k = 1:numel(inputs), cmd = [cmd sprintf(' -loop 1 -i "%s"', inputs{k})]; end %#ok<AGROW>
    cmd = [cmd sprintf(' -/filter_complex "%s" -map "[vout]" -c:v libx264 -preset veryfast -pix_fmt yuv420p -shortest "%s"', fs, mp4)];
    [st, o2] = system(cmd);
    chk('T28 video bar renders (ffmpeg + subtitles)', st == 0 && isfile(mp4), strtrim(o2));
    g = cell(1, 2); tt = [20 35];
    for k = 1:2
        png = fullfile(out, sprintf('bar_%02d.png', tt(k)));
        system(sprintf('"%s" -y -v error -ss %.2f -i "%s" -frames:v 1 -vf crop=640:108:0:%d "%s"', ffmpeg, tt(k), mp4, y0, png));
        g{k} = imread(png);
    end
    x6 = round(4 + 5 * ((640 - 8 - 18) / 7 + 3)); xr = x6 + (1:60); yr = 6:16;
    red = @(im) nnz(im(yr, xr, 1) > 170 & im(yr, xr, 2) < 110 & im(yr, xr, 3) < 110);
    chk('T28 video bar: a red title box at 20 s (freezing), none at 35 s', red(g{1}) > 40 && red(g{2}) == 0, ...
        sprintf('%d / %d red px', red(g{1}), red(g{2})));
    pr = 77:84; xs = 300:620;
    grn = @(im) nnz(im(pr, xs, 2) > 170 & im(pr, xs, 1) < 120 & im(pr, xs, 3) < 180);
    blu = @(im) nnz(im(pr, xs, 3) > 200 & im(pr, xs, 1) < 130 & im(pr, xs, 2) < 200);
    chk('T28 video bar: platform (blue) and reward (green) share one strip; reward shows once the mouse was there', ...
        grn(g{2}) > 20 && grn(g{1}) == 0 && blu(g{2}) > 20, sprintf('green %d at 20 s, %d at 35 s; blue %d', grn(g{1}), grn(g{2}), blu(g{2})));
end

% ---------------------------------------------------------------- H. start-up window, pick S1
jf = fullfile(ctl, 'startup_times.json');
if isfile(jf), movefile(jf, [jf '.before_t28']); end
app = FCXD_SVv1('simulate', 'quiet');
chk('T28 a test app (quiet) opens no start-up window', isempty(app.Boot.fig), '');
closeApp(app);
t0 = tic;
app = FCXD_SVv1('simulate', 'quiet', 'bootwin', 'bootkeep');
tot = toc(t0);
Bw = app.Boot;
ok = isfield(Bw, 'fig') && ~isempty(Bw.fig) && isvalid(Bw.fig);
chk('T28 start-up window: there, every step ticked with a time', ok && all(strcmp({Bw.icons.Text}, char(10003))) && ...
    all(isfinite(Bw.sec)), mat2str(round(Bw.sec, 1)));
chk('T28 start-up window: "Ready in N s" and "First start of this version here"', ok && startsWith(Bw.sum1.Text, 'Ready in') && ...
    contains(Bw.sum2.Text, 'First start'), sprintf('%s | %s', Bw.sum1.Text, Bw.sum2.Text));
lg = cellstr(app.U.log.Value); ls = lg(contains(lg, 'Start-up: '));
% SV, November 21, 2026: I changed
% chk('T28 the log has the start-up line with each step', ~isempty(ls) && contains(ls{end}, 'building the window') && ...
%     contains(ls{end}, 'connecting the control arduino'), strjoin(ls, ' | '));
% to this:  (v1.7.3: the log is newest-first, so the latest start-up line is the first)
chk('T28 the log has the start-up line with each step', ~isempty(ls) && contains(ls{1}, 'building the window') && ...
    contains(ls{1}, 'connecting the control arduino'), strjoin(ls, ' | '));
%
okJ = isfile(jf); S = struct('total', NaN, 'sec', []);
if okJ, S = jsondecode(fileread(jf)); end
chk('T28 startup_times.json: the total and 7 step times', okJ && abs(S.total - tot) < 5 && numel(S.sec) == 7, ...
    sprintf('total %.1f s (measured %.1f s)', S.total, tot));
if ok, delete(Bw.fig); end
closeApp(app);
app = FCXD_SVv1('simulate', 'quiet', 'bootwin', 'bootkeep');
Bw = app.Boot;
chk('T28 the next start shows "Last start: N s (... took longest)"', startsWith(Bw.sum2.Text, 'Last start:') && ...
    contains(Bw.sum2.Text, 'took longest'), Bw.sum2.Text);
if isvalid(Bw.fig), delete(Bw.fig); end
closeApp(app);
if isfile(jf), delete(jf); end
if isfile([jf '.before_t28']), movefile([jf '.before_t28'], jf); end

sf = dir(FCXD_SVv1.settingsFile()); sf1 = 0; if ~isempty(sf), sf1 = sf.datenum; end
chk('T28 the real settings file was not written', sf1 == sf0, sprintf('%s -> %s', datestr(sf0), datestr(sf1)));
end

function closeApp(app)
try
    if isprop(app, 'Boot') && isfield(app.Boot, 'fig') && ~isempty(app.Boot.fig) && isvalid(app.Boot.fig)
        delete(app.Boot.fig);
    end
catch
end
try app.Quiet = true; delete(app.Fig); catch, end
end

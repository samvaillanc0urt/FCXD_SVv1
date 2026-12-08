function fcxd_selftest_v173(o, chk)
% SV, November 21, 2026: I added this file (v1.7.3, T34).
% Sam's version naming, asked "Should the main app's title show "FCXD_SVv1.7.2", matching the Plot add-on's
% "FCXD_Plot_SVv1.0.0"?": "sure". The version is joined to the name: FCXD_SVv1.7.3, never "FCXD_SVv1 1.7.3".
fprintf('\n--- T34: v1.7.3 (the version joined to the name: FCXD_SVv1.7.3) ---\n');
num = regexp(FCXD_SVv1.VERSION, '^[\d.]+', 'match', 'once');
chk('T34 versionName: ''1.7.3 (2026-11-21)'' -> FCXD_SVv1.7.3, the in-progress form too, this build''s own', ...
    strcmp(FCXD_SVv1.versionName('1.7.3 (2026-11-21)'), 'FCXD_SVv1.7.3') && ...
    strcmp(FCXD_SVv1.versionName('1.7.3 (in progress)'), 'FCXD_SVv1.7.3') && ...
    strcmp(FCXD_SVv1.versionName(), ['FCXD_SVv' num]), FCXD_SVv1.versionName());
chk('T34 the Session panel label keeps its form: FCXD_SVv1.7.3 (21Nov2026)', ...
    strcmp(FCXD_SVv1.versionLabel('1.7.3 (2026-11-21)'), 'FCXD_SVv1.7.3 (21Nov2026)'), FCXD_SVv1.versionLabel('1.7.3 (2026-11-21)'));

% ---------------------------------------------------------------- B. one og_large_vids for all experiments
% Sam: "one og_large_vids folder for all my experiments, and within that a folder for the experiment with suffix
% "_og_large_vids" which has them all in folders seperated by the day"; "on box and on the videos recorded to the
% computers drive"
lv = FCXD_SVv1.largeVidDir('C:\Users\me\Data\09-11-2026_Fiber.PMA', 'sham_TrainD1');
lv2 = FCXD_SVv1.largeVidDir('C:\Users\me\Data\09-11-2026_Fiber.PMA\', 'TrainD1');
lvb = FCXD_SVv1.largeVidDir('X:\Box\LabData\09-11-2026_Fiber.PMA', 'Retr');
chk('T34 largeVidDir: <folder holding the experiment>\og_large_vids\<experiment>_og_large_vids\<Day> (dots kept, trailing \ ok, Box the same)', ...
    strcmp(lv, 'C:\Users\me\Data\og_large_vids\09-11-2026_Fiber.PMA_og_large_vids\sham_TrainD1') && ...
    strcmp(lv2, 'C:\Users\me\Data\og_large_vids\09-11-2026_Fiber.PMA_og_large_vids\TrainD1') && ...
    strcmp(lvb, 'X:\Box\LabData\og_large_vids\09-11-2026_Fiber.PMA_og_large_vids\Retr'), lv);
% sessionFiles looks in the new place first, then og_raw_vids (v1.6.9-v1.7.2), then the day's og_large_vids
base = fullfile(o.dir, 't34_layout'); ex = fullfile(base, 'T34exp');
id = 'T34_sham_TrainD1_SV_Nov21'; sd = fullfile(ex, 'sham_TrainD1', id);
mkdir(sd);
exp_ID = id; ts = struct('camera_on', 0); session_info = struct('frames_logged', 10); %#ok<NASGU>
save(fullfile(sd, [id '_2026-11-21_10-00-00.mat']), 'exp_ID', 'ts', 'session_info');
avi = [id '_camera_2026-11-21_10-00-00.avi'];
places = {FCXD_SVv1.largeVidDir(ex, 'sham_TrainD1'), fullfile(ex, FCXD_SVv1.RawDir), fullfile(ex, 'sham_TrainD1', FCXD_SVv1.OldRawDir)};
got = cell(1, 3);
for q = 3:-1:1                                   % oldest place first, then a newer one each round: the newest must win
    if ~isfolder(places{q}), mkdir(places{q}); end
    fid = fopen(fullfile(places{q}, avi), 'w'); fwrite(fid, uint8(q)); fclose(fid);
    [R, ~, why] = FCXD_SVv1.sessionFiles(sd);
    got{q} = fileparts(R.aviPath);
end
chk('T34 a session''s raw .avi is found in og_large_vids\<exp>_og_large_vids\<Day> first, then og_raw_vids, then the day''s og_large_vids', ...
    isempty(why) && strcmp(got{1}, places{1}) && strcmp(got{2}, places{2}) && strcmp(got{3}, places{3}), strjoin(got, ' | '));
for q = 1:3, delete(fullfile(places{q}, avi)); end
fid = fopen(fullfile(sd, [id '_camera_2026-11-21_10-00-00_preprocessed.mp4']), 'w'); fwrite(fid, 1); fclose(fid);
[R, ~, why] = FCXD_SVv1.sessionFiles(sd);
chk('T34 only the .mp4 here: the raw .avi is expected in the new og_large_vids place (where the job would put it)', ...
    isempty(why) && strcmp(fileparts(R.aviPath), places{1}), R.aviPath);
% Change Experiment ID: a raw .avi in the new place is renamed, and moves to the new ID's Day folder there
fid = fopen(fullfile(places{1}, avi), 'w'); fwrite(fid, 1); fclose(fid);
nw = 'T34_sham_TrainD2_SV_Nov21';
PL = fcxd_reid_session('plan', sd, nw, struct('boxDir', '', 'ffmpeg', ''));
want = fullfile(FCXD_SVv1.largeVidDir(ex, 'sham_TrainD2'), [nw '_camera_2026-11-21_10-00-00.avi']);
hasTo = any(strcmp({PL.ops.to}, want));
chk('T34 Change Experiment ID plans the raw .avi in og_large_vids: renamed, moved to the new Day (TrainD1 -> TrainD2)', ...
    PL.ok && hasTo, strjoin(PL.blockers, ' '));
if PL.ok
    PL2 = fcxd_reid_session('apply', PL);
    chk('T34 ... and applies it: the .avi is in og_large_vids\T34exp_og_large_vids\sham_TrainD2 under the new ID', ...
        isfield(PL2, 'ok') && PL2.ok && isfile(want) && ~isfile(fullfile(places{1}, avi)), want);
end
if ~o.ui, return; end
app = FCXD_SVv1('simulate', 'quiet', 'bootwin', 'bootkeep');
cl = onCleanup(@() closeApp(app));
want = ['FCXD_SVv' num];
lb = {};
try
    lb = arrayfun(@(l) char(l.Text), findall(app.Boot.fig, 'Type', 'uilabel'), 'UniformOutput', false);
catch
end
chk('T34 window title: FCXD_SVv1.<x.y> - Fear Conditioning + Reward (no space before the version)', ...
    startsWith(app.Fig.Name, [want ' - Fear Conditioning + Reward']), app.Fig.Name);
chk('T34 start-up window: the big name line is FCXD_SVv1.<x.y> (was "FCXD_SVv1 1.7.2")', ...
    any(strcmp(lb, want)) && ~any(startsWith(lb, 'FCXD_SVv1 1.')), strjoin(lb(startsWith(lb, 'FCXD_SV')), ' | '));
chk('T34 the Session panel label shows the same name with its date', startsWith(app.U.version.Text, want), app.U.version.Text);

% ---------------------------------------------------------------- C. Re-track bigger, Video jobs smaller
% Sam: "can you make the video jobs window smaller and the rerun quicktrack window bigger?"
rh = app.U.rightCol.RowHeight;
% SV, December 4, 2026: I changed
% chk('T34 Re-track starts at 400 px (was 196); Video jobs takes the rest', FCXD_SVv1.layoutDefaults().retrack == 400 && ...
%     rh{5} == 400 && strcmp(rh{3}, '1x'), sprintf('%g', rh{5}));
% to this:  (v1.7.6, Sam: "make the retrack window half the size, and give that area with the video jobs": 200 px)
chk('T34 Re-track starts at its default (200 px since v1.7.6, was 400); Video jobs takes the rest', ...
    FCXD_SVv1.layoutDefaults().retrack == 200 && rh{5} == 200 && strcmp(rh{3}, '1x'), sprintf('%g', rh{5}));
%
L0 = app.P.layout;
app.P.layout = rmfield(app.P.layout, intersect(fieldnames(app.P.layout), {'retrackV173'}));
app.P.layout.retrack = 196;                       % a height saved by v1.7.1 / v1.7.2
app.applyLayout(); a1 = app.U.rightCol.RowHeight{5};
app.setLayout('retrack', 250); app.applyLayout(); a2 = app.U.rightCol.RowHeight{5};
% SV, December 4, 2026: I changed
% chk('T34 a Re-track height saved before v1.7.3 is replaced by the new default once; a later drag is kept', ...
%     a1 == 400 && a2 == 250 && isfield(app.P.layout, 'retrackV173'), sprintf('%g then %g', a1, a2));
% to this:  (v1.7.6: the default is 200 now; + the v1.7.6 mark: a 400 saved before v1.7.6 becomes 200 once)
chk('T34 a Re-track height saved before v1.7.3 is replaced by the new default once; a later drag is kept', ...
    a1 == FCXD_SVv1.layoutDefaults().retrack && a2 == 250 && isfield(app.P.layout, 'retrackV173'), sprintf('%g then %g', a1, a2));
app.P.layout = rmfield(app.P.layout, intersect(fieldnames(app.P.layout), {'retrackV176'}));
app.P.layout.retrack = 400;                       % the height v1.7.3-v1.7.5 saved
app.applyLayout(); b1 = app.U.rightCol.RowHeight{5};
app.setLayout('retrack', 260); app.applyLayout(); b2 = app.U.rightCol.RowHeight{5};
chk('T34 v1.7.6: a 400-px Re-track saved before v1.7.6 becomes 200 once; a later drag is kept', ...
    b1 == 200 && b2 == 260 && isfield(app.P.layout, 'retrackV176'), sprintf('%g then %g', b1, b2));
%
app.P.layout = L0; app.applyLayout();

% ---------------------------------------------------------------- D. Run smaller, the newest log line on top
% Sam: "you can make the run dialogue box smaller to accomodate background jobs. just make the most recent event always
% populate at the top"
chk('T34 Run starts at 190 px (was 290), so Video jobs gets the room', FCXD_SVv1.layoutDefaults().run == 190 && ...
    app.U.rightCol.RowHeight{1} == 190, sprintf('%g', app.U.rightCol.RowHeight{1}));
app.logMsg('T34 first line'); app.logMsg('T34 second line');
v = cellstr(app.U.log.Value);
chk('T34 the run log is newest-first: the latest event is the top line', contains(v{1}, 'T34 second line') && ...
    contains(v{2}, 'T34 first line'), strjoin(v(1:min(2, end)), ' | '));
% SV, December 4, 2026: I changed
% for k = 1:260, app.logMsg(sprintf('T34 filler %d', k)); end
% v = cellstr(app.U.log.Value);
% chk('T34 the log keeps the newest 201 lines (the oldest drop off the bottom)', numel(v) == 201 && ...
%     contains(v{1}, 'filler 260') && contains(v{end}, 'filler 60'), sprintf('%d lines, last "%s"', numel(v), v{end}));
% to this:  (v1.7.6, Sam: "all the events since the start of the app ... with time stamps": the box keeps LOG_KEEP
% (1,000) lines and every line also goes to the log file)
nk = FCXD_SVv1.LOG_KEEP;
for k = 1:nk + 59, app.logMsg(sprintf('T34 filler %d', k)); end
v = cellstr(app.U.log.Value);
chk('T34 the log keeps the newest 1,000 lines (the oldest drop off the bottom)', numel(v) == nk && ...
    contains(v{1}, sprintf('filler %d', nk + 59)) && contains(v{end}, 'filler 60'), sprintf('%d lines, last "%s"', numel(v), v{end}));
lf = ''; if isfile(app.LogFile), lf = fileread(app.LogFile); end
chk('T34 v1.7.6: the log file keeps every line since start-up, with the date and time (Full log)', ...
    contains(lf, 'T34 first line') && contains(lf, 'filler 1') && contains(lf, sprintf('filler %d', nk + 59)) && ...
    ~isempty(regexp(lf, '\d{4}-\d{2}-\d{2}  \d{2}:\d{2}:\d{2}  T34 first line', 'once')), app.LogFile);
%

% ---------------------------------------------------------------- E. Re-track Watch in the Run tab
% Sam: "i want to see these videos being tracked at faster speed in the live view tab ... a stop button so i can adjust
% the tracking settings and run it again"; segments; layout A. On a copy of T30's recorded session (and its raw .avi).
src = fullfile(o.dir, 't30_exp');
if ~isfolder(src)
    fprintf('  (T34 Watch skipped: needs T30''s session in %s; run T30 first)\n', src);
    return;
end
wx = fullfile(o.dir, 't34_watch');
if isfolder(wx), rmdir(wx, 's'); end
copyfile(src, wx);
lvS = FCXD_SVv1.largeVidDir(src); lvW = FCXD_SVv1.largeVidDir(wx);
if isfolder(lvS), copyfile(lvS, lvW); end
sd = fullfile(wx, 'sham_TrainD1', 'T30_sham_TrainD1_SV_Nov19');
rig0 = app.P.trk; rigL = app.Live; rigEx = app.P.trkExclude;
app.watchStart(sd);
W = app.Watch;
pause(1);
im = app.U.camLive.ImageSource;
okOpen = app.watchOn() && app.Live == W.L && app.U.liveGrid.RowHeight{3} > 100 && strcmp(app.U.watch.grid.Visible, 'on') && ...
    ~isempty(app.H.cam.Badge) && strcmp(app.U.camLive.Visible, 'on') && size(im, 1) > 100 && mean(double(im(:))) > 20;
% (2026-11-21: the first version had the camera view empty: Watch called the camera's private showFrame and the error
% was swallowed. The picture itself is checked now)
chk('T34 Watch opens in the Run tab: the strip under the video, the watched tracker in the view, WATCHING label, playing', ...
    okOpen, sprintf('%s, %d frames', W.C.source, W.nFrames()));
t0 = tic; while W.Next <= W.nFrames() && toc(t0) < 120, pause(0.2); end
n = W.nFrames();
chk('T34 Watch plays to the end at Max (faster than live), the tiles and the strip follow it', W.Next > n && ~W.Playing && ...
    W.L.N == n && contains(app.U.watch.status.Text, 'Save track') && strcmp(app.U.watch.save.Enable, 'on'), ...
    sprintf('%d of %d frames in %.0f s (%.1fx live), "%s"', W.Next - 1, n, toc(t0), n / W.C.LIVE_FPS / max(toc(t0), eps), app.U.watch.status.Text));
W.seek(100); t1 = tic; while ~isnan(W.SeekTo) && toc(t1) < 20, pause(0.1); end
chk('T34 a click on the timeline (frame 100): back there, the playhead and the not-tracked shade follow', ...
    W.Cur == 100 && W.Next == 101 && abs(app.U.watch.head.XData(1) - 100) < 1 && abs(app.U.watch.dim.XData(1) - 100.5) < 1, ...
    sprintf('on screen %d, next %d', W.Cur, W.Next));
% Settings from here: Tracking setup on the frame, a preview tracker, the segment's settings; the rig's untouched
app.watchSettingsFrom();
inSetup = app.setupVisible() && app.watchSetupOn() && app.Live ~= W.L && app.NoSave;
v0 = app.P.trk.MinArea;
app.trkSlider('MinArea', round(1.5 * v0));
app.showTrackingSetup(false);
okBack = ~app.watchSetupOn() && app.Live == W.L && isequal(app.P.trk, rig0) && isequal(app.P.trkExclude, rigEx) && ...
    size(W.Seg, 1) == 2 && W.Seg(2, 1) == 100 && W.Settings{2}.MinArea == round(1.5 * v0) && W.Next == 100;
chk('T34 Settings from here: setup on the watched frame (preview tracker), a new segment from frame 100; the rig''s settings unchanged', ...
    inSetup && okBack, sprintf('setup %d, segments %s, rig settings same %d', inSetup, mat2str(W.Seg), isequal(app.P.trk, rig0)));
% Launch refused while Watch is open
r0 = app.LastResult; app.launch();
chk('T34 Launch is refused while Watch is open (nothing starts)', ~app.Running && isequal(app.LastResult, r0), '');
W.play(); t2 = tic; while W.Next <= n && toc(t2) < 120, pause(0.2); end
app.watchSave();
q = dir(fullfile(sd, 'QuickTrack', '*_live_quicktrack.mat')); Q = load(fullfile(q(1).folder, q(1).name));
od = dir(fullfile(sd, 'QuickTrack', 'outdated', 'before re-track *'));
chk('T34 Save track: the session''s QuickTrack replaced (how = watch, 2 segments, both settings), the old files in outdated\', ...
    W.Saved && strcmp(Q.QT.retrack.how, 'watch') && size(Q.QT.retrack.segments, 1) == 2 && numel(Q.QT.retrack.settingsList) == 2 ...
    && ~isempty(od) && strcmp(app.U.watch.discard.Text, 'Close'), sprintf('%d outdated folder(s)', numel(od)));
app.watchClose(false);
chk('T34 Close: the strip goes, the rig''s tracker, settings and the label are back', ~app.watchOn() && app.Live == rigL && ...
    app.U.liveGrid.RowHeight{3} == 0 && strcmp(app.U.watch.grid.Visible, 'off') && isequal(app.P.trk, rig0), '');
end

function closeApp(app)
try
    try delete(app.Boot.fig); catch, end
    app.onClose();
catch
end
end

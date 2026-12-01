function fcxd_selftest_v160(o, chk)
%FCXD_SELFTEST_V160  T21 of fcxd_selftest: live tracking (v1.6.0, Sam 2026-11-12/13).
%   A. FcxdLiveTracker on the synthetic rig (fcxd_live_scene: a dark mouse on a known path): found %,
%      MidBack error, ROI time, track length, freezing (still 10 s on the platform), freezing per tone and
%      by ROI, the exclusion brush (a blinking wall patch), speed per frame.
%   B. The app (simulated camera showing the synthetic rig): Session top row (Setup check, Help & pins,
%      version), Empty box photo -> background, the Setup screen (sliders, brush, area, calibration, Test),
%      a session with live tracking: tiles, start box line, live files, session_info.live_tracking,
%      rois.px2cm, the exclusion mask .png, "Whole track" (freezing-map style), the legend label.
%   Pictures of the Setup and Run views go to o.dir (for a look; not checked).
%
% SV, November 13, 2026: I added this file.
fprintf('\n--- T21: live tracking (v1.6.0) ---\n');

% ---------------------------------------------------------------- A. tracker
fps = 50; T = 40;
tr = FcxdLiveTracker();
tr.Fps = fps; tr.PlannedSec = T;
B = zeros(768, 1024, 25, 'uint8');
for k = 1:25, B(:, :, k) = fcxd_live_scene([], struct('seed', k)); end
tr.setBackground(B);
pl = [262 334; 362 334; 362 434; 262 434]; a = linspace(0, 2 * pi, 40)';
rw = [800 + 60 * cos(a), 400 + 60 * sin(a)];
tr.setRois({'platform', 'reward'}, {pl, rw});
fr = fcxd_live_scene(0.5, struct('seed', 999));
tr.step(fr, 0, 0, true); wb1 = wallBlob(tr);
[X, Y] = meshgrid(1:1024, 1:768);
tr.setExclude((X - 950) .^ 2 + (Y - 100) .^ 2 < 45 ^ 2);
tr.reset(); tr.step(fr, 0, 0, true); wb2 = wallBlob(tr);
chk('T21 brush: a blinking wall patch shows as "mouse" pixels without it, none with it', wb1 > 1000 && wb2 == 0, ...
    sprintf('%d px / %d px', wb1, wb2));
tr.reset();
n = T * fps; truthXY = NaN(n, 2); stillT = false(n, 1); tt = 0;
for k0 = 1:4:n
    ks = k0:min(n, k0 + 3);
    F = zeros(768, 1024, numel(ks), 'uint8');
    for j = 1:numel(ks)
        [F(:, :, j), th] = fcxd_live_scene((ks(j) - 1) / fps);
        truthXY(ks(j), :) = th.xy; stillT(ks(j)) = th.still;
    end
    t1 = tic; tr.step(F, (ks - 1)' / fps, ks'); tt = tt + toc(t1);
end
R = tr.readouts([5 10; 16 24]);
err = hypot(tr.X(1:n) - truthXY(:, 1), tr.Y(1:n) - truthXY(:, 2));
chk('T21 tracker: mouse found in every frame, MidBack within 0.5 cm (median), fast enough for 50 frames/s', ...
    R.pctFound > 99 && median(err, 'omitnan') < 0.5 * tr.PxPerCm && 1000 * tt / n < 15, ...
    sprintf('found %.1f%%, median %.1f px, %.1f ms/frame', R.pctFound, median(err, 'omitnan'), 1000 * tt / n));
inPl = inpolygon(truthXY(:, 1), truthXY(:, 2), pl(:, 1), pl(:, 2));
L = sum(hypot(diff(truthXY(:, 1)), diff(truthXY(:, 2)))) / tr.PxPerCm / 100;
chk('T21 tracker: platform time within 0.5 s, track length within 5%', abs(R.roi(1).sec - sum(inPl) / fps) < 0.5 && ...
    abs(R.trackM - L) / L < 0.05, sprintf('platform %.2f vs %.2f s, track %.2f vs %.2f m', R.roi(1).sec, sum(inPl) / fps, R.trackM, L));
fz = tr.Frz(1:n);
chk('T21 tracker: freezing = the 10 s still on the platform (pma centroid rule), per tone, by ROI', ...
    abs(sum(fz) / fps - 10) < 1.5 && mean(fz(stillT)) > 0.9 && R.toneFrz(1) < 5 && R.toneFrz(2) > 95 && R.frzWhere(1) > 80, ...
    sprintf('%.2f s, %.0f%% of the still part, tones %s, where %s', sum(fz) / fps, 100 * mean(fz(stillT)), mat2str(round(R.toneFrz')), mat2str(round(R.frzWhere))));
fr = fcxd_live_scene(T - 0.02); rgbIn = repmat(fr, 1, 1, 3);
w = tr.decorate(rgbIn, true); tl = tr.decorate(rgbIn, false);
blueish = any(any(w(:, :, 3) > 120 & w(:, :, 1) < 40)); reddish = any(any(w(:, :, 1) > 110 & w(:, :, 2) < 30 & w(:, :, 3) < 30));
chk('T21 whole track: picture lightened (40% over white), track coloured blue (start) to red, freezing squares', ...
    mean(double(w(:))) > mean(double(rgbIn(:))) + 30 && blueish && reddish && ~isequal(tl, rgbIn), '');

% ---------------------------------------------------------------- B. the app
if ~o.ui, fprintf('  (app part skipped: needs ''ui'')\n'); return; end
app = FCXD_SVv1('simulate', 'quiet');
app.Fig.WindowState = 'normal'; app.Fig.Position = [1 41 1920 1009];
drawnow;
hb = app.U.help.Parent;
cols = arrayfun(@(h) h.Layout.Column, [app.U.setupBtn app.U.help app.U.version]);
chk('T21 Session panel: Setup check, Help & pins, version on the first row, in that order', ...
    hb == app.U.setupBtn.Parent && hb == app.U.version.Parent && hb.Layout.Row == 1 && isequal(cols, [1 2 3]), mat2str(cols));
% SV, November 13, 2026: I changed
% chk('T21 Run tab: 5 tiles under the camera, Whole track box, Tracking setup button', numel(app.U.tiles) == 5 && ...
%     isfield(app.U, 'wholeTrack') && isfield(app.U, 'trkSetupBtn') && app.U.liveGrid.RowHeight{3} > 0, '');
% app.Live.HasBg = false; app.updateTiles(true);
% chk('T21 tiles before a background: "take an Empty box photo"', contains(app.U.tiles(3).sub.Text, 'Empty box photo'), app.U.tiles(3).sub.Text);
% to this:
% (v1.6.2: 7 tiles (pick A); the Track tile is the 4th)
% SV, November 21, 2026: I changed
% chk('T21 Run tab: 7 tiles under the camera, Whole track box, Tracking setup button', numel(app.U.tiles) == 7 && ...
%     isfield(app.U, 'wholeTrack') && isfield(app.U, 'trkSetupBtn') && app.U.liveGrid.RowHeight{3} > 0, '');
% to this:  (v1.7.3, on purpose: the tiles are row 4; row 3 is the Re-track Watch strip, 0 high until a video is watched)
chk('T21 Run tab: 7 tiles under the camera, Whole track box, Tracking setup button', numel(app.U.tiles) == 7 && ...
    isfield(app.U, 'wholeTrack') && isfield(app.U, 'trkSetupBtn') && app.U.liveGrid.RowHeight{4} > 0 && ...
    app.U.liveGrid.RowHeight{3} == 0, '');
%
app.Live.HasBg = false; app.updateTiles(true);
chk('T21 tiles before a background: "take an Empty box photo"', contains(app.U.tiles(4).sub.Text, 'Empty box photo'), app.U.tiles(4).sub.Text);
%
root = fullfile(o.dir, 't21'); if ~isfolder(root), mkdir(root); end
app.setP('dataDir', root); app.U.dataDir.Value = root;
cam = app.H.cam;
cam.SimScene = struct('on', true, 'empty', true);
% SV, November 16, 2026: I added
% (v1.6.5, one empty box photo per experimental day: the photo belongs to the Day in the Experiment ID when it is
% taken. Set this session's ID first, or Launch loads the HabD1 photo an earlier test saved (a dark picture without
% the synthetic scene) and the tracker sat on one spot: full self-test 2026-11-16)
app.setP('exp_ID', 'T21_sham_HabD1_SV_Nov13'); app.U.expID.Value = 'T21_sham_HabD1_SV_Nov13';
%
app.emptyBoxPhoto();
chk('T21 Empty box photo = a 25-frame burst -> live tracking background', app.Live.HasBg && ~isempty(app.P.trk.bgTime) && ...
    isequal(size(app.EmptyBox.img), [768 1024]), sprintf('noise %.2f', app.Live.P.sigma));
% Setup screen
app.showTrackingSetup(true);
cam.SimScene.empty = false;
f3 = fcxd_live_scene(3);
app.SetupT = uint64(0); app.onCamFrames(f3, 3, NaN, false);
S = app.U.setup;
% SV, November 13, 2026: I changed
% chk('T21 Setup screen: on the live picture, raw / filter / result views drawn, mouse found', app.setupVisible() && ...
%     strcmp(app.U.liveGrid.Visible, 'off') && ~isempty(S.res.ImageSource) && ~isempty(S.fil.ImageSource) && ...
%     app.Live.N >= 1 && app.Live.OK(app.Live.N), sprintf('N %d', app.Live.N));
% to this:
% (v1.6.1: the large view is an axes image)
chk('T21 Setup screen: on the live picture, raw / filter / result views drawn, mouse found', app.setupVisible() && ...
    strcmp(app.U.liveGrid.Visible, 'off') && size(S.resImg.CData, 3) == 3 && ~isempty(S.fil.ImageSource) && ...
    app.Live.N >= 1 && app.Live.OK(app.Live.N), sprintf('N %d', app.Live.N));
%
% SV, November 16, 2026: I changed
% k0 = app.P.trk.K;
% app.trkSlider('K', 6);
% chk('T21 Setup sliders change the tracker (Threshold -> K) and are kept as rig settings', app.Live.O.K == 6 && ...
%     app.P.trk.K == 6 && contains(app.U.setup.sl.K.v.Text, '6.0'), app.U.setup.sl.K.v.Text);
% app.trkSlider('K', k0);
% to this:  (v1.6.5, Sam's pick B: the Threshold slider is MinContrast, in grey levels; there is no K slider)
k0 = app.P.trk.MinContrast;
app.trkSlider('MinContrast', 26);
chk('T21 Setup sliders change the tracker (Threshold -> MinContrast) and are kept as rig settings', app.Live.O.MinContrast == 26 && ...
    app.P.trk.MinContrast == 26 && contains(app.U.setup.sl.MinContrast.v.Text, '26'), app.U.setup.sl.MinContrast.v.Text);
app.trkSlider('MinContrast', k0);
%
app.Brush.size = 80; app.setBrush('circle');
app.paintAt([950 100]); app.saveExclude();
f = app.Live.G.f; [U, V] = meshgrid(1:app.Live.G.w, 1:app.Live.G.h);
near = hypot((U - 0.5) * f + 0.5 - 950, (V - 0.5) * f + 0.5 - 100) < 25;
chk('T21 brush: painted black = left out of tracking, kept as rig setting', nnz(app.P.trkExclude) > 3000 && ...
    ~any(app.Live.P.mask(near)), sprintf('%d px painted', nnz(app.P.trkExclude)));
% SV, November 13, 2026: I changed
% % the pointer -> picture mapping (if this MATLAB lets a test set the pointer)
% try
%     pr = getpixelposition(S.res, true);
%     app.Fig.CurrentPoint = [pr(1) + pr(3) / 2, pr(2) + pr(4) / 2];
%     [xy, inside] = app.setupPoint();
%     chk('T21 brush pointer: the centre of the large view = the centre of the camera picture', inside && ...
%         all(abs(xy - [512.5 384.5]) < 6), mat2str(round(xy)));
% catch e
%     fprintf('  (pointer mapping not checked: %s)\n', e.message);
% end
% to this:
% (v1.6.1: the pointer now comes from the click event; T22 checks press / drag / release. This
% check was circular: it took the view's position from the same call the app used)
%
app.calibrateLine([100 100], [100 310], 7);
chk('T21 calibration: a 210-px line = 7 cm -> 30 camera px/cm = 18.75 px/cm in the .mp4', ...
    abs(app.Live.PxPerCm - 30) < 1e-9 && app.P.trk.calibrated && contains(app.U.setup.calibInfo.Text, '18.8'), app.U.setup.calibInfo.Text);
app.finishArea([60 40; 960 40; 960 730; 60 730]);
okA = size(app.Live.Area, 1) == 4 && ~app.Live.P.mask(1, 1);
app.clearArea();
chk('T21 tracking area: drawn = only inside is tracked; Clear area = whole picture again', okA && isempty(app.P.trk.area) && ...
    app.Live.P.mask(1, 1), '');
app.startTrkTest(0.2);
for k = 1:5, app.SetupT = uint64(0); app.onCamFrames(fcxd_live_scene(3 + k / 10), 3 + k / 10, NaN, false); pause(0.06); end
if ~isempty(app.TrkTest), app.finishTrkTest(); end
% SV, November 13, 2026: I changed
% chk('T21 "Test 10 s" reports mouse found % and ms per frame', contains(app.U.setup.testInfo.Text, 'mouse found'), app.U.setup.testInfo.Text);
% to this:
chk('T21 "Test 10 s" reports mouse tracked % and ms per frame', contains(app.U.setup.testInfo.Text, 'mouse tracked'), app.U.setup.testInfo.Text);
%
exportapp(app.Fig, fullfile(o.dir, 'v160_setup.png'));
app.showTrackingSetup(false);
chk('T21 back to Run: the Run view and the tiles are shown again', ~app.setupVisible() && strcmp(app.U.liveGrid.Visible, 'on'), '');
% a session with live tracking
app.setP('exp_ID', 'T21_sham_HabD1_SV_Nov13');
app.setP('cs_dur', 6); app.setP('us_dur', 0.5); app.setP('t_baseline', 16);
app.setP('min_trial_int', 1); app.setP('max_trial_int', 1); app.setP('postHoldTime', 4);
app.setP('run_PG', 1); app.setP('doReward', 0); app.setP('boxDir', ''); app.setP('compressNow', false);
if isfile(fullfile(app.CtlDir, 'pause.flag')), delete(fullfile(app.CtlDir, 'pause.flag')); end
app.clearEvents();
app.U.evCS.Value = 'CS+'; app.U.evShock.Value = 'No'; app.U.evRepeat.Value = 1;
app.addEvent();
app.checkDisk(true);
a = linspace(0, 2 * pi, 40)';
app.roiMake('platform', 'rectangle', [262 334 100 100], false);
app.roiMake('reward', 'polygon', [800 + 60 * cos(a), 400 + 60 * sin(a)], false);
% SV, November 13, 2026: I changed
% app.roiConfirm();
% to this:  (v1.6.4: Confirm ROIs also takes the empty box photo; the mouse is in, so keep the earlier one)
app.roiConfirm('keep');
%
app.U.wholeTrack.Value = true; app.setWholeTrack();
app.launch();
Rr = app.LastResult; L = app.Live;
chk('T21 session ran with live tracking (start box "Live tracking: on (18.8 px/cm)")', ~isempty(Rr) && Rr.ok && ...
    contains(app.LastStartMsg, 'Live tracking: on (18.8 px/cm)') && L.N > 300, sprintf('%d frames tracked', L.N));
Rd = L.readouts(app.LiveTones);
% SV, November 13, 2026: I changed
% chk('T21 live numbers: mouse found, platform time, freezing (the still part), in the tiles', Rd.pctFound > 95 && ...
%     Rd.roi(1).sec > 5 && Rd.frzPct > 10 && ~strcmp(app.U.tiles(1).val.Text, char(8211)) && contains(app.U.tiles(5).sub.Text, 'platform'), ...
%     sprintf('found %.0f%%, platform %.1f s, freezing %.0f%% | %s | %s', Rd.pctFound, Rd.roi(1).sec, Rd.frzPct, app.U.tiles(1).val.Text, app.U.tiles(5).sub.Text));
% to this:
% (v1.6.2: the Freezing tile is the 6th)
% SV, November 17, 2026: I changed
% chk('T21 live numbers: mouse tracked, platform time, freezing (the still part), in the tiles', Rd.pctFound > 95 && ...
%     Rd.roi(1).sec > 5 && Rd.frzPct > 10 && ~strcmp(app.U.tiles(1).val.Text, char(8211)) && contains(app.U.tiles(6).sub.Text, 'platform'), ...
%     sprintf('tracked %.0f%%, platform %.1f s, freezing %.0f%% | %s | %s', Rd.pctFound, Rd.roi(1).sec, Rd.frzPct, app.U.tiles(1).val.Text, app.U.tiles(6).sub.Text));
% to this:  (v1.6.7, Sam's pick L1: the Freezing tile's lines are "Plat N% . Rew N%" and "Tone N% . ITI N%")
chk('T21 live numbers: mouse tracked, platform time, freezing (the still part), in the tiles', Rd.pctFound > 95 && ...
    Rd.roi(1).sec > 5 && Rd.frzPct > 10 && ~strcmp(app.U.tiles(1).val.Text, char(8211)) && contains(app.U.tiles(6).sub.Text, 'Plat') && ...
    isfinite(Rd.frzInRoi(1)) && contains(app.U.tiles(6).sub2.Text, 'Tone'), ...
    sprintf('tracked %.0f%%, platform %.1f s, freezing %.0f%% | %s | %s | %s', Rd.pctFound, Rd.roi(1).sec, Rd.frzPct, ...
    app.U.tiles(1).val.Text, app.U.tiles(6).sub.Text, app.U.tiles(6).sub2.Text));
%
%
sd = fileparts(Rr.matPath); [~, an] = fileparts(Rr.aviPath);
qm = fullfile(sd, 'quicktrack', [an '_live_quicktrack.mat']); qc = fullfile(sd, 'quicktrack', [an '_live_QuickTrack.csv']);
SI = load(Rr.matPath, 'session_info', 'rois');
chk('T21 live track saved in quicktrack\ (.mat + DLC csv), session_info.live_tracking, rois.px2cm 18.75', ...
    isfile(qm) && isfile(qc) && isfield(SI.session_info, 'live_tracking') && abs(SI.rois.px2cm - 18.75) < 1e-6 && ...
    SI.session_info.live_tracking.calibrated, '');
chk('T21 exclusion mask saved with the session (<ID>_exclude_mask.png, white = tracked)', ...
    isfile(fullfile(sd, 'T21_sham_HabD1_SV_Nov13_exclude_mask.png')), '');
chk('T21 the analysis importer would not pick the live csv (it sits in quicktrack\)', ...
    isempty(dir(fullfile(sd, '*_QuickTrack.csv'))), '');
img = cam.LastImg; if isempty(img), img = fcxd_live_scene(20); end
w = app.liveDecorate(repmat(img(:, :, 1), 1, 1, 3));
chk('T21 "Whole track" stays after the session (freezing-map style), legend label shown', ...
    mean(double(w(:))) > mean(double(img(:))) + 30 && ~isempty(cam.Legend) && isstruct(cam.Legend), '');
exportapp(app.Fig, fullfile(o.dir, 'v160_run_after.png'));
% offline QuickTrack (Analyze tab) with the session's empty-box photo + exclusion mask
% SV, November 19, 2026: I changed
% ebf = dir(fullfile(sd, '*_empty_box.png')); exf = dir(fullfile(sd, '*_exclude_mask.png'));
% if ~isempty(ebf) && ~isempty(exf) && isfile(Rr.aviPath)
%     Q = fcxd_quick_track(Rr.aviPath, 'EmptyBox', fullfile(sd, ebf(1).name), 'Exclude', fullfile(sd, exf(1).name), ...
%         'UseParallel', false, 'Save', false, 'Verbose', false);
% to this:  (v1.6.9: the photo is in quicktrack\)
ebf = dir(fullfile(sd, 'quicktrack', '*_empty_box.png')); exf = dir(fullfile(sd, '*_exclude_mask.png'));
if ~isempty(ebf) && ~isempty(exf) && isfile(Rr.aviPath)
    Q = fcxd_quick_track(Rr.aviPath, 'EmptyBox', fullfile(ebf(1).folder, ebf(1).name), 'Exclude', fullfile(sd, exf(1).name), ...
        'UseParallel', false, 'Save', false, 'Verbose', false);
%
    nq = size(Q.MidBack, 2); tx = NaN(nq, 2);
    for k = 1:nq, [~, th] = fcxd_live_scene((k - 1) / cam.SimFps, struct('truthOnly', true)); tx(k, :) = th.xy; end
    qx = (Q.MidBack(1, :)' - 0.5) * 1024 / 640 + 0.5; qy = (Q.MidBack(2, :)' - Q.barH - 0.5) * 768 / 480 + 0.5;
    e = hypot(qx - tx(:, 1), qy - tx(:, 2));
    chk('T21 Analyze-tab QuickTrack uses the empty-box photo + exclusion mask: found, MidBack within 0.5 cm', ...
        strcmp(Q.params.EmptyBox, fullfile(ebf(1).folder, ebf(1).name)) && Q.pctFound > 95 && median(e, 'omitnan') < 15, ...   % SV, November 19, 2026: I changed fullfile(sd, ebf(1).name) to the photo's own folder (v1.6.9: quicktrack\)
        sprintf('found %.1f%%, median %.1f px', Q.pctFound, median(e, 'omitnan')));
else
    chk('T21 Analyze-tab QuickTrack with the empty-box photo + exclusion mask (files missing)', false, '');
end
app.releaseJobs('compress');
app.setP('compressNow', true);
delete(app.Fig);
end

function a = wallBlob(tr)
bw = tr.Last.BW; f = tr.G.f;
[U, V] = meshgrid(1:size(bw, 2), 1:size(bw, 1));
near = hypot((U - 0.5) * f + 0.5 - 950, (V - 0.5) * f + 0.5 - 100) < 40;
a = nnz(bw & near) * f ^ 2;
end

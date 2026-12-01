function fcxd_selftest_v165(o, chk)
%FCXD_SELFTEST_V165  T26 of fcxd_selftest: v1.6.5 (Sam, 2026-11-13).
%   Tracking setup sliders, Sam's pick B: "?" opens each slider's explanation (one at a time), Auto per slider
%   (the rules, the 10-s look on the synthetic rig with and without the mouse, Autos within a minute share it),
%   values in real units, the Threshold slider moves the real threshold (it did nothing on the rig), "Setup |
%   Confirm"; the Rig panel's camera write rate; offline QuickTrack gets the session's live settings.
%   Real recorded frames: dev\live_tracking\auto_check.m (results in the RESULT note).
%   Added 2026-11-16: the bright-corner fix (live and offline), PORT under construction, "QuickTrack setup",
%   tracking area Edit/Delete, the mask while recording.
%
% SV, November 13, 2026: I added this file.
fprintf('\n--- T26: v1.6.5 ---\n');

% ---------------------------------------------------------------- A. rules
R = struct('n', 20, 'found', 18, 'dark', 90, 'floor', 140, 'area', 4000, 'sigma', 1);
v = cellfun(@(nm) FcxdLiveTracker.autoValue(nm, R, 17.4, 49.97), {'MinContrast', 'RelContrast', 'MinArea', 'MaxJump', 'SmoothWin'});
chk('T26 Auto rules: Threshold 30% of the mouse''s drop, Animal filter half of it, Min size a quarter, 100 cm/s, 0.1 s', ...
    isequal(v, [27 0.32 1000 35 5]), mat2str(v));
R2 = R; R2.sigma = 12; R2.dark = 20;
chk('T26 Auto Threshold never under 3 x camera noise + 2', FcxdLiveTracker.autoValue('MinContrast', R2, 17.4, 49.97) == 38, '');

% ---------------------------------------------------------------- B. tracker on the synthetic rig
tr = FcxdLiveTracker(); tr.Fps = 50;
B = zeros(768, 1024, 25, 'uint8');
for k = 1:25, B(:, :, k) = fcxd_live_scene([], struct('seed', k)); end
tr.setBackground(B);
F = zeros(768, 1024, 20, 'uint8'); E = F;
for k = 1:20, F(:, :, k) = fcxd_live_scene((k - 1) * 0.5); E(:, :, k) = fcxd_live_scene([], struct('seed', 100 + k)); end
A1 = tr.autoLook(F); A0 = tr.autoLook(E);
truthArea = pi * 55 * 30 * (640 / 1024) ^ 2;      % fcxd_live_scene's mouse: 55 x 30 px half-axes, camera px
chk('T26 Auto look: the synthetic mouse found in every picture, its size within 30%, darker than the floor; empty box: none', ...
    A1.found == 20 && abs(A1.area - truthArea) / truthArea < 0.3 && A1.dark > 10 && A0.found == 0, ...
    sprintf('%d/20, %.0f vs %.0f px2, %.0f grey levels darker, floor %.0f | empty %d/20', A1.found, A1.area, truthArea, A1.dark, A1.floor, A0.found));
tr.setOption('MinContrast', 20);
chk('T26 Threshold moves the real threshold (MinContrast -> P.minC; used = max(K x noise, it))', ...
    tr.P.minC == 20 && tr.thresholdUsed() == max(tr.O.K * tr.P.sigma, 20), sprintf('noise %.2f, used %.1f', tr.P.sigma, tr.thresholdUsed()));

% SV, November 20, 2026: I changed
% % ---------------------------------------------------------------- C. offline QuickTrack gets the live settings
% sd = fullfile(o.dir, 't26_session'); if ~isfolder(sd), mkdir(sd); end
% session_info = struct('live_tracking', struct('settings', struct('K', 4, 'MinContrast', 22, 'RelContrast', 0.3, ...
%     'MinArea', 900, 'MaxJump', 35, 'SmoothWin', 5, 'Mode', 'dark', 'pxPerCmCam', 27.8)));
% save(fullfile(sd, 'X_sham_HabD1_SV_Nov13_2026-11-13_10-00-00.mat'), 'session_info');
% c = fcxd_live_settings(sd);
% chk('T26 offline QuickTrack (Analyze tab) gets the session''s live slider settings', ...
%     numel(c) == 14 && isequal(c(1:4), {'K', 4, 'MinContrast', 22}), sprintf('%d values', numel(c) / 2));
% chk('T26 a session not tracked live: no settings passed (QuickTrack defaults, as before)', isempty(fcxd_live_settings(tempdir)), '');
% to this:
% (v1.7.0: offline QuickTrack (Analyze tab) and fcxd_live_settings left the app)
%

% SV, November 16, 2026: I added
% ---------------------------------------------------------------- G. the bright corner (Sam 2026-11-16: "Live and offline")
% a white patch (255) in the background like the light by the reward port; the mouse half in it, its lit half
% grey (140, a drop of 115: under 60% of 255, over 60% of the floor)
tb = FcxdLiveTracker(); tb.Fps = 50;
for f = {'K', 'MinContrast', 'RelContrast', 'MinArea', 'MaxJump', 'SmoothWin'}
    tb.O.(f{1}) = struct('K', 3.68, 'MinContrast', 10, 'RelContrast', 0.6, 'MinArea', 250, 'MaxJump', 35, 'SmoothWin', 4).(f{1});
end
tb.rebuild();
Bb = zeros(768, 1024, 10, 'uint8');
for k = 1:10, x = fcxd_live_scene([], struct('seed', 300 + k)); x(200:420, 600:900) = 255; Bb(:, :, k) = x; end
tb.setBackground(Bb);
[cx, cy] = meshgrid(1:1024, 1:768);
ell = ((cx - 600) / 55) .^ 2 + ((cy - 300) / 30) .^ 2 <= 1;
im = Bb(:, :, 1); im(ell & cx < 600) = 40; im(ell & cx >= 600) = 140;
tb.setOption('CapRef', false); [f0, a0] = tb.mouseIn(im);
tb.setOption('CapRef', true);  [f1, a1] = tb.mouseIn(im);
aTrue = nnz(ell) / tb.G.f ^ 2;
chk('T26 bright corner: the old rule sees only the unlit half of the mouse, the capped one all of it (within 25%)', ...
    f1 && a1 > 1.6 * a0 && abs(a1 - aTrue) / aTrue < 0.25, sprintf('old %d, capped %d, true %.0f work px (found %d/%d)', a0, a1, aTrue, f0, f1));
Fq = fcxd_quick_track('', 'Stage', 'functions'); Pq = Fq.makeParams(Fq.makeGeom(640, 556, true, struct('BarH', 76, 'WorkWidth', 320, 'Mask', [])), ...
    struct('Mask', [], 'MinArea', 250, 'K', 4, 'MinContrast', 10, 'RelContrast', 0.25, 'Mode', 'dark', 'StrictContrast', 0.55));
chk('T26 offline QuickTrack: the cap is on by default (same processStack as live; ''CapRef'', false = the old rule)', ...
    Pq.capRef && tb.P.capRef, '');

% ---------------------------------------------------------------- H. PORT under construction (Sam 2026-11-16)
tp = FcxdLiveTracker(); tp.Fps = 50;
tp.setBackground(B);
sq = @(x, y, w) [x y; x + w y; x + w y + w; x y + w];
tp.setRois({'platform', 'reward', 'port'}, {sq(600, 500, 100), sq(700, 100, 100), sq(250, 330, 120)});   % the port around the still mouse
tp.ZoneOff = {'port'};
Fs = zeros(768, 1024, 1, 120, 'uint8');
for k = 1:120, Fs(:, :, 1, k) = fcxd_live_scene(20, struct('seed', 400 + k)); end   % 2.4 s still at 312,384 (15-25 s)
tp.step(Fs, (0:119)' / 50, (1:120)');
Rp = tp.readouts(); Qp = tp.trackTable(76, [640 480]);
chk('T26 port: still scored and saved (In has its column, readouts.roi has it), marked not valid (Q.zoneOff, readouts.notValid)', ...
    size(Qp.In, 2) == 3 && numel(Rp.roi) == 3 && isequal(Qp.zoneOff, {'port'}) && isequal(Rp.notValid, {'port'}), '');
chk('T26 port: the mouse froze inside the port ROI, yet the port is never a place the freezing happened (it goes to "other")', ...
    any(Qp.In(:, 3)) && Rp.frzPct > 0 && Rp.frzWhere(3) == 0 && Rp.frzWhere(end) > 99, mat2str(round(Rp.frzWhere)));
sbd = fullfile(o.dir, 't26_port'); if ~isfolder(sbd), mkdir(sbd); end
QT = Qp; lm = fullfile(sbd, 'x_live_quicktrack.mat'); save(lm, 'QT');
Vp = fcxd_stats_bar('compute', lm, '', struct('csPlus', zeros(0, 2), 'csMinus', zeros(0, 2), 'shock', zeros(0, 2)), 50, ...
    Qp.t(end) + 1, struct('platform', [255 0 255], 'reward', [0 200 255], 'port', [246 186 62]));
chk('T26 port: the stats bar''s PORT tile says "under construction", no time, % or entries; freezing text never says port', ...
    Vp.ok && strcmp(Vp.F(3).val{end}, char(8211)) && strcmp(Vp.F(3).sub{end}, 'under construction') && ...
    ~any(contains([Vp.F(6).sub; Vp.F(6).sub2], 'port')), sprintf('%s | %s', Vp.F(3).val{end}, Vp.F(3).sub{end}));
QT = rmfield(Qp, 'zoneOff'); save(lm, 'QT');
Vo = fcxd_stats_bar('compute', lm, '', struct('csPlus', zeros(0, 2), 'csMinus', zeros(0, 2), 'shock', zeros(0, 2)), 50, ...
    Qp.t(end) + 1, struct('platform', [255 0 255], 'reward', [0 200 255], 'port', [246 186 62]));
chk('T26 port: a live track saved before v1.6.5 (no zoneOff) also shows "under construction"', ...
    strcmp(Vo.F(3).sub{end}, 'under construction'), Vo.F(3).sub{end});
%

% ---------------------------------------------------------------- D. the app
if ~o.ui, fprintf('  (app part skipped: needs ''ui'')\n'); return; end
app = FCXD_SVv1('simulate', 'quiet');
app.Fig.WindowState = 'normal'; app.Fig.Position = [1 41 1920 1009];
drawnow;
S = app.U.setup;
chk('T26 toggle reads "Setup | Confirm"; the hint says "Then Confirm"', strcmp(S.tabRun.Text, 'Confirm') && ...
    startsWith(S.note.Text, 'Then Confirm'), S.tabRun.Text);
nm = fieldnames(S.sl)';
% SV, November 18, 2026: I changed
% chk('T26 five sliders, each with "?", Auto and its explanation; Threshold = grey levels 4-60', numel(nm) == 5 && ...
%     all(cellfun(@(f) isfield(S.sl.(f), 'q') && isfield(S.sl.(f), 'auto') && isfield(S.sl.(f), 'help'), nm)) && ...
%     isequal(S.sl.MinContrast.s.Limits, [4 60]), strjoin(nm, ','));
% to this:  (v1.6.8: no fixed ranges; each range is centred on the slider's value, Sam's request)
chk('T26 five sliders, each with "?", Auto and its explanation; Threshold = grey levels, its range centred on its value', numel(nm) == 5 && ...
    all(cellfun(@(f) isfield(S.sl.(f), 'q') && isfield(S.sl.(f), 'auto') && isfield(S.sl.(f), 'help'), nm)) && ...
    isequal(S.sl.MinContrast.s.Limits, FcxdLiveTracker.sliderRange('MinContrast', app.P.trk.MinContrast)), ...
    sprintf('%s | %s', strjoin(nm, ','), mat2str(S.sl.MinContrast.s.Limits)));   % (centred unless a real limit cuts it: 10 -> [1 27])
%
app.showTrackingSetup(true); drawnow;
app.trkHelp('MinContrast'); o1 = strcmp(S.sl.MinContrast.help.Visible, 'on') && isequal(S.sl.MinContrast.q.BackgroundColor, fcxd_palette().poke / 255);
app.trkHelp('RelContrast'); o2 = strcmp(S.sl.MinContrast.help.Visible, 'off') && strcmp(S.sl.RelContrast.help.Visible, 'on') && ...
    contains(S.sl.RelContrast.help.Text, 'Ignores spots only a little darker');
exportapp(app.Fig, fullfile(o.dir, 'v165_setup_help_open.png'));
app.trkHelp('RelContrast'); o3 = strcmp(S.sl.RelContrast.help.Visible, 'off');
chk('T26 "?": opens its explanation (the "?" turns blue), one at a time, pressed again = closed', o1 && o2 && o3, sprintf('%d %d %d', o1, o2, o3));
app.P.trk.calibrated = false; app.syncSetupControls();
u0 = S.sl.MinArea.v.Text;
app.P.trk.calibrated = true; app.P.trk.pxPerCmCam = 17.4 * 1024 / 640; app.Live.Fps = 49.97; app.syncSetupControls();
u1 = {S.sl.MinContrast.v.Text, S.sl.RelContrast.v.Text, S.sl.MinArea.v.Text, S.sl.MaxJump.v.Text, S.sl.SmoothWin.v.Text};
chk('T26 values in real units: grey levels, % of floor, cm2, cm/s, s; px "(not calibrated)" before Calibrate', ...
    contains(u0, 'not calibrated') && contains(u1{1}, 'grey levels') && contains(u1{2}, 'of floor') && ...
    contains(u1{3}, 'cm') && endsWith(u1{4}, 'cm/s') && contains(u1{5}, ' s ('), strjoin([{u0}, u1], ' | '));
app.trkAuto('MaxJump'); app.trkAuto('SmoothWin');
chk('T26 Auto Max speed / Smoothing at once (100 cm/s = 35 px/frame at 17.4 px/cm, 0.1 s = 5 frames)', ...
    app.P.trk.MaxJump == 35 && app.P.trk.SmoothWin == 5 && startsWith(S.sl.SmoothWin.help.Text, 'Auto:'), S.sl.SmoothWin.help.Text);
% the 10-s look: background with the box empty, then the mouse in
cam = app.H.cam; cam.SimScene = struct('on', true, 'empty', true);
app.Live.HasBg = false; app.emptyBoxPhoto();
cam.SimScene.empty = false;
app.AutoLook.result = [];
app.trkAuto('MinContrast'); app.trkAuto('MinArea');
w = strcmp(S.sl.MinContrast.auto.Text, ['10 s' char(8230)]);
t0 = tic;
while app.AutoLook.active && toc(t0) < 14
    app.SetupT = uint64(0);
    app.onCamFrames(fcxd_live_scene(mod(toc(t0), 40)), toc(t0), NaN, false);
    pause(0.2);
end
r = app.AutoLook.result;
chk('T26 Auto (mouse in): "10 s..." while watching; one look sets Threshold and Min size from the mouse', ...
    w && ~app.AutoLook.active && ~isempty(r) && r.found >= 15 && app.P.trk.MinContrast ~= FcxdLiveTracker.defaultOptions().MinContrast && ...   % SV, November 18, 2026: I changed "~= 10" to this (v1.6.8: the default is Sam's 14 now)
    startsWith(S.sl.MinArea.help.Text, 'Auto:'), sprintf('%d of %d pictures | %s', r.found, r.n, S.sl.MinArea.help.Text));
tl = app.AutoLook.doneAt;
app.trkAuto('RelContrast');
chk('T26 another Auto within a minute uses the same look (no new 10 s)', ~app.AutoLook.active && isequal(app.AutoLook.doneAt, tl) && ...
    startsWith(S.sl.RelContrast.help.Text, 'Auto:'), S.sl.RelContrast.help.Text);
cam.SimScene.empty = true; app.AutoLook.result = []; before = app.P.trk.RelContrast;
app.trkAuto('RelContrast'); t0 = tic;
while app.AutoLook.active && toc(t0) < 14
    app.SetupT = uint64(0); app.onCamFrames(fcxd_live_scene([], struct('seed', round(1000 * toc(t0)))), toc(t0), NaN, false); pause(0.2);
end
chk('T26 Auto with no mouse in the box: says so and leaves the slider as it was', app.P.trk.RelContrast == before && ...
    startsWith(S.sl.RelContrast.help.Text, 'No mouse found'), S.sl.RelContrast.help.Text);
% the Rig panel's camera write rate
need = 1024 * 768 * 49.97 / 2^20;
chk('T26 Rig panel: camera write rate next to Preview (37 MB/s needed, same MB as the disk Test)', ...
    isfield(app.U, 'camRate') && strcmp(app.U.camRate.Text, sprintf('%.0f MB/s', need)), app.U.camRate.Text);
t = now * 86400;
app.RateHist = [t - 3, 0]; app.camRateTick(150);
g1 = app.U.camRate.Text; c1 = app.U.camRate.FontColor;
app.RateHist = [t - 3, 0]; app.camRateTick(100);
g2 = app.U.camRate.Text; c2 = app.U.camRate.FontColor;
r1 = sscanf(g1, '%f'); r2 = sscanf(g2, '%f');
chk('T26 while recording: the measured rate (frames written over ~5 s); red when slower than needed', ...
    abs(r1 - 37.5) <= 1 && isequal(c1, [0 0.5 0]) && abs(r2 - 25) <= 1 && isequal(c2, [0.85 0 0]), [g1 ' / ' g2]);
app.showTrackingSetup(false);
% SV, November 16, 2026: I added
% ---------------------------------------------------------------- F. QuickTrack setup (Sam 2026-11-13)
chk('T26 "QuickTrack setup" (was Tracking setup; Sam: distinct from DLC tracking)', strcmp(app.U.trkSetupBtn.Text, 'QuickTrack setup'), ...
    app.U.trkSetupBtn.Text);
app.finishArea(FCXD_SVv1.areaShape('areaRect', [200 100], [800 700]));
g1 = app.areaGrab([800 700]); p1 = app.areaDragged(g1, [900 740]);
g2 = app.areaGrab([500 400]); p2 = app.areaDragged(g2, [450 380]);
b1 = [min(p1); max(p1)]; b2 = [min(p2); max(p2)];
chk('T26 tracking area Edit: a corner drags that corner (the opposite one stays), inside moves the whole area', ...
    strcmp(g1.mode, 'corner') && isequal(round(b1), [200 100; 900 740]) && strcmp(g2.mode, 'move') && ...
    isequal(round(b2), [150 80; 750 680]), sprintf('%s %s | %s %s', g1.mode, mat2str(round(b1)), g2.mode, mat2str(round(b2))));
g3 = app.areaGrab([1000 700]);
chk('T26 tracking area Edit: a press outside the area grabs nothing', isempty(g3), '');
S = app.U.setup;
S.areaDel.ButtonPushedFcn(S.areaDel, []);
chk('T26 tracking area Delete: no area (whole picture tracked)', isempty(app.P.trk.area) && isempty(app.Live.Area) && ...
    all(app.Live.P.mask(:)), '');
app.setupLive(true);
chk('T26 mask while recording: only the brush works (sliders, Auto, photo, area, Calibrate, Test greyed), the note says RECORDING', ...
    strcmp(S.sl.MinContrast.s.Enable, 'off') && strcmp(S.sl.MinContrast.auto.Enable, 'off') && strcmp(S.eb.Enable, 'off') && ...
    strcmp(S.areaRect.Enable, 'off') && strcmp(S.areaDel.Enable, 'off') && strcmp(S.calib.Enable, 'off') && ...
    startsWith(S.note.Text, 'RECORDING'), S.note.Text);
app.setupLive(false);
chk('T26 ... and everything back after the session', strcmp(S.sl.MinContrast.s.Enable, 'on') && strcmp(S.areaDel.Enable, 'on') && ...
    startsWith(S.note.Text, 'Then Confirm'), '');
% the Run tab's PORT tile (Sam 2026-11-16: "in the GUI just put 'under construction' for port")
app.Live.setBackground(B);
app.Live.setRois({'platform', 'reward', 'port'}, {sq(600, 500, 100), sq(700, 100, 100), sq(250, 330, 120)});
app.Live.step(Fs, (0:119)' / 50, (1:120)');
app.updateTiles(true);
Tt = app.U.tiles;
chk('T26 port: the Run tab''s PORT tile says "under construction" (no time, % or entries); REWARD keeps its numbers', ...
    isequal(app.Live.ZoneOff, {'port'}) && strcmp(Tt(3).val.Text, char(8211)) && strcmp(Tt(3).sub.Text, 'under construction') && ...
    contains(Tt(2).val.Text, '%') && ~contains(Tt(6).sub.Text, 'port'), sprintf('%s | %s | reward %s', Tt(3).val.Text, Tt(3).sub.Text, Tt(2).val.Text));
% the reward schedule follows the ID's Day (Sam 2026-11-16: "for habituation, use the every poke reward schedule, but
% for retrieval and training use variable interval. set as defaults")
id0 = app.P.exp_ID; sch = {};
for idv = {'Fib.PMA_04_HabD1_SV_Nov16', 'Fib.PMA_04_TrainD2_SV_Nov16', 'Fib.PMA_04_HabD3_SV_Nov16', 'Fib.PMA_04_Retr_SV_Nov16', 'test3'}
    app.U.expID.Value = idv{1}; app.setP('exp_ID', idv{1}); sch{end + 1} = app.P.rewardSchedule; %#ok<AGROW>
end
app.U.rewSched.Value = 'vi'; app.setP('rewardSchedule', 'vi'); ovr = app.P.rewardSchedule;      % the dropdown still wins after
app.setP('exp_ID', id0); app.U.expID.Value = id0;
chk('T26 reward schedule from the ID''s Day: HabD every poke, TrainD and Retr variable interval, test runs every poke; the dropdown still overrides', ...
    isequal(sch, {'every_poke', 'vi', 'every_poke', 'vi', 'every_poke'}) && strcmp(ovr, 'vi'), strjoin(sch, ' '));
% Launch needs QuickTrack setup confirmed while live tracking is on (Sam 2026-11-16)
app.P.trk.confirmed = false; app.P.run_PG = 1; app.P.trk.liveOn = true;
m1 = evalc('app.launch()'); b1 = ~app.Running && contains(m1, 'not confirmed');
fcxd_selftest_expected_refusal();   % SV, November 21, 2026: I added (v1.7.4: this refusal is the test, never a reason to stop)
app.showTrackingSetup(true); drawnow;
m2 = evalc('app.launch()'); b2 = ~app.Running && contains(m2, 'setup is open');
fcxd_selftest_expected_refusal();   % SV, November 21, 2026: I added (v1.7.4: the same)
app.U.setup.tabRun.Value = true; app.U.setup.tabRun.ValueChangedFcn(app.U.setup.tabRun, []); drawnow;
c1 = app.P.trk.confirmed && ~app.setupVisible() && strcmp(app.U.setup.tabRun.Text, 'Confirm');
chk('T26 Launch needs QuickTrack setup confirmed while live tracking is on; not while the setup is open; Confirm sets it (kept)', ...
    b1 && b2 && c1, sprintf('blocked unconfirmed %d, blocked while open %d, Confirm -> confirmed %d', b1, b2, c1));
% ROIs confirmed once stay confirmed; a change un-confirms (Sam 2026-11-16: "when i confirm it the first time, thats enough")
app.roiMake('platform', 'rectangle', [262 334 100 100], false);
app.roiConfirm('keep');                     % Confirm ROIs (the mouse question, if any, answered "keep")
c0 = app.RoiConfirmed && app.P.roisConfirmed && ~isempty(app.P.rois);
app.roiDrawSaved();                         % what the next session / a restart does
k1 = app.RoiConfirmed && contains(app.U.roiStatus.Text, 'kept');
app.roiChanged();
k2 = ~app.RoiConfirmed && ~app.P.roisConfirmed;
chk('T26 ROIs: confirmed once = still confirmed when redrawn (next session, restart); a change asks for Confirm again', ...
    c0 && k1 && k2, sprintf('%d %d %d | %s', c0, k1, k2, app.U.roiStatus.Text));
% the Day's first photo at Launch (Sam: "the first empty cage photo of the day can work for all the rest of the sessions")
Pq = app.P; Pq.run_PG = 1; Pq.trk.liveOn = true; Pq.exp_ID = 'T26q_sham_HabD3_SV_Nov16'; app.P.exp_ID = Pq.exp_ID;
ebf = dir(fullfile(app.CtlDir, 'empty_box', 'HabD3_*.mat')); for q = 1:numel(ebf), delete(fullfile(ebf(q).folder, ebf(q).name)); end
app.EmptyBox = [];
n1 = app.launchNeedsPhoto(Pq);
Pq.trk.liveOn = false; n2 = app.launchNeedsPhoto(Pq); Pq.trk.liveOn = true;
cam = app.H.cam; cam.SimScene = struct('on', true, 'empty', true); app.emptyBoxPhoto(); cam.SimScene.empty = false;
n3 = app.launchNeedsPhoto(Pq);
chk('T26 Launch asks for the Day''s first empty box photo when live tracking is on and the Day has none; not after it', ...
    n1 && ~n2 && ~n3, sprintf('no photo %d, tracking off %d, after the photo %d', n1, n2, n3));
% the QuickTrack checkbox next to QuickTrack setup (Sam 2026-11-16: "for if we want to use quicktrack at all. sometimes not")
kids = app.U.trkSetupBtn.Parent.Children;
q0 = isfield(app.U, 'trkOn') && app.U.trkOn.Parent == app.U.trkSetupBtn.Parent && find(kids == app.U.trkOn) < find(kids == app.U.trkSetupBtn);
app.U.trkOn.Value = false; app.U.trkOn.ValueChangedFcn(app.U.trkOn, []);
Pq = app.P; Pq.run_PG = 1; app.EmptyBox = [];
q1 = ~app.P.trk.liveOn && ~app.launchNeedsPhoto(Pq);
app.U.trkOn.Value = true; app.U.trkOn.ValueChangedFcn(app.U.trkOn, []);
q2 = app.P.trk.liveOn;
chk('T26 QuickTrack checkbox before QuickTrack setup: off = no live tracking, no photo or Confirm asked; on again', ...
    q0 && q1 && q2, sprintf('%d %d %d', q0, q1, q2));
% Copy to Box = Record to (rig bug 2026-11-16: the job "failed" after compressing; the upload copied every file onto itself)
s1 = FCXD_SVv1.sameOrInside('C:\Users\wilke\Desktop\Sam\TrainD2', 'C:\Users\wilke\Desktop\Sam\TrainD2\');
s2 = FCXD_SVv1.sameOrInside('C:\Data\Exp\Box', 'C:\Data\Exp');
s3 = FCXD_SVv1.sameOrInside('C:\Box\Sam''s Data\Exp', 'D:\FCXD_data\Exp');
s4 = FCXD_SVv1.sameOrInside('', 'D:\FCXD_data');
Ii = fcxd_parse_id('Fib.PMA_01_TrainD2_SV_Nov16');
d1 = FCXD_SVv1.endsInDay({'C:\Users\wilke\Desktop\Sam\TrainD2', ''}, Ii);
d2 = FCXD_SVv1.endsInDay({'D:\FCXD_data\09-11-2026_Fiber.PMA', 'C:\Box\Fiber.PMA'}, Ii);
chk('T26 Launch refuses Copy to Box = Record to (or inside it), and warns when a folder already ends in the ID''s Day', ...
    s1 && s2 && ~s3 && ~s4 && isequal(d1, {'Record to', 'TrainD2'}) && isempty(d2), sprintf('%d %d %d %d | %s', s1, s2, s3, s4, strjoin(d1, ' ')));
% the CPU bar (rig bug 2026-11-16: stuck at 100% with the lab PC idle; "% Processor Utility" read 130-136 there)
spd = @(x) struct('NextValue', @() x);
c1 = app.cpuFrom(32, spd(133)); c2 = app.cpuFrom(32, []); c3 = app.cpuFrom(90, spd(150)); c4 = app.cpuFrom(32, spd(5000));
app.cpuNow(); pause(1.1); cv = app.cpuNow();
chk('T26 CPU bar = busy time x clock speed, capped at 100 (rig idle: 32% x 133% = 43%, not 100%); no speed counter: busy time', ...
    abs(c1 - 42.56) < 0.01 && c2 == 32 && c3 == 100 && c4 == 32 && isfinite(cv) && cv >= 0 && cv <= 100 && ...
    isstruct(app.CpuCounter) && ~isempty(app.CpuCounter.t), sprintf('%.1f %.0f %.0f %.0f | this PC now %.1f%%', c1, c2, c3, c4, cv));
mp = fullfile(sbd, 'map.png'); app.saveTrackMap(mp, app.Live.readouts(), 'T26');
chk('T26 port: the track + freezing map was saved (its text line says "port: under construction")', isfile(mp), '');
app.Live.reset();
%

% ---------------------------------------------------------------- E. the "Starting the experiment" box (pick A)
root = fullfile(o.dir, 't26'); if ~isfolder(root), mkdir(root); end
app.setP('dataDir', root); app.U.dataDir.Value = root;
app.setP('exp_ID', 'T26_sham_HabD1_SV_Nov13');
app.setP('cs_dur', 2); app.setP('us_dur', 0.5); app.setP('t_baseline', 2);
app.setP('min_trial_int', 1); app.setP('max_trial_int', 1); app.setP('postHoldTime', 1);
app.setP('run_PG', 1); app.setP('doReward', 0); app.setP('boxDir', '');
app.clearEvents(); app.U.evCS.Value = 'CS+'; app.U.evShock.Value = 'No'; app.U.evRepeat.Value = 1; app.addEvent();
app.checkDisk(true);
ff0 = app.Tools.ffmpeg; app.Tools.ffmpeg = '';            % no video jobs here
seen = struct('title', '', 'steps', '', 'clock', {{}}, 'pokes', {{}}, 'gone', false);
tm = timer('ExecutionMode', 'fixedSpacing', 'Period', 0.05, 'TasksToExecute', 2000, 'TimerFcn', @look);
start(tm);
app.launch();
stop(tm); delete(tm);
R1 = app.LastResult;
% SV, November 16, 2026: I changed
% chk('T26 start box: "Starting the experiment", the real start steps, gone once the session runs', ...
%     contains(seen.title, 'Starting the experiment') && contains(seen.steps, 'Camera') && seen.gone && ...
%     ~isempty(R1) && R1.ok, sprintf('%s | %s', seen.title, seen.steps));
% to this:  (first run: the step reads "Starting the camera (video file open)", lower-case c)
chk('T26 start box: "Starting the experiment", the real start steps, gone once the session runs', ...
    contains(seen.title, 'Starting the experiment') && contains(seen.steps, 'camera', 'IgnoreCase', true) && seen.gone && ...
    ~isempty(R1) && R1.ok, sprintf('%s | %s | gone %d, ok %d', seen.title, seen.steps, seen.gone, ~isempty(R1) && R1.ok));
%
% SV, November 16, 2026: I added
% (Sam: "ridiculous lag frame rate"; the live view adapts 12-25 pictures/s while recording and the log says the rate)
lg = app.U.log.Value; lr = lg(contains(lg, 'Live view while recording:'));
% SV, November 21, 2026: I changed
% hz = NaN; if ~isempty(lr), hz = str2double(regexp(lr{end}, 'recording: ([\d.]+) pictures', 'tokens', 'once')); end
% to this:  (v1.7.3: the log is newest-first, so the latest line is the first)
hz = NaN; if ~isempty(lr), hz = str2double(regexp(lr{1}, 'recording: ([\d.]+) pictures', 'tokens', 'once')); end
%
cm = app.H.cam;
chk('T26 live view while recording: adapts 12-25 pictures/s (never over 25), the log says the real rate', ...
    cm.LivePicHz == 12 && cm.LivePicHzMax == 25 && isfinite(hz) && hz > 0 && hz <= cm.LivePicHzMax + 0.5, ...
    sprintf('%.1f pictures/s (this test PC, simulated camera)', hz));
%
chk('T26 start box: the live bar shows 0:00 and 0 pokes the whole time it is up (no old numbers)', ...
    ~isempty(seen.clock) && all(strcmp(seen.clock, '00:00')) && all(strcmp(seen.pokes, '0')), ...
    strjoin(unique(seen.clock), ','));
M = load(R1.matPath, 'ts', 'P');
lead = (datenum(M.ts.csp_on(1, :)) - datenum(M.ts.camera_on)) * 86400 - 2;
chk('T26 the camera starts and runs steadily BEFORE the session clock (CS+ came baseline + lead after camera_on)', ...
    lead >= 0.4 && lead < 5, sprintf('camera ran %.2f s before the clock', lead));
% a start that hangs: the simulated camera sends no pictures -> after 10 s: which step, Retry / Cancel
cam = app.H.cam; cam.SimFailAfterSec = 0; msg0 = app.LastFinishMsg;
app.setP('exp_ID', 'T26b_sham_HabD1_SV_Nov13');
t0 = tic; app.launch(); tf = toc(t0);
cam.SimFailAfterSec = Inf;
R2 = app.LastResult; F = app.Fin.ui;
okBox = strcmp(app.Fin.mode, 'startFailed') && strcmp(F.panel.Visible, 'on') && contains(F.title.Text, 'did not start') && ...
    strcmp(F.keep.Text, 'Retry') && strcmp(F.saveBtn.Text, 'Cancel') && contains(F.warn.Text, 'no pictures');
moved = dir(fullfile(fileparts(fileparts(R2.aviPath)), '**', 'failed_start_*'));
chk('T26 a start that hangs > 10 s: says which step, Retry / Cancel; no finished box; its files moved to failed_start_*', ...
    R2.startFailed && okBox && isequal(app.LastFinishMsg, msg0) && ~isempty(moved) && tf < 25, ...
    sprintf('%s | %s | %.0f s', R2.startStep, F.warn.Text, tf));
app.finishAnswer('save');
chk('T26 Cancel closes the box', strcmp(F.panel.Visible, 'off') && isempty(app.Fin.mode), '');
app.Tools.ffmpeg = ff0;
delete(app.Fig);

    function look(~, ~)
        try
            Fu = app.Fin.ui;
            if ~isempty(Fu) && strcmp(app.Fin.mode, 'start') && strcmp(Fu.panel.Visible, 'on')
                seen.title = Fu.title.Text; seen.steps = strjoin({Fu.steps.Text}, ' | ');
                seen.clock{end + 1} = app.LiveBar.Txt.time.String; seen.pokes{end + 1} = app.LiveBar.Txt.pokes.String;
            elseif ~isempty(seen.title) && ~strcmp(app.Fin.mode, 'start')
                seen.gone = true;
            end
        catch
        end
    end
end

function fcxd_selftest_v169(o, chk, ffmpeg, ~)
%FCXD_SELFTEST_V169  T30 of fcxd_selftest: v1.6.9 (Sam, 2026-11-19).
%   A. No window: the shared timeline layout (fcxd_bar_layout); Retrieval's pretend shocks (the last 2 s of each tone)
%      and the tile's wording; the readers of the new video height (88 top + 70 bottom); the bottom bar without strips;
%      og_raw_vids never a session; Change Experiment ID with og_raw_vids and Box quicktrack\; the activity-map PDF
%      (fcxd_activity_maps.ps1) from a made-up experiment: rows = days, columns = animals, "1" = "01", test runs out,
%      2 runs = latest + note, every map's PNG data in the PDF unchanged.
%   B. The live bar: pump and poke rows above the timeline, ROI and freezing rows below, the colour-coded labels.
%   C. The video's top bar (no session): 88 px, the rows drawn in the panel, the labels drawn by ffmpeg.
%   D. The app (simulated rig): Retrieval's tile; a tracked session with Box: quicktrack\ in Box (all three files),
%      the raw .avi in the experiment's og_raw_vids, the activity-map PDF here and in Box; a run ended with Stop:
%      Keep run / Discard this run, Discard = the folder in Proposed Trash (the test's own) with a MANIFEST entry, the
%      video job 'discarded'.
%
% SV, November 19, 2026: I added this file.
fprintf('\n--- T30: v1.6.9 ---\n');
C = fcxd_palette();

% ------------------------------------------------------------- A1. the layout
BL = fcxd_bar_layout();
ord = [BL.pumpY; BL.pokeY; BL.YC + BL.shockH / 2 * [-1 1]; BL.roiY; BL.frzY];
chk('T30 layout: PUMP, POKE above the timeline, PLAT / REW, FREEZING below, no overlaps; video top bar 88, timeline from x 46', ...
    all(diff(ord(:, 1)) > 0) && all(ord(2:end, 1) >= ord(1:end - 1, 2)) && BL.videoTopH == 88 && BL.X0 == 46 && ...
    BL.shockH > BL.toneH && BL.labelR < BL.X0, mat2str(ord));

% ------------------------------------------------------------- A2. Retrieval: no real shocks
p = @(id, xd) FcxdLiveTracker.pretendShocks(id, xd);
xdN = repmat([1; 0; 0; 0; 0], 1, 3); xdS = repmat([1; 0; 1; 0; 0], 1, 3);
chk('T30 Retrieval: pretend shocks for a Retr ID without shocks; not with real shocks, not Training, not a test run', ...
    p('Fib.PMA_03_Retr_SV_Nov19', xdN) && p('PVFP_01_tms_Retr_SV_Nov1', xdN) && ~p('Fib.PMA_03_Retr_SV_Nov19', xdS) && ...
    ~p('Fib.PMA_03_TrainD1_SV_Nov13', xdN) && ~p('test1', xdN) && p('Fib.PMA_03_Retr_SV_Nov19', []), '');
w = FcxdLiveTracker.pretendWindows([10 40; 100 130; 200 Inf], 2);
chk('T30 Retrieval: the windows are the last 2 s of each tone; a tone still playing is not counted yet', ...
    isequal(w(1:2, :), [38 40; 128 130]) && all(isinf(w(3, :))) && isequal(FcxdLiveTracker.pretendWindows([0 30], []), [28 30]), mat2str(w));
S0 = struct('done', 3, 'avoided', 2, 'unknown', 0, 'shocked', 1, 'lost', 0);
S1 = S0; S1.lost = 1;
chk('T30 Retrieval wording (Sam''s B): "last 2 s of tone"; a lost mouse = "not avoided"; Training as before', ...
    strcmp(FcxdLiveTracker.shockNote(S0, true), 'last 2 s of tone') && strcmp(FcxdLiveTracker.shockNote(S1, true), '1 lost = not avoided') && ...
    strcmp(FcxdLiveTracker.shockNote(S1), '1 lost = shocked') && isempty(FcxdLiveTracker.shockNote(S0)), '');
% the counting rule with the pretend windows: on the platform the whole 2 s = avoided, off it = not
t = (0:0.04:60)'; onP = (t >= 36 & t < 41) | (t >= 50 & t < 57.5);
v1 = FcxdLiveTracker.shockVerdict(t, true(size(t)), onP, 38, 40, true);
v2 = FcxdLiveTracker.shockVerdict(t, true(size(t)), onP, 56, 58, true);
chk('T30 Retrieval: counted with the Training rule (on the platform the whole 2 s = avoided; stepped off = not)', ...
    strcmp(v1, 'avoided') && strcmp(v2, 'shocked'), [v1 ' / ' v2]);

% ------------------------------------------------------------- A3. the readers of the new height
F = fcxd_quick_track('', 'Stage', 'functions');
go = FcxdLiveTracker.defaultOptions(); go.Mask = [];
go.BarH = []; G1 = F.makeGeom(640, 638, true, go); G2 = F.makeGeom(640, 568, true, go);
go.BarH = 88; G3 = F.makeGeom(640, 638, true, go);
go.BarH = []; G4 = F.makeGeom(640, 664, true, go);
chk('T30 QuickTrack reads 88 + 70 (638), 88 alone (568), and still 76 + 108 (664)', ...
    G1.barH == 88 && G1.barBottom == 70 && G2.barH == 88 && G2.barBottom == 0 && G3.barBottom == 70 && ...
    G4.barH == 76 && G4.barBottom == 108, sprintf('%d+%d, %d+%d, %d, %d+%d', G1.barH, G1.barBottom, G2.barH, G2.barBottom, ...
    G3.barBottom, G4.barH, G4.barBottom));
% SV, November 20, 2026: I changed
% cam = {[100 100; 200 100; 200 200; 100 200]};
% R88 = struct('camera', {cam}, 'cameraFrameSize', [1024 768], 'frameSize', [640 568], 'barH', 88);
% pa = pma.rois_for_video(R88, 640, 638); pb = pma.rois_for_video(R88, 640, 568);
% y0 = (100 - 0.5) * 480 / 768 + 0.5;
% chk('T30 pma.rois_for_video: the same ROI on a 638-high (tiles under) and a 568-high video, 88 px under the top', ...
%     abs(pa{1}(1, 2) - (y0 + 88)) < 1e-9 && abs(pb{1}(1, 2) - (y0 + 88)) < 1e-9, sprintf('%.3f / %.3f', pa{1}(1, 2), pb{1}(1, 2)));
% to this:
% (v1.7.0: PMA_Analysis (pma.rois_for_video) left the app with the Analyze tab)
%
chk('T30 the bottom bar: 108 with its timelines (Camera only, classic), 70 tiles only (the sleek bar has them)', ...
    fcxd_stats_bar('height') == 108 && fcxd_stats_bar('height', true) == 108 && fcxd_stats_bar('height', false) == 70, '');

% ------------------------------------------------------------- A4. og_raw_vids is never a session
r2 = fullfile(o.dir, 't30_folders'); if isfolder(r2), rmdir(r2, 's'); end
ses = fullfile(r2, 'sham_TrainD1', 'X1_sham_TrainD1_SV_Nov19'); og = fullfile(r2, 'og_raw_vids');
mkdir(ses); mkdir(fullfile(og, 'Subject1-261119-101500'));
touch(fullfile(ses, 'X1_sham_TrainD1_SV_Nov19_camera_2026-11-19_10-15-00_preprocessed.mp4'));
touch(fullfile(og, 'X1_sham_TrainD1_SV_Nov19_camera_2026-11-19_10-15-00.avi'));
touch(fullfile(og, 'Subject1-261119-101500', 'Subject1-261119-101500.tsq'));
touch(fullfile(ses, 'X1_sham_TrainD1_SV_Nov19_camera_2026-11-19_10-15-00_QuickTrack.csv'));   % (pma counts a folder with a tracking csv)
touch(fullfile(og, 'X1_sham_TrainD1_SV_Nov19_camera_2026-11-19_10-15-00_QuickTrack.csv'));    % (so og_raw_vids looks like one: the skip is tested)
% SV, November 20, 2026: I changed
% Sa = FCXD_SVv1.anFindSessions(r2);
% Sp = pma.find_sessions(r2, struct('Mode', 'full', 'Conditions', {{}}, 'OutRoot', ''));
% Fp = fcxd_find_photometry(r2);
% chk('T30 the experiment''s og_raw_vids is never a session (Analyze tab, pma.find_sessions) or a photometry block', ...
%     numel(Sa) == 1 && numel(Sp) == 1 && isempty(Fp) && strcmp(FCXD_SVv1.RawDir, 'og_raw_vids'), ...
%     sprintf('Analyze %d, pma %d, photometry %d', numel(Sa), numel(Sp), numel(Fp)));
% to this:
% (v1.7.0: the session listers (Analyze tab, pma, photometry finder) left the app; the folder name stays)
chk('T30 the experiment''s raw-video folder is og_raw_vids', strcmp(FCXD_SVv1.RawDir, 'og_raw_vids'), FCXD_SVv1.RawDir);
%

% ------------------------------------------------------------- A5. Change Experiment ID: og_raw_vids, Box quicktrack\
r3 = fullfile(o.dir, 't30_reid'); if isfolder(r3), rmdir(r3, 's'); end
old = 'R1_sham_TrainD1_SV_Nov19'; nw = 'R2_sham_TrainD1_SV_Nov19';
sd = fullfile(r3, 'exp', 'sham_TrainD1', old); mkdir(fullfile(sd, 'quicktrack'));
exp_ID = old; ts = struct('camera_on', 0); save(fullfile(sd, [old '_2026-11-19_10-00-00.mat']), 'exp_ID', 'ts');   % (a session file has ts + exp_ID)
touch(fullfile(sd, 'quicktrack', [old '_camera_2026-11-19_10-00-00_track_freezing_map.png']));
mkdir(fullfile(r3, 'exp', 'og_raw_vids')); touch(fullfile(r3, 'exp', 'og_raw_vids', [old '_camera_2026-11-19_10-00-00.avi']));
bx = fullfile(r3, 'box'); bs = fullfile(bx, 'sham_TrainD1', old); mkdir(fullfile(bs, 'quicktrack'));
touch(fullfile(bs, 'quicktrack', [old '_camera_2026-11-19_10-00-00_track_freezing_map.png']));
mkdir(fullfile(bx, 'og_raw_vids')); touch(fullfile(bx, 'og_raw_vids', [old '_camera_2026-11-19_10-00-00.avi']));
PL = fcxd_reid_session('plan', sd, nw, struct('boxDir', bx, 'ffmpeg', ''));
to = {PL.ops.to};
hasTo = @(p) any(strcmp(to, p));
chk('T30 Change Experiment ID: the raw .avi renamed where it is in og_raw_vids (PC and Box), and the Box quicktrack\ map', ...
    PL.ok && hasTo(fullfile(r3, 'exp', 'og_raw_vids', [nw '_camera_2026-11-19_10-00-00.avi'])) && ...
    hasTo(fullfile(bx, 'og_raw_vids', [nw '_camera_2026-11-19_10-00-00.avi'])) && ...
    hasTo(fullfile(bs, 'quicktrack', [nw '_camera_2026-11-19_10-00-00_track_freezing_map.png'])), strjoin(PL.blockers, ' '));

% ------------------------------------------------------------- A6. the activity-map PDF
r4 = fullfile(o.dir, 't30_maps'); if isfolder(r4), rmdir(r4, 's'); end
mk = @(cond, id, stamp, col, h) mkMap(fullfile(r4, cond, id, 'quicktrack'), ...
    sprintf('%s_camera_%s_track_freezing_map.png', id, stamp), col, h);
mk('sham_HabD1', 'A_1_sham_HabD1_SV_Nov9', '2026-11-09_10-00-00', [200 30 30], 120);
mk('sham_HabD1', 'A_02_sham_HabD1_SV_Nov9', '2026-11-09_11-00-00', [30 200 30], 120);
mk('tms_TrainD1', 'A_03_tms_TrainD1_SV_Nov13', '2026-11-13_10-00-00', [30 30 200], 125);
mk('sham_TrainD1', 'A_01_sham_TrainD1_SV_Nov13', '2026-11-13_09-00-00', [90 90 90], 120);
mk('sham_TrainD1', 'A_01_sham_TrainD1_SV_Nov13', '2026-11-13_09-30-00', [250 250 20], 120);    % 2nd run: latest
mk('Retr', 'A_02_Retr_SV_Nov19', '2026-11-19_10-00-00', [20 250 250], 120);
mk('test_runs', 'test1', '2026-11-19_09-00-00', [0 0 0], 120);
% SV, December 17, 2026: I added
% (v1.7.9, Sam on the SDIG activity maps PDF, 2026-12-14: "the test_ activity maps should not make it in here". The
% rig names its test runs test1_<the real ID>, and only a bare "test1" was tested here, so the PDF had a test1_SDIG_01
% column. This map must not add an A_04 column, and the counts above must not change)
mk('test_runs', 'test1_A_04_sham_HabD1_SV_Nov9', '2026-11-19_09-30-00', [0 0 0], 120);
%
pdf = fullfile(r4, 'A activity maps.pdf');
ps = fullfile(fileparts(which('FCXD_SVv1')), 'fcxd_activity_maps.ps1');
cmd = sprintf(['powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -Command "& ''%s'' -ExpDir ''%s'' ' ...
    '-OutPdf ''%s'' -Title ''A activity maps'' -Ffmpeg ''%s'' | ConvertTo-Json -Compress"'], ps, r4, pdf, ffmpeg);
[stP, outP] = system(cmd);
Rm = struct('ok', false); try Rm = jsondecode(strtrim(outP)); catch, end
txt = ''; if isfile(pdf), fid = fopen(pdf, 'r'); txt = fread(fid, Inf, '*uint8')'; fclose(fid); txt = char(txt); end
% SV, December 17, 2026: I changed
% chk('T30 activity-map PDF: made (5 maps: 3 days x 3 animals, "1" = "01", the test run left out), one US-letter portrait page', ...
% to this:  (v1.7.9: the test runs are now "test1" and "test1_<a real ID>", and both stay out)
chk('T30 activity-map PDF: made (5 maps: 3 days x 3 animals, "1" = "01", test1 and test1_<ID> left out), one US-letter portrait page', ...
    stP == 0 && Rm.ok && Rm.nMaps == 5 && Rm.nDays == 3 && Rm.nAnimals == 3 && contains(txt, '/MediaBox [0 0 612 792]') && ...
    contains(txt, '/Count 1') && numel(strfind(txt, '/Subtype /Image')) == 5, strtrim(outP));
pos = @(s) min([strfind(txt, ['(' s ') Tj']), Inf]);
% SV, December 17, 2026: I changed
% chk('T30 activity-map PDF: rows HabD1, TrainD1, Retr (in that order), columns A_01, A_02, A_03, groups under the names', ...
%     pos('HabD1') < pos('TrainD1') && pos('TrainD1') < pos('Retr') && pos('A_01') < pos('A_02') && pos('A_02') < pos('A_03') && ...
%     isfinite(pos('sham')) && isfinite(pos('tms')) && ~isfinite(pos('test1')), '');
% to this:  (v1.7.9: A_04 exists only as a test run, so it must not be a column of its own. This is the check that
% fails without fcxd_activity_maps.ps1's new rule)
chk('T30 activity-map PDF: rows HabD1, TrainD1, Retr (in that order), columns A_01, A_02, A_03, groups under the names', ...
    pos('HabD1') < pos('TrainD1') && pos('TrainD1') < pos('Retr') && pos('A_01') < pos('A_02') && pos('A_02') < pos('A_03') && ...
    isfinite(pos('sham')) && isfinite(pos('tms')) && ~isfinite(pos('test1')) && ~isfinite(pos('A_04')), '');
%
chk('T30 activity-map PDF: 2 runs of A_01 on TrainD1 = the latest + "2 runs, latest shown"', contains(txt, '(2 runs, latest shown) Tj'), '');
% full resolution: the latest run's PNG data (IDAT) is in the PDF byte for byte; the earlier run's is not
idA = pngIdat(fullfile(r4, 'sham_TrainD1', 'A_01_sham_TrainD1_SV_Nov13', 'quicktrack', ...
    'A_01_sham_TrainD1_SV_Nov13_camera_2026-11-13_09-30-00_track_freezing_map.png'));
idB = pngIdat(fullfile(r4, 'sham_TrainD1', 'A_01_sham_TrainD1_SV_Nov13', 'quicktrack', ...
    'A_01_sham_TrainD1_SV_Nov13_camera_2026-11-13_09-00-00_track_freezing_map.png'));
chk('T30 activity-map PDF: each map''s own PNG data, unchanged (zoom = the original''s pixels); 300 x 120 px maps in at their size', ...
    ~isempty(strfind(txt, char(idA))) && isempty(strfind(txt, char(idB))) && contains(txt, '/Width 300 /Height 120'), ''); %#ok<STREMP>
mk('Retr', 'A_03_tms_Retr_SV_Nov19', '2026-11-19_11-00-00', [200 200 200], 120);
[~, outP2] = system(cmd); Rm2 = struct('ok', false); try Rm2 = jsondecode(strtrim(outP2)); catch, end
chk('T30 activity-map PDF: the same file updated when a new map is ready (6 maps now)', Rm2.ok && Rm2.nMaps == 6, strtrim(outP2));

% ------------------------------------------------------------- B. the live bar
uf = uifigure('Position', [40 200 1300 200], 'Visible', 'off'); ua = uiaxes(uf, 'Position', [10 10 1280 180]);
lb = FcxdLiveBar(ua); lb.Lanes = true; lb.reset(600, {}, 3, 3, 3);
L = lb.LabelH;
lab = @(k) isfield(L, k) && isvalid(L.(k));
chk('T30 live bar: labels PUMP, POKE, EVENTS, PLAT, REW, FREEZING, left of the timeline, in their colours, at least 4.5 pt', ...
    lab('pump') && lab('poke') && lab('events') && lab('plat') && lab('rew') && lab('frz') && ...
    isequal(L.pump.Color, C.pump / 255) && isequal(L.poke.Color, C.poke / 255) && isequal(L.events.Color, C.muted / 255) && ...
    isequal(L.frz.Color, C.shock / 255) && L.pump.Position(1) < lb.X0 && L.pump.FontSize >= 4.5, '');
S = statusAt(100, [20 60 120], 30, 600);
S.pokeTimes = datenum(2026, 11, 19, 12, 0, 0) + [5 15 70] / 86400; S.pumpTimes = S.pokeTimes(1:2);
lb.update(S);
yp = lb.PumpLine.YData(~isnan(lb.PumpLine.YData)); yk = lb.PokeLine.YData(~isnan(lb.PokeLine.YData));
chk('T30 live bar: pump ticks in the PUMP row and poke ticks in the POKE row, both above the timeline', ...
    ~isempty(yp) && ~isempty(yk) && all(yp >= BL.pumpY(1) & yp <= BL.pumpY(2)) && all(yk >= BL.pokeY(1) & yk <= BL.pokeY(2)), ...
    sprintf('pump %s, poke %s', mat2str(unique(yp)), mat2str(unique(yk))));
tt = (0:0.1:100)';
lb.setLanes(tt, tt > 20 & tt < 50, tt > 70 & tt < 80, tt > 25 & tt < 30, [0.1 0.2 0.3], [0.4 0.5 0.6]);
chk('T30 live bar: the PLAT and REW labels take the session''s ROI colours', ...
    isequal(L.plat.Color, [0.1 0.2 0.3]) && isequal(L.rew.Color, [0.4 0.5 0.6]), '');
lb.Lanes = false; lb.reset(600, {}, 3, 3, 3);
chk('T30 live bar without live tracking: PUMP, POKE, EVENTS labels only', isfield(lb.LabelH, 'events') && ...
    ~isfield(lb.LabelH, 'frz'), '');
delete(uf);

% ------------------------------------------------------------- C. the video's top bar
vd = fullfile(o.dir, 't30_topbar'); if isfolder(vd), rmdir(vd, 's'); end
mkdir(vd);
ev = struct('csPlus', [10 40], 'csMinus', zeros(0, 2), 'shock', [38 40], 'duration', 60, 'soundOff', false);
lgv = struct('rewardIntervals', [5 5.2], 'pokeIntervals', [4.8 5.0]);
tv = (0:0.1:60)';
rows = struct('ok', true, 'tv', tv, 'platIn', tv > 12 & tv < 41, 'rewIn', tv > 50 & tv < 55, 'frz', tv > 20 & tv < 30, ...
    'platColor', [56 214 232], 'rewColor', [236 96 196], 'hasReward', true, 'hasPlatform', true);
J = fcxd_build_encode_job('__sleekFilter__', struct('ev', ev, 'log', lgv, 'rows', rows, ...
    'probe', struct('width', 640, 'height', 480, 'duration', 60), 'workDir', vd, 'prefix', 'T30'));
P = imread(J.inputs{1});
xs = @(s) round(BL.X0 + s / 60 * (640 - 16 - BL.X0));
near = @(y, x, c) norm(double(squeeze(P(y + 1, x + 1, :)))' - c) < 40;
chk('T30 video top bar: 88 px; PLAT (cyan) and REW (pink) in the ROI row, FREEZING (red) in its row, at their times', ...
    size(P, 1) == 88 && near(26, xs(30), [56 214 232]) && near(26, xs(52), [236 96 196]) && near(32, xs(25), C.shock) && ...
    ~near(32, xs(35), C.shock) && contains(J.filter, 'pad=w=640:h=568'), sprintf('panel %s', mat2str(size(P))));
chk('T30 video top bar: the labels PUMP, POKE, EVENTS, PLAT, REW, FREEZING (5 px) drawn left of the timeline', ...
    all(cellfun(@(s) contains(J.filter, ['text=''' s '''']), {'PUMP', 'POKE', 'EVENTS', 'PLAT', 'REW', 'FREEZING'})) && ...
    contains(J.filter, sprintf(':fontsize=%d:', BL.labelVideo)), '');
chk('T30 video top bar: tones 8 px over the 4-px track, the shock 10 px (as live)', near(BL.YC - 3, xs(20), C.tone) && ...
    ~near(BL.YC - 3, xs(5), C.tone) && near(BL.YC - 4, xs(39), C.shock), '');

if ~o.ui, fprintf('  (app part skipped: needs ''ui'')\n'); return; end
% ------------------------------------------------------------- D. the app
app = FCXD_SVv1('simulate', 'quiet');
app.Fig.WindowState = 'normal'; app.Fig.Position = [1 41 1920 1009];
drawnow;
T = app.U.tiles;
app.shockTileText(T(7), [], true);
r1 = {T(7).sub.Text, T(7).sub2.Text}; tip = ''; try tip = T(7).val.Tooltip; catch, end
app.shockTileText(T(7), [], false);
r0 = {T(7).sub.Text, T(7).sub2.Text};
chk('T30 Retrieval tile: "no real shocks" / "last 2 s of tone" + tooltip; Training: "stayed on platform"', ...
    isequal(r1, {'no real shocks', 'last 2 s of tone'}) && contains(tip, 'No real shocks') && strcmp(r0{1}, 'stayed on platform'), ...
    strjoin([r1, r0], ' | '));
P1 = app.P; P1.exp_ID = 'T30_Retr_SV_Nov19'; P1.expdesign = repmat([1; 0; 0; 0; 0], 1, 2);
app.startLiveSession(P1); a1 = app.LiveShockPretend;
P1.exp_ID = 'T30_TrainD1_SV_Nov19'; app.startLiveSession(P1); a0 = app.LiveShockPretend;
chk('T30 Retrieval: the app counts pretend shocks for a Retr session only', a1 && ~a0, sprintf('%d / %d', a1, a0));

% a tracked session with Box: quicktrack\ to Box, og_raw_vids, the activity-map PDF here and in Box
root = fullfile(o.dir, 't30_exp'); box = fullfile(o.dir, 't30_box');
if isfolder(root), rmdir(root, 's'); end
if isfolder(box), rmdir(box, 's'); end
mkdir(root); mkdir(box);
app.TrashRoot = fullfile(o.dir, 't30_trash');
app.setP('dataDir', root); app.U.dataDir.Value = root;
app.setP('boxDir', box); app.setP('autoCopy', true); app.setP('copyRaw', false);
app.setP('compressNow', true); app.setP('uploadNow', true); app.setP('statsBar', true);
app.setP('exp_ID', 'T30_sham_TrainD1_SV_Nov19'); app.U.expID.Value = 'T30_sham_TrainD1_SV_Nov19';
app.setP('cs_dur', 3); app.setP('us_dur', 1); app.setP('t_baseline', 4); app.setP('postHoldTime', 2);
app.setP('min_trial_int', 1); app.setP('max_trial_int', 1);
app.setP('run_PG', 1); app.setP('doReward', 0);
app.clearEvents(); app.U.evCS.Value = 'CS+'; app.U.evShock.Value = 'No'; app.U.evRepeat.Value = 1; app.addEvent();
app.checkDisk(true);
cam = app.H.cam; cam.SimScene = struct('on', true, 'empty', true);
while ~isempty(app.Rois), app.roiDeleteNamed(app.Rois(1).name); end
app.roiMake('platform', 'rectangle', [262 334 100 100], false);
app.roiMake('reward', 'rectangle', [800 340 120 120], false);
app.roiConfirm();                         % box empty: the Day's photo
cam.SimScene.empty = false;
app.P.trk.liveOn = true; app.P.trk.confirmed = true;
app.launch();
R = app.LastResult;
chk('T30 tracked session with Box ran', isstruct(R) && R.ok && app.Live.N > 50, sprintf('%d frames tracked', app.Live.N));
j = app.Jobs(end); st = waitJob(j.statusPath, 600);
chk('T30 its video job finished', strcmp(st.state, 'done'), [st.state ': ' st.message]);
[sDir, sName] = fileparts(fileparts(R.matPath)); bq = fullfile(box, 'sham_TrainD1', sName, 'quicktrack');
[~, an, ae] = fileparts(R.aviPath);
want = {[an '_live_QuickTrack.csv'], [an '_live_quicktrack.mat'], [an '_track_freezing_map.png']};
have = cellfun(@(f) isfile(fullfile(bq, f)), want);
lq = fullfile(fileparts(R.matPath), 'quicktrack', want{3});
same = false;
if isfile(lq) && isfile(fullfile(bq, want{3}))
    d1 = dir(lq); d2 = dir(fullfile(bq, want{3})); same = d1.bytes == d2.bytes;
end
chk('T30 quicktrack\ in Box: the live track (.csv, .mat) and the map (the one with the info bars, same size as here)', ...
    all(have) && same, sprintf('%s | map same %d', mat2str(have), same));
% SV, November 21, 2026: I changed
% chk('T30 the raw .avi in the experiment''s og_raw_vids (not the day folder''s og_large_vids)', ...
%     isfile(fullfile(root, 'og_raw_vids', [an ae])) && ~isfolder(fullfile(sDir, 'og_large_vids')), '');
% to this:  (v1.7.3, on purpose: og_large_vids\<experiment>_og_large_vids\<Day> next to the experiment)
[~, sDay] = fileparts(sDir);
chk('T30 the raw .avi in og_large_vids\<experiment>_og_large_vids\<Day> (not og_raw_vids, not the day folder''s og_large_vids)', ...
    isfile(fullfile(FCXD_SVv1.largeVidDir(root, sDay), [an ae])) && ~isfolder(fullfile(root, 'og_raw_vids')) && ...
    ~isfolder(fullfile(sDir, 'og_large_vids')), FCXD_SVv1.largeVidDir(root, sDay));
%
pdfL = fullfile(root, 't30_exp activity maps.pdf'); pdfB = fullfile(box, 't30_exp activity maps.pdf');
chk('T30 the activity-map PDF in the experiment folder and in the Box experiment folder', isfile(pdfL) && isfile(pdfB), ...
    st.message);

% a run ended with Stop: Keep run / Discard this run
app.setP('exp_ID', 'T30_sham_TrainD1_SV_Nov19b'); app.U.expID.Value = 'T30_sham_TrainD1_SV_Nov19b';
app.setP('t_baseline', 20);
% (Stop once 150 frames are written, not at a fixed 6 s: in the 00:19 full suite the start took longer than 6 s, so
% the 6-s Stop cancelled the start instead of stopping a run)
stopT = timer('ExecutionMode', 'fixedSpacing', 'Period', 0.25, 'TasksToExecute', 480, 'TimerFcn', @(t, ~) stopWhenRecording(t, app));
start(stopT); app.launch(); stop(stopT); delete(stopT);
R2 = app.LastResult;
H = app.StopHold;
app.winDone('Session stopped.', {}, {}, {}, R2, '');   % (Quiet: the app skips the end window; shown here as it is without Quiet)
F = app.Fin.ui;
st2 = waitState(H.statusPath, 'waiting to compress', 120);
chk('T30 Stop: the end window offers Keep run / Discard this run (red) / Open folder; the video waits for the answer', ...
    isstruct(R2) && R2.aborted && strcmp(F.keep.Text, 'Keep run') && strcmp(F.saveBtn.Text, 'Discard this run') && ...
    strcmp(F.btn3.Text, 'Open folder') && isequal(F.saveBtn.FontColor, C.shock / 255) && ...
    strcmp(st2.state, 'waiting to compress') && contains(st2.message, 'Stopped run'), [st2.state ': ' st2.message]);
sd2 = H.sessDir;
app.finishAnswer('save');                   % Discard this run (Quiet: no question)
st3 = waitState(H.statusPath, 'discarded', 30);
pt = fullfile(app.TrashRoot, 'Proposed Trash');
moved = dir(fullfile(pt, '*discarded run T30_sham_TrainD1_SV_Nov19b*')); moved = moved([moved.isdir]);   % (not the file list's .csv)
mf = ''; if isfile(fullfile(pt, 'MANIFEST.md')), mf = fileread(fullfile(pt, 'MANIFEST.md')); end
chk('T30 Discard: the session folder (with its raw .avi) in Proposed Trash, a MANIFEST entry + file list, the job "discarded"', ...
    ~isfolder(sd2) && numel(moved) == 1 && isfolder(fullfile(pt, moved(1).name, 'T30_sham_TrainD1_SV_Nov19b')) && ...
    contains(mf, sd2) && contains(mf, 'Status: waiting for Sam') && ~isempty(dir(fullfile(pt, 'MANIFEST file list - *.csv'))) && ...
    strcmp(st3.state, 'discarded') && isempty(app.StopHold.statusPath), [st3.state ': ' st3.message]);
chk('T30 Discard: nothing went to Box', ~isfolder(fullfile(box, 'sham_TrainD1', 'T30_sham_TrainD1_SV_Nov19b')), '');
% Keep run
app.setP('exp_ID', 'T30_sham_TrainD1_SV_Nov19c'); app.U.expID.Value = 'T30_sham_TrainD1_SV_Nov19c';
stopT = timer('ExecutionMode', 'fixedSpacing', 'Period', 0.25, 'TasksToExecute', 480, 'TimerFcn', @(t, ~) stopWhenRecording(t, app));
start(stopT); app.launch(); stop(stopT); delete(stopT);
H = app.StopHold; waitState(H.statusPath, 'waiting to compress', 120);
app.winDone('Session stopped.', {}, {}, {}, app.LastResult, '');
app.finishAnswer('keep');
st4 = waitState(H.statusPath, 'done', 600);
chk('T30 Keep run: the stopped run''s video is made as usual', strcmp(st4.state, 'done') && isfolder(H.sessDir), [st4.state ': ' st4.message]);
closeApp(app);
end

% =========================================================================
function mkMap(d, name, col, h)
if ~isfolder(d), mkdir(d); end
im = repmat(reshape(uint8(col), 1, 1, 3), h, 300);
im(10:20, 10:290, :) = 255 - im(10:20, 10:290, :);
imwrite(im, fullfile(d, name));
end

function b = pngIdat(p)
% the concatenated IDAT data of a PNG (what fcxd_activity_maps.ps1 puts in the PDF)
fid = fopen(p, 'r'); x = fread(fid, Inf, '*uint8')'; fclose(fid);
b = uint8([]); i = 9;
while i + 8 <= numel(x)
    n = double(x(i)) * 2^24 + double(x(i + 1)) * 2^16 + double(x(i + 2)) * 2^8 + double(x(i + 3));
    ty = char(x(i + 4:i + 7));
    if strcmp(ty, 'IDAT'), b = [b, x(i + 8:i + 7 + n)]; end %#ok<AGROW>
    if strcmp(ty, 'IEND'), break; end
    i = i + 12 + n;
end
end

function touch(p)
fid = fopen(p, 'w'); fwrite(fid, 'x'); fclose(fid);
end

function st = waitJob(statusPath, tmax)
st = waitState(statusPath, {'done', 'failed', 'discarded'}, tmax);
end

function st = waitState(statusPath, want, tmax)
if ischar(want), want = {want, 'failed'}; end
st = struct('state', '', 'message', ''); t = tic;
while toc(t) < tmax
    pause(1);
    try st = jsondecode(FCXD_SVv1.readJson(statusPath)); catch, end
    if any(strcmp(st.state, want)), return; end
end
end

function S = statusAt(el, starts, tl, total)
% a status struct like fcxd_run_session's, el seconds in, tl-s tones (shock = last 2 s)
t0 = datenum(2026, 11, 19, 12, 0, 0);
dv = @(s) datevec(t0 + s / 86400);
rws = @(s) reshape(cell2mat(arrayfun(dv, s(:), 'UniformOutput', false)), [], 6);
S.startClock = datevec(t0); S.elapsed = el;
S.plan = struct('total', total, 'tone', [starts' starts' + tl], 'shock', [starts' + tl - 2, starts' + tl]);
S.ts.csp_on = rws(starts(starts <= el)); S.ts.csp_off = rws(starts(starts + tl <= el) + tl);
S.ts.csm_on = zeros(0, 6); S.ts.csm_off = zeros(0, 6);
S.ts.us_on = rws(starts(starts + tl - 2 <= el) + tl - 2); S.ts.us_off = rws(starts(starts + tl <= el) + tl);
S.pins = struct('D3', 0, 'D4', 0, 'D5', 0, 'D6', 0, 'D7', 0, 'D9', 1);
S.pokeTimes = zeros(1, 0); S.pumpTimes = zeros(1, 0); S.pokeOn = false; S.pumpOn = false;
S.event = sum(starts <= el); S.nEvents = numel(starts);
end

function stopWhenRecording(t, app)
% presses Stop once the run is really recording: 150 frames written (app.RateHist fills only while frames are
% written and is cleared after each session)
try
    H = app.RateHist;
    if app.Running && ~isempty(H) && H(end, 2) >= 150, stop(t); app.abort(); end
catch
end
end

function closeApp(app)
try app.StopHold = struct('statusPath', '', 'sessDir', '', 'id', ''); catch, end
try delete(app.Fig); catch, end
end

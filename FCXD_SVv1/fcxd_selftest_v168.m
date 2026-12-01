function fcxd_selftest_v168(o, chk, ffmpeg, ffprobe) %#ok<INUSD>
%FCXD_SELFTEST_V168  T29 of fcxd_selftest: v1.6.8 (Sam, 2026-11-18).
%   A. Start-up window stays in front (Sam: "the starting menu at app start up needs to remain at the front of the
%      screen ... the app gui opens on top of it so i can't see the loading progress"): while the start-up window
%      loads, the app window is hidden; it shows when every step is done. Sampled by a timer during the start.
%   B. A test app without the start-up window opens its window as before.
%   C. Simulate mode logs "Simulated control Arduino", never "connected on COMn" (the rig's test run read it as real).
%   D. The live bar's row follows the window's width again (R2020b: a tab's SizeChangedFcn needs
%      AutoResizeChildren 'off'; warning seen on the rig).
%   J. The ROI / freezing lanes in the live bar (pick B1), on a bare bar.
%   K. ROI colours (pick 3), Confirm ROIs blue until confirmed then grey, and the lanes in a simulated session with
%      live tracking.
%   M. The QuickTrack map: thicker ROI outlines with a dark edge; the video job puts the finished video's bars on it.
%   L. Sam's tracking settings as the defaults; slider ranges centred on the value, re-centred at an end; the
%      dark-mouse tip.
%   N. The Wilke DeNardo Labs logo at the bottom of the free space under the Rig box (Sam, 2026-11-19), never faded.
%
% SV, November 18, 2026: I added this file.
fprintf('\n--- T29: v1.6.8 ---\n');
sf = dir(FCXD_SVv1.settingsFile()); sf0 = 0; if ~isempty(sf), sf0 = sf.datenum; end   % (must not change: see the end)

% ------------------------------------------------------------- A. start-up window in front
ctl = fullfile(tempdir, 'FCXD_SVv1_ctl_test');   % a test app's control folder (FCXD_SVv1 constructor)
% SV, November 19, 2026: I added
% (full run: an empty box photo left by an earlier test of the same Day turned live tracking on in sections H / I, so the
% lanes were already on before section K; start without photos, as fcxd_selftest and T25 do)
ebOld = dir(fullfile(ctl, 'empty_box', '*.mat'));
for q = 1:numel(ebOld), delete(fullfile(ebOld(q).folder, ebOld(q).name)); end
%
jf = fullfile(ctl, 'startup_times.json');
if isfile(jf), movefile(jf, [jf '.before_t29']); end
S = struct('n', 0, 'bad', 0, 'bootSeen', 0, 'mainHidden', 0, 'what', {{}});
tm = timer('ExecutionMode', 'fixedSpacing', 'Period', 0.2, 'BusyMode', 'drop', 'TimerFcn', @(~, ~) sample());
start(tm);
app = FCXD_SVv1('simulate', 'quiet', 'bootwin', 'bootkeep');
stop(tm); delete(tm);
chk('T29 start-up: sampled while starting', S.n >= 3 && S.bootSeen >= 2, sprintf('%d samples, start-up window in %d', ...
    S.n, S.bootSeen));
chk('T29 start-up: the app window stays hidden until every step is done', S.bad == 0 && S.mainHidden >= 1, ...
    sprintf('%d samples with the app window built and hidden, %d shown too early %s', S.mainHidden, S.bad, ...
    strjoin(unique(S.what), ', ')));
chk('T29 start-up: after the last step the app window is shown', strcmp(app.Fig.Visible, 'on'), app.Fig.Visible);
Bw = app.Boot;
chk('T29 start-up: the start-up window still ticks every step (pick S1)', isfield(Bw, 'fig') && ~isempty(Bw.fig) && ...
    isvalid(Bw.fig) && all(strcmp({Bw.icons.Text}, char(10003))) && startsWith(Bw.sum1.Text, 'Ready in'), ...
    FCXD_SVv1.ifelse(isfield(Bw, 'sum1'), 'ok', 'no window'));
% ------------------------------------------------------------- C. simulated Arduino log line
lg = cellstr(app.U.log.Value);
chk('T29 simulate: the log says "Simulated control Arduino", not "connected on COM"', ...
    any(contains(lg, 'Simulated control Arduino')) && ~any(contains(lg, 'Control Arduino connected on')), ...
    strjoin(lg(contains(lg, 'ontrol Arduino')), ' | '));
closeApp(app);
if isfile(jf), delete(jf); end
if isfile([jf '.before_t29']), movefile([jf '.before_t29'], jf); end

% ------------------------------------------------------------- B. no start-up window: shown at once
app = FCXD_SVv1('simulate', 'quiet');
chk('T29 a test app without the start-up window opens its window as before', isempty(app.Boot.fig) && ...
    strcmp(app.Fig.Visible, 'on'), app.Fig.Visible);

% ------------------------------------------------------------- D. live bar follows the width
t = app.U.liveTab;
try t.Parent.SelectedTab = t; catch, end
app.Fig.WindowState = 'normal'; app.Fig.Position = [1 41 1600 900]; drawnow; pause(1);
h1 = app.U.liveGrid.RowHeight{1};
app.Fig.Position = [1 41 1150 900]; drawnow; pause(1);
h2 = app.U.liveGrid.RowHeight{1};
chk('T29 live bar: the tab lets its size callback run (AutoResizeChildren off)', strcmp(t.AutoResizeChildren, 'off') && ...
    ~isempty(t.SizeChangedFcn), t.AutoResizeChildren);
chk('T29 live bar: its row follows the window width (narrower window, lower bar)', isnumeric(h1) && isnumeric(h2) && ...
    h2 < h1, sprintf('%g px at 1600 wide, %g px at 1150 wide', h1, h2));
closeApp(app);

% ------------------------------------------------------------- E. a busy Arduino port says so (Sam 2026-11-18)
chk('T29 port: not in the list = missing, listed but not free = busy, free = free', ...
    strcmp(FCXD_SVv1.portState('COM8', ["COM3" "COM7"], "COM3"), 'missing') && ...
    strcmp(FCXD_SVv1.portState('COM8', ["COM7" "COM8"], "COM7"), 'busy') && ...
    strcmp(FCXD_SVv1.portState('COM8', ["COM7" "COM8"], ["COM7" "COM8"]), 'free'), '');
hb = FCXD_SVv1.portHint('COM8', 'reward Arduino', '', 'busy', true);
chk('T29 port busy + Serial Monitor open: names it, says close it, no cable advice', contains(hb, 'COM8') && ...
    contains(hb, 'Serial Monitor is open') && contains(hb, 'Close the Serial Monitor') && ~contains(hb, 'cable'), hb);
hb2 = FCXD_SVv1.portHint('COM8', 'reward Arduino', '', 'busy', false);
chk('T29 port busy, no Serial Monitor: "in use by another program", no cable advice', ...
    contains(hb2, 'in use by another program') && ~contains(hb2, 'cable'), hb2);
hm = FCXD_SVv1.portHint('COM8', 'reward Arduino', '', 'missing', false);
chk('T29 port missing: the cable / unplug advice', contains(hm, 'isn''t there') && contains(hm, 'USB cable') && ...
    contains(hm, 'Rig > Reward Arduino'), hm);
% MATLAB's own text always lists "the port is not in use", so that must not count as busy; "denied" does
ml = ['Unable to connect to the serialport device at port ''COM8''. Verify that a device is connected to the port, ' ...
    'the port is not in use, and all serialport input arguments and parameter values are supported by the device.'];
hf = FCXD_SVv1.portHint('COM8', 'reward Arduino', ml, 'free', false);
hd = FCXD_SVv1.portHint('COM8', 'reward Arduino', 'Access to the port ''COM8'' is denied.', 'free', false);
chk('T29 port: MATLAB''s "not in use" text alone is not busy; "denied" is', ~contains(hf, 'in use by another') && ...
    contains(hd, 'in use by another program'), sprintf('%s | %s', hf, hd));
hs = FCXD_SVv1.startHint('Connecting the reward Arduino', 'COM99', ml);
chk('T29 start hint for the reward Arduino goes through the port check (COM99 is not on this PC)', ...
    contains(hs, 'COM99 isn''t there') || contains(hs, 'USB cable'), hs);
chk('T29 start hint for other steps unchanged', contains(FCXD_SVv1.startHint('Starting the tone'), 'speaker'), '');
mo = FCXD_SVv1.serialMonitorOpen();
chk('T29 Serial Monitor lookup answers true/false', islogical(mo) && isscalar(mo), mat2str(mo));

% ------------------------------------------------------------- F. the TONE pill drains to the right (live bar)
% (Sam, 2026-11-18: "light up yellow as it usually does, but then slowly empty like a loading bar until the end of the
% tone"; pick A, "but drains to the right": unlit from the left up to the part already played)
uf = uifigure('Visible', 'off', 'Position', [50 50 1280 200]);
ua = uiaxes(uf, 'Position', [10 10 1260 160]);
lb = FcxdLiveBar(ua);
starts = 120 + (0:8) * 150; tl = 30; tot = starts(end) + tl + 30;
t0 = tic; lb.reset(tot, {}, 9, 9, 9); tReset = toc(t0);
t0 = tic; lb.reset(tot, {}, 9, 9, 9); tReset2 = toc(t0);
% (the first Launch makes the pictures, ~1-2 s, more on a busy PC; the next Launches reuse them)
chk('T29 drain: the lit and unlit TONE pictures are made at the first Launch (under 4 s), reused after (under 0.5 s)', ...
    ~isempty(lb.DrainImg) && isequal(size(lb.DrainOn), size(lb.DrainOff)) && tReset < 4 && tReset2 < 0.5, ...
    sprintf('first %.2f s, next %.2f s, picture %s', tReset, tReset2, mat2str(size(lb.DrainOn))));
w = size(lb.DrainOn, 2); cuts = NaN(1, 4); vis = cell(1, 4); mt = [1 15 28.5 31];
for q = 1:4
    lb.update(statusAt(starts(3) + mt(q), starts, tl, tot));
    cuts(q) = lb.DrainCut; vis{q} = char(lb.DrainImg.Visible);
end
chk('T29 drain: 1 s in nearly all lit, 15 s in half, 28.5 s in nearly all unlit, after the tone hidden', ...
    cuts(1) <= 0.06 * w && abs(cuts(2) - w / 2) <= 2 && cuts(3) >= 0.93 * w && strcmp(vis{3}, 'on') && strcmp(vis{4}, 'off'), ...
    sprintf('cut %s of %d px, shown %s', mat2str(cuts), w, strjoin(vis, '/')));
lb.update(statusAt(starts(3) + 15, starts, tl, tot)); im = lb.DrainImg.CData;
chk('T29 drain: the left part is the unlit pill, the right part the lit one (drains to the right)', ...
    isequal(im(:, 1:floor(w / 2) - 2, :), lb.DrainOff(:, 1:floor(w / 2) - 2, :)) && ...
    isequal(im(:, ceil(w / 2) + 2:end, :), lb.DrainOn(:, ceil(w / 2) + 2:end, :)), '');
lb.allOff();
chk('T29 drain: hidden after a session (allOff)', strcmp(lb.DrainImg.Visible, 'off'), '');
delete(uf);

% ------------------------------------------------------------- J. ROI / freezing lanes in the live bar (Sam, pick B1)
% (Sam, 2026-11-18: "in the saved videos, i like the timeline bars on the bottom marking ROI time and freezing. can we put
% this into the live view as well?"; B1 = two thin lanes under the timeline, full width, no labels; "the roi that the
% mouse is in must be color coded"; colours pick 3)
uf = uifigure('Visible', 'off', 'Position', [50 50 1280 200]);
ua = uiaxes(uf, 'Position', [10 10 1260 160]);
lb = FcxdLiveBar(ua);
lb.reset(tot, {}, 9, 9, 9);
p0 = lb.Pill(1).rect.Position; pl0 = lb.Play.YData;
% SV, November 19, 2026: I changed
% chk('T29 lanes off (no live tracking): the bar as before (80 high, pills at y 38, playhead 4-24, no lanes)', ...
%     lb.Hb == 80 && p0(2) == 38 && isequal(pl0, [4 24]) && isempty(fieldnames(lb.LaneH)), ...
%     sprintf('Hb %g, pills y %g, playhead %s', lb.Hb, p0(2), mat2str(pl0)));
% lb.Lanes = true; lb.reset(tot, {}, 9, 9, 9);
% p1 = lb.Pill(1).rect.Position;
% chk('T29 lanes on: the box 7 taller, pills 7 lower, the playhead runs down through both lanes', ...
%     lb.Hb == 87 && lb.boxHeight() == 87 && p1(2) == 45 && isequal(lb.Play.YData, [4 31]) && ...
%     all(isfield(lb.LaneH, {'plat', 'rew', 'frz'})), sprintf('Hb %g, pills y %g, playhead %s', lb.Hb, p1(2), mat2str(lb.Play.YData)));
% to this:  (v1.6.9, on purpose: Sam's rows design, fcxd_bar_layout: the playhead from y 1 (above the pump row) to under
% the shock (24) or the FREEZING row (35); the rows add 12 (dy), pills at 38 or 50)
chk('T29 lanes off (no live tracking): 80 high, pills at y 38, playhead 1-24, no ROI / freezing rows', ...
    lb.Hb == 80 && p0(2) == 38 && isequal(pl0, [1 24]) && isempty(fieldnames(lb.LaneH)), ...
    sprintf('Hb %g, pills y %g, playhead %s', lb.Hb, p0(2), mat2str(pl0)));
lb.Lanes = true; lb.reset(tot, {}, 9, 9, 9);
p1 = lb.Pill(1).rect.Position;
chk('T29 rows on: the box 12 taller, pills 12 lower, the playhead runs down through both rows', ...
    lb.Hb == 92 && lb.boxHeight() == 92 && p1(2) == 50 && isequal(lb.Play.YData, [1 35]) && ...
    all(isfield(lb.LaneH, {'plat', 'rew', 'frz'})), sprintf('Hb %g, pills y %g, playhead %s', lb.Hb, p1(2), mat2str(lb.Play.YData)));
%
ch = ua.Children;   % the top first (drawing order = creation order in R2020b app windows)
chk('T29 lanes: drawn under the playhead and the poke ticks', find(ch == lb.Play) < find(ch == lb.LaneH.plat) && ...
    find(ch == lb.PokeLine) < find(ch == lb.LaneH.frz), '');
tt = (0:0.02:600)';
pIn = tt >= 100 & tt < 200; rIn = tt >= 300 & tt < 320; fzz = (tt >= 150 & tt < 160) | (tt >= 400 & tt < 410);
pc = [56 214 232] / 255; rc = [236 96 196] / 255;
lb.setLanes(tt, pIn, rIn, fzz, pc, rc);
tp = @(s) lb.X0 + s / lb.D * (lb.X1 - lb.X0);
Vp = lb.LaneH.plat.Vertices; Vr = lb.LaneH.rew.Vertices; Vf = lb.LaneH.frz.Vertices;
% SV, November 19, 2026: I changed
% okP = size(lb.LaneH.plat.Faces, 1) == 1 && abs(min(Vp(:, 1)) - tp(100)) < 0.5 && abs(max(Vp(:, 1)) - tp(200)) < 0.5 && min(Vp(:, 2)) == 25;
% okR = size(lb.LaneH.rew.Faces, 1) == 1 && abs(min(Vr(:, 1)) - tp(300)) < 0.5 && min(Vr(:, 2)) == 25;
% okF = size(lb.LaneH.frz.Faces, 1) == 2 && min(Vf(:, 2)) == 28.5 && abs(min(Vf(:, 1)) - tp(150)) < 0.5;
% to this:  (v1.6.9: the rows' tops are fcxd_bar_layout roiY(1) 24 and frzY(1) 30)
BLt = fcxd_bar_layout();
okP = size(lb.LaneH.plat.Faces, 1) == 1 && abs(min(Vp(:, 1)) - tp(100)) < 0.5 && abs(max(Vp(:, 1)) - tp(200)) < 0.5 && min(Vp(:, 2)) == BLt.roiY(1);
okR = size(lb.LaneH.rew.Faces, 1) == 1 && abs(min(Vr(:, 1)) - tp(300)) < 0.5 && min(Vr(:, 2)) == BLt.roiY(1);
okF = size(lb.LaneH.frz.Faces, 1) == 2 && min(Vf(:, 2)) == BLt.frzY(1) && abs(min(Vf(:, 1)) - tp(150)) < 0.5;
%
chk('T29 lanes: runs at their times (platform 100-200 s and reward 300-320 s in lane 1, 2 freezing runs in lane 2)', ...
    okP && okR && okF, sprintf('platform %d, reward %d, freezing %d', okP, okR, okF));
chk('T29 lanes: platform cyan, reward pink, freezing red (as on the video)', isequal(lb.LaneH.plat.FaceColor, pc) && ...
    isequal(lb.LaneH.rew.FaceColor, rc) && isequal(lb.LaneH.frz.FaceColor, fcxd_palette().shock / 255), '');
lb.setLanes(tt(1:10), false(10, 1), [], false(10, 1), [], []);
chk('T29 lanes: nothing in an ROI = empty lanes, no error', isempty(lb.LaneH.plat.Faces) && isempty(lb.LaneH.rew.Faces), '');
delete(uf);

% ------------------------------------------------------------- G. the TONE pill drains to the right (the video bar)
if isempty(ffmpeg)
    chk('T29 video drain: SKIPPED (no ffmpeg)', true, '');
else
    vd = fullfile(o.dir, 't29_drain'); if isfolder(vd), rmdir(vd, 's'); end
    mkdir(vd);
    ev = struct('csPlus', [1 4], 'csMinus', zeros(0, 2), 'shock', zeros(0, 2), 'duration', 6, 'soundOff', false);
    lgv = struct('rewardIntervals', zeros(0, 2), 'pokeIntervals', zeros(0, 2));
    J = fcxd_build_encode_job('__sleekFilter__', struct('ev', ev, 'log', lgv, ...
        'probe', struct('width', 640, 'height', 480, 'duration', 6), 'workDir', vd, 'prefix', 'T29'));
    fs = fullfile(vd, 'filter.txt'); fid = fopen(fs, 'w'); fprintf(fid, '%s', J.filter); fclose(fid);
    a = sprintf('"%s" -y -v error -f lavfi -i color=c=0x404040:s=640x480:r=10:d=6', ffmpeg);
    for q = 1:numel(J.inputs), a = sprintf('%s -loop 1 -i "%s"', a, J.inputs{q}); end
    a = sprintf('%s -/filter_complex "%s" -map [vout] -pix_fmt rgb24 -frames:v 60 "%s"', a, fs, fullfile(vd, 'f%03d.png'));
    [st, out] = system(a);
    % SV, November 19, 2026: I changed
    % C = fcxd_palette(); px = @(im, x) double(squeeze(im(51, x + 1, :)))';   % row y 50 (pill centre), 0-based x
    % to this:  (v1.6.9: the pills sit fcxd_bar_layout dy (12) lower: centre y 62)
    C = fcxd_palette(); yP = 50 + fcxd_bar_layout().dy;
    px = @(im, x) double(squeeze(im(yP + 1, x + 1, :)))';   % row y 62 (pill centre), 0-based x
    %
    near = @(v, c) norm(v - c) < 45;
    if st == 0 && isfile(fullfile(vd, 'f060.png'))
        fr = @(t) imread(fullfile(vd, sprintf('f%03d.png', round(t * 10) + 1)));
        L1 = px(fr(1.1), 22); R1 = px(fr(1.1), 76);
        L2 = px(fr(2.5), 22); R2 = px(fr(2.5), 76);
        L3 = px(fr(3.9), 22); R3 = px(fr(3.9), 76);
        L4 = px(fr(5.0), 22); R4 = px(fr(5.0), 76);
        res = sprintf('1.1 s %s %s | 2.5 s %s %s | 3.9 s %s %s | 5 s %s %s', mat2str(L1), mat2str(R1), mat2str(L2), ...
            mat2str(R2), mat2str(L3), mat2str(R3), mat2str(L4), mat2str(R4));
        ok = near(L1, C.tone) && near(R1, C.tone) && near(L2, C.panel) && near(R2, C.tone) && ...
            near(L3, C.panel) && near(R3, C.panel) && near(L4, C.panel) && near(R4, C.panel);
    else
        ok = false; res = out;
    end
    chk('T29 video drain: tone 1-4 s; lit at 1.1 s, left half unlit at 2.5 s, all unlit at 3.9 s and after', ok, res);
end

% ------------------------------------------------------------- H. ROI entries: in or out at least 1 s (Sam's setting)
fz = 50; tt = (0:1 / fz:20)';
seg = @(a, b) tt >= a & tt < b;
v = @(in, m) numel(FcxdLiveTracker.visits(in, tt, m));
chk('T29 entries: a 0.5-s dip in does not count at 1 s (did before: minSec 0)', v(seg(2, 2.5), 1) == 0 && v(seg(2, 2.5), 0) == 1, '');
chk('T29 entries: two 3-s visits with a 0.4-s step out = 1 entry; with a 1.5-s step out = 2', ...
    v(seg(2, 5) | seg(5.4, 8.4), 1) == 1 && v(seg(2, 5) | seg(6.5, 9.5), 1) == 2, '');
chk('T29 entries: a visit still going counts once it reaches 1 s (0.8 s: not yet; 1.2 s: yes)', ...
    v(seg(19.2, 21), 1) == 0 && v(seg(18.8, 21), 1) == 1, '');
chk('T29 entries: 2 s is stricter than 1 s (a 1.5-s visit counts at 1 s, not at 2 s)', ...
    v(seg(3, 4.5), 1) == 1 && v(seg(3, 4.5), 2) == 0, '');
s0 = FcxdLiveTracker.visits(seg(2, 2.3) | seg(2.5, 6), tt, 1);
chk('T29 entries: the entry is dated at the visit''s first frame (2.0 s, the flicker before it joins the visit)', ...
    numel(s0) == 1 && abs(tt(s0) - 2) < 0.03, mat2str(tt(s0)));
app = FCXD_SVv1('simulate', 'quiet');
chk('T29 entries setting: QuickTrack setup has it, 1 s by default, and the tracker uses it', ...
    isfield(app.U.setup, 'entryMin') && app.U.setup.entryMin.Value == 1 && app.Live.EntryMinSec == 1, '');
app.setEntryMin(2);
chk('T29 entries setting: 2 s goes to the settings and the tracker (and the saved track, for the video''s bar)', ...
    app.P.trk.entryMinSec == 2 && app.Live.EntryMinSec == 2, '');

% ------------------------------------------------------------- I. Cancel start in the loading window (Sam)
root = fullfile(o.dir, 't29_cancel'); if ~isfolder(root), mkdir(root); end
app.setP('dataDir', root); app.U.dataDir.Value = root;
app.setP('exp_ID', 'T29_sham_HabD1_SV_Nov18');
app.setP('cs_dur', 1); app.setP('us_dur', 0.5); app.setP('t_baseline', 0.5);
app.setP('min_trial_int', 1); app.setP('max_trial_int', 1); app.setP('postHoldTime', 0.5);
app.setP('run_PG', 1); app.setP('doReward', 0); app.setP('boxDir', ''); app.setP('compressNow', false);
app.clearEvents(); app.U.evCS.Value = 'CS+'; app.U.evShock.Value = 'No'; app.U.evRepeat.Value = 1; app.addEvent();
app.checkDisk(true);
CS = struct('btn', '', 'vis', '', 'pressed', false);
tc = timer('ExecutionMode', 'fixedSpacing', 'Period', 0.05, 'BusyMode', 'drop', 'TimerFcn', @(~, ~) pressCancel());
start(tc);
app.launch();
stop(tc); delete(tc);
R = app.LastResult; lg = cellstr(app.U.log.Value);
chk('T29 Cancel start: the loading window shows a "Cancel start" button', CS.pressed && strcmp(CS.btn, 'Cancel start') && ...
    strcmp(CS.vis, 'on'), sprintf('%s (%s)', CS.btn, CS.vis));
chk('T29 Cancel start: the start stops before the session clock, no "failed" box, the log says cancelled', ...
    isstruct(R) && isfield(R, 'aborted') && R.aborted && R.startFailed && ~R.ok && isempty(app.Fin.mode) && ...
    any(contains(lg, 'Start cancelled (Cancel start)')) && ~app.Running, strjoin(lg(contains(lg, 'Start')), ' | '));
avis = dir(fullfile(root, '**', '*.avi')); inSess = avis(~contains({avis.folder}, 'failed_start'));
chk('T29 Cancel start: no recording left in the session folder (any start files in failed_start_*)', isempty(inSess), ...
    sprintf('%d .avi outside failed_start', numel(inSess)));
app.launch();
chk('T29 after a Cancel start, the next Launch runs normally', isstruct(app.LastResult) && app.LastResult.ok, '');

% ------------------------------------------------------------- K. ROI colours, Confirm ROIs blue / grey, lanes in a session
% (Sam: "the colors just shouldn't match the poke pump colors", pick 3; "the confirm ROIs button, have it be blue when
% ROIs haven't been confirmed yet, but have it be grey when already confirmed. dont grey it out")
C8 = [56 214 232; 236 96 196; 184 226 68];   % platform, reward, port
cNow = round(255 * [app.roiColor('platform', 1); app.roiColor('reward', 1); app.roiColor('port', 1)]);
Cp = fcxd_palette(); evc = [Cp.poke; Cp.pump; Cp.tone; Cp.shock; Cp.laser; Cp.light];
chk('T29 ROI colours (pick 3): platform cyan, reward pink, port lime; none is an event colour', ...
    isequal(cNow, C8) && ~any(ismember(C8, evc, 'rows')), mat2str(cNow));
lanes0 = ~app.LiveBar.Lanes && app.LiveBar.Hb == 80;   % (the sessions above had no live tracking)
cam = app.H.cam;
app.setP('exp_ID', 'T29_sham_HabD2_SV_Nov18'); app.U.expID.Value = 'T29_sham_HabD2_SV_Nov18';
cam.SimScene = struct('on', true, 'empty', true);
while ~isempty(app.Rois), app.roiDeleteNamed(app.Rois(1).name); end   % (any ROIs from the test settings)
app.roiMake('platform', 'rectangle', [262 334 100 100], false);
app.roiMake('reward', 'rectangle', [800 340 120 120], false);
b = app.U.roiConfirm; c1 = b.BackgroundColor; f1 = b.FontColor;
app.roiConfirm();                       % box empty: confirms, takes the Day's photo
c2 = b.BackgroundColor; f2 = b.FontColor; e2 = char(b.Enable);
app.roiChanged();                       % what moving an ROI does: not confirmed any more
c3 = b.BackgroundColor;
app.roiConfirm('keep');
c4 = b.BackgroundColor;
chk('T29 Confirm ROIs: blue until confirmed, then grey (still clickable), blue again when an ROI changes', ...
    isequal(c1, [0.18 0.44 0.86]) && isequal(f1, [1 1 1]) && isequal(c2, [0.96 0.96 0.96]) && isequal(f2, [0 0 0]) && ...
    strcmp(e2, 'on') && isequal(c3, c1) && isequal(c4, c2), sprintf('%s -> %s (%s) -> %s -> %s', mat2str(c1), mat2str(c2), e2, mat2str(c3), mat2str(c4)));
Tt = app.U.tiles;
chk('T29 ROI colours: the drawn ROIs and the Run tab tile titles are the new colours', ...
    isequal(round(255 * app.Rois(1).h.Color), C8(1, :)) && isequal(round(255 * Tt(1).title.FontColor), C8(1, :)) && ...
    isequal(round(255 * Tt(2).title.FontColor), C8(2, :)) && isequal(round(255 * Tt(3).title.FontColor), C8(3, :)), '');
cam.SimScene.empty = false;
app.P.trk.liveOn = true; app.P.trk.confirmed = true;
app.setP('cs_dur', 3); app.setP('t_baseline', 6); app.setP('postHoldTime', 3);
app.setP('statsBar', true);   % (the video gets the bottom bar, so the map gets both bars: section M)
app.launch();
R = app.LastResult; lb = app.LiveBar; lg = cellstr(app.U.log.Value);
nRuns = NaN; colOk = false;
if isfield(lb.LaneH, 'plat') && isvalid(lb.LaneH.plat)
    nRuns = size(lb.LaneH.plat.Faces, 1) + size(lb.LaneH.rew.Faces, 1) + size(lb.LaneH.frz.Faces, 1);
    colOk = isequal(round(255 * lb.LaneH.plat.FaceColor), C8(1, :)) && isequal(round(255 * lb.LaneH.rew.FaceColor), C8(2, :));
end
% SV, November 19, 2026: I changed
% chk('T29 lanes in a session with live tracking: off before, on now (87 high), the lanes in the ROI colours, no lane errors', ...
%     lanes0 && isstruct(R) && R.ok && app.Live.N > 100 && lb.Lanes && lb.Hb == 87 && colOk && ~any(contains(lg, 'Live bar lanes')), ...
%     sprintf('before %d, %d frames tracked, %d runs drawn, colours %d, session clock %.2f s after the camera', lanes0, app.Live.N, nRuns, colOk, app.LiveT0));
% to this:  (v1.6.9, on purpose: the rows make the box 92 high)
chk('T29 rows in a session with live tracking: off before, on now (92 high), the rows in the ROI colours, no row errors', ...
    lanes0 && isstruct(R) && R.ok && app.Live.N > 100 && lb.Lanes && lb.Hb == 92 && colOk && ~any(contains(lg, 'Live bar lanes')), ...
    sprintf('before %d, %d frames tracked, %d runs drawn, colours %d, session clock %.2f s after the camera', lanes0, app.Live.N, nRuns, colOk, app.LiveT0));
%
chk('T29 lanes: the session clock starts 0-10 s after the camera (tracker times -> the bar''s clock)', ...
    app.LiveT0 >= 0 && app.LiveT0 < 10, sprintf('%.2f s', app.LiveT0));
g = app.U.liveGrid; w = g.Parent.InnerPosition(3) - sum(g.Padding([1 3])); rh = g.RowHeight{1};
% SV, November 19, 2026: I changed
% chk('T29 lanes: the live bar''s row is sized for the taller box (87/640 of the width + 8)', ...
%     abs(rh - max(60, min(220, round(w * 87 / 640) + 8))) <= 1, sprintf('row %g px, width %g px', rh, w));
% to this:  (v1.6.9: 92)
chk('T29 rows: the live bar''s row is sized for the taller box (92/640 of the width + 8)', ...
    abs(rh - max(60, min(220, round(w * 92 / 640) + 8))) <= 1, sprintf('row %g px, width %g px', rh, w));
%

% ------------------------------------------------------------- M. the QuickTrack map: ROI outlines, then the video's bars
% (Sam: "i want the ROI markers above the tracklength so i can see them properly"; "for the quicktrack image that is
% saved, you can add the completed experiment info bars at top and bottom"; picks A (full size) + "when the video is made")
[~, an] = fileparts(R.aviPath);
% SV, November 20, 2026: I changed
% mapP = fullfile(fileparts(R.matPath), 'quicktrack', [an '_track_freezing_map.png']);
% to this:  (v1.7.1, on purpose: the folder is QuickTrack now, Sam; the strcmp below compares the job's path exactly)
mapP = fullfile(fileparts(R.matPath), FCXD_SVv1.QtDir, [an '_track_freezing_map.png']);
%
M0 = imread(mapP);
nPl = sum(all(M0 == reshape(uint8(C8(1, :)), 1, 1, 3), 3), 'all');
nDk = sum(all(M0 == reshape(uint8(Cp.dark), 1, 1, 3), 3), 'all');
% (Sam: "i dont like the black border surrounding the ROI", "no i think 3 px": 3 px, no edge)
chk('T29 map: the platform outline 3 px (was 2), no dark edge (100 x 100 px platform: >1100 outline px)', ...
    nPl > 1100 && nDk < 50, sprintf('%d outline px, %d dark-edge px', nPl, nDk));
sh = fcxd_stats_bar('stripHeight');
f2 = fcxd_map_bars_filter(76, 108, 1024, 768, sh); f1 = fcxd_map_bars_filter(0, 108, 1024, 768, sh);
f0 = fcxd_map_bars_filter(76, 0, 1024, 768, 0);
chk('T29 map bars filter: top bar, timelines, map, tiles; without a top bar (Camera only) or a bottom bar, the rest', ...
    contains(f2, 'split=3') && contains(f2, '[bt][st][mp][bb]vstack=inputs=4') && contains(f1, '[st][mp][bb]vstack=inputs=3') && ...
    contains(f0, '[bt][mp]vstack=inputs=2') && ~contains(f0, 'split'), f2);
j = app.Jobs(end); J = jsondecode(fileread(j.jobFile));
chk('T29 map: the video job carries the map without its pill (in its own scratch folder) and the bars filter', ...
    ~isempty(J.mapFilter) && isfile(J.mapClean) && startsWith(J.mapClean, J.scratchDir) && strcmp(J.mapOut, mapP), ...
    sprintf('%s | %s', J.mapClean, J.mapOut));
app.setRunHold('compress', 'Run');
st = struct('state', '', 'message', ''); t0 = tic;
while toc(t0) < 600
    pause(2);
    try st = jsondecode(FCXD_SVv1.readJson(j.statusPath)); catch, end
    if any(strcmp(st.state, {'done', 'failed'})), break; end
end
M1 = []; if isfile(mapP), M1 = imread(mapP); end
% SV, November 19, 2026: I changed
% % (top bar 76 -> 122 px, timelines 38 -> 60, map 768, tiles 70 -> 112; Sam: "all the timelines should go on the top")
% chk('T29 map after the video job: 1024 wide, top bar + timelines (182 px) above the 768-px map, tiles (112 px) below', ...
%     strcmp(st.state, 'done') && isequal(size(M1), [122 + 60 + 768 + 112, 1024, 3]), ...
%     sprintf('job %s after %.0f s, map %s', st.state, toc(t0), mat2str(size(M1))));
% if ~isempty(M1) && size(M1, 1) == 1062
%     topDark = mean(double(M1(1:180, :, :)), 'all') < 60; botDark = mean(double(M1(end - 111:end, :, :)), 'all') < 70;
%     pill = reshape(uint8(Cp.panel), 1, 1, 3);
%     p0 = sum(all(M0(13:38, 12:600, :) == pill, 3), 'all'); p1 = sum(all(M1(182 + (13:38), 12:600, :) == pill, 3), 'all');
%     chk('T29 map after the video job: dark bars top and bottom, the map without the ID pill, the clean copy gone with the job', ...
%         topDark && botDark && p0 > 1000 && p1 < 50 && ~isfile(J.mapClean), ...
%         sprintf('top %d, bottom %d, pill px %d -> %d, clean copy gone %d', topDark, botDark, p0, p1, ~isfile(J.mapClean)));
%     % the timelines' empty tracks (the palette's track grey, nearly the full width) are rows under the top bar, and
%     % no such row is left at the bottom (the tiles' borders are a different grey; the simulated mouse may or may not
%     % visit the platform, so the runs on them are not counted on)
%     nearTk = @(A) sum(abs(double(A) - reshape(double(Cp.track), 1, 1, 3)), 3) <= 8;
%     rowsTop = sum(sum(nearTk(M1(123:182, :, :)), 2) > 600);
%     rowsBot = sum(sum(nearTk(M1(end - 111:end, :, :)), 2) > 600);
%     chk('T29 map: the PLAT / REW and FREEZING timelines are at the top (their tracks under the top bar, none at the bottom)', ...
%         rowsTop >= 10 && rowsBot <= 3, sprintf('full-width track rows: %d at the top, %d at the bottom', rowsTop, rowsBot));   % (1 blended tile-border row at the bottom on the 22:27 map)
% end
% to this:
% (v1.6.9, on purpose: the video's top bar is 88 px and holds every timeline (fcxd_bar_layout), the bottom bar is the
% tiles only (70). On the 1024-wide map: top 88 -> ~141 (ffmpeg rounds to even), map 768, tiles 70 -> 112; no strips)
tbH = round(fcxd_bar_layout().videoTopH * 1024 / 640 / 2) * 2;
okH = ~isempty(M1) && any(size(M1, 1) == (tbH + [-2 0 2]) + 768 + 112) && size(M1, 2) == 1024;
chk(sprintf('T29 map after the video job: 1024 wide, the top bar with every timeline (~%d px) above the 768-px map, tiles (112 px) below', tbH), ...
    strcmp(st.state, 'done') && okH, sprintf('job %s after %.0f s, map %s', st.state, toc(t0), mat2str(size(M1))));
if okH
    tH = size(M1, 1) - 768 - 112;                 % the top bar's real height on this map
    topDark = mean(double(M1(1:tH, :, :)), 'all') < 60; botDark = mean(double(M1(end - 111:end, :, :)), 'all') < 70;
    pill = reshape(uint8(Cp.panel), 1, 1, 3);
    p0 = sum(all(M0(13:38, 12:600, :) == pill, 3), 'all'); p1 = sum(all(M1(tH + (13:38), 12:600, :) == pill, 3), 'all');
    chk('T29 map after the video job: dark bars top and bottom, the map without the ID pill, the clean copy gone with the job', ...
        topDark && botDark && p0 > 1000 && p1 < 50 && ~isfile(J.mapClean), ...
        sprintf('top %d, bottom %d, pill px %d -> %d, clean copy gone %d', topDark, botDark, p0, p1, ~isfile(J.mapClean)));
    % the event timeline's track (the palette's track grey, the width of the timeline) is in the top bar; no such row at
    % the bottom (the ROI / freezing rows have no grey lane any more, so they are not counted on)
    nearTk = @(A) sum(abs(double(A) - reshape(double(Cp.track), 1, 1, 3)), 3) <= 8;
    % SV, November 20, 2026: I changed
    % rowsTop = sum(sum(nearTk(M1(1:round(tH / 2), :, :)), 2) > 600);
    % to this:  (the timeline = its track + the tone blocks drawn over it: a long tone in a short test session covers a
    % third of the track, ~560 grey px left on the 00:14 map, which was right)
    nearTn = @(A) sum(abs(double(A) - reshape(double(Cp.tone), 1, 1, 3)), 3) <= 12;
    T1 = M1(1:round(tH / 2), :, :);
    rowsTop = sum(sum(nearTk(T1) | nearTn(T1), 2) > 600);
    %
    rowsBot = sum(sum(nearTk(M1(end - 111:end, :, :)), 2) > 600);
    % SV, November 21, 2026: I changed
    % chk('T29 map: the timelines are at the top (the event track in the top bar, no timeline at the bottom)', ...
    %     rowsTop >= 3 && rowsBot <= 3, sprintf('full-width track rows: %d at the top, %d at the bottom', rowsTop, rowsBot));
    % to this:  (the v1.7.3 level-3 run found 2 rows at the top, the rerun 3: the count depends on the random test
    % session's events over the track. 2 still means "at the top": a timeline at the bottom would give 0 here)
    chk('T29 map: the timelines are at the top (the event track in the top bar, no timeline at the bottom)', ...
        rowsTop >= 2 && rowsBot <= 3, sprintf('full-width track rows: %d at the top, %d at the bottom', rowsTop, rowsBot));
    %
end
%

% ------------------------------------------------------------- L. Sam's tracking settings = defaults; ranges centred, no caps
% (Sam: "save whatever i have now as the default. make sure when i want to adjust it in the future, there is no ceiling
% or floor effect i might run into" ... "they should likely sit right in the middle of the slider range"; and the tip:
% "when working with dark mice, tracking work wayyyyy better when the ENTIRE backgrouind ... is white")
d = FcxdLiveTracker.defaultOptions();
chk('T29 tracking defaults = Sam''s rig settings of 2026-11-18 14:15 (K 3.6794, 14, 0.5974, 1312, 114, 3)', ...
    d.K == 3.6794 && d.MinContrast == 14 && d.RelContrast == 0.5974 && d.MinArea == 1312 && d.MaxJump == 114 && d.SmoothWin == 3, '');
nm5 = {'MinContrast', 'RelContrast', 'MinArea', 'MaxJump', 'SmoothWin'};
SU = app.U.setup;
% (the test app's settings come from the test MATLAB's own settings file, whose values need not be the defaults:
% the defaults are checked on sliderRange itself, the app's sliders on their current values)
cen0 = cellfun(@(n) abs(mean(FcxdLiveTracker.sliderRange(n, d.(n))) - d.(n)) < 1e-9, nm5);
chk('T29 each default sits in the middle of its slider''s range', all(cen0), ...
    strjoin(cellfun(@(n) sprintf('%s %s', n, mat2str(FcxdLiveTracker.sliderRange(n, d.(n)), 4)), nm5, 'UniformOutput', false), ' | '));
% (a value near a real limit can't sit in the middle: e.g. Threshold 10 gives [1 27], the floor is 1 grey level)
cen = cellfun(@(n) isequal(SU.sl.(n).s.Limits, FcxdLiveTracker.sliderRange(n, app.P.trk.(n))), nm5);
chk('T29 QuickTrack setup: each slider''s range is centred on its value, cut only at a real limit', all(cen), ...
    strjoin(cellfun(@(n) sprintf('%s %g %s', n, app.P.trk.(n), mat2str(SU.sl.(n).s.Limits, 4)), nm5, 'UniformOutput', false), ' | '));
s = SU.sl.MaxJump.s; hi0 = s.Limits(2);
app.trkSlider('MaxJump', hi0);                      % let go at the top
up = s.Limits(2) > hi0 && abs(mean(s.Limits) - app.P.trk.MaxJump) < 1e-9 && s.Value == app.P.trk.MaxJump;
lo1 = s.Limits(1);
app.trkSlider('MaxJump', lo1);                      % then at the bottom
down = s.Limits(1) < lo1 && abs(mean(s.Limits) - app.P.trk.MaxJump) < 1e-9;
chk('T29 let go at an end: the range re-centres on the value (top, then bottom), so there is always room', up && down, ...
    sprintf('top %g -> %s, bottom %g -> %s', hi0, mat2str(s.Limits), lo1, mat2str(s.Limits)));
app.trkSlider('RelContrast', 1);
chk('T29 a real limit stays: Animal filter tops out at 100% of the floor', SU.sl.RelContrast.s.Limits(2) == 1 && ...
    app.P.trk.RelContrast == 1, mat2str(SU.sl.RelContrast.s.Limits, 4));
app.P.trk.MinArea = 5000; app.syncSetupControls();
chk('T29 a value outside the range (Auto, saved settings) moves the range to it, centred', ...
    abs(mean(SU.sl.MinArea.s.Limits) - 5000) < 1e-9 && SU.sl.MinArea.s.Value == 5000, mat2str(SU.sl.MinArea.s.Limits));
Ra = struct('dark', 120, 'floor', 140, 'area', 8000, 'sigma', 1);
chk('T29 Auto is no longer capped by the old slider ends (Min size 2000 > 1500, Max speed 160 > 120)', ...
    FcxdLiveTracker.autoValue('MinArea', Ra, 80, 50) == 2000 && FcxdLiveTracker.autoValue('MaxJump', Ra, 80, 50) == 160, '');
chk('T29 QuickTrack setup: the dark-mouse tip (everywhere the mouse can go white)', isfield(SU, 'ebTip') && ...
    contains(SU.ebTip.Text, 'dark mice') && contains(SU.ebTip.Text, 'white'), SU.ebTip.Text);

% ------------------------------------------------------------- N. the lab logo under the Rig box (Sam, 2026-11-19)
% (Sam: "i want to put one in the open space below the rig window" ... "i like 1. just position it against the bottom
% of that open space")
lf = fullfile(fileparts(which('FCXD_SVv1')), 'branding', 'wilke_denardo_labs_logo.png');
okL = isfield(app.U, 'labLogo') && isvalid(app.U.labLogo);
det = 'no logo';
if okL
    LL = app.U.labLogo; lgp = LL.Parent;
    okL = isa(LL, 'matlab.ui.control.Image') && strcmp(LL.ImageSource, lf) && strcmp(LL.ScaleMethod, 'fit') && ...
        strcmp(LL.VerticalAlignment, 'bottom') && strcmp(LL.HorizontalAlignment, 'center') && ...
        lgp.Parent == app.U.leftCol && lgp.Layout.Row == 4 && isequal(lgp.Padding, [16 8 16 8]);
    det = sprintf('%s | row %d, padding %s, %s / %s', LL.ImageSource, lgp.Layout.Row, mat2str(lgp.Padding), ...
        LL.ScaleMethod, LL.VerticalAlignment);
end
chk('T29 lab logo: in the app folder, in the free row under the Rig box, against the bottom, fitted to the width', ...
    isfile(lf) && okL, det);
if okL
    app.setEditing(false); off1 = LL.Enable; app.setEditing(true); on1 = LL.Enable;
    chk('T29 lab logo: never faded while recording', strcmp(off1, 'on') && strcmp(on1, 'on'), sprintf('%s / %s', off1, on1));
end
closeApp(app);

sf = dir(FCXD_SVv1.settingsFile()); sf1 = 0; if ~isempty(sf), sf1 = sf.datenum; end
chk('T29 the real settings file was not written', sf1 == sf0, sprintf('%s -> %s', datestr(sf0), datestr(sf1)));

    function pressCancel()
        % presses the loading window's button once the start is going (step 1 or later)
        try
            if ~CS.pressed && strcmp(app.Fin.mode, 'start') && app.Fin.step >= 1
                CS.btn = char(app.Fin.ui.keep.Text); CS.vis = char(app.Fin.ui.buttons.Visible);
                CS.pressed = true;
                app.finishAnswer('keep');
            end
        catch
        end
    end

    function sample()
        % one look at the windows while the app starts: is the app window up before the start-up window says Ready?
        try
            figs = findall(groot, 'Type', 'figure');
            nm = arrayfun(@(f) char(f.Name), figs, 'UniformOutput', false);
            b = figs(strcmp(nm, 'FCXD_SVv1 starting'));
            % SV, November 21, 2026: I changed
            % m = figs(startsWith(nm, 'FCXD_SVv1 - Fear Conditioning'));
            % to this:  (v1.7.3: the title starts with the version name, FCXD_SVv1.7.3 - Fear Conditioning + Reward)
            m = figs(contains(nm, ' - Fear Conditioning'));
            %
            S.n = S.n + 1;
            if isempty(b), return; end
            S.bootSeen = S.bootSeen + 1;
            lb = findall(b(1), 'Type', 'uilabel');
            ready = any(startsWith(arrayfun(@(l) char(l.Text), lb, 'UniformOutput', false), 'Ready in'));
            if ~isempty(m) && ~ready
                if strcmp(m(1).Visible, 'on')
                    S.bad = S.bad + 1;
                    st = lb(arrayfun(@(l) strcmp(l.FontWeight, 'bold') && ~startsWith(char(l.Text), 'Starting'), lb));
                    if ~isempty(st), S.what{end+1} = char(st(1).Text); end
                else
                    S.mainHidden = S.mainHidden + 1;
                end
            end
        catch
        end
    end
end

function S = statusAt(el, starts, tl, total)
% a status struct like fcxd_run_session's, el seconds into a session with 30-s tones at starts (shock = last 2 s)
t0 = datenum(2026, 11, 18, 12, 0, 0);
dv = @(s) datevec(t0 + s / 86400);
rows = @(s) reshape(cell2mat(arrayfun(dv, s(:), 'UniformOutput', false)), [], 6);
S.startClock = datevec(t0); S.elapsed = el;
S.plan = struct('total', total, 'tone', [starts' starts' + tl], 'shock', [starts' + tl - 2, starts' + tl]);
S.ts.csp_on = rows(starts(starts <= el)); S.ts.csp_off = rows(starts(starts + tl <= el) + tl);
S.ts.csm_on = zeros(0, 6); S.ts.csm_off = zeros(0, 6);
S.ts.us_on = rows(starts(starts + tl - 2 <= el) + tl - 2); S.ts.us_off = rows(starts(starts + tl <= el) + tl);
inTone = any(el >= starts & el < starts + tl); inShock = any(el >= starts + tl - 2 & el < starts + tl);
S.pins = struct('D3', double(inTone), 'D4', double(inShock), 'D5', 0, 'D6', 0, 'D7', 0, 'D9', 1);
S.pokeTimes = zeros(1, 0); S.pumpTimes = zeros(1, 0); S.pokeOn = false; S.pumpOn = false;
S.event = sum(starts <= el); S.nEvents = numel(starts);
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

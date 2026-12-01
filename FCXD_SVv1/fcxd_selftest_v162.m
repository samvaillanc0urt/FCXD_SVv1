function fcxd_selftest_v162(o, chk)
%FCXD_SELFTEST_V162  T23 of fcxd_selftest: v1.6.2 (Sam on the rig, 2026-11-13).
%   A. Tracker numbers: entries split into tone / ITI, shocks avoided (k of n, "?" when the mouse was lost),
%      track in cm.
%   B. The app: 7 tiles (pick A) with the ROI colours, "mouse tracked %", track in cm; mask tools pick C
%      (tracking area = dragged rectangle / ellipse, Full picture); Whole track pick B while recording (50%);
%      version label "FCXD_SVv1.6.2 (13Nov2026)"; Session panel tightened (groups, tone box, panel height);
%      Video jobs controls active while recording; Box raw .avi to <Box>\<group>_<Day>\og_large_vids.
%
% SV, November 13, 2026: I added this file.
fprintf('\n--- T23: v1.6.2 (7 tiles, mask tools C, Session panel, Box raw folder) ---\n');

% ---------------------------------------------------------------- A. tracker numbers
fps = 50; T = 40;
tr = FcxdLiveTracker(); tr.Fps = fps; tr.PlannedSec = T;
B = zeros(768, 1024, 25, 'uint8');
for k = 1:25, B(:, :, k) = fcxd_live_scene([], struct('seed', k)); end
tr.setBackground(B);
pl = [262 334; 362 334; 362 434; 262 434];
tr.setRois({'platform'}, {pl});
n = T * fps;
for k0 = 1:4:n
    ks = k0:min(n, k0 + 3);
    ks = ks(~((ks - 1) / fps >= 34 & (ks - 1) / fps < 36));      % no frames 34-36 s: the mouse is "lost"
    if isempty(ks), continue; end
    F = zeros(768, 1024, numel(ks), 'uint8');
    for j = 1:numel(ks), F(:, :, j) = fcxd_live_scene((ks(j) - 1) / fps); end
    tr.step(F, (ks - 1)' / fps, ks');
end
% the mouse sits on the platform 15-25 s (fcxd_live_scene); tones 14-20 and 30-32 s; shocks:
% 18-20 (on the platform = avoided), 5-7 (on the circle = not), 34.5-35.5 (no frames = "?"), 39.5-45 (not over)
tones = [14 20; 30 32];
shocks = [18 20; 5 7; 34.5 35.5; 39.5 45];
R = tr.readouts(tones, shocks);
r = R.roi(1);
chk('T23 entries split into tone / ITI (counted where they start); they add up', r.entriesTone + r.entriesIti == r.entries && ...
    r.entries >= 1, sprintf('%d entries: %d tone, %d ITI', r.entries, r.entriesTone, r.entriesIti));
chk('T23 shocks avoided: 1 of 2 judged, 1 "?" (mouse lost), the unfinished shock not counted', ...
    R.shock.done == 3 && R.shock.avoided == 1 && R.shock.unknown == 1, ...
    sprintf('done %d, avoided %d, unknown %d', R.shock.done, R.shock.avoided, R.shock.unknown));
chk('T23 track length in cm (= 100 x m)', abs(R.trackCm - 100 * R.trackM) < 1e-9 && R.trackCm > 30, sprintf('%.0f cm', R.trackCm));

% Whole track pick B while recording: 2-px line, half see-through
tr.ShowDots = false;
fr = fcxd_live_scene(39); rgbIn = repmat(fr, 1, 1, 3);
wl = tr.decorate(rgbIn, true, true);
m = tr.WholeMask; [yy, xx] = find(m, 1);
% SV, November 13, 2026: I changed
% want = uint8(0.5 * double(squeeze(tr.WholeRGB(yy, xx, :))) + 0.5 * double(squeeze(rgbIn(yy, xx, :))));
% chk('T23 Whole track while recording: the line is half see-through (pick B)', isequal(squeeze(wl(yy, xx, :)), want), '');
% to this:  (v1.6.4, Sam: "can you make the live tracklength line more transparent": 30% line)
want = uint8(0.3 * double(squeeze(tr.WholeRGB(yy, xx, :))) + 0.7 * double(squeeze(rgbIn(yy, xx, :))));
chk('T23 Whole track while recording: the line is 30% (pick B, more see-through since v1.6.4)', isequal(squeeze(wl(yy, xx, :)), want), '');
%

chk('T23 version label "FCXD_SVv1.6.2 (13Nov2026)" (Sam''s style)', ...
    strcmp(FCXD_SVv1.versionLabel('1.6.2 (2026-11-13)'), 'FCXD_SVv1.6.2 (13Nov2026)') && ...
    startsWith(FCXD_SVv1.versionLabel(), 'FCXD_SVv1.'), FCXD_SVv1.versionLabel('1.6.2 (2026-11-13)'));

% Box: the raw .avi goes to <Box>\<group>_<Day>\og_large_vids (the job file says where)
s = struct('copyRawTo', 'X:\Box\sham_TrainD1\og_large_vids');
src = fileread(which('fcxd_start_encode'));
ps1 = fileread(fullfile(fileparts(which('FCXD_SVv1')), 'fcxd_job.ps1'));
chk('T23 Box raw folder: the job carries copyRawTo and the job script copies the raw .avi there', ...
    contains(src, 'J.copyRawTo') && contains(ps1, 'copyRawTo') && contains(ps1, 'Copy-Progress $f $rawTo') && ...
    ~isempty(s.copyRawTo), '');
[st, out] = system(['powershell.exe -NoProfile -NonInteractive -Command "$e = $null; ' ...
    '[void][System.Management.Automation.Language.Parser]::ParseFile(''' ...
    fullfile(fileparts(which('FCXD_SVv1')), 'fcxd_job.ps1') ''', [ref]$null, [ref]$e); $e.Count"']);
chk('T23 fcxd_job.ps1 parses (0 errors)', st == 0 && strcmp(strtrim(out), '0'), strtrim(out));

if ~o.ui, fprintf('  (app part skipped: needs ''ui'')\n'); return; end
% ---------------------------------------------------------------- B. the app
app = FCXD_SVv1('simulate', 'quiet');
app.Fig.WindowState = 'normal'; app.Fig.Position = [1 41 1920 1009];
drawnow;
root = fullfile(o.dir, 't23'); if ~isfolder(root), mkdir(root); end
app.setP('dataDir', root); app.U.dataDir.Value = root;
chk('T23 version label at the top of the Session panel', strcmp(app.U.version.Text, FCXD_SVv1.versionLabel()), app.U.version.Text);
% Session panel: related lines in one small grid each, the tone box only as tall as its tab needs
gA = app.U.dataDir.Parent; gC = app.U.boxDir.Parent;
tabRow = app.U.sessionOuter.tabRow; gl = app.U.sessionOuter.grid;
h1 = gl.RowHeight{tabRow};
app.U.stimTabs.SelectedTab = app.U.stimTabs.Children(3); app.fitStimTabs();     % FM1: 3 fields
h3 = gl.RowHeight{tabRow};
app.U.stimTabs.SelectedTab = app.U.stimTabs.Children(1); app.fitStimTabs();
lr = app.U.leftCol.RowHeight;
chk('T23 Session panel: Record to + Disk and Copy to Box + hint grouped tight; tone box sized to its tab; box ends at its content', ...
    gA == app.U.diskLabel.Parent && gA.RowSpacing <= 2 && gC == app.U.boxHint.Parent && ...
    gC.RowSpacing <= 2 && h1 == 56 && h3 == 108 && isnumeric(lr{1}) && lr{1} < 700 && strcmp(lr{end}, '1x'), ...
    sprintf('tone %d px, FM %d px, panel %g px', h1, h3, lr{1}));
% Sam: the raw .avi checkbox "is more related to video jobs background ... give it a more descriptive name"
app.setP('boxDir', 'X:\FakeBox'); app.setP('copyRaw', true);
% SV, November 16, 2026: I changed
% w1 = strcmp(app.U.rawWarn.Visible, 'on') && app.U.jobGrid.RowHeight{app.U.upHintRow} > 40;
% to this:  (v1.6.6: the raw box and its warning moved under Copy to Box in the Session panel, row 5 of its grid)
% SV, November 17, 2026: I changed
% w1 = strcmp(app.U.rawWarn.Visible, 'on') && app.U.videoGrid.RowHeight{5} > 20;
% to this:  (v1.6.7, pick V1: raw .avi is in the Upload gear's menu; the Upload line turns amber with the warning)
w1 = strcmp(app.U.rawItem.Checked, 'on') && contains(app.U.uploadSum.Text, 'raw .avi (~50 GB)') && ...
    strcmp(app.U.uploadSum.Tooltip, strtrim(app.U.rawWarn.Text));
%
%
app.setP('copyRaw', false); app.setP('boxDir', '');
% SV, November 17, 2026: I changed
% w0 = strcmp(app.U.rawWarn.Visible, 'off') && strcmp(app.U.uploadHint.Visible, 'on') && strcmp(app.U.copyRaw.Enable, 'off');
% % SV, November 16, 2026: I changed the name below (v1.6.6: the box is in the Session panel now)
% chk('T23 raw .avi checkbox (Session panel since v1.6.6), clearer name; its warning shows only while it will upload', ...
%     app.U.copyRaw.Parent == app.U.jobRawGrid && startsWith(app.U.copyRaw.Text, 'Also upload the raw .avi to Box') && w1 && w0, app.U.copyRaw.Text);
% to this:  (v1.6.7, pick V1)
w0 = strcmp(app.U.rawItem.Checked, 'off') && strcmp(app.U.rawItem.Enable, 'off') && ...
    startsWith(app.U.uploadSum.Text, 'Set Copy to Box first');
chk('T23 raw .avi (Upload gear menu since v1.6.7); its warning shows only while it will upload; greyed without Box', ...
    startsWith(app.U.rawItem.Text, 'Also upload the raw .avi') && w1 && w0, app.U.uploadSum.Text);
%
exportapp(app.Fig, fullfile(o.dir, 'v162_session_panel.png'));
% 7 tiles, titles in the ROI colours
cam = app.H.cam;
cam.SimScene = struct('on', true, 'empty', true);
app.emptyBoxPhoto(); cam.SimScene.empty = false;
for k = numel(app.Rois):-1:1, if isvalid(app.Rois(k).h), delete(app.Rois(k).h); end, end
app.Rois = app.Rois([]);
app.roiMake('platform', 'rectangle', [262 334 100 100], false);
app.roiMake('reward', 'ellipse', [800 400 60 60 0], false);
app.roiMake('port', 'rectangle', [900 300 60 60], false);
% SV, November 13, 2026: I changed
% app.roiConfirm();
% to this:  (v1.6.4: Confirm ROIs also takes the empty box photo; the mouse is in, so keep the earlier one)
app.roiConfirm('keep');
%
L = app.Live; L.reset(); L.Fps = 50; L.PlannedSec = 40;
L.setRois({'platform', 'reward', 'port'}, {pl, app.Rois(2).h.Vertices, [900 300; 960 300; 960 360; 900 360]});
for k = 1:1500, L.step(fcxd_live_scene((k - 1) / 50), (k - 1) / 50, k); end
app.LiveTones = [14 20]; app.LiveShocks = [18 20];
app.updateTiles(true); drawnow;
app.U.midTabs.SelectedTab = app.U.liveTab; app.onMidTab(); drawnow;
exportapp(app.Fig, fullfile(o.dir, 'v162_tiles_filled.png'));
Tt = app.U.tiles;
titles = arrayfun(@(t) t.title.Text, Tt, 'UniformOutput', false);
colOk = isequal(Tt(1).title.FontColor, app.Rois(1).h.Color) && isequal(Tt(2).title.FontColor, app.Rois(2).h.Color) && ...
    isequal(Tt(3).title.FontColor, app.Rois(3).h.Color);
% SV, November 13, 2026: I changed
% chk('T23 7 tiles: PLATFORM, REWARD (HEAD), PORT (HEAD), TRACK, SPEED, FREEZING, SHOCKS AVOIDED; titles in the ROI colours', ...
%     numel(Tt) == 7 && strcmp(titles{1}, 'PLATFORM') && strcmp(titles{2}, 'REWARD (HEAD)') && strcmp(titles{3}, 'PORT (HEAD)') && ...
% to this:  (v1.6.4, Sam: no head point; every zone by MidBack)
% SV, November 17, 2026: I changed
% chk('T23 7 tiles: PLATFORM, REWARD, PORT, TRACK, SPEED, FREEZING, SHOCKS AVOIDED; titles in the ROI colours', ...
%     numel(Tt) == 7 && strcmp(titles{1}, 'PLATFORM') && strcmp(titles{2}, 'REWARD') && strcmp(titles{3}, 'PORT') && ...
%     strcmp(titles{4}, 'TRACK') && strcmp(titles{5}, 'SPEED') && strcmp(titles{6}, 'FREEZING') && ...
%     strcmp(titles{7}, 'SHOCKS AVOIDED') && colOk, strjoin(titles, ' | '));
% to this:  (v1.6.7, Sam's pick I3: the FREEZING title has a space each side, for its red label while freezing)
titles = strtrim(titles);
chk('T23 7 tiles: PLATFORM, REWARD, PORT, TRACK, SPEED, FREEZING, SHOCKS AVOIDED; titles in the ROI colours', ...
    numel(Tt) == 7 && strcmp(titles{1}, 'PLATFORM') && strcmp(titles{2}, 'REWARD') && strcmp(titles{3}, 'PORT') && ...
    strcmp(titles{4}, 'TRACK') && strcmp(titles{5}, 'SPEED') && strcmp(titles{6}, 'FREEZING') && ...
    strcmp(titles{7}, 'SHOCKS AVOIDED') && colOk, strjoin(titles, ' | '));
%
%
chk('T23 tile texts: entries "n tone . n ITI", track in cm, "mouse tracked N%", speed avg, shocks k/n', ...
    contains(Tt(1).sub2.Text, 'tone') && contains(Tt(1).sub2.Text, 'ITI') && endsWith(Tt(4).val.Text, ' cm') && ...
    startsWith(Tt(4).sub.Text, 'mouse tracked') && startsWith(Tt(5).sub.Text, 'avg') && ...
    ~isempty(regexp(Tt(7).val.Text, '^\d+/\d+$', 'once')), ...
    sprintf('%s | %s | %s | %s | %s', Tt(1).sub2.Text, Tt(4).val.Text, Tt(4).sub.Text, Tt(5).sub.Text, Tt(7).val.Text));
% mask tools pick C: the tracking area is a dragged rectangle / ellipse
app.showTrackingSetup(true);
S = app.U.setup;
ev = @(x, y) struct('HitObject', S.resImg, 'IntersectionPoint', [x y 0]);
app.setTool('areaRect');
app.setupMouse('down', ev(100, 80)); app.setupMouse('move', ev(500, 400));
mid = numel(S.resPts.XData) == 5;
app.setupMouse('move', ev(900, 700)); app.setupMouse('up', ev(900, 700));
okR = size(app.Live.Area, 1) == 4 && isequal(app.Live.Area, [100 80; 900 80; 900 700; 100 700]) && strcmp(app.Brush.tool, 'view');
app.setTool('areaEll');
app.setupMouse('down', ev(100, 80)); app.setupMouse('move', ev(900, 700)); app.setupMouse('up', ev(900, 700));
okE = size(app.Live.Area, 1) == 72 && ~app.Live.P.mask(1, 1);
app.clearArea();
chk('T23 tracking area (pick C): press-drag-release a rectangle or an ellipse on the photo; Full picture clears it', ...
    mid && okR && okE && isempty(app.P.trk.area) && isfield(S, 'areaRect') && isfield(S, 'areaEll') && ~isfield(S, 'area'), '');
chk('T23 no error caught in the mouse handling', isempty(app.PointerErr), app.PointerErr);
exportapp(app.Fig, fullfile(o.dir, 'v162_setup.png'));
app.showTrackingSetup(false);
% Video jobs controls stay active while recording (Sam: "should be active during a session and not faded")
app.setEditing(false);
en = cellfun(@(f) strcmp(app.U.(f).Enable, 'on'), {'compressNowBtn', 'uploadNowBtn', 'pauseBtn', 'cpuText'});
app.setEditing(true);
chk('T23 while recording: Compress now, Upload now, Pause and the CPU bar stay active', all(en), mat2str(en));
app.U.midTabs.SelectedTab = app.U.liveTab; app.onMidTab(); drawnow;
exportapp(app.Fig, fullfile(o.dir, 'v162_run_tiles.png'));
delete(app.Fig);
end

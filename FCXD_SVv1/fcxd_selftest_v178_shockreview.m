function fcxd_selftest_v178_shockreview(o, chk)
% SV, December 8, 2026: I added this file (v1.7.8, T40).
% Sam: "review the successful shock avoids at the end of the session ... a 4sec clip of each 2sec shock (1sec before and 1
% after) ... two buttons that say avoided or shocked, and whichever the computer assigned previously would be highlighted
% ... i need to be able to have accurate shocks avoided counts", a Review button on the SHOCKS AVOIDED tile, "all shocks
% from that session", normal speed. Design: design\v178 Shock review (Sam 2026-12-08).md
% A small made-up session under the test folder: a 20 s video (640 x 640, 88-px top bar, 480-px picture) with a platform
% and a "mouse" that stays on it for shock 1 (5-7 s) and steps off for shock 2 (12-14 s), its .mat, and its live track.
% Nothing outside the test folder is read or written; the Box copy goes to a fake Box folder in the test folder.
fprintf('\n--- T40: v1.7.8 shock review ---\n');
root = fullfile(o.dir, 't40');
if isfolder(root), rmdir(root, 's'); end
id = 'T40_sham_TrainD1_SV_Dec8';
d = makeSession(fullfile(root, 'exp', 'sham_TrainD1', id), id, false);

% A. the session's shocks and the computer's verdicts
R = fcxd_shock_review('load', d);
on = [R.shocks.on_s];
chk('T40 load: 2 shocks on the video''s timeline (5 s, 12 s), in CS+ 1 and 2', R.ok && numel(R.shocks) == 2 && ...
    all(abs(on - [5 12]) < 0.05) && isequal([R.shocks.tone], [1 2]), sprintf('%s | on %s', R.msg, mat2str(on, 3)));
chk('T40 the computer''s verdicts (the Run tab''s rule on the live track): stayed on = avoided, stepped off = shocked', ...
    isequal({R.shocks.computer}, {'avoided', 'shocked'}), strjoin({R.shocks.computer}, ','));
c = R.crop;
chk('T40 the clip area is a square around the platform, inside the camera picture (not the info bars)', ...
    c(3) == c(4) && c(1) <= 280 && c(1) + c(3) >= 340 && c(2) >= 89 && c(2) <= 300 && c(2) + c(4) - 1 <= 568, mat2str(c));
C = fcxd_shock_review('counts', R);
chk('T40 counts before review: avoided 1/2, computer 1/2', C.avoided == 1 && C.of == 2 && C.computerAvoided == 1 && ...
    C.computerOf == 2, sprintf('%d/%d, computer %d/%d', C.avoided, C.of, C.computerAvoided, C.computerOf));

% B. the clips: 1 s before to 1 s after, normal speed (25 frames/s kept), the mouse visible on the platform in clip 1
F = fcxd_shock_review('clips', R, 120);
nf = cellfun(@(a) size(a, 3), F);
mid = F{1}(:, :, round(end / 2));
chk('T40 clips: one per shock, 4 s at 25 frames/s (~100 frames), 120 x 120', numel(F) == 2 && all(abs(nf - 100) <= 3) && ...
    isequal(size(F{1}, 1), 120), mat2str(nf));
chk('T40 the clip shows the picture: the bright "mouse" on the platform in the middle of shock 1', max(mid(:)) > 200 && ...
    min(mid(:)) < 120, sprintf('min %d max %d', min(mid(:)), max(mid(:))));

% C. Sam's correction, saved and read back; the Box copy only into a session folder that is already on Box
box = fullfile(root, 'box');
mkdir(fullfile(box, 'sham_TrainD1', id));
R2 = fcxd_shock_review('set', R, 2, 'avoided');
msg = fcxd_shock_review('save', R2, box);
C2 = fcxd_shock_review('counts', R2);
chk('T40 a correction: shock 2 to avoided gives 2/2 (computer 1/2), saved, and copied to the Box session folder', ...
    C2.avoided == 2 && C2.of == 2 && C2.computerAvoided == 1 && isfile(R2.file) && ...
    isfile(fullfile(box, 'sham_TrainD1', id, 'QuickTrack', 'shock_review.json')) && contains(msg, 'Copied to Box'), msg);
R3 = fcxd_shock_review('load', d);
J = jsondecode(fileread(R3.file));
chk('T40 read back: Sam''s verdict kept, the computer''s too; the file has frames, tone and counts for the Plot add-on', ...
    strcmp(R3.shocks(2).sam, 'avoided') && strcmp(R3.shocks(2).computer, 'shocked') && strcmp(R3.shocks(2).final, 'avoided') && ...
    isfield(J, 'counts') && J.counts.avoided == 2 && J.counts.computer_avoided == 1 && isfield(J.shocks, 'on_frame') && ...
    J.shocks(1).on_frame == 251, sprintf('on_frame %d', J.shocks(1).on_frame));

% D. the window: every clip at once, the timer only while it is open, a pick saves, big view and keys
fig = fcxd_shock_review('window', d, struct('quiet', true, 'boxDir', box));
api = getappdata(fig, 'api'); st = fig.UserData;
tm = timerfindall('Name', 'FCXD_SVv1 shock review');
pause(0.6); drawnow;
cd1 = st.G.img.CData; pause(0.5); drawnow; cd2 = fig.UserData.G.img.CData;
chk('T40 window: both clips in one grid, playing (the picture changes), with its own timer', isvalid(fig) && ...
    strcmp(st.mode, 'grid') && numel(st.G.btnA) == 2 && numel(tm) == 1 && strcmp(tm.Running, 'on') && ~isequal(cd1, cd2), ...
    sprintf('%d timer(s)', numel(tm)));
lbl = getappdata(fig, 'lbl');
chk('T40 the header counts Sam''s verdicts and the computer''s: "avoided 2/2 (computer 1/2)"', ...
    contains(lbl.Text, 'avoided 2/2') && contains(lbl.Text, 'computer 1/2'), lbl.Text);
G = fig.UserData.G;
chk('T40 the final verdict''s button is the highlighted one; "changed by you" on shock 2', ...
    G.btnA(2).LineWidth == 2 && G.btnS(2).LineWidth == 1 && G.btnA(1).LineWidth == 2 && contains(G.comp(2).String, 'changed'), ...
    G.comp(2).String);
api.pick(2, 'shocked');
R4 = fcxd_shock_review('load', d);
chk('T40 picking what the computer said goes back to the computer''s verdict (saved): 1/2 again', ...
    isempty(R4.shocks(2).sam) && strcmp(R4.shocks(2).final, 'shocked') && contains(lbl.Text, 'avoided 1/2'), lbl.Text);
api.showBig(1); drawnow;
b1 = strcmp(fig.UserData.mode, 'big') && fig.UserData.k == 1;
api.key('rightarrow'); b2 = fig.UserData.k == 2;
api.key('a'); R5 = fcxd_shock_review('load', d);
api.key('escape'); b3 = strcmp(fig.UserData.mode, 'grid');
chk('T40 a clip big, arrows to the next, A = Avoided (saved), Esc back to all', b1 && b2 && b3 && strcmp(R5.shocks(2).sam, 'avoided'), '');
close(fig); drawnow;
chk('T40 closing the window stops and deletes its timer', isempty(timerfindall('Name', 'FCXD_SVv1 shock review')), '');

% E. Retrieval without shocks: the last 2 s of each tone, "Not avoided"; a test run is never copied to Box
dr = makeSession(fullfile(root, 'exp', 'sham_Retr', 'T40_sham_Retr_SV_Dec8'), 'T40_sham_Retr_SV_Dec8', true);
Rr = fcxd_shock_review('load', dr);
chk('T40 Retrieval: no real shocks, the last 2 s of each tone instead', Rr.ok && Rr.pretend && numel(Rr.shocks) == 2 && ...
    all(abs([Rr.shocks.on_s] - [5 12]) < 0.05), sprintf('%s %s', Rr.msg, mat2str([Rr.shocks.on_s], 3)));
figR = fcxd_shock_review('window', dr, struct('quiet', true));
chk('T40 Retrieval''s second button says "Not avoided"', strcmp(figR.UserData.G.txtS(1).String, 'Not avoided'), ...
    figR.UserData.G.txtS(1).String);
close(figR);
dt = makeSession(fullfile(root, 'exp', 'test_runs', 'test1_T40_sham_TrainD1_SV_Dec8'), 'test1_T40_sham_TrainD1_SV_Dec8', false);
mkdir(fullfile(box, 'test_runs', 'test1_T40_sham_TrainD1_SV_Dec8'));
mt = fcxd_shock_review('save', fcxd_shock_review('set', fcxd_shock_review('load', dt), 1, 'shocked'), box);
chk('T40 a test run''s review is never copied to Box', ~isfile(fullfile(box, 'test_runs', ...
    'test1_T40_sham_TrainD1_SV_Dec8', 'QuickTrack', 'shock_review.json')) && ~contains(mt, 'Box'), mt);

% F. the app: Review on the SHOCKS AVOIDED tile (active once a session has ended), Session tools item, the tile follows
app = FCXD_SVv1('simulate', 'quiet');
cl = onCleanup(@() closeIt(app));
b = app.U.shockReview;
e0 = strcmp(char(b.Enable), 'off');
m = dir(fullfile(d, '*.mat'));
app.LastResult = struct('matPath', fullfile(d, m(1).name)); app.showReviewBtn();
e1 = strcmp(char(b.Enable), 'on');
app.Running = true; app.showReviewBtn(); e2 = strcmp(char(b.Enable), 'off');
app.Running = false; app.showReviewBtn();
chk('T40 app: Review on the SHOCKS AVOIDED tile, off before a session, on after one, off while recording', ...
    b.Parent.Parent == app.U.tiles(7).grid && strcmp(b.Text, 'Review') && e0 && e1 && e2, '');
chk('T40 Session tools has "Review a session''s shocks..."', ...
    ~isempty(findobj(app.U.sessMenu.Children, 'Tag', 'review')), '');
fa = app.reviewShocks();
apiA = getappdata(fa, 'api');
apiA.pick(1, 'shocked');
T = app.U.tiles(7);
chk('T40 a pick from the app''s Review updates the tile ("reviewed by you", the computer''s count under it)', ...
    strcmp(T.val.Text, '1/2') && strcmp(T.sub.Text, 'reviewed by you') && strcmp(T.sub2.Text, 'computer 1/2'), ...
    sprintf('%s | %s | %s', T.val.Text, T.sub.Text, T.sub2.Text));
close(fa);
clear cl
end

% =========================================================================
function d = makeSession(d, id, retr)
% a 20 s session: CS+ 2-7 s and 9-14 s (cs_dur 5), shocks at their last 2 s (none for Retrieval); the mouse on the
% platform except 11.5-14.5 s
mkdir(fullfile(d, 'QuickTrack'));
fps = 50; n = 20 * fps; t = (0:n - 1)' / fps;
plat = [280 300; 340 300; 340 360; 280 360];
rew = [500 450; 560 450; 560 510; 500 510];
x = 310 + 4 * sin(2 * pi * t / 3); y = 330 + 4 * cos(2 * pi * t / 3);
off = t >= 11.5 & t <= 14.5; x(off) = 420; y(off) = 400;
v = VideoWriter(fullfile(d, [id '_camera_2026-12-08_12-00-00_preprocessed.mp4']), 'MPEG-4');
v.FrameRate = fps; open(v);
[XX, YY] = meshgrid(1:640, 1:640);
base = uint8(zeros(640, 640)); base(89:568, :) = 90;
base(301:360, 281:340) = 170;
for k = 1:n
    f = base; f((XX - x(k)) .^ 2 + (YY - y(k)) .^ 2 <= 64) = 250;
    writeVideo(v, repmat(f, 1, 1, 3));
end
close(v);
t0 = datenum(2026, 12, 8, 12, 0, 0); s = 1 / 86400;
dv = @(tt) datevec(t0 + tt * s);
ts = struct('csp_on', [dv(2); dv(9)], 'csp_off', [dv(7); dv(14)], 'csm_on', [], 'csm_off', [], ...
    'us_on', [dv(5); dv(12)], 'us_off', [dv(7); dv(14)], 'laser_on', [], 'laser_off', [], 'camera_on', dv(0), 'camera_off', dv(20));
xd = [1 1; 0 0; 1 1; 0 0; 0 0];
if retr, ts.us_on = []; ts.us_off = []; xd(3, :) = 0; end
rois = struct('names', {{'platform', 'reward'}}, 'mp4', {{plat, rew}}, 'barH', 88);
session_info = struct('frame_times', t, 'frame_times_complete', true);
exp_ID = id; cs_dur = 5; us_dur = 2;
save(fullfile(d, [id '_2026-12-08_12-00-00.mat']), 'exp_ID', 'cs_dur', 'us_dur', 'ts', 'xd', 'rois', 'session_info');
in = inpolygon(x, y, plat(:, 1), plat(:, 2));
QT = struct('frame', (1:n)', 'ok', true(n, 1), 'MidBack', [x'; y'], 'In', [in, false(n, 1)], ...
    'roiNames', {{'platform', 'reward'}}, 'barH', 88, 'mp4Size', [640 568]);
save(fullfile(d, 'QuickTrack', [id '_camera_2026-12-08_12-00-00_live_quicktrack.mat']), 'QT');
end

function closeIt(a)
try
    if isvalid(a), a.shutdown(); if isvalid(a.Fig), delete(a.Fig); end, end
catch
end
end

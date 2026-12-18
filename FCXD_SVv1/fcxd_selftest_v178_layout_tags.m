function fcxd_selftest_v178_layout_tags(o, chk)
% SV, December 9, 2026: I added this file (v1.7.8, T47). Sam's requests from the 5th Flr rig, 2026-12-09:
%  - "the settings should be organized in the order with which they are done ... (which should have a - and one end
%    and a + at the other end ... (same with the volume baar)" -> layout pick B
%  - "could you make a button that auto-sets all the sliders" -> Auto all
%  - "i want to be able to set different day tags, like OFT or EZM or whatever i want and have that work"
%  - "for others who want to use it, we could turn this option off so that they can set their own IDs however they
%    want and create their folders however they want" -> "Folders from the ID", pick 2A
%  - "only the mouse was highlighted red and the tracking was working well! but then ... the live tracking didn't
%    start" -> red = tracked, orange = dark but not tracked, pick 3B
fprintf('\n--- T47: v1.7.8 layout B, - and +, Auto all, free Day tags, the ID switch, red vs orange ---\n');
root = fullfile(o.dir, 't47'); if ~isfolder(root), mkdir(root); end

% A. free Day tags: the parser
I = fcxd_parse_id('CrhCreGCaMP_01_OFT_ZA_Dec9');
chk('T47 an OFT ID reads: Day OFT, subject CrhCreGCaMP_01, folder OFT\<ID>', I.ok && I.isFree && strcmp(I.day, 'OFT') ...
    && strcmp(I.subject, 'CrhCreGCaMP_01') && strcmp(I.condition, 'OFT'), sprintf('%s / %s', I.condition, I.sessionName));
I = fcxd_parse_id('CrhCreGCaMP_01_tms_EZM_ZA_Dec9');
chk('T47 a group with a free tag: tms_EZM', I.ok && strcmp(I.group, 'tms') && strcmp(I.condition, 'tms_EZM'), I.condition);
I = fcxd_parse_id('SDIG_01_tms_TrainD1_SV_Dec8');
chk('T47 FCXD days read as before, and are not free tags', I.ok && ~I.isFree && strcmp(I.condition, 'tms_TrainD1'), I.condition);
I = fcxd_parse_id('CrhCreGCaMP_01_OFT');
chk('T47 a free tag needs initials and a date after it, and the message says so', ~I.ok && ...
    contains(I.message, 'just before your initials and the date'), I.message);
I = fcxd_parse_id('M_sham_ZA_Dec9');
chk('T47 sham or tms is never taken as a Day', ~I.ok, '');
chk('T47 nothing FCXD-specific follows a free tag: "RetrOFT" gets no Retrieval pretend shocks, a real Retr does', ...
    ~FcxdLiveTracker.pretendShocks('Mouse3_RetrOFT_ZA_Dec9', zeros(5, 0)) && ...
    FcxdLiveTracker.pretendShocks('Mouse3_Retr_ZA_Dec9', zeros(5, 0)), '');

% B. the ID switch in the parser
I = fcxd_parse_id('mouse3 day2', struct('idFolders', false));
chk('T47 with the switch off any ID is fine, spaces too, and the session goes in Record to\<ID>', I.ok && ...
    isempty(I.condition) && strcmp(I.sessionName, 'mouse3 day2'), I.message);
I = fcxd_parse_id('mouse3 day2');
chk('T47 with the switch on, spaces are still refused (Sam''s parts are separated by _)', ~I.ok, I.message);
I = fcxd_parse_id('bad:name', struct('idFolders', false));
chk('T47 characters Windows refuses are refused either way', ~I.ok, I.message);
I = fcxd_parse_id('test1_whatever', struct('idFolders', false));
chk('T47 test runs still go to test_runs with the switch off', I.ok && I.isTest && strcmp(I.condition, 'test_runs'), I.condition);

% C. the app: layout B, - and +, Auto all, the switch, red vs orange
app = FCXD_SVv1('simulate', 'quiet');
cl = onCleanup(@() closeIt(app));
S = app.U.setup; L = S.calib.Parent;
row = @(h) h.Layout.Row;
chk('T47 B: Scale, then Empty box photo, then Tracking area, before the mouse goes in', ...
    row(S.stage1) < row(S.calib) && row(S.calib) < row(S.eb) && row(S.eb) < row(S.areaGrid) && ...
    row(S.areaGrid) < row(S.maskGrid) && row(S.maskGrid) < row(S.stage2), '');
chk('T47 B: Auto all above the sliders it sets, then ROI entries, then Test 10 s, then Confirm last', ...
    row(S.autoAll) < row(S.sl.MinContrast.grid) && row(S.sl.SmoothWin.grid) < row(S.roiGrid) && ...
    row(S.roiGrid) < row(S.test) && row(S.test) < row(S.tabRun) && isequal(S.tabRun.Parent, L), '');
chk('T47 Confirm keeps its name and its job (T26 and the tests that press it)', strcmp(S.tabRun.Text, 'Confirm'), S.tabRun.Text);
rowsOk = true;
for f = fieldnames(S.sl)', rowsOk = rowsOk && L.Children(arrayfun(@(c) isequal(c, S.sl.(f{1}).grid), L.Children)).Layout.Row == S.sl.(f{1}).row; end
chk('T47 each slider''s "?" still opens its own row', rowsOk, '');
chk('T47 "do i need to set an ROI": the panel says tracking needs none', contains(S.roiNote.Text, 'needs no ROIs'), S.roiNote.Text);
chk('T47 Test 10 s says it only measures', contains(S.test.Tooltip, 'changes nothing'), '');
v0 = app.Live.O.MinContrast; app.trkNudge('MinContrast', 1); v1 = app.Live.O.MinContrast; app.trkNudge('MinContrast', -1);
chk('T47 + and - move Threshold one grey level', v1 == v0 + 1 && app.Live.O.MinContrast == v0, sprintf('%g %g', v0, v1));
% SV, December 10, 2026: I changed
% r0 = app.Live.O.RelContrast; app.trkNudge('RelContrast', 1);
% to this:
% (the check assumed the start was on a 0.01 step. It is when the PC's saved settings hold one (0.62 on Cajal), but a
% fresh prefdir starts at the default 0.5974, and + gives 0.61 by design (rounded to the step). One press first puts it
% on a step)
app.trkNudge('RelContrast', 1); r0 = app.Live.O.RelContrast; app.trkNudge('RelContrast', 1);
%
chk('T47 + moves Animal filter by 0.01', abs(app.Live.O.RelContrast - r0 - 0.01) < 1e-9, sprintf('%g -> %g', r0, app.Live.O.RelContrast));
app.P.trk.pxPerCmCam = 28.8; a0 = app.Live.O.MinArea; app.trkNudge('MinArea', -1);
chk('T47 - moves Min size by 0.1 cm2 (32 mp4 px2 at 18 px/cm)', a0 - app.Live.O.MinArea == round(0.1 * 18 ^ 2), ...
    sprintf('%g -> %g', a0, app.Live.O.MinArea));
s0 = app.Live.O.SmoothWin; app.trkNudge('SmoothWin', 1);
chk('T47 + moves Smoothing by 1 frame', app.Live.O.SmoothWin == s0 + 1, '');
for k = 1:300, app.trkNudge('MinContrast', -1); end
lim = FcxdLiveTracker.sliderLimits();
chk('T47 - stops at the slider''s real limit', app.Live.O.MinContrast == lim.MinContrast(1), sprintf('%g', app.Live.O.MinContrast));
app.P.volume = 50; app.volNudge(5); a = app.P.volume; app.volNudge(-5); b = app.P.volume;
for k = 1:30, app.volNudge(5); end
chk('T47 the volume bar has - and +: 5% a press, never past 100%', a == 55 && b == 50 && app.P.volume == 100 && ...
    strcmp(app.U.volLabel.Text, 'Volume 100%') && isa(app.U.volMinus, 'matlab.ui.control.Button'), sprintf('%g %g %g', a, b, app.P.volume));
app.trkAutoAll();
chk('T47 Auto all without an empty box photo says to take it first', contains(S.autoInfo.Text, 'empty box photo'), S.autoInfo.Text);

% the switch in the app
chk('T47 "Folders from the ID" is on by default, so nothing changes for Sam', app.U.idFolders.Value && app.idFoldersOn(), '');
app.P.exp_ID = 'CrhCreGCaMP_01_OFT_ZA_Dec9';
chk('T47 the photo''s Day is the free tag', startsWith(app.dayKey(), 'OFT_'), app.dayKey());
app.setP('idFolders', false);
chk('T47 off: the ID hint says any ID', contains(app.U.idHint.Text, 'Any ID'), app.U.idHint.Text);
app.P.exp_ID = 'mouse3 day2'; app.showIdParse(app.P.exp_ID);
I = app.parseId(app.P.exp_ID);
chk('T47 off: the app reads any ID and one photo serves the whole date', I.ok && startsWith(app.dayKey(), 'any_'), app.dayKey());
app.setP('idFolders', true);
chk('T47 back on: Sam''s own two hint lines, word for word', startsWith(app.U.idHint.Text, 'experiment_subject_condition'), '');

% red vs orange: the tracker's own choice decides the colour
cam = app.H.cam; Lv = app.Live;
cam.SimScene = struct('on', true, 'empty', false);
bgf = zeros(768, 1024, 8, 'uint8'); for k = 1:8, bgf(:, :, k) = fcxd_live_scene([], struct('seed', k)); end
Lv.setBackground(bgf);
Lv.setOption('MinArea', 250); Lv.reset();
fr = fcxd_live_scene(20);
Lv.step(fr, 0, 1, true);
keep = app.setupSplitBlobs(Lv.Last.BW, 768, 1024);
chk('T47 a tracked mouse is red (its shape is the one kept)', any(keep(:)) && Lv.OK(Lv.N), sprintf('%d px kept', nnz(keep)));
Lv.setOption('MinArea', 40000); Lv.reset();
Lv.step(fr, 0, 1, true);
[keep, rej, why] = app.setupSplitBlobs(Lv.Last.BW, 768, 1024);
chk('T47 a mouse under Min size is orange, not red, and the label says why', ~any(keep(:)) && any(rej(:)) && ...
    strcmp(why, 'too small for Min size'), why);
app.setupRender(fr); fil = S.fil.ImageSource;
orange = fil(:, :, 1) == 255 & fil(:, :, 2) == 157 & fil(:, :, 3) == 58;
red = fil(:, :, 1) == 220 & fil(:, :, 2) == 40 & fil(:, :, 3) == 40;
chk('T47 the filter view Sam looks at shows it orange, with no red', any(orange(:)) && ~any(red(:)), ...
    sprintf('%d orange, %d red px', nnz(orange), nnz(red)));
clear cl
end

function closeIt(a)
try
    if isvalid(a), a.shutdown(); if isvalid(a.Fig), delete(a.Fig); end, end
catch
end
end

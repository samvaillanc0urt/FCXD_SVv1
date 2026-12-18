function fcxd_selftest_v1510(o, chk)
%FCXD_SELFTEST_V1510  T19 of fcxd_selftest: v1.5.10 (Sam's picks, 2026-11-12)
%   - layout B: Session + Rig in the left column, Run + Video jobs on the right, at the rig's
%     window size (1920 x 1009): nothing overlaps, the job table has room for 8+ rows
%   - Setup check next to Help & pins; camera crop buttons gone; two-line ID hint
%   - upload timing A: "waiting to compress" -> Compress now -> "waiting to upload" (raw moved,
%     nothing in Box yet) -> Upload now -> done, every step ticked; greyed without a Box folder
%   - Run panel C: one status line (tag + summary)
%
% SV, November 12, 2026: I added this file.
fprintf('\n--- T19: v1.5.10 layout, upload timing, Run status line ---\n');
if ~o.ui
    fprintf('  (skipped: needs ''ui'')\n');
    return;
end
app = FCXD_SVv1('simulate', 'quiet');
app.Fig.WindowState = 'normal';
app.Fig.Position = [1 41 1920 1009];
drawnow; pause(1.5); drawnow;
pp = @(h) getpixelposition(h, true);
s = pp(app.U.sessionPanel); r = pp(app.U.rigPanel); h = pp(app.U.help);
t = pp(app.U.jobTable); l = pp(app.U.launch); lg = pp(app.U.log); od = pp(app.U.openData);
chk('T19 layout B at 1920 x 1009: Rig under Session, Help & pins above Rig, nothing cut off', ...
    abs(r(1) - s(1)) < 2 && r(2) + r(4) <= s(2) + 1 && h(2) > r(2) + r(4) && r(2) >= 0 && s(2) + s(4) <= 1009, ...
    sprintf('session %s rig %s help %s', mat2str(round(s)), mat2str(round(r)), mat2str(round(h))));
% SV, November 21, 2026: I changed
% chk('T19 right column: Run on top, Video jobs table below with room for 8+ rows, buttons on screen', ...
%     l(2) > t(2) + t(4) && lg(2) > t(2) + t(4) && t(4) >= 8 * 22 + 24 && od(2) >= 0, ...
%     sprintf('launch %s table %s', mat2str(round(l)), mat2str(round(t))));
% to this:  (v1.7.3, on purpose: Sam "make the video jobs window smaller and the rerun quicktrack window bigger", Run
% 190 / Re-track 400 px; the job list scrolls (v1.7.1), so 6 rows on screen is the new floor; 196 px at 1920 x 1009)
chk('T19 right column: Run on top, Video jobs table below with room for 6+ rows (the list scrolls), buttons on screen', ...
    l(2) > t(2) + t(4) && lg(2) > t(2) + t(4) && t(4) >= 6 * 22 + 24 && od(2) >= 0, ...
    sprintf('launch %s table %s', mat2str(round(l)), mat2str(round(t))));
%
chk('T19 Setup check sits next to Help & pins (no line of its own)', ...
    app.U.setupBtn.Parent == app.U.help.Parent, '');
chk('T19 camera crop buttons (Draw ROI / Reset ROI) removed', ~isfield(app.U, 'camROI') && ~isfield(app.U, 'camReset'), '');
chk('T19 ID hint = Sam''s two lines', strcmp(app.U.idHint.Text, sprintf(['experiment_subject_condition_day_initials_MonDD\n' ...
    '(e.g. PVFP_01_tms_TrainD1_SV_Nov12)'])), app.U.idHint.Text);
chk('T19 Run panel starts at "Ready"', strcmp(strtrim(app.U.stTag.Text), 'Ready'), app.U.stTag.Text);
I = fcxd_parse_id('Fib.PMA_1_HabD1_SV_Nov9');
chk('T19 IDs without a condition still parse (Fib.PMA_1_HabD1_SV_Nov9)', I.ok, '');

% ---- upload timing (pick A)
root = fullfile(o.dir, 't19');
box = fullfile(o.dir, 't19_box');
if ~isfolder(root), mkdir(root); end
app.setP('dataDir', root); app.U.dataDir.Value = root;
app.setP('boxDir', ''); drawnow;
% SV, November 16, 2026: I changed
% chk('T19 no Box folder: "Upload to Box ..." greyed, hint "Set Copy to Box first" shown', ...
%     strcmp(app.U.uploadNow.Enable, 'off') && strcmp(app.U.uploadHint.Visible, 'on') && ...
%     app.U.jobGrid.RowHeight{app.U.upHintRow} > 0, '');
% to this:  (v1.6.6: Upload to Box is a Run | Hold switch; the hint sits beside it)
% SV, November 17, 2026: I changed
% chk('T19 no Box folder: "Upload to Box" greyed, hint "Set Copy to Box first" shown', ...
%     strcmp(app.U.uploadNow.Enable, 'off') && strcmp(app.U.uploadHint.Visible, 'on') && ...
%     all(strcmp({app.U.swUpload.Children.Enable}, 'off')), '');
% to this:  (v1.6.7, pick V1: the hint is the Upload row's grey line)
chk('T19 no Box folder: "Upload to Box" greyed, its line says "Set Copy to Box first"', ...
    strcmp(app.U.uploadNow.Enable, 'off') && startsWith(app.U.uploadSum.Text, 'Set Copy to Box first') && ...
    all(strcmp({app.U.swUpload.Children.Enable}, 'off')), app.U.uploadSum.Text);
%
%
app.setP('boxDir', box); app.U.boxDir.Value = box; drawnow;
% SV, November 17, 2026: I changed
% chk('T19 Box folder set: checkbox on, hint hidden', strcmp(app.U.uploadNow.Enable, 'on') && ...
%     strcmp(app.U.uploadHint.Visible, 'off'), '');
% to this:  (v1.6.7, pick V1)
chk('T19 Box folder set: Upload on, its line says what goes up', strcmp(app.U.uploadNow.Enable, 'on') && ...
    startsWith(app.U.uploadSum.Text, '.mp4 + session files'), app.U.uploadSum.Text);
%
app.setP('exp_ID', 'T19_sham_HabD1_SV_Nov12');
app.setP('cs_dur', 1); app.setP('us_dur', 0.5); app.setP('t_baseline', 0.5);
app.setP('min_trial_int', 1); app.setP('max_trial_int', 1); app.setP('postHoldTime', 0.5);
app.setP('run_PG', 1); app.setP('doReward', 0); app.setP('autoCopy', true);
app.setP('compressNow', false); app.setP('uploadNow', false);
app.setP('resolution', '640x480'); app.setP('codec', 'libx264'); app.setP('preset', 'veryfast');
if isfile(fullfile(app.CtlDir, 'pause.flag')), delete(fullfile(app.CtlDir, 'pause.flag')); end
app.clearEvents();
app.U.evCS.Value = 'CS+'; app.U.evShock.Value = 'No'; app.U.evRepeat.Value = 1;
app.addEvent();
app.checkDisk(true);
app.launch();
R = app.LastResult;
chk('T19 session recorded', ~isempty(R) && R.ok, '');
if isempty(R) || ~R.ok, delete(app.Fig); return; end
chk('T19 status line after the session: Complete + final frames', strcmp(strtrim(app.U.stTag.Text), 'Complete') && ...
    contains(app.U.stSummary.Text, sprintf('%d frames', R.framesAcquired)), app.U.stSummary.Text);
j = app.Jobs(end);
% SV, November 16, 2026: I changed
% st = waitState(j.statusPath, {'waiting to compress'}, 60);
% to this:
% (v1.6.5 full test: on wd2la a new PowerShell sometimes takes 30-90 s to run its first line when started from
% MATLAB, at any priority (seen 0.6-60 s within minutes); cause not found. This check is about the waiting state)
st = waitState(j.statusPath, {'waiting to compress'}, 150);
%
chk('T19 compress unticked: the row says "waiting to compress", no .mp4 yet', ...
    strcmp(st.state, 'waiting to compress') && ~isfile(j.outPath) && ~app.isPaused(), st.state);
app.updateJobs();
D = app.U.jobTable.Data;
chk('T19 ... shown in the Video jobs table', any(strcmp(D(:, 2), 'waiting to compress')), '');
% the app reading the status file at the moment the job swaps in a new one used to kill the job
% (seen once in this test): hold it open for 1 s across the job's next status change
fid = fopen(j.statusPath, 'r');
% SV, November 16, 2026: I changed
% n1 = app.releaseJobs('compress');
% to this:  (v1.6.6: Compress Run lets the waiting video go; the Compress now button is gone)
app.setRunHold('compress', 'Run'); n1 = 1;
%
pause(1.5);
if fid > 0, fclose(fid); end
st = waitState(j.statusPath, {'waiting to upload', 'done', 'failed'}, 600);
[~, mn, me] = fileparts(j.outPath);
inBox = isfile(fullfile(box, 'HabD1', 'T19_sham_HabD1_SV_Nov12', [mn me])) || ...
    ~isempty(dir(fullfile(box, '**', [mn me])));
chk('T19 Compress now -> compressed, raw moved, then "waiting to upload" (nothing in Box yet)', ...
    n1 == 1 && strcmp(st.state, 'waiting to upload') && isfile(j.outPath) && ~inBox, ...
    sprintf('%d released, %s: %s', n1, st.state, st.message));
if strcmp(st.state, 'waiting to upload')
    app.updateJobs();
    D = app.U.jobTable.Data; k = find(strcmp(D(:, 2), 'waiting to upload'), 1);
    % SV, December 8, 2026: I changed
    % want = sprintf('%s mp4 %s %d/%d %s raw %s Box', char(10003), char(10003), R.framesLogged, R.framesLogged, ...
    %     char(10003), char(8230));
    % chk('T19 ... its row: "<check> mp4 <check> N/N <check> raw ... Box"', ~isempty(k) && strcmp(D{k, 4}, want), ...
    %     strrep(strrep(D{max(k, 1), 4}, char(10003), 'v'), char(8230), '...'));
    % to this (v1.7.8, Sam's pick B: the steps in words; the info bar from the job's own file):
    ck = char(10003); dt = [' ' char(183) ' '];
    want = [ck ' Compressed' dt ck ' Info bar' dt ck ' Raw archived' dt char(8230) ' Box'];
    chk('T19 ... its row: "<check> Compressed . <check> Info bar . <check> Raw archived . ... Box"', ~isempty(k) && ...
        strcmp(D{k, 4}, want), strrep(strrep(D{max(k, 1), 4}, char(10003), 'v'), char(8230), '...'));
    %
end
% SV, November 16, 2026: I changed
% n2 = app.releaseJobs('upload');
% to this:  (v1.6.6: Upload to Box Run)
app.setRunHold('upload', 'Run'); n2 = 1;
%
st = waitState(j.statusPath, {'done', 'failed'}, 600);
inBox = ~isempty(dir(fullfile(box, '**', [mn me])));
chk('T19 Upload now -> done, .mp4 in the Box folder, every step ticked', n2 == 1 && strcmp(st.state, 'done') && ...
    inBox && isfield(st, 'copied') && isequal(st.copied, true) && isequal(st.archived, true), ...
    sprintf('%d released, %s: %s', n2, st.state, st.message));
app.setP('compressNow', true); app.setP('uploadNow', true);
delete(app.Fig);
end

function st = waitState(statusPath, states, maxS)
t = tic; st = struct('state', '?', 'message', '');
while toc(t) < maxS
    try st = jsondecode(FCXD_SVv1.readJson(statusPath)); catch, end
    if any(strcmp(st.state, states)), break; end
    pause(1);
end
end

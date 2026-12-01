function fcxd_selftest_v166(o, chk, ffmpeg, ffprobe)
%FCXD_SELFTEST_V166  T27 of fcxd_selftest: v1.6.6 (Sam, 2026-11-16).
%   The Experiment ID on the video (under the pills, pick A of 4) + the .mp4 title/comment; the session window
%   (start window pick B -> loading -> finishing -> done, Enter = Start / Close); the ITIs drawn by the start window
%   are the session's; Session tools: Change Experiment ID (plan, apply, refuse a repeat) and Compress + upload
%   again; Edit ROIs menu (Add ROI folded in, pick A); QuickTrack setup greyed out while QuickTrack is off; the
%   freezing tile's time.
%   Real renders (looked at by eye): Graphics\Explainers - FCXD QuickTrack\id_on_video_v166_bar_3x.png,
%   v166_start_window.png, v166_loading_window.png, v166_done_window.png.
%
% SV, November 16, 2026: I added this file.
fprintf('\n--- T27: v1.6.6 ---\n');
root = fullfile(o.dir, 't27'); if ~isfolder(root), mkdir(root); end
sf = dir(FCXD_SVv1.settingsFile()); sf0 = 0; if ~isempty(sf), sf0 = sf.datenum; end   % (must not change: see the end)

% ---------------------------------------------------------------- A. a simulated session, through the session window
app = FCXD_SVv1('simulate', 'quiet');
cl = onCleanup(@() closeApp(app));
app.setP('dataDir', root); app.U.dataDir.Value = root;
app.setP('exp_ID', 'T27_HabD1_SV_Nov16');
app.setP('cs_dur', 2); app.setP('us_dur', 0.5); app.setP('t_baseline', 2);
app.setP('min_trial_int', 2); app.setP('max_trial_int', 5); app.setP('postHoldTime', 1);
app.setP('run_PG', 1); app.setP('doReward', 0); app.setP('boxDir', ''); app.setP('compressNow', false);
app.clearEvents(); app.U.evCS.Value = 'CS+'; app.U.evShock.Value = 'Yes'; app.U.evRepeat.Value = 3; app.addEvent();
app.checkDisk(true);
app.P.trk.liveOn = false; app.RoiConfirmed = true;
ff0 = app.Tools.ffmpeg; app.Tools.ffmpeg = '';            % the video job is tested in C
app.Quiet = false;                                         % the start window and the done window show
seen = struct('ask', '', 'askRows', '', 'load', '', 'fin', false);
tm = timer('ExecutionMode', 'fixedSpacing', 'Period', 0.05, 'TasksToExecute', 4000, 'TimerFcn', @look);
start(tm);
app.launch();
stop(tm); delete(tm);
R1 = app.LastResult;
F = app.Fin.ui;
chk('T27 start window (pick B): "Start the experiment", the ID, what is ready, Enter = Start experiment', ...
    strcmp(seen.ask, 'Start the experiment') && contains(seen.askRows, 'Camera connected') && contains(seen.askRows, 'Sound on'), ...
    sprintf('%s | %s', seen.ask, seen.askRows));
chk('T27 the same window then loads ("Starting the experiment") and the session runs', ...
    contains(seen.load, 'Starting the experiment') && ~isempty(R1) && R1.ok, seen.load);
% (a Launch refused, e.g. D: full in the 23:33 release run, fails the two checks above; stop here instead of crashing)
if isempty(R1) || ~isfield(R1, 'matPath') || isempty(R1.matPath)
    chk('T27 stopped: Launch did not run (see the two checks above; disk space?)', false, sprintf('D: %.1f GB free', ...
        java.io.File('D:\').getUsableSpace() / 2^30));
    return;
end
d = load(R1.matPath, 'session_info');
chk('T27 the ITIs the start window drew (its timeline) are the session''s', ...
    isequal(round(double(d.session_info.iti_s(:)')), round(app.WinSum.iti(:)')), ...
    sprintf('%s vs %s', mat2str(d.session_info.iti_s(:)'), mat2str(app.WinSum.iti)));
chk('T27 the end is one window in the same style (done mode): "Experiment complete.", what was saved, Close', ...
    seen.fin && strcmp(app.Fin.mode, 'done') && strcmp(F.panel.Visible, 'on') && strcmp(F.title.Text, 'Experiment complete.') && ...
    startsWith(F.steps(1).Text, 'Saved: ') && strcmp(F.keep.Text, 'Close'), sprintf('%s | %s', app.Fin.mode, F.title.Text));
app.winKey(struct('Key', 'return'));
chk('T27 Enter closes the done window', strcmp(F.panel.Visible, 'off') && isempty(app.Fin.mode), app.Fin.mode);
app.Quiet = true; app.Tools.ffmpeg = ff0;

% ---------------------------------------------------------------- B. QuickTrack off greys out its setup; Edit ROIs menu
app.setLiveOn(false); g0 = app.U.trkSetupBtn.Enable;
app.setLiveOn(true); g1 = app.U.trkSetupBtn.Enable;
chk('T27 QuickTrack setup is greyed out while the QuickTrack box is unticked', strcmp(g0, 'off') && strcmp(g1, 'on'), ...
    sprintf('%s / %s', g0, g1));
app.roiMake('platform', 'rectangle', [100 100 80 60], false); app.roiMake('reward', 'rectangle', [300 100 40 40], false);
app.roiEditMenu();
dm = app.U.roiDelMenu; dn = flip({dm.Children.Text});
app.roiDeleteNamed('reward');
chk('T27 Edit ROIs menu: Delete lists the ROIs; deleting one removes it (and the ROIs need Confirm again)', ...
    isequal(dn, {'platform', 'reward'}) && isequal(app.roiNames(), {'platform'}) && ~app.RoiConfirmed, strjoin(dn, ','));
chk('T27 Add ROI is in the Edit ROIs menu (the button is hidden)', strcmp(app.U.roiAdd.Visible, 'off') && ...
    contains(app.U.roiEdit.Text, 'Edit ROIs'), app.U.roiEdit.Text);
L = FcxdLiveTracker(); Rz = L.readouts();
chk('T27 freezing: the readouts carry the frozen seconds (the tile shows m:ss  %, as platform/reward)', ...
    isfield(Rz, 'frzSec') && Rz.frzSec == 0, '');

% ---------------------------------------------------------------- C. ID on the video, Change ID, Compress + upload again
sd = fileparts(R1.matPath);
[~, an] = fileparts(R1.aviPath);
opt = struct('ffmpeg', ffmpeg, 'ffprobe', ffprobe, 'resolution', '640x480', 'codec', 'libx264', 'crf', 23, ...
    'preset', 'veryfast', 'limitSeconds', 4, 'workDir', fullfile(root, 'work'));
b = fcxd_build_encode_job(struct('prefix', 'T27', 'avi', R1.aviPath, 'mat', R1.matPath, 'txt', '', ...
    'out', fullfile(sd, [an '_preprocessed.mp4'])), opt);
ftxt = fileread(b.filterScript);
k = find(strcmp(b.args, '-metadata'));
% SV, November 20, 2026: I changed
% chk('T27 the ID on the video: under the pills (x 16, y 66, 9 px), the timeline full width; the .mp4 title + comment', ...
%     contains(ftxt, 'T27_HabD1_SV_Nov16'':x=16:y=66:fontsize=9') && numel(k) == 2 && ...
%     strcmp(b.args{k(1) + 1}, 'title=T27_HabD1_SV_Nov16'), sprintf('%d metadata args', numel(k)));
% to this:  (v1.6.9: the pills sit 12 px lower under the PUMP / POKE rows (fcxd_bar_layout dy), so the ID is at y 78)
chk('T27 the ID on the video: under the pills (x 16, y 78, 9 px), the timeline full width; the .mp4 title + comment', ...
    contains(ftxt, sprintf('T27_HabD1_SV_Nov16'':x=16:y=%d:fontsize=9', 66 + fcxd_bar_layout().dy)) && numel(k) == 2 && ...
    strcmp(b.args{k(1) + 1}, 'title=T27_HabD1_SV_Nov16'), sprintf('%d metadata args', numel(k)));
%
a = b.args; a{end} = b.outPath;
[st, ~] = system(strjoin(cellfun(@(x) ['"' x '"'], a, 'UniformOutput', false), ' '));
[~, tg] = system(sprintf('"%s" -v error -show_entries format_tags=title -of default=nw=1:nk=1 "%s"', ffprobe, b.outPath));
movefile(b.outPath, fullfile(sd, [an '_preprocessed.mp4']));
chk('T27 the made .mp4 carries the ID in its title', st == 0 && strcmp(strtrim(tg), 'T27_HabD1_SV_Nov16'), strtrim(tg));
box = fullfile(root, 'box'); bs = fullfile(box, 'HabD1', 'T27_HabD1_SV_Nov16'); mkdir(bs);
copyfile(R1.matPath, bs); copyfile(fullfile(sd, [an '_preprocessed.mp4']), bs);
mkdir(fullfile(root, 'HabD1', 'og_large_vids')); movefile(R1.aviPath, fullfile(root, 'HabD1', 'og_large_vids'));
PL = fcxd_reid_session('plan', sd, 'T27b_sham_HabD2_SV_Nov16', struct('boxDir', box, 'ffmpeg', ffmpeg));
Rr = fcxd_reid_session('apply', PL);
nd = fullfile(root, 'sham_HabD2', 'T27b_sham_HabD2_SV_Nov16');
m = dir(fullfile(nd, 'T27b_sham_HabD2_SV_Nov16_20*.mat'));
dd = struct('exp_ID', '');
if ~isempty(m), dd = load(fullfile(nd, m(1).name), 'exp_ID'); end
[~, tg2] = system(sprintf('"%s" -v error -show_entries format_tags=title -of default=nw=1:nk=1 "%s"', ffprobe, ...
    fullfile(nd, strrep([an '_preprocessed.mp4'], 'T27_HabD1_SV_Nov16', 'T27b_sham_HabD2_SV_Nov16'))));
chk('T27 Change Experiment ID: folder (new group + Day), files, raw .avi, .mat exp_ID, .mp4 title, the Box copy, a log', ...
    PL.ok && Rr.ok && isfolder(nd) && ~isfolder(sd) && strcmp(dd.exp_ID, 'T27b_sham_HabD2_SV_Nov16') && ...
    strcmp(strtrim(tg2), 'T27b_sham_HabD2_SV_Nov16') && isfolder(fullfile(box, 'sham_HabD2', 'T27b_sham_HabD2_SV_Nov16')) && ...
    ~isempty(dir(fullfile(root, 'sham_HabD2', 'og_large_vids', 'T27b_*.avi'))) && isfile(Rr.log) && PL.burnedId, ...
    sprintf('%s | %s', Rr.error, strtrim(tg2)));
PL2 = fcxd_reid_session('plan', nd, 'T27b_sham_HabD2_SV_Nov16', struct());
PL3 = fcxd_reid_session('plan', root, 'X_HabD1_SV_Nov16', struct());
chk('T27 Change Experiment ID refuses the same ID, and a folder that has no session file', ~PL2.ok && ~PL3.ok, ...
    strjoin([PL2.blockers, PL3.blockers], ' '));
[Rs, Is, why] = FCXD_SVv1.sessionFiles(nd);
chk('T27 Compress + upload again finds the session''s files (raw .avi in og_large_vids)', isempty(why) && ...
    strcmp(Rs.id, 'T27b_sham_HabD2_SV_Nov16') && contains(Rs.aviPath, 'og_large_vids') && strcmp(Is.condition, 'sham_HabD2'), why);
n0 = numel(app.Jobs);
app.setP('autoCopy', false);
app.setRunHold('compress', 'Run'); app.setRunHold('upload', 'Run');   % (a saved Hold would hold these test jobs)
app.requeueSession(nd, 'compress');
od = dir(fullfile(nd, 'outdated', '*_preprocessed.mp4'));
okJob = numel(app.Jobs) == n0 + 1 && strcmp(app.Jobs(end).prefix, 'T27b_sham_HabD2_SV_Nov16');
st = ''; t0 = tic;
% (only this job is let go: Resume jobs would also start every other waiting test video first)
if okJob, fclose(fopen(strrep(app.Jobs(end).statusPath, '_status.json', '_compress.go'), 'w')); end
while okJob && toc(t0) < 300
    pause(1);
    try s = jsondecode(FCXD_SVv1.readJson(app.Jobs(end).statusPath)); st = s.state; catch, end
    if any(strcmp(st, {'done', 'failed'})), break; end
end
chk('T27 Compress again: the old .mp4 to outdated\, a new job for that session (raw .avi not archived again), done', ...
    okJob && numel(od) == 1 && strcmp(st, 'done') && isfile(fullfile(nd, strrep([an '_preprocessed.mp4'], 'T27_HabD1_SV_Nov16', ...
    'T27b_sham_HabD2_SV_Nov16'))), sprintf('job %d, outdated %d, state %s', okJob, numel(od), st));

% ---------------------------------------------------------------- D. a failed video job says what failed and what worked
% (Sam: "more descriptive fail messages so i know exactly whats wrong"): Box upload to a drive that is not there
app.P.boxDir = 'Q:\FCXD_no_such_drive'; app.P.autoCopy = true; app.setRunHold('compress', 'Run'); app.setRunHold('upload', 'Run');
% SV, November 21, 2026: I changed
% nl0 = numel(app.U.log.Value);
% to this:  (v1.7.3: the log is newest-first; the new lines are the ones above the line that was on top)
top0 = app.U.log.Value{1};
%
app.requeueSession(nd, 'upload');
st = ''; t0 = tic; s = struct('message', '', 'detail', '');
while toc(t0) < 300
    pause(1);
    try s = jsondecode(FCXD_SVv1.readJson(app.Jobs(end).statusPath)); st = s.state; catch, end
    if any(strcmp(st, {'done', 'failed'})), break; end
end
app.updateJobs(); app.updateJobs();
% SV, November 21, 2026: I changed
% lg = strjoin(app.U.log.Value(nl0 + 1:end)', ' | ');
% to this:  (v1.7.3: newest-first)
lg = strjoin(newLines(app.U.log.Value, top0)', ' | ');
%
chk('T27 a failed upload says the step, why in plain words, what worked, what to do; the raw error is kept', ...
    strcmp(st, 'failed') && startsWith(s.message, 'The Box upload failed: ') && contains(s.message, ['video ' char(10003)]) && ...
    contains(s.message, 'Retry failed jobs') && isfield(s, 'detail') && ~isempty(s.detail), s.message);
chk('T27 the failed job''s whole message goes into the log once', ...
    numel(strfind(lg, 'FAILED. The Box upload failed')) == 1, lg);
app.P.boxDir = ''; app.P.autoCopy = false;

% ---------------------------------------------------------------- E. Video jobs panel A1 + R1a (Sam's picks)
% Run | Hold switches: the setting, the hold flag the job reads, and a held job really waits
app.setRunHold('compress', 'Hold');
hf = fullfile(app.CtlDir, 'hold_compress.flag');
h1 = ~app.P.compressNow && isfile(hf);
app.setRunHold('compress', 'Run');
h2 = app.P.compressNow && ~isfile(hf);
chk('T27 Compress Run | Hold: Hold = videos wait + hold_compress.flag (a running one pauses); Run clears it', h1 && h2, '');
app.setRunHold('compress', 'Hold');
app.requeueSession(nd, 'compress');
st = ''; t0 = tic;
while toc(t0) < 120
    pause(1); try s = jsondecode(FCXD_SVv1.readJson(app.Jobs(end).statusPath)); st = s.state; catch, end
    if strcmp(st, 'waiting to compress'), break; end
end
w1 = strcmp(st, 'waiting to compress');
fclose(fopen(strrep(app.Jobs(end).statusPath, '_status.json', '_compress.go'), 'w'));   % let it go, the switch still on Hold
msg = ''; t0 = tic;
while toc(t0) < 120
    pause(1); try s = jsondecode(FCXD_SVv1.readJson(app.Jobs(end).statusPath)); st = s.state; msg = s.message; catch, end
    if strcmp(st, 'paused') && strcmp(msg, 'Compress on Hold'), break; end
end
w2 = strcmp(st, 'paused') && strcmp(msg, 'Compress on Hold');
app.setRunHold('compress', 'Run');
t0 = tic;
while toc(t0) < 180
    pause(1); try s = jsondecode(FCXD_SVv1.readJson(app.Jobs(end).statusPath)); st = s.state; catch, end
    if any(strcmp(st, {'done', 'failed'})), break; end
end
chk('T27 a job on Hold waits ("waiting to compress"), stays paused ("Compress on Hold") even when let go, and goes on Run', ...
    w1 && w2 && strcmp(st, 'done'), sprintf('waiting %d, paused %d, end %s', w1, w2, st));
% the Session panel's Video dropdown (was Video look + the tracking-bar checkbox)
app.setVideoChoice('Camera only'); v1 = strcmpi(app.P.infoBarStyle, 'none') && ~app.P.statsBar;
app.setVideoChoice('Info bar only'); v2 = ~strcmpi(app.P.infoBarStyle, 'none') && ~app.P.statsBar;
app.setVideoChoice('Info + tracking bars'); v3 = ~strcmpi(app.P.infoBarStyle, 'none') && app.P.statsBar;
% SV, November 17, 2026: I changed
% chk('T27 Video (Session panel): Camera only / Info bar only / Info + tracking bars set the look and the tracking bar', ...
%     v1 && v2 && v3 && strcmp(FCXD_SVv1.videoChoice(app.P), 'Info + tracking bars') && ...
%     app.U.videoLook.Parent == app.U.boxDir.Parent && app.U.copyRaw.Parent == app.U.boxDir.Parent, '');
% to this:  (v1.6.7, pick V1: the Video choice is in the Compress gear's menu; the Session panel shows only Copy to Box)
chk('T27 Video (Compress gear menu): Camera only / Info bar only / Info + tracking bars set the look and the tracking bar', ...
    v1 && v2 && v3 && strcmp(FCXD_SVv1.videoChoice(app.P), 'Info + tracking bars') && ...
    startsWith(app.U.compressSum.Text, 'Info + tracking bars') && strcmp(app.U.videoLook.Visible, 'off'), app.U.compressSum.Text);
%
% A1 rows: name, state on the right, the steps line; a failed one says its reason
J = struct('prefix', {'A_HabD1_SV_Nov16', 'B_HabD1_SV_Nov16'}, 'state', {'compressing', 'failed'}, 'pct', {'42', ''}, ...
    'msg', {'Compressing video', ['The Box upload failed: a folder is not there. Done: video ' char(10003) ' 750 frames. ' ...
    'Check Box Drive, then press Retry failed jobs.']});
app.renderJobList(J);
R = app.U.jobRows;
chk('T27 job rows (A1): name + state, the steps line, a progress bar while compressing, a failed one with its reason', ...
    strcmp(R(1).name.Text, 'A_HabD1_SV_Nov16') && strcmp(R(1).state.Text, '42%') && contains(R(1).steps.Text, 'compressing') && ...
    strcmp(R(1).bar.Visible, 'on') && strcmp(R(2).state.Text, 'failed') && contains(R(2).steps.Text, 'Box upload failed') && ...
    strcmp(R(2).bar.Visible, 'off') && strcmp(app.U.jobTable.Visible, 'off') && ...
    contains(R(2).steps.Text, '#c62828">The Box upload failed: a folder is not there.<') && ...
    contains(R(2).steps.Text, '#1a7f37">Done: video') && contains(R(2).steps.Text, '#374151">Check Box Drive'), R(2).steps.Text);
% the safety net (a row's layout was empty once in the v1.6.6 release test, cause not found): an unusable row is
% logged and the list rebuilt, no error
app.U.jobRows(2).g = matlab.ui.container.GridLayout.empty;
% SV, November 21, 2026: I changed
% nl = numel(app.U.log.Value); e2 = '';
% try app.renderJobList(J); catch e, e2 = e.message; end
% lg2 = strjoin(app.U.log.Value(nl + 1:end)', ' | ');
% to this:  (v1.7.3: the log is newest-first)
top1 = app.U.log.Value{1}; e2 = '';
try app.renderJobList(J); catch e, e2 = e.message; end
lg2 = strjoin(newLines(app.U.log.Value, top1)', ' | ');
%
chk('T27 an unusable job row is logged and the list rebuilt (no error); the redraw guard is released', ...
    isempty(e2) && contains(lg2, 'was unusable') && all(arrayfun(@(r) isvalid(r.g), app.U.jobRows)) && ~app.JobRendering, ...
    [e2 ' ' lg2]);
app.updateJobs();
sf = dir(FCXD_SVv1.settingsFile()); sf1 = 0; if ~isempty(sf), sf1 = sf.datenum; end
chk('T27 a test app never saves your settings, also with Quiet off to see the start window (NoSave)', ...
    sf1 == sf0 && app.NoSave, sprintf('%s -> %s', datestr(sf0), datestr(sf1)));

    function look(~, ~)
        try
            Fu = app.Fin.ui;
            if isempty(Fu) || ~isvalid(Fu.panel) || ~strcmp(Fu.panel.Visible, 'on'), return; end
            switch app.Fin.mode
                case 'ask'
                    if isempty(seen.ask)
                        seen.ask = Fu.title.Text; seen.askRows = strjoin({Fu.steps(1:Fu.n).Text}, ' / ');
                        app.winKey(struct('Key', 'return'));
                    end
                case 'start'
                    seen.load = Fu.title.Text;
                case 'done'
                    seen.fin = true;
            end
        catch
        end
    end
end

function closeApp(app)
try app.Quiet = true; delete(app.Fig); catch, end
end

% SV, November 21, 2026: I added
function L = newLines(v, top0)
% v1.7.3: the app's log is newest-first; the lines added since top0 was the top line are the ones above it
v = cellstr(v); k = find(strcmp(v, top0), 1);
if isempty(k), L = v; else, L = v(1:k - 1); end
L = L(:);
end
%

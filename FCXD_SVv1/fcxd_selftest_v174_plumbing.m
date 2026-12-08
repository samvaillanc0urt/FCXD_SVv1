function fcxd_selftest_v174_plumbing(o, chk, ffmpeg, ffprobe)
% SV, November 25, 2026: I added this file (v1.7.4, T35, the FCXD_Plot thread for FCXD_Run).
% Two app problems from the TrainD1 re-track check (notes\Re-track background finding (2026-11-24).md, items 1-2):
%   A. Re-track panel: one worker per session, whatever calls tick (11-24 headless: 18 workers for 9 sessions), and
%      a failed "Upload again" shown as failed, not 'queued'; the panel's timer is restarted if it goes quiet.
%   B. "Upload again" without the raw .avi: the job is built from the .mp4 and only uploads (map bars, PDF).
%   C. requeueSession says whether the job was queued ([ok, why]).
% A uses a fake app and a test worker (no MATLAB started, no shared queue folder); B and C make a 2-s test video.
fprintf('\n--- T35: v1.7.4 plumbing (Re-track one worker per session, Upload again without the raw .avi) ---\n');
base = fullfile(o.dir, 't35');
if isfolder(base), rmdir(base, 's'); end
mkdir(base);

% ---------------------------------------------------------------- A. Re-track panel
cls = fullfile(base, 'cls'); mkdir(cls);
% SV, December 5, 2026: I changed
% writeLines(fullfile(cls, 'T35FakeApp.m'), { ...
%     'classdef T35FakeApp < handle'
%     '    % T35: the parts of FCXD_SVv1 the Re-track panel uses'
%     '    properties'
%     '        CtlDir = ''''; P = struct(''rtRun'', true, ''rtWorkers'', 3); Running = false;'
%     '        Tools = struct(''ffmpeg'', ''ffmpeg.exe''); Log = {}; Req = {}; ReqFail = {};'
%     '    end'
%     '    methods'
%     '        function logMsg(a, t), a.Log{end + 1} = t; end'
%     '        function say(a, m, ~), a.Log{end + 1} = [''SAY '' m]; end'
%     '        function setP(a, k, v), a.P.(k) = v; end'
%     '        function d = watchingDir(~), d = ''''; end'
%     '        function tf = sessionJobBusy(~, ~), tf = false; end'
%     '        function [ok, why] = requeueSession(a, d, ~)'
%     '            a.Req{end + 1} = d; ok = ~any(strcmp(a.ReqFail, d)); why = '''';'
%     '            if ~ok, why = ''Could not queue the video job: ffprobe failed (T35 test)''; end'
%     '        end'
%     '    end'
%     'end'});
% to this:  (v1.7.5 made "Show in Run tab" the default when P has no rtWatch: Re-track then opens each session in the
% Run tab and starts no background worker. T35 checks the background workers, so its fake app sets rtWatch = false.
% Found by the v1.7.6 full run, 2026-12-05: 4 T35 checks failed, "Unrecognized ... 'watchStart' for class 'T35FakeApp'")
writeLines(fullfile(cls, 'T35FakeApp.m'), { ...
    'classdef T35FakeApp < handle'
    '    % T35: the parts of FCXD_SVv1 the Re-track panel uses (background mode: rtWatch false)'
    '    properties'
    '        CtlDir = ''''; P = struct(''rtRun'', true, ''rtWorkers'', 3, ''rtWatch'', false); Running = false;'
    '        Tools = struct(''ffmpeg'', ''ffmpeg.exe''); Log = {}; Req = {}; ReqFail = {};'
    '    end'
    '    methods'
    '        function logMsg(a, t), a.Log{end + 1} = t; end'
    '        function say(a, m, ~), a.Log{end + 1} = [''SAY '' m]; end'
    '        function setP(a, k, v), a.P.(k) = v; end'
    '        function d = watchingDir(~), d = ''''; end'
    '        function tf = sessionJobBusy(~, ~), tf = false; end'
    '        function [ok, why] = requeueSession(a, d, ~)'
    '            a.Req{end + 1} = d; ok = ~any(strcmp(a.ReqFail, d)); why = '''';'
    '            if ~ok, why = ''Could not queue the video job: ffprobe failed (T35 test)''; end'
    '        end'
    '    end'
    'end'});
%
writeLines(fullfile(cls, 'T35Retrack.m'), { ...
    'classdef T35Retrack < FcxdRetrack'
    '    % T35: the Re-track panel with a test worker. The first worker start runs a tick, as the due timer did'
    '    % on 2026-11-24 (inside enqueue''s own tick, during the log''s scroll).'
    '    properties'
    '        Starts = {}; StateAtStart = {}; SavedAtStart = {}; NestOnce = true;'
    '    end'
    '    methods'
    '        function obj = T35Retrack(app, parent)'
    '            obj@FcxdRetrack(app, parent);'
    '        end'
    '        function startWorker(obj, sessDir, ~)'
    '            k = find(strcmp({obj.Q.sessDir}, sessDir), 1, ''last'');'
    '            obj.Starts{end + 1} = sessDir; obj.StateAtStart{end + 1} = obj.Q(k).state;'
    '            s = ''''; try s = jsondecode(fileread(fullfile(obj.Dir, [obj.Q(k).key ''.item.json'']))); s = s.state; catch, end'
    '            obj.SavedAtStart{end + 1} = s;'
    '            if obj.NestOnce, obj.NestOnce = false; obj.tick(); end'
    '        end'
    '    end'
    'end'});
addpath(cls); cleanPath = onCleanup(@() rmpath(cls));
fa = T35FakeApp(); fa.CtlDir = fullfile(base, 'ctlA');
sess = cell(1, 3);
for k = 1:3
    sess{k} = fullfile(base, 'expA', 'HabD1', sprintf('T35_%02d_HabD1_SV_Nov25', k)); mkdir(sess{k});
    fclose(fopen(fullfile(sess{k}, sprintf('T35_%02d_camera_preprocessed.mp4', k)), 'w'));   % uploads() looks for one
end
fa.ReqFail = sess(2);
f = uifigure('Visible', 'off'); pnl = uipanel(f);
Rt = T35Retrack(fa, pnl);
stop(Rt.Timer);                     % the test drives the ticks itself
Rt.enqueue(sess);
nPer = cellfun(@(s) sum(strcmp(Rt.Starts, s)), sess);
chk('T35 Re-track: 3 sessions queued, a tick runs inside the first worker''s start: one worker each (v1.7.3: 2 each)', ...
    isequal(nPer, [1 1 1]) && numel(Rt.Starts) == 3, sprintf('workers per session %s', mat2str(nPer)));
chk('T35 Re-track: each session is "starting", and saved so, before its worker starts', ...
    all(strcmp(Rt.StateAtStart, 'starting')) && all(strcmp(Rt.SavedAtStart, 'starting')), ...
    strjoin([Rt.StateAtStart, Rt.SavedAtStart], ' '));
q0 = {Rt.Q.state}; Rt.Ticking = true; Rt.tick(); Rt.Ticking = false;
chk('T35 Re-track: a tick while a tick runs returns at once (nothing changes)', isequal({Rt.Q.state}, q0), strjoin(q0, ' '));
for k = 1:3     % the workers report done (the files the real worker writes)
    P = struct('state', 'done', 'id', sprintf('T35_%02d', k), 'frame', 100, 'nFrames', 100, 'fps', 200, 'speedX', 4, ...
        'secLeft', 0, 'source', 'mp4', 'message', sprintf('T35_%02d: 100 frames, mouse tracked 99%%, track 5 cm, 4.0x live.', k), ...
        'pid', 0, 'time', datestr(now, 'yyyy-mm-dd HH:MM:SS'));
    fid = fopen(Rt.Q(k).progress, 'w'); fwrite(fid, jsonencode(P), 'char'); fclose(fid);
end
Rt.tick();
st1 = {Rt.Q.state};
Rt.tick();                          % the uploads after
up = {Rt.Q.upload};
[rowTxt, rowCol] = Rt.stateText(2);
chk('T35 Re-track: done read from the progress files, then "Upload again" for each', ...
    all(strcmp(st1, 'done')) && numel(fa.Req) == 3, sprintf('%s | %d upload calls', strjoin(st1, ' '), numel(fa.Req)));
chk('T35 Re-track: an Upload again that was not queued says failed (row, in orange, and the log), the others queued', ...
    strcmp(up{1}, 'queued') && strcmp(up{3}, 'queued') && startsWith(up{2}, 'failed: Could not queue') && ...
    contains(rowTxt, 'Upload again failed') && isequal(rowCol, [0.80 0.40 0.00]) && ...
    any(contains(fa.Log, 'Upload again not queued')), strjoin(up, ' | '));
% the watchdog: a healthy timer is left alone; a stopped one is made again and the log says so
start(Rt.Timer); pause(0.1); t1 = Rt.Timer; n0 = numel(fa.Log);
Rt.watchdog();
okHealthy = Rt.Timer == t1 && numel(fa.Log) == n0;
stop(Rt.Timer);
Rt.watchdog();
okRestart = isvalid(Rt.Timer) && strcmp(Rt.Timer.Running, 'on') && ~isvalid(t1) && contains(fa.Log{end}, 'had gone quiet');
chk('T35 Re-track: the watchdog leaves a running timer alone and starts a stopped one again (with a log line)', ...
    okHealthy && okRestart, fa.Log{end});
delete(Rt); delete(f); clear cleanPath;

% ---------------------------------------------------------------- B. Upload again without the raw .avi
if isempty(ffmpeg) || isempty(ffprobe)
    chk('T35 Upload again without the raw .avi (needs ffmpeg)', false, 'no ffmpeg on this PC'); return;
end
ex = fullfile(base, 'T35exp'); sd = fullfile(ex, 'HabD1', 'T35_HabD1_SV_Nov25'); mkdir(fullfile(sd, 'QuickTrack'));
id = 'T35_HabD1_SV_Nov25'; an = [id '_camera_2026-11-25_10-00-00'];
avi = fullfile(sd, [an '.avi']); mp4 = fullfile(sd, [an '_preprocessed.mp4']);
system(sprintf('"%s" -v error -y -f lavfi -i testsrc2=size=640x480:rate=50 -t 2 -c:v mjpeg -q:v 5 "%s"', ffmpeg, avi));
exp_ID = id; cs_dur = 20; us_dur = 2;
c0 = [2026 11 25 10 0 0];
ts = struct('camera_on', c0, 'camera_off', c0 + [0 0 0 0 0 2], 'csp_on', [], 'csp_off', [], 'csm_on', [], 'csm_off', [], ...
    'us_on', [], 'us_off', [], 'laser_on', [], 'laser_off', []);
session_info = struct('frames_logged', 100);
mat = fullfile(sd, [id '_2026-11-25_10-00-00.mat']);
save(mat, 'exp_ID', 'cs_dur', 'us_dur', 'ts', 'session_info');
mapOut = fullfile(sd, 'QuickTrack', [an '_track_freezing_map.png']);
imwrite(uint8(200 * ones(300, 400, 3)), mapOut);
ctl = fullfile(base, 'ctlB'); mkdir(fullfile(ctl, 'work', 'jobs'));
s = struct('prefix', id, 'mat', mat, 'txt', '', 'avi', avi, 'ffmpeg', ffmpeg, 'ffprobe', ffprobe, 'resolution', '640x480', ...
    'codec', 'libx264', 'crf', 23, 'preset', 'veryfast', 'infoBarStyle', 'sleek', 'beamBrokenState', 0, 'readRate', 0, ...
    'archiveDir', '', 'copyTo', '', 'copyFiles', {{mat}}, 'copyRaw', false, 'expectedFrames', 100, ...
    'controlDir', ctl, 'jobDir', fullfile(ctl, 'work', 'jobs'), 'waitCompress', false, 'waitUpload', false);
% the .mp4 made from the raw .avi with the app's own ffmpeg arguments, run here as T27 does (a background video job
% waits while the PC is busy, "Auto: PC busy", which would only slow this test down)
bj = fcxd_build_encode_job(struct('prefix', id, 'mat', mat, 'txt', '', 'avi', avi, 'out', mp4), ...
    struct('ffmpeg', ffmpeg, 'ffprobe', ffprobe, 'resolution', '640x480', 'codec', 'libx264', 'crf', 23, ...
    'preset', 'veryfast', 'workDir', fullfile(ctl, 'work', 'make'), 'infoBarStyle', 'sleek'));
a = bj.args; a{end} = mp4;
[stm, ~] = system(strjoin(cellfun(@(x) ['"' x '"'], a, 'UniformOutput', false), ' '));
chk('T35 the test session''s .mp4 is made from its raw .avi (the app''s own ffmpeg arguments)', stm == 0 && isfile(mp4), '');
movefile(avi, [avi '.gone']);               % the raw video is gone, as after a re-track from the .mp4
d0 = dir(mp4);
s2 = s; s2.jobId = [id '_look']; s2.workDir = fullfile(ctl, 'work', s2.jobId); s2.launch = false;
okBuild = true; msg = '';
try j2 = fcxd_start_encode(s2); catch e, okBuild = false; msg = e.message; end
J2 = struct('uploadOnly', false, 'args', {{'x'}}, 'rawPath', '');
if okBuild, J2 = jsondecode(fileread(j2.jobFile)); end
chk('T35 Upload again with no raw .avi: the job is built from the .mp4 (v1.7.3: "ffprobe failed ... No such file"), upload only, no ffmpeg arguments', ...
    okBuild && J2.uploadOnly && isempty(J2.args) && strcmp(J2.rawPath, avi) && isempty(j2.note), msg);
% the real job: map bars from the .mp4, the activity-map PDF; the .mp4 itself never made again
mc = fullfile(ctl, 'work', 'maps', [an '_map_clean.png']); mkdir(fileparts(mc)); copyfile(mapOut, mc);
s3 = s; s3.jobId = [id '_upload']; s3.workDir = fullfile(ctl, 'work', s3.jobId);
s3.mapClean = mc; s3.mapOut = mapOut; s3.quicktrackDir = fullfile(sd, 'QuickTrack'); s3.expDir = ex; s3.expName = 'T35exp';
j3 = fcxd_start_encode(s3);
st = waitJob(j3.statusPath, 180);
d1 = dir(mp4); mi = imfinfo(mapOut); pdf = fullfile(ex, 'T35exp activity maps.pdf');
chk('T35 ... and runs: frames checked against the session file, the map gets the .mp4''s bars, the PDF is made', ...
    strcmp(st.state, 'done') && startsWith(st.message, 'Done: 100 frames') && ~contains(st.message, 'not updated') && ...
    mi.Height > 300 && isfile(pdf), sprintf('%s | map %dx%d | pdf %d', st.message, mi.Width, mi.Height, isfile(pdf)));
chk('T35 ... the .mp4 was not made again (same size and time)', d1.bytes == d0.bytes && d1.datenum == d0.datenum, '');
% an upload-only job whose .mp4 went missing before it ran stops and says so (never compresses)
s4 = s; s4.jobId = [id '_gone']; s4.workDir = fullfile(ctl, 'work', s4.jobId); s4.launch = false;
j4 = fcxd_start_encode(s4);
movefile(mp4, [mp4 '.away']);
ps1 = fullfile(fileparts(which('fcxd_start_encode')), 'fcxd_job.ps1');
system(sprintf(['start "T35 job" /MIN powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden ' ...
    '-File "%s" -JobFile "%s"'], ps1, j4.jobFile));
st = waitJob(j4.statusPath, 60);
movefile([mp4 '.away'], mp4);
chk('T35 an upload-only job whose .mp4 is gone fails with "Upload again failed: the .mp4 ... is not there any more"', ...
    strcmp(st.state, 'failed') && startsWith(st.message, 'Upload again failed: the .mp4') && ~isfile(strrep(mp4, '.mp4', '.partial.mp4')), ...
    st.message);

% the bars of an .mp4 made with older Video settings are read from its height (TrainD1 of 2026-11-13: 556 = 480 + a
% 76-px top bar); a height no layout makes gets no bars (never a strip of the picture on the map)
sd2 = fullfile(ex, 'HabD2', 'T35_HabD2_SV_Nov25'); mkdir(fullfile(sd2, 'QuickTrack'));
mat2 = fullfile(sd2, [id '_2026-11-25_10-00-00.mat']); copyfile(mat, mat2);
mp42 = fullfile(sd2, [an '_preprocessed.mp4']); mo2 = fullfile(sd2, 'QuickTrack', [an '_track_freezing_map.png']);
hts = [556 700]; J5 = cell(1, 2); n5 = cell(1, 2);
for r = 1:2
    system(sprintf('"%s" -v error -y -f lavfi -i testsrc2=size=640x%d:rate=50 -t 2 -c:v libx264 -pix_fmt yuv420p "%s"', ...
        ffmpeg, hts(r), mp42));
    imwrite(uint8(200 * ones(300, 400, 3)), mo2);
    mc2 = fullfile(ctl, 'work', 'maps', sprintf('t35_old_%d.png', r)); copyfile(mo2, mc2);
    s5 = s; s5.mat = mat2; s5.avi = fullfile(sd2, [an '.avi']); s5.jobId = sprintf('%s_old%d', id, r);
    s5.workDir = fullfile(ctl, 'work', s5.jobId); s5.launch = false; s5.mapClean = mc2; s5.mapOut = mo2;
    try
        j5 = fcxd_start_encode(s5); J5{r} = jsondecode(fileread(j5.jobFile)); n5{r} = j5.note;
    catch e
        J5{r} = struct('mapFilter', 'ERROR'); n5{r} = e.message;
    end
end
chk('T35 an .mp4 made with older Video settings (556 px = 480 + 76): its 76-px top bar goes on the map, the log says so', ...
    contains(J5{1}.mapFilter, 'crop=iw:76:') && contains(n5{1}, '76-px top bar'), n5{1});
chk('T35 an .mp4 of a height no layout makes (700 px): no bars on the map, the log says so', ...
    isempty(J5{2}.mapFilter) && contains(n5{2}, 'not put on the QuickTrack map'), n5{2});

% ---------------------------------------------------------------- C. requeueSession says whether it queued the job
if ~o.ui, return; end
app = FCXD_SVv1('simulate', 'quiet');
app.setP('autoCopy', false);
app.setRunHold('compress', 'Run'); app.setRunHold('upload', 'Run');
n0 = numel(app.Jobs);
[ok1, why1] = app.requeueSession(sd, 'upload');
st = struct('state', '', 'message', '');
if ok1, st = waitJob(app.Jobs(end).statusPath, 120); end
chk('T35 requeueSession(d, ''upload'') with only the .mp4: ok, one job, done', ...
    ok1 && isempty(why1) && numel(app.Jobs) == n0 + 1 && strcmp(st.state, 'done'), sprintf('%s | %s', why1, st.message));
movefile(mp4, [mp4 '.away']);
[ok2, why2] = app.requeueSession(sd, 'upload');
movefile([mp4 '.away'], mp4);
chk('T35 requeueSession with neither .mp4 nor raw .avi: not ok, and why says what is missing (the Re-track row shows it)', ...
    ~ok2 && contains(why2, 'no camera video'), why2);
app.onClose();
end

function st = waitJob(statusPath, maxSec)
st = struct('state', '', 'message', '');
t0 = tic;
while toc(t0) < maxSec
    pause(1);
    try st = jsondecode(FCXD_SVv1.readJson(statusPath)); catch, end
    if any(strcmp(st.state, {'done', 'failed', 'discarded'})), return; end
end
end

function writeLines(p, L)
fid = fopen(p, 'w'); fprintf(fid, '%s\n', L{:}); fclose(fid);
end

function T = fcxd_selftest(varargin)
%FCXD_SVv1_SELFTEST  Automated tests of FCXD_SVv1 with simulated hardware.
%   fcxd_selftest                       core tests (about 2 minutes)
%   fcxd_selftest('encode', true)       + background video job (needs ffmpeg)
%   fcxd_selftest('ui', true)           + opens the app in simulation mode
%   fcxd_selftest('reference', matFile) + compare .mat layout with an FCXD .mat
%   fcxd_selftest('dir', folder)        where test files go (default: temp)
%   fcxd_selftest('ffmpeg', exe)        use this ffmpeg.exe (ffprobe.exe next to it)
%   fcxd_selftest('only', {'T27','T29'}) only these groups (T1-T15 share a setup and run together)
%   fcxd_selftest('preflight', 'warn')  'refuse' (default): stop before anything runs if the PC isn't ready
%                                       (space, disk speed, leftover test jobs, another MATLAB); 'warn'; 'off'
%   fcxd_selftest('needGB', 25)         free space wanted on the test folder's drive (default 22 for a full run,
%                                       2 per group with 'only'; wd2la's D: loses about 2x what the tests write)
%   fcxd_selftest('stopOnRefusal', false)  keep going after a group whose Launch was refused (default: stop there,
%                                       with the app's reason)
%   (SV, November 21, 2026: the last four added, v1.7.4)
%
%   Prints PASS/FAIL per check and a time line per group, and returns a table of results.

p = inputParser;
addParameter(p, 'encode', false);
addParameter(p, 'ui', false);
addParameter(p, 'reference', '');
addParameter(p, 'ffmpeg', '');
% SV, November 21, 2026: I added
% (v1.7.4 self-test speed-ups, Sam: "sure ... incorperate this info future tests")
addParameter(p, 'only', {});
addParameter(p, 'preflight', 'refuse');
addParameter(p, 'needGB', []);
addParameter(p, 'stopOnRefusal', true);
%
addParameter(p, 'dir', fullfile(tempdir, ['FCXD_SVv1_selftest_' datestr(now, 'yyyymmdd_HHMMSS')]));
parse(p, varargin{:});
% SV, November 16, 2026: I added
% (v1.6.5: one empty box photo per Day, kept on disk in the test apps' control folder; start every run without
% photos from an earlier run or test of the same day)
ebOld = dir(fullfile(tempdir, 'FCXD_SVv1_ctl_test', 'empty_box', '*.mat'));
for q = 1:numel(ebOld), delete(fullfile(ebOld(q).folder, ebOld(q).name)); end
%
o = p.Results;
if ~isfolder(o.dir), mkdir(o.dir); end
fprintf('\n===== FCXD_SVv1 self-test  (%s) =====\nFiles: %s\n', datestr(now), o.dir);

T = table('Size', [0 3], 'VariableTypes', {'string', 'logical', 'string'}, ...
    'VariableNames', {'check', 'pass', 'detail'});

% SV, November 21, 2026: I added
% (v1.7.4 self-test speed-ups, Sam: "sure ... incorperate this info future tests"; record and numbers in
% notes\Full self-test - needed, cost, speed-ups (2026-11-21).md)
% 1) 'only': the groups to run. T1-T15 are one block (they share T1's session and setup), T18-T34 one file each.
inlineNames = {'T1', 'T2', 'T3', 'T4', 'T5', 'T6', 'T6b', 'T7', 'T9', 'T8', 'T10', 'T11', 'T13', 'T14', 'T15'};
% SV, November 25, 2026: I changed
% laterNames = arrayfun(@(k) sprintf('T%d', k), 18:34, 'UniformOutput', false);
% to this:  (v1.7.4: T35 = Upload again without the raw .avi + Re-track double launch, Plot thread)
% SV, December 7, 2026: I changed
% laterNames = arrayfun(@(k) sprintf('T%d', k), 18:35, 'UniformOutput', false);
% to this:  (v1.7.6: T36 = the Plot-only start from the Plot shortcut)
% SV, December 8, 2026: I changed
% laterNames = arrayfun(@(k) sprintf('T%d', k), 18:36, 'UniformOutput', false);
% to this:  (v1.7.7: T37 = Open in Arduino IDE + the app folder in Setup check, T38 = test1_<ID> is a test run,
% T39 = Re-track's Clear finished stays cleared after a restart)
% SV, December 8, 2026: I changed
% laterNames = arrayfun(@(k) sprintf('T%d', k), 18:39, 'UniformOutput', false);
% to this:  (v1.7.8: T40 = the shock review, T41 = the idle timers draw only what changed, T42 = the end window's clock +
% the Video jobs pills)
% SV, December 9, 2026: I changed
% laterNames = arrayfun(@(k) sprintf('T%d', k), 18:42, 'UniformOutput', false);
% to this:  (v1.7.8: T43 camera frame ownership, T44 deleted ROI + Calibrate, both from the 5th Flr rig)
% SV, December 10, 2026: I changed
% laterNames = arrayfun(@(k) sprintf('T%d', k), 18:50, 'UniformOutput', false);
% to this:  (v1.7.9: T51 the reason label holds still)
% SV, December 10, 2026: I changed
% laterNames = arrayfun(@(k) sprintf('T%d', k), 18:51, 'UniformOutput', false);
% to this:  (v1.7.9: T52 the Camera light, Reconnect's 10 s, the ID folders checkbox)
laterNames = arrayfun(@(k) sprintf('T%d', k), 18:52, 'UniformOutput', false);
%
%
%
%
%
only = cellstr(o.only);
badNames = setdiff(only, [inlineNames laterNames]);
if ~isempty(badNames)
    error('fcxd_selftest:only', 'Unknown group(s): %s. Groups: %s', strjoin(badNames, ', '), ...
        strjoin([inlineNames laterNames], ' '));
end
runInline = isempty(only) || any(ismember(only, inlineNames));
if ~isempty(only)
    fprintf('Only: %s', strjoin(only, ' '));
    if runInline && ~all(ismember(inlineNames, only)), fprintf('  (T1-T15 share one setup: all of them run)'); end
    fprintf('\n');
end
% 2) preflight: refuse with the reason before anything runs (5 of 12 full runs Nov 16-20 were spoiled by D: space
% or leftovers although a rule said to look first)
needGB = o.needGB;
if isempty(needGB)
    if isempty(only)
        needGB = 22;   % a full run wrote 10.5-11.3 GB (v1.7.2, v1.7.3); wd2la's D: lost 1.96x that
    else
        needGB = max(3, 2 * (numel(intersect(only, laterNames)) + 4 * runInline));
    end
end
if ~strcmp(o.preflight, 'off')
    PF = fcxd_selftest_preflight(o.dir, needGB);
    fprintf('Preflight: %s\n', strjoin(PF.lines, '; '));
    if ~PF.ok
        fprintf(2, '\nPREFLIGHT: the PC is not ready for this run:\n');
        fprintf(2, '  - %s\n', PF.reasons{:});
        if strcmp(o.preflight, 'refuse')
            fprintf(2, 'Nothing ran. Fix the above, or run with ''preflight'', ''warn''.\n');
            T(end + 1, :) = {"preflight refused: " + string(strjoin(PF.reasons, ' | ')), false, ""};
            return;
        end
    end
end
% 3) a time line per group, and 4) stop after the first group whose Launch was refused and whose checks failed
% (the simulated app notes each "Cannot launch yet" in groot's FCXD_SVv1_refusals)
G = struct('group', {}, 'seconds', {}, 'checks', {}, 'failed', {}, 'testFolderGB', {}, 'driveDropGB', {}, ...
    'freeGB', {});
drv = regexp(char(o.dir), '^[A-Za-z]:', 'match', 'once');
g = [];
stopped = false;
tRun = tic;
setappdata(groot, 'FCXD_SVv1_refusals', {});
if ~runInline
    [ffmpeg, ffprobe] = fcxd_find_tools(o.ffmpeg);   % T1 finds them otherwise
end
if runInline
try
%

% ------------------------------------------------------------------ T1
mark('T1');   % SV, November 21, 2026: I added (v1.7.4: a time line per group)
fprintf('\n--- T1: full protocol, every event type ---\n');
P = baseP(o.dir, 'T1');
P.expdesign = [ ...
    1 0 0 0 0; 1 0 1 0 0; 0 1 0 0 0; 2 2 1 0 0; 1 0 0 1 0; ...
    2 2 0 1 0; 2 2 0 0 1; 1 0 0 0 1; 2 2 1 1 0; 0 1 1 1 1]';
P.cs_minus = 'FM Sweep1';
H = simH();
R = fcxd_run_session(P, H);
chk('T1 session finished ok', R.ok, R.errorMessage);
chk('T1 .mat saved', isfile(R.matPath), R.matPath);
chk('T1 .avi saved', isfile(R.aviPath), R.aviPath);
chk('T1 reward .txt saved', isfile(R.txtPath), R.txtPath);
chk('T1 csp.wav + csm.wav saved', all(cellfun(@isfile, R.wavFiles)) && numel(R.wavFiles) == 2, strjoin(R.wavFiles, ', '));
M = load(R.matPath);
want = {'cs_dur', 'cs_minus', 'cs_plus', 'csm_p', 'csp_p', 'exp_ID', 'min_trial_int', ...
        'max_trial_int', 't_baseline', 'ts', 'us_dur', 'xd', 'xd_labels', 't_post', 'session_info'};
chk('T1 .mat has FCXD variables (+ session_info)', isempty(setxor(fieldnames(M), want)), strjoin(fieldnames(M)', ' '));
ts = M.ts;
tsWant = {'csp_on', 'csp_off', 'csm_on', 'csm_off', 'us_on', 'us_off', 'laser_on', 'laser_off', ...
    'miniscope_on', 'miniscope_off', 'reward_on', 'reward_off', 'rewardArduino_on', 'camera_on', ...
    'rewardArduino_off', 'camera_off'};
chk('T1 ts fields and order match FCXD', isequal(fieldnames(ts)', tsWant), strjoin(fieldnames(ts)', ' '));
xd = P.expdesign;
nCsp = sum(xd(1, :) == 1); nCsm = sum(xd(2, :) == 1); nUs = sum(xd(3, :) == 1);
nLas = sum(xd(4, :) == 1); nRew = sum(xd(5, :) == 1);
chk('T1 CS+ on/off count', size(ts.csp_on, 1) == nCsp && size(ts.csp_off, 1) == nCsp, sprintf('%d/%d (want %d)', size(ts.csp_on, 1), size(ts.csp_off, 1), nCsp));
chk('T1 CS- on/off count', size(ts.csm_on, 1) == nCsm && size(ts.csm_off, 1) == nCsm, sprintf('%d (want %d)', size(ts.csm_on, 1), nCsm));
chk('T1 shock on/off count', size(ts.us_on, 1) == nUs && size(ts.us_off, 1) == nUs, sprintf('%d (want %d)', size(ts.us_on, 1), nUs));
chk('T1 laser on/off count', size(ts.laser_on, 1) == nLas && size(ts.laser_off, 1) == nLas, sprintf('%d (want %d)', size(ts.laser_on, 1), nLas));
chk('T1 reward on/off count', size(ts.reward_on, 1) == nRew && size(ts.reward_off, 1) == nRew, sprintf('%d (want %d)', size(ts.reward_on, 1), nRew));
dCsp = secs(ts.csp_off) - secs(ts.csp_on);
chk('T1 CS+ lasts cs_dur (+-0.1 s)', all(abs(dCsp - P.cs_dur) < 0.1), mat2str(dCsp', 3));
dUs = secs(ts.us_off) - secs(ts.us_on);
chk('T1 shock lasts us_dur (+-0.1 s)', all(abs(dUs - P.us_dur) < 0.1), mat2str(dUs', 3));
% shock in event 2 starts cs_dur-us_dur after CS+ #2 onset
lead = secs(ts.us_on(1, :)) - secs(ts.csp_on(2, :));
chk('T1 shock starts at cs_dur - us_dur into the CS', abs(lead - (P.cs_dur - P.us_dur)) < 0.1, sprintf('%.3f s', lead));
dRew = secs(ts.reward_off) - secs(ts.reward_on);
chk('T1 reward-only event lasts reward_dur', abs(dRew(1) - P.reward_dur) < 0.1, mat2str(dRew', 3));
iti = M.session_info.iti_s;
chk('T1 ITIs are whole seconds within [min,max]', numel(iti) == size(xd, 2) - 1 && ...
    all(iti >= P.min_trial_int & iti <= P.max_trial_int & iti == round(iti)), mat2str(iti));
L = M.session_info.pin_log;
chk('T1 shock pin high exactly once per shock event', sum([L.value] == 1 & strcmp({L.pin}, 'D4')) == nUs, '');
% SV, November 13, 2026: I added
% (v1.6.4, Sam: no pokes, pumps or pump during a shock) the reward Arduino's D10 is LOW whenever the shock
% pin goes HIGH, and goes HIGH again right after the shock; session_info.reward_hold has one row per shock
d10 = L(strcmp({L.pin}, 'D10')); d4 = L(strcmp({L.pin}, 'D4'));
okHold = isfield(M.session_info, 'reward_hold') && size(M.session_info.reward_hold, 1) == nUs;
for q = 1:numel(d4)
    prev = d10([d10.t] <= d4(q).t); next = d10([d10.t] >= d4(q).t);
    if d4(q).value == 1, okHold = okHold && ~isempty(prev) && prev(end).value == 0; end
    if d4(q).value == 0 && q > 1 && d4(q - 1).value == 1, okHold = okHold && ~isempty(next) && next(1).value == 1; end
end
chk('T1 reward Arduino held off (D10 LOW) during every shock, back on right after; times in session_info.reward_hold', okHold, ...
    sprintf('%d shocks, D10 low %d / high %d', nUs, sum([d10.value] == 0), sum([d10.value] == 1)));
%
chk('T1 every pin back to idle at the end', idleAtEnd(H.ard), pinStates(H.ard));
csp3 = sum([L.value] == 1 & strcmp({L.pin}, 'D3'));
chk('T1 CS+ tone TTL (D3) raised once per CS+ event', csp3 == nCsp, sprintf('%d', csp3));
csm5 = sum([L.value] == 1 & strcmp({L.pin}, 'D5'));
chk('T1 CS- FM TTL (D5) raised once per CS- event', csm5 == nCsm, sprintf('%d', csm5));
chk('T1 sounds played once per tone/FM CS', numel(H.audio.Plays) == nCsp + nCsm, sprintf('%d', numel(H.audio.Plays)));
camSec = secs(ts.camera_off) - secs(ts.camera_on);
chk('T1 video frames written = acquired', R.framesAcquired == R.framesLogged && R.framesLogged > 0, sprintf('%d / %d', R.framesLogged, R.framesAcquired));
chk('T1 video frames match recording time at the camera rate (+-15)', abs(R.framesLogged - camSec*H.cam.SimFps) < 15, sprintf('%d frames, %.2f s', R.framesLogged, camSec));
% FCXD_SVv1 1.1: TDT sync pulses on D8 + the time of every frame
si = M.session_info;
up8 = sum(strcmp({L.pin}, 'D8') & [L.value] == 1);
chk('T1 sync pulses on D8, all logged in session_info.sync', up8 >= 3 && size(si.sync.on, 1) == up8 && size(si.sync.off, 1) == up8, ...
    sprintf('%d pulses, %d on, %d off', up8, size(si.sync.on, 1), size(si.sync.off, 1)));
if up8 >= 2 && size(si.sync.off, 1) == size(si.sync.on, 1)
    w = secs(si.sync.off) - secs(si.sync.on);
    chk('T1 first sync pulse 0.5 s, the others 0.1 s (+0.06)', w(1) > 0.49 && w(1) < 0.56 && all(w(2:end) > 0.09 & w(2:end) < 0.16), mat2str(w', 3));
    % SV, November 16, 2026: I changed
    % late = secs(si.sync.on) - secs(ts.camera_on) - 1 - 10 * (0:size(si.sync.on, 1) - 1)';
    % chk('T1 sync pulses 1 s after camera start, then every 10 s (late <= 0.3 s)', all(late >= -0.01 & late <= 0.3), mat2str(late', 3));
    % to this:  (v1.6.5: the camera starts before the session clock; the pulses start 1 s after the clock)
    late = secs(si.sync.on) - secs(si.clock_start) - 1 - 10 * (0:size(si.sync.on, 1) - 1)';
    chk('T1 sync pulses 1 s after the session clock starts (the camera already running), then every 10 s (late <= 0.3 s)', ...
        isfield(si, 'clock_start') && all(late >= -0.01 & late <= 0.3) && secs(si.sync.on(1, :)) > secs(ts.camera_on), mat2str(late', 3));
    %
end
ft1 = si.frame_times;
chk('T1 frame_times: one per video frame, increasing', si.frame_times_complete && numel(ft1) == R.framesLogged && all(diff(ft1) > 0), ...
    sprintf('%d times, %d frames', numel(ft1), R.framesLogged));
chk('T1 fps_measured = the camera''s real rate (49.973)', abs(si.fps_measured - H.cam.SimFps) < 0.01, sprintf('%.4f', si.fps_measured));
[ffmpeg, ffprobe] = fcxd_find_tools(o.ffmpeg);
if ~isempty(ffprobe)
    n = probeFrames(ffprobe, R.aviPath);
    chk('T1 ffprobe frame count of .avi = frames written', n == R.framesLogged, sprintf('%d', n));
end
[okLog, why] = checkRewardLog(R.txtPath);
chk('T1 reward log format (JSON lines, CRLF, start_ttl first, blank line at end)', okLog, why);
chk('T1 reward counts in session_info match log', M.session_info.reward_log.rewards == countIn(R.txtPath, '"reward_delivery", "pin": 4, "state": 0'), '');
if ~isempty(o.reference) && isfile(o.reference)
    Ref = load(o.reference);
    chk('T1 same variables as the reference FCXD .mat', isempty(setxor(fieldnames(Ref), setdiff(want, {'session_info'}))), strjoin(fieldnames(Ref)', ' '));
    chk('T1 csp_p struct same as reference', isequal(fieldnames(Ref.csp_p), fieldnames(M.csp_p)) && isequal(class(Ref.csp_p.name), class(M.csp_p.name)), '');
    chk('T1 xd_labels same as reference', isequal(Ref.xd_labels, M.xd_labels), '');
    chk('T1 ts value types same as reference', isequal(size(Ref.ts.camera_on), size(M.ts.camera_on)) && isa(M.ts.camera_on, class(Ref.ts.camera_on)), '');
end
T1 = R;

% ------------------------------------------------------------------ T2
mark('T2');   % SV, November 21, 2026: I added (v1.7.4: a time line per group)
fprintf('\n--- T2: ABORT in the middle of a shock ---\n');
P = baseP(o.dir, 'T2');
P.expdesign = [1; 0; 1; 0; 0];
P.cs_dur = 4; P.us_dur = 2.5;
H = simH();
t = tic;
ui.abortRequested = @() toc(t) > P.t_baseline + 2.5;   % inside the shock window
R = fcxd_run_session(P, H, ui);
chk('T2 reported as aborted', R.aborted && ~R.ok, R.errorMessage);
chk('T2 shock pin OFF after abort', H.ard.get('D4') == 0, sprintf('D4=%g', H.ard.get('D4')));
chk('T2 all outputs idle after abort', idleAtEnd(H.ard), pinStates(H.ard));
chk('T2 .mat still saved', isfile(R.matPath), R.matPath);
if isfile(R.matPath)
    M = load(R.matPath);
    chk('T2 session_info.aborted = true', M.session_info.aborted, '');
    chk('T2 open shock/CS intervals closed in ts', size(M.ts.us_on, 1) == size(M.ts.us_off, 1) && ...
        size(M.ts.csp_on, 1) == size(M.ts.csp_off, 1), '');
end
chk('T2 video stopped and fully written', ~H.cam.Recording && R.framesLogged == R.framesAcquired && R.framesLogged > 0, sprintf('%d', R.framesLogged));
chk('T2 reward log closed (port free)', isempty(H.logger.S) && H.logger.Fid < 0, '');

% ------------------------------------------------------------------ T3
mark('T3');   % SV, November 21, 2026: I added (v1.7.4: a time line per group)
fprintf('\n--- T3: control Arduino fails mid-session ---\n');
P = baseP(o.dir, 'T3');
P.expdesign = [1 0 1 0 0; 1 0 1 0 0]';
H = simH();
H.ard.FailAfterWrites = H.ard.Writes + 4;
R = fcxd_run_session(P, H);
chk('T3 error reported, not a crash', ~R.ok && contains(R.errorMessage, 'Simulated Arduino failure'), R.errorMessage);
chk('T3 shock pin OFF after the error', H.ard.get('D4') == 0, '');
chk('T3 .mat still saved', isfile(R.matPath), '');
chk('T3 camera stopped', ~H.cam.Recording, '');

% ------------------------------------------------------------------ T4
mark('T4');   % SV, November 21, 2026: I added (v1.7.4: a time line per group)
fprintf('\n--- T4: pulsed light CS ---\n');
P = baseP(o.dir, 'T4');
P.cs_plus = 'Pulsed Light1'; P.flicker_freq1 = 5; P.light_dc1 = 0.5;
P.expdesign = [1; 0; 0; 0; 0]; P.cs_dur = 2;
P.run_PG = 0; P.doReward = 0;
H = simH();
R = fcxd_run_session(P, H);
L = H.ard.Log;
on7 = sum(strcmp({L.pin}, 'D7') & [L.value] == 1);
chk('T4 light pulses ~5 Hz for 2 s (9-11 pulses)', on7 >= 9 && on7 <= 11, sprintf('%d pulses', on7));
chk('T4 light off at the end', H.ard.get('D7') == 0, '');
chk('T4 ok without camera / reward Arduino', R.ok && isempty(R.aviPath) && isempty(R.txtPath), R.errorMessage);

% ------------------------------------------------------------------ T5
mark('T5');   % SV, November 21, 2026: I added (v1.7.4: a time line per group)
fprintf('\n--- T5: bad settings are refused before anything starts ---\n');
P = baseP(o.dir, 'T5'); P.expdesign = zeros(5, 0);
H = simH(); nw = H.ard.Writes;
threw = false;
try fcxd_run_session(P, H); catch e, threw = contains(e.message, 'No events'); end
chk('T5 empty event list refused', threw && H.ard.Writes == nw, '');
P = baseP(o.dir, 'T5'); P.expdesign = [1; 0; 1; 0; 0]; P.us_dur = 99;
threw = false;
try fcxd_run_session(P, H); catch e, threw = contains(e.message, 'Shock duration'); end
chk('T5 shock longer than CS refused', threw, '');
P = baseP(o.dir, 'T5'); P.exp_ID = 'bad/name';
threw = false;
try fcxd_run_session(P, H); catch, threw = true; end
chk('T5 bad experiment ID refused', threw, '');

% ------------------------------------------------------------------ T6
mark('T6');   % SV, November 21, 2026: I added (v1.7.4: a time line per group)
fprintf('\n--- T6: reward-log alignment uses start_ttl ---\n');
f = fullfile(o.dir, 'align_test_reward_data.txt');
fid = fopen(f, 'w');
fprintf(fid, '{"pin_name": "start_ttl", "pin": 10, "state": 1, "time": 5000}\r\n');
fprintf(fid, '{"pin_name": "IR_beam_check", "pin": 3, "state": 0, "time": 6900}\r\n');
fprintf(fid, '{"pin_name": "reward_delivery", "pin": 4, "state": 0, "time": 7000}\r\n');
fprintf(fid, '{"pin_name": "reward_delivery", "pin": 4, "state": 1, "time": 7600}\r\n');
fprintf(fid, '{"pin_name": "IR_beam_check", "pin": 3, "state": 1, "time": 8000}\r\n\r\n');
fclose(fid);
lg = fcxd_build_encode_job('__loadRewardLog__', struct('txt', f, 'offset', 1.5));
chk('T6 reward at 2.0 s after start_ttl -> 3.5 s after camera_on', abs(lg.rewardDeliveries - 3.5) < 1e-9, mat2str(lg.rewardDeliveries));
chk('T6 beam event -> 4.5 s after camera_on', abs(lg.beamBreaks - 4.5) < 1e-9, mat2str(lg.beamBreaks));
chk('T6 pump interval 3.5-4.1 s', isequal(size(lg.rewardIntervals), [1 2]) && all(abs(lg.rewardIntervals - [3.5 4.1]) < 1e-9), mat2str(lg.rewardIntervals));
chk('T6 poke interval 3.4-4.5 s (beam 0 = broken)', isequal(size(lg.pokeIntervals), [1 2]) && all(abs(lg.pokeIntervals - [3.4 4.5]) < 1e-9), mat2str(lg.pokeIntervals));
% info bar on the video's own timeline (camera 49.973 fps, file says 50)
ev6 = struct('csPlus', [10 40], 'csMinus', zeros(0, 2), 'shock', zeros(0, 2), 'laser', zeros(0, 2), ...
    'laserTriggers', zeros(0, 1), 'duration', 100);
lg6 = struct('rewardDeliveries', 20, 'beamBreaks', zeros(0, 1), 'rewardIntervals', [20 20.6], 'pokeIntervals', zeros(0, 2));
ev6v = fcxd_build_encode_job('__toVideoTime__', struct('ev', ev6, 'log', lg6, 'ft', (0:6000)' / 49.973, 'fps', 50));
chk('T6 info bar: tone 40 s after camera_on drawn at 39.979 s of video', all(abs(ev6v.csPlus - [10 40] * 49.973 / 50) < 1e-6), mat2str(ev6v.csPlus, 7));
chk('T6 info bar: empty event lists stay empty', isequal(size(ev6v.shock), [0 2]) && isequal(size(ev6v.laserTriggers), [0 1]), '');

% SV, November 12, 2026: I added
% ------------------------------------------------------------------ T6b
mark('T6b');   % SV, November 21, 2026: I added (v1.7.4: a time line per group)
% v1.5.7: an installed copy cleans up what an older install left behind
fprintf('\n--- T6b: old install leftovers removed ---\n');
appsT = fullfile(o.dir, 'fake_apps');
meT = fullfile(appsT, 'FCXD_SVv1 - 1');
leftT = fullfile(appsT, 'FCXD_SVv1');
otherT = fullfile(appsT, 'FCXD_SVv1 - 2');
mkdir(meT); mkdir(fullfile(leftT, 'third_party')); mkdir(otherT);
writeTxt(fullfile(meT, 'FCXD_SVv1.m'), '% me');
writeTxt(fullfile(leftT, 'third_party', 'fcxd_t6b_leftover.m'), 'function fcxd_t6b_leftover, end');
writeTxt(fullfile(otherT, 'FCXD_SVv1.m'), '% a complete other install');
addpath(fullfile(leftT, 'third_party'));
m6 = FCXD_SVv1.cleanOldInstalls(appsT, fullfile(o.dir, 'not_installed'));
chk('T6b does nothing when not run from an install', isempty(m6) && isfolder(leftT), strjoin(m6, ' | '));
m6 = FCXD_SVv1.cleanOldInstalls(appsT, meT);
chk('T6b leftover folder deleted', ~isfolder(leftT), strjoin(m6, ' | '));
chk('T6b leftover taken off the MATLAB path', isempty(which('fcxd_t6b_leftover')), which('fcxd_t6b_leftover'));
chk('T6b own folder and a complete other install kept', isfile(fullfile(meT, 'FCXD_SVv1.m')) && isfile(fullfile(otherT, 'FCXD_SVv1.m')), '');
% W1 pop-up content: an older second install is reported with its path
writeTxt(fullfile(meT, 'FCXD_SVv1.m'), sprintf('classdef x\n        VERSION  = ''1.5.7 (2026-11-12)''\n'));
writeTxt(fullfile(otherT, 'FCXD_SVv1.m'), sprintf('classdef x\n        VERSION  = ''1.5.1 (2026-11-11)''\n'));
[~, st6] = FCXD_SVv1.cleanOldInstalls(appsT, meT);
chk('T6b older second install reported (v1.5.1, its folder)', numel(st6) == 1 && strcmp(st6(1).folder, otherT) && startsWith(st6(1).version, '1.5.1'), '');
msg6 = FCXD_SVv1.oldCodeMessage(st6);
chk('T6b pop-up text has the folder to delete', contains(msg6, otherT) && contains(msg6, 'Close MATLAB'), msg6);
writeTxt(fullfile(otherT, 'FCXD_SVv1.m'), sprintf('classdef x\n        VERSION  = ''1.6 (2026-12-01)''\n'));
[~, st6] = FCXD_SVv1.cleanOldInstalls(appsT, meT);
chk('T6b running copy older than an install -> reported', numel(st6) == 1 && strcmp(st6(1).folder, meT) && contains(st6(1).why, 'is installed'), '');
chk('T6b version numbers compare', FCXD_SVv1.versionNum('1.5.10 (x)') > FCXD_SVv1.versionNum('1.5.7') && FCXD_SVv1.versionNum('?') == 0, '');
chk('T6b short versions work in R2020b (1.6, 2)', FCXD_SVv1.versionNum('1.6 (x)') == 1006000 && FCXD_SVv1.versionNum('2') == 2000000, '');
%

% ------------------------------------------------------------------ T7
mark('T7');   % SV, November 21, 2026: I added (v1.7.4: a time line per group)
if o.encode
    fprintf('\n--- T7: background video job (compress, verify, archive, copy) ---\n');
    if isempty(ffmpeg)
        chk('T7 ffmpeg found', false, 'ffmpeg.exe not found');
    else
        box = fullfile(o.dir, 'fake_box');
        s = struct('prefix', P_id(T1), 'mat', T1.matPath, 'txt', T1.txtPath, 'avi', T1.aviPath, ...
            'ffmpeg', ffmpeg, 'ffprobe', ffprobe, 'resolution', '640x480', 'codec', 'libx265', ...
            'crf', 24, 'preset', 'veryfast', 'readRate', 0, ...
            'archiveDir', fullfile(o.dir, 'og_large_vids'), 'copyTo', box, ...
            'copyFiles', {[{T1.matPath, T1.txtPath}, T1.wavFiles]}, 'copyRaw', false, ...
            'expectedFrames', T1.framesLogged);
        % SV, November 12, 2026: I added
        s.controlDir = fullfile(o.dir, 'ctl_t7');     % never the real pause.flag
        %
        job = fcxd_start_encode(s);
        t = tic; st = struct('state', 'queued', 'message', '');
        while toc(t) < 600
            pause(2);
            try st = jsondecode(FCXD_SVv1.readJson(job.statusPath)); catch, end
            if any(strcmp(st.state, {'done', 'failed'})), break; end
        end
        chk('T7 job finished', strcmp(st.state, 'done'), [st.state ': ' st.message]);
        chk('T7 .mp4 made', isfile(job.outPath), job.outPath);
        if isfile(job.outPath)
            chk('T7 .mp4 has every frame', probeFrames(ffprobe, job.outPath) == T1.framesLogged, ...
                sprintf('%d vs %d', probeFrames(ffprobe, job.outPath), T1.framesLogged));
        end
        [~, an, ae] = fileparts(T1.aviPath);
        chk('T7 raw .avi moved to og_large_vids (kept)', isfile(fullfile(o.dir, 'og_large_vids', [an ae])) && ~isfile(T1.aviPath), '');
        [~, mn, me] = fileparts(job.outPath);
        chk('T7 .mp4 copied to Box folder', isfile(fullfile(box, [mn me])), box);
        [~, tn, te] = fileparts(T1.matPath);
        chk('T7 .mat copied to Box folder', isfile(fullfile(box, [tn te])), '');
        % SV, November 12, 2026: I added  (v1.5.9, Sam's pick B: the done row lists the 4 steps)
        ck = char(10003); da = char(8211);
        % SV, December 8, 2026: I changed
        % want = sprintf('%s mp4 %s %d/%d %s raw %s Box', ck, ck, T1.framesLogged, T1.framesLogged, ck, ck);
        % chk('T7 done row: every step ticked ("<check> mp4 <check> N/N <check> raw <check> Box")', ...
        %     isfield(st, 'archived') && isequal(st.archived, true) && strcmp(FCXD_SVv1.doneChecklist(st), want), ...
        %     strrep(strrep(FCXD_SVv1.doneChecklist(st), ck, 'v'), da, '-'));
        % st0 = struct('framesOut', 1822, 'framesExpected', 1822, 'copied', false, 'archived', true);
        % chk('T7 ... a skipped step gets a dash (test run: "- Box")', ...
        %     strcmp(FCXD_SVv1.doneChecklist(st0), sprintf('%s mp4 %s 1822/1822 %s raw %s Box', ck, ck, ck, da)), '');
        % to this (v1.7.8, Sam's pick B: the steps in words, "Compressed . Info bar . Raw archived . On Box"; this
        % call gives no info bar, so that step is left out; the frame count only when it does not match):
        dt = [' ' char(183) ' '];
        want = [ck ' Compressed' dt ck ' Raw archived' dt ck ' On Box'];
        chk('T7 done row: every step done ("<check> Compressed . <check> Raw archived . <check> On Box")', ...
            isfield(st, 'archived') && isequal(st.archived, true) && strcmp(FCXD_SVv1.doneChecklist(st), want), ...
            strrep(strrep(FCXD_SVv1.doneChecklist(st), ck, 'v'), da, '-'));
        st0 = struct('framesOut', 1822, 'framesExpected', 1822, 'copied', false, 'archived', true);
        chk('T7 ... a skipped step gets a dash (test run: "- Not on Box"); info bar given: "<check> Info bar"', ...
            strcmp(FCXD_SVv1.doneChecklist(st0), [ck ' Compressed' dt ck ' Raw archived' dt da ' Not on Box']) && ...
            strcmp(FCXD_SVv1.doneChecklist(st0, false, true), [ck ' Compressed' dt ck ' Info bar' dt ck ' Raw archived' dt da ' Not on Box']), ...
            FCXD_SVv1.doneChecklist(st0, false, true));
        %
        %
        % SV, November 12, 2026: I added  (v1.5.7: compress message, upload in pieces with %)
        Jt = jsondecode(fileread(job.jobFile));
        chk('T7 compress message says the info bar is added', contains(Jt.compressMsg, 'adding info bar'), Jt.compressMsg);
        dm = dir(job.outPath); db = dir(fullfile(box, [mn me]));
        chk('T7 uploaded .mp4 is complete (same size)', ~isempty(dm) && ~isempty(db) && db(1).bytes == dm(1).bytes, '');
        %
        if isfile(job.outPath)
            [~, out] = system(sprintf('"%s" -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0 "%s"', ffprobe, job.outPath));
            % SV, November 19, 2026: I changed
            % chk('T7 sleek .mp4 is 640 x 556 (480 video + 76 bar)', contains(out, '640,556'), strtrim(out));
            % to this:  (v1.6.9, on purpose: the sleek bar is 88 px, fcxd_bar_layout videoTopH, with the timeline rows)
            hv7 = 480 + fcxd_bar_layout().videoTopH;
            chk(sprintf('T7 sleek .mp4 is 640 x %d (480 video + %d bar)', hv7, hv7 - 480), contains(out, sprintf('640,%d', hv7)), strtrim(out));
            %
            png = fullfile(o.dir, 'sleek_bar_frame.png');
            system(sprintf('"%s" -y -v error -ss %.2f -i "%s" -frames:v 1 "%s"', ffmpeg, ...
                min(12, T1.framesLogged / 50 / 2), job.outPath, png));
            chk('T7 frame grabbed from the .mp4', isfile(png), png);
            ffl = dir(fullfile(fileparts(job.progressPath), '*_ffmpeg.log'));
            warnTxt = '';
            for q = 1:numel(ffl), warnTxt = [warnTxt fileread(fullfile(ffl(q).folder, ffl(q).name))]; end %#ok<AGROW>
            chk('T7 ffmpeg reported no filter errors', isempty(regexpi(warnTxt, 'error|invalid', 'once')), warnTxt);
        end
        % classic bar still builds
        s2 = s; s2.launch = false; s2.infoBarStyle = 'classic';
        s2.avi = fullfile(o.dir, 'og_large_vids', [an ae]);   % the job moved the raw file
        try
            j2 = fcxd_start_encode(s2);
            chk('T7 classic info bar filter builds', isfile(j2.jobFile), '');
        catch e
            chk('T7 classic info bar filter builds', false, e.message);
        end
        % SV, November 12, 2026: I added
        % T7c (v1.5.5): "Camera only" .mp4, Pause button, auto-pause when the camera falls behind
        fprintf('\n--- T7c: camera-only video, pause, auto-pause ---\n');
        ctl = fullfile(o.dir, 'ctl_t7c');
        if ~isfolder(ctl), mkdir(ctl); end
        recf = fullfile(ctl, 'recording.json');
        d3 = fullfile(o.dir, 'T7c');
        if ~isfolder(d3), mkdir(d3); end
        copyfile(T1.matPath, d3); copyfile(T1.txtPath, d3);
        [~, mn3, me3] = fileparts(T1.matPath); [~, tn3, te3] = fileparts(T1.txtPath);
        s3 = s; s3.mat = fullfile(d3, [mn3 me3]); s3.txt = fullfile(d3, [tn3 te3]);
        s3.avi = fullfile(o.dir, 'og_large_vids', [an ae]);
        s3.infoBarStyle = 'none'; s3.archiveDir = ''; s3.copyTo = ''; s3.copyFiles = {};
        s3.controlDir = ctl;
        writeTxt(fullfile(ctl, 'pause.flag'), 'test');
        j3 = fcxd_start_encode(s3);
        J3 = jsondecode(fileread(j3.jobFile));
        chk('T7c compress message says no info bar', contains(J3.compressMsg, 'no info bar'), J3.compressMsg);
        st3 = struct('state', '', 'message', '');
        t = tic;
        % SV, November 19, 2026: I changed
        % while toc(t) < 40
        % to this:
        % (v1.6.8 full run: on wd2la the job's PowerShell needed ~90 s before its first status, because compiling its
        % CPU-meter C# (Add-Type) took 88 s that day; the job itself was right. Wait for the job to start, up to 180 s)
        while toc(t) < 180
        %
            pause(1);
            try st3 = jsondecode(FCXD_SVv1.readJson(j3.statusPath)); catch, end
            if strcmp(st3.state, 'paused'), break; end
        end
        chk('T7c waits while paused (Pause button)', strcmp(st3.state, 'paused') && startsWith(st3.message, 'Paused by you'), [st3.state ': ' st3.message]);
        writeTxt(recf, '{"recording":true,"backlog":500}');
        delete(fullfile(ctl, 'pause.flag'));
        t = tic;
        while toc(t) < 30
            pause(1);
            writeTxt(recf, '{"recording":true,"backlog":500}');
            try st3 = jsondecode(FCXD_SVv1.readJson(j3.statusPath)); catch, end
            % SV, November 13, 2026: I changed
            % if strcmp(st3.state, 'paused') && contains(st3.message, 'camera'), break; end
            % to this:  (v1.6.4: jobs wait for the whole recording, rig bug Fib.PMA_02)
            if strcmp(st3.state, 'paused') && contains(st3.message, 'recording'), break; end
            %
        end
        % SV, November 13, 2026: I changed
        % chk('T7c auto-pauses while the camera is 500 frames behind', contains(st3.message, 'camera'), [st3.state ': ' st3.message]);
        % to this:
        chk('T7c waits while a session records (v1.6.4: the whole recording, not only when behind)', ...
            strcmp(st3.state, 'paused') && contains(st3.message, 'waits while recording'), [st3.state ': ' st3.message]);
        %
        chk('T7c CPU file written for the meter', isfile(fullfile(ctl, 'cpu.json')), '');
        % SV, November 13, 2026: I added
        % (v1.6.4) still waiting while recording with the camera on time
        t = tic;
        while toc(t) < 12
            pause(1);
            writeTxt(recf, '{"recording":true,"backlog":0}');
            try st3 = jsondecode(FCXD_SVv1.readJson(j3.statusPath)); catch, end
        end
        chk('T7c still waits 12 s later while recording on time (backlog 0)', strcmp(st3.state, 'paused'), [st3.state ': ' st3.message]);
        %
        t = tic;
        while toc(t) < 600
            pause(1);
            % SV, November 13, 2026: I changed
            % writeTxt(recf, '{"recording":true,"backlog":0}');
            % to this:  (v1.6.4: the session ended: the app writes recording:false)
            writeTxt(recf, '{"recording":false,"backlog":0}');
            %
            try st3 = jsondecode(FCXD_SVv1.readJson(j3.statusPath)); catch, end
            if any(strcmp(st3.state, {'done', 'failed'})), break; end
        end
        chk('T7c resumes by itself after the session ends and finishes', strcmp(st3.state, 'done'), [st3.state ': ' st3.message]);
        if isfile(j3.outPath)
            [~, out3] = system(sprintf('"%s" -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0 "%s"', ffprobe, j3.outPath));
            chk('T7c camera-only .mp4 is 640 x 480 (no bar)', contains(out3, '640,480'), strtrim(out3));
            chk('T7c camera-only .mp4 has every frame', probeFrames(ffprobe, j3.outPath) == T1.framesLogged, ...
                sprintf('%d vs %d', probeFrames(ffprobe, j3.outPath), T1.framesLogged));
        end
        % T7d (v1.5.6): tones played silently -> "SILENT" outline pill + hollow tones (M2)
        fprintf('\n--- T7d: silent tones in the video info bar ---\n');
        d4 = fullfile(o.dir, 'T7d');
        if ~isfolder(d4), mkdir(d4); end
        M4 = load(T1.matPath);
        M4.session_info.sound.on = false; M4.session_info.sound.gain = 0;
        save(fullfile(d4, [mn3 me3]), '-struct', 'M4');
        copyfile(T1.txtPath, d4);
        s4 = s; s4.mat = fullfile(d4, [mn3 me3]); s4.txt = fullfile(d4, [tn3 te3]);
        s4.avi = fullfile(o.dir, 'og_large_vids', [an ae]);
        s4.infoBarStyle = 'sleek'; s4.archiveDir = ''; s4.copyTo = ''; s4.copyFiles = {};
        s4.controlDir = ctl; s4.workDir = fullfile(d4, 'work');
        if isfile(recf), delete(recf); end
        j4 = fcxd_start_encode(s4);
        J4 = jsondecode(fileread(j4.jobFile));
        chk('T7d compress message says tones silent', contains(J4.compressMsg, 'tones silent'), J4.compressMsg);
        flt = fileread(fullfile(d4, 'work', [s4.prefix '_filter.txt']));
        chk('T7d filter lights a SILENT pill', contains(flt, 'SILENT') && ...
            isfile(fullfile(d4, 'work', 'sleek_pill_tone_silent.png')), '');   % the pill .png is an ffmpeg input, not in the filter text
        st4 = struct('state', '', 'message', '');
        t = tic;
        while toc(t) < 600
            pause(2);
            try st4 = jsondecode(FCXD_SVv1.readJson(j4.statusPath)); catch, end
            if any(strcmp(st4.state, {'done', 'failed'})), break; end
        end
        chk('T7d silent-tone video finished', strcmp(st4.state, 'done'), [st4.state ': ' st4.message]);
        if isfile(j4.outPath)
            tTone = secs(M4.ts.csp_on(1, :)) - secs(M4.ts.camera_on(1, :)) + min(1, double(M4.cs_dur) / 2);
            png4 = fullfile(o.dir, 'silent_tone_frame.png');
            system(sprintf('"%s" -y -v error -ss %.2f -i "%s" -frames:v 1 "%s"', ffmpeg, tTone, j4.outPath, png4));
            chk('T7d frame grabbed during a silent tone', isfile(png4), png4);
        end
        %
    end
end

% ------------------------------------------------------------------ T9
mark('T9');   % SV, November 21, 2026: I added (v1.7.4: a time line per group)
if o.ui
    fprintf('\n--- T9: live bar follows a session ---\n');
    f = uifigure('Position', [100 100 700 140]);
    ax = uiaxes(f, 'Position', [10 10 680 120]);
    lbar = FcxdLiveBar(ax);
    P = baseP(o.dir, 'T9');
    P.expdesign = [1 0 1 0 0; 1 0 0 0 0]'; P.cs_dur = 2; P.us_dur = 0.5; P.run_PG = 0;
    lbar.reset(10, {}, 2, 2, 1);
    seen = struct('tone', false, 'shock', false, 'pump', false, 'poke', false);
    errs = {};
    H = simH();
    ui9.status = @(S) liveCheck(S);
    R = fcxd_run_session(P, H, ui9);
    chk('T9 session ok with live bar', R.ok, R.errorMessage);
    chk('T9 live bar never errored', isempty(errs), strjoin(errs, ' | '));
    chk('T9 TONE pill lit during CS', seen.tone, '');
    chk('T9 SHOCK pill lit during shock', seen.shock, '');
    chk('T9 PUMP or POKE pill lit at least once', seen.pump || seen.poke, sprintf('pump %d poke %d', seen.pump, seen.poke));
    nVis = sum(arrayfun(@(r) strcmp(char(r.Visible), 'on'), lbar.ToneRects));
    chk('T9 tone windows drawn on the timeline', nVis == 2, sprintf('%d', nVis));
    nPlan = sum(arrayfun(@(r) strcmp(char(r.Visible), 'on'), lbar.PlanTone));
    chk('T9 planned tones pre-filled (dim)', nPlan == 2 && ~isempty(lbar.Plan), sprintf('%d', nPlan));
    % SV, November 12, 2026: I added  (v1.5.6: silent tones = "SILENT" outline pill, M2)
    try
        lb2 = FcxdLiveBar(ax); lb2.Silent = true; lb2.reset(10, {}, 2, 2, 1);
        S2 = lbar.LastS; S2.pins.D3 = 1;
        lb2.update(S2);
        chk('T9 silent tones: pill says SILENT in an outline', strcmp(lb2.Pill(1).txt.String, 'SILENT') && ...
            isequal(lb2.Pill(1).rect.FaceColor, lb2.C.panel) && isequal(lb2.Pill(1).rect.EdgeColor, lb2.C.tone), lb2.Pill(1).txt.String);
        chk('T9 silent tones: tone windows hollow', strcmp(char(lb2.ToneRects(1).FaceColor), 'none'), '');
        S2.pins.D3 = 0; lb2.update(S2);
        chk('T9 silent tones: pill back to TONE after the tone', strcmp(lb2.Pill(1).txt.String, 'TONE'), lb2.Pill(1).txt.String);
    catch e
        chk('T9 silent tones live bar', false, e.message);
    end
    %
    delete(f);
end

% ------------------------------------------------------------------ T8
mark('T8');   % SV, November 21, 2026: I added (v1.7.4: a time line per group)
if o.ui
    fprintf('\n--- T8: app window, simulation mode ---\n');
    app = FCXD_SVv1('simulate', 'quiet');
    app.setP('dataDir', fullfile(o.dir, 'ui'));
    if ~isfolder(app.P.dataDir), mkdir(app.P.dataDir); end
    app.U.dataDir.Value = app.P.dataDir;
    app.setP('exp_ID', 'UI_TEST_HabD1_SV_Nov10');
    app.setP('cs_dur', 1); app.setP('us_dur', 0.5); app.setP('t_baseline', 0.5);
    app.setP('min_trial_int', 1); app.setP('max_trial_int', 1); app.setP('postHoldTime', 0.5);
    app.setP('run_PG', 1); app.setP('doReward', 1);
    app.setP('boxDir', ''); app.setP('autoCopy', false);
    % SV, November 12, 2026: I added  (v1.5.5 Video jobs + Session panel controls)
    app.setP('compressNow', true);
    if isfile(fullfile(app.CtlDir, 'pause.flag')), delete(fullfile(app.CtlDir, 'pause.flag')); end
    chk('T8 tests use their own pause folder', ~strcmpi(app.CtlDir, fullfile(getenv('LOCALAPPDATA'), 'FCXD_SVv1')), app.CtlDir);
    % SV, November 13, 2026: I changed
    % app.togglePause();
    % chk('T8 Pause writes pause.flag, button says Resume', app.isPaused() && strcmp(app.U.pauseBtn.Text, 'Resume'), app.U.pauseBtn.Text);
    % app.togglePause();
    % chk('T8 Resume removes it, button says Pause', ~app.isPaused() && strcmp(app.U.pauseBtn.Text, 'Pause'), app.U.pauseBtn.Text);
    % to this:
    % (v1.6.4, Sam: "pause should say 'pause jobs'. and right next to it should be 'resume jobs'")
    app.setPause(true);
    chk('T8 Pause jobs writes pause.flag; Pause jobs greyed, Resume jobs active', app.isPaused() && ...
        strcmp(app.U.pauseBtn.Text, 'Pause jobs') && strcmp(app.U.pauseBtn.Enable, 'off') && strcmp(app.U.resumeBtn.Enable, 'on'), ...
        [app.U.pauseBtn.Enable ' / ' app.U.resumeBtn.Enable]);
    app.setPause(false);
    chk('T8 Resume jobs removes it; Pause jobs active again', ~app.isPaused() && strcmp(app.U.resumeBtn.Text, 'Resume jobs') && ...
        strcmp(app.U.pauseBtn.Enable, 'on'), app.U.pauseBtn.Enable);
    %
    app.setVideoLook('Camera only');
    chk('T8 Camera only -> no info bar', strcmp(app.P.infoBarStyle, 'none'), app.P.infoBarStyle);
    app.setVideoLook('Info bar on top');
    chk('T8 Info bar on top -> sleek bar', strcmp(app.P.infoBarStyle, 'sleek'), app.P.infoBarStyle);
    app.toggleVideoOpts();
    % SV, November 12, 2026: I changed
    % chk('T8 More video options folds out', strcmp(char(app.U.videoOpts.Visible), 'on') && app.U.jobGrid.RowHeight{6} > 0, '');
    % to this:
    % (v1.5.10: the fold-out row moved down 2, below the new upload rows)
    % SV, November 16, 2026: I changed
    % chk('T8 More video options folds out', strcmp(char(app.U.videoOpts.Visible), 'on') && app.U.jobGrid.RowHeight{app.U.optsRow} > 0, '');
    % to this:  (v1.6.6: the video options fold out under Video in the Session panel)
    % SV, November 17, 2026: I changed
    % chk('T8 More video options folds out', strcmp(char(app.U.videoOpts.Visible), 'on') && app.U.videoGrid.RowHeight{6} > 0, '');
    % to this:  (v1.6.7, pick V1: "Size, quality, speed..." folds them out in Video jobs, under CPU)
    chk('T8 More video options folds out', strcmp(char(app.U.videoOpts.Visible), 'on') && app.videoOptsOpen(), '');
    %
    %
    %
    % SV, November 12, 2026: I added  (v1.5.9, Sam: CRF and read limit as dropdowns you can type in)
    c0 = app.P.crf; r0 = app.P.readRate;
    okDd = strcmp(app.U.optCrf.Editable, 'on') && strcmp(app.U.optRead.Editable, 'on') && ...
        strcmp(app.U.optCrf.Value, FCXD_SVv1.videoNumText('crf', c0)) && ...
        strcmp(FCXD_SVv1.videoNumText('crf', 24), '24 (default)') && ...
        strcmp(FCXD_SVv1.videoNumText('readRate', 1.5), '1.5x (default)');
    app.U.optCrf.Value = '20'; app.setVideoNum('crf', app.U.optCrf); a1 = app.P.crf;
    app.U.optCrf.Value = '28 (smaller file)'; app.setVideoNum('crf', app.U.optCrf); a2 = app.P.crf;
    app.U.optCrf.Value = '60'; app.setVideoNum('crf', app.U.optCrf); a3 = app.P.crf; v3 = app.U.optCrf.Value;
    app.U.optRead.Value = '2x'; app.setVideoNum('readRate', app.U.optRead); b1 = app.P.readRate;
    app.U.optRead.Value = 'fast'; app.setVideoNum('readRate', app.U.optRead); b2 = app.P.readRate; w2 = app.U.optRead.Value;
    chk('T8 Quality (CRF) / Read limit: editable dropdowns, defaults marked, typed values checked', ...
        okDd && a1 == 20 && a2 == 28 && a3 == 28 && strcmp(v3, '28 (smaller file)') && b1 == 2 && b2 == 2 && strcmp(w2, '2x'), ...
        sprintf('crf %g %g %g (%s), read %g %g (%s)', a1, a2, a3, v3, b1, b2, w2));
    app.setP('crf', c0); app.setP('readRate', r0); app.syncVideoOpts();
    %
    app.U.boxDir.Value = fullfile(o.dir, 'box_ui'); app.setP('boxDir', app.U.boxDir.Value);
    app.U.copyRaw.Value = true; app.setP('copyRaw', true);
    % SV, November 17, 2026: I changed
    % chk('T8 raw warning shows when raw is ticked', strcmp(char(app.U.rawWarn.Visible), 'on'), '');
    % to this:  (v1.6.7, pick V1: the Upload line says it, amber, with the warning as its tooltip)
    chk('T8 raw warning shows when raw is ticked', contains(app.U.uploadSum.Text, 'raw .avi (~50 GB)') && ...
        strcmp(app.U.uploadSum.Tooltip, strtrim(app.U.rawWarn.Text)), app.U.uploadSum.Text);
    %
    app.updateCpu(); pause(1); app.updateCpu(); drawnow;
    shot2 = fullfile(o.dir, 'app_v155_panels.png');
    try exportapp(app.Fig, shot2); catch, end
    chk('T8 screenshot of the new Session / Video jobs rows', isfile(shot2), shot2);
    app.toggleVideoOpts();
    app.U.copyRaw.Value = false; app.setP('copyRaw', false);
    app.U.boxDir.Value = ''; app.setP('boxDir', '');
    % SV, November 17, 2026: I changed
    % chk('T8 raw warning hidden again; raw box greyed with no Box folder', strcmp(char(app.U.rawWarn.Visible), 'off') && strcmp(char(app.U.copyRaw.Enable), 'off'), '');
    % to this:  (v1.6.7, pick V1)
    chk('T8 raw warning hidden again; raw item greyed with no Box folder', ~contains(app.U.uploadSum.Text, 'raw .avi (~50') && ...
        strcmp(char(app.U.rawItem.Enable), 'off') && strcmp(char(app.U.copyRaw.Enable), 'off'), app.U.uploadSum.Text);
    %
    %
    app.clearEvents();
    app.U.evCS.Value = 'CS+'; app.U.evShock.Value = 'Yes'; app.U.evRepeat.Value = 2;
    app.addEvent();
    chk('T8 Add event x2 -> 2 events', size(app.P.expdesign, 2) == 2, '');
    app.checkDisk(true);
    app.setP('cs_dur', 3); app.setP('us_dur', 1);
    shot = fullfile(o.dir, 'app_live_tab.png');
    tm = timer('StartDelay', 3.2, 'TimerFcn', @(~, ~) exportapp(app.Fig, shot));
    start(tm);
    app.launch();
    try delete(tm); catch, end
    chk('T8 launched and finished from the app', ~isempty(app.LastResult) && app.LastResult.ok, '');
    chk('T8 saved in <root>\HabD1\<session>\', endsWith(fileparts(app.LastResult.matPath), fullfile('ui', 'HabD1', 'UI_TEST_HabD1_SV_Nov10')), fileparts(app.LastResult.matPath));
    chk('T8 cue frames csv in the session folder', isfile(fullfile(fileparts(app.LastResult.matPath), 'UI_TEST_HabD1_SV_Nov10_csp_cue_frames.csv')), '');
    chk('T8 live bar ran without errors', ~app.LiveBarErr, '');
    % SV, November 11, 2026: I changed
    % chk('T8 screenshot of the Live tab saved', isfile(shot), shot);
    % to this:
    chk('T8 screenshot of the Run tab saved', isfile(shot), shot);    % tab renamed from "Live" in v1.4
    %
    chk('T8 controls re-enabled after the run', strcmp(char(app.U.launch.Enable), 'on'), '');
    % SV, November 12, 2026: I added
    % (v1.5.9, Sam's picks: start box A, Session finished box the same, Add ROI menu A)
    L = strsplit(app.LastStartMsg, newline, 'CollapseDelimiters', false);   % keep the blank lines
    at = @(key) find(startsWith(L, key), 1);
    keys = {'Experiment ID:', 'Folder:', 'Events:', 'Camera:', 'Reward Arduino:', 'Miniscope:', 'Sound:', 'Disk:'};
    pos = cellfun(@(k) at(k), keys, 'UniformOutput', false);
    gapAfter = @(i) i < numel(L) && isempty(L{i + 1});
    % SV, November 12, 2026: I changed
    % okStart = all(~cellfun(@isempty, pos(1:6))) && issorted([pos{:}]) && ...
    %     gapAfter(pos{2}) && gapAfter(pos{4} - 2) && (pos{6} == numel(L) || gapAfter(pos{6})) && ...
    %     pos{5} == pos{4} + 1 && pos{6} == pos{4} + 2 && ...
    %     (isempty(at('Reward schedule:')) || at('Reward schedule:') == pos{3} + 1);
    % to this:
    % (v1.5.11: the camera group ends with "Empty box photo: yes/no" when the camera is on)
    g3end = pos{6}; ebl = at('Empty box photo:');
    if ~isempty(ebl), g3end = ebl; end
    % SV, November 13, 2026: I added  (v1.6.0: then "Live tracking: on/off" ends the camera group)
    ltl = at('Live tracking:');
    if ~isempty(ltl), g3end = ltl; end
    %
    okStart = all(~cellfun(@isempty, pos(1:6))) && issorted([pos{:}]) && ...
        gapAfter(pos{2}) && gapAfter(pos{4} - 2) && (g3end == numel(L) || gapAfter(g3end)) && ...
        pos{5} == pos{4} + 1 && pos{6} == pos{4} + 2 && (isempty(ebl) || ebl == pos{6} + 1) && ...
        (isempty(ltl) || isempty(ebl) || ltl == ebl + 1) && ...
        (isempty(at('Reward schedule:')) || at('Reward schedule:') == pos{3} + 1);
    %
    chk('T8 start box: one setting per line, blank line between ID / events / camera / sound+disk (pick A)', ...
        okStart, strjoin(L, ' | '));
    F = strsplit(app.LastFinishMsg, newline, 'CollapseDelimiters', false);
    fr = find(startsWith(F, 'Frames: '), 1);
    chk('T8 Session finished box: status / files / Frames+Disk groups, frame count on its own line', ...
        strcmp(F{1}, 'Experiment complete.') && isempty(F{2}) && startsWith(F{3}, 'Saved: ') && ...
        ~isempty(fr) && isempty(F{fr - 1}) && startsWith(F{fr - 2}, 'Video: ') && ~contains(F{fr - 2}, 'frames') && ...
        ~isempty(regexp(F{fr}, '^Frames: \d+ recorded, \d+ written$', 'once')), strjoin(F, ' | '));
    % SV, November 16, 2026: I changed
    % cm = app.U.roiMenu; top = flip(cm.Children);
    % sub = arrayfun(@(m) strjoin(flip({m.Children.Text}), '/'), top(1:3), 'UniformOutput', false);
    % w = functions(top(2).Children(end - 1).MenuSelectedFcn).workspace{1};    % Reward > Oval
    % chk('T8 Add ROI menu: Platform / Reward / Port (each Rectangle / Oval / Point by point), divider, Other', ...
    %     isequal({top.Text}, {'Platform', 'Reward', 'Port', 'Other (type a name)...'}) && ...
    %     all(strcmp(sub, 'Rectangle/Oval/Point by point')) && strcmp(top(4).Separator, 'on') && ...
    %     strcmp(w.nm{1}, 'reward') && strcmp(w.shapes{w.q, 2}, 'ellipse'), strjoin(sub, ' ; '));
    % to this:  (v1.6.6, Sam's pick A: Add ROI folded into the Edit ROIs menu)
    cm = app.U.roiMenu; top = flip(cm.Children);
    sub = arrayfun(@(m) strjoin(flip({m.Children.Text}), '/'), top(2:4), 'UniformOutput', false);
    w = functions(top(3).Children(end - 1).MenuSelectedFcn).workspace{1};    % Add Reward > Oval
    chk('T8 Edit ROIs menu: Move / resize, Add Platform / Reward / Port (each Rectangle / Oval / Point by point), Add other, Delete', ...
        isequal({top.Text}, {'Move / resize shapes', 'Add Platform', 'Add Reward', 'Add Port', 'Add other (type a name)...', ...
        'Delete an ROI'}) && all(strcmp(sub, 'Rectangle/Oval/Point by point')) && strcmp(top(2).Separator, 'on') && ...
        strcmp(top(6).Separator, 'on') && strcmp(app.U.roiAdd.Visible, 'off') && ...
        strcmp(w.nm{1}, 'reward') && strcmp(w.shapes{w.q, 2}, 'ellipse'), strjoin(sub, ' ; '));
    %
    % SV, November 12, 2026: I changed
    % chk('T8 Run panel keeps the final frame count (not "Video: 0 frames")', ...
    %     strcmp(app.U.stVideo.Text, sprintf('Video: %d frames, all written', app.LastResult.framesAcquired)) && ...
    %     app.LastResult.framesAcquired > 0 && app.LastResult.framesLogged == app.LastResult.framesAcquired, app.U.stVideo.Text);
    % to this:
    % (v1.5.10, pick C: one status line "Complete  0:08 . 537 frames <check> . 3 rewards")
    chk('T8 Run panel status line: Complete + the final frame count with a check mark (never 0 frames)', ...
        strcmp(strtrim(app.U.stTag.Text), 'Complete') && ...
        contains(app.U.stSummary.Text, sprintf('%d frames %s', app.LastResult.framesAcquired, char(10003))) && ...
        app.LastResult.framesAcquired > 0 && app.LastResult.framesLogged == app.LastResult.framesAcquired, ...
        [strtrim(app.U.stTag.Text) ' | ' strrep(app.U.stSummary.Text, char(10003), 'v')]);
    %
    chk('T8 after the session the Run tab shows the camera again (live view, not the last still)', ...
        strcmp(app.U.camLive.Visible, 'on') && ~app.H.cam.FastHold, app.U.camLive.Visible);
    p = getpixelposition(app.U.roiEdit, true);   % SV, November 16, 2026: I changed app.U.roiAdd to this (v1.6.6)
    try
        open(cm, p(1), p(2) + p(4)); drawnow; okOpen = true; em = '';
    catch e
        okOpen = false; em = e.message;
    end
    chk('T8 ... opens from code at the Edit ROIs button (R2020b open(menu, x, y))', okOpen && all(p(3:4) > 0), ...
        sprintf('%s button at %s', em, mat2str(round(p))));
    %
    pause(1);
    app.onClose();
    chk('T8 app closed cleanly', ~isvalid(app.Fig), '');
end

% ------------------------------------------------------------------ T10
mark('T10');   % SV, November 21, 2026: I added (v1.7.4: a time line per group)
if o.ui
    fprintf('\n--- T10: ROIs (rectangle, oval, point-by-point) -> rig .mat ---\n');
    app = FCXD_SVv1('simulate', 'quiet');
    app.setP('dataDir', fullfile(o.dir, 'roi'));
    if ~isfolder(app.P.dataDir), mkdir(app.P.dataDir); end
    app.setP('exp_ID', 'ROI_TEST_tms_TrainD1_SV_Nov10'); app.setP('boxDir', ''); app.setP('autoCopy', false);
    app.setP('cs_dur', 1); app.setP('us_dur', 0.5); app.setP('t_baseline', 0.5);
    app.setP('min_trial_int', 1); app.setP('max_trial_int', 1); app.setP('postHoldTime', 0.5);
    app.setP('run_PG', 1); app.setP('doReward', 1);
    app.P.expdesign = [1; 0; 0; 0; 0];
    try
        app.roiMake('platform', 'rectangle', [100 100 300 200], false);
        app.roiMake('reward', 'ellipse', [800 600 60 40 30], false);
        app.roiMake('port', 'polygon', [900 100; 980 120; 960 200; 890 180], false);
        app.roiConfirm();
        R = app.roiSessionStruct();
        chk('T10 three ROIs confirmed', app.RoiConfirmed && numel(R.names) == 3, strjoin(R.names, ','));
        chk('T10 rectangle outline has 4 corners', isequal(size(R.camera{1}), [4 2]), mat2str(R.camera{1}));
        chk('T10 oval outline has 72 points', size(R.camera{2}, 1) == 72, sprintf('%d', size(R.camera{2}, 1)));
        e = R.camera{2};
        chk('T10 oval outline is around its centre', all(abs(mean(e) - [800 600]) < 1), mat2str(mean(e), 4));
        h = app.Rois(2).h; vtx = [];
        try vtx = h.Vertices; catch, end
        if ~isempty(vtx)
            own = FCXD_SVv1.ellipseVerts([h.Center h.SemiAxes h.RotationAngle]);
            % same rotation direction as the toolbox: each of our points lies on its outline
            % SV, November 13, 2026: I changed
            % d = min(pdist2local(own, vtx), [], 2);
            % chk('T10 oval rotation matches the toolbox', max(d) < 2, sprintf('max %.2f px', max(d)));
            % to this:
            % (v1.6.1: distance to the toolbox's outline (its segments), not to its corner points: once the
            % ROI's look is changed (no fill under the sharp view) the toolbox redraws the oval with fewer
            % points, 3.26 px apart from ours at a corner but on the same outline)
            d = segDist(own, vtx);
            chk('T10 oval rotation matches the toolbox', max(d) < 2, sprintf('max %.2f px (%d toolbox points)', max(d), size(vtx, 1)));
            %
        end
        % SV, November 20, 2026: I changed
        % want = [(100 - 0.5) * 640 / 1024 + 0.5, (100 - 0.5) * 480 / 768 + 0.5 + 76];
        % chk('T10 camera -> .mp4 pixels (scale + 76 px bar)', all(abs(R.mp4{1}(1, :) - want) < 1e-9), mat2str(R.mp4{1}(1, :), 6));
        % to this:  (v1.6.9: the video's top bar is 88 px, fcxd_bar_layout().videoTopH)
        want = [(100 - 0.5) * 640 / 1024 + 0.5, (100 - 0.5) * 480 / 768 + 0.5 + fcxd_bar_layout().videoTopH];
        chk('T10 camera -> .mp4 pixels (scale + 88 px bar)', all(abs(R.mp4{1}(1, :) - want) < 1e-9), mat2str(R.mp4{1}(1, :), 6));
        %
        app.launch();
        chk('T10 session ok', app.LastResult.ok, app.LastResult.errorMessage);
        M = load(app.LastResult.matPath);
        chk('T10 rig .mat has variable "rois"', isfield(M, 'rois') && isequal(M.rois.names, {'platform', 'reward', 'port'}), '');
        sd = fileparts(app.LastResult.matPath);
        chk('T10 saved in <root>\tms_TrainD1\<session>\', endsWith(sd, fullfile('tms_TrainD1', 'ROI_TEST_tms_TrainD1_SV_Nov10')), sd);
        chk('T10 only one .mat in the session folder', numel(dir(fullfile(sd, '*.mat'))) == 1, '');
        % SV, November 16, 2026: I changed
        % chk('T10 ROIs need confirming again for the next session', ~app.RoiConfirmed, '');
        % to this:  (v1.6.5, Sam: "when i confirm it the first time, thats enough")
        chk('T10 ROIs stay confirmed for the next session (confirmed once is enough, Sam)', app.RoiConfirmed && ...
            app.P.roisConfirmed, '');
        %
        app.roiDrawSaved();
        chk('T10 last ROIs pre-drawn again', numel(app.roiNames()) == 3, strjoin(app.roiNames(), ','));
    catch e
        chk('T10 ROI test ran', false, e.message);
    end
    app.onClose();
end

% ------------------------------------------------------------------ T11
mark('T11');   % SV, November 21, 2026: I added (v1.7.4: a time line per group)
fprintf('\n--- T11: experiment ID -> folder, cue frames ---\n');
I = fcxd_parse_id('PVFP_01_tms_TrainD1_SV_Nov10');
chk('T11 PVFP_01_tms_TrainD1_SV_Nov10', I.ok && strcmp(I.subject, 'PVFP_01') && strcmp(I.group, 'tms') && strcmp(I.day, 'TrainD1') && strcmp(I.condition, 'tms_TrainD1') && strcmp(I.sessionName, 'PVFP_01_tms_TrainD1_SV_Nov10'), I.sessionName);
I = fcxd_parse_id('Fib.PMA_1_HabD1_SV_Nov9');
chk('T11 Fib.PMA_1_HabD1_SV_Nov9 (no group)', I.ok && strcmp(I.subject, 'Fib.PMA_1') && isempty(I.group) && strcmp(I.condition, 'HabD1'), I.message);
I = fcxd_parse_id('DCSP_11_Sham_TrainD2s1_SV_Feb3');
chk('T11 group is lower-cased, split day kept', I.ok && strcmp(I.condition, 'sham_TrainD2s1') && strcmp(I.sessionName, 'DCSP_11_sham_TrainD2s1_SV_Feb3'), I.sessionName);
I = fcxd_parse_id('Fib.PMA_1_SV_Nov9');
chk('T11 missing day is refused', ~I.ok, I.message);
I = fcxd_parse_id('bad name_HabD1');
chk('T11 spaces refused', ~I.ok, I.message);
% SV, November 12, 2026: I added
I = fcxd_parse_id('test1');
chk('T11 test1 = test run -> test_runs\test1, no group warning', I.ok && I.isTest && ...
    strcmp(I.condition, 'test_runs') && strcmp(I.sessionName, 'test1') && ...
    isempty(FCXD_SVv1.groupWarning(I)), I.message);
I = fcxd_parse_id('Test12');
chk('T11 Test12 (any case) = test run; testA and normal IDs are not', I.ok && I.isTest && ~fcxd_parse_id('testA').ok && ...
    ~fcxd_parse_id('Fib.PMA_1_HabD1_SV_Nov9').isTest, I.sessionName);
%
M0 = load(T1.matPath, 'ts', 'session_info');
S0 = load(T1.matPath);   % untouched copy for the older-.mat test below
cf = fcxd_cue_frames(T1.matPath, T1.framesLogged, 50, 'SELFTEST_T1');
csv = readmatrix(fullfile(o.dir, 'SELFTEST_T1_csp_cue_frames.csv'));
tOn = (datenum(M0.ts.csp_on) - datenum(M0.ts.camera_on)) * 86400;
ftT = M0.session_info.frame_times;
on = round(interp1(ftT, (0:numel(ftT) - 1)', tOn, 'linear', 'extrap'));
chk('T11 CS+ cue onsets from the real frame times', isequal(csv(:, 1), on), mat2str([csv(:, 1) on]));
M2 = load(T1.matPath, 'session_info');
chk('T11 cue-frame rule saved in session_info', isfield(M2.session_info, 'cueframes_method') && contains(M2.session_info.cueframes_method, 'frame_times'), '');
S0.session_info = rmfield(S0.session_info, {'frame_times', 'frame_times_complete'});
oldMat = fullfile(o.dir, 'SELFTEST_OLDSTYLE.mat');
save(oldMat, '-struct', 'S0');
fcxd_cue_frames(oldMat, T1.framesLogged, 50, 'SELFTEST_OLD');
csvOld = readmatrix(fullfile(o.dir, 'SELFTEST_OLD_csp_cue_frames.csv'));
chk('T11 older .mat (no frame times): calcCueFrames rule round((t - camera_on) * 50)', isequal(csvOld(:, 1), round(tOn * 50)), mat2str([csvOld(:, 1) round(tOn * 50)]));
chk('T11 cue offsets = onset + mean CS length', all(csv(:, 2) - csv(:, 1) == csv(1, 2) - csv(1, 1)) && abs((csv(1, 2) - csv(1, 1)) - 2 * 50) <= 2, mat2str(csv));
M1 = load(T1.matPath, 'cueframes', 'NumFrames');
chk('T11 cueframes + NumFrames appended to the .mat', isfield(M1, 'cueframes') && M1.NumFrames == T1.framesLogged && isfield(cf, 'US'), '');

% SV, November 20, 2026: I removed T12 (the Analyze tab pipeline: anFindSessions, anSessionStatus, fcxd_analyze_session,
% pma_analyze, fcxd_protected_reason), because v1.7.0 removes the Analyze tab and PMA_Analysis. Unchanged copy: lines
% 787-835 of Materials & Methods\PMA Software\FCXD Pipeline\FCXD_Plot_SVv1\dev\v170\removed_from_v1.6.9\fcxd_selftest.m
% Kept from T12: its first line, which puts QuickTrack on the path for the tests below that call it directly.
fcxd_add_analysis_paths();
%

% ------------------------------------------------------------------ T13
mark('T13');   % SV, November 21, 2026: I added (v1.7.4: a time line per group)
fprintf('\n--- T13: presets, silent tones, everything shipped in the app folder ---\n');
B = FCXD_SVv1.builtinPresets();
chk('T13 presets are Test run, Habituation, Training, Retrieval', isequal({B.name}, {'Test run', 'Habituation', 'Training', 'Retrieval'}), strjoin({B.name}, ', '));
pb = containers.Map({B.name}, {B.protocol});
hab = pb('Habituation'); trn = pb('Training'); ret = pb('Retrieval');
chk('T13 Habituation: 9 tones, no shock, sound off', size(hab.expdesign, 2) == 9 && ~any(hab.expdesign(3, :)) && ~hab.soundOn, '');
chk('T13 Training: 9 tones, each with a 2 s shock, sound on', size(trn.expdesign, 2) == 9 && all(trn.expdesign(3, :) == 1) && trn.us_dur == 2 && trn.cs_dur == 30 && trn.soundOn, '');
chk('T13 Retrieval: 9 tones, no shock, sound on', size(ret.expdesign, 2) == 9 && ~any(ret.expdesign(3, :)) && ret.soundOn, '');
% SV, November 11, 2026: I added
tst = pb('Test run');
chk('T13 reward schedule: Habituation every poke, Training + Retrieval variable interval, Test run every poke', ...
    strcmp(hab.rewardSchedule, 'every_poke') && strcmp(trn.rewardSchedule, 'vi') && ...
    strcmp(ret.rewardSchedule, 'vi') && strcmp(tst.rewardSchedule, 'every_poke'), '');
%
% SV, November 12, 2026: I added
chk('T13 Test run: BL 10 s, 2 x 10-s tones each with a 2-s shock, 1 s apart, post 5 s, sound on', ...
    tst.t_baseline == 10 && tst.cs_dur == 10 && tst.us_dur == 2 && tst.postHoldTime == 5 && ...
    tst.min_trial_int == 1 && tst.max_trial_int == 1 && tst.soundOn && ...
    isequal(tst.expdesign, repmat([1; 0; 1; 0; 0], 1, 2)), '');
%
P = baseP(o.dir, 'T13');
P.run_PG = 0; P.doReward = 0; P.doMiniscope = 0;
P.expdesign = repmat([1; 0; 0; 0; 0], 1, 2);
P.soundOn = false; P.volume = 80;
H = simH();
R = fcxd_run_session(P, H);
M = load(R.matPath);
L = M.session_info.pin_log;
chk('T13 silent tones: session ok, speaker at 0', R.ok && H.audio.Volume == 0, sprintf('volume %.2f', H.audio.Volume));
chk('T13 silent tones still play, log and send the tone TTL', numel(H.audio.Plays) == 2 && ...
    size(M.ts.csp_on, 1) == 2 && sum(strcmp({L.pin}, 'D3') & [L.value] == 1) == 2, '');
chk('T13 sound setting saved in session_info.sound', isfield(M.session_info, 'sound') && ~M.session_info.sound.on && ...
    M.session_info.sound.gain == 0 && M.session_info.sound.volume_pct == 80, '');
P.soundOn = true; P.volume = 80; P.exp_ID = 'SELFTEST_T13b';
H = simH();
R = fcxd_run_session(P, H);
chk('T13 sound on: speaker at the volume slider (80%)', R.ok && abs(H.audio.Volume - 0.8) < 1e-9, sprintf('volume %.2f', H.audio.Volume));
Rq = fcxd_requirements();
% SV, November 11, 2026: I changed
% need = {'matlab', 'imaq', 'pointgrey', 'arduino', 'signal', 'images', 'stats', 'parallel', 'psychtoolbox', 'ffmpeg', 'tdt'};
% to this:
need = {'matlab', 'imaq', 'pointgrey', 'arduino', 'arduinoide', 'signal', 'images', 'stats', 'parallel', 'psychtoolbox', 'ffmpeg', 'tdt'};
%
chk('T13 setup check lists every requirement', isempty(setdiff(need, {Rq.id})), strjoin({Rq.id}, ','));
inc = Rq([Rq.included]);
chk('T13 shipped parts (Psychtoolbox sound, ffmpeg, TDT SDK) are found', all([inc.ok]), ...
    strjoin(cellfun(@(n, d) [n ': ' d], {inc.name}, {inc.detail}, 'UniformOutput', false), ' | '));
here = fileparts(mfilename('fullpath'));
chk('T13 TDTbin2mat available (shipped copy or your own)', exist('TDTbin2mat', 'file') == 2, which('TDTbin2mat'));
chk('T13 shipped ffmpeg is used first', strcmp(fcxd_find_tools(), fullfile(here, 'third_party', 'ffmpeg', 'bin', 'ffmpeg.exe')), fcxd_find_tools());
% SV, November 11, 2026: I added
% Arduino IDE zip (v1.4.1): in the app folder; the installed copy has no ArduinoIDE folder
ideDir = fullfile(here, 'third_party', 'ArduinoIDE');
ideZip = dir(fullfile(ideDir, 'Arduino IDE*.zip'));
ideRow = Rq(strcmp({Rq.id}, 'arduinoide'));
chk('T13 Arduino IDE zip is in third_party\ArduinoIDE and the setup check shows it', ~isfolder(ideDir) || ...
    (numel(ideZip) == 1 && ideZip.bytes > 100e6 && ~isempty(ideRow) && ideRow.included && ideRow.ok), ...
    sprintf('%d zip(s) in %s', numel(ideZip), ideDir));
%
% SV, November 11, 2026: I added
% no bundled file may have the name of a MATLAB function: the installed app adds the whole
% folder (genpath) ahead of MATLAB's toolboxes (the TDT SDK's rms.m hid MATLAB's rms up to v1.5)
tpm = dir(fullfile(here, 'third_party', '**', '*.m'));
clash = {};
for k = 1:numel(tpm)
    [~, nm] = fileparts(tpm(k).name);
    if strcmpi(nm, 'Contents'), continue; end              % help files, not functions
    if any(contains(which(nm, '-all'), matlabroot)), clash{end+1} = nm; end %#ok<AGROW>
end
chk('T13 no file in third_party has the name of a MATLAB function', isempty(clash), strjoin(clash, ', '));
%

% SV, November 11, 2026: I added
% ------------------------------------------------------------------ T14
mark('T14');   % SV, November 21, 2026: I added (v1.7.4: a time line per group)
fprintf('\n--- T14: reward schedule (reward_fcxd.ino, v1.4) ---\n');
for sch = {'every_poke', 'vi'}
    P = baseP(o.dir, ['T14_' sch{1}]);
    P.run_PG = 0; P.doMiniscope = 0; P.doReward = 1;
    P.expdesign = [1; 0; 0; 0; 0];
    P.rewardSchedule = sch{1};
    H = simH();
    R = fcxd_run_session(P, H);
    chk(['T14 ' sch{1} ': session ok'], R.ok, R.errorMessage);
    if ~R.ok, continue; end
    lines14 = strsplit(strtrim(fileread(R.txtPath)), sprintf('\r\n'));
    r1 = jsondecode(lines14{1});
    r2 = struct('pin_name', '');
    if numel(lines14) >= 2, r2 = jsondecode(lines14{2}); end
    chk(['T14 ' sch{1} ': .txt line 1 start_ttl, line 2 schedule_' sch{1}], ...
        strcmp(r1.pin_name, 'start_ttl') && strcmp(r2.pin_name, ['schedule_' sch{1}]), strjoin(lines14(1:min(2, end)), ' | '));
    [okLog, why] = checkRewardLog(R.txtPath);
    chk(['T14 ' sch{1} ': reward log format unchanged'], okLog, why);
    M = load(R.matPath);
    rs = M.session_info.reward_schedule;
    chk(['T14 ' sch{1} ': session_info.reward_schedule requested = confirmed'], ...
        strcmp(rs.requested, sch{1}) && strcmp(rs.confirmed, sch{1}) && ...
        strcmp(rs.label, FcxdRewardLogger.scheduleLabel(sch{1})) && ~isempty(rs.description), ...
        sprintf('%s / %s / %s', rs.requested, rs.confirmed, rs.label));
end
P = baseP(o.dir, 'T14bad'); P.rewardSchedule = 'fixed_ratio'; P.expdesign = [1; 0; 0; 0; 0];
H = simH(); nw = H.ard.Writes;
threw = false;
try fcxd_run_session(P, H); catch e, threw = contains(e.message, 'Unknown reward schedule'); end
chk('T14 unknown schedule refused before anything starts', threw && H.ard.Writes == nw, '');
L14 = FcxdRewardLogger(true);
L14.open('SIM');
chk('T14 open(port) without a schedule still works (old sketches): nothing asked', ...
    isempty(L14.Schedule) && isempty(L14.SketchReady), '');
L14.close(); delete(L14);
% SV, November 12, 2026: I added
% real board: ~7 junk bytes at reset, on the same line as the ready line (Sam's first hardware run)
junk = [char([0 255 254 13 0 128 63]) '{"pin_name": "reward_fcxd_ready", "pin": 0, "state": 1, "time": 0}' newline];
chk('T14 junk bytes before the ready line are skipped', ...
    startsWith(FcxdRewardLogger.cleanLine(junk), '{"pin_name": "reward_fcxd_ready"') && ...
    strcmp(FcxdRewardLogger.cleanLine('{"pin_name": "schedule_vi", "pin": 0}'), '{"pin_name": "schedule_vi", "pin": 0}') && ...
    strcmp(FcxdRewardLogger.cleanLine('  no json here '), 'no json here'), '');
%
f = fullfile(o.dir, 'schedule_line_reward_data.txt');
fid = fopen(f, 'w');
fprintf(fid, '{"pin_name": "start_ttl", "pin": 10, "state": 1, "time": 5000}\r\n');
fprintf(fid, '{"pin_name": "schedule_vi", "pin": 0, "state": 1, "time": 5000}\r\n');
fprintf(fid, '{"pin_name": "IR_beam_check", "pin": 3, "state": 0, "time": 6990}\r\n');
fprintf(fid, '{"pin_name": "reward_delivery", "pin": 4, "state": 0, "time": 7000}\r\n');
fprintf(fid, '{"pin_name": "reward_delivery", "pin": 4, "state": 1, "time": 7600}\r\n');
fprintf(fid, '{"pin_name": "interval_check", "pin": 7, "state": 0, "time": 7600}\r\n');
fprintf(fid, '{"pin_name": "IR_beam_check", "pin": 3, "state": 1, "time": 8000}\r\n\r\n');
fclose(fid);
lg = fcxd_build_encode_job('__loadRewardLog__', struct('txt', f, 'offset', 1.5));
chk('T14 info-bar parser: schedule line ignored, start_ttl still time zero', ...
    abs(lg.rewardDeliveries - 3.5) < 1e-9 && abs(lg.beamBreaks - 4.5) < 1e-9, mat2str(lg.rewardDeliveries));
if o.ui
    app = FCXD_SVv1('simulate', 'quiet');
    tabs14 = {app.U.midTabs.Children.Title};
    % SV, November 20, 2026: I changed
    % chk('T14 tabs: Design, Run, Analyze (no "Live")', all(ismember({'Design', 'Run', 'Analyze'}, tabs14)) && ...
    %     ~any(strcmp(tabs14, 'Live')) && strcmp(app.U.liveTab.Title, 'Run'), strjoin(tabs14, ', '));
    % to this:
    % (v1.7.0: no Analyze tab; Plot only when the add-on is found, which T31 tests)
    chk('T14 tabs: Design, Run (no "Live", no "Analyze"); Plot only with the add-on', ...
        all(ismember({'Design', 'Run'}, tabs14)) && ~any(ismember({'Live', 'Analyze'}, tabs14)) && ...
        strcmp(app.U.liveTab.Title, 'Run') && any(strcmp(tabs14, 'Plot')) == app.PlotAddon.found, strjoin(tabs14, ', '));
    %
    app.applyPreset('Habituation');
    v1 = app.U.rewSched.Value;
    app.applyPreset('Training');
    v2 = app.U.rewSched.Value;
    chk('T14 presets set the Reward schedule picker (Habituation every poke, Training variable interval)', ...
        strcmp(v1, 'every_poke') && strcmp(v2, 'vi') && strcmp(app.P.rewardSchedule, 'vi'), [v1 ' / ' v2]);
    app.setP('doReward', 0);
    off = strcmp(char(app.U.rewSched.Enable), 'off');
    app.setP('doReward', 1);
    chk('T14 picker greyed out while the reward Arduino is off', off && strcmp(char(app.U.rewSched.Enable), 'on'), '');
    app.onClose();
end
%

% SV, November 11, 2026: I added
% ------------------------------------------------------------------ T15
mark('T15');   % SV, November 21, 2026: I added (v1.7.4: a time line per group)
fprintf('\n--- T15: disk space check (v1.4.2) ---\n');
B = FCXD_SVv1.builtinPresets();
trn = B(strcmp({B.name}, 'Training')).protocol;
maxMin = (trn.t_baseline + trn.postHoldTime + 8 * trn.max_trial_int + 9 * trn.cs_dur) / 60;
chk('T15 a Training session can need ~68 GB (every ITI at its maximum)', ...
    abs(FCXD_SVv1.videoNeedGB(maxMin) - 67.7) < 0.5, sprintf('%.1f GB', FCXD_SVv1.videoNeedGB(maxMin)));
if o.ui
    app = FCXD_SVv1('simulate', 'quiet');
    root15 = fullfile(o.dir, 'disk');
    if ~isfolder(root15), mkdir(root15); end
    app.setP('dataDir', root15); app.U.dataDir.Value = root15;
    app.setP('exp_ID', 'DISK_TEST_HabD1_SV_Nov11'); app.setP('boxDir', ''); app.setP('autoCopy', false);
    app.setP('run_PG', 1); app.setP('doReward', 0);
    app.setP('t_baseline', 0.5); app.setP('postHoldTime', 0.5);
    app.setP('min_trial_int', 1); app.setP('max_trial_int', 1);
    app.P.expdesign = [1; 0; 0; 0; 0];
    free15 = java.io.File(root15).getUsableSpace() / 2^30;
    % 1) a session longer than the drive can hold is refused, even with an old, too-high number
    app.setP('cs_dur', 2 * ceil(free15 * 2^30 / (1024 * 768 * 50)));   % about twice what fits
    app.Disk.freeGB = 1e6;                       % stale, like after a day of sessions
    app.LastResult = [];
    stopper = timer('StartDelay', 20, 'TimerFcn', @(~, ~) abortApp(app));   % safety net if it wrongly starts
    start(stopper);
    out15 = evalc('app.launch();');
    fcxd_selftest_expected_refusal();   % SV, November 21, 2026: I added (v1.7.4: this refusal is the test, never a reason to stop)
    stop(stopper); delete(stopper);
    chk('T15 Launch refused when the session would not fit (old free-space number re-read)', ...
        isempty(app.LastResult) && contains(out15, 'Not enough space') && abs(app.Disk.freeGB - free15) < 2, ...
        sprintf('free %.0f GB, Disk.freeGB %.0f', free15, app.Disk.freeGB));
    % 2) after a normal session the free space is read again and logged
    app.setP('cs_dur', 1);
    app.launch();
    logTxt = strjoin(app.U.log.Value, newline);
    chk('T15 after a session: free space re-read and logged with "more sessions"', ...
        ~isempty(app.LastResult) && app.LastResult.ok && contains(logTxt, 'GB free') && ...
        (contains(logTxt, 'more session') || contains(logTxt, 'not enough for another')) && ...
        abs(app.Disk.freeGB - java.io.File(root15).getUsableSpace() / 2^30) < 2, sprintf('Disk.freeGB %.1f', app.Disk.freeGB));
    app.onClose();
end
%

% SV, November 21, 2026: I added
% (v1.7.4: the end of the T1-T15 block; a refused Launch in it stops the run here)
groupEnd();
catch eStop
    if ~strcmp(eStop.identifier, 'fcxd_selftest:stop'), rethrow(eStop); end
end
end
%

% SV, November 20, 2026: I changed
% % SV, November 11, 2026: I added
% % ------------------------------------------------------------------ T16
% fcxd_selftest_plot(o, @chk);    % Plot tab + photometry that arrives later (fcxd_selftest_plot.m)
% %
% % SV, November 12, 2026: I added
% % ------------------------------------------------------------------ T17
% fcxd_selftest_oldsessions(o, @chk, ffmpeg);   % sessions recorded without FCXD_SVv1 + crisp live view
% %
% to this:
% (v1.7.0: T16 tested the old Plot tab (PMA_Extraction) and T17 the Analyze tab's old-session tools; both tabs and
% both test files are gone. Copies: Materials & Methods\PMA Software\FCXD Pipeline\FCXD_SVv1\archive\Analyze + Plot tabs (v1.6.8, 2026-11-19).)
%
% SV, November 21, 2026: I changed
% % SV, November 12, 2026: I added
% % ------------------------------------------------------------------ T18
% fcxd_selftest_rois_videos(o, @chk, ffmpeg, ffprobe);   % ROIs on the raw .avi and both .mp4 looks
% %
% % SV, November 12, 2026: I added
% % ------------------------------------------------------------------ T19
% fcxd_selftest_v1510(o, @chk);   % v1.5.10: layout B, upload timing A, Run status line C, ID hint
% %
% % SV, November 12, 2026: I added
% % ------------------------------------------------------------------ T20
% fcxd_selftest_v1511(o, @chk);   % v1.5.11: Empty box photo
% %
% % SV, November 13, 2026: I added
% % ------------------------------------------------------------------ T21
% fcxd_selftest_v160(o, @chk);    % v1.6.0: live tracking (tracker, Setup screen, tiles, saved files)
% %
% % SV, November 13, 2026: I added
% % ------------------------------------------------------------------ T22
% fcxd_selftest_v161(o, @chk);    % v1.6.1: brush on the photo (mouse events), ROI view, Clear jobs, folders
% %
% % SV, November 13, 2026: I added
% % ------------------------------------------------------------------ T23
% fcxd_selftest_v162(o, @chk);    % v1.6.2: 7 tiles, mask tools C, Whole track B, Session panel, Box raw folder
% %
% % SV, November 13, 2026: I added
% % ------------------------------------------------------------------ T24
% fcxd_selftest_v163(o, @chk);    % v1.6.3: resizable panels (drag bars)
% %
% % SV, November 13, 2026: I added
% % ------------------------------------------------------------------ T25
% fcxd_selftest_v164(o, @chk, ffmpeg, ffprobe);    % v1.6.4: stats bar, live timeline, Confirm ROIs + photo, track/shock/head rules, jobs
% %
% % SV, November 13, 2026: I added
% % ------------------------------------------------------------------ T26
% fcxd_selftest_v165(o, @chk);    % v1.6.5: Tracking setup sliders pick B ("?", Auto, units, Threshold), camera write rate
% %
% %
% % SV, November 16, 2026: I added
% % ------------------------------------------------------------------ T27
% fcxd_selftest_v166(o, @chk, ffmpeg, ffprobe);    % v1.6.6: ID on the video, session window, Session tools, Edit ROIs menu
% %
% % SV, November 17, 2026: I added
% % ------------------------------------------------------------------ T28
% fcxd_selftest_v167(o, @chk, ffmpeg, ffprobe);    % v1.6.7: Clear failed jobs, camera dash + reset, Browse, Back, video settings V1, live view log, freezing L1/I3, start-up window
% %
% % SV, November 18, 2026: I added
% % ------------------------------------------------------------------ T29
% fcxd_selftest_v168(o, @chk, ffmpeg, ffprobe);    % v1.6.8: start-up window stays in front, simulated Arduino log, live bar follows the width
% %
% % SV, November 19, 2026: I added
% % ------------------------------------------------------------------ T30
% fcxd_selftest_v169(o, @chk, ffmpeg, ffprobe);    % v1.6.9: one timeline with rows, Retrieval shocks, og_raw_vids, quicktrack to Box, maps PDF, Discard
% % SV, November 20, 2026: I added
% % ------------------------------------------------------------------ T31
% fcxd_selftest_v170(o, @chk);    % v1.7.0: no Analyze tab; the Plot tab only with the FCXD_Plot_SVv1 add-on
% %
% %
% % SV, November 20, 2026: I added
% % ------------------------------------------------------------------ T32
% fcxd_selftest_v171(o, @chk);    % v1.7.1: bigger row labels, clean tone drain, Re-track, the QuickTrack folder
% %
% % SV, November 20, 2026: I added
% % ------------------------------------------------------------------ T33
% fcxd_selftest_v172(o, @chk);    % v1.7.2: no pop-up on the hidden app window at start-up (the rig's stop at the Arduino)
% %
% % SV, November 21, 2026: I added
% % ------------------------------------------------------------------ T34
% fcxd_selftest_v173(o, @chk);    % v1.7.3: the version joined to the name (FCXD_SVv1.7.3) in the title and start-up window
% %
% to this:  (v1.7.4 self-test speed-ups: the same groups as a list, so 'only' can pick them, each gets a time line,
% and the run stops after the first group whose Launch was refused and whose checks failed)
grp = { ...
    'T18', @() fcxd_selftest_rois_videos(o, @chk, ffmpeg, ffprobe);   % ROIs on the raw .avi and both .mp4 looks
    'T19', @() fcxd_selftest_v1510(o, @chk);   % v1.5.10: layout B, upload timing A, Run status line C, ID hint
    'T20', @() fcxd_selftest_v1511(o, @chk);   % v1.5.11: Empty box photo
    'T21', @() fcxd_selftest_v160(o, @chk);    % v1.6.0: live tracking (tracker, Setup screen, tiles, saved files)
    'T22', @() fcxd_selftest_v161(o, @chk);    % v1.6.1: brush on the photo, ROI view, Clear jobs, folders
    'T23', @() fcxd_selftest_v162(o, @chk);    % v1.6.2: 7 tiles, mask tools C, Whole track B, Session panel, Box raw folder
    'T24', @() fcxd_selftest_v163(o, @chk);    % v1.6.3: resizable panels (drag bars)
    'T25', @() fcxd_selftest_v164(o, @chk, ffmpeg, ffprobe);   % v1.6.4: stats bar, live timeline, Confirm ROIs + photo, rules, jobs
    'T26', @() fcxd_selftest_v165(o, @chk);    % v1.6.5: Tracking setup sliders pick B, camera write rate
    'T27', @() fcxd_selftest_v166(o, @chk, ffmpeg, ffprobe);   % v1.6.6: ID on the video, session window, Session tools, Edit ROIs
    'T28', @() fcxd_selftest_v167(o, @chk, ffmpeg, ffprobe);   % v1.6.7: Clear failed jobs, camera dash, Browse, Back, video V1, ...
    'T29', @() fcxd_selftest_v168(o, @chk, ffmpeg, ffprobe);   % v1.6.8: start-up window, simulated Arduino log, live bar width
    'T30', @() fcxd_selftest_v169(o, @chk, ffmpeg, ffprobe);   % v1.6.9: timeline rows, Retrieval shocks, raw videos, maps PDF, Discard
    'T31', @() fcxd_selftest_v170(o, @chk);    % v1.7.0: no Analyze tab; the Plot tab only with the add-on
    'T32', @() fcxd_selftest_v171(o, @chk);    % v1.7.1: bigger row labels, clean tone drain, Re-track, QuickTrack folder
    'T33', @() fcxd_selftest_v172(o, @chk);    % v1.7.2: no pop-up on the hidden app window at start-up
    'T34', @() fcxd_selftest_v173(o, @chk);    % v1.7.3: FCXD_SVv1.7.3 name, layout, sizes, log order, Watch
    'T35', @() fcxd_selftest_v174_plumbing(o, @chk, ffmpeg, ffprobe);   % SV, November 25, 2026: I added (v1.7.4: Upload again without the .avi, Re-track double launch)
    'T36', @() fcxd_selftest_v176_plotonly(o, @chk);    % SV, December 7, 2026: I added (v1.7.6: Plot-only start, the Plot shortcut)
    'T37', @() fcxd_selftest_v177_ide_folder(o, @chk);  % SV, December 8, 2026: I added (v1.7.7: Open in Arduino IDE, app folder in Setup check)
    'T38', @() fcxd_selftest_v177_testprefix(o, @chk);  % SV, December 8, 2026: I added (v1.7.7: test1_<ID> is a test run)
    'T39', @() fcxd_selftest_v177_clear(o, @chk);       % SV, December 8, 2026: I added (v1.7.7: Re-track Clear stays cleared)
    'T40', @() fcxd_selftest_v178_shockreview(o, @chk); % SV, December 8, 2026: I added (v1.7.8: shock review)
    'T41', @() fcxd_selftest_v178_idle(o, @chk);        % SV, December 8, 2026: I added (v1.7.8: idle timers draw only changes)
    'T42', @() fcxd_selftest_v178_endclock_pills(o, @chk);   % SV, December 8, 2026: I added (v1.7.8: end window clock, job pills)
    'T43', @() fcxd_selftest_v178_camera(o, @chk);      % SV, December 9, 2026: I added (v1.7.8: camera frame ownership, Reconnect)
    'T44', @() fcxd_selftest_v178_roi_calib(o, @chk);   % SV, December 9, 2026: I added (v1.7.8: deleted ROI off the screen, Calibrate picture)
    'T45', @() fcxd_selftest_v178_prelaunch(o, @chk);   % SV, December 9, 2026: I added (v1.7.8: the tracking check before Launch)
    'T46', @() fcxd_selftest_v178_photokeep(o, @chk);   % SV, December 9, 2026: I added (v1.7.8: a test run keeps the empty box photo)
    'T47', @() fcxd_selftest_v178_layout_tags(o, @chk);   % SV, December 9, 2026: I added (v1.7.8: layout B, free Day tags, the ID switch, red vs orange)
    'T48', @() fcxd_selftest_v178_setups(o, @chk);   % SV, December 9, 2026: I added (v1.7.8: saved QuickTrack setups)
    'T49', @() fcxd_selftest_v178_mousescale(o, @chk);   % SV, December 9, 2026: I added (v1.7.8: size rules follow the mouse)
    'T50', @() fcxd_selftest_v178_sessions(o, @chk);   % SV, December 9, 2026: I added (v1.7.8: OFT session + own-ID session, end to end)
    'T51', @() fcxd_selftest_v179_reasonlabel(o, @chk);   % SV, December 10, 2026: I added (v1.7.9: the reason label holds still)
    'T52', @() fcxd_selftest_v179_camlight(o, @chk);   % SV, December 10, 2026: I added (v1.7.9: Camera light, Reconnect waits, ID folders)
    };
for q = 1:size(grp, 1)
    if stopped, break; end
    if ~isempty(only) && ~any(strcmp(only, grp{q, 1})), continue; end
    groupStart(grp{q, 1});
    grp{q, 2}();
    groupEnd();
end
%

% ------------------------------------------------------------------ summary
nFail = sum(~T.pass);
fprintf('\n===== %d checks, %d FAILED =====\n', height(T), nFail);
if nFail
    disp(T(~T.pass, :));
end
writetable(T, fullfile(o.dir, 'selftest_results.csv'));
% SV, November 21, 2026: I added
% (v1.7.4: the time per group, so "where does the time go" is a read, not an estimate; and where the run stopped)
if ~isempty(G)
    fprintf('\n----- time per group (whole run %s) -----\n', mmss(toc(tRun)));
    for q = 1:numel(G)
        fprintf('  %-4s %6s  %3d checks, %2d failed   test folder +%5.2f GB   %s -%5.2f GB (%.1f GB free)\n', ...
            G(q).group, mmss(G(q).seconds), G(q).checks, G(q).failed, G(q).testFolderGB, drv, G(q).driveDropGB, ...
            G(q).freeGB);
    end
    writetable(struct2table(G(:)), fullfile(o.dir, 'selftest_groups.csv'));
end
if stopped
    fprintf(2, '\nSTOPPED EARLY after a refused Launch (the STOPPED line above has the app''s reason).\n');
end
%

% =================================================================== helpers
    % SV, November 21, 2026: I added
    % (v1.7.4: a time line per group; stop after the first group whose Launch was refused and whose checks failed)
    function groupStart(name)
        g = struct('name', name, 't', tic, 'n0', height(T), 'f0', sum(~T.pass), 'dir0', folderGB(o.dir), ...
            'free0', freeGBof(o.dir), 'r0', numel(getappdata(groot, 'FCXD_SVv1_refusals')));
    end

    function stop = groupEnd()
        stop = false;
        if isempty(g), return; end
        sec = toc(g.t);
        nNew = height(T) - g.n0;
        fNew = sum(~T.pass) - g.f0;
        fr = freeGBof(o.dir);
        dg = folderGB(o.dir) - g.dir0;
        fprintf('  [time] %s %s: %d checks, %d failed, test folder +%.2f GB, %s %+.2f GB (%.1f GB free)\n', ...
            g.name, mmss(sec), nNew, fNew, dg, drv, fr - g.free0, fr);
        G(end + 1) = struct('group', g.name, 'seconds', round(sec), 'checks', nNew, 'failed', fNew, ...
            'testFolderGB', round(dg, 2), 'driveDropGB', round(g.free0 - fr, 2), 'freeGB', round(fr, 1));
        rf = getappdata(groot, 'FCXD_SVv1_refusals');
        rf = rf(g.r0 + 1:end);
        rf = rf(~cellfun(@(s) isfield(s, 'expected') && s.expected, rf));   % T15 / T26 refuse on purpose
        if o.stopOnRefusal && fNew > 0 && ~isempty(rf)
            msgs = cellfun(@(s) s.msg, rf, 'UniformOutput', false);
            chk(sprintf(['STOPPED after %s: a Launch was refused (the app''s reason is in the detail) and checks ' ...
                'failed. Check %s first (free space, a big delete just before; wd2la''s D: loses about 2x)'], g.name, drv), ...
                false, strjoin(unique(msgs, 'stable'), ' | '));
            stopped = true;
            stop = true;
        end
        g = [];
    end

    function mark(name)
        % inside the T1-T15 block: close the group before, start the next (an error ends the block when stopped)
        if groupEnd(), error('fcxd_selftest:stop', 'stopped after a refused Launch'); end
        groupStart(name);
    end
    %

    function liveCheck(S)
        try
            lbar.update(S);
            for kk = 1:numel(lbar.Pill)
                if lbar.Pill(kk).on && isfield(seen, lbar.Pill(kk).key)
                    seen.(lbar.Pill(kk).key) = true;
                end
            end
        catch e9
            errs{end+1} = e9.message;
        end
    end

    function chk(name, ok, detail)
        if nargin < 3, detail = ''; end
        ok = logical(ok);
        if isempty(ok), ok = false; end
        ok = all(ok(:));
        T(end+1, :) = {string(name), ok, string(detail)};
        if ok, tag = 'PASS'; else, tag = 'FAIL'; end
        fprintf('  %s  %s', tag, name);
        if ~ok && ~isempty(detail), fprintf('   [%s]', detail); end
        fprintf('\n');
    end
end

% SV, November 21, 2026: I added
% (v1.7.4: helpers for the time line per group)
function gb = folderGB(d)
gb = 0;
try
    f = dir(fullfile(d, '**', '*'));
    f = f(~[f.isdir]);
    gb = sum([f.bytes]) / 2^30;
catch
end
end

function gb = freeGBof(d)
gb = NaN;
try gb = java.io.File(d).getUsableSpace() / 2^30; catch, end
end

function s = mmss(sec)
sec = round(sec);
s = sprintf('%d:%02d', floor(sec / 60), mod(sec, 60));
end
%

function D = pdist2local(A, B)
% pairwise distances (no Statistics Toolbox needed)
D = sqrt((A(:, 1) - B(:, 1)').^2 + (A(:, 2) - B(:, 2)').^2);
end

% SV, November 13, 2026: I added
function d = segDist(P, V)
% distance from each point of P to the closed outline through the points V (its segments)
V2 = [V; V(1, :)]; d = inf(size(P, 1), 1);
for k = 1:size(V2, 1) - 1
    a = V2(k, :); b = V2(k + 1, :); ab = b - a; L2 = max(sum(ab .^ 2), eps);
    t = max(0, min(1, ((P(:, 1) - a(1)) * ab(1) + (P(:, 2) - a(2)) * ab(2)) / L2));
    q = [a(1) + t * ab(1), a(2) + t * ab(2)];
    d = min(d, hypot(P(:, 1) - q(:, 1), P(:, 2) - q(:, 2)));
end
end
%

function id = P_id(R)
[~, n] = fileparts(R.matPath);
id = regexprep(n, '_\d{4}-\d{2}-\d{2}_\d{2}-\d{2}-\d{2}$', '');
end

function P = baseP(dir, id)
P = FCXD_SVv1.defaultSettings();
P.exp_ID = ['SELFTEST_' id];
P.dataDir = dir;
P.cs_dur = 2; P.us_dur = 0.5; P.reward_dur = 1;
P.t_baseline = 1; P.postHoldTime = 1;
P.min_trial_int = 1; P.max_trial_int = 2;
P.run_PG = 1; P.doReward = 1; P.doMiniscope = 1;
P.rewardPort = 'SIM2';
end

function H = simH()
H.ard = FcxdArduino('SIM1', true);
H.audio = FcxdAudio(true); H.audio.open(-1);
H.cam = FcxdCamera(true);
H.logger = FcxdRewardLogger(true);
end

function s = secs(c)
s = (datenum(c) - 738000) * 86400;
end

function ok = idleAtEnd(A)
want = {'D3', 0; 'D4', 0; 'D5', 0; 'D6', 0; 'D7', 0; 'D8', 0; 'D9', 1; 'D10', 0; 'D11', 1; 'D13', 0};
ok = true;
for k = 1:size(want, 1)
    ok = ok && A.get(want{k, 1}) == want{k, 2};
end
end

function s = pinStates(A)
k = keys(A.State); s = '';
for i = 1:numel(k), s = sprintf('%s %s=%g', s, k{i}, A.State(k{i})); end
end

% SV, November 12, 2026: I added
function writeTxt(f, txt)
fid = fopen(f, 'w');
if fid > 0, fprintf(fid, '%s', txt); fclose(fid); end
end
%

function n = probeFrames(ffprobe, f)
[~, out] = system(sprintf('"%s" -v error -select_streams v:0 -count_packets -show_entries stream=nb_read_packets -of csv=p=0 "%s"', ffprobe, f));
n = str2double(strtrim(out));
end

function n = countIn(f, pat)
txt = fileread(f);
n = numel(strfind(txt, pat));
end

function [ok, why] = checkRewardLog(f)
ok = false; why = '';
b = fileread(f);
if numel(b) < 4 || ~strcmp(b(end-3:end), sprintf('\r\n\r\n'))
    why = 'does not end with CRLF CRLF'; return;
end
lines = strsplit(b(1:end-4), sprintf('\r\n'));
if any(contains(lines, sprintf('\n'))) || any(contains(lines, sprintf('\r')))
    why = 'stray line endings'; return;
end
try
    r1 = jsondecode(lines{1});
catch
    why = 'first line not JSON'; return;
end
if ~strcmp(r1.pin_name, 'start_ttl'), why = 'first line is not start_ttl'; return; end
for k = 1:numel(lines)
    try
        r = jsondecode(lines{k});
        if ~all(isfield(r, {'pin_name', 'pin', 'state', 'time'})), why = sprintf('line %d fields', k); return; end
    catch
        why = sprintf('line %d not JSON', k); return;
    end
end
ok = true;
why = sprintf('%d lines', numel(lines));
end

% SV, November 11, 2026: I added
function abortApp(a)
% T15 safety net: stop a session that should never have started
try a.AbortFlag = true; catch, end
end
%

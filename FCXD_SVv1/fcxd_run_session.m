function R = fcxd_run_session(P, H, ui)
%FCXD_SVv1_RUN_SESSION  Run one experiment. Same sequence, pins and saved files
%   as FCXD's launch_fc_reward.m:
%     miniscope trigger -> reward-Arduino trigger -> camera -> baseline ->
%     events (random whole-second ITIs between them) -> post-hold ->
%     triggers off -> camera off -> <exp_ID>_<time>.mat
%
%   P   settings (see FCXD_SVv1.defaultSettings): exp_ID, cs_plus, cs_minus,
%       t_baseline, postHoldTime, min_trial_int, max_trial_int, reward_dur,
%       cs_dur, us_dur, tone_freq1/2, start_freq1/2, end_freq1/2, sweep_dur,
%       flicker_freq1/2, light_dc1/2, expdesign (5 x N), doMiniscope,
%       doReward, run_PG, dataDir, rewardPort
%   H   hardware: H.ard (FcxdArduino), H.audio (FcxdAudio),
%       H.cam (FcxdCamera), H.logger (FcxdRewardLogger)
%   ui  optional: ui.status(S) for progress, ui.abortRequested() -> true to stop
%
%   R   matPath, aviPath, txtPath, wavFiles, framesAcquired, framesLogged,
%       aborted, errorMessage, ok, warnings
%
%   Differences from FCXD (all intentional):
%     * Video is uncompressed (see FcxdCamera) -> no "saving video" wait.
%     * The reward-Arduino log is written here (FcxdRewardLogger).
%     * Sounds are made before the session, at the speaker's sample rate.
%     * FM-sweep CS with shock now raises its TTL pin like the other tone
%       events do (FCXD forgot that one case).
%     * Pulsed light with shock + laser lasts cs_dur (FCXD ran it twice as long).
%     * An Abort button / any error turns the shock and every output off,
%       stops the camera and still saves the .mat (session_info.aborted).
%     * An extra variable, session_info, records what happened (frame counts,
%       ITIs, every pin write, audio device, reward-log counts).
%     * TDT sync pulses on D8 (-> iL24 Bit In 2, Synapse epoc "Sync"): the
%       first (0.5 s) 1 s after the camera starts, then a 0.1 s pulse every
%       10 s (P.syncTTL, P.syncPeriod). A pulse never starts less than its
%       width + 50 ms before the next event, so event pins are never delayed.
%       Pulse times: session_info.sync. Each video frame's time:
%       session_info.frame_times (s after ts.camera_on). Together they map
%       every frame to the TDT clock.
%     * SV, November 11, 2026: I added
%       Reward schedule (v1.4): P.rewardSchedule ('vi' = variable interval,
%       'every_poke') is sent to reward_fcxd.ino before anything starts. The
%       Arduino must confirm it, or the session does not start. Saved in
%       session_info.reward_schedule; the sketch also writes it as line 2 of
%       the reward .txt.

if nargin < 3, ui = struct(); end
if ~isfield(ui, 'status'),         ui.status = @(S) []; end
if ~isfield(ui, 'abortRequested'), ui.abortRequested = @() false; end

R = struct('matPath', '', 'aviPath', '', 'txtPath', '', 'wavFiles', {{}}, ...
    'framesAcquired', 0, 'framesLogged', 0, 'aborted', false, ...
    'errorMessage', '', 'ok', false, 'warnings', {{}});
R.startFailed = false; R.startStep = '';   % SV, November 13, 2026: I added (v1.6.5: a failed start, see the catch)

% ---------------- settings (same names as launch_fc_reward.m) ----------------
exp_ID        = P.exp_ID;
cs_plus       = P.cs_plus;
cs_minus      = P.cs_minus;
t_baseline    = P.t_baseline;
t_post        = P.postHoldTime;
min_trial_int = P.min_trial_int;
max_trial_int = P.max_trial_int;
reward_dur    = P.reward_dur;
cs_dur        = P.cs_dur;
us_dur        = P.us_dur;
xd            = P.expdesign;
xd_labels     = ["CS+"; "CS-"; "Shock"; "Laser"; "Reward"];
csp_p         = csParams(cs_plus, P);
csm_p         = csParams(cs_minus, P);
dataDir       = P.dataDir;
% SV, November 11, 2026: I added
rewardSchedule = 'vi';             % reward_fcxd.ino schedule: 'vi' (variable interval) | 'every_poke'
if isfield(P, 'rewardSchedule') && ~isempty(P.rewardSchedule), rewardSchedule = char(P.rewardSchedule); end
%

validate();

A = H.ard;
nEv = size(xd, 2);
% All ITIs are drawn now (same rule as FCXD: whole seconds, uniform in
% [min, max]); FCXD drew each one just before its trial. Knowing them up
% front lets the live view show the real schedule.
% SV, November 16, 2026: I changed
% itiPlan = randi([min_trial_int, max_trial_int], 1, max(nEv - 1, 0));
% to this:  (v1.6.6: the start window draws them first, P.itiPlan, so its timeline shows the real schedule; same rule)
if isfield(P, 'itiPlan') && numel(P.itiPlan) == max(nEv - 1, 0) && all(P.itiPlan(:) >= min_trial_int) && ...
        all(P.itiPlan(:) <= max_trial_int)
    itiPlan = double(P.itiPlan(:)');
else
    itiPlan = randi([min_trial_int, max_trial_int], 1, max(nEv - 1, 0));
end
%
plan = makePlan();
estTotal = plan.total;

% ---------------- sounds (before anything starts) ----------------
needCsp = any(xd(1, :) == 1) && isTonal(csp_p);
needCsm = any(xd(2, :) == 1) && isTonal(csm_p);
Fs = H.audio.SampleRate;
if needCsp, prepSound('csp', csp_p); end
if needCsm, prepSound('csm', csm_p); end
% Tone sound on/off + volume (v1.3). Off = silent tones: the tones still "play"
% (TTLs, ts, timeline and info bar unchanged), only the speaker is silent.
soundOn = true; volPct = 100;
if isfield(P, 'soundOn'), soundOn = logical(P.soundOn); end
if isfield(P, 'volume'), volPct = double(P.volume); end
soundGain = soundOn * max(0, min(100, volPct)) / 100;
H.audio.setVolume(soundGain);

% ---------------- state shared with the nested functions ----------------
ts = struct;
ts.csp_on = [];  ts.csp_off = [];
ts.csm_on = [];  ts.csm_off = [];
ts.us_on = [];   ts.us_off = [];
rewHold = zeros(0, 12);   % SV, November 13, 2026: I added (v1.6.4: [off on] clock rows of the reward Arduino held during shocks)
ts.laser_on = []; ts.laser_off = [];
ts.miniscope_on = []; ts.miniscope_off = [];
ts.reward_on = []; ts.reward_off = [];

openIv = struct('cs', '', 'us', false, 'reward', false, 'laser', false);
flick  = struct('active', false, 't0', 0, 'period', 1, 'dc', 0.5, 'state', 0);
itis   = zeros(1, 0);
phase  = 'Starting';
evIdx  = 0;
camWarned = false;
lastHealth = -Inf;
lastStatus = -Inf;
startedHardware = false;
loggerOpen = false;
startTxt = ''; clockStarted = false;   % SV, November 13, 2026: I added (v1.6.5: the start step going, the session clock running)
if ~isfield(ui, 'startStep'), ui.startStep = @(k, txt) []; end   % SV, November 13, 2026: I added (v1.6.5)
% TDT sync pulses
syncOn  = ~isfield(P, 'syncTTL') || isempty(P.syncTTL) || logical(P.syncTTL);
syncPer = 10;
if isfield(P, 'syncPeriod') && ~isempty(P.syncPeriod) && P.syncPeriod > 0, syncPer = P.syncPeriod; end
SYNC_W1 = 0.5;     % first pulse (marks the start)
SYNC_W  = 0.1;     % every other pulse
sync    = struct('next', Inf, 'high', false, 'offAt', 0, 'n', 0);
syncLog = struct('on', zeros(0, 6), 'off', zeros(0, 6), 'write_s', zeros(0, 1));
t0 = tic;
startClock = clock;
sessionClock = startClock;
A.clearLog();

try
    % SV, November 13, 2026: I added
    % (v1.6.5, Sam: "is there a way to just have an 'experiment loading' screen ... so that everything
    % coordinates and starts together seamlessly without glitching and lurching forward?"; pick A, spec
    % design\experiment_loading_screen_pick_A (Sam 2026-11-13).md. His Fib.PMA_04 start, frame by frame:
    % the live bar showed the last session's 9/9 50 10, went blank, showed an estimate 22:30, then the plan
    % 21:10 with the OLD pokes/pumps 50/10, then 0/0; the session clock ran while the camera restarted.
    % Now: the plan with zeros at once (the logger's counts reset first); the slow parts (reward Arduino,
    % camera started and sending pictures) behind the app's "Starting the experiment" box; then the clock,
    % the triggers, the sync TTL and the timeline start together. ui.startStep(k, text) tells the box)
    if P.doReward, try H.logger.resetCounts(); catch, end, end
    phase = 'Starting';
    sendStatus(true);
    startStep(1, 'Tones ready');
    %
    % ---------------- reward-Arduino log ----------------
    if P.doReward
        startStep(2, 'Connecting the reward Arduino');   % SV, November 13, 2026: I added (v1.6.5)
        phase = 'Connecting reward Arduino';
        sendStatus(true);
        % SV, November 11, 2026: I changed
        % H.logger.open(P.rewardPort);          % resets the Arduino, ~2.5 s
        % to this:
        H.logger.open(P.rewardPort, rewardSchedule);   % resets the Arduino, waits for it, sends + checks the schedule
        %
        loggerOpen = true;
        R.txtPath = fullfile(dataDir, [exp_ID '_reward_data_' datestr(now, 'yyyymmdd_HHMMSS') '.txt']);
        H.logger.startFile(R.txtPath);
    end

    % SV, November 13, 2026: I added
    % (v1.6.5) the camera first, and steady (25 pictures in, at most 10 s), before the session clock:
    % its restart no longer happens while the clock and the timeline run
    if P.run_PG
        startStep(3, 'Starting the camera (video file open)');
        phase = 'Starting the camera';
        sendStatus(true);
        time = datestr(clock, 'YYYY-mm-dd_HH-MM-SS');
        R.aviPath = fullfile(dataDir, [exp_ID '_camera_' time '.avi']);
        startedHardware = true;      % from here on a .mat is saved, as before when the camera started
        H.cam.startRecording(R.aviPath);
        ts.camera_on = H.cam.StartTime;
        if ~H.cam.waitSteady(25, 10, ui.abortRequested)
            if ui.abortRequested(), error('fcxd:aborted', 'Session aborted by user'); end
            error('fcxd:startHang', 'Starting the camera: no pictures came in for 10 s.');
        end
    end
    startStep(4, 'Live tracking ready');
    startStep(5, 'Starting together');
    %

    startedHardware = true;
    t0 = tic;   % session clock starts here
    sessionClock = clock;
    clockStarted = true;   % SV, November 13, 2026: I added (v1.6.5)

    % ---------------- trigger miniscope ----------------
    if P.doMiniscope
        A.write(A.PIN_MINISCOPE, 1);
        ts.miniscope_on = clock;
    end

    % ---------------- trigger reward arduino ----------------
    if P.doReward
        A.write(A.PIN_REWARD_ARD, 1);
        ts.rewardArduino_on = clock;
        H.logger.setTrigger(true);
    end

    % ---------------- camera ----------------
    % SV, November 13, 2026: I changed
    % if P.run_PG
    %     time = datestr(clock, 'YYYY-mm-dd_HH-MM-SS');
    %     R.aviPath = fullfile(dataDir, [exp_ID '_camera_' time '.avi']);
    %     H.cam.startRecording(R.aviPath);
    %     ts.camera_on = H.cam.StartTime;
    % end
    % to this:  (v1.6.5: the camera started above, before the session clock)
    %

    % ---------------- TDT sync pulses start 1 s after the camera ----------------
    % counted from the camera's real start (ts.camera_on), not from when
    % startRecording returned: that can take 0.5 s, and every pulse came out late by it
    % SV, November 16, 2026: I changed
    % if syncOn
    %     since = 0;
    %     if P.run_PG && isfield(ts, 'camera_on') && ~isempty(ts.camera_on)
    %         since = min(max(etime(clock, ts.camera_on), 0), 5);
    %     end
    %     sync.next = toc(t0) - since + 1;
    % end
    % to this:
    % (v1.6.5: the camera starts and runs steadily BEFORE the session clock now, often > 1 s before it, so "1 s after
    % the camera start" had already passed when the pulses began and the first came late (full self-test T1: 0.6 s).
    % The pulses now start 1 s after the session clock, with the camera already recording; every pulse's real time is
    % logged in session_info.sync (and the clock's start in session_info.clock_start), as before)
    if syncOn
        sync.next = toc(t0) + 1;
    end
    %

    % ---------------- baseline ----------------
    if t_baseline > 0
        phase = 'Baseline';
        waitFor(t_baseline);
    end

    % ---------------- events ----------------
    for i = 1:nEv
        if i > 1
            iti = itiPlan(i - 1);
            itis(end+1) = iti; %#ok<AGROW>
            phase = 'Inter-trial interval';
            evIdx = i - 1;
            waitFor(iti);
        end
        evIdx = i;
        phase = sprintf('Event %d of %d', i, nEv);
        runEvent(xd(:, i));
    end

    if t_post > 0
        phase = 'Post-experiment hold';
        waitFor(t_post);
    end

    % ---------------- end ----------------
    phase = 'Stopping';
    sendStatus(true);
    if syncOn && sync.high
        A.write(A.PIN_SYNC, 0);
        syncLog.off(end+1, :) = clock;
        sync.high = false;
    end
    if P.doMiniscope
        A.write(A.PIN_MINISCOPE, 0);
        ts.miniscope_off = clock;
    end
    if P.doReward
        A.write(A.PIN_REWARD_ARD, 0);
        ts.rewardArduino_off = clock;
        H.logger.setTrigger(false);
    end
    if P.run_PG
        ts.camera_off = clock;
        [R.framesAcquired, R.framesLogged] = H.cam.stopRecording();
    end
    R.ok = true;

catch err
    R.aborted = strcmp(err.identifier, 'fcxd:aborted');
    R.errorMessage = err.message;
    % SV, November 13, 2026: I added
    % (v1.6.5) a failure before the session clock started = a failed start (the app offers Retry / Cancel)
    R.startFailed = ~clockStarted; R.startStep = startTxt;
    %
    % Safety first: shock and every output off, sound off
    if ~A.safeOff()
        R.warnings{end+1} = 'Could not reach the control Arduino to turn outputs off. CHECK THE SHOCKER.';
    end
    H.audio.stop();
    nowc = clock;
    if sync.high, syncLog.off(end+1, :) = nowc; sync.high = false; end   % safeOff set D8 low
    if ~isempty(openIv.cs), ts.([openIv.cs '_off'])(end+1, :) = nowc; end
    if openIv.us,     ts.us_off(end+1, :)     = nowc; end
    if openIv.reward, ts.reward_off(end+1, :) = nowc; end
    if openIv.laser,  ts.laser_off(end+1, :)  = nowc; end
    if P.doMiniscope && ~isempty(ts.miniscope_on) && isempty(ts.miniscope_off)
        ts.miniscope_off = nowc;
    end
    if P.doReward && isfield(ts, 'rewardArduino_on')
        ts.rewardArduino_off = nowc;
        H.logger.setTrigger(false);
    end
    if P.run_PG && isfield(ts, 'camera_on')
        ts.camera_off = nowc;
        try
            [R.framesAcquired, R.framesLogged] = H.cam.stopRecording();
        catch e2
            R.warnings{end+1} = ['Camera stop failed: ' e2.message];
        end
    end
end

% ---------------- close the reward log (frees the COM port) ----------------
if loggerOpen
    try
        H.logger.stopFile(1);
    catch e3
        R.warnings{end+1} = ['Reward log close failed: ' e3.message];
    end
    % SV, November 11, 2026: I changed
    % rewardInfo = struct('file', R.txtPath, 'lines', H.logger.Lines, ...
    %     'rewards', H.logger.Rewards, 'beamBreaks', H.logger.BeamBreaks, ...
    %     'start_ttl_ms', H.logger.StartTTLms, 'start_ttl_clock', H.logger.StartTTLclock);
    % to this:
    rewardInfo = struct('file', R.txtPath, 'lines', H.logger.Lines, ...
        'rewards', H.logger.Rewards, 'beamBreaks', H.logger.BeamBreaks, ...
        'start_ttl_ms', H.logger.StartTTLms, 'start_ttl_clock', H.logger.StartTTLclock, ...
        'schedule', H.logger.Schedule, 'schedule_reply', H.logger.ScheduleReply, ...
        'sketch_ready', H.logger.SketchReady);
    %
    H.logger.close();
else
    % SV, November 11, 2026: I changed
    % rewardInfo = struct('file', '', 'lines', 0, 'rewards', 0, 'beamBreaks', 0, ...
    %     'start_ttl_ms', [], 'start_ttl_clock', []);
    % to this:
    rewardInfo = struct('file', '', 'lines', 0, 'rewards', 0, 'beamBreaks', 0, ...
        'start_ttl_ms', [], 'start_ttl_clock', [], ...
        'schedule', '', 'schedule_reply', '', 'sketch_ready', '');
    %
end

% ---------------- save (same variables as FCXD + session_info) ----------------
if startedHardware
    phase = 'Saving';
    sendStatus(true);
    session_info = struct();
    session_info.app            = 'FCXD_SVv1';
    session_info.version        = FCXD_SVv1.VERSION;
    session_info.simulated      = A.Simulate;
    session_info.started        = startClock;
    session_info.aborted        = R.aborted;
    % SV, November 13, 2026: I added
    % (v1.6.4) when the reward Arduino was held off for a shock: [off on] clock rows (no reward, no
    % beam logged in between; a row with zeros on the right = the session ended during that shock)
    session_info.reward_hold = rewHold;
    %
    % SV, December 9, 2026: I added
    % (v1.7.8, free Day tags and the ID-folder switch, Sam 2026-12-09. The Plot add-on asked for the ID's parts in
    % the file, so it never has to guess the mouse, group and Day from folder names, which other users' folders
    % won't follow. id_parts.day is the Day as typed (OFT, TrainD1, ...); isFree = not an FCXD day name;
    % idFolders = false when the ID-folder rule was off for this session, then only the ID itself is known.)
    try
        idf = true; if isfield(P, 'idFolders'), idf = logical(P.idFolders); end
        Ip = fcxd_parse_id(P.exp_ID, struct('idFolders', idf));
        session_info.id_parts = struct('exp_ID', P.exp_ID, 'subject', Ip.subject, 'group', Ip.group, ...
            'day', Ip.day, 'initials', Ip.initials, 'date', Ip.date, 'isTest', Ip.isTest, ...
            'isFree', Ip.isFree, 'idFolders', idf);
    catch
    end
    %
    session_info.error          = R.errorMessage;
    session_info.warnings       = R.warnings;
    session_info.iti_s          = itis;
    session_info.video_file     = R.aviPath;
    session_info.video_format   = 'Grayscale AVI (uncompressed), 50 fps in the file header (real rate: fps_measured)';
    session_info.frames_acquired = R.framesAcquired;
    session_info.frames_logged  = R.framesLogged;
    session_info.camera_first_frame = H.cam.FirstFrameTime;
    % each frame's time, s after ts.camera_on (imaq getdata time + InitialTriggerTime)
    ft = zeros(0, 1);
    if P.run_PG && isfield(ts, 'camera_on') && ~isempty(H.cam.FrameTimes) && ~isempty(H.cam.FirstFrameTime)
        ft = H.cam.FrameTimes + ...
            (datenum(double(H.cam.FirstFrameTime)) - datenum(double(ts.camera_on))) * 86400;
    end
    session_info.frame_times    = ft;
    session_info.frame_times_complete = ~isempty(ft) && H.cam.TimesComplete && ...
        numel(ft) == R.framesLogged && all(diff(ft) > 0);
    if numel(ft) > 1
        session_info.fps_measured = (numel(ft) - 1) / (ft(end) - ft(1));
    else
        session_info.fps_measured = NaN;
    end
    session_info.clock_start = sessionClock;   % SV, November 16, 2026: I added (v1.6.5: the camera starts before it)
    % TDT sync pulses (D8 -> iL24 Bit In 2, epoc "Sync")
    session_info.sync = struct('enabled', syncOn, 'pin', A.PIN_SYNC, ...
        'tdt_input', 'iL24 Bit In 2', 'tdt_epoc', 'Sync', 'period_s', syncPer, ...
        'first_width_s', SYNC_W1, 'width_s', SYNC_W, ...
        'on', syncLog.on, 'off', syncLog.off, 'write_s', syncLog.write_s, ...
        'note', ['on/off = clock just before each D8 write (same clock as ts and frame_times); ' ...
                 'the pin changed within write_s after "on". Pulse k on the rig = onset k of the TDT "Sync" epoc.']);
    session_info.reward_log     = rewardInfo;
    % SV, November 11, 2026: I added
    req = ''; if P.doReward, req = rewardSchedule; end
    session_info.reward_schedule = struct('requested', req, 'confirmed', rewardInfo.schedule, ...
        'label', FcxdRewardLogger.scheduleLabel(req), 'description', FcxdRewardLogger.scheduleText(req), ...
        'reply', rewardInfo.schedule_reply, 'sketch_ready', rewardInfo.sketch_ready, ...
        'note', ['confirmed = what the reward Arduino (reward_fcxd.ino) answered before the session; ' ...
                 'the same schedule_<name> line is line 2 of the reward .txt']);
    %
    session_info.sound = struct('on', soundOn, 'volume_pct', volPct, 'gain', soundGain, ...
        'note', 'on = false: silent tones (TTLs, ts and the info bar still mark them)');
    session_info.audio_device   = H.audio.DeviceName;
    session_info.audio_device_index = H.audio.DeviceIndex;
    session_info.audio_rate_hz  = H.audio.SampleRate;
    session_info.pin_log        = A.Log;
    session_info.settings       = rmfield(P, intersect(fieldnames(P), {'a', 'vid', 'src'}));

    % SV, November 16, 2026: I added
    % (v1.6.5: the camera starts before the session clock now, so ts.camera_on was made before
    % ts.rewardArduino_on; FCXD's own order again, the fields and values unchanged; full self-test T1)
    ts = fcxdTsOrder(ts);
    %
    S = struct('cs_dur', cs_dur, 'cs_minus', cs_minus, 'cs_plus', cs_plus, ...
        'csm_p', csm_p, 'csp_p', csp_p, 'exp_ID', exp_ID, ...
        'min_trial_int', min_trial_int, 'max_trial_int', max_trial_int, ...
        't_baseline', t_baseline, 'ts', ts, 'us_dur', us_dur, 'xd', xd, ...
        'xd_labels', xd_labels, 't_post', t_post, 'session_info', session_info);
    if isfield(P, 'roisSession') && ~isempty(P.roisSession)
        S.rois = P.roisSession;   % ROIs for the Analysis step (see FCXD_SVv1.roiSessionStruct)
    end
    time = datestr(clock, 'YYYY-mm-dd_HH-MM-SS');
    R.matPath = fullfile(dataDir, [exp_ID '_' time '.mat']);
    save(R.matPath, '-struct', 'S');
end
R.ts = fcxdTsOrder(ts);   % SV, November 16, 2026: I changed  R.ts = ts;  to this (v1.6.5, see above)
phase = 'Done';
sendStatus(true);

% =====================================================================
% nested functions
% =====================================================================
    function runEvent(col)
        % col = [CS+; CS-; Shock; Laser; Reward]. CS+ and CS- are 2 for "No CS".
        shock  = col(3) == 1;
        laser  = col(4) == 1;
        reward = col(5) == 1;
        if col(1) == 1
            cs = 'csp'; csP = csp_p; tonep = A.PIN_TONE_CSP;
        elseif col(2) == 1
            cs = 'csm'; csP = csm_p; tonep = A.PIN_TONE_CSM;
        else
            cs = ''; csP = []; tonep = '';
        end
        if isempty(cs) && ~shock && ~laser
            dur = reward_dur;     % reward-only event (FCXD doReward)
        else
            dur = cs_dur;
        end

        if laser
            A.write(A.PIN_LASER, 1);
            ts.laser_on(end+1, :) = clock;
            openIv.laser = true;
        end
        if ~isempty(cs)
            switch char(csP.name)
                case {'Tone', 'FM'}
                    t = H.audio.play(cs);
                    ts.([cs '_on'])(end+1, :) = t;
                    A.write(tonep, 1);
                case 'Light'
                    A.write(A.PIN_LIGHT, 1);
                    ts.([cs '_on'])(end+1, :) = clock;
                case 'Pulsed Light'
                    ts.([cs '_on'])(end+1, :) = clock;
                    flick = struct('active', true, 't0', toc(t0), ...
                        'period', 1/csP.flicker_freq, 'dc', csP.light_dc, 'state', 1);
                    A.write(A.PIN_LIGHT, 1);
            end
            openIv.cs = cs;
        end
        if reward
            ts.reward_on(end+1, :) = clock;
            A.write(A.PIN_REWARD, 0);
            A.write(A.PIN_REWARD_LT, 0);
            openIv.reward = true;
        end

        if shock
            waitFor(dur - us_dur);
            % SV, November 13, 2026: I added
            % (v1.6.4, Sam: "do not count pokes or pumps (or run the pump) when a shock is happening. that is
            % likely the mouse jumping into the area in surprise, not seaking reward". reward_fcxd.ino only
            % rewards and logs the beam while its pin 10 (our D10) is HIGH: D10 goes LOW just before the
            % shock and HIGH again right after it. Times in session_info.reward_hold (ts keeps FCXD's fields))
            holdRew = P.doReward && ~isempty(ts.rewardArduino_on);
            if holdRew
                A.write(A.PIN_REWARD_ARD, 0); H.logger.setTrigger(false);
                rewHold(end+1, 1:6) = clock;
            end
            %
            A.write(A.PIN_SHOCK, 1);
            ts.us_on(end+1, :) = clock;
            openIv.us = true;
            waitFor(us_dur);
            A.write(A.PIN_SHOCK, 0);
            ts.us_off(end+1, :) = clock;
            openIv.us = false;
            % SV, November 13, 2026: I added  (v1.6.4: the reward Arduino again, see above)
            if holdRew
                A.write(A.PIN_REWARD_ARD, 1); H.logger.setTrigger(true);
                rewHold(end, 7:12) = clock;
            end
            %
        else
            waitFor(dur);
        end

        if ~isempty(cs)
            switch char(csP.name)
                case {'Tone', 'FM'}
                    A.write(tonep, 0);
                otherwise
                    flick.active = false;
                    A.write(A.PIN_LIGHT, 0);
            end
            ts.([cs '_off'])(end+1, :) = clock;
            openIv.cs = '';
        end
        if reward
            ts.reward_off(end+1, :) = clock;
            A.write(A.PIN_REWARD, 1);
            A.write(A.PIN_REWARD_LT, 1);
            openIv.reward = false;
        end
        if laser
            A.write(A.PIN_LASER, 0);
            ts.laser_off(end+1, :) = clock;
            openIv.laser = false;
        end
    end

    function waitFor(sec)
        % Wait sec seconds (to ~1 ms), keeping pulsed light, abort, camera
        % health and the status display going.
        tEnd = toc(t0) + sec;
        while true
            tn = toc(t0);
            remaining = tEnd - tn;
            if remaining <= 0, break; end
            step = min(remaining, 0.02);
            if flick.active
                ph = mod(tn - flick.t0, flick.period);
                want = ph < flick.dc * flick.period;
                if want ~= flick.state
                    A.write(A.PIN_LIGHT, double(want));
                    flick.state = want;
                end
                if want
                    toNext = flick.dc * flick.period - ph;
                else
                    toNext = flick.period - ph;
                end
                step = min(step, max(toNext, 0.001));
            end
            % SV, November 16, 2026: I added
            % (v1.6.5: the camera starts before the session clock now, so the first TDT sync pulse is due ~0.1 s
            % after it, before the first status update, which is slow (~0.5 s) while the app closes its start box.
            % Full self-test T1: the first pulse came 0.57 s late. The pulse first, then the status)
            if syncOn
                step = syncStep(toc(t0), tEnd - toc(t0), step);
            end
            %
            if ui.abortRequested()
                error('fcxd:aborted', 'Session aborted by user');
            end
            if tn - lastHealth >= 1
                lastHealth = tn;
                checkCamera();
            end
            if tn - lastStatus >= 0.1
                lastStatus = tn;
                sendStatus(false);
            end
            % SV, November 16, 2026: I changed
            % if syncOn
            %     step = syncStep(toc(t0), tEnd - toc(t0), step);
            % end
            % to this:  (v1.6.5: moved up, before the status update; see above)
            %
            pause(step);
        end
    end

    function step = syncStep(tn, remaining, step)
        % TDT sync: D8 high for SYNC_W (first pulse SYNC_W1) every syncPer s.
        % Called from waitFor only; a pulse starts only if it can end before
        % this wait does, so it never delays an event's pin writes.
        if sync.high
            if tn >= sync.offAt
                A.write(A.PIN_SYNC, 0);
                syncLog.off(end+1, :) = clock;
                sync.high = false;
            else
                step = min(step, max(sync.offAt - tn, 0.001));
                return;
            end
        end
        if tn >= sync.next
            w = SYNC_W;
            if sync.n == 0, w = SYNC_W1; end
            if remaining >= w + 0.05
                c = clock;
                tw = tic;
                A.write(A.PIN_SYNC, 1);
                syncLog.write_s(end+1, 1) = toc(tw);
                syncLog.on(end+1, :) = c;
                sync.high = true;
                % off time counted from AFTER the write: tn can be stale (a timer
                % callback ran in between once, and the first pulse came out 0.39 s)
                sync.offAt = toc(t0) + w;
                sync.n = sync.n + 1;
                sync.next = max(sync.next + syncPer, tn + syncPer / 2);
                step = min(step, w);
            end
        else
            step = min(step, max(sync.next - tn, 0.001));
        end
    end

    function checkCamera()
        if ~P.run_PG || ~H.cam.Recording, return; end
        [acq, logged, err] = H.cam.counts();
        if ~isempty(err) && ~camWarned
            camWarned = true;
            R.warnings{end+1} = sprintf('Camera problem at %.0f s: %s', toc(t0), err);
        end
        if acq - logged > 500 && ~camWarned
            camWarned = true;
            R.warnings{end+1} = sprintf(['Video writing fell %d frames behind at %.0f s ' ...
                '(disk too slow?)'], acq - logged, toc(t0));
        end
    end

    % SV, November 13, 2026: I added
    function startStep(k, txt)
        % (v1.6.5) the app's "Starting the experiment" box: step k is going now
        startTxt = txt;
        try ui.startStep(k, txt); catch, end
        % SV, November 18, 2026: I added
        % (v1.6.8, Sam: a Cancel button in the loading window) stop between start steps, before the session clock
        if ui.abortRequested(), error('fcxd:aborted', 'Start cancelled by user'); end
        %
    end
    %

    function sendStatus(force)
        St = struct();
        St.phase    = phase;
        St.event    = evIdx;
        St.nEvents  = nEv;
        St.elapsed  = toc(t0);
        if ~clockStarted, St.elapsed = 0; end   % SV, November 13, 2026: I added (v1.6.5: 0:00 until everything starts together)
        St.estTotal = estTotal;
        St.frames   = 0;
        St.backlog  = 0;
        St.camError = '';
        if P.run_PG && H.cam.Recording
            [acq, logged, cerr] = H.cam.counts();
            St.frames = acq; St.backlog = acq - logged; St.camError = cerr;
        end
        St.rewards    = H.logger.Rewards;
        St.beamBreaks = H.logger.BeamBreaks;
        St.warnings   = R.warnings;
        St.force      = force;
        % for the live bar
        St.startClock = sessionClock;
        St.ts         = ts;
        St.pins       = struct('D3', A.get('D3'), 'D5', A.get('D5'), 'D4', A.get('D4'), ...
                               'D6', A.get('D6'), 'D7', A.get('D7'), 'D9', A.get('D9'));
        St.pumpOn     = H.logger.PumpOn;
        St.pokeOn     = H.logger.BeamBroken;
        St.pumpTimes  = H.logger.PumpTimes;
        St.pokeTimes  = H.logger.PokeTimes;
        St.plan       = plan;      % planned tone / shock windows (s from session start)
        try
            ui.status(St);
        catch
        end
    end

    function prepSound(name, csP)
        if strcmp(char(csP.name), 'Tone')
            y = FcxdAudio.makeTone(csP.tone_freq, cs_dur, Fs);
        else
            y = FcxdAudio.makeFM(csP.start_freq, csP.end_freq, csP.sweep_dur, cs_dur, Fs);
        end
        H.audio.prepare(name, y);
        wav = fullfile(dataDir, [name '.wav']);
        audiowrite(wav, max(min(y, 1), -1), Fs);
        R.wavFiles{end+1} = wav;
    end

    function pl = makePlan()
        % planned windows (seconds from the session clock start) + total length
        t = t_baseline;
        pl = struct('tone', zeros(0, 2), 'shock', zeros(0, 2), 'total', 0, 'iti', itiPlan);
        for k = 1:nEv
            c = xd(:, k);
            if c(1) ~= 1 && c(2) ~= 1 && c(3) ~= 1 && c(4) ~= 1
                dur = reward_dur;
            else
                dur = cs_dur;
            end
            if c(1) == 1 || c(2) == 1, pl.tone(end+1, :) = [t, t + dur]; end
            if c(3) == 1, pl.shock(end+1, :) = [t + dur - us_dur, t + dur]; end
            t = t + dur;
            if k < nEv, t = t + itiPlan(k); end
        end
        pl.total = t + t_post;
    end

    function d = estimateDuration() %#ok<DEFNU>
        d = t_baseline + t_post + max(nEv - 1, 0) * mean([min_trial_int, max_trial_int]);
        for k = 1:nEv
            c = xd(:, k);
            if c(1) ~= 1 && c(2) ~= 1 && c(3) ~= 1 && c(4) ~= 1
                d = d + reward_dur;
            else
                d = d + cs_dur;
            end
        end
    end

    function validate()
        if isempty(strtrim(exp_ID)) || any(ismember(exp_ID, '\/:*?"<>|'))
            error('fcxd:settings', 'Experiment ID is empty or has characters not allowed in file names.');
        end
        if ~isfolder(dataDir)
            error('fcxd:settings', 'Data folder does not exist: %s', dataDir);
        end
        if isempty(xd)
            error('fcxd:settings', 'No events. Add at least one event.');
        end
        for k = 1:size(xd, 2)
            if isequal(xd(:, k), [2; 2; 0; 0; 0])
                error('fcxd:settings', 'Event %d is empty.', k);
            end
        end
        if min_trial_int > max_trial_int || min_trial_int < 0 || ...
                min_trial_int ~= round(min_trial_int) || max_trial_int ~= round(max_trial_int)
            error('fcxd:settings', 'Inter-CS interval min/max must be whole seconds with min <= max.');
        end
        if cs_dur <= 0
            error('fcxd:settings', 'CS duration must be more than 0 s.');
        end
        if any(xd(3, :) == 1) && (us_dur <= 0 || us_dur > cs_dur)
            error('fcxd:settings', 'Shock duration must be more than 0 and no longer than the CS.');
        end
        if any(xd(5, :) == 1 & xd(1, :) == 2 & xd(3, :) == 0 & xd(4, :) == 0) && reward_dur <= 0
            error('fcxd:settings', 'Reward-only duration must be more than 0 s.');
        end
        for c = {csp_p, csm_p}
            p = c{1};
            if strcmp(char(p.name), 'Pulsed Light') && (p.flicker_freq <= 0 || p.light_dc <= 0 || p.light_dc >= 1)
                error('fcxd:settings', 'Pulsed light needs frequency > 0 and duty cycle between 0 and 1.');
            end
        end
        if P.doReward && isempty(P.rewardPort)
            error('fcxd:settings', 'Pick the reward Arduino COM port.');
        end
        % SV, November 11, 2026: I added
        if P.doReward && ~any(strcmp(rewardSchedule, FcxdRewardLogger.SCHEDULES))
            error('fcxd:settings', 'Unknown reward schedule "%s" (vi or every_poke).', rewardSchedule);
        end
        %
    end
end

% =====================================================================
% local functions
% =====================================================================
function tf = isTonal(p)
tf = any(strcmp(char(p.name), {'Tone', 'FM'}));
end

function p = csParams(name, P)
% Same structs as launch_fc_reward.m (csp_p / csm_p)
switch name
    case 'Tone1'
        p.tone_freq = P.tone_freq1;
        p.name = "Tone";
    case 'Tone2'
        p.tone_freq = P.tone_freq2;
        p.name = "Tone";
    case 'FM Sweep1'
        p.start_freq = P.start_freq1;
        p.end_freq = P.end_freq1;
        p.sweep_dur = P.sweep_dur;
        p.name = "FM";
    case 'FM Sweep2'
        p.start_freq = P.start_freq2;
        p.end_freq = P.end_freq2;
        p.sweep_dur = P.sweep_dur;
        p.name = "FM";
    case 'Light'
        p = [];
        p.name = 'Light';
    case 'Pulsed Light1'
        p.flicker_freq = P.flicker_freq1;
        p.light_dc = P.light_dc1;
        p.name = 'Pulsed Light';
    case 'Pulsed Light2'
        p.flicker_freq = P.flicker_freq2;
        p.light_dc = P.light_dc2;
        p.name = 'Pulsed Light';
    otherwise
        error('fcxd:settings', 'Unknown CS type: %s', name);
end
end

% SV, November 16, 2026: I added
function ts = fcxdTsOrder(ts)
% (v1.6.5) ts's fields in the old FCXD's order; any field FCXD didn't have stays, after them
want = {'csp_on', 'csp_off', 'csm_on', 'csm_off', 'us_on', 'us_off', 'laser_on', 'laser_off', ...
    'miniscope_on', 'miniscope_off', 'reward_on', 'reward_off', 'rewardArduino_on', 'camera_on', ...
    'rewardArduino_off', 'camera_off'};
f = fieldnames(ts)';
ord = [want(ismember(want, f)), f(~ismember(f, want))];
ts = orderfields(ts, ord);
end
%

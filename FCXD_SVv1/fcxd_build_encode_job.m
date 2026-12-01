function job = fcxd_build_encode_job(session, opt)
%FCXD_SVv1_BUILD_ENCODE_JOB  Build the ffmpeg job that turns one raw FCXD_SVv1 recording
%   into the same "_preprocessed.mp4" (640x480 video + event info bar) that
%   preprocess_pma_videos_SVv4.m makes.
%
%   The functions below are copied from preprocess_pma_videos_SVv4.m
%   (github.com/samvaillanc0urt/PMA_Analysis_MATLAB_Scripts, behavior\),
%   unchanged except where marked "FCXD_SVv1":
%     * processSession -> buildSessionJob: returns the ffmpeg arguments instead
%       of running ffmpeg. FCXD_SVv1 runs ffmpeg in the background at low priority
%       (fcxd_job.ps1), so the next session can start right away.
%     * loadRewardLog: reward-log times are measured from the start_ttl line.
%       The reward Arduino's clock starts when its serial port is opened, not
%       at start_ttl, so start_ttl is usually NOT 0 (Nov 9 2026 logs: 0 to
%       63490 ms). The original code assumed it was 0.
%     * The reward log and ts.rewardArduino_on are optional (reward Arduino off).
%
%   session fields: prefix, mat, txt ('' if none), avi, out
%   opt fields:     ffmpeg, ffprobe, resolution ('640x480'), codec, crf, preset
%   job fields:     args (cell; args{1} = ffmpeg.exe), tmpPath, outPath,
%                   progressPath, logPath, nFrames, filterScript, workDir

if ischar(session) && strcmp(session, '__loadRewardLog__')   % self-test hook
    job = loadRewardLog(opt.txt, opt.offset, 0);
    return;
end
if ischar(session) && strcmp(session, '__toVideoTime__')     % self-test hook
    job = toVideoTime(opt.ev, opt.log, opt.ft, opt.fps);
    return;
end
% SV, November 18, 2026: I added
if ischar(session) && strcmp(session, '__sleekFilter__')     % self-test hook (v1.6.8: the tone drain on a test clip)
    % SV, November 19, 2026: I changed
    % [f, in] = buildFilterScriptSleek(opt.ev, opt.log, opt.probe, layoutConfig(), opt.workDir, opt.prefix);
    % to this:  (v1.6.9: opt.rows = the ROI / freezing rows' data, for T30)
    rowsT = []; if isfield(opt, 'rows'), rowsT = opt.rows; end
    [f, in] = buildFilterScriptSleek(opt.ev, opt.log, opt.probe, layoutConfig(), opt.workDir, opt.prefix, rowsT);
    %
    job = struct('filter', f, 'inputs', {in});
    return;
end
%
if ~isfield(opt, 'limitSeconds'), opt.limitSeconds = 0; end
if ~isfield(opt, 'infoBarStyle'), opt.infoBarStyle = 'sleek'; end
if ~isfield(opt, 'beamBrokenState'), opt.beamBrokenState = 0; end
res = regexp(char(opt.resolution), '^(\d+)[xX](\d+)$', 'tokens', 'once');
if isempty(res)
    error('fcxd:badResolution', 'resolution must look like 640x480, got %s', char(opt.resolution));
end
opt.targetW = str2double(res{1});
opt.targetH = str2double(res{2});

cfg = layoutConfig();
sessionDir = fileparts(session.out);
if isfield(opt, 'workDir') && ~isempty(opt.workDir)
    workDir = opt.workDir;      % FCXD_SVv1: one work folder at the experiment root
else
    workDir = fullfile(sessionDir, '_preprocess_work');
end
if ~isfolder(workDir), mkdir(workDir); end
session.probe  = probeVideo(opt.ffprobe, session.avi);
session.frames = plannedFrames(session.probe, opt.limitSeconds);
job = buildSessionJob(session, opt, cfg, workDir);
job.workDir = workDir;
end


% ==========================================================================
% Copied from preprocess_pma_videos_SVv4.m (see header)
% ==========================================================================
function n = plannedFrames(probe, limitSeconds)
%PLANNEDFRAMES How many frames this encode will actually write.
n = probe.nbFrames;
if limitSeconds > 0
    n = min(n, round(limitSeconds * probe.fps));
end
end


function s = fmtDuration(sec)
if ~isfinite(sec) || sec < 0
    s = '?';
    return;
end
h = floor(sec / 3600);
m = floor(mod(sec, 3600) / 60);
if h > 0
    s = sprintf('%dh %02dm', h, m);
elseif m > 0
    s = sprintf('%dm %02ds', m, floor(mod(sec, 60)));
else
    s = sprintf('%ds', round(sec));
end
end


function cfg = layoutConfig()
cfg.archiveDirName = 'og_large_vids';
cfg.panelHeight    = 110;      % px, added above the frame, never overlapping it
cfg.toneColor      = [255 205 0];
cfg.shockColor     = [230 40 40];
cfg.timelineBg     = [55 55 55];
cfg.timelineTone   = [255 205 0];
cfg.timelineShock  = [230 40 40];
cfg.timelineReward = [60 210 90];    % green -- reward_delivery ticks
cfg.timelineBeam   = [60 170 255];   % blue  -- IR_beam_check ticks
cfg.playheadColor  = [255 255 255];
% SV, August 25, 2026: I added
% Shading for the stretch of a session that has no video, i.e. the camera
% stopped before the task did. Muted enough that event ticks stay readable
% on top of it.
cfg.timelineNoVideo = [95 30 30];
%
cfg.panelBg        = [18 18 18];
cfg.textColor      = 'white';
cfg.timelineY0     = 6;
cfg.timelineH      = 18;
cfg.eventTickW     = 1;   % green/blue event ticks -- deliberately hairline
cfg.playheadW      = 2;   % white playhead -- slightly thicker so it reads as the cursor
cfg.playheadH      = cfg.timelineH + 8;
cfg.fontFile       = 'C\:/Windows/Fonts/segoeui.ttf';  % ffmpeg-escaped drive colon
end


function outPath = testOutputPath(outPath, limitSeconds)
%TESTOUTPUTPATH Truncated test encodes get their own filename, so a
%   limitSeconds run can never leave a short clip where a full session's
%   output belongs (which skip-if-exists would then treat as finished work).
if limitSeconds <= 0
    return;
end
[d, n, e] = fileparts(outPath);
outPath = fullfile(d, sprintf('%s_TEST%ds%s', n, round(limitSeconds), e));
end


function dt = matVecToDt(vec)
%MATVECTODT [Y M D H Min S(fractional)] -> datetime.
vec = double(vec(:))';
dt = datetime(vec(1), vec(2), vec(3), vec(4), vec(5), vec(6));
end


function dts = toTimes(arr)
%TOTIMES Normalize a 'ts' field (empty, a single 6-vector, or an Nx6 array)
%   into a column of datetimes.
if isempty(arr)
    dts = NaT(0, 1);
    return;
end
if isvector(arr) && numel(arr) == 6
    arr = reshape(double(arr), 1, 6);
end
n = size(arr, 1);
dts = NaT(n, 1);
for i = 1:n
    dts(i) = matVecToDt(arr(i, :));
end
end


function iv = toIntervals(onArr, offArr)
%TOINTERVALS Pair up on/off timestamp lists into an Nx2 datetime array.
onD  = toTimes(onArr);
offD = toTimes(offArr);
n = min(numel(onD), numel(offD));
if n == 0
    iv = NaT(0, 2);
    return;
end
iv = [onD(1:n), offD(1:n)];
end


function ev = loadMatEvents(matPath)
%LOADMATEVENTS Read the task-timing .mat and express every event in seconds
%   relative to camera_on (which is treated as t=0 for the video).
d = load(matPath);
ts = d.ts;

cameraOn        = matVecToDt(ts.camera_on);
cameraOff       = matVecToDt(ts.camera_off);
if isfield(ts, 'rewardArduino_on') && ~isempty(ts.rewardArduino_on)   % FCXD_SVv1: reward Arduino may be off
    rewardArduinoOn = matVecToDt(ts.rewardArduino_on);
else
    rewardArduinoOn = cameraOn;
end

ev = struct();
ev.expId    = char(string(d.exp_ID));
ev.duration = seconds(cameraOff - cameraOn);
ev.csDur    = double(d.cs_dur);
ev.usDur    = double(d.us_dur);

ev.csPlus  = relIntervals(toIntervals(ts.csp_on,   ts.csp_off),   cameraOn);
ev.csMinus = relIntervals(toIntervals(ts.csm_on,   ts.csm_off),   cameraOn);
ev.shock   = relIntervals(toIntervals(ts.us_on,    ts.us_off),    cameraOn);
ev.laser   = relIntervals(toIntervals(ts.laser_on, ts.laser_off), cameraOn);

laserOn = toTimes(ts.laser_on);
if isempty(laserOn)
    ev.laserTriggers = zeros(0, 1);
else
    ev.laserTriggers = seconds(laserOn - cameraOn);
end

% Offset that puts the Arduino log's millisecond-relative times on the same
% "seconds since camera_on" axis as everything else.
ev.txtToCameraOffset = seconds(rewardArduinoOn - cameraOn);
end


function rel = relIntervals(iv, cameraOn)
if isempty(iv)
    rel = zeros(0, 2);
    return;
end
rel = [seconds(iv(:,1) - cameraOn), seconds(iv(:,2) - cameraOn)];
end


function ft = loadFrameTimes(matPath, nFrames)
%LOADFRAMETIMES FCXD_SVv1 1.1+: real time of every frame (s after camera_on)
%   from session_info.frame_times, or [] (older .mat, or counts disagree).
ft = [];
try
    d = load(matPath, 'session_info');
    si = d.session_info;
    if isfield(si, 'frame_times') && isfield(si, 'frame_times_complete') && ...
            si.frame_times_complete && numel(si.frame_times) == nFrames
        ft = double(si.frame_times(:));
    end
catch
end
end


% SV, November 12, 2026: I added
function on = loadSoundOn(matPath)
% FCXD_SVv1 1.5.6: false when the session's tones were silent
% (session_info.sound: tone sound off, or volume 0). True for older .mat files.
on = true;
try
    d = load(matPath, 'session_info');
    s = d.session_info.sound;
    if isfield(s, 'gain')
        on = s.gain > 0;
    elseif isfield(s, 'on')
        on = logical(s.on);
    end
catch
end
end
%


function [ev, log] = toVideoTime(ev, log, ft, fps)
%TOVIDEOTIME Seconds after camera_on -> seconds on the video's timeline
%   (frame k is shown at (k-1)/fps), through the real frame times ft.
f = @(x) reshape(interp1(ft, (0:numel(ft) - 1)' / fps, x(:), 'linear', 'extrap'), size(x));
ev.csPlus        = f(ev.csPlus);
ev.csMinus       = f(ev.csMinus);
ev.shock         = f(ev.shock);
ev.laser         = f(ev.laser);
ev.laserTriggers = f(ev.laserTriggers);
ev.duration      = f(ev.duration);
log.rewardDeliveries = f(log.rewardDeliveries);
log.beamBreaks       = f(log.beamBreaks);
log.rewardIntervals  = f(log.rewardIntervals);
log.pokeIntervals    = f(log.pokeIntervals);
end


function log = loadRewardLog(txtPath, txtToCameraOffset, brokenState)
%LOADREWARDLOG Parse the Arduino pin-transition log.
%   Returns rewardDeliveries (one time per state 0 -> state 1 reward_delivery
%   pair, i.e. one pump dispense) and beamBreaks (one time per IR_beam_check
%   transition to state 1), both in seconds since camera_on.
%   FCXD_SVv1 changes:
%   * times are measured from the start_ttl line (the moment the rig set the
%     reward-Arduino trigger high = ts.rewardArduino_on), not from the
%     Arduino's power-up. If the log does not start with start_ttl, the
%     original behaviour (time 0 = rewardArduino_on) is kept.
%   * also returns rewardIntervals (pump on -> off) and pokeIntervals (beam
%     broken -> restored; brokenState = the IR_beam_check state that means
%     "broken", 0 for reward_sketch / reward_every_poke) for the sleek bar.
if nargin < 3, brokenState = 0; end
pumpPending = [];
rewardTimes = [];
beamTimes   = [];
rewardIv    = zeros(0, 2);
pokeIv      = zeros(0, 2);
pokeOpen    = [];
lastT       = 0;
ttl0        = [];   % FCXD_SVv1: Arduino millis() at start_ttl

fid = fopen(txtPath, 'r');
if fid < 0
    error('preprocess_video:openTxt', 'Could not open %s', txtPath);
end
cleanup = onCleanup(@() fclose(fid));

while true
    line = fgetl(fid);
    if ~ischar(line)
        break;
    end
    line = strtrim(line);
    if isempty(line)
        continue;
    end
    rec = jsondecode(line);
    % FCXD_SVv1: was  tSec = txtToCameraOffset + double(rec.time) / 1000;
    if isempty(ttl0)
        if strcmp(rec.pin_name, 'start_ttl')
            ttl0 = double(rec.time);
        else
            ttl0 = 0;
        end
    end
    tSec = txtToCameraOffset + (double(rec.time) - ttl0) / 1000;
    lastT = tSec;

    switch rec.pin_name
        case 'reward_delivery'
            if rec.state == 0
                pumpPending = tSec;
            elseif rec.state == 1 && ~isempty(pumpPending)
                rewardTimes(end+1, 1) = pumpPending; %#ok<AGROW>
                rewardIv(end+1, :) = [pumpPending, tSec]; %#ok<AGROW>
                pumpPending = [];
            end
        case 'IR_beam_check'
            if rec.state == 1
                beamTimes(end+1, 1) = tSec; %#ok<AGROW>
            end
            if rec.state == brokenState
                if isempty(pokeOpen), pokeOpen = tSec; end
            elseif ~isempty(pokeOpen)
                pokeIv(end+1, :) = [pokeOpen, tSec]; %#ok<AGROW>
                pokeOpen = [];
            end
    end
end
if ~isempty(pumpPending), rewardIv(end+1, :) = [pumpPending, max(lastT, pumpPending + 0.6)]; end
if ~isempty(pokeOpen),    pokeIv(end+1, :)   = [pokeOpen, max(lastT, pokeOpen + 0.2)]; end

log = struct();
log.rewardDeliveries = rewardTimes;
log.beamBreaks       = beamTimes;
log.rewardIntervals  = rewardIv;
log.pokeIntervals    = pokeIv;
end


% ========================================================================
% ffprobe
% ========================================================================
function info = probeVideo(ffprobePath, videoPath)
cmd = sprintf('"%s" -v error -select_streams v:0 -show_entries stream=width,height,r_frame_rate,nb_frames,duration -of json "%s"', ...
    ffprobePath, videoPath);
[status, out] = system(cmd);
if status ~= 0
    error('preprocess_video:ffprobe', 'ffprobe failed on %s:\n%s', videoPath, out);
end
j = jsondecode(out);
st = j.streams(1);

parts = strsplit(st.r_frame_rate, '/');
fps = str2double(parts{1}) / str2double(parts{2});

info = struct();
info.width    = double(st.width);
info.height   = double(st.height);
info.fps      = fps;
info.nbFrames = str2double(num2str(st.nb_frames));
info.duration = str2double(num2str(st.duration));
end


% ========================================================================
% Icon rendering (drawn once, overlaid per frame)
% ========================================================================
function renderCircleIcon(path, sz, color, filled)
%RENDERCIRCLEICON Ring (empty) or filled disk, as an RGBA PNG.
ringWidth = 3;
pad = ringWidth;
cx = (pad + (sz - pad)) / 2;      % matches the Python/PIL bounding box
radius = (sz - 2*pad) / 2;

[X, Y] = meshgrid(0:sz-1, 0:sz-1);
dist = sqrt((X - cx).^2 + (Y - cx).^2);

if filled
    mask = dist <= radius;
    rgbColor = color;
else
    mask = (dist <= radius) & (dist >= radius - ringWidth);
    rgbColor = [150 150 150];     % grey outline when the event is not active
end

img = zeros(sz, sz, 3, 'uint8');
for c = 1:3
    ch = zeros(sz, sz, 'uint8');
    ch(mask) = rgbColor(c);
    img(:,:,c) = ch;
end
alpha = uint8(mask) * 255;
imwrite(img, path, 'Alpha', alpha);
end


function renderPlayheadBar(path, w, h, color)
img = zeros(h, w, 3, 'uint8');
for c = 1:3
    img(:,:,c) = color(c);
end
alpha = uint8(ones(h, w)) * 255;
imwrite(img, path, 'Alpha', alpha);
end


% ========================================================================
% Filter-graph construction
% ========================================================================
function s = hexColor(rgb)
s = sprintf('0x%02X%02X%02X', rgb(1), rgb(2), rgb(3));
end


function expr = buildEnableExpr(intervals)
%BUILDENABLEEXPR 'between(t\,a\,b)+...' -- '0' (never true) when empty.
if isempty(intervals)
    expr = '0';
    return;
end
parts = cell(1, size(intervals, 1));
for k = 1:size(intervals, 1)
    parts{k} = ['between(t\,' sprintf('%.3f', intervals(k,1)) ...
                '\,' sprintf('%.3f', intervals(k,2)) ')'];
end
expr = strjoin(parts, '+');
end


function expr = buildCumulativeCountExpr(times) %#ok<DEFNU>
%BUILDCUMULATIVECOUNTEXPR Number of `times` at or before the current t.
%
%   SV, August 25, 2026: NO LONGER CALLED -- superseded by appendCounterFilters.
%   Kept as a record of what was tried and ruled out, so the same dead end
%   isn't reached for again:
%     * v1 used a NESTED if() chain -- died at ~100 events (nesting depth).
%     * this FLAT sum fixed that, but still dies at ~286 events (4745 chars)
%       on ffmpeg's expression LENGTH limit.
%   Both failure modes are silent: ffmpeg drops the drawtext and still reports
%   a successful encode, so the counter simply vanishes from the panel.
%
%   Original note, kept for context:
%   Built as a FLAT sum of gte() terms (each is 1 once t passes that event),
%   deliberately NOT a nested if() chain: ffmpeg's expression parser fails on
%   deeply nested expressions -- with ~100 events it errors once per frame
%   ("...))))' is not valid") and silently drops the whole drawtext, so the
%   counter vanishes from the panel instead of failing loudly. A flat sum has
%   no nesting depth, so it scales to any number of events.
if isempty(times)
    expr = '0';
    return;
end
t = sort(times(:));
parts = cell(1, numel(t));
for k = 1:numel(t)
    parts{k} = ['gte(t\,' sprintf('%.3f', t(k)) ')'];
end
expr = strjoin(parts, '+');
end


function expr = fmtTimeExpr(duration, remaining)
%FMTTIMEEXPR Elapsed uses drawtext's built-in %{pts:hms}. Remaining has no
%   built-in countdown form, so it is built by hand as MM:SS from an eif
%   expression (same technique as the event counters).
if ~remaining
    expr = '%{pts\:hms}';
    return;
end
rem  = ['max(0\,' sprintf('%.3f', duration) '-t)'];
mins = ['floor((' rem ')/60)'];
secs = ['floor(mod(' rem '\,60))'];
expr = ['%{eif\:' mins '\:d\:2}\:%{eif\:' secs '\:d\:2}'];
end


function [filterStr, inputs] = buildFilterScript(ev, log, probe, cfg, iconPaths)
%BUILDFILTERSCRIPT Returns the filter_complex text and the ordered list of
%   extra -i inputs it references.
w = probe.width;
h = probe.height;
pw = w;                        % panel width == final frame width
duration = ev.duration;
% SV, August 25, 2026: I added
% Length of the actual video file, which is NOT always the session length --
% on 2 of 18 sessions the camera stopped minutes before the task did. The
% timeline still spans the whole session (so un-filmed trials remain visible),
% but the countdown timer must use this or it never reaches zero.
videoDuration = probe.duration;
%
panelHeight = cfg.panelHeight;

toneWindows  = [ev.csPlus; ev.csMinus];
shockWindows = ev.shock;
rewardTimes  = log.rewardDeliveries;
beamTimes    = log.beamBreaks;

iconSize = floor(panelHeight * 0.42);
iconY    = floor(panelHeight * 0.42);
toneX    = floor(pw * 0.04);
shockX   = floor(pw * 0.20);

timelineY0 = cfg.timelineY0;
timelineH  = cfg.timelineH;
timelineX0 = 8;
timelineW  = pw - 16;

% Fixed input order/index for every extra (icon/bar) input stream, decided up
% front so the timeline and icon sections agree on numbering. Input 0 is the
% source video.
iconKeys = {'tone_off', 'tone_on', 'shock_off', 'shock_on', 'playhead'};
iconIdx = containers.Map(iconKeys, num2cell(1:numel(iconKeys)));

tpos = @(t) timelineX0 + (max(0, min(t, duration)) / duration) * timelineW;

lines = {};
% base panel: pad the (already-scaled) video with a black strip on top
lines{end+1} = sprintf('[0:v]pad=w=%d:h=%d:x=0:y=%d:color=%s[padded]', ...
    pw, h + panelHeight, panelHeight, hexColor(cfg.panelBg));

cur = 'padded';

% --- timeline background bar ---
lines{end+1} = sprintf('[%s]drawbox=x=%d:y=%d:w=%d:h=%d:color=%s@1:t=fill[tl0]', ...
    cur, timelineX0, timelineY0, timelineW, timelineH, hexColor(cfg.timelineBg));
cur = 'tl0';
step = 0;

% SV, August 25, 2026: I added
% If the camera stopped before the task did, shade the un-filmed tail red so
% the missing footage is visible rather than implied by a stalled playhead.
% Drawn immediately after the background bar so event ticks land on top.
noVideoFrom = videoDuration;
if duration - noVideoFrom > 2      % 2s tolerance: normal offset is <1s
    xNo = tpos(noVideoFrom);
    wNo = (timelineX0 + timelineW) - xNo;
    if wNo >= 1
        step = step + 1;
        lines{end+1} = sprintf('[%s]drawbox=x=%.1f:y=%d:w=%.1f:h=%d:color=%s@1:t=fill[tl%d]', ...
            cur, xNo, timelineY0, wNo, timelineH, hexColor(cfg.timelineNoVideo), step); %#ok<AGROW>
        cur = sprintf('tl%d', step);
    end
end
%

for k = 1:size(toneWindows, 1)
    x0 = tpos(toneWindows(k,1));
    x1 = tpos(toneWindows(k,2));
    step = step + 1;
    lines{end+1} = sprintf('[%s]drawbox=x=%.1f:y=%d:w=%.1f:h=%d:color=%s@1:t=fill[tl%d]', ...
        cur, x0, timelineY0, max(2.0, x1 - x0), timelineH, hexColor(cfg.timelineTone), step); %#ok<AGROW>
    cur = sprintf('tl%d', step);
end

for k = 1:size(shockWindows, 1)
    x0 = tpos(shockWindows(k,1));
    x1 = tpos(shockWindows(k,2));
    step = step + 1;
    lines{end+1} = sprintf('[%s]drawbox=x=%.1f:y=%d:w=%.1f:h=%d:color=%s@1:t=fill[tl%d]', ...
        cur, x0, timelineY0, max(2.0, x1 - x0), timelineH, hexColor(cfg.timelineShock), step); %#ok<AGROW>
    cur = sprintf('tl%d', step);
end

for k = 1:numel(rewardTimes)
    step = step + 1;
    lines{end+1} = sprintf('[%s]drawbox=x=%.1f:y=%d:w=%d:h=%d:color=%s@1:t=fill[tl%d]', ...
        cur, tpos(rewardTimes(k)), timelineY0, cfg.eventTickW, timelineH, ...
        hexColor(cfg.timelineReward), step); %#ok<AGROW>
    cur = sprintf('tl%d', step);
end

for k = 1:numel(beamTimes)
    step = step + 1;
    lines{end+1} = sprintf('[%s]drawbox=x=%.1f:y=%d:w=%d:h=%d:color=%s@1:t=fill[tl%d]', ...
        cur, tpos(beamTimes(k)), timelineY0, cfg.eventTickW, timelineH, ...
        hexColor(cfg.timelineBeam), step); %#ok<AGROW>
    cur = sprintf('tl%d', step);
end

% Moving playhead. NOTE: drawbox's x/y expressions do NOT actually vary with
% `t` in this ffmpeg build (8.1.1-essentials) -- confirmed by direct testing:
% identical output at t=0/1/2s, even on a synthetic source, and no error is
% raised. overlay's x/y expressions DO evaluate correctly per frame, so the
% playhead is a small pre-rendered bar overlaid with a dynamic x.
phY0 = timelineY0 - floor((cfg.playheadH - timelineH) / 2);
step = step + 1;
lines{end+1} = ['[' cur '][' num2str(iconIdx('playhead')) ':v]overlay=x=''' ...
    num2str(timelineX0) '+(t/' sprintf('%.6f', duration) ')*' num2str(timelineW) ...
    '-' sprintf('%.1f', cfg.playheadW / 2) ''':y=' num2str(phY0) ...
    ':shortest=1[tl' num2str(step) ']'];
cur = sprintf('tl%d', step);

% --- tone / shock icons: off-icon always, on-icon gated by enable ---
inputs = cell(1, numel(iconKeys));
for k = 1:numel(iconKeys)
    inputs{k} = iconPaths.(iconKeys{k});
end

xPositions = containers.Map( ...
    {'tone_off','tone_on','shock_off','shock_on'}, ...
    {toneX, toneX, shockX, shockX});
enableFor = containers.Map( ...
    {'tone_on','shock_on'}, ...
    {buildEnableExpr(toneWindows), buildEnableExpr(shockWindows)});

for k = 1:4
    key = iconKeys{k};
    step = step + 1;
    if isKey(enableFor, key)
        enClause = [':enable=''' enableFor(key) ''''];
    else
        enClause = '';
    end
    lines{end+1} = ['[' cur '][' num2str(iconIdx(key)) ':v]overlay=x=' ...
        num2str(xPositions(key)) ':y=' num2str(iconY) ':shortest=1' ...
        enClause '[ic' num2str(step) ']']; %#ok<AGROW>
    cur = sprintf('ic%d', step);
end

% --- text: labels, counters, timers ---
textYLabel = iconY + iconSize + 4;
% SV, August 25, 2026: I changed
% beamExpr   = buildCumulativeCountExpr(beamTimes);
% rewardExpr = buildCumulativeCountExpr(rewardTimes);
% to this:
% (nothing here now -- the counters are built as filter chains further down.
% See appendCounterFilters for why the single-expression form was dropped.)
%

% {x, y, text, fontsize}
dt = {
    toneX - 6,           textYLabel, '''TONE''',  16
    shockX - 8,          textYLabel, '''SHOCK''', 16
% SV, August 25, 2026: I changed
%     floor(pw * 0.35),    iconY - 4,  ['''Beam Break\: %{eif\:' beamExpr '\:d}'''],      16
%     floor(pw * 0.35),    iconY + 24, ['''Reward Delivery\: %{eif\:' rewardExpr '\:d}'''], 16
% to this:
% (moved out of this table into appendCounterFilters below -- a single
% expression hits a hard length limit in ffmpeg once a session has a few
% hundred events)
%
    floor(pw * 0.72),    iconY - 4,  ['''Elapsed ' fmtTimeExpr(duration, false) ''''],  18
% SV, August 25, 2026: I changed
%     floor(pw * 0.72),    iconY + 24, ['''Remain  ' fmtTimeExpr(duration, true)  ''''],  18
% to this:
% (counts down the VIDEO, not the session -- otherwise a truncated recording
% leaves the timer stuck minutes above zero)
    floor(pw * 0.72),    iconY + 24, ['''Remain  ' fmtTimeExpr(videoDuration, true)  ''''],  18
%
    };

for k = 1:size(dt, 1)
    step = step + 1;
    lines{end+1} = ['[' cur ']drawtext=fontfile=''' cfg.fontFile ''':text=' dt{k,3} ...
        ':x=' num2str(dt{k,1}) ':y=' num2str(dt{k,2}) ...
        ':fontsize=' num2str(dt{k,4}) ':fontcolor=' cfg.textColor ...
        '[dt' num2str(step) ']']; %#ok<AGROW>
    cur = sprintf('dt%d', step);
end

% SV, August 25, 2026: I added
% Counters are drawn as one small drawtext per value, gated by a time range,
% rather than one drawtext with a giant expression. See appendCounterFilters.
[lines, cur, step] = appendCounterFilters(lines, cur, step, beamTimes, ...
    'Beam Break', floor(pw * 0.35), iconY - 4, 16, cfg.fontFile, cfg.textColor);
[lines, cur, step] = appendCounterFilters(lines, cur, step, rewardTimes, ...
    'Reward Delivery', floor(pw * 0.35), iconY + 24, 16, cfg.fontFile, cfg.textColor);
%

lines{end+1} = ['[' cur ']null[vout]'];

filterStr = strjoin(lines, [';' newline]);
end


% SV, August 25, 2026: I added appendCounterFilters.
function [lines, cur, step] = appendCounterFilters(lines, cur, step, times, ...
                                                   label, x, y, fontSize, font, textColor)
%APPENDCOUNTERFILTERS Running "<label>: N" counter, as one drawtext per value.
%
%   WHY NOT ONE drawtext WITH AN EXPRESSION:
%   ffmpeg's text-expansion expressions have two separate hard limits, and a
%   running count trips both as sessions get busier:
%     * nesting depth -- a nested if() chain fails at roughly 100 events
%       ("...))))' is not valid", once per frame)
%     * total length  -- a flat sum of gte() terms fails too; 286 events makes
%       a 4745-character expression, which ffmpeg also rejects
%   In both cases ffmpeg drops the whole drawtext SILENTLY (the encode still
%   reports success) so the counter just vanishes from the panel.
%
%   Instead: emit one short drawtext per distinct count value, each enabled
%   only for the interval where that value applies. Every expression stays
%   ~30 characters no matter how many events there are, so this scales to any
%   session. Costs one filter per event, which is cheap since only one is
%   ever enabled at a time.

n = numel(times);
t = sort(times(:));

    function addOne(value, enableExpr)
        step = step + 1;
        s = ['[' cur ']drawtext=fontfile=''' font ''':text=''' label '\: ' ...
             num2str(value) '''' ...
             ':x=' num2str(x) ':y=' num2str(y) ...
             ':fontsize=' num2str(fontSize) ':fontcolor=' textColor];
        if ~isempty(enableExpr)
            s = [s ':enable=''' enableExpr ''''];
        end
        s = [s '[ct' num2str(step) ']'];
        lines{end+1} = s;
        cur = ['ct' num2str(step)];
    end

if n == 0
    addOne(0, '');       % always-on zero
    return;
end

% 0 before the first event
addOne(0, ['lt(t\,' sprintf('%.3f', t(1)) ')']);

% k between event k and event k+1  (multiplication acts as logical AND)
for k = 1:n-1
    addOne(k, ['gte(t\,' sprintf('%.3f', t(k)) ')*lt(t\,' sprintf('%.3f', t(k+1)) ')']);
end

% final value from the last event onwards
addOne(n, ['gte(t\,' sprintf('%.3f', t(n)) ')']);
end
%


function job = buildSessionJob(session, opt, cfg, workDir)
prefix = session.prefix;

ev  = loadMatEvents(session.mat);
if isempty(session.txt)   % FCXD_SVv1: no reward log when the reward Arduino was not used
    log = struct('rewardDeliveries', zeros(0,1), 'beamBreaks', zeros(0,1), ...
        'rewardIntervals', zeros(0,2), 'pokeIntervals', zeros(0,2));
else
    log = loadRewardLog(session.txt, ev.txtToCameraOffset, opt.beamBrokenState);
end

% SV, August 25, 2026: I changed
% probe = probeVideo(opt.ffprobe, session.avi);
% to this:
% (planning already probed every file to build the estimate -- reuse that
% instead of paying for a second probe per session)
% Probed once during planning; re-probe only if called without that.
if isfield(session, 'probe') && ~isempty(session.probe)
    probe = session.probe;
else
    probe = probeVideo(opt.ffprobe, session.avi);
end
if isfield(session, 'frames') && ~isempty(session.frames)
    nFrames = session.frames;
else
    nFrames = plannedFrames(probe, opt.limitSeconds);
end

% FCXD_SVv1 1.1: put every event on the video's own timeline through the
% real frame times. The camera runs ~49.973 fps but the file says 50, so
% events drawn at "seconds since camera_on" lag the picture by up to ~0.7 s.
ft = loadFrameTimes(session.mat, probe.nbFrames);
if ~isempty(ft)
    [ev, log] = toVideoTime(ev, log, ft, probe.fps);
end

% SV, August 25, 2026: I changed
% fprintf('=== %s ===\n', prefix);
% fprintf('  video: %dx%d @ %.2ffps, %d frames, %.1fs\n', ...
%     probe.width, probe.height, probe.fps, probe.nbFrames, probe.duration);
% fprintf('  mat duration: %.1fs (diff vs video: %+.2fs)\n', ...
%     ev.duration, ev.duration - probe.duration);
% fprintf('  tone trials: %d, shock: %d, beam breaks: %d, reward deliveries: %d\n', ...
%     size(ev.csPlus,1) + size(ev.csMinus,1), size(ev.shock,1), ...
%     numel(log.beamBreaks), numel(log.rewardDeliveries));
% to this:
% One compact line per session instead of the old multi-line dump.
fprintf('%dx%d %gfps | tone %d, shock %d, beam %d, reward %d | sync %+.2fs\n', ...
    probe.width, probe.height, probe.fps, ...
    size(ev.csPlus,1) + size(ev.csMinus,1), size(ev.shock,1), ...
    numel(log.beamBreaks), numel(log.rewardDeliveries), ...
    ev.duration - probe.duration);
%

% SV, August 25, 2026: I added
% Flag sessions where the camera stopped before the task did -- the tail of
% the behavior has no footage at all, which is easy to miss otherwise.
missingSec = ev.duration - probe.duration;
if missingSec > 2
    fprintf(2, ['    *** WARNING: video is %s SHORTER than the session. ***\n' ...
                '    The last %s of behavior was never filmed; that stretch is\n' ...
                '    shaded red on the timeline.\n'], ...
        fmtDuration(missingSec), fmtDuration(missingSec));
end
%

iconSize = floor(cfg.panelHeight * 0.42);
iconPaths = struct();
iconPaths.tone_off  = fullfile(workDir, 'tone_off.png');
iconPaths.tone_on   = fullfile(workDir, 'tone_on.png');
iconPaths.shock_off = fullfile(workDir, 'shock_off.png');
iconPaths.shock_on  = fullfile(workDir, 'shock_on.png');
iconPaths.playhead  = fullfile(workDir, 'playhead.png');

renderCircleIcon(iconPaths.tone_off,  iconSize, cfg.toneColor,  false);
renderCircleIcon(iconPaths.tone_on,   iconSize, cfg.toneColor,  true);
renderCircleIcon(iconPaths.shock_off, iconSize, cfg.shockColor, false);
renderCircleIcon(iconPaths.shock_on,  iconSize, cfg.shockColor, true);
renderPlayheadBar(iconPaths.playhead, cfg.playheadW, cfg.playheadH, cfg.playheadColor);

scaledProbe = probe;
scaledProbe.width  = opt.targetW;
scaledProbe.height = opt.targetH;

% SV, November 12, 2026: I added
% v1.5.6: tones played silently (sound off / volume 0) -> sleek bar shows
% hollow tones and a "SILENT" outline pill (Sam's pick M2)
ev.soundOff = ~loadSoundOn(session.mat);
%
% FCXD_SVv1: 'sleek' info bar (default) or the original 'classic' one
% SV, November 12, 2026: I changed
% if strcmpi(opt.infoBarStyle, 'classic')
%     [filterBody, iconInputs] = buildFilterScript(ev, log, scaledProbe, cfg, iconPaths);
% else
%     [filterBody, iconInputs] = buildFilterScriptSleek(ev, log, scaledProbe, cfg, workDir, prefix);
% end
% fullFilter =['[0:v]scale=' num2str(opt.targetW) ':' num2str(opt.targetH) '[scaled];' ...
%     strrep(filterBody, '[0:v]pad', '[scaled]pad')];
% to this:
% (v1.5.5: 'none' = "Camera only", the scaled video without an info bar)
% SV, November 19, 2026: I added
% (v1.6.9: the live tracking numbers are worked out first: the sleek top bar now draws their PLAT / REW and FREEZING
% rows under the timeline (Sam's one timeline design, as the live bar); the bottom bar keeps only the tiles then)
V = struct('ok', false);
% (v1.6.9, Sam: Retrieval has no shocks; the shocks-avoided tile counts the last 2 s of each tone instead. These windows
% feed only the count: ev.shock stays empty, so no SHOCK pill and no shock mark on the timeline)
ev.shockPretend = isempty(ev.shock) && FcxdLiveTracker.pretendShocks(ev.expId);
ev.shockAvoid = zeros(0, 2);
% SV, November 26, 2026: I changed
% if ev.shockPretend, ev.shockAvoid = FcxdLiveTracker.pretendWindows(ev.csPlus, ev.usDur); end
% to this:  (v1.7.4: counted from the tone's start, as the shock is in training; ts.csp_off is logged late)
if ev.shockPretend, ev.shockAvoid = FcxdLiveTracker.pretendWindows(ev.csPlus, ev.usDur, ev.csDur); end
%
if isfield(opt, 'statsBar') && isequal(logical(opt.statsBar), true) && isfield(opt, 'liveMat') && ~isempty(opt.liveMat)
    try
        roiColors = [];
        if isfield(opt, 'roiColors'), roiColors = opt.roiColors; end
        V = fcxd_stats_bar('compute', opt.liveMat, session.mat, ev, probe.fps, probe.duration, roiColors);
    catch e
        V = struct('ok', false);
        fprintf(2, '    Live tracking rows and bar left out of the video: %s\n', e.message);
    end
end
sleekRows = ~any(strcmpi(opt.infoBarStyle, {'none', 'classic'}));   % the rows are in the top bar (not the bottom bar)
%
if strcmpi(opt.infoBarStyle, 'none')
    iconInputs = {};
    fullFilter = ['[0:v]scale=' num2str(opt.targetW) ':' num2str(opt.targetH) '[vout]'];
else
    if strcmpi(opt.infoBarStyle, 'classic')
        [filterBody, iconInputs] = buildFilterScript(ev, log, scaledProbe, cfg, iconPaths);
    else
        % SV, November 19, 2026: I changed
        % [filterBody, iconInputs] = buildFilterScriptSleek(ev, log, scaledProbe, cfg, workDir, prefix);
        % to this:
        [filterBody, iconInputs] = buildFilterScriptSleek(ev, log, scaledProbe, cfg, workDir, prefix, V);
        %
    end
    fullFilter =['[0:v]scale=' num2str(opt.targetW) ':' num2str(opt.targetH) '[scaled];' ...
        strrep(filterBody, '[0:v]pad', '[scaled]pad')];
end
%
% SV, November 13, 2026: I added
% (v1.6.4, Sam: "if quicktrack is active, the bar of stats at the bottom of the video should also be
% included in the compressed video. so we have 2 info bars, one at top and one at bottom"; pick A+C,
% "Same file") the live tracking numbers in a 108-px bar UNDER the picture, when the session was
% tracked live and the Video jobs box is ticked. If anything about it fails, the video is made without it.
statsBar = false;
% SV, November 19, 2026: I changed
% if isfield(opt, 'statsBar') && isequal(logical(opt.statsBar), true) && isfield(opt, 'liveMat') && ~isempty(opt.liveMat)
%     try
%         roiColors = [];
%         if isfield(opt, 'roiColors'), roiColors = opt.roiColors; end
%         V = fcxd_stats_bar('compute', opt.liveMat, session.mat, ev, probe.fps, probe.duration, roiColors);
%         if V.ok
% to this:  (v1.6.9: V is worked out above; with the sleek top bar the bottom bar has no timelines, see sleekRows)
if V.ok
    try
        if V.ok
            %
            switch lower(opt.infoBarStyle)
                case 'none',    topH = 0;
                case 'classic', topH = cfg.panelHeight;
                otherwise,      topH = sleekLayout(opt.targetW).H;
            end
            y0 = opt.targetH + topH;
            Cp = fcxd_palette();
            % SV, November 19, 2026: I changed
            % sl = {regexprep(fullFilter, '\[vout\]$', '[top]'), ...
            %     sprintf('[top]pad=w=%d:h=%d:x=0:y=0:color=%s[sb0]', opt.targetW, ...
            %     y0 + fcxd_stats_bar('height'), hexColor(Cp.bg))};
            % [sl, cur, ~, iconInputs] = fcxd_stats_bar('filter', sl, 'sb0', 0, iconInputs, V, ...
            %     opt.targetW, y0, max(ev.duration, 1), workDir, prefix);
            % to this:  (v1.6.9: strips = ~sleekRows, the bottom bar's PLAT / REW + FREEZING timelines)
            sl = {regexprep(fullFilter, '\[vout\]$', '[top]'), ...
                sprintf('[top]pad=w=%d:h=%d:x=0:y=0:color=%s[sb0]', opt.targetW, ...
                y0 + fcxd_stats_bar('height', ~sleekRows), hexColor(Cp.bg))};
            [sl, cur, ~, iconInputs] = fcxd_stats_bar('filter', sl, 'sb0', 0, iconInputs, V, ...
                opt.targetW, y0, max(ev.duration, 1), workDir, prefix, ~sleekRows);
            %
            sl{end+1} = ['[' cur ']null[vout]'];
            fullFilter = strjoin(sl, [';' newline]);
            statsBar = true;
        end
    catch e
        fprintf(2, '    Stats bar left out of the video: %s\n', e.message);
    end
end
%
% SV, November 18, 2026: I added
% (v1.6.8) the bars' heights and the frame's width in the .mp4, for the QuickTrack map's info bars (fcxd_start_encode)
switch lower(opt.infoBarStyle)
    case 'none',    barTopH = 0;
    case 'classic', barTopH = cfg.panelHeight;
    otherwise,      barTopH = sleekLayout(opt.targetW).H;
end
%

filterScriptPath = fullfile(workDir, [prefix '_filter.txt']);
fid = fopen(filterScriptPath, 'w');
if fid < 0
    error('preprocess_video:writeFilter', 'Could not write %s', filterScriptPath);
end
fprintf(fid, '%s', fullFilter);
fclose(fid);

outPath = testOutputPath(session.out, opt.limitSeconds);
outDir = fileparts(outPath);
if ~isfolder(outDir)
    mkdir(outDir);
end
% Encode to a temp name first, so an interrupted run never leaves a truncated
% file that the next run would mistake for finished work.
[od, on_, oe] = fileparts(outPath);
tmpPath = fullfile(od, [on_ '.partial' oe]);

progressPath  = fullfile(workDir, [prefix '_progress.txt']);
ffmpegLogPath = fullfile(workDir, [prefix '_ffmpeg.log']);

% SV, August 25, 2026: I changed
% cmd = ['"' opt.ffmpeg '" -y'];
% if opt.limitSeconds > 0
%     cmd = [cmd ' -t ' sprintf('%g', opt.limitSeconds)];
% end
% cmd = [cmd ' -i "' session.avi '"'];
% for k = 1:numel(iconInputs)
%     cmd = [cmd ' -loop 1 -i "' iconInputs{k} '"']; %#ok<AGROW>
% end
% cmd = [cmd ' -/filter_complex "' filterScriptPath '"' ...
%     ' -map "[vout]"' ...
%     ' -c:v ' opt.codec ...
%     ' -crf ' num2str(opt.crf) ...
%     ' -preset ' opt.preset ...
%     ' -pix_fmt yuv420p' ...
%     ' -shortest' ...
%     ' "' tmpPath '"'];
%
% [~, outName, outExt] = fileparts(outPath);
% fprintf('  encoding -> %s\n', [outName outExt]);
% status = system(cmd);
% to this:
% (system() blocks and prints a per-frame line to the Command Window. The
% token list below feeds a non-blocking process instead, with -progress going
% to a file so a progress bar can be driven from it -- see
% runFfmpegWithProgress. Tokens also remove all path-quoting concerns.)
% Build the argument list as separate tokens. Passing these straight to the
% process (rather than one shell string) means paths with spaces need no
% quoting at all.
args = {opt.ffmpeg, '-y', '-nostdin', ...
        '-loglevel', 'error', '-nostats', ...
        '-progress', progressPath};
if opt.limitSeconds > 0
    args = [args, {'-t', sprintf('%g', opt.limitSeconds)}];
end
args = [args, {'-i', session.avi}];
for k = 1:numel(iconInputs)
    args = [args, {'-loop', '1', '-i', iconInputs{k}}]; %#ok<AGROW>
end
args = [args, { ...
    '-/filter_complex', filterScriptPath, ...
    '-map', '[vout]', ...
    '-c:v', opt.codec, ...
    '-crf', num2str(opt.crf), ...
    '-preset', opt.preset, ...
    '-pix_fmt', 'yuv420p', ...
    '-shortest', ...
    tmpPath}];

% FCXD_SVv1: was  status = runFfmpegWithProgress(args, ...)  followed by error
% handling and the final rename. FCXD_SVv1 runs ffmpeg in the background instead
% (fcxd_job.ps1), which also renames the .partial file and checks the frame
% count.
% SV, November 16, 2026: I added
% (v1.6.6, Sam: "... or maybe in the metadata somewhere. or both") the Experiment ID in the .mp4's title and comment.
% The Re-ID tool rewrites these without re-encoding.
if isfield(ev, 'expId') && ~isempty(strtrim(char(string(ev.expId))))
    idMeta = strtrim(char(string(ev.expId)));
    args = [args(1:end-1), {'-metadata', ['title=' idMeta], ...
        '-metadata', ['comment=FCXD_SVv1 Experiment ID: ' idMeta]}, args(end)];
end
%
job = struct();
job.args         = args;
job.tmpPath      = tmpPath;
job.outPath      = outPath;
job.progressPath = progressPath;
job.logPath      = ffmpegLogPath;
job.nFrames      = nFrames;
job.filterScript = filterScriptPath;
% SV, November 12, 2026: I added  (v1.5.7: for the "Compressing video ..." message)
job.silentTones  = isfield(ev, 'soundOff') && ev.soundOff;
%
job.statsBar     = statsBar;   % SV, November 13, 2026: I added (v1.6.4: the bottom stats bar is in)
% SV, November 18, 2026: I added  (v1.6.8: for the QuickTrack map's info bars)
job.topH         = barTopH;
% SV, November 19, 2026: I changed
% job.botH         = statsBar * fcxd_stats_bar('height');
% job.stripH       = statsBar * fcxd_stats_bar('stripHeight');   % (the bottom bar's timelines: the map puts them on top)
% to this:  (v1.6.9: with the sleek top bar the timelines are in it, the bottom bar is the tiles only)
job.botH         = statsBar * fcxd_stats_bar('height', ~sleekRows);
job.stripH       = statsBar * ~sleekRows * fcxd_stats_bar('stripHeight');
%
job.frameW       = opt.targetW;
%
end
function f = readProgressFrame(progressPath)
%READPROGRESSFRAME Last 'frame=N' value ffmpeg has written, or 0.
%   ffmpeg appends a block of key=value lines every second; only the most
%   recent frame= matters.
f = 0;
if ~isfile(progressPath)
    return;
end
try
    txt = fileread(progressPath);
catch
    return;   % ffmpeg was mid-write; try again next tick
end
tok = regexp(txt, 'frame=(\d+)', 'tokens');
if ~isempty(tok)
    f = str2double(tok{end}{1});
end
end



% ==========================================================================
% FCXD_SVv1: sleek info bar
% ==========================================================================
% SV, November 19, 2026: I changed
% function [filterStr, inputs] = buildFilterScriptSleek(ev, log, probe, cfg, workDir, prefix)
% to this:  (v1.6.9: rows = the stats bar's V (fcxd_stats_bar compute) for the PLAT / REW and FREEZING rows under the
% timeline, or [] when the session has no live track)
function [filterStr, inputs] = buildFilterScriptSleek(ev, log, probe, cfg, workDir, prefix, rows)
if nargin < 7, rows = []; end
%
%BUILDFILTERSCRIPTSLEEK  FCXD_SVv1 info bar (style "A2", chosen by the user):
%   a 76-px flat dark band above the video (the classic bar was 110 px, so
%   the video sits 34 px higher than in older .mp4s):
%     * thin timeline: tone (amber) and shock (red) on the track, pump
%       (green) ticks above, pokes (blue) ticks below, white playhead,
%       dim red where there is no video
%     * pills TONE / SHOCK / POKE / PUMP that light up while it is happening
%     * TRIAL / POKES / PUMPS / TIME read-outs
C  = fcxd_palette();
W  = probe.width;
Hv = probe.height;
% SV, November 16, 2026: I changed
% L  = sleekLayout(W);
% to this:  (v1.6.6: the Experiment ID under the pills)
idText = '';
if isfield(ev, 'expId'), idText = strtrim(char(string(ev.expId))); end
L  = sleekLayout(W, idText);
%
Hp = L.H;
D  = max(ev.duration, 1);
Dv = probe.duration;

toneIv  = [ev.csPlus; ev.csMinus];
if ~isempty(toneIv), toneIv = sortrows(toneIv); end
shockIv = ev.shock;
pumpIv  = log.rewardIntervals;
pokeIv  = log.pokeIntervals;

% SV, November 12, 2026: I changed
% pPanel = fullfile(workDir, [prefix '_sleek_panel.png']);
% renderSleekPanel(pPanel, W, Hp, D, Dv, toneIv, shockIv, pumpIv, pokeIv, L, C);
% keys = {'tone', 'shock', 'poke', 'pump'};
% names = {'TONE', 'SHOCK', 'POKE', 'PUMP'};
% ivs = {toneIv, shockIv, pokeIv, pumpIv};
% pills = cell(1, 4);
% for k = 1:4
%     pills{k} = fullfile(workDir, ['sleek_pill_' keys{k} '.png']);
%     renderPill(pills{k}, L.pillW, L.pillH, C.(keys{k}));
% end
% to this:
% (v1.5.6: silent tones = hollow on the timeline + "SILENT" outline pill, M2)
silent = isfield(ev, 'soundOff') && ev.soundOff;
pPanel = fullfile(workDir, [prefix '_sleek_panel.png']);
% SV, November 19, 2026: I changed
% renderSleekPanel(pPanel, W, Hp, D, Dv, toneIv, shockIv, pumpIv, pokeIv, L, C, silent);
% to this:  (v1.6.9: + the PLAT / REW and FREEZING rows)
hasRows = isstruct(rows) && isfield(rows, 'ok') && rows.ok;
if ~hasRows, rows = []; end
renderSleekPanel(pPanel, W, Hp, D, Dv, toneIv, shockIv, pumpIv, pokeIv, L, C, silent, rows);
%
keys = {'tone', 'shock', 'poke', 'pump'};
names = {'TONE', 'SHOCK', 'POKE', 'PUMP'};
litNames = names;
litColors = {C.dark, C.dark, C.dark, C.dark};
ivs = {toneIv, shockIv, pokeIv, pumpIv};
pills = cell(1, 4);
for k = 1:4
    if k == 1 && silent
        % own file name: jobs wait in a queue, and a later session with sound
        % must not overwrite this session's pill before ffmpeg reads it
        pills{k} = fullfile(workDir, 'sleek_pill_tone_silent.png');
        renderPillOutline(pills{k}, L.pillW, L.pillH, C.tone, C.panel);
        litNames{k} = 'SILENT';
        litColors{k} = C.tone;
    else
        pills{k} = fullfile(workDir, ['sleek_pill_' keys{k} '.png']);
        renderPill(pills{k}, L.pillW, L.pillH, C.(keys{k}));
    end
end
%
pPlay = fullfile(workDir, 'sleek_playhead.png');
renderPlayheadSleek(pPlay, L.playW, L.playH, C.text);
% SV, November 13, 2026: I changed
% inputs = [{pPanel}, pills, {pPlay}];      % -i order: 1 panel, 2-5 pills, 6 playhead
% to this:
% (v1.6.4, Sam: "for the timeline on the top, it should have poke and pump events on that timeline as
% well, similar to how it looks live". Live, planned tones/shocks are dim until they happen and pokes/
% pumps appear as they happen. The panel above has everything lit; a cover of the timeline as it looks
% before anything happened (dim tones/shocks, no ticks) hides the part right of the playhead)
pCover = fullfile(workDir, [prefix '_sleek_cover.png']);
renderSleekCover(pCover, W, Hp, D, Dv, toneIv, shockIv, L, C, silent);
inputs = [{pPanel}, pills, {pPlay}, {pCover}];   % -i order: 1 panel, 2-5 pills, 6 playhead, 7 cover
%

fontL = sleekFont({'seguisb.ttf', 'segoeui.ttf'}, cfg.fontFile);
fontN = sleekFont({'bahnschrift.ttf', 'seguisb.ttf', 'segoeui.ttf'}, cfg.fontFile);

lines = {};
lines{end+1} = sprintf('[0:v]pad=w=%d:h=%d:x=0:y=%d:color=%s[padded]', W, Hv + Hp, Hp, hexColor(C.bg));
lines{end+1} = '[padded][1:v]overlay=x=0:y=0:shortest=1[s0]';
cur = 's0';
step = 0;
% SV, November 19, 2026: I added
% (v1.6.9, Sam: "include the color coded labels", "make the labels smaller", "5 px on the video") the row labels,
% right-aligned left of the timeline, each in its row's colour; PLAT / REW and FREEZING only with the rows' data.
% Left of the timeline, so the timeline cover (cropped at the playhead) never reaches them
lab = {'PUMP', C.pump, 'pump'; 'POKE', C.poke, 'poke'; 'EVENTS', C.muted, 'events'};
if hasRows
    lab = [lab; {'REW', rows.rewColor, 'roi'; 'FREEZING', C.shock, 'frz'}];
    if isfield(rows, 'hasPlatform') && rows.hasPlatform, lab = [lab; {'PLAT', rows.platColor, 'roi'}]; end
end
fontR = sleekFont({'seguisb.ttf', 'segoeui.ttf'}, cfg.fontFile);
for k = 1:size(lab, 1)
    xr = L.labelR;
    hasRew = isstruct(rows) && isfield(rows, 'hasReward') && rows.hasReward;
    if strcmp(lab{k, 1}, 'PLAT') && hasRew, xr = L.labelR - 13; end   % left of REW (5-px "REW" is ~11 px wide)
    if strcmp(lab{k, 1}, 'REW') && ~hasRew, continue; end
    [lines, cur, step] = sleekText(lines, cur, step, ['''' lab{k, 1} ''''], sprintf('''%g-text_w''', xr), ...
        sprintf('''%g-text_h/2''', L.rowCentre.(lab{k, 3})), L.rowLabelFont, lab{k, 2}, fontR, '');
end
%

% --- pills: grey label always; lit pill + dark label while active
for k = 1:4
    px = L.pillX(k);
    xExpr = sprintf('''%d+(%d-text_w)/2''', px, L.pillW);
    yExpr = sprintf('''%d+(%d-text_h)/2''', L.pillY, L.pillH);
    [lines, cur, step] = sleekText(lines, cur, step, ['''' names{k} ''''], xExpr, ...
        yExpr, L.pillFont, C.muted, fontL, '');
    iv = ivs{k};
    if isempty(iv), continue; end
    % SV, November 18, 2026: I added
    % (the tone drain, Sam's pick A "but drains to the right": keep the unlit TONE pill as it is here, to lay its left
    % part back over the lit pill while the tone plays, see sleekToneDrain)
    if k == 1
        step = step + 1;
        lines{end+1} = sprintf('[%s]split=2[s%d][toneoff]', cur, step); %#ok<AGROW>
        cur = sprintf('s%d', step);
    end
    %
    groups = groupEnable(iv, 20);
    G = numel(groups);
    src = sprintf('%d:v', k + 1);
    if G > 1
        labs = arrayfun(@(g) sprintf('[p%d_%d]', k, g), 1:G, 'UniformOutput', false);
        lines{end+1} = sprintf('[%s]split=%d%s', src, G, [labs{:}]); %#ok<AGROW>
    end
    for g = 1:G
        if G > 1, in = sprintf('p%d_%d', k, g); else, in = src; end
        step = step + 1;
        lines{end+1} = sprintf('[%s][%s]overlay=x=%d:y=%d:shortest=1:enable=''%s''[s%d]', ...
            cur, in, px, L.pillY, groups{g}, step); %#ok<AGROW>
        cur = sprintf('s%d', step);
        % SV, November 12, 2026: I changed
        % [lines, cur, step] = sleekText(lines, cur, step, ['''' names{k} ''''], xExpr, ...
        %     yExpr, L.pillFont, C.dark, fontL, groups{g});
        % to this:
        [lines, cur, step] = sleekText(lines, cur, step, ['''' litNames{k} ''''], xExpr, ...
            yExpr, L.pillFont, litColors{k}, fontL, groups{g});
        %
    end
    if k == 1, [lines, cur, step] = sleekToneDrain(lines, cur, step, iv, L, C); end   % SV, November 18, 2026: I added
end

% --- read-outs
statNames = {'TRIAL', 'POKES', 'PUMPS', 'TIME'};
for k = 1:4
    [lines, cur, step] = sleekText(lines, cur, step, ['''' statNames{k} ''''], ...
        sprintf('%d', L.statX(k)), L.labelY, L.labelFont, C.muted, fontL, '');
end
nTr = size(toneIv, 1);
trialTimes = zeros(0, 1);
if nTr > 0, trialTimes = toneIv(:, 1); end
[lines, cur, step] = sleekCounter(lines, cur, step, trialTimes, @(v) sprintf('%d/%d', v, nTr), ...
    L.statX(1), L.valueY, L.valueFont, C.text, fontN);
pokeTimes = zeros(0, 1);
if ~isempty(pokeIv), pokeTimes = pokeIv(:, 1); end
[lines, cur, step] = sleekCounter(lines, cur, step, pokeTimes, @(v) sprintf('%d', v), ...
    L.statX(2), L.valueY, L.valueFont, C.text, fontN);
pumpTimes = zeros(0, 1);
if ~isempty(pumpIv), pumpTimes = pumpIv(:, 1); end
[lines, cur, step] = sleekCounter(lines, cur, step, pumpTimes, @(v) sprintf('%d', v), ...
    L.statX(3), L.valueY, L.valueFont, C.text, fontN);
elapsed = '''%{eif\:floor(t/60)\:d\:2}\:%{eif\:floor(mod(t\,60))\:d\:2}''';
[lines, cur, step] = sleekText(lines, cur, step, elapsed, sprintf('%d', L.statX(4)), ...
    L.valueY, L.valueFont, C.text, fontN, '');
total = sprintf('''/ %02d\\:%02d''', floor(D/60), floor(mod(D, 60)));
[lines, cur, step] = sleekText(lines, cur, step, total, sprintf('%d', L.totalX), ...
    L.totalY, L.totalFont, C.muted, fontN, '');

% SV, November 13, 2026: I added
% (v1.6.4) the future part of the timeline: the cover, cropped at the playhead and laid over from the
% playhead on (crop x = overlay x, both even: overlay rounds x down to even, so they stay aligned)
pxT = sprintf('2*floor((%d+(min(t\\,%.6f)/%.6f)*%d)/2)', L.trackX0, D, D, L.trackX1 - L.trackX0);
lines{end+1} = sprintf('[7:v]format=rgba,crop=w=%d:h=%d:x=''%s'':y=0[tlcov]', W, L.coverH, pxT);
step = step + 1;
lines{end+1} = sprintf('[%s][tlcov]overlay=x=''%s'':y=0:shortest=1[s%d]', cur, pxT, step);
cur = sprintf('s%d', step);
%
% --- playhead (overlay x DOES vary with t; drawbox x does not, see classic)
step = step + 1;
lines{end+1} = sprintf('[%s][6:v]overlay=x=''%d+(min(t\\,%.6f)/%.6f)*%d-%g'':y=%d:shortest=1[s%d]', ...
    cur, L.trackX0, D, D, L.trackX1 - L.trackX0, L.playW / 2, L.playY, step);
cur = sprintf('s%d', step);

% SV, November 16, 2026: I added  (v1.6.6: the Experiment ID, small and dim, under the pills, Sam's pick A)
if ~isempty(L.idText)
    fontI = sleekFont({'segoeui.ttf', 'seguisb.ttf'}, cfg.fontFile);
    [lines, cur] = sleekText(lines, cur, step, ['''' drawtextEscape(L.idText) ''''], ...
        sprintf('%d', L.idX), L.idY, L.idFont, L.idRgb, fontI, '');
end
%
lines{end+1} = ['[' cur ']null[vout]'];
filterStr = strjoin(lines, [';' newline]);
end


% SV, November 16, 2026: I changed
% function L = sleekLayout(W)
% to this:  (v1.6.6: idText = the Experiment ID, drawn small under the pills)
function L = sleekLayout(W, idText)
%
% Layout "A2 - compact 76 px", picked by the user on 2026-11-09.
% SV, November 19, 2026: I changed
% L.H        = 76;          % panel height (px) above the 640x480 video
% L.trackX0  = 16;
% L.trackX1  = W - 16;
% L.trackY   = 14;          % centre line
% L.trackH   = 5;
% L.tickUp   = [7.5 11.5];  % pump ticks (y range)
% L.tickDown = [18.5 22.5]; % poke ticks
% L.shockH   = 9;           % shock marks stand out above/below the track
% L.playW    = 2;
% L.playH    = 18;
% L.playY    = L.trackY - 9;
% L.coverH   = 26;          % SV, November 13, 2026: I added (v1.6.4: rows of the timeline cover, above the pills)
% L.pillW    = 66;
% L.pillH    = 24;
% L.pillY    = 38;
% L.pillX    = 16 + (0:3) * (L.pillW + 6);
% L.pillFont = 11;
% L.divX     = 310;
% L.statX    = [324 386 442 498];
% L.labelY   = 35;
% L.labelFont = 9;
% L.valueY   = 47;
% L.valueFont = 18;
% L.totalX   = 552;
% L.totalY   = 53;
% L.totalFont = 12;
% to this:
% (v1.6.9, Sam: pump and poke rows above the timeline, ROI and freezing rows below it, colour-coded labels on the left,
% the same as the live bar: the timeline's geometry is fcxd_bar_layout's, shared with FcxdLiveBar. The bar is
% fcxd_bar_layout videoTopH (88) tall whether or not the session was tracked; everything under the timeline sits dy
% (12) lower than in v1.6.8. Tones 8 px over a 4-px track and the shock 10 px, as live (v1.6.8's video had track-high
% tones))
BL = fcxd_bar_layout();
dy = BL.dy;
L.H        = BL.videoTopH;
L.trackX0  = BL.X0;
L.trackX1  = W - 16;
L.trackY   = BL.YC;
L.trackH   = BL.trackH;
L.toneH    = BL.toneH;
L.tickUp   = BL.pumpY;    % pump ticks (y range)
L.tickDown = BL.pokeY;    % poke ticks: above the timeline too now (the name stays: older code reads it)
L.shockH   = BL.shockH;
L.roiY     = BL.roiY;     % PLAT / REW marks (the session's live track, when it has one)
L.frzY     = BL.frzY;     % FREEZING marks
L.labelR   = BL.labelR;
L.rowLabelFont = BL.labelVideo;
L.rowCentre = BL.rowCentre;
L.playW    = 2;
L.playY    = BL.playTop;
L.playH    = BL.frzY(2) + 1 - BL.playTop;
L.coverH   = BL.frzY(2) + 1;   % the timeline cover: every row of the timeline, ticks and marks
L.pillW    = 66;
L.pillH    = 24;
L.pillY    = 38 + dy;
L.pillX    = 16 + (0:3) * (L.pillW + 6);
L.pillFont = 11;
L.divX     = 310;
L.statX    = [324 386 442 498];
L.labelY   = 35 + dy;
L.labelFont = 9;
L.valueY   = 47 + dy;
L.valueFont = 18;
L.totalX   = 552;
L.totalY   = 53 + dy;
L.totalFont = 12;
%
% SV, November 16, 2026: I added
% (v1.6.6, Sam 2026-11-16: "print the experiment ID in the corner of one of the info bars just in case. or maybe in
% the metadata somewhere. or both"; pick: "something like A, but smaller and more discrete". Spec:
% design\experiment_id_on_video (Sam 2026-11-16).md)
% Sam then: "show me more options. i want the timeline to go fully across, and the video label to be out of the way";
% of 4 options he picked A: the bar's bottom-left, under the pills, 9 px dim grey. The timeline keeps its full width.
L.idText = '';
L.idFont = 9;
L.idRgb  = [96 104 116];     % dimmer than the labels (C.muted = [128 137 150])
L.idX    = 16;               % under the TONE pill
% SV, November 19, 2026: I changed
% L.idY    = 66;               % under the pills (y 38-62)
% to this:  (v1.6.9: dy lower with the pills)
L.idY    = 66 + dy;          % under the pills (y 50-74)
%
if nargin >= 2 && ~isempty(idText)
    L.idText = char(idText);
end
%
end


% SV, November 16, 2026: I added
function s = drawtextEscape(s)
% Text for a drawtext text='...' (v1.6.6: the Experiment ID): no quotes, and \ : % escaped
s = char(s);
s = strrep(s, '''', '');
s = strrep(s, '\', '\\');
s = strrep(s, ':', '\:');
s = strrep(s, '%', '\%');
end
%


function f = sleekFont(names, fallback)
f = fallback;
for k = 1:numel(names)
    if isfile(fullfile('C:\Windows\Fonts', names{k}))
        f = ['C\:/Windows/Fonts/' names{k}];
        return;
    end
end
end


function [lines, cur, step] = sleekText(lines, cur, step, txt, xExpr, y, sz, rgb, font, enableExpr)
step = step + 1;
if isnumeric(y), y = num2str(y); end
s = ['[' cur ']drawtext=fontfile=''' font ''':text=' txt ':x=' xExpr ':y=' y ...
     ':fontsize=' num2str(sz) ':fontcolor=' hexColor(rgb)];
if ~isempty(enableExpr)
    s = [s ':enable=''' enableExpr ''''];
end
s = [s '[s' num2str(step) ']'];
lines{end+1} = s;
cur = ['s' num2str(step)];
end


function [lines, cur, step] = sleekCounter(lines, cur, step, times, fmt, x, y, sz, rgb, font)
% Same technique as appendCounterFilters: one short drawtext per value,
% each enabled only while that value applies (scales to any number of events).
t = sort(times(:));
n = numel(t);
xs = sprintf('%d', x);
if n == 0
    [lines, cur, step] = sleekText(lines, cur, step, ['''' fmt(0) ''''], xs, y, sz, rgb, font, '');
    return;
end
[lines, cur, step] = sleekText(lines, cur, step, ['''' fmt(0) ''''], xs, y, sz, rgb, font, ...
    ['lt(t\,' sprintf('%.3f', t(1)) ')']);
for k = 1:n-1
    [lines, cur, step] = sleekText(lines, cur, step, ['''' fmt(k) ''''], xs, y, sz, rgb, font, ...
        ['gte(t\,' sprintf('%.3f', t(k)) ')*lt(t\,' sprintf('%.3f', t(k+1)) ')']);
end
[lines, cur, step] = sleekText(lines, cur, step, ['''' fmt(n) ''''], xs, y, sz, rgb, font, ...
    ['gte(t\,' sprintf('%.3f', t(n)) ')']);
end


% SV, November 18, 2026: I added
function [lines, cur, step] = sleekToneDrain(lines, cur, step, iv, L, C)
% The TONE pill drains to the right while a tone plays (Sam's pick A, "but drains to the right"): the unlit pill
% ([toneoff], split off before the lit pill was drawn) is laid back over the lit one from the pill's left edge up to
% the cut, which moves from the left edge to the right edge over the tone. Same trick as the timeline cover: a
% fixed-width crop whose x moves with t, overlaid at the same moving x (both even, as overlay rounds x down to even).
% The unlit strip is padded on the left by a pill width so the crop never starts left of 0. Tones in groups of 20,
% so no expression gets near ffmpeg's length limit (see buildCumulativeCountExpr).
px = L.pillX(1); pw = L.pillW; ph = L.pillH; py = L.pillY;
n = size(iv, 1); per = 20;
G = ceil(n / per);
srcs = {'toneoff'};
if G > 1
    srcs = arrayfun(@(g) sprintf('toneoff%d', g), 1:G, 'UniformOutput', false);
    lines{end+1} = sprintf('[toneoff]split=%d%s', G, sprintf('[%s]', srcs{:}));
end
for g = 1:G
    ks = (g - 1) * per + 1:min(n, g * per);
    frac = strjoin(arrayfun(@(k) sprintf('between(t\\,%.3f\\,%.3f)*(t-%.3f)/%.3f', iv(k, 1), iv(k, 2), iv(k, 1), ...
        max(iv(k, 2) - iv(k, 1), 1e-3)), ks, 'UniformOutput', false), '+');
    en = strjoin(arrayfun(@(k) sprintf('between(t\\,%.3f\\,%.3f)', iv(k, 1), iv(k, 2)), ks, 'UniformOutput', false), '+');
    cutX = sprintf('2*floor((%d+%d*(%s))/2)', px, pw, frac);      % screen x of the cut
    lines{end+1} = sprintf(['[%s]crop=w=%d:h=%d:x=0:y=%d,pad=w=%d:h=%d:x=%d:y=0:color=%s,' ...
        'crop=w=%d:h=%d:x=''%s'':y=0[tdrain%d]'], srcs{g}, px + pw, ph, py, px + 2 * pw, ph, pw, hexColor(C.bg), ...
        pw, ph, cutX, g); %#ok<AGROW>
    step = step + 1;
    lines{end+1} = sprintf('[%s][tdrain%d]overlay=x=''%s-%d'':y=%d:shortest=1:enable=''%s''[s%d]', ...
        cur, g, cutX, pw, py, en, step); %#ok<AGROW>
    cur = sprintf('s%d', step);
end
end
%


function groups = groupEnable(iv, per)
% between() sums in chunks, so no single expression gets long (ffmpeg drops
% over-long expressions silently -- see buildCumulativeCountExpr).
n = size(iv, 1);
groups = {};
for a = 1:per:n
    b = min(n, a + per - 1);
    parts = arrayfun(@(k) sprintf('between(t\\,%.3f\\,%.3f)', iv(k, 1), iv(k, 2)), a:b, ...
        'UniformOutput', false);
    groups{end+1} = strjoin(parts, '+'); %#ok<AGROW>
end
end


% SV, November 19, 2026: I changed
% function renderSleekPanel(path, W, Hp, D, Dv, toneIv, shockIv, pumpIv, pokeIv, L, C, silent)
% to this:  (v1.6.9: rows = the PLAT / REW and FREEZING rows' data, fcxd_stats_bar V, or [])
function renderSleekPanel(path, W, Hp, D, Dv, toneIv, shockIv, pumpIv, pokeIv, L, C, silent, rows)
if nargin < 13, rows = []; end
%
% Static part of the bar, drawn once per session with anti-aliasing.
% SV, November 12, 2026: I added  (silent = tones drawn hollow, v1.5.6)
if nargin < 12, silent = false; end
%
img = repmat(reshape(C.bg / 255, 1, 1, 3), Hp, W);
[X, Y] = meshgrid((1:W) - 0.5, (1:Hp) - 0.5);
x0 = L.trackX0; x1 = L.trackX1; yc = L.trackY; th = L.trackH;
tpos = @(t) x0 + (max(0, min(t, D)) / D) * (x1 - x0);
track = rrCov(X, Y, (x0 + x1) / 2, yc, (x1 - x0) / 2, th / 2, th / 2);
img = blend(img, track, C.track);
if D - Dv > 2
    a = tpos(Dv);
    img = blend(img, track .* rectCov(X, Y, a, yc - th, x1, yc + th), C.noVideo);
end
for k = 1:size(toneIv, 1)
    a = tpos(toneIv(k, 1)); b = max(tpos(toneIv(k, 2)), a + 2);
    % SV, November 12, 2026: I changed
    % img = blend(img, track .* rectCov(X, Y, a, yc - th, b, yc + th), C.tone);
    % to this:
    % SV, November 19, 2026: I changed
    % if silent
    %     hh = th / 2 + 1.5;            % a little taller than the track, so the outline reads
    %     b = max(b, a + 4);
    %     outer = rectCov(X, Y, a, yc - hh, b, yc + hh);
    %     inner = rectCov(X, Y, a + 1.3, yc - hh + 1.3, b - 1.3, yc + hh - 1.3);
    %     img = blend(img, outer, C.tone);
    %     img = blend(img, inner, C.bg);
    %     img = blend(img, inner .* track, C.track);
    % else
    %     img = blend(img, track .* rectCov(X, Y, a, yc - th, b, yc + th), C.tone);
    % end
    % to this:  (v1.6.9: tones toneH tall over the track, as the live bar draws them, fcxd_bar_layout)
    hh = L.toneH / 2;
    if silent
        b = max(b, a + 4);
        outer = rectCov(X, Y, a, yc - hh, b, yc + hh);
        inner = rectCov(X, Y, a + 1.3, yc - hh + 1.3, b - 1.3, yc + hh - 1.3);
        img = blend(img, outer, C.tone);
        img = blend(img, inner, C.bg);
        img = blend(img, inner .* track, C.track);
    else
        img = blend(img, rectCov(X, Y, a, yc - hh, b, yc + hh), C.tone);
    end
    %
    %
end
for k = 1:size(shockIv, 1)
    a = tpos(shockIv(k, 1)); b = max(tpos(shockIv(k, 2)), a + 2.5);
    img = blend(img, rrCov(X, Y, (a + b) / 2, yc, (b - a) / 2, L.shockH / 2, 1.2), C.shock);
end
for k = 1:size(pumpIv, 1)
    a = tpos(pumpIv(k, 1));
    img = blend(img, 0.95 * rrCov(X, Y, a, mean(L.tickUp), 0.8, diff(L.tickUp) / 2, 0.8), C.pump);
end
for k = 1:size(pokeIv, 1)
    a = tpos(pokeIv(k, 1));
    img = blend(img, 0.9 * rrCov(X, Y, a, mean(L.tickDown), 0.6, diff(L.tickDown) / 2, 0.6), C.poke);
end
% SV, November 19, 2026: I added
% (v1.6.9, Sam: "in the same style do ROI and freezing below the timeline": marks as tall as the ticks, no grey lane;
% PLAT and REW share a row in their ROIs' colours (the mouse is in one at a time), FREEZING red)
if isstruct(rows) && isfield(rows, 'tv') && isfield(L, 'roiY')
    sets = {rows.platIn, rows.platColor, L.roiY; rows.frz, C.shock, L.frzY};
    if isfield(rows, 'hasReward') && rows.hasReward, sets(end + 1, :) = {rows.rewIn, rows.rewColor, L.roiY}; end
    for s = 1:size(sets, 1)
        on = logical(sets{s, 1}); yy = sets{s, 3};
        if isempty(on) || ~any(on), continue; end
        r = find(Y(:, 1) > yy(1) - 1 & Y(:, 1) < yy(2) + 1);       % only the row's band
        Xb = X(r, :); Yb = Y(r, :); sub = img(r, :, :);
        R = flagRuns(rows.tv, on);
        for k = 1:size(R, 1)
            a = tpos(R(k, 1)); b = max(tpos(R(k, 2)), a + 0.6);
            sub = blend(sub, rectCov(Xb, Yb, a, yy(1), b, yy(2)), sets{s, 2});
        end
        img(r, :, :) = sub;
    end
end
%
for k = 1:4
    cx = L.pillX(k) + L.pillW / 2; cy = L.pillY + L.pillH / 2;
    outer = rrCov(X, Y, cx, cy, L.pillW / 2, L.pillH / 2, L.pillH / 2);
    inner = rrCov(X, Y, cx, cy, L.pillW / 2 - 1, L.pillH / 2 - 1, L.pillH / 2 - 1);
    img = blend(img, outer, C.border);
    img = blend(img, inner, C.panel);
end
img = blend(img, rectCov(X, Y, L.divX, L.pillY, L.divX + 1, L.pillY + L.pillH), C.border);
imwrite(uint8(round(img * 255)), path);
end


% SV, November 13, 2026: I added
function renderSleekCover(path, W, Hp, D, Dv, toneIv, shockIv, L, C, silent)
% (v1.6.4) the timeline before anything happened, as the live bar draws it: planned tones and shocks
% dim (FcxdLiveBar: bg * 0.7 + colour * 0.3), no pump/poke ticks. Rows 1..L.coverH, then as wide again
% fully transparent, so a crop at the playhead covers only what lies right of it.
Cd = C;
Cd.tone = C.bg * 0.7 + C.tone * 0.3;
Cd.shock = C.bg * 0.7 + C.shock * 0.3;
tmp = [path '.full.png'];
renderSleekPanel(tmp, W, Hp, D, Dv, toneIv, shockIv, zeros(0, 2), zeros(0, 2), L, Cd, silent);
img = imread(tmp);
delete(tmp);
h = L.coverH;
img = img(1:h, :, :);
imwrite([img, zeros(h, W, 3, 'uint8')], path, 'Alpha', [255 * ones(h, W, 'uint8'), zeros(h, W, 'uint8')]);
end
%


function renderPill(path, w, h, rgb)
[X, Y] = meshgrid((1:w) - 0.5, (1:h) - 0.5);
a = rrCov(X, Y, w / 2, h / 2, w / 2, h / 2, h / 2);
img = repmat(reshape(uint8(rgb), 1, 1, 3), h, w);
imwrite(img, path, 'Alpha', uint8(round(a * 255)));
end


% SV, November 12, 2026: I added
function renderPillOutline(path, w, h, ringRGB, fillRGB)
% "SILENT" pill (v1.5.6): 2-px ring in the tone colour, opaque panel-coloured
% inside so it hides the grey label underneath
[X, Y] = meshgrid((1:w) - 0.5, (1:h) - 0.5);
outer = rrCov(X, Y, w / 2, h / 2, w / 2, h / 2, h / 2);
inner = rrCov(X, Y, w / 2, h / 2, w / 2 - 2, h / 2 - 2, h / 2 - 2);
img = repmat(reshape(ringRGB / 255, 1, 1, 3), h, w);
img = blend(img, inner, fillRGB);
imwrite(uint8(round(img * 255)), path, 'Alpha', uint8(round(outer * 255)));
end
%


function renderPlayheadSleek(path, w, h, rgb)
[X, Y] = meshgrid((1:w) - 0.5, (1:h) - 0.5);
a = rrCov(X, Y, w / 2, h / 2, w / 2, h / 2, w / 2);
img = repmat(reshape(uint8(rgb), 1, 1, 3), h, w);
imwrite(img, path, 'Alpha', uint8(round(a * 255)));
end


% SV, November 19, 2026: I added
function R = flagRuns(tv, on)
% (v1.6.9) [start end] seconds of each run of flagged tracked frames, as the live bar's lanes (FcxdLiveBar.runQuads)
% and the old bottom strip (fcxd_stats_bar paintRuns): a run breaks at an unflagged frame or a gap of more than 0.5 s
tv = double(tv(:)); on = logical(on(:));
n = min(numel(tv), numel(on)); tv = tv(1:n); on = on(1:n);
brk = [true; ~on(1:end - 1) | diff(tv) > 0.5];
st = find(on & brk);
R = zeros(numel(st), 2);
for k = 1:numel(st)
    e = st(k);
    while e < n && on(e + 1) && tv(e + 1) - tv(e) <= 0.5, e = e + 1; end
    R(k, :) = [tv(st(k)), tv(e)];
end
end
%


function c = rrCov(X, Y, cx, cy, hw, hh, r)
% Anti-aliased coverage (0..1) of a rounded rectangle (centre, half sizes, radius)
r = min([r, hw, hh]);
qx = abs(X - cx) - (hw - r);
qy = abs(Y - cy) - (hh - r);
d = sqrt(max(qx, 0).^2 + max(qy, 0).^2) + min(max(qx, qy), 0) - r;
c = min(max(0.5 - d, 0), 1);
end


function c = rectCov(X, Y, xa, ya, xb, yb)
c = rrCov(X, Y, (xa + xb) / 2, (ya + yb) / 2, max((xb - xa) / 2, 0.01), max((yb - ya) / 2, 0.01), 0);
end


function img = blend(img, a, rgb)
col = reshape(rgb / 255, 1, 1, 3);
img = img .* (1 - a) + col .* a;
end

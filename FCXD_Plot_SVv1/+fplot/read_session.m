% SV, November 29, 2026: I changed
% function runs = read_session(folder)
% to this (why = the reason nothing could be read, for the Notes. FCXD_Run found HabD1-3 rig files from the old FCXD
% app, with no cueframes or NumFrames, listed as "no live QuickTrack data"):
% SV, December 5, 2026: I changed
% function [runs, why] = read_session(folder)
% to this (+ opts: the tracking source and the experiment folder, 1.2.0):
function [runs, why] = read_session(folder, opts)
%
%
% FPLOT.READ_SESSION  Read one FCXD_SVv1 session folder for the Plot add-on.
%
%   runs = fplot.read_session(folder)
%   [runs, why] = fplot.read_session(folder)     why = '' or, when runs is empty, the reason in plain words
%
% Returns one element per run in the folder. A folder can hold a false start plus the real run
% (Fib.PMA_07_Retr_SV_Nov19: a 3-tone run at 15:56 and the full run at 16:10), so use
% fplot.pick_run(runs) to choose. Nothing is written. Empty when there is no run with live QuickTrack data.
%
% Three things the real Fib.PMA data showed (2026-11-19), handled here:
%  1. Pairing: each rig .mat is paired with its QuickTrack file by the camera start time in the video name
%     (camera_YYYY-MM-DD_HH-MM-SS), never by path or ID. Sessions renamed by hand keep OLD names inside
%     their .mat: Fib.PMA_05 TrainD1's exp_ID is test1_Fib.PMA_01_..., and Fib.PMA_03 TrainD2's
%     session_info.video_file still says Fib.PMA_02_... (video_file is a full rig path in any case).
%  2. The mouse/day come from the FOLDER name for the same reason (trailing '_' dropped). The ID inside the
%     .mat is kept as idInFile.
%  3. Zones: QuickTrack files from v1.6.2 (TrainD1) have no zone flags. Zones are always worked out here from
%     MidBack inside the saved outlines (rois.mp4, the same pixels as QT.MidBack), so every day uses one rule.
%     Where the app saved flags (QT.In) they agree 100% (checked on 36 sessions).
%
% Fields of each run
%   id, idInFile, mouse, group, day   group '' = one group (no sham/tms in the ID)
%   frame (n x 1)     video frame of each tracked row. The live tracker skips frames when the PC is busy
%                     (54-92% of frames tracked in this experiment), so rows are not every frame.
%   w (n x 1)         frames each row stands for (gap to the next tracked row), for time-weighted sums
%   t (n x 1)         seconds from the first frame
%   ok, frz           mouse found / freezing (PMA_Analysis rule, as saved live), logical n x 1
%   speed (n x 1)     cm/s
%   xy (n x 2)        MidBack, mp4 pixels
%   inZone (n x z), zones {1 x z}   lower-case ROI names (platform, reward, port)
%   tones, shocks (k x 2)           first/last frame of each tone (CS+) and shock (US; none on Retr)
% SV, November 26, 2026: I added
%   shockSec (k x 2)  each shock [on off] in s on the clock of t (ts, s since camera_on), as the Run tab counts
%                     them; on Retr the pretend shock = tone start + cs_dur - us_dur to tone start + cs_dur.
%                     Empty for files without ts / cs_dur: fplot.metric then uses the cue frames as before
%   csDur, usDur      the tone and shock lengths saved with the session (s), NaN when not saved
% SV, December 8, 2026: I added
%   shockReview       Sam's shock review (core 1.7.8, QuickTrack\shock_review.json): .onFrame (k x 1, 1-based video
%                     frame each shock starts), .tone (k x 1, its CS+, 0 = none), .sam {k x 1} ('' = not changed, else
%                     'avoided' or 'shocked'). Empty when there is no review, it can't be read, or it is another run's
%
%
%   nFrames, fps, px2cm, started (datenum), folder, files
%
% Written 2026-11-19 by the FCXD_Plot_SVv1 thread (prototype; see the add-on's HANDOFF).

% SV, December 5, 2026: I added (FCXD_Plot_SVv1.2.0, DeepLabCut as a stand-in for QuickTrack, and the old FCXD app's
% sessions through BehaviorDEPOT; Sam: "if users want to use DLC data instead of Quicktrack, i want them to be able to
% drag their .csv into the experiment folders", "zones and freezing from BehaviorDEPOT ... if you could do that that
% would be great"):
%   runs = fplot.read_session(folder, opts)    opts.tracking 'quicktrack' (default) or 'dlc'; opts.root = the
%                                               experiment folder (for its DLC Data folder)
%   FCXD_SVv1 sessions: QuickTrack, or with 'dlc' the session's DeepLabCut .csv (fplot.dlc_find) when there is one;
%     with no QuickTrack file, the DLC .csv is used either way. DLC: the Mid-Back point (fplot.read_dlc), zones from
%     the Run tab's saved outlines as for QuickTrack, speed and freezing by QuickTrack's own rule (fplot.freeze_rule).
%   Old FCXD app sessions (rig file with cueframes, NumFrames and ts but no session_info or rois): read when the
%     session has BehaviorDEPOT's <session>_analyzed folder, by Sam's BehDEPOT_Analysis_SVv5 recipe: Mid-Back =
%     Tracking.Smooth.MidBack, zones = Behavior.Spatial.<roi>.ROI (else Params.roi), freezing =
%     Behavior.Freezing.Vector, px per cm = Params.px2cm. Tones, shocks and the reward clock come from the rig file.
%   Each run says where its track came from: S.tracking ('QuickTrack', 'DeepLabCut', 'DeepLabCut (BehaviorDEPOT)'),
%   S.trackNote (e.g. two DLC files, which one was used).
if nargin < 2 || ~isstruct(opts), opts = struct(); end
if ~isfield(opts, 'tracking') || isempty(opts.tracking), opts.tracking = 'quicktrack'; end
if ~isfield(opts, 'root'), opts.root = ''; end
whyOld = '';
%
runs = struct([]);
% SV, November 29, 2026: I added
why = '';
oldFormat = false;
%
qtf = dir(fullfile(folder, 'quicktrack', '*_live_quicktrack.mat'));
rig = dir(fullfile(folder, '*.mat'));
% SV, December 5, 2026: I changed
% if isempty(qtf) || isempty(rig)
%     % SV, November 29, 2026: I added
%     if isempty(qtf), why = 'no live QuickTrack data'; else, why = 'no rig .mat file'; end
%     %
%     return;
% end
% to this (no QuickTrack file is no longer the end: DeepLabCut or BehaviorDEPOT may stand in):
if isempty(rig)
    why = 'no rig .mat file';
    return;
end
%
qtNames = {qtf.name};
% the folder name, dot included: fileparts would cut "Fib.PMA_01_..." at the dot (seen in FCXD_SVv1 v1.5.8)
parts = strsplit(regexprep(folder, '[\\/]+$', ''), {'\', '/'});
folderId = regexprep(parts{end}, '_+$', '');

for r = 1:numel(rig)
    rigFile = fullfile(folder, rig(r).name);
    w = whos('-file', rigFile);
    % SV, December 5, 2026: I changed
    % if ~all(ismember({'exp_ID', 'cueframes', 'NumFrames', 'session_info', 'rois'}, {w.name}))
    %     % SV, November 29, 2026: I added (a rig file from the old FCXD app has exp_ID / session_info but no cueframes
    %     % and no NumFrames)
    %     if any(ismember({'exp_ID', 'session_info'}, {w.name})), oldFormat = true; end
    %     %
    %     continue;      % not a rig session file
    % end
    % % SV, November 26, 2026: I changed
    % % R = load(rigFile, 'exp_ID', 'cueframes', 'NumFrames', 'session_info', 'rois');
    % % to this:  (also the ts clock rows and the tone / shock lengths, for S.shockSec)
    % R = load(rigFile, 'exp_ID', 'cueframes', 'NumFrames', 'session_info', 'rois');
    % more = intersect({'ts', 'cs_dur', 'us_dur'}, {w.name});
    % if ~isempty(more), R2 = load(rigFile, more{:}); for q = 1:numel(more), R.(more{q}) = R2.(more{q}); end, end
    % %
    % stamp = regexp(char(R.session_info.video_file), 'camera_\d{4}-\d{2}-\d{2}_\d{2}-\d{2}-\d{2}', 'match', 'once');
    % if isempty(stamp), continue; end
    % k = find(contains(qtNames, [stamp '_live_quicktrack']), 1);
    % if isempty(k)
    %     continue;      % this run has no live tracking (QuickTrack off, or before v1.6.0)
    % end
    % qtFile = fullfile(qtf(k).folder, qtf(k).name);
    % Q = load(qtFile, 'QT');
    % Q = Q.QT;
    % to this (1.2.0: DeepLabCut for FCXD_SVv1 sessions; the old FCXD app's sessions through BehaviorDEPOT. Sam's
    % PVFP rig files have cueframes, NumFrames, ts, cs_dur and us_dur, but no session_info and no rois):
    names = {w.name};
    isNew = all(ismember({'exp_ID', 'cueframes', 'NumFrames', 'session_info', 'rois'}, names));
    isOld = ~isNew && all(ismember({'exp_ID', 'cueframes', 'NumFrames'}, names));
    if ~isNew && ~isOld
        if any(ismember({'exp_ID', 'session_info'}, names)), oldFormat = true; end
        continue;      % not a rig session file
    end
    if isNew
        R = load(rigFile, 'exp_ID', 'cueframes', 'NumFrames', 'session_info', 'rois');
    else
        R = load(rigFile, 'exp_ID', 'cueframes', 'NumFrames');
    end
    more = intersect({'ts', 'cs_dur', 'us_dur'}, names);
    if ~isempty(more), R2 = load(rigFile, more{:}); for q = 1:numel(more), R.(more{q}) = R2.(more{q}); end, end
    Q = []; qtFile = ''; src = 'QuickTrack'; trackNote = ''; rewardTol = 5;
    if isNew
        stamp = regexp(char(R.session_info.video_file), 'camera_\d{4}-\d{2}-\d{2}_\d{2}-\d{2}-\d{2}', 'match', 'once');
        if isempty(stamp), continue; end
        k = find(contains(qtNames, [stamp '_live_quicktrack']), 1);
        if strcmpi(opts.tracking, 'dlc') || isempty(k)
            [dlcFile, trackNote] = fplot.dlc_find(folder, stamp, opts.root);
            if ~isempty(dlcFile)
                Q = dlcTrack(dlcFile, R);
                qtFile = dlcFile; src = 'DeepLabCut';
            end
        end
        if isempty(Q)
            if isempty(k)
                continue;      % this run has no live tracking (QuickTrack off, or before v1.6.0) and no DLC .csv
            end
            qtFile = fullfile(qtf(k).folder, qtf(k).name);
            Q = load(qtFile, 'QT');
            Q = Q.QT;
            src = 'QuickTrack';
        end
    else
        oldFormat = true;
        [R, Q, qtFile, stamp, whyOld] = oldAppRun(folder, R);
        if isempty(Q), continue; end
        src = 'DeepLabCut (BehaviorDEPOT)';
        rewardTol = 15;     % the old app's reward log name can be ~7 s before the camera's (PVFP_28 TrainD1)
    end
    %

    S = struct();
    S.folder = folder;
    S.files = struct('rig', rigFile, 'quicktrack', qtFile);
    S.tracking = src; S.trackNote = trackNote;     % SV, December 5, 2026: I added (1.2.0: where the track came from)
    S.id = folderId;
    S.idInFile = char(R.exp_ID);
    [S.mouse, S.group, S.day] = parseId(S.id);
    % SV, December 9, 2026: I added (FCXD_Plot_SVv1.5.0, free day tags. Core 1.7.8 saves the ID's parts in
    % session_info.id_parts; FCXD_Run: "Read it first, and fall back to parsing only for older sessions". Used only
    % while the folder still has the ID's name, since a renamed folder's name wins, as in fplot.load_experiment.
    % isFree = a free day tag such as OFT: no Retrieval pretend shocks on it, as in core)
    S.isFree = ~isempty(S.day) && isempty(fplot.day_kind(S.day));     % (no day in the name = as before 1.5.0)
    if isfield(R, 'session_info') && isfield(R.session_info, 'id_parts') && isstruct(R.session_info.id_parts)
        P = R.session_info.id_parts;
        if all(isfield(P, {'exp_ID', 'subject', 'group', 'day', 'isFree', 'idFolders'})) && ...
                strcmp(char(P.exp_ID), S.id) && logical(P.idFolders) && ~isempty(char(P.day))
            S.mouse = fplot.mouse_name(char(P.subject));
            S.group = lower(char(P.group));
            S.day = char(P.day);
            S.isFree = logical(P.isFree);
        end
    end
    %
    S.started = NaN;
    % SV, November 29, 2026: I changed
    % if isfield(R.session_info, 'started'), S.started = datenum(R.session_info.started); end
    % to this (FCXD_Run: converted HabD rig files had an empty started; datenum([]) is empty, so fplot.pick_run failed
    % with "Non-scalar in Uniform output". Empty or not one time = NaN, as when it is missing):
    if isfield(R.session_info, 'started') && ~isempty(R.session_info.started)
        st = datenum(R.session_info.started);
        if isscalar(st), S.started = st; end
    end
    %

    S.frame = double(Q.frame(:));
    S.nFrames = double(R.NumFrames);
    S.w = diff([S.frame; S.nFrames + 1]);
    S.t = double(Q.t(:));
    S.ok = logical(Q.ok(:));
    S.frz = logical(Q.freezing(:));
    S.speed = double(Q.speed_cm_s(:));
    S.xy = double(Q.MidBack).';

    names = R.rois.names;
    outlines = R.rois.mp4;
    if ~iscell(names), names = {names}; outlines = {outlines}; end
    S.zones = lower(cellfun(@char, names(:).', 'UniformOutput', false));
    S.inZone = false(numel(S.frame), numel(S.zones));
    good = all(isfinite(S.xy), 2);
    for j = 1:numel(S.zones)
        v = double(outlines{j});
        S.inZone(good, j) = inpolygon(S.xy(good, 1), S.xy(good, 2), v(:, 1), v(:, 2));
    end

    S.tones = double(R.cueframes.CSp);
    S.shocks = zeros(0, 2);
    if isfield(R.cueframes, 'US'), S.shocks = double(R.cueframes.US); end
    % SV, November 26, 2026: I added
    % (FCXD_Plot_SVv1.0.2, Sam: "the last 2 sec window of the tone during retrieval (which is when the shock would
    % come during training) should be match up with the clock in the plot tab and the video frames". cueframes end
    % each tone and shock at its start + the session's mean logged length, so the windows sat up to ~1 s off. The
    % tone is one cs_dur clip that stops by itself, and training's shock starts cs_dur - us_dur after it starts)
    S.shockSec = shockWindows(R);
    %
    % SV, December 9, 2026: I added (FCXD_Plot_SVv1.5.0: a free day tag gets no Retrieval pretend shocks, as in core
    % 1.7.8, "even for a tag like RetrOFT". Real shocks on such a day stay. fplot.metric reads noPretend)
    S.noPretend = S.isFree;
    if S.isFree && isempty(S.shocks) && ~(isfield(R, 'ts') && isfield(R.ts, 'us_on') && ~isempty(R.ts.us_on))
        S.shockSec = zeros(0, 2);
    end
    %
    % SV, November 26, 2026: I added (the tone and shock lengths, for the "How it's calculated" text; NaN = not saved)
    S.csDur = NaN; S.usDur = NaN;
    if isfield(R, 'cs_dur') && ~isempty(R.cs_dur), S.csDur = double(R.cs_dur(1)); end
    if isfield(R, 'us_dur') && ~isempty(R.us_dur), S.usDur = double(R.us_dur(1)); end
    %
    % SV, December 8, 2026: I added (core 1.7.8's shock review: Sam's own avoided / shocked call for each shock he
    % checked in the video, from QuickTrack\shock_review.json; fplot.metric uses it for Shocks avoided)
    S.shockReview = readShockReview(folder, stamp);
    %
    S.fps = NaN;
    if isfield(R.session_info, 'fps_measured'), S.fps = double(R.session_info.fps_measured); end
    % SV, November 29, 2026: I added (FCXD_Run found it; Sam: "Yes, fix in 1.0.3". TrainD1 Fib.PMA_06 saved 17346.727
    % fps from broken frame times, so its time measures came out ~347x too small and all 109 pokes landed on frame 1;
    % the converted HabD files save NaN and no frame times, so their pokes and rewards came out NaN. The camera runs
    % at ~49.972 fps: a saved rate outside 45-55 is not believed, and a wrong saved rate means its frame times are not
    % believed either)
    fpsSaved = S.fps;
    if ~(isscalar(fpsSaved) && isfinite(fpsSaved) && fpsSaved >= 45 && fpsSaved <= 55), S.fps = 49.972; end
    %
    S.px2cm = NaN;
    if isfield(R.rois, 'px2cm'), S.px2cm = double(R.rois.px2cm); end
    % pokes and rewards from the reward Arduino's log, as video frames
    S.frameTimes = [];
    if isfield(R.session_info, 'frame_times'), S.frameTimes = double(R.session_info.frame_times(:)); end
    % SV, November 29, 2026: I added (a saved rate that is a number but not 45-55 fps: its frame times are broken
    % too, so the pokes and rewards go by the rate instead)
    if isscalar(fpsSaved) && isfinite(fpsSaved) && S.fps ~= fpsSaved, S.frameTimes = []; end
    %
    % SV, December 5, 2026: I changed
    % [S.pokes, S.rewards, S.rewardLog] = readRewards(folder, stamp, rigFile, S.frameTimes, S.fps);
    % to this (the old app's reward log stamp can sit ~7 s from the camera's):
    [S.pokes, S.rewards, S.rewardLog] = readRewards(folder, stamp, rigFile, S.frameTimes, S.fps, rewardTol);
    %
    % the live tracker's own settings, so distance matches the Run tab (FcxdLiveTracker.pathCum)
    S.maxJump = 35;                                % mp4 px between tracked frames (QuickTrack default)
    if isfield(Q, 'params') && isfield(Q.params, 'MaxJump'), S.maxJump = double(Q.params.MaxJump); end
    S.minStepCm = 0.5;
    if isfield(Q, 'minStepCm'), S.minStepCm = double(Q.minStepCm); end

    if isempty(runs), runs = S; else, runs(end + 1) = S; end %#ok<AGROW>
end
% SV, November 29, 2026: I added
if isempty(runs)
    % SV, December 5, 2026: I changed
    % if oldFormat
    %     why = 'its rig file is from the old FCXD app (no cueframes or NumFrames), so Plot can''t read it';
    % else
    %     why = 'no live QuickTrack data for its run';
    % end
    % to this (1.2.0: the old app's sessions with BehaviorDEPOT are read; say what is missing):
    if ~isempty(whyOld)
        why = whyOld;
    elseif oldFormat
        why = 'its rig file is from the old FCXD app (no cueframes or NumFrames), so Plot can''t read it';
    else
        why = 'no live QuickTrack data and no DeepLabCut .csv for its run';
    end
    %
end
%
end

% SV, December 5, 2026: I added the two functions below (1.2.0)
function Q = dlcTrack(dlcFile, R)
% A DeepLabCut .csv as the QuickTrack fields read_session uses: every video frame, the Mid-Back point, and speed and
% freezing by QuickTrack's own rule. The clock is the session's frame times (s since camera_on, as QT.t) when the rig
% saved believable ones, else frame / 49.972 fps (the camera's rate).
D = fplot.read_dlc(dlcFile);
keep = D.frame >= 1 & D.frame <= double(R.NumFrames);
D.frame = D.frame(keep); D.xy = D.xy(keep, :); D.ok = D.ok(keep);
fps = 49.972;
ft = [];
if isfield(R.session_info, 'fps_measured')
    f0 = double(R.session_info.fps_measured);
    if isscalar(f0) && isfinite(f0) && f0 >= 45 && f0 <= 55 && isfield(R.session_info, 'frame_times')
        ft = double(R.session_info.frame_times(:));
    end
end
if numel(ft) >= max(D.frame), t = ft(D.frame); else, t = (D.frame - 1) / fps; end
px = NaN;
if isfield(R.rois, 'px2cm'), px = double(R.rois.px2cm); end
[spd, frz] = fplot.freeze_rule(t, D.xy, D.ok, px);
Q = struct('frame', D.frame, 't', t, 'ok', D.ok, 'freezing', frz, 'speed_cm_s', spd, 'MidBack', D.xy.', ...
    'params', struct('MaxJump', 35), 'minStepCm', 0.5);
end

function [R, Q, qtFile, stamp, why] = oldAppRun(folder, R)
% An old FCXD app session through BehaviorDEPOT (Sam's BehDEPOT_Analysis_SVv5 recipe). Fills the R fields the new
% app saves (session_info.video_file / started, rois) and a QuickTrack-like Q. Q = [] and why = the reason when the
% session has no BehaviorDEPOT folder.
Q = []; qtFile = ''; why = '';
mp4 = dir(fullfile(folder, '*camera_*.mp4'));
stamp = '';
if ~isempty(mp4)
    stamp = regexp(mp4(1).name, 'camera_\d{4}-\d{2}-\d{2}_\d{2}-\d{2}-\d{2}', 'match', 'once');
end
R.session_info = struct('video_file', '', 'started', []);
if ~isempty(mp4), R.session_info.video_file = mp4(1).name; end
if isfield(R, 'ts') && isfield(R.ts, 'camera_on') && ~isempty(R.ts.camera_on)
    R.session_info.started = double(R.ts.camera_on(1, :));
end
an = dir(fullfile(folder, '*_analyzed'));
an = an([an.isdir]);
an = an(arrayfun(@(a) all(isfile(fullfile(folder, a.name, {'Behavior.mat', 'Params.mat', 'Tracking.mat'}))), an));
if isempty(an)
    why = 'its rig file is from the old FCXD app (no zones saved) and it has no BehaviorDEPOT _analyzed folder';
    return;
end
ad = fullfile(folder, an(1).name);
P = load(fullfile(ad, 'Params.mat'), 'Params'); P = P.Params;
B = load(fullfile(ad, 'Behavior.mat'), 'Behavior'); B = B.Behavior;
T = load(fullfile(ad, 'Tracking.mat'), 'Tracking'); T = T.Tracking;
names = cellstr(string(P.roi_names));
polys = cell(1, numel(names));
for j = 1:numel(names)
    if isfield(B, 'Spatial') && isfield(B.Spatial, names{j}) && isfield(B.Spatial.(names{j}), 'ROI')
        polys{j} = double(B.Spatial.(names{j}).ROI);         % Sam's script: the primary source
    else
        polys{j} = double(P.roi{j});
    end
end
R.rois = struct('names', {names}, 'mp4', {polys}, 'px2cm', double(P.px2cm));
xy = double(T.Smooth.MidBack).';
n = min(size(xy, 1), double(R.NumFrames));
xy = xy(1:n, :);
frame = (1:n)';
ok = all(isfinite(xy), 2);
t = (frame - 1) / 49.972;
spd = fplot.freeze_rule(t, xy, ok, double(P.px2cm));
fz = logical(B.Freezing.Vector(:));
frz = false(n, 1);
frz(1:min(n, numel(fz))) = fz(1:min(n, numel(fz)));
Q = struct('frame', frame, 't', t, 'ok', ok, 'freezing', frz, 'speed_cm_s', spd, 'MidBack', xy.', ...
    'params', struct('MaxJump', 35), 'minStepCm', 0.5);
qtFile = ad;
end
%

% SV, December 5, 2026: I changed
% function [pokes, rewards, file] = readRewards(folder, stamp, rigFile, frameTimes, fps)
% to this (+ tol, s between the reward log's stamp and the camera's; 5 as before):
function [pokes, rewards, file] = readRewards(folder, stamp, rigFile, frameTimes, fps, tol)
if nargin < 6, tol = 5; end
%
% Poke and pump frames from <ID>_reward_data_YYYYMMDD_HHMMSS.txt (the stamp = camera start, as in the video name).
% Same parsing as the video info bar (fcxd_build_encode_job.loadRewardLog, FCXD_SVv1): times from the start_ttl
% line, plus (rewardArduino_on - camera_on); poke = IR beam goes to state 0 (broken); reward = a pump on (state 0)
% that is followed by off (state 1). Seconds since camera_on -> the first frame at or after that time.
pokes = zeros(0, 1); rewards = zeros(0, 1); file = '';
tok = regexp(stamp, 'camera_(\d{4}-\d{2}-\d{2}_\d{2}-\d{2}-\d{2})', 'tokens', 'once');
if isempty(tok), return; end
tCam = datenum(tok{1}, 'yyyy-mm-dd_HH-MM-SS');
% the log's stamp can be a second before the camera's (Fib.PMA_07 TrainD2: 16:34:29 vs 16:34:30): take the
% nearest log within 5 s
f = dir(fullfile(folder, '*_reward_data_*.txt'));
best = Inf;
for i = 1:numel(f)
    s = regexp(f(i).name, '_reward_data_(\d{8}_\d{6})\.txt$', 'tokens', 'once');
    if isempty(s), continue; end
    dtSec = abs(datenum(s{1}, 'yyyymmdd_HHMMSS') - tCam) * 86400;
    % SV, December 5, 2026: I changed
    % if dtSec <= 5 && dtSec < best, best = dtSec; file = fullfile(folder, f(i).name); end
    % to this (tol):
    if dtSec <= tol && dtSec < best, best = dtSec; file = fullfile(folder, f(i).name); end
    %
end
if isempty(file), return; end
T = load(rigFile, 'ts');
ts = T.ts;
if ~isfield(ts, 'rewardArduino_on') || isempty(ts.rewardArduino_on) || isempty(ts.camera_on), return; end
offset = etime(ts.rewardArduino_on, ts.camera_on);
lines = splitlines(fileread(file));
ttl0 = [];
pumpOn = [];
pokeT = []; rewT = []; wasBroken = false;
for i = 1:numel(lines)
    L = strtrim(lines{i});
    if isempty(L), continue; end
    try
        rec = jsondecode(L);
    catch
        continue;          % a reset line before reward_fcxd_ready etc.
    end
    if ~isfield(rec, 'pin_name') || ~isfield(rec, 'time'), continue; end
    if isempty(ttl0)
        if strcmp(rec.pin_name, 'start_ttl'), ttl0 = double(rec.time); else, ttl0 = 0; end
    end
    t = offset + (double(rec.time) - ttl0) / 1000;
    switch rec.pin_name
        case 'IR_beam_check'
            broken = rec.state == 0;
            if broken && ~wasBroken, pokeT(end + 1, 1) = t; end %#ok<AGROW>
            wasBroken = broken;
        case 'reward_delivery'
            if rec.state == 0
                pumpOn = t;
            elseif ~isempty(pumpOn)
                rewT(end + 1, 1) = pumpOn; %#ok<AGROW>
                pumpOn = [];
            end
    end
end
pokes = toFrames(pokeT, frameTimes, fps);
rewards = toFrames(rewT, frameTimes, fps);
end

% SV, November 26, 2026: I added
function w = shockWindows(R)
% Each shock [on off] in s since ts.camera_on, the clock of QT.t, exactly as the Run tab builds them (v1.7.4:
% FCXD_SVv1.windowsSec, FcxdLiveTracker.pretendWindows with csDur). A window still open at the end = Inf.
%   training: ts.us_on to ts.us_off (the shock pin's own times)
%   no shock (Retr): tone start + cs_dur - us_dur to tone start + cs_dur; a tone with no logged end = Inf
% Empty when the file has no ts clock (or no cs_dur on a day without shocks): the cue-frame rule then stays.
w = zeros(0, 2);
if ~isfield(R, 'ts') || ~isfield(R.ts, 'camera_on') || isempty(R.ts.camera_on), return; end
c0 = datenum(double(R.ts.camera_on(1, :)));
sec = @(x) (datenum(double(x)) - c0) * 86400;
if isfield(R.ts, 'us_on') && ~isempty(R.ts.us_on)
    on = sec(R.ts.us_on);
    off = Inf(size(on));
    if isfield(R.ts, 'us_off') && ~isempty(R.ts.us_off)
        n = min(numel(on), size(R.ts.us_off, 1));
        off(1:n) = sec(R.ts.us_off(1:n, :));
    end
    w = [on(:), off(:)];
elseif isfield(R, 'cs_dur') && isfield(R.ts, 'csp_on') && ~isempty(R.ts.csp_on)
    usDur = 2;
    if isfield(R, 'us_dur') && isfinite(R.us_dur) && R.us_dur > 0, usDur = double(R.us_dur); end
    csDur = double(R.cs_dur);
    on = sec(R.ts.csp_on);
    nOff = 0;
    if isfield(R.ts, 'csp_off'), nOff = size(R.ts.csp_off, 1); end
    w = [max(on(:), on(:) + csDur - usDur), on(:) + csDur];
    w(nOff + 1:end, :) = Inf;
end
end
%

function f = toFrames(t, frameTimes, fps)
if isempty(t), f = zeros(0, 1); return; end
if isempty(frameTimes)
    f = floor(t * fps) + 1;
else
    f = arrayfun(@(x) find(frameTimes >= x, 1), t, 'UniformOutput', false);
    f(cellfun(@isempty, f)) = {NaN};
    f = cell2mat(f);
end
f = f(:);
end

function [mouse, group, day] = parseId(id)
% Subject_group_Day_Initials_MonDD, where the group part is optional (Fib.PMA_01_TrainD2_SV_Nov16).
% SV, December 9, 2026: I changed
% mouse = ''; group = ''; day = '';
% p = strsplit(id, '_');
% iDay = find(~cellfun(@isempty, regexpi(p, '^(Hab|Train|Retr|Ext|Test)', 'once')), 1);
% if isempty(iDay), return; end
% day = p{iDay};
% before = p(1:iDay - 1);
% if ~isempty(before) && any(strcmpi(before{end}, {'sham', 'tms'}))
%     group = lower(before{end});
%     before(end) = [];
% end
% mouse = strjoin(before, '_');
% mouse = fplot.mouse_name(mouse);      % SV, November 29, 2026: I added (Fib.PMA_1 = Fib.PMA_01, Sam's pick B)
% to this (FCXD_Plot_SVv1.5.0, free day tags: fplot.parse_id, the same rule as before plus core 1.7.8's free tag,
% kept in one place. No day found = no mouse, as here before):
[mouse, group, day] = fplot.parse_id(id);
if isempty(day), mouse = ''; end
%
end

% SV, December 8, 2026: I added
function V = readShockReview(folder, stamp)
% Sam's shock review for one run (core 1.7.8 writes <session>\QuickTrack\shock_review.json). Only the shocks he
% changed matter here: .sam '' = he left the computer's verdict. A review of another run in the same folder (its
% video name holds another camera start) is not used. Nothing is written.
V = struct('onFrame', zeros(0, 1), 'tone', zeros(0, 1), 'sam', {cell(0, 1)});
f = fullfile(folder, 'QuickTrack', 'shock_review.json');
if ~isfile(f), return; end
try
    J = jsondecode(fileread(f));
    if isfield(J, 'video') && ~isempty(stamp) && ~contains(char(J.video), stamp), return; end
    if ~isfield(J, 'shocks') || isempty(J.shocks), return; end
    sh = J.shocks;
    if iscell(sh), sh = [sh{:}]; end      % jsondecode gives a cell when the shocks' fields differ
    n = numel(sh);
    on = NaN(n, 1); tn = zeros(n, 1); sam = repmat({''}, n, 1);
    for k = 1:n
        on(k) = double(sh(k).on_frame);
        if isfield(sh(k), 'tone') && ~isempty(sh(k).tone), tn(k) = double(sh(k).tone); end
        s = lower(strtrim(char(string(sh(k).sam))));
        if any(strcmp(s, {'avoided', 'shocked'})), sam{k} = s; end
    end
    V = struct('onFrame', on, 'tone', tn, 'sam', {sam});
catch
    % an unreadable review is left out, and the computer's verdicts stand
end
end
%

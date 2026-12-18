function job = fcxd_start_encode(s)
%FCXD_SVv1_START_ENCODE  Queue the background video job for one finished session.
%   Returns right away. The job (fcxd_job.ps1) runs at BelowNormal priority,
%   one at a time, and keeps running even if MATLAB is closed.
%
%   s fields:
%     prefix      exp_ID
%     mat, txt    session files ('' for txt if the reward Arduino was off)
%     avi         raw video
%     ffmpeg, ffprobe
%     resolution, codec, crf, preset   (same meaning as preprocess_pma_videos_SVv4)
%     infoBarStyle 'sleek' (default) or 'classic' (the original bar)
%     beamBrokenState  IR_beam_check state that means "beam broken" (0 default)
%     readRate    0 = full speed; e.g. 1.5 = read the raw video at most 1.5x
%                 real time (keeps the disk free for a session that is recording)
%     archiveDir  where the raw .avi is moved after the .mp4 checks out ('' = leave)
%     copyTo      Box folder ('' = no copy)
%     copyFiles   cell of extra files to copy (.mat, .txt, .wav)
%     copyRaw     true = also copy the raw .avi to Box
%     copyRawTo   (v1.6.2) Box folder for the raw .avi ('' = copyTo)
%     expectedFrames  frames in the raw .avi
%     launch      false = write the job files only (for testing). Default true.
%     controlDir  folder for pause.flag / recording.json / cpu.json
%                 (default %LOCALAPPDATA%\FCXD_SVv1; tests use their own)  (v1.5.5)
%     infoBarStyle 'none' = "Camera only": no info bar (v1.5.5)
%     jobId, jobDir   (v1.6.1) the job's name and the folder for its job/status notes; with them,
%                 workDir is this job's own scratch folder, which the job deletes when it is done
%
%     statsBar, liveMat, roiColors  (v1.6.4) the bottom stats bar (live tracking numbers) under the
%                 picture: on when statsBar is true and liveMat is the session's live track
%
%   job fields: jobFile, statusPath, outPath, progressPath, nFrames
%               note  (v1.7.4) '' or a line for the app's log (e.g. why the map keeps no bars)

if ~isfield(s, 'launch'), s.launch = true; end
if ~isfield(s, 'readRate'), s.readRate = 0; end

session.prefix = s.prefix;
session.mat    = s.mat;
session.txt    = s.txt;
session.avi    = s.avi;
[~, aviName]   = fileparts(s.avi);
session.out    = fullfile(fileparts(s.mat), [aviName '_preprocessed.mp4']);
% SV, November 25, 2026: I added
% (v1.7.4) "Upload again" without the raw .avi (a Re-track from the .mp4 once the raw videos are gone): the job used to
% be built by probing the .avi, so it failed with "ffprobe failed ... No such file" and the map never got its bars, the
% activity-map PDF was not redone. Now, when the raw .avi is not there but the finished .mp4 is, the job is built from
% the .mp4 (its frames, rate and length) and only uploads: no compress step at all (J.args empty, J.uploadOnly), the
% raw .avi untouched because there is none. Then the frame check, the map's bars, Box (if set) and the PDF as before.
uploadOnly = ~isfile(s.avi) && isfile(session.out);
if uploadOnly, session.avi = session.out; end
note = '';
%

opt.ffmpeg     = s.ffmpeg;
opt.ffprobe    = s.ffprobe;
opt.resolution = s.resolution;
opt.codec      = s.codec;
opt.crf        = s.crf;
opt.preset     = s.preset;
if isfield(s, 'workDir') && ~isempty(s.workDir), opt.workDir = s.workDir; end
if isfield(s, 'infoBarStyle'),    opt.infoBarStyle = s.infoBarStyle;       else, opt.infoBarStyle = 'sleek'; end
if isfield(s, 'beamBrokenState'), opt.beamBrokenState = s.beamBrokenState; else, opt.beamBrokenState = 0; end
% SV, November 13, 2026: I added
% (v1.6.4) the bottom stats bar: statsBar (Video jobs box), liveMat (quicktrack\*_live_quicktrack.mat),
% roiColors (struct, ROI name -> [r g b] 0-255, the colours the ROIs were drawn in)
if isfield(s, 'statsBar'),  opt.statsBar = s.statsBar;   else, opt.statsBar = false; end
if isfield(s, 'liveMat'),   opt.liveMat = s.liveMat;     else, opt.liveMat = ''; end
if isfield(s, 'roiColors'), opt.roiColors = s.roiColors; else, opt.roiColors = []; end
%

b = fcxd_build_encode_job(session, opt);

args = b.args(2:end);
if s.readRate > 0
    k = find(strcmp(args, '-i'), 1);
    args = [args(1:k-1), {'-readrate', sprintf('%g', s.readRate)}, args(k:end)];
end

% SV, November 13, 2026: I changed
% jobDir = fullfile(b.workDir, 'jobs');
% if ~isfolder(jobDir), mkdir(jobDir); end
% id = [s.prefix '_' datestr(now, 'yyyymmdd_HHMMSS')];
% to this:
% (v1.6.1: one jobs folder per PC, and a scratch folder per job, given by FCXD_SVv1)
ownScratch = isfield(s, 'jobDir') && ~isempty(s.jobDir);
if ownScratch, jobDir = s.jobDir; else, jobDir = fullfile(b.workDir, 'jobs'); end
if ~isfolder(jobDir), mkdir(jobDir); end
if isfield(s, 'jobId') && ~isempty(s.jobId), id = s.jobId; else, id = [s.prefix '_' datestr(now, 'yyyymmdd_HHMMSS')]; end
%

J = struct();
J.id             = id;
J.prefix         = s.prefix;
J.ffmpeg         = s.ffmpeg;
J.ffprobe        = s.ffprobe;
J.args           = args;
J.tmpPath        = b.tmpPath;
J.outPath        = b.outPath;
J.logPath        = b.logPath;
J.rawPath        = s.avi;
J.expectedFrames = s.expectedFrames;
J.archiveDir     = s.archiveDir;
J.copyTo         = s.copyTo;
J.copyFiles      = s.copyFiles(:)';
J.copyRaw        = logical(s.copyRaw);
% SV, November 13, 2026: I added  (v1.6.2: where the raw .avi goes in Box; '' = with the rest, as before)
J.copyRawTo      = '';
if isfield(s, 'copyRawTo'), J.copyRawTo = s.copyRawTo; end
%
J.statusPath     = fullfile(jobDir, [id '_status.json']);
% SV, November 13, 2026: I added
% (v1.6.1) progress file for the Video jobs table; scratchDir = deleted by the job when it is done
J.progressPath   = b.progressPath;
if ownScratch, J.scratchDir = b.workDir; else, J.scratchDir = ''; end
%
% SV, November 12, 2026: I added  (v1.5.7: the message says whether the info bar is added)
if strcmpi(opt.infoBarStyle, 'none')
    J.compressMsg = 'Compressing video (camera only, no info bar)';
else
    J.compressMsg = 'Compressing video + adding info bar';
    if isfield(b, 'silentTones') && b.silentTones
        J.compressMsg = [J.compressMsg ' (tones silent)'];
    end
end
%
% SV, November 13, 2026: I added  (v1.6.4)
if isfield(b, 'statsBar') && b.statsBar
    J.compressMsg = [J.compressMsg ' + stats bar'];
end
%
% SV, December 8, 2026: I added  (v1.7.8: the Video jobs row's "Info bar" pill reads this; older jobs: compressMsg)
J.infoBar = ~strcmpi(opt.infoBarStyle, 'none');
%
% SV, November 25, 2026: I added
% (v1.7.4) an upload-only job never compresses: no ffmpeg arguments, and fcxd_job.ps1 refuses to make a video for it
J.uploadOnly = uploadOnly;
mt = 0; mb = 0; ms = 0;              % the map's bars from the .mp4: top, bottom, the bottom bar's timelines
if isfield(b, 'topH'), mt = b.topH; mb = b.botH; end
if isfield(b, 'stripH'), ms = b.stripH; end
if uploadOnly
    J.args = {};
    J.compressMsg = 'Using the existing .mp4 (no raw .avi on this PC)';
    % the .mp4 was made earlier, maybe with other Video settings, so its bars are read from its height: today's top +
    % bottom bar, today's top bar alone, or one top bar no taller than today's (an .mp4 from before v1.6.9, e.g.
    % TrainD1 of 2026-11-13: 556 px = 480 + a 76-px top bar). Anything else: no bars on the map, and the log says so
    % (a strip of the picture must never go on the map)
    res = sscanf(lower(char(opt.resolution)), '%dx%d');
    h = mp4Height(s.ffprobe, session.out);
    extra = NaN; if numel(res) == 2, extra = h - res(2); end
    if extra == mt + mb
        % made with today's settings
    elseif extra == mt
        mb = 0; ms = 0;
    elseif extra > 0 && extra < mt && ~strcmpi(opt.infoBarStyle, 'none')
        note = sprintf('%s: the .mp4 (%g px high) was made with older Video settings; its %g-px top bar goes on the QuickTrack map', ...
            s.prefix, h, extra);
        mt = extra; mb = 0; ms = 0;
    else
        note = sprintf(['%s: the .mp4 is %g px high, a layout the Video settings don''t make now, so its info bars are ' ...
            'not put on the QuickTrack map'], s.prefix, h);
        mt = 0; mb = 0; ms = 0;
    end
    % SV, December 8, 2026: I added  (v1.7.8: the existing .mp4 has an info bar when it is taller than the camera picture)
    if isfinite(extra), J.infoBar = extra > 0; else, J.infoBar = []; end
    %
end
%
% SV, November 18, 2026: I added
% (v1.6.8, Sam: "for the quicktrack image that is saved, you can add the completed experiment info bars at top and
% bottom"; picks A (full size) + "when the video is made") s.mapClean = the map without its pill (the app's work
% folder), s.mapOut = the quicktrack\ map. After the frame check the job takes the .mp4's last frame, cuts its top
% and bottom bars, enlarges them to the map's width and stacks bar / map / bar into mapOut (fcxd_job.ps1). The
% clean copy moves into this job's scratch folder, so it goes when the job is done.
J.mapClean = ''; J.mapOut = ''; J.mapFilter = '';
% SV, November 25, 2026: I changed
% if isfield(s, 'mapClean') && ~isempty(s.mapClean) && isfile(s.mapClean) && isfield(s, 'mapOut') && ~isempty(s.mapOut) && ...
%         isfield(b, 'topH') && b.topH + b.botH > 0
% to this:  (v1.7.4: the bars as read above, mt / mb: for an upload-only job, from the .mp4 itself)
if isfield(s, 'mapClean') && ~isempty(s.mapClean) && isfile(s.mapClean) && isfield(s, 'mapOut') && ~isempty(s.mapOut) && ...
        mt + mb > 0
%
    try
        mc = s.mapClean;
        if ownScratch
            if ~isfolder(b.workDir), mkdir(b.workDir); end
            mc = fullfile(b.workDir, 'map_clean.png');
            movefile(s.mapClean, mc, 'f');
        end
        info = imfinfo(mc);
        J.mapClean = mc; J.mapOut = s.mapOut;
        % SV, November 25, 2026: I changed
        % sh = 0; if isfield(b, 'stripH'), sh = b.stripH; end
        % J.mapFilter = fcxd_map_bars_filter(b.topH, b.botH, info.Width, info.Height, sh);   % (timelines on top)
        % to this:  (v1.7.4: mt / mb / ms = b's, or for an upload-only job read from the .mp4)
        J.mapFilter = fcxd_map_bars_filter(mt, mb, info.Width, info.Height, ms);   % (timelines on top)
        %
    catch
        J.mapClean = ''; J.mapOut = ''; J.mapFilter = '';
    end
end
%
% SV, November 12, 2026: I added
% (v1.5.10, Sam's pick A) the job waits for "Compress now" / "Upload now" (<id>_compress.go /
% <id>_upload.go next to its status file) when these are true
J.waitCompress = isfield(s, 'waitCompress') && isequal(logical(s.waitCompress), true);
J.waitUpload   = isfield(s, 'waitUpload') && isequal(logical(s.waitUpload), true);
%
% SV, November 19, 2026: I added
% (v1.6.9) quicktrackDir: the session's quicktrack\ folder, copied to <copyTo>\quicktrack\ after the map step (Sam:
% "make sure the quicktrack gets to box as well"); expDir / boxExpDir / expName: the experiment's folder on this PC and
% in Box, for the activity-map PDF (Sam: a row per day, a column per animal, kept up to date; '' = no PDF); holdMsg:
% the status while a held job waits ('' = Compress Hold's own; a stopped run says Keep run / Discard this run)
J.quicktrackDir = ''; if isfield(s, 'quicktrackDir'), J.quicktrackDir = s.quicktrackDir; end
J.expDir = '';        if isfield(s, 'expDir'), J.expDir = s.expDir; end
J.boxExpDir = '';     if isfield(s, 'boxExpDir'), J.boxExpDir = s.boxExpDir; end
J.expName = '';       if isfield(s, 'expName'), J.expName = s.expName; end
J.holdMsg = '';       if isfield(s, 'holdMsg'), J.holdMsg = s.holdMsg; end
%
% SV, November 12, 2026: I added
if isfield(s, 'controlDir') && ~isempty(s.controlDir)
    J.controlDir = s.controlDir;
else
    J.controlDir = fullfile(getenv('LOCALAPPDATA'), 'FCXD_SVv1');
end
%

jobFile = fullfile(jobDir, [id '_job.json']);
writeText(jobFile, jsonencode(J));
writeText(J.statusPath, jsonencode(struct('state', 'queued', ...
    'message', 'Starting', 'prefix', s.prefix, 'outPath', b.outPath, 'rawPath', s.avi)));

job = struct('jobFile', jobFile, 'statusPath', J.statusPath, 'outPath', b.outPath, ...
    'progressPath', b.progressPath, 'nFrames', b.nFrames, 'prefix', s.prefix);
job.note = note;   % SV, November 25, 2026: I added (v1.7.4, see the header)

if s.launch
    ps1 = fullfile(fileparts(mfilename('fullpath')), 'fcxd_job.ps1');
    cmd = sprintf(['start "FCXD_SVv1 video job" /MIN /BELOWNORMAL powershell.exe -NoProfile ' ...
        '-ExecutionPolicy Bypass -WindowStyle Hidden -File "%s" -JobFile "%s"'], ps1, jobFile);
    [st, out] = system(cmd);
    if st ~= 0
        error('fcxd:jobStart', 'Could not start the video job: %s', out);
    end
end
end

function writeText(p, txt)
fid = fopen(p, 'w', 'n', 'UTF-8');
if fid < 0, error('fcxd:write', 'Could not write %s', p); end
fwrite(fid, txt, 'char');
fclose(fid);
end

% SV, November 25, 2026: I added
function h = mp4Height(ffprobe, p)
% (v1.7.4) the picture height of a finished .mp4, NaN if ffprobe cannot read it
h = NaN;
[st, out] = system(sprintf('"%s" -v error -select_streams v:0 -show_entries stream=height -of csv=p=0 "%s"', ffprobe, p));
v = str2double(strtrim(out));
if st == 0 && isfinite(v), h = v; end
end
%

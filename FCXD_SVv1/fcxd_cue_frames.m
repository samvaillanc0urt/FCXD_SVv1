function cueframes = fcxd_cue_frames(matPath, NumFrames, fps, prefix)
%FCXD_CUE_FRAMES  Same output as calcCueFrames_batch_SVv4 (PMA repo, step 4),
%   done right after the session instead of by hand:
%     <prefix>_csp_cue_frames.csv  (+ _csm_, _us_, _laser_ when present)
%     N x 2 [onset offset] video frames, no header
%   and appends cueframes + NumFrames to the rig .mat.
%   Frame of a cue t s after ts.camera_on:
%     * FCXD_SVv1 1.1+ (.mat has complete session_info.frame_times): from the
%       real time of every frame, frame = round(interp1(frame_times, 0:N-1, t)).
%       Same numbering as calcCueFrames: a frame taken exactly k/fps after
%       camera_on gives k.
%     * older .mat files: calcCueFrames' rule, frame = round(t * fps). The
%       camera really runs at ~49.973 fps, so with fps = 50 this drifts
%       ~0.7 s late by the end of a 23-min session.
%   Cues that don't fit inside the video are dropped; offset = onset + mean
%   duration. The rule used is saved in session_info.cueframes_method.
%   NumFrames = frames in the video (raw .avi and .mp4 have the same frames).

if nargin < 3 || isempty(fps), fps = 50; end
folder = fileparts(matPath);
% SV, November 12, 2026: I changed
% if nargin < 4 || isempty(prefix), [~, prefix] = fileparts(folder); end
% to this:
% (fileparts cut a folder name at its last dot: "Fib.PMA_4_..." became "Fib")
if nargin < 4 || isempty(prefix), [~, prefix, ex] = fileparts(folder); prefix = [prefix ex]; end
%
% SV, November 12, 2026: I changed
% S = load(matPath, 'ts', 'session_info');
% to this:
% (old FCXD .mat files have no session_info: load only what is there, no warning)
w = whos('-file', matPath);
S = load(matPath, w(ismember({w.name}, {'ts', 'session_info'})).name);
%
ts = S.ts;
ft = [];
if isfield(S, 'session_info') && all(isfield(S.session_info, {'frame_times', 'frame_times_complete'})) && ...
        S.session_info.frame_times_complete && numel(S.session_info.frame_times) == NumFrames
    ft = double(S.session_info.frame_times(:));
end
if isempty(ft)
    toFrame = @(t) round(t * fps);
    method = sprintf('round(t * %g), t = s after camera_on (calcCueFrames rule; no frame times)', fps);
else
    toFrame = @(t) round(interp1(ft, (0:numel(ft) - 1)', t, 'linear', 'extrap'));
    method = 'session_info.frame_times (real time of every frame)';
end
cueframes = struct();
kinds = {'csp', 'CSp', 'csp_on', 'csp_off'; 'csm', 'CSm', 'csm_on', 'csm_off'; ...
         'us', 'US', 'us_on', 'us_off'; 'laser', 'laser', 'laser_on', 'laser_off'};
vid0 = datenum(double(ts.camera_on));
for k = 1:size(kinds, 1)
    on = ts.(kinds{k, 3});
    off = ts.(kinds{k, 4});
    if isempty(on), continue; end
    n = min(size(on, 1), size(off, 1));
    tOn  = (datenum(double(on(1:n, :)))  - vid0) * 86400;
    tOff = (datenum(double(off(1:n, :))) - vid0) * 86400;
    fr = [toFrame(tOn(:)), toFrame(tOff(:))];
    inRange = fr(:, 1) >= 1 & fr(:, 2) <= NumFrames;
    cueframes.([kinds{k, 2} '_dropped']) = sum(~inRange);
    fr = fr(inRange, :);
    if isempty(fr)
        warning('fcxd:cueFrames', 'Every %s cue falls outside the video: no csv written.', kinds{k, 1});
        continue;
    end
    meandif = round(mean(fr(:, 2) - fr(:, 1)));
    fr = [fr(:, 1), fr(:, 1) + meandif];
    writematrix(fr, fullfile(folder, [prefix '_' kinds{k, 1} '_cue_frames.csv']));
    cueframes.(kinds{k, 2}) = fr;
end
save(matPath, 'cueframes', '-append');
save(matPath, 'NumFrames', '-append');
if isfield(S, 'session_info')
    session_info = S.session_info;
    session_info.cueframes_method = method;
    save(matPath, 'session_info', '-append');
end
end

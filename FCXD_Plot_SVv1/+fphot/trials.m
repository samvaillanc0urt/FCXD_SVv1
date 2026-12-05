function [Z, info] = trials(P, events, pre, post, base, fps, chan)
% FPHOT.TRIALS  Event-aligned trials, each z-scored to its own baseline (calc_zall.m, line for line).
%
%   [Z, info] = fphot.trials(P, events, pre, post, base, fps)
%   [Z, info] = fphot.trials(..., chan)       chan 1 (default) = 465, 2 = 560
%   P        fphot.session (frame2fp, corrected, corrected2)
%   events   E x 2 video frames (fphot.events; column 1 is the event)
%   pre/post seconds of trace before and after the event (TRANGE_pre, TRANGE_post)
%   base     baseline [from to] in s RELATIVE TO THE EVENT (the menu's numbers). calc_zall counts it from the
%            window's start, so BASELINE_PER = base + pre.
%   fps      the session's video rate (calc_zall's beh_fps)
%   Z        trials x samples; sample k is at -pre + (k-1) * (pre + post) / (size(Z, 2) - 1) s, the scripts' axis
%            (linspace(-pre, post, size(Z, 2)))
%
% Kept from calc_zall so the numbers are the scripts' numbers: windows are cut in video frames and then looked up
% in frame2fp; every trial gets the shortest window; past the last frame the lookup grows by 2 samples per frame;
% the baseline's mean and SD are taken on the corrected signal, not z-scored. A run of identical baseline samples
% (SD 0) gives Inf or NaN, as there.
% Not in calc_zall (1.1.2): a trial whose trace or baseline starts in the recording's first 3 s (before P.firstSample),
% or before the recording started, is left out (info.n_start), because of the spike every recording opens with.
%
% SV, December 2, 2026: I added this file (FCXD_Plot_SVv1.1.0, the Photometry view; ported from the first
% Photometry tab's pma.photometry_trials, which matched calc_zall on 1438 of 1440 traces bit for bit).

if nargin < 7 || isempty(chan), chan = 1; end
if chan == 2, sig = P.corrected2; else, sig = P.corrected; end
beh_fps = fps;
beh2fp = double(P.frame2fp);
baseline = base + pre;
info = struct('n_events', size(events, 1), 'epoc_length', [], 'fp_windows', [], 'baseline_windows', []);
if isempty(events) || isempty(sig), Z = zeros(0, 0); return; end

ts1 = round(events(:, 1) - (pre * beh_fps));
ts2 = round(events(:, 2) + (post * beh_fps));
beh_ts = [ts1, ts1 + min(ts2 - ts1)];

temp = beh2fp;
if beh2fp(end) < length(sig)
    x = (length(sig) - beh2fp(end)) / 2;
    for i = size(beh2fp, 2) + 1 : size(beh2fp, 2) + x
        temp(i) = temp(i - 1) + 2;
    end
    beh2fp = temp;
end
if beh_ts(end, 2) > length(sig)
    temp = beh2fp;
    for i = length(beh2fp) + 1 : beh_ts(end, 2)
        temp(1, i) = temp(1, i - 1) + 2;
    end
    beh2fp = temp;
end
if beh_ts(end, 2) > length(beh2fp)
    beh_ts(end, :) = [];
end
beh_ts(find(beh_ts < 0), :) = []; %#ok<FNDSB>   (calc_zall's row/linear index mix, kept)
if isempty(beh_ts), Z = zeros(0, 0); return; end
% SV, December 4, 2026: I added (Sam: the recording's first 3 s hold a sharp spike). A trial whose trace or baseline
% starts before P.firstSample is left out, before the windows are cut, so it can't shorten the others. That also
% drops trials from before the recording started (frame2fp holds those frames at sample 1). info.n_start counts them.
info.n_start = 0;
if isfield(P, 'firstSample') && P.firstSample > 1
    st = min(beh_ts(:, 1), round(beh_ts(:, 1) + baseline(1) * beh_fps));
    early = st >= 1 & reshape(beh2fp(max(st, 1)), [], 1) < double(P.firstSample);
    info.n_start = sum(early);
    beh_ts(early, :) = [];
    if isempty(beh_ts), Z = zeros(0, 0); return; end
end
%

fp_ts = round(beh2fp(beh_ts));
if size(beh_ts, 1) == 1, fp_ts = fp_ts(:)'; end
dur = fp_ts(:, 2) - fp_ts(:, 1);
fp_ts = [fp_ts(:, 1), fp_ts(:, 1) + min(dur)];
epoc_length = min(dur) + 1;

bl_beh = round([beh_ts(:, 1) + (baseline(1) * beh_fps), beh_ts(:, 1) + (baseline(2) * beh_fps)]);
bl_beh(bl_beh(:, 1) <= 0, :) = [];
if isempty(bl_beh), Z = zeros(0, 0); return; end
bl_fp = beh2fp(bl_beh);
if size(bl_beh, 1) == 1, bl_fp = bl_fp(:)'; end
bdur = bl_fp(:, 2) - bl_fp(:, 1);
bl_fp = [bl_fp(:, 1), bl_fp(:, 1) + min(bdur)];

% (a window past the end of the recording can't be cut: such trials are left out, the scripts would stop with an
% index error)
ok = fp_ts(1:size(bl_fp, 1), 2) <= numel(sig) & bl_fp(:, 2) <= numel(sig) & fp_ts(1:size(bl_fp, 1), 1) >= 1;
Z = zeros(size(bl_beh, 1), epoc_length);
for i = 1:size(Z, 1)
    if ~ok(i), Z(i, :) = NaN; continue; end
    b = sig(bl_fp(i, 1):bl_fp(i, 2));
    Z(i, :) = (sig(fp_ts(i, 1):fp_ts(i, 2)) - mean(b)) / std(b);
end
Z = Z(ok, :);
info.epoc_length = epoc_length;
info.fp_windows = fp_ts(ok, :);
info.baseline_windows = bl_fp(ok, :);
end

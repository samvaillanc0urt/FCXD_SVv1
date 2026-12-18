function W = tms_whole(T, blSec, binEdgesMin, smoothSec, useSecond)
% FPHOT.TMS_WHOLE  One TMS recording's whole session, z-scored once to the seconds before its first train (v8's
% whole-session page, after Gongwer et al. 2026, Cell, Fig 2H-J).
%
%   W = fphot.tms_whole(T)                                  T = fphot.tms_block
%   W = fphot.tms_whole(T, blSec, binEdgesMin, smoothSec)   v8: 5 s, 0:2:10 min, 0.2 s
%   W = fphot.tms_whole(..., true)                           the second colour (T.corrected2)
%   blSec can also be struct('win', [-60 0; 600 660]) = windows in s from the first train, pooled into one mean and
%   SD, or struct('whole', true) = the whole trace (SV, December 7, 2026, Sam's own baseline)
%
% v8's tms_whole_session for one recording:
%  - Lone pulses at the start that aren't part of the regular trains are dropped (tms_regular_trains: while the
%    first gap is over twice the median gap). Time 0 = the first regular train.
%  - z = (trace - mean of the blSec before time 0) / std of it.
%  - AUC (trapz, z.s) over that baseline ("BL") and each bin; a bin the recording doesn't reach stays NaN.
%  - The display trace is a moving mean of smoothSec (display only; the AUCs use z unsmoothed).
%
% W fields
%   ok, why        false + the reason when there isn't blSec of recording before the first train
%   t              1 x n, s from the first train
%   z              1 x n, smoothed z (for the plot)
%   auc            1 x (1 + bins): BL, then each bin
%   binLabels      {'BL', '0-2', ...}
%   onsets         the regular trains, s from the first
%   nDropped       lone pulses left out at the start
%   blWin, blWhole the baseline used: its windows (s from the first train) and whether it was the whole trace
%   zRaw           1 x n, z before the smoothing (SV, December 7, 2026: I added, for First 10 trains' areas)
%   trainDur       how long a train lasts, s (99th percentile of T.pulseRel; NaN without it) (SV, December 7, 2026)
%
% SV, December 5, 2026: I added this file (FCXD_Plot_SVv1.1.3, the TMS tab).

if nargin < 2 || isempty(blSec), blSec = 5; end
if nargin < 3 || isempty(binEdgesMin), binEdgesMin = 0:2:10; end
if nargin < 4 || isempty(smoothSec), smoothSec = 0.2; end
if nargin < 5, useSecond = false; end
nBins = numel(binEdgesMin) - 1;
% SV, December 7, 2026: I changed
% W = struct('ok', false, 'why', '', 't', [], 'z', [], 'auc', nan(1, nBins + 1), ...
%     'binLabels', {[{'BL'}, arrayfun(@(b) sprintf('%g-%g', binEdgesMin(b), binEdgesMin(b + 1)), 1:nBins, ...
%     'UniformOutput', false)]}, 'onsets', [], 'nDropped', 0);
% to this (+ the baseline used: its windows and whether it was the whole trace):
% SV, December 7, 2026: I changed
% W = struct('ok', false, 'why', '', 't', [], 'z', [], 'auc', nan(1, nBins + 1), ...
%     'binLabels', {[{'BL'}, arrayfun(@(b) sprintf('%g-%g', binEdgesMin(b), binEdgesMin(b + 1)), 1:nBins, ...
%     'UniformOutput', false)]}, 'onsets', [], 'nDropped', 0, 'blWin', [], 'blWhole', false);
% to this (+ zRaw, the z before smoothing, for First 10 trains' areas of each train, and trainDur, how long a train
% lasts, for its bands):
W = struct('ok', false, 'why', '', 't', [], 'z', [], 'auc', nan(1, nBins + 1), ...
    'binLabels', {[{'BL'}, arrayfun(@(b) sprintf('%g-%g', binEdgesMin(b), binEdgesMin(b + 1)), 1:nBins, ...
    'UniformOutput', false)]}, 'onsets', [], 'nDropped', 0, 'blWin', [], 'blWhole', false, 'zRaw', [], ...
    'trainDur', NaN);
%
%
sig = T.corrected;
if useSecond, sig = T.corrected2; end
if isempty(sig) || isempty(T.trains), W.why = 'no trace or no trains'; return; end

[onsets, W.nDropped] = regularTrains(T.trains);
t = (0:numel(sig) - 1) / T.fs - onsets(1);
% SV, December 7, 2026: I changed
% if t(1) > -blSec
%     W.why = sprintf('only %.1f s of recording before the first train (needs %g s of baseline)', -t(1), blSec);
%     return;
% end
% sig = double(sig(:)');
% blMask = t >= -blSec & t < 0;
% z = (sig - mean(sig(blMask))) / std(sig(blMask));
% W.auc(1) = trapz(t(blMask), z(blMask));
% to this (Sam, 2026-12-07: "I want to be able to set my own baseline ... It may even be a good idea to include in
% the baseline the section after the TMS pulses ... other researchers who baseline the entire session": blSec is
% v8's number, or windows in s from the first train pooled into one mean and SD, or the whole trace; BL's AUC is the
% sum of each window's, so the gap between two windows never counts):
bl = baselineSpec(blSec);
sig = double(sig(:)');
if bl.whole
    win = t([1 end]);
else
    win = bl.win;
    for k = 1:size(win, 1)
        if win(k, 1) < t(1) || win(k, 2) > t(end)
            if bl.v8
                W.why = sprintf('only %.1f s of recording before the first train (needs %g s of baseline)', -t(1), blSec);
            else
                W.why = sprintf('the baseline %g to %g s is outside the recording (%.1f to %.1f s from the first train)', ...
                    win(k, 1), win(k, 2), t(1), t(end));
            end
            return;
        end
    end
end
blMask = false(size(t));
for k = 1:size(win, 1), blMask = blMask | (t >= win(k, 1) & t < win(k, 2)); end
if bl.whole, blMask(:) = true; end
z = (sig - mean(sig(blMask))) / std(sig(blMask));
W.auc(1) = 0;
for k = 1:size(win, 1)
    m = t >= win(k, 1) & t < win(k, 2);
    if bl.whole, m(:) = true; end
    W.auc(1) = W.auc(1) + trapz(t(m), z(m));
end
W.blWin = win;
W.blWhole = bl.whole;
%
for b = 1:nBins
    lo = binEdgesMin(b) * 60;
    hi = binEdgesMin(b + 1) * 60;
    if t(end) >= hi
        m = t >= lo & t <= hi;
        W.auc(b + 1) = trapz(t(m), z(m));
    end
end
fs = 1 / median(diff(t));
W.t = t;
W.z = movmean(z, max(1, round(smoothSec * fs)));
W.zRaw = z;                                       % SV, December 7, 2026: I added (First 10 trains' areas)
% SV, December 7, 2026: I added (how long a train lasts: its pulses' times from the train's start, 99th percentile, so
% one stray pulse joined to a train doesn't stretch it; aiTBS = 1.84 s)
if isfield(T, 'pulseRel') && ~isempty(T.pulseRel)
    p = sort(T.pulseRel(:));
    W.trainDur = p(max(1, ceil(0.99 * numel(p))));
end
%
W.onsets = onsets(:)' - onsets(1);
W.ok = true;
end

% SV, December 7, 2026: I added
function bl = baselineSpec(b)
% the baseline asked for: a number = v8's seconds before the first train; a struct with win (k x 2, s from the first
% train) and whole (true = the whole trace)
bl = struct('win', zeros(0, 2), 'whole', false, 'v8', false);
if isnumeric(b) && isscalar(b)
    bl.win = [-b 0];
    bl.v8 = true;
    return;
end
if isfield(b, 'whole') && b.whole, bl.whole = true; return; end
bl.win = sortrows(reshape(b.win, [], 2));
end
%

function [onsets, nDropped] = regularTrains(onsets)
% v8's tms_regular_trains
onsets = sort(onsets(:))';
nDropped = 0;
if numel(onsets) < 3
    return
end
regularGap = median(diff(onsets));
while numel(onsets) >= 3 && onsets(2) - onsets(1) > 2 * regularGap
    onsets(1) = [];
    nDropped = nDropped + 1;
end
end

function [zall, traw, t, auc] = tms_trials(sig, fs, onsets, pre, post, baseline, aucWins)
% FPHOT.TMS_TRIALS  Train-aligned trials, each z-scored to its own baseline, and their AUCs (Sam's v8 maths).
%
%   [zall, traw, t, auc] = fphot.tms_trials(sig, fs, onsets, pre, post, baseline, aucWins)
%
%   sig        the corrected trace (fphot.tms_block T.corrected), fs its rate (Hz)
%   onsets     train starts on that trace's clock (s, T.trains)
%   pre, post  s before and after each train (v8 TRANGE_pre 2, TRANGE_post 8)
%   baseline   [start end] s from the train start (v8's default [-2 0])
%   aucWins    k x 2, AUC windows in s from the train start (v8 AUC_WIN1 [0 4], AUC_WIN2 [4 8])
%
%   zall, traw   trials x points (z-scored, raw); a train too close to either end of the trace is left out (v8)
%   t            1 x points, s from the train start
%   auc          trials x k, trapz over t inside each window (z.s)
%
% The trials are v8's tms_epoch_and_zscore line for line: mean and std over the baseline samples, std 0 -> eps.
%
% SV, December 5, 2026: I added this file (FCXD_Plot_SVv1.1.3, the TMS tab).

if nargin < 7, aucWins = zeros(0, 2); end
sig = sig(:)';
preN  = round(pre  * fs);
postN = round(post * fs);
blStartOffset = round(baseline(1) * fs);
blEndOffset   = round(baseline(2) * fs);

onset_idx = round(onsets(:) * fs) + 1;
keep = (onset_idx - preN >= 1) & (onset_idx + postN <= numel(sig));
onset_idx = onset_idx(keep);

n = numel(onset_idx);
npts = preN + postN + 1;
zall = nan(n, npts);
traw = nan(n, npts);
for i = 1:n
    idx0 = onset_idx(i);
    window = sig(idx0 - preN : idx0 + postN);
    traw(i, :) = window;
    blwin = sig(idx0 + blStartOffset : idx0 + blEndOffset);
    zb = mean(blwin);
    zsd = std(blwin);
    if zsd == 0 || isnan(zsd)
        zsd = eps;
    end
    zall(i, :) = (window - zb) / zsd;
end
t = linspace(-pre, post, npts);

auc = nan(n, size(aucWins, 1));
for w = 1:size(aucWins, 1)
    idx = t >= aucWins(w, 1) & t <= aucWins(w, 2);
    if n > 0, auc(:, w) = trapz(t(idx), zall(:, idx), 2); end
end
end

function a = auc(Z, pre, post, rng)
% FPHOT.AUC  Area under the z trace (z x s) in [rng] s from the event, per trial and for the mean trace.
%
%   a = fphot.auc(Z, pre, post, rng)
%
% calculateAUCFromTraceMatrix (PMA_photometry_complete_SVv1) line for line: the time axis is
% linspace(-pre, post, size(Z, 2)), trapz over the unsmoothed z trace. Also the peak of the mean trace in the same
% window and its time, for the numbers table.
%
% a fields: trial (n x 1), meanOfTrials, sem, meanTrace (AUC of the mean trace), n, peak, peakTime
%
% SV, December 2, 2026: I added this file (FCXD_Plot_SVv1.1.0, the Photometry view; ported from the first
% Photometry tab's pma.photometry_auc).

a = struct('trial', zeros(0, 1), 'meanOfTrials', NaN, 'sem', NaN, 'meanTrace', NaN, 'n', 0, 'peak', NaN, ...
    'peakTime', NaN);
if isempty(Z), return; end
if isvector(Z), Z = reshape(Z, 1, []); end
x = linspace(-pre, post, size(Z, 2));
idx = find(x >= rng(1) & x <= rng(2));
if numel(idx) < 2
    error('fphot:auc', 'The AUC window %.3f to %.3f s has fewer than 2 samples.', rng(1), rng(2));
end
xa = x(idx);
tr = nan(size(Z, 1), 1);
for k = 1:size(Z, 1)
    y = Z(k, idx);
    v = isfinite(xa) & isfinite(y);
    if sum(v) >= 2, tr(k) = trapz(xa(v), y(v)); end
end
m = mean(Z, 1, 'omitnan');
my = m(idx);
v = isfinite(xa) & isfinite(my);
if sum(v) >= 2, a.meanTrace = trapz(xa(v), my(v)); end
nv = sum(isfinite(tr));
if nv > 0
    a.meanOfTrials = mean(tr, 'omitnan');
    a.sem = std(tr, 0, 'omitnan') ./ sqrt(nv);
end
a.trial = tr;
a.n = size(Z, 1);
if any(isfinite(my))
    [a.peak, j] = max(my);
    a.peakTime = xa(j);
end
end

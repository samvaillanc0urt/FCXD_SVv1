function [sets, labels, nDropped] = tms_sets(trains, kind, binMin)
% FPHOT.TMS_SETS  Which trains go in each panel of TMS Binned and First 10 trains.
%
%   [sets, labels, nDropped] = fphot.tms_sets(trains, kind, binMin)
%
%   trains    the train starts, s (fphot.tms_block's T.trains, any clock)
%   kind      'binned'  the regular trains in bins of binMin minutes from the first regular train
%             'first'   the first 10 regular trains, one each
%   binMin    1, 2, or 5 (Binned only)
%   sets      {1 x k} indices into trains, one cell per panel (a bin no train falls in is empty)
%   labels    {1 x k} '0-2 min', '2-4 min' ... or 'Train 1' ... 'Train 10'
%   nDropped  lone pulses before the regular trains, left out of every set (the rule fphot.tms_whole uses: a first
%             train more than twice the usual spacing before the next one is a lone pulse, not a train)
%
% Bins: as many as the last regular train's time divided by the bin, rounded (an aiTBS session's last train comes at
% about 590 s, so 10 bins of 1 min, 5 of 2 min, or 2 of 5 min), and a train past the last edge goes in the last bin.
%
% SV, December 7, 2026: I added this file (FCXD_Plot_SVv1.4.0; Sam: "Yes, A, but I want to be able to change the
% bins, so just call it binned. You can do 1min, 2min, 5min bins", option A of tms_new_metrics_where_mockups_A-C).

trains = trains(:)';
idx = 1:numel(trains);
[~, o] = sort(trains);
trains = trains(o); idx = idx(o);
nDropped = 0;
if numel(trains) >= 3
    gap = median(diff(trains));
    while numel(trains) >= 3 && trains(2) - trains(1) > 2 * gap
        trains(1) = []; idx(1) = [];
        nDropped = nDropped + 1;
    end
end
sets = {}; labels = {};
if isempty(trains), return; end
switch kind
    case 'first'
        n = min(10, numel(trains));
        sets = num2cell(idx(1:n));
        labels = arrayfun(@(k) sprintf('Train %d', k), 1:n, 'UniformOutput', false);
    case 'binned'
        binSec = binMin * 60;
        tt = trains - trains(1);
        nB = max(1, round(tt(end) / binSec));
        b = min(nB, floor(tt / binSec) + 1);
        sets = arrayfun(@(k) idx(b == k), 1:nB, 'UniformOutput', false);
        labels = arrayfun(@(k) sprintf('%g-%g min', (k - 1) * binMin, k * binMin), 1:nB, 'UniformOutput', false);
    otherwise
        error('fphot:sets', 'Unknown kind "%s".', kind);
end
end

function [T, rowNames, colNames] = table_for(runs, id, period, binMode, zone)
% FPLOT.TABLE_FOR  Mice x bins numbers for the plot and the table under it.
%
%   [T, mice, bins] = fplot.table_for(runs, 'freezing', 'tone', 'three', '')
%
% runs     struct array, one run per mouse (fplot.pick_run already applied)
% period   'tone' or 'iti'
% binMode  'each', 'three' or 'all' (fplot.bins)
% zone     '' (whole box), 'platform', 'reward', ...
% Each bin = the mean of its tones' values (each tone/ITI weighted equally); a (#/min) item's bin = its events / its
% minutes (SV, November 29, 2026: I added).

nT = max(arrayfun(@(r) size(r.tones, 1), runs));
[groups, colNames] = fplot.bins(nT, binMode);
rowNames = arrayfun(@(r) r.mouse, runs, 'UniformOutput', false);
T = NaN(numel(runs), numel(groups));
% SV, November 29, 2026: I changed
% for i = 1:numel(runs)
%     W = fplot.windows(runs(i));
%     W = W(strcmp({W.kind}, period));
%     per = NaN(1, nT);
%     for k = 1:numel(W)
%         per(W(k).tone) = fplot.metric(id, runs(i), W(k).f0, W(k).f1, zone);
%     end
%     for g = 1:numel(groups)
%         T(i, g) = mean(per(groups{g}), 'omitnan');
%     end
% end
% to this (the same numbers as fplot.view_data, a (#/min) item weighted by the windows' minutes):
[P, ~, Wt] = fplot.per_tone(runs, id, period, zone);
for g = 1:numel(groups)
    T(:, g) = fplot.bin_mean(P, groups{g}, Wt);
end
%
end

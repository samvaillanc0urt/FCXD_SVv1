% SV, November 29, 2026: I changed
% function [T, mice] = per_tone(runs, id, period, zone)
% to this (+ Wt, each window's minutes for a (#/min) item, so a bin is weighted by time; [] for every other item):
function [T, mice, Wt] = per_tone(runs, id, period, zone)
%
% FPLOT.PER_TONE  One value per mouse and tone (or the ITI after it): the numbers every bin is made from.
%
%   [T, mice] = fplot.per_tone(runs, 'freezing', 'tone', '')
%   [T, mice, Wt] = fplot.per_tone(runs, 'pokes_rate', 'iti', '')    Wt = minutes of each window (rate items)
%
% runs     struct array, one run per mouse (fplot.pick_run already applied)
% period   'tone' or 'iti' (fplot.windows)
% zone     '' (whole box), 'platform', 'reward', ...
% T        mice x tones (NaN = nothing tracked, or no such window). fplot.table_for gives the same numbers
%          already binned; this one is kept per tone so the Plot tab can re-bin without recomputing.
% Wt       mice x tones, the window's minutes, for the (#/min) items only ([] otherwise): fplot.bin_mean then
%          weights by it
%
% SV, November 20, 2026: I added this file.

if nargin < 4, zone = ''; end
nT = max([0, arrayfun(@(r) size(r.tones, 1), runs)]);
mice = arrayfun(@(r) r.mouse, runs, 'UniformOutput', false);
T = NaN(numel(runs), nT);
% SV, November 29, 2026: I added
isRate = endsWith(id, '_rate');
Wt = [];
if isRate, Wt = NaN(numel(runs), nT); end
%
for i = 1:numel(runs)
    W = fplot.windows(runs(i));
    W = W(strcmp({W.kind}, period));
    for k = 1:numel(W)
        T(i, W(k).tone) = fplot.metric(id, runs(i), W(k).f0, W(k).f1, zone);
        % SV, November 29, 2026: I added (the window's minutes, the rate's weight)
        if isRate, Wt(i, W(k).tone) = (W(k).f1 - W(k).f0 + 1) / runs(i).fps / 60; end %#ok<AGROW> (preset above)
        %
    end
end
end

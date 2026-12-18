function [groups, labels] = bins(nTones, mode)
% FPLOT.BINS  Which tones go together: each tone, 3 tones, or all tones (Sam, 2026-11-19).
%
%   [groups, labels] = fplot.bins(9, 'each')    -> {1},{2},...{9};      '1','2',...'9'
%   [groups, labels] = fplot.bins(9, 'three')   -> {1:3},{4:6},{7:9};   '1-3','4-6','7-9'
%   [groups, labels] = fplot.bins(9, 'all')     -> {1:9};               '1-9'
% A last bucket with fewer than 3 tones is kept (e.g. 8 tones -> 1-3, 4-6, 7-8).

switch lower(mode)
    case 'each'
        groups = num2cell(1:nTones);
    case 'three'
        st = 1:3:nTones;
        groups = arrayfun(@(a) a:min(a + 2, nTones), st, 'UniformOutput', false);
    case 'all'
        groups = {1:nTones};
    % SV, December 9, 2026: I added (FCXD_Plot_SVv1.5.0, Sam's mock-up A picked in his place after 5 minutes: the
    % whole recording as one window, fplot.per_tone's 'session' period, one column whatever the tones)
    case 'session'
        groups = {1};
        labels = {'Session'};
        return;
    %
    otherwise
        error('fplot:bins', 'Unknown bins mode "%s" (each, three, all).', mode);
end
labels = cellfun(@lab, groups, 'UniformOutput', false);
end

function s = lab(g)
if numel(g) == 1, s = sprintf('%d', g); else, s = sprintf('%d-%d', g(1), g(end)); end
end

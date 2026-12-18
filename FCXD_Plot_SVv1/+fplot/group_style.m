function [names, colours, rank, palName, isCtrl] = group_style(groups, chosen)
% FPLOT.GROUP_STYLE  Display name, colour and order of each group: the control group first, then the experimental ones.
%
%   [names, colours, rank] = fplot.group_style({'tms', 'sham'})          -> {'TMS','Sham'}, colours, [1 0]
%   [..., palName, isCtrl] = fplot.group_style(groups, chosen)           chosen: containers.Map, group -> palette name
%
% Sam, 2026-11-20: "in future experiments there will be a control group and one or more experimental groups.
% Usually Sham and TMS."; then "from my color palette in graphics, let me chose the color for each experimental
% group" (picked: a colour menu on each group, option A).
%   control (sham, control, ctrl, con; or '' = no group in the IDs): Sam's pick for that name, else Control Grey
%   (the palette's #606060; until 1.5.3 a fixed [89 89 89] from pma_extractor_SVv12 with no menu)
%   experimental: TMS first, then the others by name. Colour = Sam's pick for that group name (chosen, kept for every
%   experiment), else UCLA Blue (pma_extractor's TMS), Cajal Brown, TMS Blue, Coil Brown in turn (fplot.palette)
%
% SV, November 20, 2026: I added this file.
% SV, November 20, 2026: I changed (the same day: Sam picks each experimental group's colour)
% function [names, colours, rank] = group_style(groups)
% ...
% expCol = [39 116 174; 135 107 57; 100 163 216; 186 128 84] / 255;
% ...
%         colours(k, :) = expCol(mod(j - 1, size(expCol, 1)) + 1, :);
% to this: palette names, Sam's pick first (lines below)
%

if nargin < 2, chosen = []; end
ctrl = {'', 'sham', 'control', 'ctrl', 'con'};
defaults = {'UCLA Blue', 'Cajal Brown', 'TMS Blue', 'Coil Brown'};
[pn, prgb] = fplot.palette();
g = lower(groups(:)');
isCtrl = ismember(g, ctrl);
ex = unique(g(~isCtrl));
ex = [ex(strcmp(ex, 'tms')), ex(~strcmp(ex, 'tms'))];
n = numel(g);
names = cell(1, n); colours = zeros(n, 3); rank = zeros(1, n); palName = cell(1, n);
for k = 1:n
    if isCtrl(k)
        % SV, December 17, 2026: I changed
        % colours(k, :) = [89 89 89] / 255;
        % palName{k} = 'Control Grey';
        % to this (Sam, in the Rm C thread: "also let me always chose the color of sham on all my behavior and
        % photometry plots, though default it to control grey. eventually i will have multiple control groups". So a
        % control group takes his pick for its own name, the same as an experimental group, and with no pick it is the
        % palette's Control Grey. That is #606060; the [89 89 89] here before was pma_extractor_SVv12's grey, a shade
        % off the palette's own. Every view gets its colours from this function, Photometry included)
        pick = 'Control Grey';
        if ~isempty(chosen) && isKey(chosen, g{k}) && any(strcmp(pn, chosen(g{k}))), pick = chosen(g{k}); end
        palName{k} = pick;
        if any(strcmp(pn, pick))
            colours(k, :) = prgb(strcmp(pn, pick), :);
        else                                     % a palette copy without Control Grey: its value, as a number
            colours(k, :) = [96 96 96] / 255;
        end
        %
    else
        j = find(strcmp(ex, g{k}), 1);
        rank(k) = j;
        pick = defaults{mod(j - 1, numel(defaults)) + 1};
        if ~isempty(chosen) && isKey(chosen, g{k}) && any(strcmp(pn, chosen(g{k}))), pick = chosen(g{k}); end
        palName{k} = pick;
        colours(k, :) = prgb(strcmp(pn, pick), :);
    end
    switch g{k}
        case '',                  names{k} = 'All mice';
        case 'sham',              names{k} = 'Sham';
        case {'control', 'ctrl', 'con'}, names{k} = 'Control';
        case 'tms',               names{k} = 'TMS';
        otherwise                 % e.g. tms10hz -> TMS10hz, itbs -> Itbs
            s = regexprep(groups{k}, '^tms', 'TMS', 'ignorecase');
            names{k} = [upper(s(1)) s(2:end)];
    end
end
end

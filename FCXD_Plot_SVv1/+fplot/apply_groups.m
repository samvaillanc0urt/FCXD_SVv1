function [E, bad] = apply_groups(E, A)
% FPLOT.APPLY_GROUPS  Each mouse's group from the TMS day, on every day of the experiment, and a check that the days
% agree with it.
%
%   [E, bad] = fplot.apply_groups(E, A)
%   E    fplot.load_experiment's result, listed (E.list) or read (E.runs), or a part of one with E.days and E.runs
%   A    struct('mice', {{'SDIG_01', ...}}, 'groups', {{'tms', 'sham', ...}}, 'where', {{'on the TMS day
%        (TmsSham_photometry)', 'on TrainD1', ...}}), from fphot.View.tmsAssignment (the TMS day first, then
%        fplot.day_groups for mice it doesn't have); [] = none (every session keeps its folder's group)
%   bad  one line per session whose own folder names a group other than the TMS day's (also in E.notes and
%        E.groupMismatch)
%
% Every session of a mouse in A gets A's group. A session whose folder names another group (tms_TrainD1 for a mouse
% that is Sham on the TMS day) is a mismatch: it still takes A's group, and it is reported. A mouse that is not on
% the TMS day keeps its folder's group. The folder's own group is kept in group0, so A can change (new ticks) and be
% applied again. E.groups is worked out again, as load_experiment does.
%
% Sam, 2026-12-07, his pick B of Graphics\Explainers - FCXD Plot\mice_panel_tms_groups_mockups_A-B: "B. And the rest of
% the experiments Days should match what is assigned in B and if there is any mismatch there is a problem", then "if
% for whatever reason the TMS day photometry is not in the folder, you should still be able to determine which mice
% are on which day from the conflict days after TMS" (fplot.day_groups).
%
% SV, December 7, 2026: I added this file (FCXD_Plot_SVv1.3.2).

bad = cell(0, 1);
if ~isstruct(E) || ~isfield(E, 'days'), return; end
for f = {'list', 'runs'}
    if ~isfield(E, f{1}), continue; end
    for d = 1:numel(E.(f{1}))
        R = E.(f{1}){d};
        if isempty(R) || ~isstruct(R) || ~isfield(R, 'group'), continue; end
        if ~isfield(R, 'group0'), [R.group0] = R.group; end
        for i = 1:numel(R)
            g = R(i).group0;
            if isstruct(A) && ~isempty(A)
                k = find(strcmp(A.mice, R(i).mouse), 1);
                if ~isempty(k)
                    if ~isempty(g) && ~strcmpi(g, A.groups{k})
                        day = '';
                        if d <= numel(E.days), day = E.days{d}; end
                        bad{end + 1, 1} = sprintf(['Group mismatch: %s is %s %s, but its %s folder says %s. ' ...
                            'Plotted as %s.'], R(i).mouse, groupWord(A.groups{k}), A.where{k}, day, ...
                            groupWord(g), groupWord(A.groups{k})); %#ok<AGROW>
                    end
                    g = A.groups{k};
                end
            end
            R(i).group = g;
        end
        E.(f{1}){d} = R;
    end
end
bad = unique(bad, 'stable');
if isfield(E, 'notes')
    old = E.notes(:);
    E.notes = [old(~startsWith(old, 'Group mismatch:')); bad];
end
g = {};
if isfield(E, 'list')
    for d = 1:numel(E.list)
        L = E.list{d};
        if ~isempty(L), g = [g, {L([L.live]).group}]; end %#ok<AGROW>
    end
elseif isfield(E, 'runs')
    for d = 1:numel(E.runs)
        if ~isempty(E.runs{d}), g = [g, {E.runs{d}.group}]; end %#ok<AGROW>
    end
end
E.groups = unique(g, 'stable');
E.groupMismatch = bad;
end

function w = groupWord(g)
switch lower(g)
    case 'tms', w = 'TMS';
    case 'sham', w = 'Sham';
    otherwise, w = g;
end
end

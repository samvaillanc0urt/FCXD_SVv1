function A = day_groups(E)
% FPLOT.DAY_GROUPS  Each mouse's group from the Day folders that name one (the conflict days after TMS: tms_TrainD1,
% sham_Retr ...), the first such day in experiment order, for fplot.apply_groups.
%
%   A = fplot.day_groups(E)     E = fplot.load_experiment's result (E.list when listed, else E.runs)
%   A = struct('mice', {...}, 'groups', {...}, 'where', {{'on TrainD1', ...}}), or [] when no day names a group
%
% Sam, 2026-12-07: "if for whatever reason the TMS day photometry is not in the folder, you should still be able to
% determine which mice are on which day from the conflict days after TMS". A later day naming another group for the
% same mouse is a mismatch, which fplot.apply_groups reports.
%
% SV, December 7, 2026: I added this file (FCXD_Plot_SVv1.3.2).

A = [];
if ~isstruct(E) || ~isfield(E, 'days'), return; end
src = 'list';
if ~isfield(E, 'list'), src = 'runs'; end
if ~isfield(E, src), return; end
mice = {}; groups = {}; where = {};
for d = 1:min(numel(E.days), numel(E.(src)))
    R = E.(src){d};
    if isempty(R) || ~isstruct(R) || ~isfield(R, 'group'), continue; end
    for i = 1:numel(R)
        g = R(i).group;
        if isfield(R, 'group0'), g = R(i).group0; end
        if isempty(g) || any(strcmp(mice, R(i).mouse)), continue; end
        mice{end + 1} = R(i).mouse; groups{end + 1} = lower(g); where{end + 1} = ['on ' E.days{d}]; %#ok<AGROW>
    end
end
if isempty(mice), return; end
A = struct('mice', {mice}, 'groups', {groups}, 'where', {where});
end

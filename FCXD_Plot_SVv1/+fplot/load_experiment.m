% SV, November 20, 2026: I changed
% function E = load_experiment(root, progressFcn)
% to this (Sam: "i only want it to calculate when i go to that behavior tab and click 'calculate'"; "protect cpu
% usage for the ongoing experiment"): a list-only mode for opening a folder, and reading chosen days only
function E = load_experiment(root, progressFcn, onlyDays)
%
% FPLOT.LOAD_EXPERIMENT  Read every session with live QuickTrack data in one experiment folder.
%
%   E = fplot.load_experiment(root)
%   E = fplot.load_experiment(root, @(frac, msg) ...)    progress callback (0..1, text)
%   E = fplot.load_experiment(root, [], 'none')          LIST ONLY: days, mice, groups from the folder names; no
%                                                        session file is opened (fast; what Open folder does)
%   E = fplot.load_experiment(root, [], {'TrainD2'})     read only these days (what Calculate does, day by day)
%   List-only E: runs{d} = [], loaded(d) = false, list{d} = struct array (mouse, group, folder, live).
%
% Layouts read (FCXD_SVv1 and PMA_Dataset_Layout.md):
%   <root>\<Day>\<session>\             e.g. 09-11-2026_Fiber.PMA\TrainD2\Fib.PMA_01_TrainD2_SV_Nov16
%   <root>\<group>_<Day>\<session>\     e.g. sham_TrainD1\..., tms_TrainD1\...
% One run per mouse per day (fplot.pick_run). Nothing is written.
%
% E fields
%   root
%   days        {1 x d} day names in experiment order (Hab, Train, Retr/Test/Ext, each by number)
%   runs        {1 x d} struct arrays (fplot.read_session fields), sorted by mouse
%   groups      {1 x g} groups found ('' = one group: no sham/tms anywhere)
%   notes       {n x 1} plain lines: skipped folders, false starts, renamed sessions

if nargin < 2, progressFcn = []; end
if nargin < 3, onlyDays = []; end
listOnly = ischar(onlyDays) && strcmpi(onlyDays, 'none');
E = struct('root', root, 'days', {{}}, 'runs', {{}}, 'groups', {{}}, 'notes', {{}});
top = dir(root);
top = top([top.isdir] & ~startsWith({top.name}, {'.', '_'}));
% one token only: R2020b drops tokens inside optional groups (seen in FCXD_SVv1 v1.5.7, versionNum)
dayRe = '^(?:(?:sham|tms)_)?((?:Hab|Train|Retr|Test|Ext)[A-Za-z]*\d*)$';
cand = {};
for i = 1:numel(top)
    tok = regexpi(top(i).name, dayRe, 'tokens', 'once');
    if isempty(tok), continue; end
    sub = dir(fullfile(root, top(i).name));
    sub = sub([sub.isdir] & ~startsWith({sub.name}, {'.', '_'}));
    % SV, December 2, 2026: I changed
    % for j = 1:numel(sub)
    %     cand(end + 1, :) = {fullfile(sub(j).folder, sub(j).name), tok{1}}; %#ok<AGROW>
    % end
    % to this (a TDT recording dropped next to the session folders, as Sam did on 2026-12-02, is not a session: Notes
    % listed each one as "no live QuickTrack data". The Photometry view finds them, fphot.find_blocks):
    for j = 1:numel(sub)
        if ~isempty(dir(fullfile(sub(j).folder, sub(j).name, '*.tsq'))), continue; end
        cand(end + 1, :) = {fullfile(sub(j).folder, sub(j).name), tok{1}}; %#ok<AGROW>
    end
    %
end
% SV, November 20, 2026: I added (list only / chosen days)
if iscell(onlyDays) && ~isempty(cand), cand = cand(ismember(lower(cand(:, 2)), lower(onlyDays)), :); end
if listOnly
    E = listFolders(E, cand);
    return;
end
%

byDay = containers.Map();
for c = 1:size(cand, 1)
    folder = cand{c, 1};
    if ~isempty(progressFcn), progressFcn(c / max(1, size(cand, 1)), sprintf('Reading %s', folder)); end
    try
        % SV, November 29, 2026: I changed
        % runs = fplot.read_session(folder);
        % to this (the reason, for the note below):
        [runs, whyNot] = fplot.read_session(folder);
        %
    catch e
        E.notes{end + 1, 1} = sprintf('%s: could not be read (%s)', shortName(folder), e.message);
        continue;
    end
    if isempty(runs)
        % SV, November 29, 2026: I changed
        % E.notes{end + 1, 1} = sprintf('%s: no live QuickTrack data (skipped)', shortName(folder));
        % to this (old FCXD app files were listed as "no live QuickTrack data"):
        E.notes{end + 1, 1} = sprintf('%s: %s (skipped)', shortName(folder), whyNot);
        %
        continue;
    end
    [S, why] = fplot.pick_run(runs);
    if ~isempty(why), E.notes{end + 1, 1} = sprintf('%s: %s', shortName(folder), why); end
    if ~strcmp(S.id, regexprep(S.idInFile, '_+$', ''))
        E.notes{end + 1, 1} = sprintf('%s: the .mat inside says %s (renamed?); the folder name is used', ...
            shortName(folder), S.idInFile);
    end
    day = S.day;
    if isempty(day), day = cand{c, 2}; end
    if isKey(byDay, day), list = byDay(day); else, list = struct([]); end
    % one run per mouse: a second folder for the same mouse (false start saved apart) -> keep the longer
    k = [];
    if ~isempty(list), k = find(strcmp({list.mouse}, S.mouse) & strcmp({list.group}, S.group), 1); end
    if isempty(k)
        if isempty(list), list = S; else, list(end + 1) = S; end %#ok<AGROW>
    else
        keepNew = size(S.tones, 1) > size(list(k).tones, 1);
        E.notes{end + 1, 1} = sprintf('%s %s: two folders; using %s', day, S.mouse, ...
            shortName(ternary(keepNew, S.folder, list(k).folder)));
        if keepNew, list(k) = S; end
    end
    byDay(day) = list;
end

E.days = sortDays(keys(byDay));
E.runs = cellfun(@(d) sortByMouse(byDay(d)), E.days, 'UniformOutput', false);
g = {};
for d = 1:numel(E.runs), g = [g, {E.runs{d}.group}]; end %#ok<AGROW>
E.groups = unique(g, 'stable');
end

function E = listFolders(E, cand)
% SV, November 20, 2026: I added. The quick listing for Open folder: which days, which mice and groups, which
% sessions have a live QuickTrack file. Nothing is opened (folder names and listings only).
byDay = containers.Map();
for c = 1:size(cand, 1)
    folder = cand{c, 1};
    parts = strsplit(folder, {'\', '/'});
    [mouse, group] = fplot.parse_id(parts{end});
    if isempty(group)                                   % <group>_<Day> folder layout
        dt = regexpi(parts{end - 1}, '^(sham|tms)_', 'tokens', 'once');
        if ~isempty(dt), group = lower(dt{1}); end
    end
    live = ~isempty(dir(fullfile(folder, 'quicktrack', '*_live_quicktrack.mat')));
    if ~live, E.notes{end + 1, 1} = sprintf('%s: no live QuickTrack data (skipped)', shortName(folder)); end
    s = struct('mouse', mouse, 'group', group, 'folder', folder, 'live', live);
    day = cand{c, 2};
    if isKey(byDay, day), byDay(day) = [byDay(day), s]; else, byDay(day) = s; end
end
E.days = sortDays(keys(byDay));
E.list = cellfun(@(d) byDay(d), E.days, 'UniformOutput', false);
E.runs = cell(1, numel(E.days));
E.loaded = false(1, numel(E.days));
g = {};
for d = 1:numel(E.list), g = [g, {E.list{d}([E.list{d}.live]).group}]; end %#ok<AGROW>
E.groups = unique(g, 'stable');
end

function list = sortByMouse(list)
[~, o] = sort({list.mouse});
list = list(o);
end

function d = sortDays(d)
order = {'hab', 'train', 'retr', 'test', 'ext'};
key = zeros(numel(d), 2);
for i = 1:numel(d)
    tok = regexpi(d{i}, '^([A-Za-z]+?)(?:D|Day)?(\d*)$', 'tokens', 'once');
    stem = lower(d{i}); num = 0;
    if ~isempty(tok), stem = lower(tok{1}); num = str2double(tok{2}); if isnan(num), num = 0; end, end
    p = find(cellfun(@(o) startsWith(stem, o), order), 1);     % startsWith(stem, cell) = ONE true/false
    if isempty(p), p = numel(order) + 1; end
    key(i, :) = [p, num];
end
[~, o] = sortrows(key);
d = d(o);
end

function s = shortName(folder)
parts = strsplit(folder, {'\', '/'});
s = strjoin(parts(max(1, end - 1):end), '\');
end

function v = ternary(c, a, b)
if c, v = a; else, v = b; end
end

% SV, November 20, 2026: I changed
% function E = load_experiment(root, progressFcn)
% to this (Sam: "i only want it to calculate when i go to that behavior tab and click 'calculate'"; "protect cpu
% usage for the ongoing experiment"): a list-only mode for opening a folder, and reading chosen days only
% SV, December 5, 2026: I changed
% function E = load_experiment(root, progressFcn, onlyDays)
% to this (+ tracking, FCXD_Plot_SVv1.2.0: 'quicktrack' (default) or 'dlc'; see fplot.read_session):
function E = load_experiment(root, progressFcn, onlyDays, tracking)
%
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
if nargin < 4 || isempty(tracking), tracking = 'quicktrack'; end      % SV, December 5, 2026: I added
% SV, December 5, 2026: I added (1.2.0). The list-only E also has, per session, qt / dlc / bdepot (which tracks it
% has: live QuickTrack, a DeepLabCut .csv in it or in the experiment's DLC Data folder, BehaviorDEPOT's _analyzed
% folder), and E.hasDlc = any session with a DeepLabCut .csv (the Plot tab then shows its Tracking switch).
% E.tracking = the source asked for. A read E's runs say theirs in runs.tracking.
listOnly = ischar(onlyDays) && strcmpi(onlyDays, 'none');
% SV, December 5, 2026: I changed
% E = struct('root', root, 'days', {{}}, 'runs', {{}}, 'groups', {{}}, 'notes', {{}});
% to this (+ tracking, hasDlc):
E = struct('root', root, 'days', {{}}, 'runs', {{}}, 'groups', {{}}, 'notes', {{}}, 'tracking', tracking, ...
    'hasDlc', false);
%
top = dir(root);
top = top([top.isdir] & ~startsWith({top.name}, {'.', '_'}));
% SV, December 9, 2026: I changed
% % one token only: R2020b drops tokens inside optional groups (seen in FCXD_SVv1 v1.5.7, versionNum)
% dayRe = '^(?:(?:sham|tms)_)?((?:Hab|Train|Retr|Test|Ext)[A-Za-z]*\d*)$';
% cand = {};
% for i = 1:numel(top)
%     tok = regexpi(top(i).name, dayRe, 'tokens', 'once');
%     if isempty(tok), continue; end
% to this (FCXD_Plot_SVv1.5.0, free day tags: fplot.day_folder also takes OFT or tms_EZM when a session inside
% carries that tag; FCXD Day folders as before):
cand = {};
for i = 1:numel(top)
    tok = {fplot.day_folder(root, top(i).name)};
    if isempty(tok{1}), continue; end
%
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
        % SV, December 5, 2026: I changed
        % [runs, whyNot] = fplot.read_session(folder);
        % to this (the tracking source, and the experiment folder for its DLC Data folder):
        [runs, whyNot] = fplot.read_session(folder, struct('tracking', tracking, 'root', root));
        %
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
    % SV, December 5, 2026: I added (1.2.0: a track from somewhere other than the source asked for, and DLC notes)
    if isfield(S, 'tracking') && ~strcmpi(S.tracking, ternary(strcmpi(tracking, 'dlc'), 'DeepLabCut', 'QuickTrack'))
        E.notes{end + 1, 1} = sprintf('%s: tracked by %s', shortName(folder), S.tracking);
    end
    if isfield(S, 'trackNote') && ~isempty(S.trackNote)
        E.notes{end + 1, 1} = sprintf('%s: %s', shortName(folder), S.trackNote);
    end
    %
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

% SV, December 9, 2026: I changed
% E.days = sortDays(keys(byDay));
% to this (FCXD_Plot_SVv1.5.0: with a free day tag, days by their first session's start):
E.days = sortDays(keys(byDay), byDay);
%
E.runs = cellfun(@(d) sortByMouse(byDay(d)), E.days, 'UniformOutput', false);
g = {};
for d = 1:numel(E.runs), g = [g, {E.runs{d}.group}]; end %#ok<AGROW>
E.groups = unique(g, 'stable');
end

function E = listFolders(E, cand)
% SV, November 20, 2026: I added. The quick listing for Open folder: which days, which mice and groups, which
% sessions have a live QuickTrack file. Nothing is opened (folder names and listings only).
byDay = containers.Map();
dlcData = dlcDataFiles(E.root);                      % SV, December 5, 2026: I added (the DLC Data folder's .csv names)
for c = 1:size(cand, 1)
    folder = cand{c, 1};
    parts = strsplit(folder, {'\', '/'});
    [mouse, group] = fplot.parse_id(parts{end});
    if isempty(group)                                   % <group>_<Day> folder layout
        dt = regexpi(parts{end - 1}, '^(sham|tms)_', 'tokens', 'once');
        if ~isempty(dt), group = lower(dt{1}); end
    end
    % SV, December 5, 2026: I changed
    % live = ~isempty(dir(fullfile(folder, 'quicktrack', '*_live_quicktrack.mat')));
    % if ~live, E.notes{end + 1, 1} = sprintf('%s: no live QuickTrack data (skipped)', shortName(folder)); end
    % s = struct('mouse', mouse, 'group', group, 'folder', folder, 'live', live);
    % to this (1.2.0: a session with a DeepLabCut .csv or BehaviorDEPOT's _analyzed folder counts too; listings only):
    qt = ~isempty(dir(fullfile(folder, 'quicktrack', '*_live_quicktrack.mat')));
    csvs = dir(fullfile(folder, '*.csv'));
    dlc = any(~cellfun(@isempty, regexpi({csvs.name}, 'DLC', 'once')));
    if ~dlc && ~isempty(dlcData), dlc = sessionInDlcData(folder, dlcData); end
    an = dir(fullfile(folder, '*_analyzed'));
    bdepot = any([an.isdir]);
    live = qt || dlc || bdepot;
    if ~live
        E.notes{end + 1, 1} = sprintf('%s: no live QuickTrack data and no DeepLabCut .csv (skipped)', shortName(folder));
    end
    E.hasDlc = E.hasDlc || dlc || bdepot;
    s = struct('mouse', mouse, 'group', group, 'folder', folder, 'live', live, 'qt', qt, 'dlc', dlc, 'bdepot', bdepot);
    %
    day = cand{c, 2};
    if isKey(byDay, day), byDay(day) = [byDay(day), s]; else, byDay(day) = s; end
end
% SV, December 9, 2026: I changed
% E.days = sortDays(keys(byDay));
% to this (FCXD_Plot_SVv1.5.0: with a free day tag, days by their first session's start):
E.days = sortDays(keys(byDay), byDay);
%
E.list = cellfun(@(d) byDay(d), E.days, 'UniformOutput', false);
E.runs = cell(1, numel(E.days));
E.loaded = false(1, numel(E.days));
g = {};
for d = 1:numel(E.list), g = [g, {E.list{d}([E.list{d}.live]).group}]; end %#ok<AGROW>
E.groups = unique(g, 'stable');
end

% SV, December 5, 2026: I added the two functions below (1.2.0, the experiment's DLC Data folder, Sam's pick C)
function names = dlcDataFiles(root)
names = {};
if isempty(root) || ~isfolder(root), return; end
top = dir(root);
top = top([top.isdir] & ~cellfun(@isempty, regexpi({top.name}, '^dlc[ _-]?data$', 'once')));
for i = 1:numel(top)
    L = dir(fullfile(root, top(i).name, '*.csv'));
    names = [names, {L.name}]; %#ok<AGROW>
end
end

function tf = sessionInDlcData(folder, names)
% a .csv in DLC Data carries this session's camera_YYYY-MM-DD_HH-MM-SS (from any file name in the session or its
% QuickTrack folder that has it: the .mp4, the raw .avi, the QuickTrack files; a session can lack the .mp4)
tf = false;
v = [dir(fullfile(folder, '*camera_*')); dir(fullfile(folder, 'quicktrack', '*camera_*'))];
for k = 1:numel(v)
    st = regexp(v(k).name, 'camera_\d{4}-\d{2}-\d{2}_\d{2}-\d{2}-\d{2}', 'match', 'once');
    if ~isempty(st) && any(contains(names, st)), tf = true; return; end
end
end

function list = sortByMouse(list)
[~, o] = sort({list.mouse});
list = list(o);
end

% SV, December 9, 2026: I changed
% function d = sortDays(d)
% to this (FCXD_Plot_SVv1.5.0, free day tags: byDay = day -> its sessions, each with .folder. FCXD days alone keep
% the name order below. With any free day such as OFT, every day goes by its first session's camera start, and a day
% with no start found goes last, in the name order; FCXD_Run: "By the first session's date and time is fine"):
function d = sortDays(d, byDay)
%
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
% SV, December 9, 2026: I changed
% [~, o] = sortrows(key);
% to this (FCXD_Plot_SVv1.5.0: by the first session's start when there is a free day tag):
if nargin >= 2 && any(cellfun(@(x) isempty(fplot.day_kind(x)), d))
    t = cellfun(@(x) firstStart(byDay(x)), d);         % (a containers.Map takes one level of indexing only)
    t = t(:);
    noT = isnan(t);
    t(noT) = 0;
    [~, o] = sortrows([noT, t, key]);
else
    [~, o] = sortrows(key);
end
%
d = d(o);
end

% SV, December 9, 2026: I added (FCXD_Plot_SVv1.5.0, the day order with free day tags)
function t = firstStart(list)
% the earliest camera start among one day's sessions (list = struct array with .folder), as a datenum: the
% camera_YYYY-MM-DD_HH-MM-SS in any file name in a session folder or its QuickTrack folder (the .mp4, the raw .avi,
% the QuickTrack files). NaN = none found. Listings only, nothing is opened.
t = NaN;
folders = {list.folder};
for k = 1:numel(folders)
    v = [dir(fullfile(folders{k}, '*camera_*')); dir(fullfile(folders{k}, 'quicktrack', '*camera_*'))];
    for j = 1:numel(v)
        st = regexp(v(j).name, 'camera_(\d{4}-\d{2}-\d{2}_\d{2}-\d{2}-\d{2})', 'tokens', 'once');
        if isempty(st), continue; end
        t = min(t, datenum(st{1}, 'yyyy-mm-dd_HH-MM-SS'));      % min(NaN, x) = x
    end
end
end

function s = shortName(folder)
parts = strsplit(folder, {'\', '/'});
s = strjoin(parts(max(1, end - 1):end), '\');
end

function v = ternary(c, a, b)
if c, v = a; else, v = b; end
end

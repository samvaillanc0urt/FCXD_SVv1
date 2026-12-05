function D = tms_find(root)
% FPHOT.TMS_FIND  The TMS days in an experiment folder and the recordings in each, by mouse and session.
%
%   D = fphot.tms_find(root)
%
% A TMS day is a folder in the experiment folder whose name starts with "TMS" (any case: TMS, TmsD1, TMS_D1, TMS day 2),
% except a <group>_<Day> folder such as tms_TrainD1 (a PMA day). Sam drops the day's TDT recordings straight in once
% the dose is over. Its recordings are found by fphot.find_blocks (folder listings and each block's Notes.txt only,
% nothing read): each block folder straight in the TMS folder (Synapse's <Subject>-<yymmdd>-<hhmmss> folders).
%
% Sessions (Sam's picks, 2026-12-05): each mouse's recordings in time order. A mouse with two recordings has
% Session 1 and Session 10 (he records the first and the tenth of the aiTBS day); any other number is Session 1, 2, 3 ...
%
% D(k) fields
%   name, folder
%   blocks     fphot.find_blocks of the folder, with .label (the session) and .order (1, 2, ... by start time)
%   mice       {1 x m} mice with a recording, sorted
%   labels     {1 x s} session labels in use, in order
%   notes      cell, recordings with no mouse (no Subject in Notes.txt)
%
% SV, December 5, 2026: I added this file (FCXD_Plot_SVv1.1.3, the TMS tab).

D = struct('name', {}, 'folder', {}, 'blocks', {}, 'mice', {}, 'labels', {}, 'notes', {});
if isempty(root) || ~isfolder(root), return; end
top = dir(root);
top = top([top.isdir] & ~startsWith({top.name}, {'.', '_'}));
pmaDay = '^(?:sham|tms)_(?:Hab|Train|Retr|Test|Ext)';
for i = 1:numel(top)
    nm = top(i).name;
    if ~startsWith(lower(nm), 'tms') || ~isempty(regexpi(nm, pmaDay, 'once')), continue; end
    folder = fullfile(root, nm);
    B = fphot.find_blocks(folder);
    if isempty(B), continue; end
    notes = {};
    bad = cellfun(@isempty, {B.mouse});
    for k = find(bad)
        notes{end + 1, 1} = sprintf('TMS %s: %s has no Subject in Notes.txt (left out)', nm, B(k).name); %#ok<AGROW>
    end
    B = B(~bad);
    [B.label] = deal(''); [B.order] = deal(0);
    mice = unique({B.mouse});
    for m = 1:numel(mice)
        j = find(strcmp({B.mouse}, mice{m}));
        st = [B(j).start];
        st(~isfinite(st)) = Inf;
        [~, o] = sort(st);
        j = j(o);
        if numel(j) == 2
            lab = {'Session 1', 'Session 10'};
        else
            lab = arrayfun(@(x) sprintf('Session %d', x), 1:numel(j), 'UniformOutput', false);
        end
        for q = 1:numel(j), B(j(q)).label = lab{q}; B(j(q)).order = q; end
    end
    labels = unique({B.label});
    num = cellfun(@(s) sscanf(s, 'Session %d'), labels);
    [~, o] = sort(num);
    D(end + 1) = struct('name', nm, 'folder', folder, 'blocks', B, 'mice', {mice}, 'labels', {labels(o)}, ...
        'notes', {notes}); %#ok<AGROW>
end
end

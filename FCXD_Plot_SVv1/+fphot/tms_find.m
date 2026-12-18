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
%
% SV, December 5, 2026: I added (1.1.5, Sam's PVFP layout: "the tms data is its own day ... all that data has its own
% folder ...\PVFP_TmsSham_SV_Aug25_photometry which is probably how i will continuie to handle this day"):
%   - the folder name only has to CONTAIN "tms" (any case), still not a <group>_<Day> folder;
%   - blocks may sit one level down in folders named like Tms1, Tms10, Sham1, Sham10 (or carry _Tms1_ / _Sham10_ in
%     their own name, PVFP_28_Tms1_SV_Aug25). Then each mouse's condition and session come from those names
%     (Tms10 = TMS, Session 10). When every block of a mouse is named this way its labels are used; otherwise the
%     time-order rule above.
%   condition  {1 x m} 'tms', 'sham' or '' per mouse in mice (from the names; '' = unknown, ticks decide)

% SV, December 5, 2026: I changed
% D = struct('name', {}, 'folder', {}, 'blocks', {}, 'mice', {}, 'labels', {}, 'notes', {});
% to this (+ condition):
D = struct('name', {}, 'folder', {}, 'blocks', {}, 'mice', {}, 'labels', {}, 'notes', {}, 'condition', {});
%
if isempty(root) || ~isfolder(root), return; end
top = dir(root);
top = top([top.isdir] & ~startsWith({top.name}, {'.', '_'}));
pmaDay = '^(?:sham|tms)_(?:Hab|Train|Retr|Test|Ext)';
for i = 1:numel(top)
    nm = top(i).name;
    % SV, December 5, 2026: I changed
    % if ~startsWith(lower(nm), 'tms') || ~isempty(regexpi(nm, pmaDay, 'once')), continue; end
    % to this (anywhere in the name: PVFP_TmsSham_SV_Aug25_photometry):
    % SV, December 9, 2026: I changed
    % if isempty(regexpi(nm, 'tms', 'once')) || ~isempty(regexpi(nm, pmaDay, 'once')), continue; end
    % to this (FCXD_Plot_SVv1.5.0, free day tags: a tms_EZM Day folder has TMS in its name but is a PMA day, so any
    % Day folder fplot.load_experiment reads is left out, fplot.day_folder; listed only for names with TMS in them):
    if isempty(regexpi(nm, 'tms', 'once')) || ~isempty(regexpi(nm, pmaDay, 'once')) || ...
            ~isempty(fplot.day_folder(root, nm))
        continue;
    end
    %
    %
    folder = fullfile(root, nm);
    B = fphot.find_blocks(folder);
    % SV, December 5, 2026: I added (blocks one level down, in Tms1 / Tms10 / Sham1 / Sham10: find_blocks goes that
    % deep only under PMA Day folders)
    inner = dir(folder);
    inner = inner([inner.isdir] & ~startsWith({inner.name}, {'.', '_'}));
    for s = 1:numel(inner)
        sub = fullfile(folder, inner(s).name);
        if ~isempty(dir(fullfile(sub, '*.tsq'))), continue; end      % a block itself: found above
        B2 = fphot.find_blocks(sub);
        if isempty(B2), continue; end
        B2 = B2(~ismember({B2.folder}, sub));                        % only the blocks inside it
        if isempty(B), B = B2; else, B = [B, B2]; end %#ok<AGROW>
    end
    %
    if isempty(B), continue; end
    notes = {};
    bad = cellfun(@isempty, {B.mouse});
    for k = find(bad)
        notes{end + 1, 1} = sprintf('TMS %s: %s has no Subject in Notes.txt (left out)', nm, B(k).name); %#ok<AGROW>
    end
    B = B(~bad);
    [B.label] = deal(''); [B.order] = deal(0);
    % SV, December 5, 2026: I added (the condition and session from Tms1 / Sham10 names, per block)
    [tagCond, tagNum] = nameTags(B, folder);
    %
    % SV, December 7, 2026: I added (two recordings of one mouse in one session folder, as SDIG_04's Tms10 on
    % 2026-12-07: a 1.5 min false start, then the 14 min session. Both said Session 10, so the time-order rule
    % made them Session 2 and 3. The longest is the session, the other is left out and named in Notes)
    drop = false(1, numel(B)); seen = false(1, numel(B));
    for k = 1:numel(B)
        if seen(k) || ~isfinite(tagNum(k)), continue; end
        same = find(strcmp({B.mouse}, B(k).mouse) & tagNum == tagNum(k) & strcmp(tagCond, tagCond{k}));
        seen(same) = true;
        if numel(same) < 2, continue; end
        len = [B(same).minutes];
        len(~isfinite(len)) = -Inf;
        [~, best] = max(len);
        for q = same(setdiff(1:numel(same), best))
            drop(q) = true;
            notes{end + 1, 1} = sprintf(['TMS %s: %s has %d recordings for Session %d, the longest kept, %s ' ...
                '(%.1f min) left out'], nm, B(q).mouse, numel(same), tagNum(q), B(q).name, B(q).minutes); %#ok<AGROW>
        end
    end
    B = B(~drop); tagCond = tagCond(~drop); tagNum = tagNum(~drop);
    %
    mice = unique({B.mouse});
    cond = repmat({''}, 1, numel(mice));                % SV, December 5, 2026: I added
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
        % SV, December 5, 2026: I added (every block of this mouse named Tms<n> / Sham<n>: use those numbers, and
        % its condition when they agree)
        if all(isfinite(tagNum(j))) && numel(unique(tagNum(j))) == numel(j)
            lab = arrayfun(@(x) sprintf('Session %d', x), tagNum(j), 'UniformOutput', false);
        end
        cj = unique(tagCond(j));
        if numel(cj) == 1, cond{m} = cj{1}; end
        %
        for q = 1:numel(j), B(j(q)).label = lab{q}; B(j(q)).order = q; end
    end
    labels = unique({B.label});
    num = cellfun(@(s) sscanf(s, 'Session %d'), labels);
    [~, o] = sort(num);
    % SV, December 5, 2026: I changed
    % D(end + 1) = struct('name', nm, 'folder', folder, 'blocks', B, 'mice', {mice}, 'labels', {labels(o)}, ...
    %     'notes', {notes}); %#ok<AGROW>
    % to this (+ condition):
    D(end + 1) = struct('name', nm, 'folder', folder, 'blocks', B, 'mice', {mice}, 'labels', {labels(o)}, ...
        'notes', {notes}, 'condition', {cond}); %#ok<AGROW>
    %
end
end

% SV, December 5, 2026: I added this function
function [cond, num] = nameTags(B, dayFolder)
% Each block's condition ('tms', 'sham' or '') and session number (NaN = none) from the folder it sits in under the
% TMS day (Tms1, Sham10) or else from its own name (PVFP_28_Tms1_SV_Aug25). "TmsSham" names no condition.
cond = repmat({''}, 1, numel(B));
num = nan(1, numel(B));
re = '(?:^|[_\s-])(tms|sham)[_\s-]?(\d+)(?:$|[_\s-])';
for k = 1:numel(B)
    parent = fileparts(B(k).folder);
    names = {};
    if ~strcmpi(strtrim(parent), strtrim(dayFolder)), [~, pn, pe] = fileparts(parent); names{end + 1} = [pn pe]; end %#ok<AGROW>
    names{end + 1} = B(k).name; %#ok<AGROW>
    for n = 1:numel(names)
        tok = regexpi(names{n}, re, 'tokens', 'once');
        if isempty(tok), continue; end
        cond{k} = lower(tok{1});
        num(k) = str2double(tok{2});
        break;
    end
end
end

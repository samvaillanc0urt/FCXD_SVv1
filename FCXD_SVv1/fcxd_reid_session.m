function out = fcxd_reid_session(mode, a, b, opt)
%FCXD_REID_SESSION  Change a recorded session's Experiment ID (v1.6.6).
%   SV, November 16, 2026: I added (new file). Sam: "make it editable so that it can be changed if we discover an
%   error in the naming"; Session tools > Change a session's Experiment ID (pick A,
%   design\session_tools_pick_A (Sam 2026-11-16).md).
%
%   PL = fcxd_reid_session('plan', sessDir, newId, opt)   what would change; touches nothing
%   R  = fcxd_reid_session('apply', PL)                    does it, in order, and stops at the first problem
%
%   opt.boxDir   the Copy to Box folder ('' = leave Box alone). The Box copy is looked for at
%                <boxDir>\<condition>\<session>\ (and the raw .avi at <boxDir>\<condition>\og_large_vids\)
%   opt.ffmpeg   ffmpeg.exe ('' = the .mp4's title/comment are not rewritten)
%
%   What changes (local data folder first, then the Box copy):
%     - every file and folder in the session folder (and quicktrack\, *_analyzed\, ...) whose name starts with
%       the old ID: the old ID at the start of the name becomes the new one
%     - the raw .avi in og_large_vids\ (same rule)
%       SV, November 19, 2026: I added  (v1.6.9: and in the experiment's og_raw_vids\, <root>\og_raw_vids and
%       <boxDir>\og_raw_vids, renamed where it is: that folder is the same for every Day)
%       SV, November 21, 2026: I added  (v1.7.3: and in og_large_vids\<experiment>_og_large_vids\<Day> next to the
%       experiment (FCXD_SVv1.largeVidDir), PC and Box: renamed, and moved to the new ID's Day folder there)
%     - the session folder itself (and its Day folder, if the new ID has another group / Day)
%     - the .mat: exp_ID, and the old ID in the file names saved in session_info and rois; session_info.reid
%       keeps a record (old ID, new ID, time)
%     - the .mp4's title and comment (stream copy, seconds). The ID drawn on the video's bar (v1.6.6 videos)
%       stays old until the video is made again from the raw .avi (Session tools > Compress + upload again).
%   Nothing is deleted. A log of every step goes into the session folder (reid_log_<time>.txt).
%
%   PL fields: ok, blockers (cellstr), warnings (cellstr), oldId, newId, oldDir, newDir, ops (struct array:
%   where 'local' | 'box', kind 'rename' | 'mkdir' | 'mat' | 'mp4meta' | 'copy', from, to), preview (text)
if nargin < 4, opt = struct(); end
switch mode
    case 'plan', out = planIt(a, b, opt);
    case 'apply', out = applyIt(a);
    otherwise, error('fcxd_reid_session: mode is ''plan'' or ''apply''.');
end
end


function PL = planIt(sessDir, newId, opt)
if ~isfield(opt, 'boxDir'), opt.boxDir = ''; end
if ~isfield(opt, 'ffmpeg'), opt.ffmpeg = ''; end
sessDir = char(sessDir); newId = strtrim(char(newId));
PL = struct('ok', false, 'blockers', {{}}, 'warnings', {{}}, 'oldId', '', 'newId', newId, 'oldDir', sessDir, ...
    'newDir', '', 'mat', '', 'ops', struct('where', {}, 'kind', {}, 'from', {}, 'to', {}), 'preview', '', ...
    'ffmpeg', opt.ffmpeg, 'burnedId', false, 'swaps', {{}});
if ~isfolder(sessDir), PL.blockers{end+1} = ['Not a folder: ' sessDir]; PL = finish(PL); return; end
% the rig .mat (ts + exp_ID); the newest if a failed start left another
m = dir(fullfile(sessDir, '*_20*.mat'));
m = m(~[m.isdir]);
keep = false(size(m));
for k = 1:numel(m)
    try
        w = whos('-file', fullfile(m(k).folder, m(k).name));
        keep(k) = all(ismember({'ts', 'exp_ID'}, {w.name}));
    catch
    end
end
m = m(keep);
if isempty(m)
    PL.blockers{end+1} = 'No session file (.mat with the Experiment ID) in this folder. Pick the session''s own folder.';
    PL = finish(PL); return;
end
[~, newest] = max([m.datenum]); m = m(newest);
PL.mat = fullfile(m.folder, m.name);
d = load(PL.mat, 'exp_ID');
oldId = strtrim(char(string(d.exp_ID)));
PL.oldId = oldId;
if strcmp(oldId, newId), PL.blockers{end+1} = 'The new ID is the same as the old one.'; end
In = fcxd_parse_id(newId); Io = fcxd_parse_id(oldId);
if ~In.ok, PL.blockers{end+1} = ['New ID: ' In.message]; end
if ~isempty(PL.blockers), PL = finish(PL); return; end
[parent, sessName, e1] = fileparts(sessDir); sessName = [sessName e1];   % an ID has dots (Fib.PMA_...)
[root, condName, e2] = fileparts(parent); condName = [condName e2];
if ~strcmp(sessName, oldId)
    PL.warnings{end+1} = sprintf('The folder is called %s, the session file says %s. Files starting with %s are renamed.', ...
        sessName, oldId, oldId);
end
if strcmp(In.condition, Io.condition) || ~strcmp(condName, Io.condition)
    newParent = parent;                         % same Day folder (or an unusual layout: stay in it)
    if ~strcmp(In.condition, Io.condition)
        PL.warnings{end+1} = sprintf(['The new ID belongs in %s, but this session is not in a %s folder (it is in %s). ' ...
            'It stays in %s; move it by hand if needed.'], In.condition, Io.condition, condName, condName);
    end
else
    newParent = fullfile(root, In.condition);
end
PL.newDir = fullfile(newParent, In.sessionName);
% texts saved in the .mat: paths with the Day folder change with it, then the ID anywhere
% SV, November 19, 2026: I changed
% PL.swaps = {[filesep Io.condition filesep oldId], [filesep In.condition filesep newId]; ...
%     [filesep Io.condition filesep 'og_large_vids' filesep oldId], [filesep In.condition filesep 'og_large_vids' filesep newId]; ...
%     oldId, newId};
% to this:  (v1.6.9: + the experiment's og_raw_vids, where the raw .avi keeps its folder)
PL.swaps = {[filesep Io.condition filesep oldId], [filesep In.condition filesep newId]; ...
    [filesep Io.condition filesep 'og_large_vids' filesep oldId], [filesep In.condition filesep 'og_large_vids' filesep newId]; ...
    [filesep 'og_raw_vids' filesep oldId], [filesep 'og_raw_vids' filesep newId]; ...
    oldId, newId};
%
if isfolder(PL.newDir)
    PL.blockers{end+1} = ['A folder for the new ID already exists: ' PL.newDir];
    PL = finish(PL); return;
end
% --- local: names inside the session folder (deepest first), then the folder
ops = renameInside(sessDir, oldId, newId, 'local');
newMat = fullfile(sessDir, renameOne(m.name, oldId, newId));
ops(end+1) = op('local', 'mat', newMat, '');
mp4s = dir(fullfile(sessDir, '*_preprocessed.mp4'));
for k = 1:numel(mp4s)
    to = fullfile(sessDir, renameOne(mp4s(k).name, oldId, newId));
    if ~isempty(opt.ffmpeg)
        ops(end+1) = op('local', 'mp4meta', to, ''); %#ok<AGROW>
    end
    PL.burnedId = PL.burnedId || hasIdTitle(opt.ffmpeg, fullfile(mp4s(k).folder, mp4s(k).name));
end
if ~strcmp(newParent, parent), ops(end+1) = op('local', 'mkdir', newParent, ''); end
ops(end+1) = op('local', 'rename', sessDir, PL.newDir);
% raw .avi in og_large_vids
raw = dir(fullfile(parent, 'og_large_vids', [oldId '_*.avi']));
for k = 1:numel(raw)
    if ~strcmp(newParent, parent), ops(end+1) = op('local', 'mkdir', fullfile(newParent, 'og_large_vids'), ''); end %#ok<AGROW>
    ops(end+1) = op('local', 'rename', fullfile(raw(k).folder, raw(k).name), ...
        fullfile(newParent, 'og_large_vids', renameOne(raw(k).name, oldId, newId))); %#ok<AGROW>
end
% SV, November 19, 2026: I added  (v1.6.9: the experiment's og_raw_vids, renamed where it is)
raw2 = dir(fullfile(root, 'og_raw_vids', [oldId '_*.avi']));
for k = 1:numel(raw2)
    ops(end+1) = op('local', 'rename', fullfile(raw2(k).folder, raw2(k).name), ...
        fullfile(raw2(k).folder, renameOne(raw2(k).name, oldId, newId))); %#ok<AGROW>
end
raw = [raw; raw2];   % (the preview counts both)
%
% SV, November 21, 2026: I added
% (v1.7.3: og_large_vids\<experiment>_og_large_vids\<Day> next to the experiment: renamed, and moved to the new ID's Day
% folder there when the Day changes)
lvOld = FCXD_SVv1.largeVidDir(root, Io.condition); lvNew = FCXD_SVv1.largeVidDir(root, In.condition);
if ~strcmp(newParent, fullfile(root, In.condition)), lvNew = lvOld; end      % (the session stays in its folder: so does the video)
raw3 = dir(fullfile(lvOld, [oldId '_*.avi']));
for k = 1:numel(raw3)
    if ~strcmp(lvNew, lvOld), ops(end+1) = op('local', 'mkdir', lvNew, ''); end %#ok<AGROW>
    ops(end+1) = op('local', 'rename', fullfile(raw3(k).folder, raw3(k).name), ...
        fullfile(lvNew, renameOne(raw3(k).name, oldId, newId))); %#ok<AGROW>
end
raw = [raw; raw3];
%
% --- Box copy
nBox = 0;
if ~isempty(opt.boxDir) && ~Io.isTest
    bOld = fullfile(opt.boxDir, Io.condition, Io.sessionName);
    bNew = fullfile(opt.boxDir, In.condition, In.sessionName);
    if isfolder(bOld)
        if isfolder(bNew)
            PL.blockers{end+1} = ['The Box copy for the new ID already exists: ' bNew];
        else
            bops = renameInside(bOld, oldId, newId, 'box');
            nBox = numel(bops);
            bops(end+1) = op('box', 'copy', fullfile(PL.newDir, renameOne(m.name, oldId, newId)), ...
                fullfile(bOld, renameOne(m.name, oldId, newId)));
            for k = 1:numel(mp4s)
                bm = fullfile(bOld, renameOne(mp4s(k).name, oldId, newId));
                if ~isempty(opt.ffmpeg) && isfile(fullfile(bOld, mp4s(k).name))
                    bops(end+1) = op('box', 'copy', fullfile(PL.newDir, renameOne(mp4s(k).name, oldId, newId)), bm); %#ok<AGROW>
                end
            end
            if ~strcmp(In.condition, Io.condition), bops(end+1) = op('box', 'mkdir', fileparts(bNew), ''); end
            bops(end+1) = op('box', 'rename', bOld, bNew);
            braw = dir(fullfile(opt.boxDir, Io.condition, 'og_large_vids', [oldId '_*.avi']));
            for k = 1:numel(braw)
                bops(end+1) = op('box', 'mkdir', fullfile(opt.boxDir, In.condition, 'og_large_vids'), ''); %#ok<AGROW>
                bops(end+1) = op('box', 'rename', fullfile(braw(k).folder, braw(k).name), ...
                    fullfile(opt.boxDir, In.condition, 'og_large_vids', renameOne(braw(k).name, oldId, newId))); %#ok<AGROW>
            end
            % SV, November 19, 2026: I added  (v1.6.9: <Box experiment>\og_raw_vids, renamed where it is)
            braw2 = dir(fullfile(opt.boxDir, 'og_raw_vids', [oldId '_*.avi']));
            for k = 1:numel(braw2)
                bops(end+1) = op('box', 'rename', fullfile(braw2(k).folder, braw2(k).name), ...
                    fullfile(braw2(k).folder, renameOne(braw2(k).name, oldId, newId))); %#ok<AGROW>
            end
            %
            % SV, November 21, 2026: I added  (v1.7.3: Box's og_large_vids\<experiment>_og_large_vids\<Day>, like the PC)
            blOld = FCXD_SVv1.largeVidDir(opt.boxDir, Io.condition); blNew = FCXD_SVv1.largeVidDir(opt.boxDir, In.condition);
            braw3 = dir(fullfile(blOld, [oldId '_*.avi']));
            for k = 1:numel(braw3)
                if ~strcmp(blNew, blOld), bops(end+1) = op('box', 'mkdir', blNew, ''); end %#ok<AGROW>
                bops(end+1) = op('box', 'rename', fullfile(braw3(k).folder, braw3(k).name), ...
                    fullfile(blNew, renameOne(braw3(k).name, oldId, newId))); %#ok<AGROW>
            end
            %
            ops = [ops, bops];
        end
    else
        PL.warnings{end+1} = ['No Box copy found at ' bOld ' (nothing changed in Box).'];
    end
end
PL.ops = ops;
if isempty(opt.ffmpeg)
    PL.warnings{end+1} = 'ffmpeg not found: the .mp4''s title/comment keep the old ID.';
end
if any(endsWith({ops.from}, '_analyzed'))
    PL.warnings{end+1} = 'Analysis results (_analyzed) keep the old ID inside their files. Run Analyze again to refresh them.';
end
if PL.burnedId
    PL.warnings{end+1} = ['The ID drawn on the video''s bar stays old until the video is made again from the raw .avi ' ...
        '(Session tools > Compress + upload again).'];
end
% preview text
L = {sprintf('%s  ->  %s', oldId, newId), ''};
L{end+1} = sprintf('Folder:  %s', sessDir);
L{end+1} = sprintf('     ->  %s', PL.newDir);
nLoc = sum(strcmp({ops.where}, 'local') & strcmp({ops.kind}, 'rename')) - 1;
% SV, November 19, 2026: I changed
% L{end+1} = sprintf('%d file(s) / folder(s) renamed inside it, %d raw video(s) in og_large_vids', nLoc - numel(raw), numel(raw));
% to this:  (v1.6.9: the raw video can be in og_raw_vids too)
% SV, November 21, 2026: I changed
% L{end+1} = sprintf('%d file(s) / folder(s) renamed inside it, %d raw video(s) in og_raw_vids / og_large_vids', ...
%     nLoc - numel(raw), numel(raw));
% to this:  (v1.7.3: the raw video is usually in the og_large_vids folder next to the experiment now)
L{end+1} = sprintf('%d file(s) / folder(s) renamed inside it, %d raw video(s) (og_large_vids / og_raw_vids)', ...
    nLoc - numel(raw), numel(raw));
%
%
L{end+1} = 'The .mat: exp_ID and the file names saved in it';
if ~isempty(opt.ffmpeg) && ~isempty(mp4s), L{end+1} = 'The .mp4: title and comment (seconds, no re-encode)'; end
if nBox > 0 || any(strcmp({ops.where}, 'box'))
    L{end+1} = sprintf('Box: %s -> %s, %d name(s) inside, the .mat and .mp4 copied again', ...
        fullfile(Io.condition, Io.sessionName), fullfile(In.condition, In.sessionName), nBox);
end
if ~isempty(PL.warnings), L = [L, {''}, strcat({'Note: '}, PL.warnings)]; end
PL.preview = strjoin(L, newline);
PL = finish(PL);
end


function PL = finish(PL)
PL.ok = isempty(PL.blockers);
if ~PL.ok && isempty(PL.preview), PL.preview = strjoin(PL.blockers, newline); end
end


function o = op(where, kind, from, to)
o = struct('where', where, 'kind', kind, 'from', from, 'to', to);
end


function n = renameOne(name, oldId, newId)
if startsWith(name, oldId), n = [newId name(numel(oldId) + 1:end)]; else, n = name; end
end


function ops = renameInside(d, oldId, newId, where)
% names starting with the old ID, two levels deep, deepest first (files inside a folder before the folder)
ops = struct('where', {}, 'kind', {}, 'from', {}, 'to', {});
L = dir(d); L = L(~ismember({L.name}, {'.', '..'}));
for k = 1:numel(L)
    if L(k).isdir
        L2 = dir(fullfile(d, L(k).name)); L2 = L2(~ismember({L2.name}, {'.', '..'}) & ~[L2.isdir]);
        for j = 1:numel(L2)
            if startsWith(L2(j).name, oldId)
                ops(end+1) = op(where, 'rename', fullfile(d, L(k).name, L2(j).name), ...
                    fullfile(d, L(k).name, renameOne(L2(j).name, oldId, newId))); %#ok<AGROW>
            end
        end
    end
end
for k = 1:numel(L)
    if startsWith(L(k).name, oldId)
        ops(end+1) = op(where, 'rename', fullfile(d, L(k).name), fullfile(d, renameOne(L(k).name, oldId, newId))); %#ok<AGROW>
    end
end
end


function tf = hasIdTitle(ffmpeg, mp4)
% a v1.6.6 video has the ID in its title (and drawn on its bar)
tf = false;
if isempty(ffmpeg), return; end
fp = fullfile(fileparts(ffmpeg), 'ffprobe.exe');
if ~isfile(fp), return; end
[st, o] = system(sprintf('"%s" -v error -show_entries format_tags=title -of default=nw=1:nk=1 "%s"', fp, mp4));
tf = st == 0 && ~isempty(strtrim(o));
end


function R = applyIt(PL)
R = struct('ok', false, 'done', {{}}, 'error', '', 'log', '');
if ~PL.ok, R.error = strjoin(PL.blockers, ' '); return; end
oldId = PL.oldId; newId = PL.newId;
cur = PL.oldDir;          % where the session folder is now (local ops before its rename use it)
for k = 1:numel(PL.ops)
    o = PL.ops(k);
    try
        switch o.kind
            case 'mkdir'
                if ~isfolder(o.from), mkdir(o.from); end
                R.done{end+1} = ['made folder ' o.from];
            case 'rename'
                if ~isfile(o.from) && ~isfolder(o.from), error('it is not there any more'); end
                if isfile(o.to) || isfolder(o.to), error('%s already exists', o.to); end
                [okm, msg] = movefile(o.from, o.to);
                if ~okm, error('%s', msg); end
                R.done{end+1} = sprintf('renamed %s -> %s', o.from, o.to);
                if strcmp(o.where, 'local') && strcmp(o.from, PL.oldDir), cur = o.to; end
            case 'mat'
                f = o.from;
                S = load(f);
                keep = intersect(fieldnames(S), {'exp_ID', 'session_info', 'rois'});
                S2 = struct();
                for q = 1:numel(keep), S2.(keep{q}) = swapId(S.(keep{q}), PL.swaps); end
                S2.exp_ID = newId;
                if ~isfield(S2, 'session_info') || ~isstruct(S2.session_info), S2.session_info = struct(); end
                rec = struct('from', oldId, 'to', newId, 'when', datestr(now, 'yyyy-mm-dd HH:MM:SS'));
                if isfield(S2.session_info, 'reid') && isstruct(S2.session_info.reid)
                    S2.session_info.reid(end+1) = rec;
                else
                    S2.session_info.reid = rec;
                end
                save(f, '-struct', 'S2', '-append');
                R.done{end+1} = ['updated exp_ID and file names in ' f];
            case 'mp4meta'
                f = o.from; tmp = [f(1:end - 4) '.reid_tmp.mp4'];
                cmd = sprintf(['"%s" -y -v error -i "%s" -map 0 -c copy -metadata title="%s" ' ...
                    '-metadata comment="FCXD_SVv1 Experiment ID: %s" "%s"'], PL.ffmpeg, f, newId, newId, tmp);
                [st, msg] = system(cmd);
                if st ~= 0 || ~isfile(tmp), error('ffmpeg: %s', strtrim(msg)); end
                d1 = dir(f); d2 = dir(tmp);
                if d2.bytes < 0.98 * d1.bytes, delete(tmp); error('the rewritten .mp4 came out too small'); end
                [okm, msg] = movefile(tmp, f, 'f');
                if ~okm, error('%s', msg); end
                R.done{end+1} = ['title/comment set in ' f];
            case 'copy'
                src = o.from;
                if ~isfile(src), src = strrep(src, PL.newDir, cur); end
                [okc, msg] = copyfile(src, o.to, 'f');
                if ~okc, error('%s', msg); end
                R.done{end+1} = sprintf('copied %s -> %s', src, o.to);
        end
    catch e
        R.error = sprintf('Stopped at step %d of %d (%s %s): %s', k, numel(PL.ops), o.kind, o.from, e.message);
        break;
    end
end
R.ok = isempty(R.error);
% log into the session folder (wherever it is now)
try
    R.log = fullfile(cur, sprintf('reid_log_%s.txt', datestr(now, 'yyyymmdd_HHMMSS')));
    fid = fopen(R.log, 'w');
    fprintf(fid, 'Experiment ID changed by FCXD_SVv1 Session tools, %s\r\n%s -> %s\r\n\r\n', ...
        datestr(now, 'yyyy-mm-dd HH:MM:SS'), oldId, newId);
    fprintf(fid, '%s\r\n', R.done{:});
    if ~R.ok, fprintf(fid, '\r\nNOT FINISHED: %s\r\n', R.error); end
    fclose(fid);
catch
end
end


function v = swapId(v, sw)
% each sw(k, 1) -> sw(k, 2), in order, in every text inside v (structs, cells, strings), nothing else changed
if ischar(v)
    for k = 1:size(sw, 1), v = strrep(v, sw{k, 1}, sw{k, 2}); end
elseif isstring(v)
    for k = 1:size(sw, 1), v = replace(v, sw{k, 1}, sw{k, 2}); end
elseif iscell(v)
    for k = 1:numel(v), v{k} = swapId(v{k}, sw); end
elseif isstruct(v)
    f = fieldnames(v);
    for k = 1:numel(v)
        for j = 1:numel(f), v(k).(f{j}) = swapId(v(k).(f{j}), sw); end
    end
end
end

function fcxd_selftest_v177_clear(o, chk)
% SV, December 8, 2026: I added this file (v1.7.7, T39).
% Sam: "when i hit clear jobs both in video jobs and retrack, that means clear. the next time i open fcxd i dont want to
% see them back in the window." Re-track's Clear finished moved each row's <key>.json and _progress.json to cleared\ but
% left <key>.item.json, which load() reads at start-up, so the rows came back (Cajal: 8 rows from 11-21; the rig: 2 from
% 12-02). Video jobs' Clear was already permanent (T22, T28). Here: rows planted in the test app's own retrack folder
% (CtlDir is the test control folder, never the real one), none "waiting", so no worker ever starts.
fprintf('\n--- T39: v1.7.7 Re-track Clear finished stays cleared after a restart ---\n');
app = FCXD_SVv1('simulate', 'quiet');
cl = onCleanup(@() closeIt(app));
Rt = app.Retrack;
chk('T39 the Re-track folder is the test control folder, not the real one', ...
    contains(Rt.Dir, 'FCXD_SVv1_ctl_test'), Rt.Dir);
Rt.Q(:) = [];
app.Running = true;   % as during a session: the panel's timer then leaves the "still uploading" row alone (uploads())
cd0 = fullfile(Rt.Dir, 'cleared');
tag = ['t39_' datestr(now, 'HHMMSSFFF')];
states = {'done', 'failed', 'cancelled', 'done'};
ups = {'', '', '', 'pending'};
keys = cell(1, 4);
for k = 1:4
    keys{k} = sprintf('%s_%d', tag, k);
    q = struct('key', keys{k}, 'id', ['T39_' num2str(k)], 'sessDir', fullfile(o.dir, 't39', num2str(k)), ...
        'jobFile', fullfile(Rt.Dir, [keys{k} '.json']), 'progress', fullfile(Rt.Dir, [keys{k} '_progress.json']), ...
        'cancel', fullfile(Rt.Dir, [keys{k} '.cancel']), 'state', states{k}, 'launched', 0, 'pid', 0, 'msg', '', ...
        'upload', ups{k});
    Rt.Q(end + 1) = q;
    Rt.saveItem(numel(Rt.Q));
    writeTxt(q.jobFile, '{}'); writeTxt(q.progress, '{}');
end
writeTxt(fullfile(Rt.Dir, [keys{3} '.cancel']), '');
% a row cleared by v1.7.6 or older: its job file already in cleared\, its .item.json still at the top
old = [tag '_old'];
qo = Rt.Q(1); qo.key = old; qo.id = 'T39_old';
fid = fopen(fullfile(Rt.Dir, [old '.item.json']), 'w'); fwrite(fid, jsonencode(qo), 'char'); fclose(fid);
if ~isfolder(cd0), mkdir(cd0); end
writeTxt(fullfile(cd0, [old '.json']), '{}');

Rt.clearFinished();
left = {Rt.Q.key};
gone = cellfun(@(k) ~isfile(fullfile(Rt.Dir, [k '.item.json'])) && isfile(fullfile(cd0, [k '.item.json'])), keys(1:3));
chk('T39 Clear finished: done, failed and cancelled rows go, with their .item.json moved to cleared\ (and the .cancel)', ...
    isequal(left, keys(4)) && all(gone) && isfile(fullfile(cd0, [keys{3} '.cancel'])), strjoin(left, ','));
chk('T39 a finished row still uploading stays, its files where they were', ...
    isfile(fullfile(Rt.Dir, [keys{4} '.item.json'])) && isfile(fullfile(Rt.Dir, [keys{4} '.json'])), '');
% the start-up again: the list as load() rebuilds it from the folder
Rt.Q(:) = [];
Rt.load();
mine = {Rt.Q.key};
mine = mine(startsWith(mine, tag));
chk('T39 after a restart only the row that was not cleared is back', isequal(mine, keys(4)), strjoin(mine, ','));
chk('T39 a row cleared by an older version stays cleared, its .item.json moved to cleared\', ...
    ~isfile(fullfile(Rt.Dir, [old '.item.json'])) && isfile(fullfile(cd0, [old '.item.json'])), '');
% tidy: this test's own files only
Rt.Q(:) = [];
app.Running = false;
for f = [dir(fullfile(Rt.Dir, [tag '*'])); dir(fullfile(cd0, [tag '*']))]'
    try delete(fullfile(f.folder, f.name)); catch, end
end
clear cl
end

function writeTxt(p, s)
fid = fopen(p, 'w'); fwrite(fid, s, 'char'); fclose(fid);
end

function closeIt(a)
try
    if isvalid(a), a.shutdown(); if isvalid(a.Fig), delete(a.Fig); end, end
catch
end
end

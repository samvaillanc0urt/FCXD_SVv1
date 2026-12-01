function r = fcxd_disk_check(folder, testMB)
%FCXD_SVv1_DISK_CHECK  Free space and real (uncached) write speed of a folder.
%   Raw video needs ~40 MB/s (1024 x 768 x 50 fps). Below 80 MB/s there is
%   little margin (e.g. while a video job reads from the same disk).
%   r: folder, freeGB, writeMBps, isBox, ok, level ('ok'|'slow'|'too slow'|'error'), message
if nargin < 2, testMB = 256; end
r = struct('folder', folder, 'freeGB', NaN, 'writeMBps', NaN, 'isBox', false, ...
    'ok', false, 'level', 'error', 'message', '');
r.isBox = ~isempty(regexpi(folder, '\\Box\\|\\Box$|Box Sync', 'once'));
if ~isfolder(folder)
    r.message = 'Folder does not exist';
    return;
end
try
    r.freeGB = java.io.File(folder).getUsableSpace() / 2^30;
catch
end
f = fullfile(folder, sprintf('_fcxd_speedtest_%d.tmp', randi(1e6)));
try
    NET.addAssembly('System');
    chunk = 4 * 2^20;
    buf = NET.createArray('System.Byte', chunk);
    fs = System.IO.FileStream(f, System.IO.FileMode.Create, System.IO.FileAccess.Write, ...
        System.IO.FileShare.None, chunk, System.IO.FileOptions.WriteThrough);
    n = ceil(testMB * 2^20 / chunk);
    t = tic;
    for k = 1:n
        fs.Write(buf, 0, chunk);
    end
    fs.Flush(true);
    el = toc(t);
    fs.Close();
    r.writeMBps = n * chunk / 2^20 / el;
catch e
    r.message = ['Write test failed: ' e.message];
    try fs.Close(); catch, end
    if isfile(f), delete(f); end
    return;
end
if isfile(f), delete(f); end

if r.writeMBps >= 80
    r.level = 'ok';
elseif r.writeMBps >= 45
    r.level = 'slow';
else
    r.level = 'too slow';
end
r.ok = ~strcmp(r.level, 'too slow');
r.message = sprintf('%.0f GB free, writes %.0f MB/s', r.freeGB, r.writeMBps);
switch r.level
    case 'slow'
        r.message = [r.message ' (OK, little margin)'];
    case 'too slow'
        r.message = [r.message ' - TOO SLOW for raw video (needs 45+)'];
end
if r.isBox
    r.message = [r.message '. Box folder: raw videos (~50 GB) will upload to Box'];
end
end

function PF = fcxd_selftest_preflight(folder, needGB, opt)
%FCXD_SELFTEST_PREFLIGHT  Is this PC ready for a self-test run? Refuses with the reason, in seconds.
%   PF = fcxd_selftest_preflight(folder, needGB)
%   folder  where the run writes (fcxd_selftest's 'dir')
%   needGB  free space wanted on that drive (wd2la's D: loses about 2x what the tests write)
%   PF.ok, PF.reasons (cell, what is wrong and what to do), PF.lines (cell, everything looked at)
%
%   Looks at: free space on the run's drive and on C: (the test apps' control folder is in %TEMP%), whether the
%   folder can be written, the drive's write speed (the app's own Launch check, fcxd_disk_check), unfinished test
%   video jobs left from an earlier run, and other MATLAB / job PowerShell / ffmpeg processes (they slow the
%   timing checks and compete for the disk).
%   opt (optional struct, for checking this function): jobDir, minCGB, procNames (cell), selfPids.
%
% SV, November 21, 2026: I added this file (v1.7.4 self-test speed-ups; Sam: "sure ... incorperate this info future
% tests"; notes\Full self-test - needed, cost, speed-ups (2026-11-21).md: 5 of 12 full runs were spoiled by D: space
% or leftovers although a rule said to look first, so the run now looks itself and refuses).
if nargin < 3, opt = struct(); end
if ~isfield(opt, 'jobDir'), opt.jobDir = fullfile(tempdir, 'FCXD_SVv1_ctl_test', 'work', 'jobs'); end
if ~isfield(opt, 'minCGB'), opt.minCGB = 3; end
if ~isfield(opt, 'procNames'), opt.procNames = {'MATLAB.exe', 'powershell.exe', 'pwsh.exe', 'ffmpeg.exe'}; end
PF = struct('ok', true, 'reasons', {{}}, 'lines', {{}});
t0 = tic;

% ---- the run's folder: exists, writable, free space, speed
if ~isfolder(folder)
    try mkdir(folder); catch, end
end
f = fullfile(folder, sprintf('_preflight_%d.tmp', randi(1e6)));
fid = fopen(f, 'w');
if fid < 0
    bad(sprintf('The test folder can''t be written: %s', folder));
else
    fclose(fid); delete(f);
end
gb = freeGB(folder);
note(sprintf('%s (the test folder''s drive) %.1f GB free, want %.0f GB', drive(folder), gb, needGB));
if gb < needGB
    bad(sprintf(['%s has %.1f GB free; this run wants %.0f GB (about 2x what it writes: on wd2la D: loses about ' ...
        '2x). Free space first (my own test output: D:\\FCXD_SVv1_selftest, standing OK, MANIFEST entry).'], ...
        drive(folder), gb, needGB));
end
cGB = freeGB(tempdir);
note(sprintf('%s (temp, the test apps'' control folder) %.1f GB free, want %.0f GB', drive(tempdir), cGB, opt.minCGB));
if cGB < opt.minCGB
    bad(sprintf('%s has %.1f GB free (the test apps write their control and job files to %%TEMP%%); want %.0f GB.', ...
        drive(tempdir), cGB, opt.minCGB));
end
if gb >= needGB
    try
        r = fcxd_disk_check(folder, 256);
        note(sprintf('write speed: %s', r.message));
        if ~r.ok
            bad(['The drive is too slow for the test sessions right now (' r.message '). Right after a big delete ' ...
                'wd2la''s D: is slow for a few minutes: wait, then run again.']);
        end
    catch e
        note(['write speed not measured: ' e.message]);
    end
end

% ---- unfinished test video jobs from an earlier run (a new test app would pick them up)
left = {};
if isfolder(opt.jobDir)
    js = dir(fullfile(opt.jobDir, '*_job.json'));
    for k = 1:numel(js)
        stem = regexprep(js(k).name, '_job\.json$', '');
        sf = fullfile(opt.jobDir, [stem '_status.json']);
        st = 'queued (no status yet)';
        if isfile(sf)
            try
                s = jsondecode(FCXD_SVv1.readJson(sf));   % the job runner writes a UTF-8 BOM
                st = char(s.state);
            catch
                st = 'unreadable status';
            end
        end
        if ~any(strcmp(st, {'done', 'failed', 'discarded'}))
            left{end + 1} = sprintf('%s (%s)', stem, st); %#ok<AGROW>
        end
    end
end
note(sprintf('unfinished test jobs in %s: %d', opt.jobDir, numel(left)));
if ~isempty(left)
    bad(sprintf(['%d unfinished test video job(s) from an earlier run: %s. A test app would pick them up. Let them ' ...
        'finish, or move them to %s\\cleared.'], numel(left), strjoin(left(1:min(end, 3)), ', '), opt.jobDir));
end

% ---- other processes that load the PC during a run
P = listProcs(opt.procNames);
if isfield(opt, 'selfPids')
    self = opt.selfPids;
else
    self = selfAndParents(P);
end
others = {};
for k = 1:numel(P)
    if any(P(k).pid == self), continue; end
    nm = lower(P(k).name);
    isJobPs = any(strcmp(nm, {'powershell.exe', 'pwsh.exe'})) && contains(lower(P(k).cmd), 'fcxd_job');
    if strcmp(nm, 'matlab.exe') || strcmp(nm, 'ffmpeg.exe') || isJobPs
        others{end + 1} = sprintf('%s pid %d', P(k).name, P(k).pid); %#ok<AGROW>
    end
end
note(sprintf('other MATLAB / job PowerShell / ffmpeg: %d', numel(others)));
if ~isempty(others)
    bad(sprintf(['Other processes are running: %s. A second MATLAB (or a video job) during a run makes the timing ' ...
        'checks fail (rule: no second MATLAB on wd2la while a run goes). Close them or wait.'], strjoin(others, ', ')));
end
note(sprintf('preflight took %.1f s', toc(t0)));

    function note(s)
        PF.lines{end + 1} = s;
    end
    function bad(s)
        PF.ok = false;
        PF.reasons{end + 1} = s;
    end
end

function gb = freeGB(p)
gb = NaN;
try gb = java.io.File(p).getUsableSpace() / 2^30; catch, end
end

function d = drive(p)
d = regexp(char(p), '^[A-Za-z]:', 'match', 'once');
if isempty(d), d = char(p); end
end

function P = listProcs(names)
% name, pid, parent pid, command line of the named processes (WMI through .NET: fast, no PowerShell start)
P = struct('name', {}, 'pid', {}, 'ppid', {}, 'cmd', {});
q = strjoin(cellfun(@(n) sprintf('Name=''%s''', n), names, 'UniformOutput', false), ' OR ');
try
    NET.addAssembly('System.Management');
    srch = System.Management.ManagementObjectSearcher( ...
        ['SELECT Name, ProcessId, ParentProcessId, CommandLine FROM Win32_Process WHERE ' q]);
    it = srch.Get().GetEnumerator();
    while it.MoveNext()
        m = it.Current;
        c = m.GetPropertyValue('CommandLine');
        if isempty(c), c = ''; else, c = char(c.ToString()); end
        P(end + 1) = struct('name', char(m.GetPropertyValue('Name').ToString()), ...
            'pid', double(m.GetPropertyValue('ProcessId')), ...
            'ppid', double(m.GetPropertyValue('ParentProcessId')), 'cmd', c); %#ok<AGROW>
    end
catch
end
end

function self = selfAndParents(P)
% this MATLAB, and the launcher(s) that started it (bin\matlab.exe waits for bin\win64\MATLAB.exe)
self = feature('getpid');
k = find([P.pid] == self, 1);
while ~isempty(k)
    pp = P(k).ppid;
    k = find([P.pid] == pp, 1);
    if ~isempty(k), self(end + 1) = pp; end %#ok<AGROW>
end
end

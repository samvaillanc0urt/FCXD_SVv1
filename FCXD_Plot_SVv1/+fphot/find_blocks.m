function B = find_blocks(root)
% FPHOT.FIND_BLOCKS  Every TDT recording (block) under an experiment folder, with Synapse's mouse and times.
%
%   B = fphot.find_blocks(root)
%
% A block is a folder with one .tsq file. They are looked for in the experiment folder, its Day folders, and one
% level below those (a block dropped next to the session folders, as Sam did on 2026-12-02, or a
% <session>\<session>_photometry folder, the GitHub pipeline's layout). Folders named outdated, Proposed Trash,
% og_large_vids, QuickTrack and Photometry_Results are skipped. Only folder listings and each block's Notes.txt are
% read (fast; the recordings themselves are read by fphot.read_block on Calculate).
%
% B(k) fields
%   folder     the block folder
%   name       its folder name
%   day        the Day folder it sits in ('' = elsewhere)
%   session    the session folder it sits in ('' = not inside one)
%   subject    Synapse's Subject (Notes.txt), '' if none
%   mouse      subject with the Plot tab's mouse-name rule (fplot.mouse_name: SDIG_3 = SDIG_03)
%   start, stop   datenum ('' in Notes.txt = NaN)
%   minutes    stop - start (NaN if either is missing)
%
% SV, December 2, 2026: I added this file (FCXD_Plot_SVv1.1.0, the Photometry view).

B = struct('folder', {}, 'name', {}, 'day', {}, 'session', {}, 'subject', {}, 'mouse', {}, 'start', {}, ...
    'stop', {}, 'minutes', {});
if isempty(root) || ~isfolder(root), return; end
skip = {'outdated', 'proposed trash', 'og_large_vids', 'quicktrack', 'photometry_results'};
% SV, December 9, 2026: I changed
% dayRe = '^(?:(?:sham|tms)_)?(?:Hab|Train|Retr|Test|Ext)[A-Za-z]*\d*$';
% to this (FCXD_Plot_SVv1.5.0, free day tags: the Day folders fplot.load_experiment reads, fplot.day_folder):
%
B = look(B, root, '', '');
top = subdirs(root, skip);
for i = 1:numel(top)
    d1 = fullfile(root, top{i});
    % SV, December 9, 2026: I changed
    % isDay = ~isempty(regexpi(top{i}, dayRe, 'once'));
    % day = '';
    % if isDay, day = regexprep(top{i}, '^(?i)(sham|tms)_', ''); end
    % to this (OFT, tms_EZM ... too):
    day = fplot.day_folder(root, top{i});
    isDay = ~isempty(day);
    %
    B = look(B, d1, day, '');
    if ~isDay, continue; end
    for j = subdirs(d1, skip)
        d2 = fullfile(d1, j{1});
        B = look(B, d2, day, '');
        for k = subdirs(d2, skip)
            B = look(B, fullfile(d2, k{1}), day, d2);     % <session>\<session>_photometry
        end
    end
end
end

function B = look(B, folder, day, session)
t = dir(fullfile(folder, '*.tsq'));
if numel(t) ~= 1, return; end
[~, name] = fileparts(folder);
if isempty(name), name = folder; end
b = struct('folder', folder, 'name', name, 'day', day, 'session', session, 'subject', '', 'mouse', '', ...
    'start', NaN, 'stop', NaN, 'minutes', NaN);
[b.subject, b.start, b.stop] = readNotes(folder);
if isempty(b.subject)                                  % no Notes.txt: the TDT block name starts with the mouse
    tok = regexp(name, '^(.+?)-\d{6}-\d{6}$', 'tokens', 'once');
    if ~isempty(tok), b.subject = tok{1}; end
end
b.mouse = fplot.mouse_name(b.subject);
if isfinite(b.start) && isfinite(b.stop), b.minutes = (b.stop - b.start) * 1440; end
if isempty(B), B = b; else, B(end + 1) = b; end
end

function c = subdirs(folder, skip)
L = dir(folder);
L = L([L.isdir] & ~startsWith({L.name}, {'.', '_'}));
c = {L.name};
c = c(~ismember(lower(c), skip));
end

function [subj, start, stop] = readNotes(folder)
subj = ''; start = NaN; stop = NaN;
f = fullfile(folder, 'Notes.txt');
if ~isfile(f), return; end
try
    t = strrep(fileread(f), char(0), '');            % Synapse can write Notes.txt as UTF-16
catch
    return;
end
m = regexp(t, 'Subject:\s*([^\r\n]+)', 'tokens', 'once');
if ~isempty(m), subj = strtrim(m{1}); end
start = when(regexp(t, 'Start:\s*([^\r\n]+)', 'tokens', 'once'));
stop = when(regexp(t, 'Stop:\s*([^\r\n]+)', 'tokens', 'once'));
end

function d = when(m)
% "3:19:28pm 12/02/2026" -> datenum
d = NaN;
if isempty(m), return; end
tok = regexpi(strtrim(m{1}), '^(\d+):(\d+):(\d+)\s*(am|pm)\s+(\d+)/(\d+)/(\d+)', 'tokens', 'once');
if isempty(tok), return; end
v = str2double(tok([1 2 3 5 6 7]));
h = mod(v(1), 12);
if strcmpi(tok{4}, 'pm'), h = h + 12; end
d = datenum(v(6), v(4), v(5), h, v(2), v(3));
end

% SV, December 5, 2026: I changed
% function s = data_stamp(root)
% to this (+ progressFcn, for the Open folder loading bar):
function s = data_stamp(root, progressFcn)
%
% FPLOT.DATA_STAMP  A short fingerprint of an experiment's live QuickTrack files, to notice new or changed sessions.
%
%   s = fplot.data_stamp(root)      '' when the folder has none
%   s = fplot.data_stamp(root, @(k, n, day, nSessions, slowSec) ...)   called after each Day folder: k of n Day folders
%                                   done, that Day folder's name, the session folders so far, and how long that Day
%                                   folder took (s; Box Drive fetches an uncached folder's list from the cloud)
%
% Reads only the folder listing (names, sizes, dates), so it is quick. The Plot tab keeps the stamp from when it read
% the experiment and reads it again when the stamp changes (Sam, 2026-11-20: "the plot tab needs a way to go through
% and read the previous days' behavior data so it can be added to the plots").
%
% SV, November 20, 2026: I added this file.
% SV, December 5, 2026: I added (1.1.5, Sam: "we need a loading bar to know what is happening"): the walk goes Day
% folder by Day folder (the folders load_experiment reads), so Open folder can show how far it is. The old single
% wildcard dir also listed every other top folder's subfolders (Histology, outdated, ...), which on Box Drive meant
% fetching folders no session lives in. Same string as before for the Day folders' sessions.

if nargin < 2, progressFcn = []; end              % SV, December 5, 2026: I added
s = '';
if isempty(root) || ~isfolder(root), return; end
% SV, December 5, 2026: I changed
% L = dir(fullfile(root, '*', '*', 'quicktrack', '*_live_quicktrack.mat'));
% if isempty(L), return; end
% to this (Day folders only, one at a time):
% SV, December 9, 2026: I changed
% dayRe = '^(?:(?:sham|tms)_)?((?:Hab|Train|Retr|Test|Ext)[A-Za-z]*\d*)$';   % as fplot.load_experiment
% top = dir(root);
% top = top([top.isdir] & ~ismember({top.name}, {'.', '..'}));
% top = top(~cellfun(@isempty, regexpi({top.name}, dayRe, 'once')));
% to this (FCXD_Plot_SVv1.5.0, free day tags: the Day folders fplot.load_experiment reads, fplot.day_folder):
top = dir(root);
top = top([top.isdir] & ~ismember({top.name}, {'.', '..'}));
top = top(~cellfun(@isempty, arrayfun(@(x) fplot.day_folder(root, x.name), top, 'UniformOutput', false)));
%
L = struct('folder', {}, 'name', {}, 'bytes', {}, 'datenum', {});
nSess = 0;
for i = 1:numel(top)
    t0 = tic;
    day = fullfile(root, top(i).name);
    sub = dir(day);
    sub = sub([sub.isdir] & ~ismember({sub.name}, {'.', '..'}));
    for j = 1:numel(sub)
        q = dir(fullfile(day, sub(j).name, 'quicktrack', '*_live_quicktrack.mat'));
        if ~isempty(q), L = [L; rmfield(q, setdiff(fieldnames(q), fieldnames(L)))]; end %#ok<AGROW>
    end
    nSess = nSess + numel(sub);
    if ~isempty(progressFcn), progressFcn(i, numel(top), top(i).name, nSess, toc(t0)); end
end
if isempty(L), return; end
%
k = strcat({L.folder}, filesep, {L.name}, '|', arrayfun(@(x) sprintf('%d|%.6f', x.bytes, x.datenum), L, ...
    'UniformOutput', false)');
s = strjoin(sort(k), ';');
end

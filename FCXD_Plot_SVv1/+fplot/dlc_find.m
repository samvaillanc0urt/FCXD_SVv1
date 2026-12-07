function [file, note] = dlc_find(sessionFolder, stamp, root)
% FPLOT.DLC_FIND  The DeepLabCut .csv for one session, if the user put one in.
%
%   [file, note] = fplot.dlc_find(sessionFolder, stamp, root)
%     stamp  'camera_YYYY-MM-DD_HH-MM-SS' from the session's video name ('' = unknown)
%     root   the experiment folder (for its DLC Data folder; '' = none)
%     file   '' when there is none;  note  '' or a plain line for Notes (e.g. two files, which one was used)
%
% Where (Sam's pick C, 2026-12-05, "either place"):
%   1. the session folder itself, where DeepLabCut saves it (<video name>DLC_<network>..._filtered.csv);
%   2. a "DLC Data" folder in the experiment folder (any of DLC Data, DLC_Data, DLC-Data, DLCData), every .csv in one
%      place, paired by the camera_YYYY-MM-DD_HH-MM-SS of its video name.
% Only .csv files whose name holds "DLC" are taken from the session folder (the cue-frame .csv files are not DLC).
% Subfolders of the session (quality_control\, *_analyzed\) are not looked in. With several, a _filtered one is
% preferred, then the newest; the note says which.
%
% SV, December 5, 2026: I added this file (FCXD_Plot_SVv1.2.0).

file = ''; note = '';
cand = struct('name', {}, 'folder', {}, 'datenum', {});
L = dir(fullfile(sessionFolder, '*.csv'));
L = L(~cellfun(@isempty, regexpi({L.name}, 'DLC', 'once')));
if ~isempty(stamp) && numel(L) > 1
    hit = contains({L.name}, stamp);
    if any(hit), L = L(hit); end
end
for k = 1:numel(L), cand(end + 1) = struct('name', L(k).name, 'folder', L(k).folder, 'datenum', L(k).datenum); end %#ok<AGROW>
if ~isempty(root) && ~isempty(stamp)
    top = dir(root);
    top = top([top.isdir] & ~cellfun(@isempty, regexpi({top.name}, '^dlc[ _-]?data$', 'once')));
    for i = 1:numel(top)
        M = dir(fullfile(root, top(i).name, '*.csv'));
        M = M(contains({M.name}, stamp));
        for k = 1:numel(M), cand(end + 1) = struct('name', M(k).name, 'folder', M(k).folder, 'datenum', M(k).datenum); end %#ok<AGROW>
    end
end
if isempty(cand), return; end
filtered = ~cellfun(@isempty, regexpi({cand.name}, '_filtered\.csv$', 'once'));
pool = cand;
if any(filtered), pool = cand(filtered); end
[~, o] = sort([pool.datenum], 'descend');
pick = pool(o(1));
file = fullfile(pick.folder, pick.name);
if numel(cand) > 1
    note = sprintf('%d DeepLabCut files; used %s', numel(cand), pick.name);
end
end

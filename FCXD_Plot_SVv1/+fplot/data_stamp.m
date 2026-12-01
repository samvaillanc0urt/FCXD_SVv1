function s = data_stamp(root)
% FPLOT.DATA_STAMP  A short fingerprint of an experiment's live QuickTrack files, to notice new or changed sessions.
%
%   s = fplot.data_stamp(root)      '' when the folder has none
%
% Reads only the folder listing (names, sizes, dates), so it is quick. The Plot tab keeps the stamp from when it read
% the experiment and reads it again when the stamp changes (Sam, 2026-11-20: "the plot tab needs a way to go through
% and read the previous days' behavior data so it can be added to the plots").
%
% SV, November 20, 2026: I added this file.

s = '';
if isempty(root) || ~isfolder(root), return; end
L = dir(fullfile(root, '*', '*', 'quicktrack', '*_live_quicktrack.mat'));
if isempty(L), return; end
k = strcat({L.folder}, filesep, {L.name}, '|', arrayfun(@(x) sprintf('%d|%.6f', x.bytes, x.datenum), L, ...
    'UniformOutput', false)');
s = strjoin(sort(k), ';');
end

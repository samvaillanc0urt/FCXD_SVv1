function D = read_dlc(csvFile)
% FPLOT.READ_DLC  The Mid-Back point from a DeepLabCut .csv (one row per video frame).
%
%   D = fplot.read_dlc(csvFile)
%     D.frame (n x 1)   video frame, 1-based (DLC's index + 1)
%     D.xy (n x 2)      Mid-Back in the video's pixels (the .mp4 DLC was run on); NaN where likelihood < 0.6
%     D.p (n x 1)       DLC's likelihood
%     D.ok (n x 1)      likelihood >= 0.6 (DeepLabCut's default pcutoff)
%     D.part            the body part used ('Mid-Back' in Sam's network)
%     D.parts           every body part in the file
%     D.scorer          DLC's scorer row (the network and snapshot)
%
% DeepLabCut's .csv has three header rows (scorer, bodyparts, coords: x, y, likelihood per part), then one row per
% frame. Sam's network (PVFP-SamV-31August2026, snapshot 170) tracks Nose, Left_Ear, Right_Ear, Implant, Mid-Back,
% Tailbase; Mid-Back is the point QuickTrack tracks. A part named like midback / mid_back / Mid-Back / MidBack is
% taken; with none, the error says which parts the file has.
%
% SV, December 5, 2026: I added this file (FCXD_Plot_SVv1.2.0, Sam: "if users want to use DLC data instead of
% Quicktrack, i want them to be able to drag their .csv into the experiment folders").

fid = fopen(csvFile, 'r');
if fid < 0, error('fplot:dlc', 'Can''t open %s', csvFile); end
cleaner = onCleanup(@() fclose(fid));
h = cell(1, 3);
for r = 1:3, h{r} = fgetl(fid); end
if any(cellfun(@(s) isnumeric(s), h)), error('fplot:dlc', '%s is not a DeepLabCut .csv (header too short)', csvFile); end
scorer = strsplit(h{1}, ',');
parts = strsplit(h{2}, ',');
coords = strsplit(h{3}, ',');
if numel(parts) ~= numel(coords) || ~strcmpi(strtrim(parts{1}), 'bodyparts')
    error('fplot:dlc', '%s is not a DeepLabCut .csv (no bodyparts row)', csvFile);
end
col = find(strcmpi(regexprep(parts, '[^A-Za-z0-9]', ''), 'midback'));
D = struct('frame', [], 'xy', [], 'p', [], 'ok', [], 'part', '', 'parts', {unique(parts(2:end), 'stable')}, ...
    'scorer', strtrim(scorer{min(2, end)}));
if isempty(col)
    error('fplot:dlc', 'No Mid-Back point in %s (its parts: %s)', csvFile, strjoin(D.parts, ', '));
end
cx = col(strcmpi(strtrim(coords(col)), 'x'));
cy = col(strcmpi(strtrim(coords(col)), 'y'));
cp = col(strcmpi(strtrim(coords(col)), 'likelihood'));
if isempty(cx) || isempty(cy), error('fplot:dlc', 'No x / y for Mid-Back in %s', csvFile); end
M = textscan(fid, repmat('%f', 1, numel(parts)), 'Delimiter', ',', 'CollectOutput', true, 'EmptyValue', NaN);
M = M{1};
clear cleaner
D.part = strtrim(parts{cx(1)});
D.frame = M(:, 1) + 1;
D.p = ones(size(M, 1), 1);
if ~isempty(cp), D.p = M(:, cp(1)); end
D.ok = D.p >= 0.6 & isfinite(M(:, cx(1))) & isfinite(M(:, cy(1)));
D.xy = [M(:, cx(1)), M(:, cy(1))];
D.xy(~D.ok, :) = NaN;
end

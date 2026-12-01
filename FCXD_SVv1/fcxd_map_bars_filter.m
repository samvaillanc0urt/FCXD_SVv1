function f = fcxd_map_bars_filter(topH, botH, mapW, mapH, stripH)
%FCXD_MAP_BARS_FILTER  ffmpeg filter that puts a finished video's info bars on the QuickTrack map (v1.6.8).
%   Sam (2026-11-18): "for the quicktrack image that is saved, you can add the completed experiment info bars at top
%   and bottom"; picks A (the map stays full size, the bars enlarged to its width) and "when the video is made".
%   Then "i think all the timelines should go on the top": the bottom bar's last stripH rows (its PLAT / REW and
%   FREEZING timelines, fcxd_stats_bar('stripHeight')) go under the top bar; its tiles stay under the map.
%   Input 0 = the .mp4 (its last frames), input 1 = the map without its pill (looped). The bars are cut from the frame
%   (the top topH rows, the bottom botH rows; 0 = that bar is not in the video), scaled to the map's width and stacked
%   top bar / timelines / map / tiles. Output label [out], RGB. fcxd_job.ps1 runs it after the frame check.
%
% SV, November 18, 2026: I added this file.
if nargin < 5, stripH = 0; end
stripH = min(stripH, botH);
parts = struct('name', {}, 'crop', {});
if topH > 0, parts(end + 1) = struct('name', 'bt', 'crop', sprintf('crop=iw:%d:0:0', topH)); end
if stripH > 0, parts(end + 1) = struct('name', 'st', 'crop', sprintf('crop=iw:%d:0:ih-%d', stripH, stripH)); end
parts(end + 1) = struct('name', 'mp', 'crop', '');
if botH - stripH > 0
    parts(end + 1) = struct('name', 'bb', 'crop', sprintf('crop=iw:%d:0:ih-%d', botH - stripH, botH));
end
cuts = find(~strcmp({parts.name}, 'mp'));
lines = {};
if numel(cuts) > 1
    lines{end + 1} = ['[0:v]split=' num2str(numel(cuts)) sprintf('[f%d]', 1:numel(cuts))];
    src = arrayfun(@(k) sprintf('f%d', k), 1:numel(cuts), 'UniformOutput', false);
else
    src = {'0:v'};
end
stack = '';
for k = 1:numel(parts)
    if strcmp(parts(k).name, 'mp')
        lines{end + 1} = sprintf('[1:v]scale=%d:%d,format=rgb24[mp]', mapW, mapH); %#ok<AGROW>
    else
        lines{end + 1} = sprintf('[%s]%s,scale=%d:-2:flags=lanczos,format=rgb24[%s]', src{cuts == k}, parts(k).crop, mapW, parts(k).name); %#ok<AGROW>
    end
    stack = [stack '[' parts(k).name ']']; %#ok<AGROW>
end
lines{end + 1} = sprintf('%svstack=inputs=%d:shortest=1[out]', stack, numel(parts));
f = strjoin(lines, ';');
end

function [ffmpeg, ffprobe] = fcxd_find_tools(hintFfmpeg)
%FCXD_SVv1_FIND_TOOLS  Locate ffmpeg.exe and ffprobe.exe.
%   Order: the given path (settings); the copy shipped in third_party\ffmpeg\bin;
%   an ffmpeg* folder next to FCXD_SVv1 or one level up
%   (e.g. MATLAB Software\ffmpeg-8.1.1-essentials_build\bin, or
%   PMA_Software\ffmpeg-8.1.1-essentials_build\bin next to PMA_Software\FCXD_SVv1);
%   the usual places when FCXD_SVv1 runs as an installed app (Apps tab):
%   Desktop\Claude Projects\MATLAB Software (lab PC), D:/E:/F:\PMA_Software (data
%   drives), Box\Claude Projects\Materials & Methods\PMA Software; anywhere under the folder that holds
%   FCXD_SVv1 (not inside Box, where a deep search would make Box Drive list and
%   fetch whole folders); the system PATH.
if nargin < 1, hintFfmpeg = ''; end
ffmpeg = ''; ffprobe = '';
if ~isempty(hintFfmpeg) && isfile(hintFfmpeg)
    d = fileparts(hintFfmpeg);
    if isfile(fullfile(d, 'ffprobe.exe'))
        ffmpeg = hintFfmpeg; ffprobe = fullfile(d, 'ffprobe.exe');
        return;
    end
end
here = fileparts(mfilename('fullpath'));
bundled = fullfile(here, 'third_party', 'ffmpeg', 'bin');      % shipped with FCXD_SVv1
if isfile(fullfile(bundled, 'ffmpeg.exe')) && isfile(fullfile(bundled, 'ffprobe.exe'))
    ffmpeg = fullfile(bundled, 'ffmpeg.exe'); ffprobe = fullfile(bundled, 'ffprobe.exe');
    return;
end
root = fileparts(here);                                         % folder that holds FCXD_SVv1
up = getenv('USERPROFILE');
% SV, November 29, 2026: I changed
% places = {root, fileparts(root), ...
%     fullfile(up, 'Desktop', 'Claude Projects', 'MATLAB Software'), ...
%     'D:\PMA_Software', 'E:\PMA_Software', 'F:\PMA_Software', ...
%     fullfile(up, 'Box', 'Claude Projects', 'PMA_Software')};
% to this (PMA_Software moved to Materials & Methods\PMA Software (Sam, 2026-11-29); the installed app uses its own
% third_party\ffmpeg first, so this is only a last fallback):
places = {root, fileparts(root), ...
    fullfile(up, 'Desktop', 'Claude Projects', 'MATLAB Software'), ...
    'D:\PMA_Software', 'E:\PMA_Software', 'F:\PMA_Software', ...
    fullfile(up, 'Box', 'Claude Projects', 'Materials & Methods', 'PMA Software')};
%
for r = places
    if pick([dir(fullfile(r{1}, 'ffmpeg*', 'bin', 'ffmpeg.exe')); ...
             dir(fullfile(r{1}, 'ffmpeg*', 'ffmpeg.exe'))])
        return;
    end
end
if ~contains(lower(root), [filesep 'box' filesep]) && pick(dir(fullfile(root, '**', 'ffmpeg.exe')))
    return;
end
[s1, o1] = system('where ffmpeg');
[s2, o2] = system('where ffprobe');
if s1 == 0 && s2 == 0
    ffmpeg = strtrim(strtok(o1, newline));
    ffprobe = strtrim(strtok(o2, newline));
end

    function ok = pick(hits)
        ok = false;
        for k = 1:numel(hits)
            d = hits(k).folder;
            if isfile(fullfile(d, 'ffprobe.exe'))
                ffmpeg = fullfile(d, 'ffmpeg.exe'); ffprobe = fullfile(d, 'ffprobe.exe');
                ok = true;
                return;
            end
        end
    end
end

function fcxd_add_analysis_paths()
%FCXD_ADD_ANALYSIS_PATHS  Put everything FCXD_SVv1 carries in its own folder on the path:
%   QuickTrack\, PMA_Analysis\ and PMA_Extraction\ (the Plot tab; SV, November 11, 2026: I added
%   PMA_Extraction), plus third_party\ when this MATLAB doesn't
%   already have it:
%     third_party\Psychtoolbox   sound (PsychPortAudio, Psychtoolbox 3.0.19.16, sound part only)
%     third_party\TDTMatlabSDK   reads TDT photometry blocks (TDTbin2mat)
%   (third_party\ffmpeg is found by fcxd_find_tools.) Safe to call many times.
here = fileparts(mfilename('fullpath'));
% SV, November 11, 2026: I changed
% add = {fullfile(here, 'QuickTrack'), fullfile(here, 'PMA_Analysis')};
% to this:
% SV, November 20, 2026: I changed
% add = {fullfile(here, 'QuickTrack'), fullfile(here, 'PMA_Analysis'), ...
%     fullfile(here, 'PMA_Extraction'), fullfile(here, 'PMA_Extraction', 'lib')};   % Plot tab
% to this:
% (v1.7.0: PMA_Analysis and PMA_Extraction left with the Analyze and old Plot tabs; the Plot add-on brings its own
% code and is found by fcxd_find_addon)
add = {fullfile(here, 'QuickTrack')};
%
%
ptb = fullfile(here, 'third_party', 'Psychtoolbox');
if exist('PsychPortAudio', 'file') ~= 3 && isfolder(ptb)
    % the folder with the .mexw64 must come before the folders with .m files
    add = [add, {fullfile(ptb, 'PsychBasic', 'MatlabWindowsFilesR2007a'), fullfile(ptb, 'PsychBasic'), ...
        fullfile(ptb, 'PsychSound'), fullfile(ptb, 'PsychOneliners')}];
end
tdt = fullfile(here, 'third_party', 'TDTMatlabSDK');
% SV, November 11, 2026: I changed (at the end of the path: the SDK's own rms.m must not hide MATLAB's rms)
% if exist('TDTbin2mat', 'file') ~= 2 && isfolder(tdt)
%     add{end+1} = tdt;
% end
% to this:
if exist('TDTbin2mat', 'file') ~= 2 && isfolder(tdt)
    addpath(tdt, '-end');
end
%
p = [pathsep path pathsep];
add = add(cellfun(@(d) isfolder(d) && ~contains(p, [pathsep d pathsep]), add));
if ~isempty(add)
    addpath(add{:});             % addpath keeps this order on top of the path (first = top)
end
end

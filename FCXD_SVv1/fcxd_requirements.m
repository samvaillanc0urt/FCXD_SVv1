function R = fcxd_requirements(varargin)
%FCXD_REQUIREMENTS  Everything FCXD_SVv1 needs on this computer, and whether it's here.
%   R = fcxd_requirements            check (about 1 s; no hardware is opened)
%   fcxd_requirements                (no output) prints the list with clickable links
%
%   Each R(k):
%     id        'matlab' 'imaq' 'pointgrey' 'arduino' 'signal' 'images' 'stats'
%               'parallel' 'psychtoolbox' 'ffmpeg' 'tdt'
%   SV, November 11, 2026: I added
%               'arduinoide' (optional: only to upload the reward sketch)
%
%     name      what the person sees
%     usedFor   what FCXD_SVv1 uses it for
%     group     'record' (rig), 'analyze' (Analyze tab) or 'both'
%     optional  true = FCXD_SVv1 works without it (slower)
%     included  true = shipped inside this app folder (third_party\)
%     ok        true = here and working
%     detail    what was found
%     steps     how to get it, in plain words
%     url       page with the download / install
%   MATLAB toolboxes and hardware packages can't be shipped in the folder: they come
%   with the person's MATLAB license. Everything else is in third_party\.
%   To add a new requirement: add a row below, and bundle it in third_party\ if you can.
%   (See FCXD_SVv1_GUIDE_FOR_CLAUDE.md.)

fcxd_add_analysis_paths();       % puts the bundled third_party\ folders on the path
here = fileparts(mfilename('fullpath'));
tp = fullfile(here, 'third_party');
R = struct('id', {}, 'name', {}, 'usedFor', {}, 'group', {}, 'optional', {}, 'included', {}, ...
    'ok', {}, 'detail', {}, 'steps', {}, 'url', {});
addons = ['In MATLAB: Home tab > Add-Ons > Get Add-Ons, search "%s", click Install, ' ...
    'then restart MATLAB. Your MATLAB license must include it (ask your lab''s MATLAB admin if not).'];
hsp = ['In MATLAB: Home tab > Add-Ons > Get Hardware Support Packages, search "%s", ' ...
    'click Install and follow the steps, then restart MATLAB.'];

% ---- MATLAB itself
rel = version('-release');
ok = fcxd_check_matlab(false);
R = add(R, 'matlab', 'MATLAB R2020b or newer', 'everything', 'both', false, false, ok, ['this is R' rel], ...
    'Open a newer MATLAB if this computer has one, or install one from mathworks.com (sign in with your university account).', ...
    'https://www.mathworks.com/downloads/');

% ---- hardware packages (from the person's MATLAB account)
pk = {};
try
    s = matlabshared.supportpkg.getInstalled;
    if ~isempty(s), pk = lower({s.Name}); end
catch
end
hasImaq = tb('imaq', 'Image_Acquisition_Toolbox');
[ok, det] = tbOk('imaq', 'Image_Acquisition_Toolbox');
R = add(R, 'imaq', 'Image Acquisition Toolbox', 'recording video from the camera', 'record', false, false, ok, det, ...
    sprintf(addons, 'Image Acquisition Toolbox'), 'https://www.mathworks.com/products/image-acquisition.html');
ok = any(contains(pk, 'point grey'));
if ~ok && hasImaq
    w = warning('off', 'all');
    try
        a = imaqhwinfo;
        ok = any(strcmpi(a.InstalledAdaptors, 'pointgrey'));
    catch
    end
    warning(w);
end
if ok, det = 'installed'; elseif hasImaq, det = 'not installed'; else, det = 'needs the Image Acquisition Toolbox first'; end
% SV, December 2, 2026: I changed
% R = add(R, 'pointgrey', 'Point Grey camera support package', 'talking to the Point Grey (Chameleon3) camera', ...
% to this (Sam wants the name MATLAB's own installer shows, so it can be ticked off while scrolling that list):
R = add(R, 'pointgrey', 'Image Acquisition Toolbox Support Package for Point Grey Hardware', ...
    'talking to the Point Grey (Chameleon3) camera', ...
    'record', false, false, ok, det, ...
    [sprintf(hsp, 'Point Grey') ' Pick "Image Acquisition Toolbox Support Package for Point Grey Hardware"; ' ...
    'it also installs the camera driver (FlyCapture2).'], ...
    'https://www.mathworks.com/hardware-support/point-grey-camera.html');
w = which('arduino');
ok = any(contains(pk, 'arduino')) || (~isempty(w) && ~contains(w, [filesep 'stubs' filesep]));
if ok, det = 'installed'; else, det = 'not installed'; end
R = add(R, 'arduino', 'MATLAB Support Package for Arduino Hardware', ...
    'the control Arduino: tones, shock, light, reward port, TDT sync pulses', 'record', false, false, ok, det, ...
    [sprintf(hsp, 'Arduino') ' Pick "MATLAB Support Package for Arduino Hardware".'], ...
    'https://www.mathworks.com/hardware-support/arduino.html');

% ---- toolboxes
[ok, det] = tbOk('signal', 'Signal_Toolbox');
% SV, November 20, 2026: I changed
% R = add(R, 'signal', 'Signal Processing Toolbox', 'white-noise cues and freezing in the analysis', 'both', false, false, ok, det, ...
%     sprintf(addons, 'Signal Processing Toolbox'), 'https://www.mathworks.com/products/signal.html');
% to this:
% (v1.7.0: the analysis (PMA_Analysis) left with the Analyze tab; only FcxdAudio's white noise uses it now)
R = add(R, 'signal', 'Signal Processing Toolbox', 'white-noise cues', 'both', false, false, ok, det, ...
    sprintf(addons, 'Signal Processing Toolbox'), 'https://www.mathworks.com/products/signal.html');
%
[ok, det] = tbOk('images', 'Image_Toolbox');
R = add(R, 'images', 'Image Processing Toolbox', 'drawing ROIs and QuickTrack tracking', 'both', false, false, ok, det, ...
    sprintf(addons, 'Image Processing Toolbox'), 'https://www.mathworks.com/products/image-processing.html');
[ok, det] = tbOk('stats', 'Statistics_Toolbox');
% SV, November 11, 2026: I changed
% R = add(R, 'stats', 'Statistics and Machine Learning Toolbox', 'QuickTrack tracking', 'analyze', false, false, ok, det, ...
%     sprintf(addons, 'Statistics and Machine Learning Toolbox'), 'https://www.mathworks.com/products/statistics.html');
% to this:
% SV, November 20, 2026: I changed
% R = add(R, 'stats', 'Statistics and Machine Learning Toolbox', 'QuickTrack tracking and the Plot tab''s statistics', 'analyze', false, false, ok, det, ...
%     sprintf(addons, 'Statistics and Machine Learning Toolbox'), 'https://www.mathworks.com/products/statistics.html');
% to this:
% (v1.7.0: the old Plot tab is gone; the Run tab's live tracking uses it: FcxdLiveTracker, fcxd_quick_track)
R = add(R, 'stats', 'Statistics and Machine Learning Toolbox', 'QuickTrack live tracking', 'analyze', false, false, ok, det, ...
    sprintf(addons, 'Statistics and Machine Learning Toolbox'), 'https://www.mathworks.com/products/statistics.html');
%
%
[ok, det] = tbOk('parallel', 'Distrib_Computing_Toolbox');
if ~ok, det = [det '; QuickTrack then uses one core (about 8x slower)']; end
R = add(R, 'parallel', 'Parallel Computing Toolbox', 'faster QuickTrack tracking (optional)', 'analyze', true, false, ok, det, ...
    sprintf(addons, 'Parallel Computing Toolbox'), 'https://www.mathworks.com/products/parallel-computing.html');

% ---- shipped inside this folder (third_party\)
ok = false; det = 'missing from third_party\Psychtoolbox';
try
    PsychPortAudio('Version');
    ok = true;
    p = which('PsychPortAudio');
    if startsWith(p, tp), det = 'included (Psychtoolbox 3.0.19.16, sound part)'; else, det = ['your own Psychtoolbox: ' fileparts(p)]; end
catch e
    if exist('PsychPortAudio', 'file') == 3
        det = ['found, but it would not load: ' e.message];
    end
end
R = add(R, 'psychtoolbox', 'Psychtoolbox sound (PsychPortAudio)', 'playing tones and sweeps with exact timing', 'record', false, true, ok, det, ...
    ['It ships in third_party\Psychtoolbox. If it is there but won''t load, install the Microsoft Visual C++ ' ...
    '2015-2022 Redistributable (x64), restart Windows, then try again.'], ...
    'https://learn.microsoft.com/en-us/cpp/windows/latest-supported-vc-redist');
[f, ~] = fcxd_find_tools();
ok = ~isempty(f);
if ~ok, det = 'missing from third_party\ffmpeg\bin'; elseif startsWith(f, tp), det = 'included (ffmpeg 8.1.1)'; else, det = f; end
R = add(R, 'ffmpeg', 'ffmpeg', 'making the small .mp4 with the info bar after each session', 'record', false, true, ok, det, ...
    'It ships in third_party\ffmpeg\bin. If that folder is missing, copy it back from the original FCXD_SVv1 folder.', '');
ok = exist('TDTbin2mat', 'file') == 2;
if ~ok, det = 'missing from third_party\TDTMatlabSDK';
elseif startsWith(which('TDTbin2mat'), tp), det = 'included'; else, det = ['your own copy: ' fileparts(which('TDTbin2mat'))]; end
% SV, November 11, 2026: I changed
% R = add(R, 'tdt', 'TDT MATLAB SDK (TDTbin2mat)', 'reading TDT photometry blocks in the analysis', 'analyze', false, true, ok, det, ...
%     'It ships in third_party\TDTMatlabSDK. If that folder is missing, copy it back from the original FCXD_SVv1 folder.', ...
%     'https://github.com/tdtneuro/TDTMatlabSDK');
% to this:
% SV, November 20, 2026: I changed
% R = add(R, 'tdt', 'TDT MATLAB SDK (TDTbin2mat)', 'reading TDT photometry blocks (Analyze and Plot tabs)', 'analyze', false, true, ok, det, ...
%     'It ships in third_party\TDTMatlabSDK. If that folder is missing, copy it back from the original FCXD_SVv1 folder.', ...
%     'https://github.com/tdtneuro/TDTMatlabSDK');
% to this:
% (v1.7.0: nothing in FCXD_SVv1 reads photometry now; the SDK stays bundled until Sam decides, see the v1.7.0 notes)
R = add(R, 'tdt', 'TDT MATLAB SDK (TDTbin2mat)', 'reading TDT photometry blocks (not used since v1.7.0; kept for now)', 'analyze', false, true, ok, det, ...
    'It ships in third_party\TDTMatlabSDK. If that folder is missing, copy it back from the original FCXD_SVv1 folder.', ...
    'https://github.com/tdtneuro/TDTMatlabSDK');
%
%
% SV, November 11, 2026: I added
% Arduino IDE (Sam: make it available in SVv1). The app never uses it: it is for putting
% reward_fcxd.ino on the reward Arduino. Optional, so it never shows in the banner or the
% pop-up. The zip is in the app FOLDER only (build_mlappinstall leaves it out), so the
% installed copy looks for an installed IDE instead.
ideZip = dir(fullfile(tp, 'ArduinoIDE', 'Arduino IDE*.zip'));
% SV, December 8, 2026: I changed
% cand = {};
% for e = {'ProgramFiles', 'ProgramFiles(x86)', 'LOCALAPPDATA'}
%     r = getenv(e{1});
%     if isempty(r), continue; end
%     if strcmp(e{1}, 'LOCALAPPDATA'), r = fullfile(r, 'Programs'); end
%     cand = [cand, {fullfile(r, 'Arduino IDE', 'Arduino IDE.exe'), fullfile(r, 'Arduino', 'arduino.exe')}]; %#ok<AGROW>
% end
% inst = cand(cellfun(@isfile, cand));
% to this (the same search as the Design tab's "Open in Arduino IDE" button, so the two always agree;
% it also looks on the Desktop, in the rig's old local folder, and in Box):
inst = fcxd_find_arduino_ide();
if ~isempty(inst), inst = {inst}; else, inst = {}; end
%
% (texts kept short: the Setup check row has room for one line after the name)
if ~isempty(ideZip)
    ok = true; det = 'included: third_party\ArduinoIDE';
elseif ~isempty(inst)
    ok = true; det = 'installed on this computer';
else
    ok = false; det = 'not on this computer';
end
R = add(R, 'arduinoide', 'Arduino IDE', 'uploading the reward sketch (once per Arduino)', ...
    'record', true, ~isempty(ideZip), ok, det, ...
    ['It is in the FCXD_SVv1 folder: third_party\ArduinoIDE\Arduino IDE 2.3.6.zip. Right-click it > ' ...
    'Extract All > choose your Desktop (not a folder in Box), then double-click Arduino IDE.exe; ' ...
    'no install needed. Or install it from arduino.cc. Upload steps: reward_sketches\README.txt.'], ...
    'https://www.arduino.cc/en/software');
%

% SV, December 2, 2026: I added
% One list, MATLAB first and then the add-ons A-Z, because that is the order MATLAB's own installer shows
% them in and Sam ticks them off while scrolling it (Sam, 2026-12-02: "always give the complete list and is
% alphabetical order because thats the way it appears when installing matlab on a computer and adding
% toolboxes and stuff at the same time"). Things that are not MATLAB add-ons follow, also A-Z.
% The rows are still BUILT in their old order above, because each one depends on the checks run before it
% (pk and hasImaq). Only the order they are reported in changes, so reverting means deleting this block.
ORDER = {'matlab', ...
    'imaq', 'pointgrey', 'images', 'arduino', 'parallel', 'signal', 'stats', ...   % A-Z by product name
    'arduinoide', 'ffmpeg', 'psychtoolbox', 'tdt'};                                % not MATLAB add-ons, A-Z
[known, pos] = ismember(ORDER, {R.id});
R = [R(pos(known)), R(~ismember({R.id}, ORDER))];   % anything new and unlisted keeps its place at the end
%

if nargout == 0
    printList(R);
    clear R
end
end

% =========================================================================
function R = add(R, id, name, usedFor, group, optional, included, ok, detail, steps, url)
R(end+1) = struct('id', id, 'name', name, 'usedFor', usedFor, 'group', group, 'optional', optional, ...
    'included', included, 'ok', logical(ok), 'detail', detail, 'steps', steps, 'url', url);
end

function tf = tb(dirName, licName)
tf = ~isempty(ver(dirName)) && license('test', licName);
end

function [ok, det] = tbOk(dirName, licName)
inst = ~isempty(ver(dirName));
lic = license('test', licName);
ok = inst && lic;
if ok, det = 'installed';
elseif inst, det = 'installed, but this MATLAB license doesn''t include it';
elseif lic, det = 'not installed (your license includes it)';
else, det = 'not installed';
end
end

function printList(R)
fprintf('\nFCXD_SVv1 setup check (MATLAB R%s)\n', version('-release'));
for k = 1:numel(R)
    r = R(k);
    if r.ok, m = '  OK  '; elseif r.optional, m = ' (opt)'; else, m = ' MISSING'; end
    % SV, December 2, 2026: I changed the name column from %-45s to %-64s, because the Point Grey row now
    % carries its full MATLAB product name (64 characters) and would otherwise push the detail out of line.
    fprintf('%-8s %-64s %s\n', m, r.name, r.detail);
    if ~r.ok
        fprintf('         %s\n', r.steps);
        if ~isempty(r.url)
            fprintf('         <a href="matlab:web(''%s'',''-browser'')">Open the download page</a>\n', r.url);
        end
    end
end
fprintf('\n');
end

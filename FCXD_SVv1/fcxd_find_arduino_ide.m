function [exe, tried] = fcxd_find_arduino_ide()
%FCXD_FIND_ARDUINO_IDE  Path to the Arduino IDE on this computer, or '' if there is none.
%   [exe, tried] = fcxd_find_arduino_ide() also returns every place it looked, in order.
%   Used by the Design tab's "Open in Arduino IDE" button and by the Setup check's Arduino IDE row.
%
% SV, December 8, 2026: I added this file (Sam: a button next to Reward schedule that opens
% reward_fcxd.ino in the Arduino IDE). Places, in order:
%   1. installed: Program Files, the per-user install (%LOCALAPPDATA%\Programs, as on Rm C),
%      Program Files (x86), for IDE 2 ("Arduino IDE.exe") and IDE 1 ("arduino.exe")
%   2. unzipped on the Desktop, as the Setup check's "How to get it" says
%      (Desktop\Arduino IDE*\Arduino IDE.exe, or one folder deeper)
%   3. the rig's old local folder: Desktop\Claude Projects\MATLAB Software\Arduino IDE
%   4. the unzipped copy in Box: Claude Projects\Materials & Methods\PMA Software\Arduino IDE
%      (last, because on a PC where Box keeps it online-only, starting it downloads ~525 MB)
tried = {};
for e = {'ProgramFiles', 'LOCALAPPDATA', 'ProgramFiles(x86)'}
    r = getenv(e{1});
    if isempty(r), continue; end
    if strcmp(e{1}, 'LOCALAPPDATA'), r = fullfile(r, 'Programs'); end
    tried = [tried, {fullfile(r, 'Arduino IDE', 'Arduino IDE.exe'), fullfile(r, 'Arduino', 'arduino.exe')}]; %#ok<AGROW>
end
home = getenv('USERPROFILE');
if ~isempty(home)
    desk = fullfile(home, 'Desktop');
    d = dir(fullfile(desk, 'Arduino IDE*'));
    d = d([d.isdir]);
    for k = 1:numel(d)
        top = fullfile(desk, d(k).name);
        tried{end + 1} = fullfile(top, 'Arduino IDE.exe'); %#ok<AGROW>
        sub = dir(top);
        sub = sub([sub.isdir] & ~startsWith({sub.name}, '.'));
        for j = 1:numel(sub)
            tried{end + 1} = fullfile(top, sub(j).name, 'Arduino IDE.exe'); %#ok<AGROW>
        end
    end
    tried{end + 1} = fullfile(desk, 'Claude Projects', 'MATLAB Software', 'Arduino IDE', 'Arduino IDE.exe');
    tried{end + 1} = fullfile(home, 'Box', 'Claude Projects', 'Materials & Methods', 'PMA Software', ...
        'Arduino IDE', 'Arduino IDE.exe');
end
exe = '';
for k = 1:numel(tried)
    if isfile(tried{k}), exe = tried{k}; return; end
end
end

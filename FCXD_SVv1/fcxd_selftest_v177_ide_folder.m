function fcxd_selftest_v177_ide_folder(o, chk)
% SV, December 8, 2026: I added this file (v1.7.7, T37).
% Sam, 2026-12-08: "next to reward schedule in design can we make a button to open the reward_fcxd.ino file (that
% should be apart of the app somewhere) in the Arduino IDE app?" and "in setup check could you find a place to print
% the path location where the app lives and maybe have a button that opens it?"
% Nothing here starts the Arduino IDE or opens Explorer: the button's command is checked with openRewardSketch's
% dry run, and the IDE search runs against fake folders under the test folder (no real settings, no Box writes).
fprintf('\n--- T37: v1.7.7 Open in Arduino IDE + the app folder in Setup check ---\n');
here = fileparts(which('FCXD_SVv1'));

% A. the IDE search, on fake folders: every variable it reads points into the test folder
root = fullfile(o.dir, 't37_ide');
if isfolder(root), rmdir(root, 's'); end
names = {'ProgramFiles', 'ProgramFiles(x86)', 'LOCALAPPDATA', 'USERPROFILE'};
old = cellfun(@getenv, names, 'UniformOutput', false);
restore = onCleanup(@() cellfun(@setenv, names, old));
for k = 1:numel(names), setenv(names{k}, fullfile(root, strrep(strrep(names{k}, '(', ''), ')', ''))); end
mkdir(fullfile(root, 'USERPROFILE', 'Desktop'));
exe = fcxd_find_arduino_ide();
chk('T37 no Arduino IDE anywhere: the search finds none', isempty(exe), exe);
fakeExe = @(p) fclose(fopen(touch(p), 'w'));
boxExe = fullfile(root, 'USERPROFILE', 'Box', 'Claude Projects', 'Materials & Methods', 'PMA Software', ...
    'Arduino IDE', 'Arduino IDE.exe');
fakeExe(boxExe);
exe = fcxd_find_arduino_ide();
chk('T37 the unzipped copy in Box is found', strcmp(exe, boxExe), exe);
deskExe = fullfile(root, 'USERPROFILE', 'Desktop', 'Arduino IDE 2.3.6', 'Arduino IDE 2.3.6', 'Arduino IDE.exe');
fakeExe(deskExe);
exe = fcxd_find_arduino_ide();
chk('T37 unzipped on the Desktop (one folder deeper) wins over Box', strcmp(exe, deskExe), exe);
userExe = fullfile(root, 'LOCALAPPDATA', 'Programs', 'Arduino IDE', 'Arduino IDE.exe');
fakeExe(userExe);
[exe, tried] = fcxd_find_arduino_ide();
chk('T37 an installed IDE (per-user, as on Rm C) wins over the Desktop and Box', strcmp(exe, userExe), exe);
chk('T37 Program Files is looked at first', ~isempty(tried) && startsWith(tried{1}, fullfile(root, 'ProgramFiles')), tried{1});
Rq = fcxd_requirements();
ide = Rq(strcmp({Rq.id}, 'arduinoide'));
chk('T37 Setup check''s Arduino IDE row uses the same search', ~isempty(ide) && ide.ok, ide.detail);
clear restore
chk('T37 the computer''s own folders are back after the fake ones', ...
    all(cellfun(@(n, v) strcmp(getenv(n), v), names, old)), getenv('USERPROFILE'));

% B. the Design tab button
app = FCXD_SVv1('simulate', 'quiet');
cl = onCleanup(@() closeIt(app));
b = app.U.rewSketch;
chk('T37 Design tab: "Open in Arduino IDE" sits right after the Reward schedule dropdown', ...
    isvalid(b) && b.Parent == app.U.rewSched.Parent && b.Layout.Column == app.U.rewSched.Layout.Column + 1 && ...
    strcmp(b.Text, 'Open in Arduino IDE'), sprintf('column %d', b.Layout.Column));
ino = fullfile(here, 'reward_sketches', 'reward_fcxd', 'reward_fcxd.ino');
chk('T37 reward_fcxd.ino ships in the app folder', isfile(ino), ino);
cmd = app.openRewardSketch(true);
realExe = fcxd_find_arduino_ide();
if isempty(realExe)
    want = 'the .ino file association, or none';
    ok = isempty(cmd) || strcmp(cmd, sprintf('start "" "%s"', ino));
else
    want = sprintf('start "" "%s" "%s"', realExe, ino);
    ok = strcmp(cmd, want);
end
chk('T37 the button starts the IDE found here with reward_fcxd.ino', ok, sprintf('got [%s], want [%s]', cmd, want));
doR = app.P.doReward;
app.setP('doReward', false); drawnow;
chk('T37 the button stays usable while the reward Arduino is off (the schedule grays out)', ...
    strcmp(char(b.Enable), 'on') && strcmp(char(app.U.rewSched.Enable), 'off'), char(b.Enable));
app.setP('doReward', doR);
q = app.U.rewHelp;
chk('T37 a "?" sits right after the Reward schedule label', isvalid(q) && strcmp(q.Text, '?') && ...
    q.Parent == app.U.rewSchedLabel.Parent && q.Layout.Column == app.U.rewSchedLabel.Layout.Column + 1, '');
hf = app.showRewardHelp();
drawnow;
ta = findall(hf, 'Tag', 'FCXD_SVv1_reward_help_text');
txt = strjoin(ta.Value, newline);
need = {app.P.rewardPort, app.P.controlPort, 'Never upload anything to it', 'Arduino Uno', 'Tools > Port', ...
    'Upload', 'Serial Monitor', '9600', 'reward_fcxd_ready', 'schedule_vi', 'Trigger reward Arduino', ino, 'old_sketches'};
miss = need(~cellfun(@(s) contains(txt, s), need));
chk('T37 the "?" window names both Arduinos with their ports and has every upload step', isempty(miss), strjoin(miss, ', '));
chk('T37 the "?" window has its own "Open in Arduino IDE" button', ...
    numel(findall(hf, 'Type', 'uibutton', 'Text', 'Open in Arduino IDE')) == 1, '');
bad = {'behaviour', 'colour', 'grey'};
chk('T37 the help text uses US spelling', ~any(cellfun(@(s) contains(lower(txt), s), bad)), '');
delete(hf);
clear cl

% C. the app folder in Setup check
fig = fcxd_setup_check(Rq);
fd = onCleanup(@() delete(fig));
drawnow;
lbl = findall(fig, 'Tag', 'FCXD_SVv1_app_folder');
btn = findall(fig, 'Type', 'uibutton', 'Text', 'Open app folder');
chk('T37 Setup check shows the app folder, the one this app runs from', ...
    numel(lbl) == 1 && contains(lbl.Text, here) && strcmp(lbl.Tooltip, here), here);
chk('T37 an "Open app folder" button sits next to it', numel(btn) == 1 && ...
    btn.Layout.Row == lbl.Layout.Row, sprintf('%d button(s)', numel(btn)));
g = lbl.Parent;
chk('T37 the app folder is row 2, right under the summary, and every requirement still has its row', ...
    lbl.Layout.Row == 2 && numel(g.RowHeight) == numel(Rq) + 3, sprintf('%d rows for %d items', numel(g.RowHeight), numel(Rq)));
clear fd
if isfolder(root), rmdir(root, 's'); end
end

function p = touch(p)
if ~isfolder(fileparts(p)), mkdir(fileparts(p)); end
end

function closeIt(a)
try
    if isvalid(a), a.shutdown(); if isvalid(a.Fig), delete(a.Fig); end, end
catch
end
end

function fcxd_selftest_v178_sessions(o, chk)
% SV, December 9, 2026: I added this file (v1.7.8, T50). Two whole sessions, recorded, compressed and copied to a test
% Box folder, for Sam's two ID requests of 2026-12-09:
%  - "i want to be able to set different day tags, like OFT or EZM or whatever i want and have that work"
%  - "for others who want to use it, we could turn this option off so that they can set their own IDs however they
%    want and create their folders however they want" (pick 2A: Record to\<ID>\; spaces allowed with it off)
fprintf('\n--- T50: v1.7.8 an OFT session with a free Day tag, and an own-ID session with a space, end to end ---\n');
root = fullfile(o.dir, 't50_exp'); box = fullfile(o.dir, 't50_box');
if isfolder(root), rmdir(root, 's'); end
if isfolder(box), rmdir(box, 's'); end
mkdir(root); mkdir(box);
app = FCXD_SVv1('simulate', 'quiet');
cl = onCleanup(@() closeIt(app));
app.TrashRoot = fullfile(o.dir, 't50_trash');
app.setP('dataDir', root); app.U.dataDir.Value = root;
app.setP('boxDir', box); app.setP('autoCopy', true); app.setP('copyRaw', false);
app.setP('compressNow', true); app.setP('uploadNow', true);
app.setP('cs_dur', 3); app.setP('us_dur', 1); app.setP('t_baseline', 3); app.setP('postHoldTime', 2);
app.setP('min_trial_int', 1); app.setP('max_trial_int', 1);
app.setP('run_PG', 1); app.setP('doReward', 0);
app.clearEvents(); app.U.evCS.Value = 'CS+'; app.U.evShock.Value = 'No'; app.U.evRepeat.Value = 1; app.addEvent();
app.P.trk.liveOn = false;
app.checkDisk(true);

% 1. the OFT, Sam's own format with a free Day tag
id1 = 'T50mouse_01_OFT_SV_Dec9';
app.setP('exp_ID', id1); app.U.expID.Value = id1;
app.launch();
R1 = app.LastResult;
chk('T50 an OFT ID launches (on 12-09 it was refused with "No day found")', isstruct(R1) && R1.ok, '');
want1 = fullfile(root, 'OFT', id1);
chk('T50 it is saved in Record to\OFT\<ID>\', isstruct(R1) && strcmp(fileparts(R1.matPath), want1), fileparts(R1.matPath));
S1 = load(R1.matPath, 'session_info');
chk('T50 the session file names its parts for the Plot tab: Day OFT, a free tag, subject T50mouse_01', ...
    isfield(S1.session_info, 'id_parts') && strcmp(S1.session_info.id_parts.day, 'OFT') && ...
    S1.session_info.id_parts.isFree && strcmp(S1.session_info.id_parts.subject, 'T50mouse_01'), '');
st1 = waitJob(app.Jobs(end).statusPath, 600);
chk('T50 its video is compressed and copied to Box\OFT\<ID>\', strcmp(st1.state, 'done') && ...
    ~isempty(dir(fullfile(want1, '*.mp4'))) && isfolder(fullfile(box, 'OFT', id1)), [st1.state ': ' st1.message]);

% 2. "Folders from the ID" off: any ID, a space in it, Record to\<ID>\
app.setP('idFolders', false); app.U.idFolders.Value = false;
id2 = 'mouse3 day2';
app.setP('exp_ID', id2); app.U.expID.Value = id2;
app.launch();
R2 = app.LastResult;
chk('T50 with the switch off, "mouse3 day2" launches', isstruct(R2) && R2.ok, '');
want2 = fullfile(root, id2);
chk('T50 ... and is saved in Record to\mouse3 day2\, no Day folder', isstruct(R2) && strcmp(fileparts(R2.matPath), want2), ...
    fileparts(R2.matPath));
S2 = load(R2.matPath, 'session_info');
chk('T50 its session file says the switch was off', isfield(S2.session_info, 'id_parts') && ...
    ~S2.session_info.id_parts.idFolders, '');
st2 = waitJob(app.Jobs(end).statusPath, 600);
chk('T50 a space in the ID survives recording, compressing and the Box copy', strcmp(st2.state, 'done') && ...
    ~isempty(dir(fullfile(want2, '*.mp4'))) && isfolder(fullfile(box, id2)), [st2.state ': ' st2.message]);
app.setP('idFolders', true);
clear cl
end

function st = waitJob(statusPath, tmax)
st = struct('state', '', 'message', ''); t = tic;
while toc(t) < tmax
    pause(1);
    try st = jsondecode(FCXD_SVv1.readJson(statusPath)); catch, end
    if any(strcmp(st.state, {'done', 'failed', 'discarded'})), return; end
end
end

function closeIt(a)
try
    if isvalid(a), a.shutdown(); if isvalid(a.Fig), delete(a.Fig); end, end
catch
end
end

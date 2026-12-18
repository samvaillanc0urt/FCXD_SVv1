function fcxd_selftest_v178_photokeep(o, chk)
% SV, December 9, 2026: I added this file (v1.7.8, T46).
% Sam at the rig, 2026-12-09: "when i set an empty box photo when i first open the app it doesn't save it properly
% so that i need to retake it right when im about to start the experiment which is very disruptive".
% From his log: the 11:27 photo followed his Experiment ID changes as v1.7.6 intended, until a 38 second TEST run
% at 11:31 recorded with it. That marked the photo used, it stopped following, and at 11:34 with the real ID there
% was no photo for that Day, so he retook it twice minutes before the session.
% A test run is throwaway (never copied to Box), so it no longer claims the photo. A real session still does.
fprintf('\n--- T46: v1.7.8 a test run does not take the empty box photo away ---\n');
root = fullfile(o.dir, 't46'); if ~isfolder(root), mkdir(root); end
app = FCXD_SVv1('simulate', 'quiet');
cl = onCleanup(@() closeIt(app));
eb = fullfile(app.CtlDir, 'empty_box');
% (the test control folder is shared by every group of a full run, and earlier groups leave today's photos for TrainD1
% and for test IDs in it; the app then rightly loads those instead. So this group uses Day tags of its own, T46Day and
% T46Next, and clears its own and the test key's leftovers first. Only the test control folder is touched)
ymd = datestr(now, 'yyyymmdd');
for nm = {'test', 'T46Day', 'T46Next'}
    f0 = fullfile(eb, sprintf('%s_%s.mat', nm{1}, ymd)); if isfile(f0), delete(f0); end
end

% a photo taken while a test ID is in the box, exactly as his morning went
app.P.exp_ID = 'test1_CrhCreGCaMP_01_OftEzm_ZA_Dec9';
app.EmptyBox = struct('img', repmat(uint8(90), 768, 1024), 'time', now, 'day', app.dayKey(), 'used', false);
app.TrkPhoto = app.EmptyBox;
app.saveDayPhoto(repmat(uint8(90), 768, 1024, 4), app.EmptyBox.img, app.EmptyBox.time);
testKey = app.EmptyBox.day;          % 'test_<yyyymmdd>': the Day key a test ID gets
chk('T46 the photo is filed under the test key', strncmp(testKey, 'test_', 5) && ...
    isfile(fullfile(eb, [testKey '.mat'])), testKey);

% the test run records with it: it must NOT claim it
I = fcxd_parse_id(app.P.exp_ID);
chk('T46 that ID really is a test run', I.isTest, app.P.exp_ID);
if ~(isfield(I, 'isTest') && I.isTest), app.EmptyBox.used = true; end     % the line under test, as Launch runs it
chk('T46 a test run leaves the photo unclaimed', ~app.EmptyBox.used, '');

% he now types the real ID: the photo must follow him, with no retake
app.P.exp_ID = 'CrhCreGCaMP_01_T46Day_ZA_Dec9';   % (his real ID was ..._TrainD1_...; a Day of this group's own, see above)
key = app.dayKey();
ok = app.dayPhoto();
chk('T46 the photo follows the real Experiment ID, so there is nothing to retake', ok && ...
    strcmp(app.EmptyBox.day, key), sprintf('%s, ok %d', app.EmptyBox.day, ok));
chk('T46 its file moved to the real Day too, so a restart still has it', isfile(fullfile(eb, [key '.mat'])) && ...
    ~isfile(fullfile(eb, [testKey '.mat'])), key);

% a REAL session still claims the photo: its tracking background stays with the Day it was recorded for
I2 = fcxd_parse_id(app.P.exp_ID);
chk('T46 the real ID is not a test run', ~I2.isTest, app.P.exp_ID);
if ~(isfield(I2, 'isTest') && I2.isTest), app.EmptyBox.used = true; end
app.P.exp_ID = 'CrhCreGCaMP_01_T46Next_ZA_Dec9';                          % a different Day afterwards
ok2 = app.dayPhoto();
chk('T46 after a real session the photo stays with its own Day, it does not drift to the next one', ...
    ~ok2 && isempty(app.EmptyBox), sprintf('ok %d', ok2));
clear cl
end

function closeIt(a)
try
    if isvalid(a), a.shutdown(); if isvalid(a.Fig), delete(a.Fig); end, end
catch
end
end

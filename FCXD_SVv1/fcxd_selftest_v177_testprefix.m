function fcxd_selftest_v177_testprefix(o, chk)
% SV, December 8, 2026: I added this file (v1.7.7, T38).
% Sam, on the rig: "i usually like to just add these as a prefix so i donbt have to retype the experiment id later on".
% On 12-08 test1_SDIG_01_tms_TrainD1_SV_Dec8 ran Variable interval after he had picked the Test run preset, was saved in
% the real tms_TrainD1 folder, and was copied to Box. Asked whether the prefix should also send the files to test_runs and
% skip the Box copy, he answered "good". So test<n>_<ID> is a test run everywhere: Every poke, test_runs, no Box.
fprintf('\n--- T38: v1.7.7 test1_<ID> is a test run ---\n');
id = 'test1_SDIG_01_tms_TrainD1_SV_Dec8';
I = fcxd_parse_id(id);
chk('T38 test1_<real ID> is a test run, saved in test_runs under the whole ID', I.ok && I.isTest && ...
    strcmp(I.condition, 'test_runs') && strcmp(I.sessionName, id), sprintf('%s\\%s', I.condition, I.sessionName));
okIds = {'Test2_Fib.PMA_04_HabD1_SV_Nov16', 'test_SDIG_01_tms_TrainD1_SV_Dec8', 'test12', 'test3_'};
notIds = {'SDIG_01_tms_TrainD1_SV_Dec8', 'SDIG_test1_tms_TrainD1_SV_Dec8', 'testA_SDIG_01_tms_TrainD1_SV_Dec8', 'tester_01_HabD1_SV_Dec8'};
a = cellfun(@(s) fcxd_parse_id(s).isTest, okIds);
b = cellfun(@(s) fcxd_parse_id(s).isTest, notIds);
chk('T38 the prefix counts in any case and with any number; test in the middle, testA_ or tester_ do not', ...
    all(a) && ~any(b), sprintf('tests %s | not %s', mat2str(a), mat2str(b)));
Ireal = fcxd_parse_id('SDIG_01_tms_TrainD1_SV_Dec8');
chk('T38 the same ID without the prefix is still the real TrainD1 session', Ireal.ok && ~Ireal.isTest && ...
    strcmp(Ireal.condition, 'tms_TrainD1'), Ireal.condition);

% the app: the schedule, the folder graphic and the Box copy
app = FCXD_SVv1('simulate', 'quiet');
cl = onCleanup(@() closeIt(app));
id0 = app.P.exp_ID; box0 = app.P.boxDir; auto0 = app.P.autoCopy;
app.applyPreset('Training');
pre = app.P.rewardSchedule;
app.U.expID.Value = id; app.setP('exp_ID', id); drawnow;
chk('T38 typing test1_..._TrainD1 after the Training preset gives Every poke (it is a test run)', ...
    strcmp(pre, 'vi') && strcmp(app.P.rewardSchedule, 'every_poke'), sprintf('%s -> %s', pre, app.P.rewardSchedule));
app.applyPreset('Test run');
id2 = 'test2_SDIG_01_tms_TrainD1_SV_Dec8';
app.U.expID.Value = id2; app.setP('exp_ID', id2); drawnow;
chk('T38 Test run preset, then test2_..._TrainD1: stays Every poke (the rig''s 12-08 case)', ...
    strcmp(app.P.rewardSchedule, 'every_poke'), app.P.rewardSchedule);
app.P.boxDir = fullfile(o.dir, 't38_box'); app.P.autoCopy = true; app.showIdParse(id2); drawnow;
F = app.U.fold;
chk('T38 the folder graphic says test runs are not copied to Box and shows test_runs', ...
    contains(F(2).Text, 'test runs are not copied') && contains(F(3).Text, 'test_runs') && contains(F(4).Text, id2), ...
    sprintf('%s | %s | %s', F(2).Text, F(3).Text, F(4).Text));
app.P.boxDir = box0; app.P.autoCopy = auto0;
app.U.expID.Value = id0; app.setP('exp_ID', id0);
clear cl
end

function closeIt(a)
try
    if isvalid(a), a.shutdown(); if isvalid(a.Fig), delete(a.Fig); end, end
catch
end
end

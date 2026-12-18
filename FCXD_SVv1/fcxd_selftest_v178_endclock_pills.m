function fcxd_selftest_v178_endclock_pills(o, chk)
% SV, December 8, 2026: I added this file (v1.7.8, T42).
% Sam: "on the expeiment completed popup window, show a timer so i know how long it has been over for", and for the Video
% jobs rows "the things i care about are whether the video was compressed, the info bar was added, and whether its
% uploaded to box, and i guess raw archived too", pick B: labeled pills.
fprintf('\n--- T42: v1.7.8 end window clock + Video jobs pills ---\n');
root = fullfile(o.dir, 't42'); if ~isfolder(root), mkdir(root); end
% A. the end window counts up from the session's end (its .mat's camera_off)
app = FCXD_SVv1('simulate', 'quiet');
cl = onCleanup(@() closeIt(app));
ts = struct('camera_off', datevec(now - 75 / 86400));   % after the app's start-up (~25 s), so "75 s ago" is now
mp = fullfile(root, 'T42_session.mat'); save(mp, 'ts');
app.WinSum = app.winSummary(app.P, fcxd_parse_id('T42_sham_TrainD1_SV_Dec8'));   % what Launch fills in (no session ran here)
app.winDone('Session finished.', {}, {}, {}, struct('ok', true, 'aborted', false, 'matPath', mp), '');
F = app.Fin.ui; t1 = F.timer.Text;
pause(2.2); drawnow; t2 = F.timer.Text;
tk = regexp(t1, ['^Ended (\d+):(\d\d) ago   ' char(183) '   Enter = Close$'], 'tokens', 'once');
sec = NaN; if ~isempty(tk), sec = 60 * str2double(tk{1}) + str2double(tk{2}); end
% (75 s plus however long winDone took on a busy PC: 1:15 alone, 1:19 after T25 + T30)
chk('T42 end window: "Ended m:ss ago . Enter = Close", from the camera stop (75 s ago), ticking every second', ...
    sec >= 74 && sec <= 100 && ~strcmp(t1, t2) && ~isempty(app.DoneTimer) && strcmp(app.DoneTimer.Running, 'on'), ...
    sprintf('%s -> %s', t1, t2));
chk('T42 the clock line is big and bold while it counts', F.timer.FontSize == 14 && strcmp(F.timer.FontWeight, 'bold'), '');
app.finishAnswer('keep'); drawnow;
chk('T42 closing the end window stops its clock (nothing left running); the line''s own look is back', ...
    isempty(app.DoneTimer) && isempty(timerfindall('Name', 'FCXD_SVv1 ended clock')) && F.timer.FontSize ~= 14 && ...
    strcmp(F.timer.FontWeight, 'normal'), sprintf('%g %s', F.timer.FontSize, F.timer.FontWeight));
chk('T42 the clock''s text: 0:42, 12:05, 1:02:05', strcmp(FCXD_SVv1.agoText(42), '0:42') && ...
    strcmp(FCXD_SVv1.agoText(725), '12:05') && strcmp(FCXD_SVv1.agoText(3725), '1:02:05'), FCXD_SVv1.agoText(3725));
% B. the pills: done = green, skipped = grey dashed, Box on Hold = amber
s = struct('framesOut', 100, 'framesExpected', 100, 'copied', true, 'archived', true);
m = FCXD_SVv1.doneChecklist(s, false, true); h = FCXD_SVv1.jobPills(m);
chk('T42 a done job: four green pills, Compressed . Info bar . Raw archived . On Box', ...
    numel(strfind(h, '#e6f4ea')) == 4 && contains(h, 'Compressed') && contains(h, 'Info bar') && contains(h, 'Raw archived') && ...
    contains(h, 'On Box'), m);
s.copied = false; s.archived = false;
h2 = FCXD_SVv1.jobPills(FCXD_SVv1.doneChecklist(s, false, false));
chk('T42 skipped steps are grey dashed pills: No info bar, Raw not archived, Not on Box', ...
    numel(strfind(h2, 'dashed')) == 3 && contains(h2, 'No info bar') && contains(h2, 'Not on Box'), '');
h3 = FCXD_SVv1.jobPills(FCXD_SVv1.doneChecklist(s, true, true), struct('holdBox', true));
chk('T42 Box on Hold: an amber pill "Box: Upload is on Hold"', contains(h3, '#fff4d6') && contains(h3, 'Upload is on Hold'), '');
s.framesOut = 90;
chk('T42 a frame mismatch still shows ("Compressed (90 of 100 frames)")', ...
    contains(FCXD_SVv1.doneChecklist(s), 'Compressed (90 of 100 frames)'), FCXD_SVv1.doneChecklist(s));
% C. whether the info bar was added, from the job's own file
jf = @(n, J) writeJob(fullfile(root, n), J);
a = FCXD_SVv1.jobInfoBar(jf('a_job.json', struct('infoBar', true, 'compressMsg', 'x')));
b = FCXD_SVv1.jobInfoBar(jf('b_job.json', struct('compressMsg', 'Compressing video (camera only, no info bar)')));
c = FCXD_SVv1.jobInfoBar(jf('c_job.json', struct('compressMsg', 'Compressing video + adding info bar + stats bar')));
d = FCXD_SVv1.jobInfoBar(jf('d_job.json', struct('compressMsg', 'Using the existing .mp4 (no raw .avi on this PC)')));
e = FCXD_SVv1.jobInfoBar(fullfile(root, 'missing_job.json'));
chk('T42 info bar from the job file: infoBar field, else the compress message; not known = left out', ...
    isequal(a, true) && isequal(b, false) && isequal(c, true) && isnan(d) && isnan(e), mat2str([a b c d e]));
clear cl
end

function p = writeJob(p, J)
fid = fopen(p, 'w'); fwrite(fid, jsonencode(J), 'char'); fclose(fid);
end

function closeIt(a)
try
    if isvalid(a), a.shutdown(); if isvalid(a.Fig), delete(a.Fig); end, end
catch
end
end

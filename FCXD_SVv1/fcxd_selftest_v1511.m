function fcxd_selftest_v1511(o, chk)
%FCXD_SELFTEST_V1511  T20 of fcxd_selftest: "Empty box photo" (v1.5.11, Sam's pick C, 2026-11-12)
%   button renamed; press -> full-resolution frame kept, white flash, green "Empty box <check> HH:MM"
%   tag (drawn into the crisp view + a label in the axes view), log line; the start box says
%   yes (HH:MM) / no; Launch saves <ID>_empty_box.png + session_info.empty_box and clears the tag;
%   disabled while recording; not required (a session without it still runs).
%
% SV, November 12, 2026: I added this file.
fprintf('\n--- T20: Empty box photo (v1.5.11) ---\n');
if ~o.ui
    fprintf('  (skipped: needs ''ui'')\n');
    return;
end
app = FCXD_SVv1('simulate', 'quiet');
root = fullfile(o.dir, 't20');
if ~isfolder(root), mkdir(root); end
app.setP('dataDir', root); app.U.dataDir.Value = root;
app.setP('exp_ID', 'T20_sham_HabD1_SV_Nov12');
app.setP('cs_dur', 1); app.setP('us_dur', 0.5); app.setP('t_baseline', 0.5);
app.setP('min_trial_int', 1); app.setP('max_trial_int', 1); app.setP('postHoldTime', 0.5);
app.setP('run_PG', 1); app.setP('doReward', 0); app.setP('boxDir', ''); app.setP('compressNow', false);
if isfile(fullfile(app.CtlDir, 'pause.flag')), delete(fullfile(app.CtlDir, 'pause.flag')); end
app.clearEvents();
app.U.evCS.Value = 'CS+'; app.U.evShock.Value = 'No'; app.U.evRepeat.Value = 1;
app.addEvent();
app.checkDisk(true);
cam = app.H.cam;

chk('T20 the ROI-bar button says "Empty box photo" (was Snapshot)', strcmp(app.U.roiShot.Text, 'Empty box photo') && ...
    contains(app.U.roiShot.Tooltip, 'box empty'), app.U.roiShot.Text);
app.emptyBoxPhoto();
eb = app.EmptyBox;
chk('T20 press: full-resolution frame kept (1024 x 768, like the raw .avi)', ~isempty(eb) && isequal(size(eb.img), [768 1024]), '');
chk('T20 ... flash set for ~0.3 s', (cam.FlashUntil - eb.time) * 86400 > 0.2 || cam.FlashUntil == 0, '');
% SV, November 13, 2026: I changed
% want = sprintf('Empty box %s %s', char(10003), datestr(eb.time, 'HH:MM'));
% chk('T20 ... green tag "Empty box <check> HH:MM": label in the axes view + picture for the crisp view', ...
%     isfield(app.U, 'ebTag') && strcmp(app.U.ebTag.String, want) && strcmp(app.U.ebTag.Visible, 'on') && ...
%     ~isempty(cam.Badge) && size(cam.Badge, 3) == 3 && size(cam.Badge, 2) > 60, ...
%     sprintf('badge %s', mat2str(size(cam.Badge))));
% to this:
% (v1.6.0: "EMPTY BOX <check> HH:MM" in the live bar's style; the crisp-view tag is a pill with alpha)
want = sprintf('EMPTY BOX  %s %s', char(10003), datestr(eb.time, 'HH:MM'));
chk('T20 ... tag "EMPTY BOX <check> HH:MM": label in the axes view + pill (with transparency) for the crisp view', ...
    isfield(app.U, 'ebTag') && strcmp(app.U.ebTag.String, want) && strcmp(app.U.ebTag.Visible, 'on') && ...
    isstruct(cam.Badge) && size(cam.Badge.rgb, 3) == 3 && size(cam.Badge.rgb, 2) > 60 && ...
    isequal(size(cam.Badge.a), [size(cam.Badge.rgb, 1) size(cam.Badge.rgb, 2)]), app.U.ebTag.String);
%
logv = app.U.log.Value;
chk('T20 ... log line "Empty box photo taken HH:MM:SS"', any(contains(logv, 'Empty box photo taken')), '');
cam.FastHold = false; cam.FlashUntil = 0;
cam.showSnapshot();
im = app.U.camLive.ImageSource; p = cam.FastPad;
% SV, November 13, 2026: I changed
% tl = double(squeeze(im(p(1) + 20, p(2) + 16, :)))';
% chk('T20 the crisp view shows the tag in its top-left corner (green)', tl(2) > tl(1) + 40 && tl(2) > tl(3) + 40, mat2str(round(tl)));
% to this:
% (v1.6.0: the tag is a dark pill in the live bar's style with a green check + time)
reg = double(im(p(1) + (14:36), p(2) + (14:150), :));
dark = mean(reg(:)) < 90;
green = any(any(reg(:, :, 2) > 150 & reg(:, :, 1) < 140));
chk('T20 the crisp view shows the tag in its top-left corner (dark pill, green check)', dark && green, ...
    sprintf('mean %.0f, green %d', mean(reg(:)), green));
%
cam.flash(1); cam.showSnapshot();
im2 = app.U.camLive.ImageSource;
mid = double(im2(p(1) + 400, p(2) + 600, 1));
chk('T20 the flash draws the picture faded to white', mid > 180, sprintf('%d', round(mid)));
cam.FlashUntil = 0;
app.setEditing(false);
off = strcmp(app.U.roiShot.Enable, 'off');
app.setEditing(true);
chk('T20 disabled while recording (controls off during a run)', off, '');

app.launch();
R = app.LastResult;
sd = fileparts(R.matPath);
% SV, November 19, 2026: I changed
% png = fullfile(sd, 'T20_sham_HabD1_SV_Nov12_empty_box.png');
% to this:  (v1.6.9, Sam: the photo is stored in the session's quicktrack\ folder)
png = fullfile(sd, 'quicktrack', 'T20_sham_HabD1_SV_Nov12_empty_box.png');
%
% SV, November 16, 2026: I changed
% chk('T20 start box: "Empty box photo: yes (HH:MM)" in the camera group', ...
%     contains(app.LastStartMsg, sprintf('Empty box photo: yes (%s)', datestr(eb.time, 'HH:MM'))), '');
% to this:  (v1.6.5, one photo per experimental day: the start box names the Day)
chk('T20 start box: "Empty box photo: yes (HH:MM, HabD1)" in the camera group', ...
    contains(app.LastStartMsg, sprintf('Empty box photo: yes (%s, HabD1)', datestr(eb.time, 'HH:MM'))), '');
%
ok = isfile(png);
if ok, a = imread(png); ok = isequal(size(a), [768 1024]); end
% SV, November 19, 2026: I changed
% chk('T20 Launch saves <ID>_empty_box.png (1024 x 768) in the session folder', ok, png);
% to this:  (v1.6.9)
chk('T20 Launch saves <ID>_empty_box.png (1024 x 768) in the session''s quicktrack\ folder, not the session folder', ...
    ok && ~isfile(fullfile(sd, 'T20_sham_HabD1_SV_Nov12_empty_box.png')), png);
%
S = load(R.matPath, 'session_info');
chk('T20 session_info.empty_box: file, time, size', isfield(S.session_info, 'empty_box') && ...
    strcmp(S.session_info.empty_box.file, 'T20_sham_HabD1_SV_Nov12_empty_box.png') && ...
    isequal(S.session_info.empty_box.size, [1024 768]) && ~isempty(S.session_info.empty_box.time), '');
% SV, November 16, 2026: I changed
% chk('T20 the tag is gone after Launch (next session needs a new photo)', isempty(app.EmptyBox) && ...
%     isempty(cam.Badge) && strcmp(app.U.ebTag.Visible, 'off'), '');
% to this:
% (v1.6.5, Sam: "within TrainD1, a single empty box photo is fine. on TrainD2 i should take a new one that all
% the sessions that day will reference": the photo and its tag stay after Launch, for the Day's next sessions)
chk('T20 the Day''s photo and its tag stay after Launch (one photo per experimental day, Sam)', ~isempty(app.EmptyBox) && ...
    isequal(app.EmptyBox.time, eb.time) && ~isempty(cam.Badge), ...
    sprintf('photo %d, same time %d, tag in the live picture %d', ~isempty(app.EmptyBox), ~isempty(app.EmptyBox) && isequal(app.EmptyBox.time, eb.time), ~isempty(cam.Badge)));
% (the tag is drawn into the live picture, cam.Badge; the separate label, ebTag, shows only while ROIs are edited)
%
J = jsondecode(FCXD_SVv1.readJson(app.Jobs(end).jobFile));
% SV, November 19, 2026: I changed
% chk('T20 the photo goes to Box with the session (in the job''s copy list)', any(endsWith(J.copyFiles, '_empty_box.png')), '');
% to this:  (v1.6.9: the job copies the session's quicktrack\ folder, photo included, to <Box session>\quicktrack\)
% SV, November 20, 2026: I changed
% chk('T20 the photo goes to Box with the session (the job copies its quicktrack\ folder)', ...
%     isfield(J, 'quicktrackDir') && strcmp(J.quicktrackDir, fullfile(sd, 'quicktrack')) && isfile(png), '');
% to this:  (v1.7.1, on purpose: the folder is called QuickTrack now, Sam)
chk('T20 the photo goes to Box with the session (the job copies its QuickTrack\ folder)', ...
    isfield(J, 'quicktrackDir') && strcmp(J.quicktrackDir, fullfile(sd, FCXD_SVv1.QtDir)) && isfile(png), '');
%
%
app.releaseJobs('compress');
% SV, November 16, 2026: I changed
% % not required: a second session without a photo
% app.setP('exp_ID', 'T20b_sham_HabD1_SV_Nov12');
% app.launch();
% R2 = app.LastResult;
% chk('T20 not required: a session without a photo runs, start box says "no", no .png', R2.ok && ...
%     contains(app.LastStartMsg, 'Empty box photo: no') && isempty(dir(fullfile(fileparts(R2.matPath), '*_empty_box.png'))), '');
% to this:
% (v1.6.5: a session of the same Day uses the Day's photo; a session of another Day has none until one is taken)
app.setP('exp_ID', 'T20b_sham_HabD1_SV_Nov12');
app.launch();
R2 = app.LastResult;
chk('T20 the Day''s next session uses the same photo (start box "yes", its own <ID>_empty_box.png)', R2.ok && ...
    contains(app.LastStartMsg, sprintf('Empty box photo: yes (%s, HabD1)', datestr(eb.time, 'HH:MM'))) && ...
    isfile(fullfile(fileparts(R2.matPath), 'quicktrack', 'T20b_sham_HabD1_SV_Nov12_empty_box.png')), '');   % SV, November 19, 2026: I added 'quicktrack' (v1.6.9)
app.releaseJobs('compress');
% not required: a session of another Day without a photo
app.setP('exp_ID', 'T20c_sham_HabD2_SV_Nov12');
app.launch();
R3 = app.LastResult;
chk('T20 not required: another Day''s session without a photo runs, start box says "no", no .png', R3.ok && ...
    contains(app.LastStartMsg, 'Empty box photo: no') && isempty(dir(fullfile(fileparts(R3.matPath), '*_empty_box.png'))) && ...
    isempty(dir(fullfile(fileparts(R3.matPath), 'quicktrack', '*_empty_box.png'))), '');   % SV, November 19, 2026: I added the quicktrack\ look (v1.6.9)
%
app.releaseJobs('compress');
app.setP('compressNow', true);
delete(app.Fig);
end

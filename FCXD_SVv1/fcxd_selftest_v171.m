function fcxd_selftest_v171(o, chk)
%FCXD_SELFTEST_V171  T32 of fcxd_selftest: v1.7.1 (Sam, 2026-11-20).
%   A. Live bar: the row labels bigger (pick A: labelLive 6.8, the video's 5 px unchanged); the TONE pill's drain
%      clean (pick D1): its pictures carry a 1-px margin and the pill under them hides while they show.
%   B. fcxd_avi_reader gives exactly VideoReader's frames (a width that needs row padding too).
%   C. fcxd_retrack_session on a copy of T30's tracked session (t32_exp): the speed-test mode writes nothing; a real
%      re-track writes the live files again (every frame), moves the old ones to QuickTrack\outdated\, updates only
%      session_info (cueframes, ts, rois untouched) and gives the live session's track back when it has the live
%      background frames; from the .mp4 too; a cancel flag stops it with nothing written; a hold flag holds it.
%   D. The Re-track panel (simulated rig): under Video jobs, a session queued -> a background MATLAB -> done ->
%      "Upload again" queued; hold.flag on Hold and while a session records; the picker's scan.
%   E. "QuickTrack" (Sam: "can the quicktrack folder be called QuickTrack"): T30's new session made it so, with the
%      live tracker's background frames next to the photo.
%   C-E need T30's session (o.ui); without it they are skipped with a line saying so.
%
% SV, November 20, 2026: I added this file.
fprintf('\n--- T32: v1.7.1 (labels, clean drain, Re-track, QuickTrack) ---\n');
BL = fcxd_bar_layout(); C = fcxd_palette();

% ------------------------------------------------------------- A. labels + drain
uf = uifigure('Visible', 'off', 'Position', [50 50 1280 200]);
ua = uiaxes(uf, 'Position', [10 10 1260 160]);
lb = FcxdLiveBar(ua);
starts = 120 + (0:8) * 150; tl = 30; tot = starts(end) + tl + 30;
lb.Lanes = true; lb.reset(tot, {}, 9, 9, 9);
fsWant = max(BL.labelMinPt, BL.labelLive * lb.Scale * 0.75);
chk('T32 labels: 6.8 bar px live (pick A, ~2x the old 3.4), the video''s 5 px unchanged, all six the same size', ...
    BL.labelLive == 6.8 && BL.labelVideo == 5 && abs(lb.LabelH.frz.FontSize - fsWant) < 0.01 && ...
    numel(unique(structfun(@(h) h.FontSize, lb.LabelH))) == 1, sprintf('%.2f pt at scale %.2f', lb.LabelH.frz.FontSize, lb.Scale));
e = lb.LabelH.frz.Extent; ep = lb.LabelH.plat.Extent;
chk('T32 labels: FREEZING and PLAT REW still end left of the timeline (no overlap)', e(1) + e(3) <= BL.X0 && ep(1) >= 0, ...
    sprintf('FREEZING %.1f-%.1f, PLAT from %.1f, timeline at %d', e(1), e(1) + e(3), ep(1), BL.X0));
r = lb.Pill(1).rect.Position; m = lb.DrainM;
wantSz = [round(r(4) * lb.Scale) + 2 * m, round(r(3) * lb.Scale) + 2 * m, 3];
bg = reshape(uint8(C.bg), 1, 1, 3);
% (the outline's outer half lies in the margin, so only the four corners, outside the rounded ends, are plain background)
edgeBg = all(all(lb.DrainOn([1 end], [1 end], :) == bg, 3), 'all') && all(all(lb.DrainOff([1 end], [1 end], :) == bg, 3), 'all');
chk('T32 drain: the pictures are the pill plus a 1-px margin all round (the corners plain background)', ...
    isequal(size(lb.DrainOn), wantSz) && isequal(size(lb.DrainOff), wantSz) && edgeBg, ...
    sprintf('%s, want %s', mat2str(size(lb.DrainOn)), mat2str(wantSz)));
lb.update(statusAt(starts(3) + 15, starts, tl, tot));
w = size(lb.DrainOn, 2);
on1 = strcmp(lb.DrainImg.Visible, 'on'); hid = strcmp(lb.Pill(1).rect.Visible, 'off') && strcmp(lb.Pill(1).txt.Visible, 'off');
chk('T32 drain: halfway the picture shows, cut in its middle, and the pill under it is hidden (nothing peeks out)', ...
    on1 && hid && abs(lb.DrainCut - w / 2) <= 1.5, sprintf('cut %d of %d, picture %d, pill hidden %d', lb.DrainCut, w, on1, hid));
lb.update(statusAt(starts(3) + 31, starts, tl, tot));
chk('T32 drain: after the tone the picture goes and the pill is back', strcmp(lb.DrainImg.Visible, 'off') && ...
    strcmp(lb.Pill(1).rect.Visible, 'on') && strcmp(lb.Pill(1).txt.Visible, 'on'), '');
lb.update(statusAt(starts(4) + 10, starts, tl, tot)); lb.allOff();
chk('T32 drain: allOff (session over, mid-tone) brings the pill back too', strcmp(lb.Pill(1).rect.Visible, 'on') && ...
    strcmp(lb.DrainImg.Visible, 'off'), '');
delete(uf);

% ------------------------------------------------------------- B. the raw .avi reader
for W = [1024 1022]
    f = fullfile(o.dir, sprintf('t32_reader_%d.avi', W));
    vw = VideoWriter(f, 'Grayscale AVI'); open(vw);
    fr = uint8(mod((1:W) + (1:96)' * 3, 256));
    for k = 1:30, writeVideo(vw, circshift(fr, k, 2)); end
    close(vw);
    vr = VideoReader(f); ref = read(vr, [1 vr.NumFrames]); ref = ref(:, :, 1, :);
    A = fcxd_avi_reader(f); a = A.read(12); b = A.read(100); A.close();
    got = cat(4, a, b);
    chk(sprintf('T32 avi reader: %d px wide, %d frames identical to VideoReader (read in 2 parts)', W, vr.NumFrames), ...
        isequal(got, ref), sprintf('%d vs %d frames', size(got, 4), size(ref, 4)));
end

% ------------------------------------------------------------- C. the worker
src = fullfile(o.dir, 't30_exp', 'sham_TrainD1', 'T30_sham_TrainD1_SV_Nov19');
if ~isfolder(src)
    fprintf('T32 C-E skipped: T30''s session %s is not there (o.ui off?)\n', src);
    return;
end
ex = fullfile(o.dir, 't32_exp'); sd = fullfile(ex, 'sham_TrainD1', 'T30_sham_TrainD1_SV_Nov19');
if isfolder(ex), rmdir(ex, 's'); end
copyfile(src, sd);
[Rf, ~, why] = FCXD_SVv1.sessionFiles(src);
mkdir(fullfile(ex, FCXD_SVv1.RawDir)); copyfile(Rf.aviPath, fullfile(ex, FCXD_SVv1.RawDir));
[Rc, ~, why2] = FCXD_SVv1.sessionFiles(sd);
chk('T32 setup: the copied session finds its raw .avi in the copy''s og_raw_vids', isempty(why) && isempty(why2) && ...
    startsWith(Rc.aviPath, ex) && isfile(Rc.aviPath), Rc.aviPath);
qd = fullfile(sd, FCXD_SVv1.QtDir);
[~, an] = fileparts(Rc.aviPath);
M0 = load(Rc.matPath);
Q0 = load(fullfile(qd, [an '_live_quicktrack.mat'])); Q0 = Q0.QT;
list = @() sort({dir(fullfile(qd, '**', '*')).name});
L0 = list();
R0 = fcxd_retrack_session(sd, struct('write', false, 'maxFrames', 100));
chk('T32 worker, speed-test mode: tracks, reports frames/s, writes nothing', R0.ok && R0.nFrames == 100 && ...
    isfinite(R0.fps) && R0.fps > 0 && isequal(list(), L0), R0.message);
pg = fullfile(o.dir, 't32_progress.json');
odBefore = {dir(fullfile(qd, 'outdated', 'before re-track *')).name};
pause(61 - mod(now * 86400, 60));        % a new minute, so this re-track's folder name is its own
R1 = fcxd_retrack_session(sd, struct('progress', pg, 'ctlDir', fullfile(o.dir, 't32_ctl')));
od = dir(fullfile(qd, 'outdated', 'before re-track *')); od = od(~ismember({od.name}, odBefore));
oldF = {}; if ~isempty(od), oldF = {dir(fullfile(od(1).folder, od(1).name, '*.*')).name}; end
chk('T32 worker: the old live files (.mat, .csv, map) moved to QuickTrack\outdated\before re-track <date>\, none deleted', ...
    R1.ok && numel(od) == 1 && all(ismember({[an '_live_quicktrack.mat'], [an '_live_QuickTrack.csv'], ...
    [an '_track_freezing_map.png']}, oldF)), strjoin(oldF, ', '));
Q1 = load(fullfile(qd, [an '_live_quicktrack.mat'])); Q1 = Q1.QT;
nF = Rc.framesLogged;
chk('T32 worker: the new live file has every frame (1..N), the same fields as live + retrack (source raw)', ...
    isequal(Q1.frame(:)', 1:nF) && all(isfield(Q1, setdiff(fieldnames(Q0), {'retrack'}))) && ...
    strcmp(Q1.retrack.source, 'raw') && isfile(fullfile(qd, [an '_live_QuickTrack.csv'])) && ...
    isfile(fullfile(qd, [an '_track_freezing_map.png'])) && isfile(fullfile(o.dir, 't32_ctl', 'work', 'maps', [an '_map_clean.png'])), ...
    sprintf('%d frames of %d', numel(Q1.frame), nF));
M1 = load(Rc.matPath);
lt = M1.session_info.live_tracking;
chk('T32 worker: session_info.live_tracking updated (retracked, the old numbers kept), nothing else in the .mat changed', ...
    isfield(lt, 'retracked') && isfield(lt.retracked, 'before') && isequal(lt.retracked.before.pctFound, ...
    M0.session_info.live_tracking.pctFound) && lt.framesTracked == nF && isequaln(M1.cueframes, M0.cueframes) && ...
    isequaln(M1.ts, M0.ts) && isequaln(M1.rois, M0.rois) && isequaln(rmfield(M1.session_info, 'live_tracking'), ...
    rmfield(M0.session_info, 'live_tracking')), '');
P = jsondecode(fileread(pg));
chk('T32 worker: the progress file ends "done" with frames/s and the summary', strcmp(P.state, 'done') && P.frame == nF && ...
    contains(P.message, 'mouse tracked'), P.message);
% the same track as live (same frames, same background frames, same settings). Only when live tracked (nearly) every
% frame: under load live thins frames, and its smoothing over every 4th frame of a fast simulated mouse puts it 20-30
% px from the every-frame re-track mid-run (the full run of 2026-11-20: 223 of 832 frames live, median 25 px; a
% session tracked live on every frame: 0.00 px). Then it is said, not failed.
[c, i0, i1] = intersect(Q0.frame, Q1.frame);
d = sqrt(sum((Q0.MidBack(:, i0) - Q1.MidBack(:, i1)) .^ 2, 1));
hasB = ~isempty(dir(fullfile(qd, '*_empty_box_frames.mat')));
cov0 = numel(Q0.frame) / max(1, Q0.framesRecorded);
if cov0 >= 0.95
    chk('T32 re-track = live: on the frames live tracked, MidBack within 1 mp4 px (median) with the live background frames', ...
        hasB && median(d, 'omitnan') < 1 && abs(Q1.readouts.pctFound - Q0.readouts.pctFound) < 3, ...
        sprintf('%d common frames, median %.2f px, found %.0f%% vs live %.0f%%, background %s', numel(c), median(d, 'omitnan'), ...
        Q1.readouts.pctFound, Q0.readouts.pctFound, R1.background));
else
    fprintf(['T32 re-track = live not checked: live tracked only %.0f%% of the frames in this run (load), median %.1f px ' ...
        'on them; the background used: %s\n'], 100 * cov0, median(d, 'omitnan'), R1.background);
end
chk('T32 re-track uses the live tracker''s own background frames (v1.7.1 session)', hasB && contains(R1.background, '_empty_box_frames.mat'), R1.background);
% repeatable: the same session re-tracked again from the raw video gives the same track, in a folder of its own
R1b = fcxd_retrack_session(sd, struct());
Q1b = load(fullfile(qd, [an '_live_quicktrack.mat'])); Q1b = Q1b.QT;
nOd = numel(dir(fullfile(qd, 'outdated', 'before re-track *')));
chk('T32 re-track is repeatable (the same track again) and each re-track keeps the one before in its own outdated folder', ...
    R1b.ok && isequaln(Q1b.MidBack, Q1.MidBack) && nOd == numel(odBefore) + 2, sprintf('%d outdated folders', nOd));
% from the .mp4 (when the raw video is gone)
mp4 = fullfile(sd, [an '_preprocessed.mp4']);
if isfile(mp4)
    R2 = fcxd_retrack_session(sd, struct('source', 'mp4'));
    Q2 = load(fullfile(qd, [an '_live_quicktrack.mat'])); Q2 = Q2.QT;
    d2 = sqrt(sum((Q2.MidBack - Q1.MidBack) .^ 2, 1));
    chk('T32 worker from the .mp4: picture cut out of the info bars and scaled back, track within 3 mp4 px of the raw one', ...
        R2.ok && strcmp(Q2.retrack.source, 'mp4') && median(d2, 'omitnan') < 3 && numel(dir(fullfile(qd, 'outdated', 'before re-track *'))) >= 1, ...
        sprintf('median %.2f px, %s', median(d2, 'omitnan'), R2.message));
else
    fprintf('T32: no .mp4 in the copied session, the .mp4 check skipped\n');
end
% cancel: nothing written
cf = fullfile(o.dir, 't32.cancel'); fid = fopen(cf, 'w'); fclose(fid);
L1 = list();
R3 = fcxd_retrack_session(sd, struct('cancelFlag', cf, 'progress', pg));
P3 = jsondecode(fileread(pg));
chk('T32 worker: a cancel flag stops it, state "cancelled", nothing written', ~R3.ok && strcmp(P3.state, 'cancelled') && ...
    isequal(list(), L1), R3.message);
delete(cf);
% hold: waits while the flag is there (a timer reads the progress at 2 s, then lifts the hold at 4 s)
hf = fullfile(o.dir, 't32_hold.flag'); fid = fopen(hf, 'w'); fclose(fid);
seen = {};
t1 = timer('StartDelay', 2, 'TimerFcn', @(~, ~) peek());
t2 = timer('StartDelay', 4, 'TimerFcn', @(~, ~) delete(hf));
start(t1); start(t2);
th = tic; R4 = fcxd_retrack_session(sd, struct('holdFlag', hf, 'progress', pg, 'write', false, 'maxFrames', 100)); el = toc(th);
delete([t1 t2]);
chk('T32 worker: a hold flag holds it ("held"), lifting it lets it finish', R4.ok && any(strcmp(seen, 'held')) && el >= 3.5, ...
    sprintf('seen %s, %.1f s', strjoin(seen, '/'), el));

% ------------------------------------------------------------- D. the panel
if o.ui
    app = FCXD_SVv1('simulate', 'quiet');
    Rt = app.Retrack;
    rh = app.U.rightCol.RowHeight;
    % SV, November 21, 2026: I changed
    % chk('T32 panel: Re-track under Video jobs (right column 290 | bar | Video jobs | bar | 196), PC specs read', ...
    %     ~isempty(Rt) && isequal(rh(1:2), {290, 8}) && strcmp(rh{3}, '1x') && rh{4} == 8 && rh{5} == 196 && ...
    %     Rt.Spec.cores >= 1 && Rt.Spec.guess >= 1 && contains(Rt.U.pc.Text, 'cores'), Rt.U.pc.Text);
    % to this:  (v1.7.3, on purpose: Re-track's default is now 400 px, Sam: "make the video jobs window smaller and the
    % rerun quicktrack window bigger"; T34 checks the number)
    rtDef = FCXD_SVv1.layoutDefaults().retrack;
    chk('T32 panel: Re-track under Video jobs (right column Run | bar | Video jobs | bar | Re-track, at their defaults), PC specs read', ...
        ~isempty(Rt) && isequal(rh(1:2), {FCXD_SVv1.layoutDefaults().run, 8}) && strcmp(rh{3}, '1x') && rh{4} == 8 && rh{5} == rtDef && ...
        Rt.Spec.cores >= 1 && Rt.Spec.guess >= 1 && contains(Rt.U.pc.Text, 'cores'), Rt.U.pc.Text);
    %
    % Sam: "if i want can i enlarge the retrack window": a drag bar above it (found by the press), sized, reset
    g = app.U.mainGrid; fp = app.Fig.Position; rc = app.U.rightCol;
    x = fp(3) - g.Padding(3) - app.P.layout.right / 2; y = g.Padding(2) + rc.RowHeight{5} + rc.RowSpacing + 4;
    w1 = app.dividerAt([x y], struct('HitObject', []));
    app.setLayout('retrack', 320); s1 = app.U.rightCol.RowHeight{5};
    app.setLayout('retrack', 50); s2 = app.U.rightCol.RowHeight{5};
    app.resetLayout('retrack'); s3 = app.U.rightCol.RowHeight{5};
    % SV, November 21, 2026: I changed
    % chk('T32 panel: the bar above Re-track drags it (320 px), no smaller than 120, double-click back to 196', ...
    %     strcmp(w1, 'retrack') && s1 == 320 && s2 == 120 && s3 == 196 && isvalid(app.U.divRt), ...
    %     sprintf('bar "%s", %g / %g / %g px', w1, s1, s2, s3));
    % to this:  (v1.7.3: double-click goes back to the new default)
    chk('T32 panel: the bar above Re-track drags it (320 px), no smaller than 120, double-click back to the default', ...
        strcmp(w1, 'retrack') && s1 == 320 && s2 == 120 && s3 == rtDef && isvalid(app.U.divRt), ...
        sprintf('bar "%s", %g / %g / %g px (default %g)', w1, s1, s2, s3, rtDef));
    %
    Rt.clearFinished();
    hfl = fullfile(Rt.Dir, 'hold.flag');
    Rt.setRun(false); h1 = isfile(hfl); Rt.setRun(true); h2 = isfile(hfl);
    app.Running = true; Rt.syncHold(); h3 = isfile(hfl); app.Running = false; Rt.syncHold(); h4 = isfile(hfl);
    chk('T32 panel: hold.flag on Hold and while a session records, gone on Run when nothing records', h1 && ~h2 && h3 && ~h4, ...
        sprintf('%d %d %d %d', h1, h2, h3, h4));
    Ls = FcxdRetrack.scanExperiment(ex);
    chk('T32 picker scan: the experiment''s session, tracked live %, mouse found %, raw .avi on this PC, last re-track', ...
        numel(Ls) == 1 && strcmp(Ls(1).id, 'T30_sham_TrainD1_SV_Nov19') && strcmp(Ls(1).video, 'raw .avi') && ...
        isfinite(Ls(1).found) && ~isempty(Ls(1).retracked), sprintf('%d sessions', numel(Ls)));
    nJ = numel(app.Jobs);
    Rt.enqueue({sd});
    t0 = tic;
    while toc(t0) < 240 && ~any(strcmp(Rt.Q(end).state, {'done', 'failed', 'cancelled'})), pause(1); drawnow; end
    pause(2.5); drawnow;
    q = Rt.Q(end);
    chk('T32 panel: a queued session runs in a background MATLAB, ends "done", then its video job runs again (Upload again)', ...
        strcmp(q.state, 'done') && any(strcmp(q.upload, {'queued', 'none'})) && (numel(app.Jobs) > nJ || strcmp(q.upload, 'none')) && ...
        contains(Rt.U.tbl.Data{end, 2}, 'done'), sprintf('%s %s, upload %s, %.0f s', q.state, q.msg, q.upload, toc(t0)));
    app.onClose();
end

% ------------------------------------------------------------- E. QuickTrack
dd = dir(src); nm = {dd([dd.isdir]).name};
chk('T32 the session''s live-tracking folder is called QuickTrack (made so by the app), with the background frames', ...
    any(strcmp(nm, 'QuickTrack')) && ~any(strcmp(nm, 'quicktrack')) && ...
    ~isempty(dir(fullfile(src, 'QuickTrack', '*_empty_box_frames.mat'))), strjoin(nm, ', '));

    function peek()
        try p = jsondecode(fileread(pg)); seen{end + 1} = p.state; catch, end
    end
end

function S = statusAt(el, starts, tl, total)
% (as in fcxd_selftest_v168) a status struct like fcxd_run_session's, el s into a session with tl-s tones
t0 = datenum(2026, 11, 18, 12, 0, 0);
dv = @(s) datevec(t0 + s / 86400);
rows = @(s) reshape(cell2mat(arrayfun(dv, s(:), 'UniformOutput', false)), [], 6);
S.startClock = datevec(t0); S.elapsed = el;
S.plan = struct('total', total, 'tone', [starts' starts' + tl], 'shock', [starts' + tl - 2, starts' + tl]);
S.ts.csp_on = rows(starts(starts <= el)); S.ts.csp_off = rows(starts(starts + tl <= el) + tl);
S.ts.csm_on = zeros(0, 6); S.ts.csm_off = zeros(0, 6);
S.ts.us_on = rows(starts(starts + tl - 2 <= el) + tl - 2); S.ts.us_off = rows(starts(starts + tl <= el) + tl);
inTone = any(el >= starts & el < starts + tl); inShock = any(el >= starts + tl - 2 & el < starts + tl);
S.pins = struct('D3', double(inTone), 'D4', double(inShock), 'D5', 0, 'D6', 0, 'D7', 0, 'D9', 1);
S.pokeTimes = zeros(1, 0); S.pumpTimes = zeros(1, 0); S.pokeOn = false; S.pumpOn = false;
S.event = sum(starts <= el); S.nEvents = numel(starts);
end

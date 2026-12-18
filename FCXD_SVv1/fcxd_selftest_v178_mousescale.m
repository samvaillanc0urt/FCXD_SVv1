function fcxd_selftest_v178_mousescale(o, chk) %#ok<INUSL>
% SV, December 9, 2026: I added this file (v1.7.8, T49).
% Sam on 5th, 2026-12-09, to "When you press Auto with the mouse in view, it would set all the size rules from that
% mouse, so tracking works even if the scale is off": "ok this is probably good". FcxdLiveTracker.MouseScale: when
% Auto measures a mouse smaller than any real mouse at the current scale, the size rules use the scale the mouse
% implies. On the 5th Flr EZM frames (Box bug_reports), stale scale: 6 of 8 tracked without it, 8 of 8 with it, the
% same as after calibrating; at the right scale it is 1 and changes nothing.
fprintf('\n--- T49: v1.7.8 the size rules follow the mouse when the scale is off (MouseScale) ---\n');
ms = @(a, p) FcxdLiveTracker.mouseScale(a, p, 6);
chk('T49 an FCXD box mouse at the box scale: no change (4000 mp4 px2 at 17.4 px/cm = 13 cm2 -> 1)', ms(4000, 17.4) == 1, '');
chk('T49 the smallest box mouse, 2000 px2 (6.6 cm2): still no change', ms(2000, 17.4) == 1, '');
chk('T49 the EZM mouse at the FCXD box scale (650 px2 = 2.1 cm2): 0.36', abs(ms(650, 17.4) - 650 / 17.4 ^ 2 / 6) < 1e-9, ...
    sprintf('%.2f', ms(650, 17.4)));
chk('T49 no measurement (NaN) or no scale: 1, i.e. nothing changes', ms(NaN, 17.4) == 1 && ms(650, NaN) == 1 && ms(650, 0) == 1, '');
chk('T49 never below 0.05, never above 1', ms(1, 17.4) == 0.05 && ms(1e7, 17.4) == 1, '');

% MouseScale = 1 is exactly the tracker as before: the same frames, the same track
bgf = zeros(768, 1024, 8, 'uint8'); for k = 1:8, bgf(:, :, k) = fcxd_live_scene([], struct('seed', k)); end
% (the same pictures for both runs: the synthetic scene draws fresh camera noise on every call without a seed)
fr = zeros(768, 1024, 40, 'uint8'); for k = 1:40, fr(:, :, k) = fcxd_live_scene((k - 1) * 0.5, struct('seed', 100 + k)); end
run = @(L) trackSeq(L, bgf, fr);
A = run(FcxdLiveTracker([1024 768]));
L2 = FcxdLiveTracker([1024 768]); L2.MouseScale = 1; B = run(L2);
chk('T49 at MouseScale 1 the track is identical, frame by frame, to the tracker without it', ...
    isequaln(A.X, B.X) && isequaln(A.Y, B.Y) && isequal(A.OK, B.OK) && any(A.OK), sprintf('%d of %d tracked', nnz(A.OK), numel(A.OK)));

% SV, December 9, 2026: I added
% (v1.7.8, Zoe's real EZM video from the 5th Flr rig, replayed on Cajal: Auto measured the mouse 68 x too big, because
% a faint darker patch of floor, just above the look's threshold, was joined to the mouse in one blob. Auto's look now
% takes the darkest blob, and the body around its darkest pixels. Here: a synthetic box with such a patch, the mouse
% inside it)
L3 = FcxdLiveTracker([1024 768]); L3.setBackground(bgf);
thrA = max(3 * L3.P.sigma, 4); dep = uint8(ceil(thrA) + 8);
fl = zeros(768, 1024, 20, 'uint8');
for k = 1:20
    f1 = fcxd_live_scene(20, struct('seed', 300 + k));            % the mouse sits still at 312,384 from 15 to 25 s
    f1(150:650, 120:720) = f1(150:650, 120:720) - dep;
    fl(:, :, k) = f1;
end
P2 = L3.P; P2.K = 0; P2.minC = thrA; P2.relC = 0;                  % the look's own loose mask, as in autoLook
[S3, Smax3] = L3.F.prepFrames(reshape(fl(:, :, 1), 768, 1024, 1, 1), P2);
[~, ~, ~, BW3] = L3.F.processStack(S3, P2, false, Smax3);
cc3 = bwconncomp(BW3(:, :, 1), 8); big = max(cellfun(@numel, cc3.PixelIdxList)) * L3.G.pxs ^ 2;
R3 = L3.autoLook(fl);
tA = pi * 55 * 30 * (640 / 1024) ^ 2;                              % fcxd_live_scene's mouse, mp4 px2 (as in T26)
chk('T49 a faint darker patch with the mouse in it (the EZM case): the loose look joins them into one big blob', ...
    big > 20 * tA, sprintf('%.0f mp4 px2, patch %d grey levels', big, dep));
chk('T49 ... and Auto still measures the mouse (within 30%), not the patch', R3.found >= 18 && abs(R3.area - tA) / tA < 0.3, ...
    sprintf('%d of 20, %.0f vs %.0f mp4 px2, %.0f grey darker', R3.found, R3.area, tA, R3.dark));
%

% the app: Auto's look sets it, the log explains it, calibrating puts it back to 1, each setup keeps its own
app = FCXD_SVv1('simulate', 'quiet');
cl = onCleanup(@() closeIt(app));
app.P.trk.pxPerCmCam = 17.4 * 1024 / 640; app.P.trk.calibrated = true; app.Live.PxPerCm = app.P.trk.pxPerCmCam;
app.P.trk.mousePx2 = 650; app.applyMouseScale(true);
chk('T49 after Auto measures a too-small mouse, the tracker uses the mouse''s scale', ...
    abs(app.Live.MouseScale - 650 / 17.4 ^ 2 / 6) < 1e-6, sprintf('%.2f', app.Live.MouseScale));
chk('T49 the log says why, and that distances, speed and freezing stay on the calibrated scale', ...
    any(contains(string(app.U.log.Value), 'smaller than any mouse')) && ...
    any(contains(string(app.U.log.Value), 'Distances, speed and freezing stay')), '');
app.P.trk.pxPerCmCam = 9.9 * 1024 / 640; app.Live.PxPerCm = app.P.trk.pxPerCmCam; app.applyMouseScale(true);
chk('T49 calibrated for the arena, the same mouse is a normal size and the rule switches itself off', ...
    app.Live.MouseScale == 1, sprintf('%.2f', app.Live.MouseScale));
app.trkSetupNew('EZM'); app.P.trk.mousePx2 = 650; app.P.trk.pxPerCmCam = 17.4 * 1024 / 640; app.saveSettings();
app.trkSetupPick('FCXD box');
s1 = app.Live.MouseScale;
app.trkSetupPick('EZM');
chk('T49 the measured mouse is kept with its setup: the FCXD box does not inherit the EZM''s', ...
    s1 == 1 && app.Live.MouseScale < 1, sprintf('box %.2f, EZM %.2f', s1, app.Live.MouseScale));
clear cl
end

function R = trackSeq(L, bgf, fr)
L.setBackground(bgf); L.reset();
for k = 1:size(fr, 3)
    L.step(fr(:, :, k), (k - 1) * 0.5, k, false);
end
n = L.N; R = struct('X', L.X(1:n), 'Y', L.Y(1:n), 'OK', L.OK(1:n));
end

function closeIt(a)
try
    if isvalid(a), a.shutdown(); if isvalid(a.Fig), delete(a.Fig); end, end
catch
end
end

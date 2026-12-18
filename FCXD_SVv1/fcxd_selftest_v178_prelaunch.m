function fcxd_selftest_v178_prelaunch(o, chk) %#ok<INUSL>
% SV, December 9, 2026: I added this file (v1.7.8, T45).
% The 5th Flr rig on 2026-12-09 recorded a 15 minute OFT session with "mouse tracked 0%" and a 15 minute EZM with
% 1%, and nothing warned Sam. In the OFT, Min size (3680 mp4 px²) was bigger than the mouse (1400 to 2100 px²).
% In the EZM, the scale was still the FCXD box's, so the mouse measured under PlausAreaCm2 and the tracker could
% never find it again once it lost it. Sam: "thats a HUGE problem".
% trkLookNow looks at one picture with the settings as they are and says which of those is about to happen.
fprintf('\n--- T45: v1.7.8 the tracking check before Launch ---\n');
app = FCXD_SVv1('simulate', 'quiet');
cl = onCleanup(@() closeIt(app));
cam = app.H.cam; L = app.Live;
cam.SimScene = struct('on', true, 'empty', false);      % the synthetic rig: a dark mouse on the floor

% the empty box photo the tracker measures against
bgf = zeros(768, 1024, 12, 'uint8');
for k = 1:12, bgf(:, :, k) = fcxd_live_scene([], struct('seed', k)); end
L.setBackground(bgf);
app.P.trk.pxPerCmCam = 28.8; app.P.trk.calibrated = true;
L.PxPerCm = 28.8; L.Calibrated = true;

% A. settings that work: the mouse is there and big enough
L.setOption('MinArea', 250);
R = app.trkLookNow();
chk('T45 with sensible settings the check passes and finds the mouse', R.ok && R.nCand >= 1 && R.areaPx > 250, ...
    sprintf('ok %d, %d candidates, biggest %.0f px2 (%.1f cm2)', R.ok, R.nCand, R.areaPx, R.areaCm));
mouseCm = R.areaCm; mousePx = R.areaPx;

% B. the OFT failure: Min size bigger than the mouse
L.setOption('MinArea', round(mousePx * 3));
R2 = app.trkLookNow();
chk('T45 Min size bigger than the mouse is caught before launching, not after 15 minutes', ...
    ~R2.ok && contains(R2.title, 'too small for'), R2.title);
chk('T45 it says both sizes, so Sam can see which way to move the slider', ...
    contains(R2.msg, 'Min size') && contains(R2.msg, 'press Auto'), '');
chk('T45 it names the 0% that would otherwise be recorded', contains(R2.msg, '0%'), '');

% C. the EZM failure: tracking would start, but a lost mouse could never be found again
L.setOption('MinArea', 250);
L.PxPerCm = 28.8 * 2.2;                                  % as if the arena's real scale were much smaller
app.P.trk.pxPerCmCam = 28.8 * 2.2;
R3 = app.trkLookNow();
chk('T45 a scale that makes the mouse too small to re-find is caught too', ...
    ~R3.ok && contains(R3.title, 'scale'), R3.title);
chk('T45 it sends him to Calibrate, with the scale it is using', ...
    contains(R3.msg, 'Calibrate') && contains(R3.msg, 'px/cm'), '');
chk('T45 that case is only raised below PlausAreaCm2, not for a healthy mouse', ...
    R3.areaCm < L.PlausAreaCm2 && mouseCm >= L.PlausAreaCm2, ...
    sprintf('%.1f then %.1f cm2, limit %g', mouseCm, R3.areaCm, L.PlausAreaCm2));

% D. an empty box says so, instead of blaming the settings
app.P.trk.pxPerCmCam = 28.8; L.PxPerCm = 28.8;
cam.SimScene = struct('on', true, 'empty', true);
R4 = app.trkLookNow();
chk('T45 an empty box is reported as nothing to track, not as a bad setting', ...
    ~R4.ok && contains(R4.title, 'Nothing to track') && contains(R4.msg, 'empty box photo'), R4.title);

% E. it never touches the live tracker's own state (it runs right before a session)
cam.SimScene = struct('on', true, 'empty', false);
L.reset(); L.step(fcxd_live_scene(20), 0, 1, false);
n0 = L.N; hw0 = L.HwTyp;
app.trkLookNow();
chk('T45 the check is read-only: the tracker keeps its frames and what it has learned', ...
    L.N == n0 && isequaln(L.HwTyp, hw0), sprintf('%d -> %d frames', n0, L.N));

% F. the tracking settings go in the log, with where the value came from. On 2026-12-09 nobody could tell from
% the rig's log what Min size had been, or whether Auto or a hand had set it.
app.P.trk.calibrated = true; app.P.trk.pxPerCmCam = 28.8;
% (the lines are picked out of the log by name, and the log is newest first, so the newest match is hit(1).
% Never read the log's end here: leftover test video jobs log lines of their own in between)
mine = @(pat) string(app.U.log.Value(contains(string(app.U.log.Value), pat)));
app.trkSlider('MinArea', 400);
hit = mine('Tracking setting MinArea');
chk('T45 a tracking setting change is logged, in cm2 and in px, and says it was set by hand', ...
    ~isempty(hit) && contains(hit(1), 'cm') && contains(hit(1), '400') && contains(hit(1), 'by hand'), ...
    strjoin(hit, ' | '));
n1 = numel(app.U.log.Value);
app.trkSlider('MinArea', 400);
chk('T45 setting the same value again does not fill the log', numel(app.U.log.Value) == n1, '');
app.TrkAutoSetting = true; app.trkSlider('MinArea', 420); app.TrkAutoSetting = false;
hit2 = mine('Tracking setting MinArea');
chk('T45 a value Auto set says Auto', ~isempty(hit2) && contains(hit2(1), 'Auto') && contains(hit2(1), '420'), hit2(1));
chk('T45 Max speed and Smoothing are logged in their own units', ...
    contains(app.trkValueText('MaxJump', 114), 'cm/s') && contains(app.trkValueText('SmoothWin', 3), 'frames'), ...
    app.trkValueText('MaxJump', 114));
clear cl
end

function closeIt(a)
try
    if isvalid(a), a.shutdown(); if isvalid(a.Fig), delete(a.Fig); end, end
catch
end
end

function fcxd_selftest_v178_camera(o, chk)
% SV, December 9, 2026: I added this file (v1.7.8, T43).
% The 5th Flr rig, 2026-12-09: Empty box photo died with "Unable to perform assignment because the size of the left
% side is 768-by-1024 and the size of the right side is 0-by-0", while the live picture kept moving. Cause: the live
% timer peeks one frame and then flushdata()s the buffer ~30 times a second, so the photo's own wait for
% FramesAvailable > 0 could lose that race for its whole 2 s and peekdata returned an empty frame.
% Sam also asked for two things after the camera stopped sending pictures twice: "i had to close the app and reopen
% it to get the camera live feed reconnected. this was disruptive because i had to wait a while for the compression
% to finish before closing the app", and "when i unplug the camera and replug the camera with the app open, when i
% hit preview i need it to reconnect".
% NOTE: the real camera paths (peekIdle, restartIdle, getsnapshot) need the rig's PointGrey camera and cannot run
% here. What is checked here is the frame-ownership counting, the guards, and the new button.
fprintf('\n--- T43: v1.7.8 camera frame ownership, Reconnect, Preview reconnect ---\n');

% A. holdLive counts, so a burst holds the live timer once for all of its frames
cam = FcxdCamera(false);                      % not simulated, but never connected: no hardware is touched
cl0 = onCleanup(@() delete(cam));
chk('T43 a new camera holds nothing', cam.LiveHold == 0, sprintf('%d', cam.LiveHold));
h1 = cam.holdLive();
chk('T43 one hold stops the live timer (count 1)', cam.LiveHold == 1 && isempty(cam.LiveTimer), sprintf('%d', cam.LiveHold));
h2 = cam.holdLive();
chk('T43 a nested hold counts, it does not restart the timer (count 2)', cam.LiveHold == 2, sprintf('%d', cam.LiveHold));
clear h2
chk('T43 releasing the inner hold leaves the outer one (count 1)', cam.LiveHold == 1, sprintf('%d', cam.LiveHold));
clear h1
chk('T43 releasing the last hold frees the camera (count 0)', cam.LiveHold == 0, sprintf('%d', cam.LiveHold));

% B. the guards: never take the camera away from a recording
cam.Recording = true;
h3 = cam.holdLive();
chk('T43 while recording nothing holds the camera (the timer writes the video)', isempty(h3) && cam.LiveHold == 0, '');
err = '';
try
    cam.reconnect();
catch e
    err = e.identifier;
end
chk('T43 Reconnect is refused while recording, with a reason', strcmp(err, 'FcxdCamera:recording'), err);
chk('T43 healthy() says nothing while recording (it must not touch the frames)', cam.healthy(), '');
cam.Recording = false;
chk('T43 with no camera object at all, healthy() is false', ~cam.healthy(), '');
clear cl0

% C. a simulated camera is never held and never reconnected
sim = FcxdCamera(true);
cl1 = onCleanup(@() delete(sim));
h4 = sim.holdLive();
chk('T43 a simulated camera is never held', isempty(h4) && sim.LiveHold == 0, '');
sim.reconnect();
chk('T43 Reconnect on a simulated camera does nothing and does not fail', true, '');
chk('T43 a simulated camera is always healthy', sim.healthy(), '');
clear cl1

% D. the button Sam asked for, next to Preview
app = FCXD_SVv1('simulate', 'quiet');
cl = onCleanup(@() closeIt(app));
b = app.U.camReconnect;
chk('T43 the Rig panel has a "Reconnect" button beside Preview', isa(b, 'matlab.ui.control.Button') && ...
    strcmp(b.Text, 'Reconnect') && isequal(b.Parent, app.U.camPreview.Parent), b.Text);
chk('T43 its tooltip says what it is for and that a recording refuses it', contains(b.Tooltip, 'without closing FCXD') && ...
    contains(lower(b.Tooltip), 'recording'), b.Tooltip);
app.camAction('reconnect');          % simulated: must not throw, and must leave the app usable
% (the line is looked for anywhere in the log, not only last: leftover test video jobs log after it)
logged = any(contains(string(app.U.log.Value), 'Camera reconnected'));
chk('T43 pressing Reconnect in simulation is harmless and logged', isvalid(app.Fig) && logged, ...
    strjoin(string(app.U.log.Value(max(1, end - 1):end)), ' | '));
clear cl
end

function closeIt(a)
try
    if isvalid(a), a.shutdown(); if isvalid(a.Fig), delete(a.Fig); end, end
catch
end
end

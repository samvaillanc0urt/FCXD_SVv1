function fcxd_selftest_v179_camlight(o, chk)
% SV, December 10, 2026: I added this file (v1.7.9, T52). Sam's reports from the 5th Flr rig, 2026-12-10:
%  - "this is what happens when i unplug and replug the camera and hit reconnect" (it said the camera package was
%    missing; pressing Reconnect again a minute later worked). Windows had the camera back 1.5 s after the failed
%    Reconnect had started, so it was a matter of waiting
%  - "when i unplug the camera, the green indicator doesnt automatically change to red", "if a live image is not
%    coming through, it should probably be red"
%  - "the ID folders checkbox should go in the empty space here in the bottom right corner"
% NOTE: a real unplug needs the rig's camera and cannot run here. What is checked here is the light's own logic, the
% waiting (with a pretend camera that comes back late), the wording, and the checkbox's place.
fprintf('\n--- T52: v1.7.9 Camera light, Reconnect waits, ID folders ---\n');
root = fullfile(o.dir, 't52'); if ~isfolder(root), mkdir(root); end
green = [0 0.8 0]; red = [0.9 0 0]; grey = [0.6 0.6 0.6];

% A. the light
app = FCXD_SVv1('simulate', 'quiet');
cl = onCleanup(@() closeIt(app));
cam = app.H.cam; lamp = app.U.camLamp;
chk('T52 the camera tells the app when pictures stop', isa(cam.OnLive, 'function_handle'), '');
cam.LiveDeadSec = 0.3;
cam.liveSeen(true);
chk('T52 pictures coming in: green', isequal(lamp.Color, green), mat2str(lamp.Color));
for k = 1:10, cam.liveSeen(false); end
chk('T52 no picture for a moment only: still green', isequal(lamp.Color, green), mat2str(lamp.Color));
cam.liveSeen(true); pause(0.4); cam.liveSeen(false);
chk('T52 one empty tick after MATLAB was busy: still green', isequal(lamp.Color, green), mat2str(lamp.Color));
for k = 1:5, cam.liveSeen(false); end
logged = any(contains(string(app.U.log.Value), 'no picture is coming in'));
chk('T52 no pictures for good (unplugged): red, and the log says what to do', isequal(lamp.Color, red) && logged, mat2str(lamp.Color));
n0 = sum(contains(string(app.U.log.Value), 'no picture is coming in'));
for k = 1:20, cam.liveSeen(false); end
chk('T52 it says so once, not on every tick', sum(contains(string(app.U.log.Value), 'no picture is coming in')) == n0, sprintf('%d', n0));
cam.liveSeen(true);
chk('T52 pictures are back: green by itself', isequal(lamp.Color, green), mat2str(lamp.Color));
cam.IdleLive = true; cam.stopIdle();
chk('T52 the live view is turned off: grey', isequal(lamp.Color, grey), mat2str(lamp.Color));
cam.LiveOk = false; cam.startLiveTimer(); known = cam.LiveOk; cam.stopLiveTimer();
chk('T52 a live view that starts again starts without an answer (so the next picture always sets the light)', isempty(known), '');
chk('T52 the real threshold is 2 s', FcxdCamera(true).LiveDeadSec == 2, '');

% B. the wording
no = MException('imaq:videoinput:noDevices', 'There are no devices installed for the specified ADAPTORNAME. See <a href="matlab:imaqhelp imaqhwinfo">IMAQHWINFO</a>.');
m = FCXD_SVv1.friendlyCamera(no);
chk('T52 a camera that is not there is not called a missing package', contains(m, 'no camera found') && ~contains(m, 'package'), m);
m = FCXD_SVv1.friendlyCamera(MException('a:b', 'Invalid ADAPTORNAME specified. Type ''imaqhwinfo'' for a list of available ADAPTORNAMEs.'));
chk('T52 a really missing package still says so', contains(m, 'camera package is missing'), m);

% C. Reconnect waits for a camera that Windows brings back late (a pretend one: connect() fails twice, then works)
f = fullfile(root, 'FcxdCameraLate.m');
fid = fopen(f, 'w');
fprintf(fid, '%s\n', 'classdef FcxdCameraLate < FcxdCamera', ...
    '    % written by the self-test (T52): a camera that cannot be found the first Late times', ...
    '    properties', '        Tries = 0', '        Late  = 2', '    end', ...
    '    methods', ...
    '        function obj = FcxdCameraLate(), obj@FcxdCamera(false); end', ...
    '        function connect(obj)', ...
    '            if ~isempty(obj.Vid), return; end', ...
    '            obj.Tries = obj.Tries + 1;', ...
    '            if obj.Tries <= obj.Late', ...
    '                error(''imaq:videoinput:noDevices'', ''There are no devices installed for the specified ADAPTORNAME.'');', ...
    '            end', ...
    '            obj.Vid = timer(''Name'', ''T52 pretend camera'');', ...
    '        end', ...
    '    end', 'end');
fclose(fid);
addpath(root); clp = onCleanup(@() rmpath(root));
late = FcxdCameraLate();
t0 = tic; err = '';
try late.reconnect(); catch e, err = e.message; end
chk('T52 Reconnect keeps looking until the camera is back', isempty(err) && late.Tries == 3 && ~isempty(late.Vid), ...
    sprintf('%d tries, %.1f s %s', late.Tries, toc(t0), err));
delete(late);
gone = FcxdCameraLate(); gone.Late = Inf; gone.ReconnectSec = 2;
t0 = tic; err = '';
try gone.reconnect(); catch e, err = e.message; end
s = toc(t0);
chk('T52 a camera that never comes back: it gives up after its time, with the reason', contains(err, 'no devices') && ...
    s >= 2 && s < 6, sprintf('%.1f s, %s', s, err));
delete(gone);
chk('T52 the real wait is 10 s', FcxdCamera(true).ReconnectSec == 10, '');
clear clp

% D. the ID folders checkbox
b = app.U.idFolders; h = app.U.idHint;
chk('T52 ID folders sits right of the Experiment ID hint lines', isequal(b.Parent, h.Parent) && b.Layout.Row == h.Layout.Row && ...
    b.Layout.Column == 3 && isequal(h.Layout.Column, [1 2]), sprintf('row %d, column %d', b.Layout.Row, b.Layout.Column));
b.Value = false; b.ValueChangedFcn(b, []);
off = ~app.idFoldersOn();
b.Value = true; b.ValueChangedFcn(b, []);
chk('T52 and it still switches', off && app.idFoldersOn(), '');
clear cl
end

function closeIt(a)
try
    if isvalid(a), a.shutdown(); if isvalid(a.Fig), delete(a.Fig); end, end
catch
end
end

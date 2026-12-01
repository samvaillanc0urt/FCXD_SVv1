function fcxd_selftest_v172(o, chk)
% SV, November 20, 2026: I added this file (v1.7.2, T33).
% The rig, 2026-11-20 (v1.7.1, R2020b): start-up stopped at "Connecting the control Arduino" with "Figure handle
% 'Visible' value must be 'on'". connectControl opened a progress dialog on the app window while it was still hidden
% behind the start-up window (hidden since v1.6.8). The self-test never got there: its apps are 'quiet' (no dialogs)
% and this PC has no Arduino on the port list. T33 makes the rig's case: the window hidden, dialogs on (Quiet off, NoSave
% stays on, so nothing is saved), a control port in the list. Writes nothing outside o.dir.
fprintf('\n--- T33: v1.7.2 (start-up pop-ups while the app window is hidden) ---\n');

% ----------------------------------------------------------- A. the cause, in this MATLAB
f = uifigure('Visible', 'off');
err = '';
try
    d = uiprogressdlg(f, 'Title', 't', 'Indeterminate', 'on'); close(d);
catch e
    err = e.message;
end
delete(f);
chk('T33 the cause: a dialog on a hidden window errors in R2020b (the rig''s message)', ...
    ~verLessThan('matlab', '9.10') || contains(err, 'Visible'), sprintf('MATLAB %s: %s', version('-release'), err));
if ~o.ui, return; end

% ----------------------------------------------------------- B. the rig's case
app = FCXD_SVv1('simulate', 'quiet');
cl = onCleanup(@() closeApp(app));
app.Fig.Visible = 'off';                 % as at start-up (v1.6.8: built hidden behind the start-up window)
app.Quiet = false;                       % dialogs on, as on the rig (NoSave stays true: nothing is saved)
app.U.ctrlPort.Items = {'COM98'};        % "an Arduino on the port list", as the rig's COM7
app.P.controlPort = 'COM98';
app.P.rewardPort = 'COM97';
app.H.ard = [];
err = '';
try
    app.startupConnect();
catch e
    err = e.message;
end
chk('T33 rig case: start-up connects the control Arduino with the window hidden and dialogs on, no error', ...
    isempty(err) && ~isempty(app.H.ard) && strcmp(app.Fig.Visible, 'off'), err);

% a message at start-up (say: e.g. both Arduinos set to one port, which simulation skips) waits until the window shows
n0 = numel(app.AfterBoot);
err = '';
try
    app.say('T33 test message at start-up.', 'T33');
catch e
    err = e.message;
end
lg = app.U.log.Value;
chk('T33 a message at start-up (say) is logged and waits for the window, no error', ...
    isempty(err) && numel(app.AfterBoot) == n0 + 1 && any(contains(lg, 'T33 test message')), ...
    sprintf('%s | %d waiting', err, numel(app.AfterBoot)));

% pop-up W1 (old code that could not be removed) runs at start-up too
st = struct('folder', fullfile(o.dir, 't33_old', 'FCXD_SVv1 - 1'), 'version', '1.6.7', 'why', 'test');
err = '';
try
    app.warnOldCode(st);
catch e
    err = e.message;
end
chk('T33 the old-code pop-up at start-up waits for the window too, no error', ...
    isempty(err) && numel(app.AfterBoot) == n0 + 2, sprintf('%s | %d waiting', err, numel(app.AfterBoot)));

% the window shows: the waiting pop-ups are shown (none left), nothing errors
err = '';
try
    app.showMainWindow();
catch e
    err = e.message;
end
chk('T33 when the window shows, the waiting pop-ups are shown in order (none left)', ...
    isempty(err) && strcmp(app.Fig.Visible, 'on') && isempty(app.AfterBoot), err);

% with the window shown, Connect (the button) still gets its progress dialog, and no error
err = '';
try
    app.connectControl(true);
catch e
    err = e.message;
end
chk('T33 Connect with the window shown: connects as before (progress dialog allowed), no error', ...
    isempty(err) && ~isempty(app.H.ard), err);

% the start-up window closed before the end: the app window must still be shown
app.Fig.Visible = 'off';
app.Boot = struct('fig', []);
app.bootClose(false);
chk('T33 start-up window closed early: bootClose still shows the app window', strcmp(app.Fig.Visible, 'on'), app.Fig.Visible);
end

function closeApp(app)
try
    app.Quiet = true;                    % never a "really close?" or a settings save from a test
    app.onClose();
catch
end
end

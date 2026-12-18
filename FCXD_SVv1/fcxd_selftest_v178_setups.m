function fcxd_selftest_v178_setups(o, chk) %#ok<INUSL>
% SV, December 9, 2026: I added this file (v1.7.8, T48).
% Sam on the 5th Flr rig, 2026-12-09: "can the scales be based on pixel size instead of cm so that i dont have to
% calibrate every time?" His pick 1B (no answer in 5 min): a saved setup per arena holds the scale, the tracking area,
% the mask and the sliders, and comes back when picked. That day he moved between the FCXD box, an OFT and an EZM.
fprintf('\n--- T48: v1.7.8 saved QuickTrack setups (FCXD box, OFT, EZM) ---\n');
app = FCXD_SVv1('simulate', 'quiet');
cl = onCleanup(@() closeIt(app));
S = app.U.setup; dd = S.setupDD;
chk('T48 the first start has one setup, "FCXD box", in use, with today''s settings', ...
    numel(app.P.trkSetups) == 1 && strcmp(app.P.trkSetup, 'FCXD box') && strcmp(dd.Value, 'FCXD box') && ...
    any(strcmp(dd.Items, FCXD_SVv1.NewSetupItem)), strjoin(dd.Items, ', '));
box = struct('px', app.P.trk.pxPerCmCam, 'min', app.P.trk.MinArea);

% a new setup for the EZM: calibrate it, draw its area, set its Min size
app.trkSetupNew('EZM');
app.P.trk.pxPerCmCam = 16.2; app.P.trk.calibrated = true; app.Live.PxPerCm = 16.2;
app.trkSlider('MinArea', 210);
app.P.trk.area = [100 100; 900 100; 900 700; 100 700];
ex = false(768, 1024); ex(10:40, 10:40) = true; app.P.trkExclude = sparse(ex);
app.saveSettings();                                   % what keeps the setup in use up to date
chk('T48 a new setup is in the list and in use', strcmp(app.P.trkSetup, 'EZM') && any(strcmp(dd.Items, 'EZM')), '');
E = app.P.trkSetups(strcmp({app.P.trkSetups.name}, 'EZM'));
chk('T48 the EZM keeps its own scale, Min size, area and mask', E.trk.pxPerCmCam == 16.2 && E.trk.MinArea == 210 && ...
    size(E.trk.area, 1) == 4 && nnz(E.exclude) == 31 * 31, sprintf('%g px/cm, %g px2', E.trk.pxPerCmCam, E.trk.MinArea));

% back to the FCXD box: everything comes back, nothing of the EZM's stays
app.trkSetupPick('FCXD box');
chk('T48 picking "FCXD box" brings its scale and Min size back', app.P.trk.pxPerCmCam == box.px && ...
    app.Live.PxPerCm == box.px && app.P.trk.MinArea == box.min && app.Live.O.MinArea == box.min, ...
    sprintf('%g px/cm, %g px2', app.P.trk.pxPerCmCam, app.P.trk.MinArea));
chk('T48 ... and its own area and mask (none), not the EZM''s', size(app.P.trk.area, 1) < 3 && nnz(app.P.trkExclude) == 0, '');
chk('T48 the dropdown and the log say which setup is in use', strcmp(dd.Value, 'FCXD box') && ...
    any(contains(string(app.U.log.Value), 'QuickTrack setup "FCXD box"')), dd.Value);

% and to the EZM again: exactly as it was left
app.trkSetupPick('EZM');
chk('T48 picking "EZM" again brings back exactly what was set for it', app.Live.PxPerCm == 16.2 && ...
    app.Live.O.MinArea == 210 && size(app.P.trk.area, 1) == 4 && nnz(app.P.trkExclude) == 31 * 31, '');
chk('T48 no recalibrating: the scale came back with the setup', app.P.trk.calibrated, '');

% "New setup..." with no name does nothing; a name already used is refused
app.trkSetupPick(FCXD_SVv1.NewSetupItem);
chk('T48 "New setup..." with no name changes nothing', strcmp(app.P.trkSetup, 'EZM') && numel(app.P.trkSetups) == 2, '');
n = numel(app.P.trkSetups); app.trkSetupNew('EZM');
chk('T48 a setup name can''t be used twice', numel(app.P.trkSetups) == n, '');
chk('T48 setups are a lab setting, never part of a protocol preset', ...
    ~isfield(FCXD_SVv1.protocolOf(app.P), 'trkSetups') && ~isfield(FCXD_SVv1.protocolOf(app.P), 'trkSetup'), '');
app.Running = true; app.trkSetupPick('FCXD box'); app.Running = false;
chk('T48 the setup can''t be switched during a session', strcmp(app.P.trkSetup, 'EZM'), app.P.trkSetup);
clear cl
end

function closeIt(a)
try
    if isvalid(a), a.shutdown(); if isvalid(a.Fig), delete(a.Fig); end, end
catch
end
end

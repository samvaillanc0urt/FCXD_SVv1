function fcxd_selftest_v178_roi_calib(o, chk) %#ok<INUSL>
% SV, December 9, 2026: I added this file (v1.7.8, T44). Two things Sam hit on the 5th Flr rig on 2026-12-09.
% 1. "when i delete a ROI in run, it needs to get removed from the screen". The ROI's own shape went, but the
%    crisp live view draws the ROIs into the picture itself, and that copy kept the deleted ROI.
% 2. "thats not goigng to work bc you can see i laid a ruler down on the upper left feed, but the main feed that
%    i draw on doesnt have it". Calibrate drew on the empty-box photo, taken before the ruler was put there.
fprintf('\n--- T44: v1.7.8 deleted ROI leaves the screen, Calibrate on a fresh picture ---\n');
app = FCXD_SVv1('simulate', 'quiet');
cl = onCleanup(@() closeIt(app));
cam = app.H.cam;

% A. a deleted ROI is gone from the crisp view as well as from the list
for k = numel(app.Rois):-1:1, if isvalid(app.Rois(k).h), delete(app.Rois(k).h); end, end
app.Rois = app.Rois([]);
app.roiMake('platform', 'rectangle', [300 300 200 150], false);
app.roiMake('center', 'rectangle', [600 300 120 120], false);
app.liveFast(true);
n0 = numel(cam.Overlay.labels);
chk('T44 two ROIs are drawn into the crisp view', n0 == 2, sprintf('%d labels', n0));
app.roiDeleteNamed('center');
O = cam.Overlay;
left = numel(app.Rois);
nlab = 0; if ~isempty(O) && isfield(O, 'labels'), nlab = numel(O.labels); end
chk('T44 deleting an ROI takes it off the screen too, not only out of the list', left == 1 && nlab == 1, ...
    sprintf('%d ROIs, %d drawn', left, nlab));
chk('T44 the ROI left is the one not deleted', strcmp(app.Rois(1).name, 'platform'), app.Rois(1).name);
chk('T44 the ROIs need confirming again after a delete', ~app.RoiConfirmed, '');
app.roiDeleteNamed('platform');
O2 = cam.Overlay;
chk('T44 deleting the last ROI clears the drawing completely', isempty(app.Rois) && ...
    (isempty(O2) || isempty(O2.idx)), '');

% B. Calibrate takes its own fresh picture, so a ruler laid in the box can be seen
app.TrkPhoto = struct('img', repmat(uint8(7), 768, 1024), 'when', now);   % an old empty-box photo
app.setTool('calib');
chk('T44 pressing Calibrate takes a picture there and then', ~isempty(app.CalibFrame), '');
chk('T44 that picture is the camera''s, not the stored empty-box photo', ...
    ~isequal(app.CalibFrame(:, :, 1), app.TrkPhoto.img(:, :, 1)), '');
app.drawPhoto();
shown = app.U.setup.resImg.CData;
chk('T44 the big view Sam drags on shows that fresh picture', isequal(shown, app.CalibFrame(:, :, 1)), '');
app.setupCaption([NaN NaN], false);
chk('T44 the caption says it was taken just now, so he knows the ruler is in it', ...
    contains(app.U.setup.cap.Text, 'just now'), app.U.setup.cap.Text);
app.setTool('view');
chk('T44 leaving Calibrate drops the fresh picture again', isempty(app.CalibFrame), '');
app.setTool('brush'); app.drawPhoto();
chk('T44 the other tools still draw on the empty-box photo', ...
    isequal(app.U.setup.resImg.CData, app.TrkPhoto.img(:, :, 1)), '');

% C. the button says any known length, not only the 7 cm platform
b = app.U.setup.calib;
chk('T44 the Calibrate button no longer names only the 7 cm platform', ...
    contains(b.Text, 'known length') && contains(b.Tooltip, 'ruler'), b.Text);
clear cl
end

function closeIt(a)
try
    if isvalid(a), a.shutdown(); if isvalid(a.Fig), delete(a.Fig); end, end
catch
end
end

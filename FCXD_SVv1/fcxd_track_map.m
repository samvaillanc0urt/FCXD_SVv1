function fcxd_track_map(path, L, ph, rois, Rd, id, pretend, cleanPath)
%FCXD_TRACK_MAP  A session's track + freezing map (quicktrack\<video>_track_freezing_map.png).
%   fcxd_track_map(path, L, ph, rois, Rd, id, pretend, cleanPath)
%     L        FcxdLiveTracker with the session's track
%     ph       the empty-box photo (camera px; [] = grey)
%     rois     struct array: name, v (N x 2 outline, camera px), col (0-255 RGB)
%     Rd       L.readouts(...) of the session
%     id       the Experiment ID (on the pill)
%     pretend  true = Retrieval: "shocks avoided" counted without real shocks
%     cleanPath (optional) the same map without the ID + numbers pill, for the video job's info bars
%
%   PVFP freezing-map style (picture at 40% over white, MidBack coloured blue -> red from start to end, black squares =
%   freezing) in the app's look: ROI outlines in their colours with small labels, a dark pill with the ID and the
%   session's numbers on top, the legend at the bottom. Camera px.
%
% SV, November 20, 2026: I added this file.
%   (v1.7.1) The body of FCXD_SVv1.saveTrackMap (v1.6.4-v1.6.9), moved here unchanged so the app and the re-track
%   worker (fcxd_retrack_session, Sam: "re-runs videos through quicktrack and the ROIs that have already been
%   recorded") draw the same map. The app's saveTrackMap now collects its inputs and calls this.
if nargin < 8, cleanPath = ''; end
C = fcxd_palette();
if isempty(ph), ph = uint8(128 * ones(L.CamSize(2), L.CamSize(1))); end
ph = ph(:, :, 1);
if ~isequal(size(ph), [L.CamSize(2) L.CamSize(1)]), ph = imresize(ph, [L.CamSize(2) L.CamSize(1)]); end
dots = L.ShowDots; L.ShowDots = false;
rgb = L.decorate(repmat(ph, 1, 1, 3), true, false);
L.ShowDots = dots;
% (v1.6.8) all outlines first (3 px, no edge), then all labels, so nothing covers a label; a label with no room above
% its ROI goes just inside it
for k = 1:numel(rois)
    v = rois(k).v;
    if isempty(v), continue; end
    rgb = FcxdLiveTracker.polyline(rgb, v([1:end 1], :) - 1, rois(k).col, 3, Inf);
end
% SV, November 26, 2026: I added
% (v1.7.4, Sam's pick A: when the tracking check finds many long straight lines ending in one spot, that spot is
% circled in red, 2.5 cm around it; FcxdLiveTracker.trackCheck, camera px)
try
    if isprop(L, 'Check') && isfield(L.Check, 'spotFlag') && L.Check.spotFlag && all(isfinite(L.Check.spot))
        th = linspace(0, 2 * pi, 73)'; rr = 2.5 * L.PxPerCm;
        rgb = FcxdLiveTracker.polyline(rgb, [L.Check.spot(1) + rr * cos(th), L.Check.spot(2) + rr * sin(th)] - 1, ...
            [230 40 40], 4, Inf);
    end
catch
end
%
for k = 1:numel(rois)
    v = rois(k).v;
    if isempty(v), continue; end
    col = rois(k).col;
    try
        [lr, la] = fcxd_overlay_pill(struct('text', upper(rois(k).name), 'color', col, 'size', 9), 20);
        lx = max(1, round(min(v(:, 1)))); ly = round(min(v(:, 2))) - size(lr, 1) - 5;
        if ly < 2, lx = lx + 6; ly = max(1, round(min(v(:, 2)))) + 6; end
        lx = min(lx, size(rgb, 2) - size(lr, 2));
        rgb = FcxdCamera.blendLabel(rgb, struct('rgb', lr, 'a', la), max(1, lx), ly);
    catch
    end
end
dot = [' ' char(183) ' '];
parts = {id, sprintf('track %.0f cm', Rd.trackCm), sprintf('freezing %.0f%%', Rd.frzPct)};
for k = 1:numel(Rd.roi)
    if ~FCXD_SVv1.PortNumbers && strcmpi(Rd.roi(k).name, 'port')
        parts{end + 1} = 'port: under construction'; %#ok<AGROW>
    else
        parts{end + 1} = sprintf('%s %.0f%%', Rd.roi(k).name, Rd.roi(k).pct); %#ok<AGROW>
    end
end
if Rd.shock.done > 0
    sx = ''; if pretend, sx = ' (no real shocks)'; end
    parts{end + 1} = sprintf('shocks avoided %d/%d%s', Rd.shock.avoided, Rd.shock.done - Rd.shock.unknown, sx);
end
it = struct('text', {'FREEZING', 'START', 'END'}, 'color', {C.muted, C.muted, C.muted}, ...
    'swatch', {'square', '', 'jet'}, 'swatchColor', {[0 0 0], [], []}, 'size', {9, 9, 9});
[gr, ga] = fcxd_overlay_pill(it, 24);
rgb = FcxdCamera.blendLabel(rgb, struct('rgb', gr, 'a', ga), 13, size(rgb, 1) - 12 - size(gr, 1));
if ~isempty(cleanPath)
    try
        if ~isfolder(fileparts(cleanPath)), mkdir(fileparts(cleanPath)); end
        imwrite(rgb, cleanPath);
    catch
    end
end
[hr, ha] = fcxd_overlay_pill(struct('text', strjoin(parts, dot), 'color', C.text, 'size', 10), 26);
rgb = FcxdCamera.blendLabel(rgb, struct('rgb', hr, 'a', ha), 13, 13);
imwrite(rgb, path);
end

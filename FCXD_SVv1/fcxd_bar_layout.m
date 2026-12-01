function L = fcxd_bar_layout()
%FCXD_BAR_LAYOUT  The timeline's geometry, ONE place for the live bar (FcxdLiveBar) and the video's top bar
%   (fcxd_build_encode_job, sleek "A2"; the QuickTrack map copies the video's bars). In the bar's own px: the
%   640-wide box the live bar draws in = the video's px.
%
%   v1.6.9, Sam (2026-11-19): "take the og timeline, put poke and pump on top of the timeline, and in the same style
%   do ROI and freezing below the timeline. include the color coded labels"; "add a label to the og timeline called
%   events"; keep "the shock event ... slightly larger than the tone bar"; "make the labels smaller" (picked 5 px on
%   the live bar on screen = 2.5 bar px; "5 px on the video"); "i always want them to match" (live viewer and video).
%   Mock-up: Graphics\Explainers - FCXD QuickTrack\v169_timeline_rows_above_below.png.
%
%   Rows, top to bottom (y in bar px, [top bottom]):
%     PUMP ticks [2 6] | POKE ticks [8 12] | the timeline: track YC +-2, tones YC +-4, shocks YC +-5 (YC 18) |
%     PLAT / REW marks [24 28] | FREEZING marks [30 34]
%   Labels right-aligned at x = labelR, the timeline from X0 to the box's width - 16.
%   dy = how much lower the pills and read-outs sit than in v1.6.8 when the ROI / freezing rows are there.
%
% SV, November 19, 2026: I added this file.
L.X0     = 46;            % the timeline's start (v1.6.8: 16); the labels sit left of it
L.labelR = 42;            % the labels' right edge
L.YC     = 18;            % the timeline's centre line (v1.6.8: 14)
L.trackH = 4;
L.toneH  = 8;             % tones stand 2 px out of the track each side
L.shockH = 10;            % the shock 1 px more each side than the tone (Sam: "i like that")
L.pumpY  = [2 6];
L.pokeY  = [8 12];
L.roiY   = [24 28];
L.frzY   = [30 34];
L.playTop = 1;            % the playhead's top; its bottom = the last row's bottom + 1
L.dy     = 12;            % pills and read-outs this much lower with the ROI / freezing rows (bar 80 -> 92 live, 76 -> 88 video)
% (live: Sam's 5-px pick was drawn by the mock-up's renderer; MATLAB draws 3.75 pt (= 2.5 bar px at ~2 screen px per
% bar px) as smudges and 5 pt as wide as the mock-up's 5-px labels, checked in dev\v169_mockups\
% shot_label_sizes_matlab.m. So 3.4 bar px (5 pt at 2 screen px per bar px), never under 4.5 pt)
% SV, November 20, 2026: I changed
% L.labelLive  = 3.4;       % label font, bar px (live: points = bar px * screen px per bar px * 0.75, at least labelMinPt)
% to this:  (v1.7.1, Sam: "we can make the labels in the left side a bit bigger"; pick A of
% Graphics\Explainers - FCXD QuickTrack\v171_labels_and_tone_drain_options.png, the live bar's labels as big as there.
% Matched by measuring, not by the sheet's numbers: "FREEZING" is 45 screen px wide in pick A; MATLAB draws it 22 px wide
% at 3.4 and 33 px at 5, so 6.8 (~10 pt at 2 screen px per bar px). The same look as the video's 5-px labels watched
% at 2x, so live and video match again. dev\v171_mockups, probe D:\FCXD_SVv1_selftest\v171\probe_pill.m)
L.labelLive  = 6.8;       % label font, bar px (live: points = bar px * screen px per bar px * 0.75, at least labelMinPt)
%
L.labelMinPt = 4.5;
L.labelVideo = 5;         % label font, video px
L.labelFont  = 'Segoe UI Semibold';
L.videoTopH  = 76 + L.dy; % the video's sleek top bar (v1.6.8: 76), always this tall, rows or not: everything that
                          % finds the picture in a new .mp4 (rois, the live track, QuickTrack) counts on one height
L.rowCentre = struct('pump', mean(L.pumpY), 'poke', mean(L.pokeY), 'events', L.YC, ...
    'roi', mean(L.roiY), 'frz', mean(L.frzY));
end

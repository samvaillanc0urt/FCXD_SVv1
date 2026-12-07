function [speed, frz] = freeze_rule(t, xy, ok, pxPerCm)
% FPLOT.FREEZE_RULE  QuickTrack's live speed and freezing, worked out after the fact for any track (e.g. DeepLabCut).
%
%   [speed, frz] = fplot.freeze_rule(t, xy, ok, pxPerCm)
%     t   (n x 1) s, one row per tracked frame, rising
%     xy  (n x 2) the Mid-Back point in mp4 pixels (NaN where not tracked)
%     ok  (n x 1) logical, the point is trusted
%     speed (n x 1) cm/s, NaN where not worked out;  frz (n x 1) logical
%
% The same rule, step for step, as FCXD_SVv1's FcxdLiveTracker (v1.7.x), so DLC tracks and QuickTrack give
% comparable freezing (Sam's pick, 2026-12-05: DLC as a stand-in for QuickTrack):
%   speed of row n = the distance from the last row at least 0.25 s earlier (among the 40 rows before n) / that time
%     / px per cm, when both rows are trusted (PMA_Analysis's 13-frame smoothing, as QuickTrack does it live)
%   candidate = speed < 0.52 cm/s; a row is "on" when >= 10 of the last 32 rows are candidates;
%   an "on" run is freezing once it has lasted >= 0.9 s, from its first row on
%
% SV, December 5, 2026: I added this file (FCXD_Plot_SVv1.2.0).

frzThr = 0.52; frzMinDur = 0.9; frzWin = 32; frzCount = 10; fps = 49.972;   % FcxdLiveTracker's values
t = double(t(:)); ok = logical(ok(:));
x = double(xy(:, 1)); y = double(xy(:, 2));
n = numel(t);
speed = nan(n, 1);
frz = false(n, 1);
cand = false(n, 1);
prevOn = false; runStart = 1; marked = 0;
for i = 1:n
    if i > 1 && ok(i)
        a = max(1, i - 40);
        k = find(t(a:i - 1) <= t(i) - 0.25, 1, 'last');
        if isempty(k), k = 1; end
        k = a + k - 1;
        if ok(k)
            dtt = max(t(i) - t(k), 1 / fps);
            speed(i) = hypot(x(i) - x(k), y(i) - y(k)) / dtt / pxPerCm;
        end
    end
    cand(i) = ~isnan(speed(i)) && speed(i) < frzThr;
    on = sum(cand(max(1, i - frzWin + 1):i)) >= frzCount;
    if on
        if ~prevOn, runStart = i; end
        if t(i) - t(runStart) >= frzMinDur
            frz(max(runStart, marked + 1):i) = true;
            marked = i;
        end
    end
    prevOn = on;
end
end

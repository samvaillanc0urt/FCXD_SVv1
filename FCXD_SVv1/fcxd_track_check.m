function R = fcxd_track_check(fr, x, y, ok, t, pxPerCm, smoothWin, o)
%FCXD_TRACK_CHECK  The tracking check after a session or a re-track: long straight lines and where they end (v1.7.4).
%   R = fcxd_track_check(fr, x, y, ok, t, pxPerCm, smoothWin)
%   R = fcxd_track_check(..., o)    o: lineCm (4), perMinFlag (0.5), noPosFlag (2, %), spotCm (2), spotShareFlag (0.2),
%                                   raw (n x 2, the tracker's raw centre; without it the old smoothing is undone)
%     fr, x, y, ok, t  the saved track, one row per tracked frame (x, y = the smoothed centre, any px; t in s)
%     pxPerCm          px per cm in the same px; smoothWin = the Smoothing slider (frames)
%   R: lines (all long lines), flips, gapLines, perMin, noPosPct, spot [x y] (same px as x, y), spotEnds, spotShare,
%      flagged (true = check this session), spotFlag (flagged and >= spotShareFlag of the line ends at the spot: the map
%      circles it), text (one line for the log and the session's row)
%
%   Sam (2026-11-25/26): "anytime there are straight lines that show up in the track, this is cause for concern"; "anytime
%   you have a lot of straightlines that terminate in the same area, more than likely there is a tracking bug in that
%   area"; and he wants QuickTrack to catch it by itself next time (pick A of the mock-ups, 2026-11-26).
%   Two kinds of straight line on the map (it joins tracked points less than 1 s apart):
%     flips     the tracker's raw centre moved more than lineCm in one frame (faster than a mouse). FcxdLiveTracker
%               smooths the centre with the last smoothWin-1 SMOOTHED positions, which spreads a switch over ~10 frames
%               so no single smoothed step is long; the raw centre is recovered as (k+1) x X(n) - the k smoothed values
%               before it (k = how many of the last smoothWin-1 frames had a position)
%     gapLines  a loss of under 1 s after which the track came back more than lineCm away
%   The spot = the spotCm circle that the most line ends fall in. Thresholds from Fib.PMA (45 sessions, 2026-11-26):
%   clean sessions had 0-9 long lines in 22 min (<= 0.42 a minute); the badly tracked ones 0.5-5 a minute, most of them
%   ending at one spot (a lit wall inside the tracking area, a mouse split into pieces by glare).
%
% SV, November 26, 2026: I added this file (Cajal).
if nargin < 8 || isempty(o), o = struct(); end
def = struct('lineCm', 4, 'perMinFlag', 0.5, 'noPosFlag', 2, 'spotCm', 2, 'spotShareFlag', 0.2);
for f = fieldnames(def)', if ~isfield(o, f{1}), o.(f{1}) = def.(f{1}); end, end
oSet = rmfield(o, intersect(fieldnames(o), {'raw'}));   % the settings kept in R, without the raw track
fr = double(fr(:)); x = double(x(:)); y = double(y(:)); ok = logical(ok(:)); t = double(t(:));
n = numel(x);
R = struct('lines', 0, 'flips', 0, 'gapLines', 0, 'perMin', 0, 'noPosPct', 0, 'spot', [NaN NaN], 'spotEnds', 0, ...
    'spotShare', 0, 'flagged', false, 'spotFlag', false, 'text', '', 'settings', oSet);
if n < 2 || ~(pxPerCm > 0), R.text = 'Tracking check not done (no track)'; return; end
if isempty(smoothWin) || ~(smoothWin >= 1), smoothWin = 1; end
ok = ok & isfinite(x) & isfinite(y);
% raw centre: o.raw (n x 2) when the tracker kept it (v1.7.4 tracks), else the old smoothing undone (tracks made before
% the smoothing fix of 2026-11-26 averaged the SMOOTHED positions; that is what this undoes)
if isfield(o, 'raw') && size(o.raw, 1) == n
    raw = double(o.raw); raw(~ok, :) = NaN;
else
    raw = nan(n, 2);
    for k = find(ok)'
        i0 = max(1, k - smoothWin + 1);
        pk = (i0:k - 1)'; pk = pk(ok(pk));
        raw(k, :) = (numel(pk) + 1) * [x(k) y(k)] - [sum(x(pk)) sum(y(pk))];
    end
end
d1 = hypot(diff(raw(:, 1)), diff(raw(:, 2))) / pxPerCm;
consec = diff(fr) == 1;
jf = find(d1 > o.lineCm & consec);
E = [raw(jf, :); raw(jf + 1, :)];
% lines drawn across a short loss
iok = find(ok);
jg = [];
if numel(iok) > 1
    a = iok(1:end - 1); b = iok(2:end);
    dt = t(b) - t(a);
    dd = hypot(x(b) - x(a), y(b) - y(a)) / pxPerCm;
    g = (b - a) > 1 & dt < 1 & dd > o.lineCm;
    jg = [a(g) b(g)];
    E = [E; x(jg(:, 1)) y(jg(:, 1)); x(jg(:, 2)) y(jg(:, 2))];
end
R.flips = numel(jf); R.gapLines = size(jg, 1); R.lines = R.flips + R.gapLines;
mins = max(t(end) - t(1), 1) / 60;
R.perMin = R.lines / mins;
R.noPosPct = 100 * (1 - mean(ok));
if ~isempty(E)
    best = 0;
    for k = 1:size(E, 1)
        c = nnz(hypot(E(:, 1) - E(k, 1), E(:, 2) - E(k, 2)) < o.spotCm * pxPerCm);
        if c > best, best = c; R.spot = E(k, :); end
    end
    R.spotEnds = best; R.spotShare = best / size(E, 1);
end
manyLines = R.perMin > o.perMinFlag;
R.flagged = manyLines || R.noPosPct > o.noPosFlag;
R.spotFlag = R.flagged && manyLines && R.spotShare >= o.spotShareFlag;   % the map gets the spot circled
lw = 'long lines'; if R.lines == 1, lw = 'long line'; end
if ~R.flagged
    R.text = sprintf('Tracking OK (%d %s in %.0f min)', R.lines, lw, mins);
elseif manyLines && R.spotShare >= o.spotShareFlag
    R.text = sprintf('Check the tracking. %d long lines (%.1f a minute), %d of their ends in one spot (circled on the map), likely a tracking bug there', ...
        R.lines, R.perMin, R.spotEnds);
elseif manyLines
    R.text = sprintf('Check the tracking. %d long lines (%.1f a minute), look at the map', R.lines, R.perMin);
else
    R.text = sprintf('Check the tracking. No position in %.0f%% of the frames, look at the map', R.noPosPct);
end
end

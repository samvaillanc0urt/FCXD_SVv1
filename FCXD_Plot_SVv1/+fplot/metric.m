function v = metric(id, S, f0, f1, zone)
% FPLOT.METRIC  One behaviour number for one run, one window and one zone.
%
%   v = fplot.metric(id, S, f0, f1)          whole box
%   v = fplot.metric(id, S, f0, f1, zone)    zone = 'platform', 'reward', ... (a name in S.zones), or ''
%
% Rows are tracked frames, each weighted by how many video frames it stands for (S.w), so frames the
% live tracker skipped count as the last tracked state. Per-tone freezing then matches the Run tab's live
% tile within 0.4 points on average (worst 3; dev\check_engine.m).
%
% id               unit   meaning (prototype set; BK's list still to fold in)
%   'freezing'       %    time freezing, % of the window. With a zone: freezing rate WHILE in the zone,
%                         % of the time in the zone (BK's Tone_Platform_FreezingRate; NaN if never there)
%   'freezing_where' %    share of the window's freezing that happened in the zone (BK's
%                         Tone_Freeze_Platform_PctOfFreezing; NaN if no freezing; needs a zone)
%   'on_at_start'    %    100 if in the zone on the window's first frame, else 0 (a bin's mean = % of tones;
%                         BK's OnPlatformAtToneStart, raw zone)
%   'bouts'          #    freezing bouts that START in the window (with a zone: starting in the zone)
%   'bout_length'    s    mean length of those bouts (a bout running past the window counts whole)
%   'first_freeze'   s    from the window's start to the first freezing frame (NaN = none)
%   'zone_time'      %    time in the zone, % of the window (needs a zone)
%   'reward_pref'    %    zone_time in the reward zone minus zone_time on the platform (-100 to 100; zone ignored;
%                         SV, December 5, 2026: I added). 'reward_tone_iti' is per tone, across two windows: fplot.per_tone
%   'zone_entries'   #    visits to the zone that start in the window; in or out for at least 1 s to count
%                         (the Run tab's rule since v1.6.8; needs a zone)
%   'zone_latency'   s    from the window's start to the first frame in the zone (0 = already there)
%   'speed'          cm/s mean speed where the mouse was found; with a zone: while in it
%   'distance'       m    track length, the Run tab's rule (FcxdLiveTracker.pathCum): a step counts once the
%                         mouse is > 0.5 cm from the last counted point; lost or a jump > MaxJump = start afresh
%   'bouts_rate', 'zone_entries_rate', 'pokes_rate', 'rewards_rate'   #/min   the count / the window's minutes
%                         (SV, November 29, 2026: I added; a bin is weighted by minutes, fplot.per_tone)
%
% See also fplot.metric_list (names and units for the menu).

if nargin < 5, zone = ''; end
% SV, December 8, 2026: I added (core 1.7.8's shock review, Sam: "i need to be able to have accurate shocks avoided
% counts". Where he called the window's shock avoided or shocked from its video, his call wins, even when the track
% has nothing there. Shocks he didn't change keep the verdict worked out below)
if strcmpi(id, 'shocks_avoided')
    v = reviewedShock(S, f0, f1);
    if ~isnan(v), return; end
end
%
sel = S.frame >= f0 & S.frame <= f1;
idx = find(sel);
if isempty(idx)
    v = NaN;           % nothing tracked in this window
    return;
end
w = S.w(sel);
fps = S.fps;
if ~isfinite(fps) || fps <= 0, fps = 49.97; end
inz = true(numel(idx), 1);
j = [];
if ~isempty(zone)
    j = find(strcmpi(S.zones, zone), 1);
    if isempty(j), v = NaN; return; end
    inz = S.inZone(idx, j);
end
switch lower(id)
    case 'freezing'
        % whole box: % of the window; zone: % of the time in the zone (BK 5.5 freezing rate)
        v = 100 * wmean(S.frz(idx(inz)), w(inz));

    case 'freezing_where'
        if isempty(j), v = NaN; return; end
        f = S.frz(idx);
        if ~any(f), v = NaN; return; end
        v = 100 * sum(w(f & inz)) / sum(w(f));

    case 'on_at_start'
        if isempty(j), v = NaN; return; end
        % the last tracked row at or before the window's first frame (the state the mouse was in)
        r = find(S.frame <= f0, 1, 'last');
        if isempty(r), r = idx(1); end
        v = 100 * double(S.inZone(r, j));

    case {'bouts', 'bout_length'}
        [st, en] = runs(S.frz);                    % bouts over the whole session, row indices
        keep = st >= idx(1) & st <= idx(end);      % starting inside the window
        if ~isempty(j), keep = keep & S.inZone(st, j); end
        st = st(keep); en = en(keep);
        if strcmpi(id, 'bouts')
            v = numel(st);
        elseif isempty(st)
            v = NaN;
        else
            lenFrames = S.frame(en) + S.w(en) - S.frame(st);
            v = mean(lenFrames) / fps;
        end

    case 'first_freeze'
        k = find(S.frz(idx) & inz, 1);
        if isempty(k), v = NaN; else, v = (S.frame(idx(k)) - f0) / fps; end

    case 'zone_time'
        if isempty(j), v = NaN; return; end
        v = 100 * wmean(inz, w);

    % SV, December 5, 2026: I added (Sam's ratio plots; Gongwer et al. 2026 Cell Fig 1K-L and his pma_extractor_SVv12
    % Reward Preference: % of the window in the reward zone minus % on the platform, -100 to 100; the zone asked for is
    % ignored, both are in the number)
    case 'reward_pref'
        v = fplot.metric('zone_time', S, f0, f1, 'reward') - fplot.metric('zone_time', S, f0, f1, 'platform');
    % SV, December 16, 2026: I changed (+ the two items of 2026-12-16 that are made of other behaviors: Avoidance vs
    % reward, two measures on two axes, and Tone vs ITI, both zones, two paired pages in one. Neither is one number)
    % case {'reward_tone_iti', 'platform_vs_reward', 'reward_tone_vs_iti', 'platform_tone_vs_iti', 'platform_tone_iti'}
    case {'reward_tone_iti', 'platform_vs_reward', 'reward_tone_vs_iti', 'platform_tone_vs_iti', ...
            'platform_tone_iti', 'avoid_vs_reward', 'zone_tone_vs_iti'}
        % reward_tone_iti needs a tone AND the ITI after it, not one window: fplot.per_tone works it out. The two paired
        % items are two numbers each, not one (fplot.view_data pair); per_tone gives their difference for the tables
        v = NaN;
    %

    case 'zone_entries'
        % visits that START in the window, with the Run tab's rule since v1.6.8 (Sam): in or out for at least
        % 1 s to count (FcxdLiveTracker.visits, copied below so the add-on runs without the core app)
        if isempty(j), v = NaN; return; end
        s0 = visits(S.inZone(:, j), S.t, 1);
        v = sum(s0 >= idx(1) & s0 <= idx(end));

    case 'zone_latency'
        if isempty(j), v = NaN; return; end
        k = find(inz, 1);
        if isempty(k), v = NaN; else, v = max(0, S.frame(idx(k)) - f0) / fps; end

    case 'shocks_avoided'
        % per tone window: 100 = avoided, 0 = shocked or lost, NaN = not tracked / no platform / no shock.
        % A bin's mean is then the % of its shocks avoided. Rule = the Run tab's (FcxdLiveTracker.shockVerdict,
        % v1.6.4): from 0.5 s before the shock to its end; any tracked frame off the platform = shocked; on the
        % platform but tracking lost > 0.5 s = lost (counts as shocked, Sam 2026-11-13). Retrieval has no
        % shocks: the last 2 s of the tone stand in (as the Run tab counts them from v1.6.9).
        p = find(strcmpi(S.zones, 'platform'), 1);
        % SV, November 26, 2026: I added
        % (FCXD_Plot_SVv1.0.2: the windows from the ts clock in seconds on the track's own times, so every tone uses
        % the same frames as the Run tab, Retr = tone start + cs_dur - us_dur to + cs_dur; see fplot.read_session.
        % Files without ts / cs_dur keep the cue-frame rule below)
        if isfield(S, 'shockSec') && ~isempty(S.shockSec)
            v = verdictSec(S, p, f0, f1);
            return;
        end
        %
        sh = S.shocks;
        % SV, December 9, 2026: I changed
        % if isempty(sh)                                  % Retr: pretend shock = the tone's last 2 s
        % to this (FCXD_Plot_SVv1.5.0: not on a free day tag such as OFT, as in core 1.7.8; fplot.read_session):
        if isempty(sh) && ~(isfield(S, 'noPretend') && S.noPretend)
        %
            sh = [S.tones(:, 2) - round(2 * fps) + 1, S.tones(:, 2)];
        end
        % SV, December 9, 2026: I added (a free day with no shocks has nothing to avoid; sh(:, 1) of a 0 x 0 errors)
        if isempty(sh), v = NaN; return; end
        %
        k = find(sh(:, 1) >= f0 & sh(:, 1) <= f1, 1);
        if isempty(p) || isempty(k), v = NaN; return; end
        on = sh(k, 1); off = sh(k, 2);
        ii = find(S.frame >= on - round(0.5 * fps) & S.frame <= off & S.ok);
        if isempty(ii), v = NaN; return; end
        if ~all(S.inZone(ii, p)), v = 0; return; end
        jj = S.frame(ii(S.frame(ii) >= on));
        if isempty(jj) || max(diff([on; jj; off])) > 0.5 * fps, v = 0; return; end
        v = 100;

    case {'pokes', 'rewards'}
        % from the reward log (fplot.read_session); a zone limits them to times the mouse was in it
        ev = S.(lower(id));
        ev = ev(ev >= f0 & ev <= f1);
        if ~isempty(j) && ~isempty(ev)
            r = arrayfun(@(e) find(S.frame <= e, 1, 'last'), ev, 'UniformOutput', false);
            r = cell2mat(r(~cellfun(@isempty, r)));
            ev = r(S.inZone(r, j));
        end
        v = numel(ev);

    case 'speed'
        sp = S.speed(idx);
        k = S.ok(idx) & inz & isfinite(sp);
        v = wmean(sp(k), w(k));

    case 'distance'
        % the Run tab's rule (FcxdLiveTracker.pathCum, v1.6.4, copied below): a step counts once the point is
        % > 0.5 cm from the last counted point; tracking lost or a jump > MaxJump = start afresh
        if ~isfinite(S.px2cm), v = NaN; return; end
        v = pathLen(S.xy(idx, 1), S.xy(idx, 2), S.ok(idx), S.maxJump, S.minStepCm * S.px2cm) / S.px2cm / 100;

    % SV, November 29, 2026: I added (Sam: "for every metric that is a count, there should also be a rate"): the count
    % over the window's minutes. A bin then adds up counts and minutes (fplot.per_tone's weights, fplot.bin_mean), so
    % a longer window counts for more, the way FCXD_Run's hab_rates.m did it
    case {'bouts_rate', 'zone_entries_rate', 'pokes_rate', 'rewards_rate'}
        v = fplot.metric(erase(lower(id), '_rate'), S, f0, f1, zone) / ((f1 - f0 + 1) / fps / 60);
    %

    otherwise
        error('fplot:metric', 'Unknown metric "%s".', id);
end
end

% SV, November 26, 2026: I added
function v = verdictSec(S, p, f0, f1)
% FcxdLiveTracker.shockVerdict (v1.6.4) on the track's own times S.t, line for line, so the Plot tab and the Run tab
% look at the same frames. The window's shock = the first one whose start (its first tracked row at or after it)
% falls in frames f0..f1. 100 avoided, 0 shocked or lost, NaN = no platform, no shock or nothing tracked.
v = NaN;
if isempty(p), return; end
k = [];
for q = 1:size(S.shockSec, 1)
    r = find(S.t >= S.shockSec(q, 1), 1);
    if ~isempty(r) && S.frame(r) >= f0 && S.frame(r) <= f1, k = q; break; end
end
if isempty(k), return; end
on = S.shockSec(k, 1); off = S.shockSec(k, 2);
ii = find(S.t >= on - 0.5 & S.t <= off & S.ok);
if isempty(ii), return; end
if ~all(S.inZone(ii, p)), v = 0; return; end
jj = S.t(ii(S.t(ii) >= on));
if isempty(jj) || max(diff([on; jj; off])) > 0.5, v = 0; return; end
v = 100;
end
%

% SV, December 8, 2026: I added
function v = reviewedShock(S, f0, f1)
% Sam's call for the first reviewed shock starting in frames f0..f1 (fplot.read_session S.shockReview):
% 100 avoided, 0 shocked, NaN = no review there or he left the computer's verdict
v = NaN;
if ~isfield(S, 'shockReview') || isempty(S.shockReview) || isempty(S.shockReview.onFrame), return; end
R = S.shockReview;
r = find(R.onFrame >= f0 & R.onFrame <= f1, 1);
if isempty(r) || isempty(R.sam{r}), return; end
v = 100 * strcmp(R.sam{r}, 'avoided');
end
%

function m = wmean(x, w)
if isempty(w) || sum(w) == 0, m = NaN; return; end
m = sum(double(x(:)) .* w(:)) / sum(w);
end

function tot = pathLen(x, y, ok, maxJump, minStep)
% Copy of FcxdLiveTracker.pathCum (FCXD_SVv1 v1.6.4+), total only. Same units as x, y.
tot = 0; ax = NaN; ay = NaN; px = NaN; py = NaN;
for i = 1:numel(x)
    if ~ok(i) || isnan(x(i)), ax = NaN; px = NaN; continue; end
    if isnan(ax) || (~isnan(px) && hypot(x(i) - px, y(i) - py) > maxJump)
        ax = x(i); ay = y(i);
    else
        d = hypot(x(i) - ax, y(i) - ay);
        if d > minStep, tot = tot + d; ax = x(i); ay = y(i); end
    end
    px = x(i); py = y(i);
end
end

function s0 = visits(in, t, minSec)
% Copy of FcxdLiveTracker.visits (FCXD_SVv1 v1.6.8): entry rows of the visits in an "in the ROI" series. A stay
% out shorter than minSec doesn't end a visit; a visit shorter than minSec doesn't count.
in = logical(in(:)); t = double(t(:));
if nargin < 3 || isempty(minSec) || minSec <= 0 || isempty(in)
    s0 = find(diff([false; in]) == 1);
    return;
end
d = diff([false; in; false]);
a = find(d == 1); b = find(d == -1) - 1;
if isempty(a), s0 = zeros(0, 1); return; end
newVisit = [true; t(a(2:end)) - t(b(1:end - 1)) >= minSec];
g = cumsum(newVisit);
va = a(newVisit);
vb = accumarray(g, b, [], @max);
s0 = va(t(vb) - t(va) >= minSec);
end

function [st, en] = runs(x)
% first and last row of each run of true values
d = diff([false; x(:); false]);
st = find(d == 1);
en = find(d == -1) - 1;
end

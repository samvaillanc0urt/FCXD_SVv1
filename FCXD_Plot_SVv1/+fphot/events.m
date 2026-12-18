function ev = events(S, id, prm)
% FPHOT.EVENTS  The video frames of one event's sides in one session, Sam's rules.
%
%   ev = fphot.events(S, id, prm)
%   S    one run of fplot.read_session
%   id   an fphot.event_list id ('tone', 'tone_platform', 'tone_shock', 'platform', 'reward_zone', 'reward', 'poke',
%        'freezing')
%   prm  .pre .post (s; events whose trace would run past the session's first or last frame are dropped, as
%        trimEventsToWindow does), .tones (tone numbers, e.g. 1:9), .when ('whole_session', 'whole_tone',
%        'inter_tone_interval', 'pre_tone_baseline', 'tone_pre_shock', 'shock'; events that aren't tones only),
%        .minBout (s, entries and exits only; default 5)
%        .shock (Tone onset only, 2026-12-16: 'all' (default), 'shocked', 'avoided' = the tones with that Shocks
%        avoided verdict)
%   ev   {1 x r} E x 2 video frames per side, in the order of fphot.event_list's rows (column 1 is the event, as
%        getBehaviorEvents returns them)
%
% The rules are getBehaviorEvents (PMA_photometry_complete_SVv1) line for line, on FCXD's own data:
%   - "on the platform" for every video frame = the last tracked frame at or before it (fplot.metric's rule; the
%     live tracker doesn't track every frame), from the zone outlines (fplot.read_session)
%   - entries and exits: bouts in the zone, gaps under 2 s merged, then bouts shorter than minBout dropped
%   - tone on vs off platform: in the zone on the tone's first frame
%   - shocked vs avoided: the Plot tab's Shocks avoided verdict for that tone (fplot.metric 'shocks_avoided', the Run
%     tab's rule on the rig's own shock times), so both views count the same tones. The pipeline's was "off the
%     platform anywhere 28 to 30 s after the tone's start". Tones with no verdict are left out
%     SV, December 8, 2026: I added. Sam's shock review (core 1.7.8) comes through fplot.metric: a shock he called
%     avoided or shocked in the video goes on that side
%
%   - reward given and pokes: FCXD's reward log (fplot.read_session), the pipeline needed a Reward csv
%   - freezing onsets and ends: the live tracker's freezing (fplot.read_session S.frz), as runs of frames
%   - the When filter (epochs) and the Tones filter: getPlatformEpochWindows and subsetTones
%
% SV, December 2, 2026: I added this file (FCXD_Plot_SVv1.1.0, the Photometry view).

if ~isfield(prm, 'tones') || isempty(prm.tones), prm.tones = 1:size(S.tones, 1); end
if ~isfield(prm, 'when') || isempty(prm.when), prm.when = 'whole_session'; end
if ~isfield(prm, 'minBout') || isempty(prm.minBout), prm.minBout = 5; end
fps = S.fps;
if ~isfinite(fps) || fps <= 0, fps = 49.972; end
N = S.nFrames;
cue = double(S.tones);
switch id
    case 'tone'
        t = tonesOnly(cue, prm, N, fps);
        ev = {t};

    case 'tone_platform'
        vec = perFrame(S, zoneCol(S, 'platform'), N);
        t = tonesOnly(cue, prm, N, fps);
        % SV, December 16, 2026: I added (Sam: "for tone onset, i also want to be able to separate tones where the
        % animal eventually gets shocked from tones where animals successfully avoid the shock"; his pick A, the Shock
        % menu = his pipeline's shock-outcome filter. The verdict is Shocked vs avoided's, so both events agree)
        if isfield(prm, 'shock') && ~isempty(prm.shock) && ~strcmp(prm.shock, 'all')
            v = toneVerdicts(S, cue);
            want = 0;
            if strcmp(prm.shock, 'avoided'), want = 100; end
            t = t(ismember(t(:, 1), cue(v == want, 1)), :);
        end
        %
        onP = vec(round(t(:, 1))) ~= 0;
        ev = {t(onP, :), t(~onP, :)};

    case 'tone_shock'
        W = fplot.windows(S);
        W = W(strcmp({W.kind}, 'tone'));
        verdict = NaN(size(cue, 1), 1);
        for k = 1:numel(W)
            verdict(W(k).tone) = fplot.metric('shocks_avoided', S, W(k).f0, W(k).f1);
        end
        nums = prm.tones(prm.tones >= 1 & prm.tones <= size(cue, 1));
        t = [cue(nums, 1), cue(nums, 1)];
        v = verdict(nums);
        keep = trimKeep(t, N, fps, prm);
        ev = {t(keep & v == 0, :), t(keep & v == 100, :)};

    case {'platform', 'reward_zone'}
        z = 'platform';
        if strcmp(id, 'reward_zone'), z = 'reward'; end
        vec = perFrame(S, zoneCol(S, z), N);
        tr = diff([0; vec(:); 0]);
        bouts = [find(tr == 1), find(tr == -1) - 1];
        bouts = mergeClose(bouts, round(2 * fps));
        bouts(bouts(:, 2) - bouts(:, 1) < round(prm.minBout * fps), :) = [];
        a = [bouts(:, 1), bouts(:, 1)];
        b = [bouts(:, 2), bouts(:, 2)];
        ev = {when(a, cue, N, fps, prm), when(b, cue, N, fps, prm)};

    % SV, December 3, 2026: I added (Sam: "plat entry should show the top plot during tone and the bottom plot during
    % iti. and same for reward entry exit"): one side of the visits above, kept twice, by his During tones epoch
    % (whole_tone) and his Between tones epoch (inter_tone_interval)
    case {'platform_entry', 'platform_exit', 'reward_entry', 'reward_exit'}
        visits = 'platform';
        if startsWith(id, 'reward'), visits = 'reward_zone'; end
        side = 1 + endsWith(id, '_exit');
        p1 = prm; p1.when = 'whole_tone';
        p2 = prm; p2.when = 'inter_tone_interval';
        e1 = fphot.events(S, visits, p1);
        e2 = fphot.events(S, visits, p2);
        ev = {e1{side}, e2{side}};
    %

    case {'reward', 'poke'}
        if strcmp(id, 'reward'), f = S.rewards; else, f = S.pokes; end
        f = f(isfinite(f) & f >= 1 & f <= N);
        ev = {when([f(:), f(:)], cue, N, fps, prm)};

    % SV, December 4, 2026: I added (Sam: "on conflict days, reward given can be seperated into tone and iti"): the
    % rewards above, kept twice, by his During tones epoch (whole_tone) and his Between tones epoch (inter_tone_interval)
    % (and the pokes the same way, Sam: "Yes, Poke too")
    case {'reward_given', 'pokes'}
        one = 'reward';
        if strcmp(id, 'pokes'), one = 'poke'; end
        p1 = prm; p1.when = 'whole_tone';
        p2 = prm; p2.when = 'inter_tone_interval';
        e1 = fphot.events(S, one, p1);
        e2 = fphot.events(S, one, p2);
        ev = {e1{1}, e2{1}};
    %

    case 'freezing'
        fz = perFrame(S, S.frz, N);
        tr = diff([0; fz(:); 0]);
        a = find(tr == 1); b = find(tr == -1) - 1;
        ev = {when([a, a], cue, N, fps, prm), when([b, b], cue, N, fps, prm)};

    otherwise
        error('fphot:events', 'Unknown event "%s".', id);
end
end

% -------------------------------------------------------------------------
% SV, December 16, 2026: I added (the Tone onset Shock menu)
function v = toneVerdicts(S, cue)
% each tone's Shocks avoided verdict, as the tone_shock case: 0 shocked, 100 avoided, NaN none (Hab, untracked)
W = fplot.windows(S);
W = W(strcmp({W.kind}, 'tone'));
v = NaN(size(cue, 1), 1);
for k = 1:numel(W)
    v(W(k).tone) = fplot.metric('shocks_avoided', S, W(k).f0, W(k).f1);
end
end
%

function t = tonesOnly(cue, prm, N, fps)
nums = prm.tones(prm.tones >= 1 & prm.tones <= size(cue, 1));
t = [cue(nums, 1), cue(nums, 1)];
t = t(trimKeep(t, N, fps, prm), :);
end

function e = when(e, cue, N, fps, prm)
e = epochFilter(e, cue, N, fps, prm);
e = e(trimKeep(e, N, fps, prm), :);
end

function keep = trimKeep(ev, N, fps, prm)
% trimEventsToWindow
keep = false(size(ev, 1), 1);
if isempty(ev), return; end
c = round(ev(:, 1));
keep = (c - round(prm.pre * fps)) >= 1 & (c + round(prm.post * fps)) <= N;
end

function j = zoneCol(S, name)
j = find(strcmpi(S.zones, name), 1);
if isempty(j)
    error('fphot:events', 'This session has no %s zone (zones: %s).', name, strjoin(S.zones, ', '));
end
j = S.inZone(:, j);
end

function v = perFrame(S, x, N)
% every video frame takes the state of the last tracked frame at or before it (frames before the first tracked
% frame are "not in")
v = false(N, 1);
x = logical(x(:));
f = double(S.frame(:));
w = double(S.w(:));
for r = 1:numel(f)
    if ~x(r), continue; end
    a = max(1, f(r)); b = min(N, f(r) + w(r) - 1);
    if b >= a, v(a:b) = true; end
end
end

function b = mergeClose(b, gapMax)
% mergeCloseBouts
i = 1;
while i < size(b, 1)
    if b(i + 1, 1) - b(i, 2) - 1 < gapMax
        b(i, 2) = b(i + 1, 2); b(i + 1, :) = [];
    else
        i = i + 1;
    end
end
end

function ev = epochFilter(ev, cue, N, fps, prm)
% filterPlatformEventsByEpoch + getPlatformEpochWindows
if isempty(ev) || strcmp(prm.when, 'whole_session'), return; end
switch prm.when
    case 'pre_tone_baseline'
        if isempty(cue), W = [1 N]; else, W = [1 max(1, round(cue(1, 1)) - 1)]; end
    case 'tone_pre_shock'
        t = subsetTones(cue, prm.tones);
        W = [round(t(:, 1)), round(t(:, 1) + 28 * fps) - 1];
    case 'whole_tone'
        t = subsetTones(cue, prm.tones);
        W = round(t(:, 1:2));
    case 'shock'
        t = subsetTones(cue, prm.tones);
        W = [round(t(:, 1) + 28 * fps), round(t(:, 1) + 30 * fps)];
    case 'inter_tone_interval'
        sel = prm.tones(:)';
        sel = sel(sel >= 1 & sel < size(cue, 1));
        W = zeros(numel(sel), 2);
        for k = 1:numel(sel)
            W(k, :) = [round(cue(sel(k), 2)) + 1, round(cue(sel(k) + 1, 1)) - 1];
        end
    otherwise
        error('fphot:events', 'Unknown When "%s".', prm.when);
end
if isempty(W), ev = zeros(0, size(ev, 2)); return; end
W(:, 1) = max(1, W(:, 1)); W(:, 2) = min(N, W(:, 2));
W = W(W(:, 2) >= W(:, 1), :);
if isempty(W), ev = zeros(0, size(ev, 2)); return; end
c = round(ev(:, 1));
keep = any(c >= W(:, 1)' & c <= W(:, 2)', 2);
ev = ev(keep, :);
end

function t = subsetTones(cue, nums)
nums = nums(nums >= 1 & nums <= size(cue, 1));
t = cue(nums, :);
end

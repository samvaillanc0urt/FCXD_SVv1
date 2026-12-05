function V = view_data(E, o)
% FPLOT.VIEW_DATA  Everything one Plot-tab view needs, worked out from an experiment (no drawing).
%
%   V = fplot.view_data(E, o)          E from fplot.load_experiment
%
%   o.id     behaviour id (fplot.metric_list)
%   o.days   day names to show, in order. One day = layout A or B; several ("All days") = layout C
%   o.zone   '' whole box, 'platform', 'reward', or '*' = every zone (layout B)
%   o.bins   'each', 'three' or 'all' (fplot.bins)
%   o.mice   mouse names to include (field missing = every mouse)
%   o.groups groups to include (field missing = every group; '' = no group in the IDs)
%   o.groupColours  containers.Map, group name -> palette colour name (Sam's picks; missing = defaults)
%   o.cache  containers.Map for per-tone values, or [] (key day|id|period|zone)
%   o.progressFcn  @(f, what) called before each panel and day (f = 0-1); it may throw to stop (SV, 2026-11-21)
%
% V fields
%   item            the fplot.metric_list entry
%   days, short     day names; short names for the bar labels (TrainD1 -> TD1)
%   zones           one zone per panel row ('' = whole box); periods {'tone','iti'} ({'tone'} for Shocks avoided)
%   mice, group     one row per mouse shown (union over the days, by group then name); its group ('' = one group)
%   groups, colours groups shown and their colours (Sam's pma_extractor: Control Grey; TMS = UCLA Blue)
%   P(z, p)         panels: .zone, .period, .day{d}.M (mice x bins), .day{d}.labels, .summary (mice x days,
%                   each mouse's mean over the day's tones, i.e. the "all tones" bin)
%   yLim, yTicks    one y axis for every panel and bar (0-100 in 6 ticks for %; else from the data)
%   note            '' or why the zone was changed (a zone-only behaviour asked for the whole box)
%
% Sam, 2026-11-20: all three layouts (A one day, B every split, C across days) are available; the Day menu has
% "All days" for C.
%
% SV, November 20, 2026: I added this file.

L = fplot.metric_list();
k = find(strcmp({L.id}, o.id), 1);
if isempty(k), error('fplot:view', 'Unknown behaviour "%s".', o.id); end
it = L(k);
if ~isfield(o, 'cache'), o.cache = []; end

days = o.days(ismember(o.days, E.days));
runsOf = @(d) E.runs{strcmp(E.days, d)};
% SV, November 29, 2026: I added (FCXD_Run, 2026-11-29: on Fib.PMA "All days" failed for every day with "Dot indexing
% is not supported for variables of this type", because HabD1-3 had no session Plot can read, only old FCXD app
% files. A day with no readable session is left out and the note says so. Notes lists each session and why)
noRuns = cellfun(@(d) isempty(runsOf(d)), days);
leftOut = days(noRuns);
days = days(~noRuns);
if isempty(days)
    error('fplot:noReadable', 'Nothing to plot. No session on %s can be read (Notes says why).', listText(leftOut));
end
%
% SV, December 4, 2026: I added (Sam, 2026-12-04: "when plotting habituation and there are no tones, is is dumb to
% seperate the data by tones and iti. instead, pool tone1-3 and iti1-3 in one plot. to then you can show platform and
% reward ROIs at the same time ... also have a warning banner"). Only Hab days shown, with "Silent tones during
% habituation" ticked: every behavior pools tone k + the ITI after it into one row (period 'pooled'), and a behavior
% that needs a zone shows Platform and Reward as rows when All zones is picked
if ~isfield(o, 'silentHab'), o.silentHab = false; end
% SV, December 5, 2026: I changed
% habOnly = logical(o.silentHab) && all(startsWith(lower(days), 'hab')) && ~strcmp(it.id, 'shocks_avoided');
% to this (Reward, tone - ITI is tone against ITI: pooling them would make it 0, so it keeps its own row):
% (and, the same day, its paired item Reward, tone vs ITI:)
toneIti = any(strcmp(it.id, {'reward_tone_iti', 'reward_tone_vs_iti', 'platform_tone_vs_iti'}));   % (+ the platform's)
habOnly = logical(o.silentHab) && all(startsWith(lower(days), 'hab')) && ~strcmp(it.id, 'shocks_avoided') && ~toneIti;
%
if habOnly && it.needsZone && isempty(o.zone), o.zone = '*'; end
%

% zones present in these days (platform and reward only: the two Sam asked for)
present = {};
for d = 1:numel(days)
    R = runsOf(days{d});
    for i = 1:numel(R), present = [present, lower(R(i).zones)]; end %#ok<AGROW>
end
cand = {'platform', 'reward'};
avail = cand(ismember(cand, present));
note = '';
if strcmp(o.zone, '*')
    zones = [{''}, avail];
    if it.needsZone, zones = avail; end
else
    zones = {o.zone};
    if it.needsZone && isempty(o.zone) && ~isempty(avail)
        zones = avail(1);
        note = sprintf('%s needs a zone: showing the %s.', it.name, avail{1});
    end
end
if isempty(zones), zones = {''}; end
% SV, November 30, 2026: I added (Sam, 2026-11-30: a behavior whose number doesn't depend on a zone is All zones only,
% fplot.metric_list allZonesOnly; whatever zone was asked for)
if it.allZonesOnly, zones = {''}; note = ''; end
%
periods = {'tone', 'iti'};
if strcmp(it.id, 'shocks_avoided'), periods = {'tone'}; end
if toneIti, periods = {'toneiti'}; end   % SV, December 5, 2026: I added (one row, fplot.per_tone; + its paired item)
% SV, November 29, 2026: I added (Sam: habituation tones are set but silent. With "Silent tones during habituation"
% (o.silentHab) a Hab day's % items, (#/min) items and Speed pool tone k + ITI k, the same value in both rows; counts,
% Bout length, Distance and the Time to items stay apart (Sam: "things like bout length (s) that aren't rates
% shouldn't be pooled"). o.habBand = the pooled Hab mean +- SEM as a band behind the other days)
if ~isfield(o, 'silentHab'), o.silentHab = false; end
if ~isfield(o, 'habBand'), o.habBand = false; end
% SV, December 5, 2026: I changed
% pools = ismember(it.unit, {'%', '#/min', 'cm/s'}) && ~strcmp(it.id, 'shocks_avoided');
% to this (Reward, tone - ITI never pools its tone and ITI, above):
pools = ismember(it.unit, {'%', '#/min', 'cm/s'}) && ~strcmp(it.id, 'shocks_avoided') && ~toneIti;   % (+ its paired item)
%
isHab = startsWith(lower(days), 'hab');
habSilent = logical(o.silentHab) & isHab;
%
% SV, December 4, 2026: I added (Hab only, above: one pooled row for every behavior)
if habOnly
    periods = {'pooled'};
    pools = true;
end
%

% rows: every mouse seen on these days, grouped, then by name
mice = {}; grp = {};
for d = 1:numel(days)
    R = runsOf(days{d});
    for i = 1:numel(R)
        if ~any(strcmp(mice, R(i).mouse)), mice{end + 1} = R(i).mouse; grp{end + 1} = R(i).group; end %#ok<AGROW>
    end
end
if isfield(o, 'mice'), keep = ismember(mice, o.mice); mice = mice(keep); grp = grp(keep); end
if isfield(o, 'groups'), keep = ismember(grp, o.groups); mice = mice(keep); grp = grp(keep); end
ug = unique(grp);
if ~isfield(o, 'groupColours'), o.groupColours = []; end
[gNames, gCols, gRank] = fplot.group_style(ug, o.groupColours);   % control first; colours = Sam's picks
[~, gi] = ismember(grp, ug);
rank = gRank(gi);
[~, byName] = sort(mice);
pos = zeros(1, numel(mice));
pos(byName) = 1:numel(mice);
[~, ord] = sortrows([rank(:), pos(:)]);
mice = mice(ord); grp = grp(ord);
[~, go] = sort(gRank);
groups = ug(go); colours = gCols(go, :); groupNames = gNames(go);

% panels
nD = numel(days);
% SV, November 29, 2026: I changed
% P = struct('zone', {}, 'period', {}, 'day', {}, 'summary', {});
% to this (+ band, the Hab baseline per group, [] = none):
% SV, December 5, 2026: I changed
% P = struct('zone', {}, 'period', {}, 'day', {}, 'summary', {}, 'band', {});
% to this (+ pair, the two numbers behind a signed item's difference, [] = none):
P = struct('zone', {}, 'period', {}, 'day', {}, 'summary', {}, 'band', {}, 'pair', {});
%
%
for z = 1:numel(zones)
    for p = 1:numel(periods)
        % SV, November 29, 2026: I changed
        % pan = struct('zone', zones{z}, 'period', periods{p}, 'day', {cell(1, nD)}, ...
        %     'summary', NaN(numel(mice), nD));
        % to this (+ band):
        % SV, December 5, 2026: I changed
        % pan = struct('zone', zones{z}, 'period', periods{p}, 'day', {cell(1, nD)}, ...
        %     'summary', NaN(numel(mice), nD), 'band', []);
        % to this (+ pair):
        pan = struct('zone', zones{z}, 'period', periods{p}, 'day', {cell(1, nD)}, ...
            'summary', NaN(numel(mice), nD), 'band', [], 'pair', []);
        %
        %
        for d = 1:nD
            % SV, November 21, 2026: I added (Calculate's progress line, step 3; its Stop ends view_data here)
            if isfield(o, 'progressFcn') && ~isempty(o.progressFcn)
                nPan = numel(zones) * numel(periods) * nD;
                o.progressFcn((((z - 1) * numel(periods) + p - 1) * nD + d - 1) / nPan, ...
                    sprintf('Calculating %s per tone  %s  %s', it.name, char(183), days{d}));
            end
            %
            R = runsOf(days{d});
            % SV, November 29, 2026: I changed
            % T = perTone(o.cache, days{d}, R, it.id, periods{p}, zones{z});
            % [B, labels] = binned(T, o.bins);
            % to this (+ the windows' minutes: a (#/min) item's bins and day mean are weighted by time):
            % SV, November 29, 2026: I changed
            % [T, Wt] = perTone(o.cache, days{d}, R, it.id, periods{p}, zones{z});
            % to this (a silent Hab day: tone k + ITI k pooled, the same numbers in both rows, for the items that pool):
            per = periods{p};
            if habSilent(d) && pools, per = 'pooled'; end
            [T, Wt] = perTone(o.cache, days{d}, R, it.id, per, zones{z});
            %
            [B, labels] = binned(T, o.bins, Wt);
            %
            M = NaN(numel(mice), size(B, 2));
            [tf, loc] = ismember(mice, {R.mouse});
            M(tf, :) = B(loc(tf), :);
            pan.day{d} = struct('M', M, 'labels', {labels});
            % SV, November 29, 2026: I changed
            % s = mean(T, 2, 'omitnan');
            % to this (weighted for a (#/min) item):
            s = fplot.bin_mean(T, 1:size(T, 2), Wt);
            %
            pan.summary(tf, d) = s(loc(tf));
            % SV, December 5, 2026: I added (Sam: "the direct comparison plots between tone and ITI or platform and
            % reward that usually show up to the left of the plots you just made", Gongwer et al. 2026 Fig 1K-L left:
            % each mouse's day mean of the two numbers the difference is made of)
            % (the same day: + the paired items, whose own plot it is; was "if isfield(it, 'signed') && it.signed")
            if (isfield(it, 'signed') && it.signed) || (isfield(it, 'paired') && it.paired)
                [Ta, Tb, pn, pw] = pairParts(o.cache, days{d}, R, it.id, per);
                if d == 1
                    pan.pair = struct('a', NaN(numel(mice), nD), 'b', NaN(numel(mice), nD), 'names', {pn}, 'where', pw);
                end
                sa = mean(Ta, 2, 'omitnan'); sb = mean(Tb, 2, 'omitnan');
                pan.pair.a(tf, d) = sa(loc(tf));
                pan.pair.b(tf, d) = sb(loc(tf));
            end
            %
        end
        P(z, p) = pan;
    end
end

% SV, November 29, 2026: I added (the Hab baseline band, Sam: "you can have a check box for this"; ticked by default):
% per mouse shown, the mean over the Hab days in the data of its day value (pooled for the items that pool, else this
% row's own windows), then per group the mean +- SEM over mice. Drawn behind the other days, so only when one is
% plotted; the Hab days need not be ticked (Calculate reads them for it)
habDays = E.days(startsWith(lower(E.days), 'hab'));
habDays = habDays(cellfun(@(d) ~isempty(runsOf(d)), habDays));
[~, gIdx] = ismember(grp, groups);
if o.habBand && ~isempty(habDays) && any(~isHab)
    habTxt = habRangeText(habDays);
    if ~any(isHab), habTxt = [habTxt ', not plotted']; end
    for z = 1:numel(zones)
        for p = 1:numel(periods)
            per = periods{p};
            if pools, per = 'pooled'; end
            V1 = NaN(numel(mice), numel(habDays));
            for h = 1:numel(habDays)
                R = runsOf(habDays{h});
                [T, Wt] = perTone(o.cache, habDays{h}, R, it.id, per, zones{z});
                s = fplot.bin_mean(T, 1:size(T, 2), Wt);
                [tf, loc] = ismember(mice, {R.mouse});
                V1(tf, h) = s(loc(tf));
            end
            vm = mean(V1, 2, 'omitnan');
            bm = NaN(numel(groups), 1); be = zeros(numel(groups), 1);
            for g = 1:numel(groups)
                x = vm(gIdx(:) == g & isfinite(vm));
                if isempty(x), continue; end
                bm(g) = mean(x);
                if numel(x) > 1, be(g) = std(x) / sqrt(numel(x)); end
            end
            if pools
                lab = sprintf('Hab baseline, pooled (%s)', habTxt);
            % SV, December 5, 2026: I added (Reward, tone - ITI)
            elseif strcmp(periods{p}, 'toneiti')
                lab = sprintf('Hab baseline, silent tones %s ITIs (%s)', char(8722), habTxt);
            %
            elseif strcmp(periods{p}, 'tone')
                lab = sprintf('Hab baseline, silent tone windows (%s)', habTxt);
            else
                lab = sprintf('Hab baseline, ITIs (%s)', habTxt);
            end
            if any(isfinite(bm)), P(z, p).band = struct('m', bm, 'e', be, 'label', lab); end
        end
    end
end
%

% one y axis for everything shown
% SV, December 5, 2026: I changed
% if ~isempty(it.yMax)
% to this (+ a signed item, a difference: the same nice top below 0 as above, so 0 sits in the middle):
if isfield(it, 'signed') && it.signed
    v = [];
    for i = 1:numel(P)
        for d = 1:nD, v = [v; P(i).day{d}.M(:)]; end %#ok<AGROW>
        v = [v; P(i).summary(:)]; %#ok<AGROW>
        if ~isempty(P(i).band), v = [v; abs(P(i).band.m) + P(i).band.e]; end %#ok<AGROW>
    end
    mx = max(abs(v(isfinite(v))));
    if isempty(mx) || ~(mx > 0), mx = 1; end
    [top, step] = niceTop(mx);
    yLim = [-top top];
    yTicks = -top:step:top;
elseif ~isempty(it.yMax)
%
    yLim = [0 it.yMax];
    yTicks = linspace(0, it.yMax, 6);
else
    v = [];
    for i = 1:numel(P)
        for d = 1:nD, v = [v; P(i).day{d}.M(:)]; end %#ok<AGROW>
        v = [v; P(i).summary(:)]; %#ok<AGROW>
        if ~isempty(P(i).band), v = [v; P(i).band.m + P(i).band.e]; end %#ok<AGROW> SV, November 29, 2026: I added
    end
    mx = max(v(isfinite(v)));
    if isempty(mx) || ~(mx > 0), mx = 1; end
    [top, step] = niceTop(mx);
    yLim = [0 top];
    yTicks = 0:step:top;
end

% SV, November 29, 2026: I added (the days left out above)
if ~isempty(leftOut)
    if numel(leftOut) == 1, verb = 'is'; their = 'its'; else, verb = 'are'; their = 'their'; end
    note = strtrim(sprintf('%s %s %s left out because none of %s sessions can be read (Notes says why).', note, ...
        listText(leftOut), verb, their));
end
%
V = struct('item', it, 'days', {days}, 'short', {shortDays(days)}, 'zones', {zones}, 'periods', {periods}, ...
    'mice', {mice}, 'group', {grp}, 'groups', {groups}, 'groupNames', {groupNames}, 'colours', colours, ...
    'P', P, 'yLim', yLim, ...
    'yTicks', yTicks, 'bins', o.bins, 'note', note);
% SV, November 29, 2026: I added (which days are silent Hab days, and whether this item pools them, for the drawing)
V.dayHab = habSilent;
V.habPooled = pools;
%
V.habOnly = habOnly;     % SV, December 4, 2026: I added (only Hab days, tone + ITI pooled: one row, a banner)
end

% SV, November 29, 2026: I added
function s = habRangeText(d)
% 'HabD1-3' for HabD1, HabD2, HabD3; one day as it is; anything else listed
n = cellfun(@(x) str2double(regexp(x, '^HabD(\d+)$', 'tokens', 'once')), d, 'ErrorHandler', @(varargin) NaN);
if numel(d) == 1
    s = d{1};
elseif all(isfinite(n)) && isequal(sort(n), min(n):max(n))
    s = sprintf('HabD%d-%d', min(n), max(n));
else
    s = listText(d);
end
end
%

% SV, November 29, 2026: I changed
% function T = perTone(cache, day, R, id, period, zone)
% key = sprintf('%s|%s|%s|%s', day, id, period, zone);
% if ~isempty(cache) && isKey(cache, key)
%     T = cache(key);
%     return;
% end
% T = fplot.per_tone(R, id, period, zone);
% if ~isempty(cache), cache(key) = T; end %#ok<NASGU> (containers.Map is a handle)
% end
% to this (+ the windows' minutes for a (#/min) item, kept in the cache with the values):
function [T, Wt] = perTone(cache, day, R, id, period, zone)
key = sprintf('%s|%s|%s|%s', day, id, period, zone);
if ~isempty(cache) && isKey(cache, key)
    c = cache(key);
    T = c{1}; Wt = c{2};
    return;
end
[T, ~, Wt] = fplot.per_tone(R, id, period, zone);
if ~isempty(cache), cache(key) = {T, Wt}; end %#ok<NASGU> (containers.Map is a handle)
end
%

% SV, December 5, 2026: I added
% (the same day: + where, the y axis's words, and the platform's tone vs ITI, Sam "what about Platform, tone vs ITI";
% was function [Ta, Tb, names] = pairParts(...) with the reward zone's tone vs ITI only)
function [Ta, Tb, names, where] = pairParts(cache, day, R, id, period)
% the two per-tone numbers a signed item is the difference of, in the order the paper draws them: Reward - Platform =
% Platform, Reward (both in the row's own windows); Reward, tone - ITI = Tone, ITI (both in the reward zone); Platform,
% tone vs ITI = Tone, ITI on the platform
if any(strcmp(id, {'reward_tone_iti', 'reward_tone_vs_iti', 'platform_tone_vs_iti'}))
    z = 'reward'; where = 'time in reward zone (%)';
    if strcmp(id, 'platform_tone_vs_iti'), z = 'platform'; where = 'time on platform (%)'; end
    Ta = perTone(cache, day, R, 'zone_time', 'tone', z);
    Tb = perTone(cache, day, R, 'zone_time', 'iti', z);
    names = {'Tone', 'ITI'};
else
    Ta = perTone(cache, day, R, 'zone_time', period, 'platform');
    Tb = perTone(cache, day, R, 'zone_time', period, 'reward');
    names = {'Platform', 'Reward'};
    where = 'time in zone (%)';
end
end
%

% SV, November 29, 2026: I changed
% function [B, labels] = binned(T, mode)
% nT = size(T, 2);
% if nT == 0, B = zeros(size(T, 1), 0); labels = {}; return; end
% [groups, labels] = fplot.bins(nT, mode);
% B = NaN(size(T, 1), numel(groups));
% for g = 1:numel(groups), B(:, g) = mean(T(:, groups{g}), 2, 'omitnan'); end
% end
% to this (a (#/min) item's bin = its events / its minutes, fplot.bin_mean):
function [B, labels] = binned(T, mode, Wt)
if nargin < 3, Wt = []; end
nT = size(T, 2);
if nT == 0, B = zeros(size(T, 1), 0); labels = {}; return; end
[groups, labels] = fplot.bins(nT, mode);
B = NaN(size(T, 1), numel(groups));
for g = 1:numel(groups), B(:, g) = fplot.bin_mean(T, groups{g}, Wt); end
end
%

% SV, November 29, 2026: I added
function s = listText(c)
% 'HabD1', 'HabD1 and HabD2', 'HabD1, HabD2, and HabD3' (Sam's Oxford comma)
if numel(c) <= 1, s = strjoin(c, ''); return; end
if numel(c) == 2, s = [c{1} ' and ' c{2}]; return; end
s = [strjoin(c(1:end - 1), ', ') ', and ' c{end}];
end
%

function s = shortDays(days)
% SV, November 20, 2026: I changed
% if numel(days) == 1, s = days; return; end
% s = regexprep(days, '^Train(?:D|Day)?', 'TD', 'ignorecase');
% to this (Sam: "on the bar plots, spell out the full TrainD1 instead of TD1"):
s = days;
%
end

function [top, step] = niceTop(mx)
% at most 5 steps (6 ticks), each a 1-2-2.5-5 number, the top tick at or above the largest value
e = 10 ^ floor(log10(mx));
for s = [0.1 0.2 0.25 0.5 1 2 2.5 5 10] * e
    if ceil(mx / s - 1e-9) <= 5
        step = s;
        top = ceil(mx / s - 1e-9) * s;
        return;
    end
end
step = 10 * e; top = ceil(mx / step) * step;
end

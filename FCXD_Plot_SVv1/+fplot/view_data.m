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
% SV, December 9, 2026: I added (FCXD_Plot_SVv1.5.0, free day tags: an OFT or EZM day usually has no tones, and every
% Behavior view but Session bins is per tone, so there a day where no session has a tone is left out and the note says
% so. No day left = "Nothing to plot", as above. Session bins = the whole recording, Sam's mock-up A picked in his
% place after 5 minutes: every day, with tones or without, except for the behaviors only a tone defines)
session = strcmpi(o.bins, 'session');
% SV, December 16, 2026: I changed
% toneOnly = {'shocks_avoided', 'on_at_start', 'reward_tone_iti', 'reward_tone_vs_iti', 'platform_tone_vs_iti'};
% to this (+ Avoidance vs reward, which is made of tone windows too):
toneOnly = {'shocks_avoided', 'on_at_start', 'reward_tone_iti', 'reward_tone_vs_iti', 'platform_tone_vs_iti', ...
    'avoid_vs_reward'};
%
if session && any(strcmp(it.id, toneOnly))
    error('fplot:noReadable', 'Nothing to plot. %s goes tone by tone, so pick Each tone, 3 tones, or All tones.', ...
        it.name);
end
% SV, December 16, 2026: I added (Avoidance vs reward, Sam's mock-up B: a habituation day has no shock to avoid, so it
% is left out of this view and the note says so, as the Photometry view's Shocked vs avoided does)
scatterIt = isfield(it, 'scatter') && it.scatter;
habLeft = {};
if scatterIt
    isHabDay = startsWith(lower(days), 'hab');
    habLeft = days(isHabDay);
    days = days(~isHabDay);
    if isempty(days)
        error('fplot:noReadable', 'Nothing to plot. %s needs a Train or Retr day (no shocks on habituation).', it.name);
    end
end
%
% SV, December 17, 2026: I added (Sam, in the Rm C thread: "maybe just get rid of the habituation baseline from the
% tone preference tab because tones and iti's didn't play during this period so we literally have no baseline like we
% do for ROI when mice had access to the platform and reward and we actually could establish a baseline". So Tone
% preference leaves its habituation days out altogether, which takes away their hatched bars, their columns, and the
% band they made, and Notes says why. Tone vs ITI keeps its Hab days for the zone-time bars on its left)
toneHabLeft = {};
if strcmp(it.id, 'reward_tone_iti')
    isHabDay = startsWith(lower(days), 'hab');
    toneHabLeft = days(isHabDay);
    days = days(~isHabDay);
    if isempty(days)
        error('fplot:noReadable', ['Nothing to plot. %s compares each tone with its ITI, and no tone played on a ' ...
            'habituation day. Tick a Train or Retr day.'], it.name);
    end
end
%
noTone = ~session & cellfun(@(d) all(arrayfun(@(s) isempty(s.tones), runsOf(d))), days);
toneLess = days(noTone);
days = days(~noTone);
if isempty(days)
    hasHave = 'has';
    if numel(toneLess) > 1, hasHave = 'have'; end
    error('fplot:noReadable', 'Nothing to plot. %s %s no tones, so pick Session bins for it.', ...
        listText(toneLess), hasHave);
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
% SV, December 16, 2026: I changed
% toneIti = any(strcmp(it.id, {'reward_tone_iti', 'reward_tone_vs_iti', 'platform_tone_vs_iti'}));   % (+ the platform's)
% to this (+ Tone vs ITI, both zones, Sam 2026-12-16: the platform's paired page on the top row and the reward's on
% the bottom, "just create one tab with one on the top row and one on the bottom row"):
toneIti = any(strcmp(it.id, {'reward_tone_iti', 'reward_tone_vs_iti', 'platform_tone_vs_iti', 'zone_tone_vs_iti'}));
%
habOnly = logical(o.silentHab) && all(startsWith(lower(days), 'hab')) && ~strcmp(it.id, 'shocks_avoided') && ~toneIti;
if scatterIt, habOnly = false; end     % SV, December 16, 2026: I added (its Hab days are already left out above)
%
if session, habOnly = false; end           % SV, December 9, 2026: I added (Session bins: the whole recording, no pooling)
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
% SV, December 10, 2026: I added (Sam, on Tone preference: "this tab should mirror the plots in the place preference
% tab ... the top row of plots should be reward during tone v iti, and the bottom row should be platform during tone v
% iti": a row per zone, the ones these recordings have)
% SV, December 17, 2026: I changed
% if strcmp(it.id, 'reward_tone_iti')
%     tpRows = {'reward', 'platform'};
%     tpRows = tpRows(ismember(tpRows, avail));
%     if ~isempty(tpRows), zones = tpRows; end
% end
% to this (Sam, asked which order the two Tone pages should share and answering "for 2, B", then "actually 2A": the
% platform's row on top on both, so Tone preference now has the order Tone vs ITI has had since 12-16)
if strcmp(it.id, 'reward_tone_iti')
    tpRows = {'platform', 'reward'};
    tpRows = tpRows(ismember(tpRows, avail));
    if ~isempty(tpRows), zones = tpRows; end
end
%
% SV, December 16, 2026: I added (Tone vs ITI, both zones: the platform's row on top, the reward's under it, Sam's
% order on 2026-12-16)
if strcmp(it.id, 'zone_tone_vs_iti')
    bothRows = {'platform', 'reward'};
    bothRows = bothRows(ismember(bothRows, avail));
    if ~isempty(bothRows), zones = bothRows; end
end
%
periods = {'tone', 'iti'};
if strcmp(it.id, 'shocks_avoided'), periods = {'tone'}; end
% SV, December 16, 2026: I added (Avoidance vs reward: its y axis is Shocks avoided, so the panel behind it is the
% tone windows, and metId is the behavior those panels are made of)
metId = it.id;
if scatterIt, periods = {'tone'}; metId = 'shocks_avoided'; end
%
if toneIti, periods = {'toneiti'}; end   % SV, December 5, 2026: I added (one row, fplot.per_tone; + its paired item)
% SV, November 29, 2026: I added (Sam: habituation tones are set but silent. With "Silent tones during habituation"
% (o.silentHab) a Hab day's % items, (#/min) items and Speed pool tone k + ITI k, the same value in both rows; counts,
% Bout length, Distance and the Time to items stay apart (Sam: "things like bout length (s) that aren't rates
% shouldn't be pooled"). o.habBand = the pooled Hab mean +- SEM as a band behind the other days)
if ~isfield(o, 'silentHab'), o.silentHab = false; end
if ~isfield(o, 'habBand'), o.habBand = false; end
% SV, December 17, 2026: I added (Sam's "Normalize conflict days to habituation". The habituation means are worked out
% by the band block below whether or not the band is drawn, so the switch needs them: asking for the normalization
% turns that block on for its numbers, and whether the BAND is drawn still follows o.habBand alone)
if ~isfield(o, 'normHab'), o.normHab = false; end
% SV, December 17, 2026: I added (Sam: "i think i would like to be able to calculate these plots when including and
% excluding bins. so the bins should be 1-3, 4-6, 7-9. i want to be able to select which ones i want to include in my
% analysis. since the precedent was calculating these numbers for only bin 1-3, that should be default", and his pick
% B of the mock-ups: the Bins cell becomes buttons that toggle, several at a time. o.binPick is a logical over bins of
% BINSIZE tones; empty or all true = every tone, which is what every page did before today. It applies to the
% PREFERENCE pages, where his precedent argument holds and where the paired page and its difference page have to keep
% drawing the same numbers)
if ~isfield(o, 'binPick'), o.binPick = []; end
binPick = logical(o.binPick(:)');
% SV, December 17, 2026: the PAIRED pages only. The two timecourse pages (Place preference timecourse, Tone
% preference) keep Bins as the grouping Sam asked for there, so they draw every tone.
% ⚠️ While a filter is on, a paired page's right-hand plot and its timecourse page's day bars are then NOT the same
% numbers, which was his rule this morning. Told him; the fix, if he wants it, is to show the toggles on those pages
% too, beside the Each tone / 3 tones picker.
usesBins = any(strcmp(it.id, {'platform_vs_reward', 'zone_tone_vs_iti', 'reward_tone_vs_iti', ...
    'platform_tone_vs_iti'}));
if ~usesBins || isempty(binPick) || all(binPick), binPick = []; end
%
wantHabNumbers = logical(o.habBand) || logical(o.normHab);
%
% SV, December 5, 2026: I changed
% pools = ismember(it.unit, {'%', '#/min', 'cm/s'}) && ~strcmp(it.id, 'shocks_avoided');
% to this (Reward, tone - ITI never pools its tone and ITI, above):
pools = ismember(it.unit, {'%', '#/min', 'cm/s'}) && ~strcmp(it.id, 'shocks_avoided') && ~toneIti;   % (+ its paired item)
if scatterIt, pools = false; end       % SV, December 16, 2026: I added (no Hab days in this view, so nothing to pool)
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
% SV, December 9, 2026: I added (FCXD_Plot_SVv1.5.0, Session bins: one row, the whole recording, fplot.per_tone's
% 'session' period; no silent-tone pooling and no Hab band, which are both made of tone windows)
if session
    periods = {'session'};
    habSilent(:) = false;
    o.habBand = false;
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
% SV, December 17, 2026: I changed
% P = struct('zone', {}, 'period', {}, 'day', {}, 'summary', {}, 'band', {}, 'pair', {});
% to this (+ idx, the right-hand plot's numbers: the panel struct below gained the field, and P(z, p) = pan refuses a
% struct with a field this template does not have)
P = struct('zone', {}, 'period', {}, 'day', {}, 'summary', {}, 'band', {}, 'pair', {}, 'idx', {}, 'habMouse', {});
%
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
        % SV, December 17, 2026: I changed
        % pan = struct('zone', zones{z}, 'period', periods{p}, 'day', {cell(1, nD)}, ...
        %     'summary', NaN(numel(mice), nD), 'band', [], 'pair', []);
        % to this (+ idx, the numbers of the right-hand plot on a PAIRED page. Sam: "for the place preference tab and
        % the platform v reward tab, i dont think there should be a difference between the plots on the right ... can
        % you make them identicle?". A difference page's right-hand plot is pan.summary, the mean of the per-tone
        % differences. The index used to be the difference of the day means instead, which is not the same number when
        % a tone is missing in one zone, so a paired page now works out the very same number here)
        % SV, December 17, 2026: I changed idx from NaN(numel(mice), nD) to [] here (a view that has no right-hand
        % difference plot carried a matrix of NaNs, and isequal is false for NaN, so the Plot tab's "this view is the
        % one already drawn" test stopped recognising ANY view. Twelve of check_plot_tab's tests caught it. Only a
        % paired page makes the matrix now, in the pair block below)
        pan = struct('zone', zones{z}, 'period', periods{p}, 'day', {cell(1, nD)}, ...
            'summary', NaN(numel(mice), nD), 'band', [], 'pair', [], 'idx', [], 'habMouse', []);
        %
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
            % SV, December 16, 2026: I changed
            % [T, Wt] = perTone(o.cache, days{d}, R, it.id, per, zones{z});
            % to this (Avoidance vs reward's panels are its y axis, Shocks avoided; metId above):
            [T, Wt] = perTone(o.cache, days{d}, R, metId, per, zones{z});
            [T, Wt] = keepBins(T, Wt, binPick);   % SV, December 17, 2026: I added (the picked bins only)
            %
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
                % SV, December 10, 2026: I changed
                % [Ta, Tb, pn, pw] = pairParts(o.cache, days{d}, R, it.id, per);
                % to this (Tone preference's platform row: the platform's tone and ITI, as Platform, tone vs ITI):
                % SV, December 16, 2026: I changed (the same three lines, now pairIdOf, because the Hab band below
                % asks for the same id)
                % pairId = it.id;
                % if strcmp(it.id, 'reward_tone_iti') && strcmp(zones{z}, 'platform'), pairId = 'platform_tone_vs_iti'; end
                % % SV, December 16, 2026: I added (Tone vs ITI, both zones: each row asks for its own zone's page)
                % if strcmp(it.id, 'zone_tone_vs_iti')
                %     pairId = 'reward_tone_vs_iti';
                %     if strcmp(zones{z}, 'platform'), pairId = 'platform_tone_vs_iti'; end
                % end
                pairId = pairIdOf(it.id, zones{z});
                %
                [Ta, Tb, pn, pw] = pairParts(o.cache, days{d}, R, pairId, per);
                Ta = keepBins(Ta, [], binPick); Tb = keepBins(Tb, [], binPick);   % SV, December 17, 2026: I added
                %
                % SV, December 16, 2026: I changed
                % if d == 1
                %     pan.pair = struct('a', NaN(numel(mice), nD), 'b', NaN(numel(mice), nD), 'names', {pn}, 'where', pw);
                % end
                % to this (Sam, 2026-12-16, mock-up picks 1A and 2E: + pooled, the days whose two bars become one
                % habituation baseline bar, and diff, the preference index drawn beside them)
                % SV, December 17, 2026: I changed
                % if d == 1
                %     pan.pair = struct('a', NaN(numel(mice), nD), 'b', NaN(numel(mice), nD), 'names', {pn}, ...
                %         'where', pw, 'pooled', false(1, nD), 'diff', pairDiff(pairId), 'band', []);
                % end
                % to this (+ oneBar, below: pooled now means "this day's numbers are the pooled tone + ITI window",
                % which is true of Platform vs reward too, while oneBar means the pair itself becomes one bar, which
                % only happens on a tone vs ITI page)
                if d == 1
                    pan.pair = struct('a', NaN(numel(mice), nD), 'b', NaN(numel(mice), nD), 'names', {pn}, ...
                        'where', pw, 'pooled', false(1, nD), 'oneBar', false(1, nD), ...
                        'diff', pairDiff(pairId), 'band', [], ...
                        'habMouse', [], 'habA', [], 'habB', []);   % SV, December 17, 2026: + the normalization's levels
                end
                %
                %
                sa = mean(Ta, 2, 'omitnan'); sb = mean(Tb, 2, 'omitnan');
                pan.pair.a(tf, d) = sa(loc(tf));
                pan.pair.b(tf, d) = sb(loc(tf));
                % SV, December 17, 2026: I added (the right-hand plot's numbers, worked out exactly as a difference
                % page works out its own: fplot.per_tone of the difference item this page is the pair of, then
                % fplot.bin_mean over its tones, so the two pages show the same number)
                dId = pairOfId(pairId);
                if ~isempty(dId)
                    if isempty(pan.idx), pan.idx = NaN(numel(mice), nD); end
                    [Td, Wd] = perTone(o.cache, days{d}, R, dId, per, zones{z});
                    [Td, Wd] = keepBins(Td, Wd, binPick);   % SV, December 17, 2026: I added
                    sd = fplot.bin_mean(Td, 1:size(Td, 2), Wd);
                    pan.idx(tf, d) = sd(loc(tf));
                end
                %
                % SV, December 16, 2026: I added (Sam: "since there weren't really any tones or itis during
                % habituation ... we may have to combine those two bars into one bar for a baseline", his pick 2E.
                % A silent Hab day's tone window and its ITI are the same thing, so the pair becomes one number,
                % the whole tone + ITI window pooled, and both bars carry it)
                % SV, December 17, 2026: I changed
                % if pairTone(pairId) && habSilent(d)
                %     Tp = perTone(o.cache, days{d}, R, 'zone_time', 'pooled', pairZone(pairId));
                %     sp = mean(Tp, 2, 'omitnan');
                %     pan.pair.a(tf, d) = sp(loc(tf));
                %     pan.pair.b(tf, d) = sp(loc(tf));
                %     pan.pair.pooled(d) = true;
                % end
                % to this (Sam, in the Rm C thread: "the other problem with the platform v reward tab is that it
                % doesn't have the pooled tone window thing that we used for other tabs". Its numbers were already the
                % pooled window, because `per` above becomes 'pooled' on a silent Hab day, but nothing on the page said
                % so. Every paired page now marks the day; the pair collapses into one bar only on a tone vs ITI page,
                % where its two numbers really are the same number. Platform vs reward keeps two bars, since the
                % platform's percent and the reward zone's still differ over the pooled window, and so does its index)
                % SV, December 17, 2026: I changed
                % if habSilent(d) && pools
                % to this (`pools` is false on a tone vs ITI page on purpose, `pools = ... && ~toneIti` above, so
                % gating on it alone dropped the pooled bar those pages had. Two of check_preference's tests caught
                % it. A tone vs ITI page pools into one bar whatever `pools` says, so it is named here)
                if habSilent(d) && (pools || pairTone(pairId))
                    pan.pair.pooled(d) = true;
                    if pairTone(pairId)
                        Tp = perTone(o.cache, days{d}, R, 'zone_time', 'pooled', pairZone(pairId));
                        Tp = keepBins(Tp, [], binPick);   % SV, December 17, 2026: I added
                        sp = mean(Tp, 2, 'omitnan');
                        pan.pair.a(tf, d) = sp(loc(tf));
                        pan.pair.b(tf, d) = sp(loc(tf));
                        pan.pair.oneBar(d) = true;
                    end
                end
                %
                %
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
% SV, December 16, 2026: I changed
% if o.habBand && ~isempty(habDays) && any(~isHab)
% to this (Avoidance vs reward has no Hab band: there are no shocks to avoid on a Hab day):
% SV, December 17, 2026: I added noHabBase (Sam: on Tone preference "tones and iti's didn't play during this
% period so we literally have no baseline". A tone minus ITI page has no habituation baseline at all, so no band
% is worked out for it and the normalization is greyed out in the window)
noHabBase = any(strcmp(it.id, {'reward_tone_iti', 'zone_tone_vs_iti', 'reward_tone_vs_iti', ...
    'platform_tone_vs_iti'}));
if wantHabNumbers && ~scatterIt && ~noHabBase && ~isempty(habDays) && any(~isHab)   % SV, December 17, 2026: was o.habBand
%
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
                [T, Wt] = keepBins(T, Wt, binPick);   % SV, December 17, 2026: I added (the baseline uses the same tones)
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
            if any(isfinite(bm)) && o.habBand, P(z, p).band = struct('m', bm, 'e', be, 'label', lab); end
            % SV, December 17, 2026: I added (Sam: "for each plot i am calculating baselines from the habituation
            % days, i want a normalization button where the baseline values from habituation are used as the new 0 for
            % those same mice during conflict days", labelled "Normalize conflict days to habituation". vm is already
            % each mouse's own habituation mean for this row, the number the band above is made of, so the switch
            % subtracts it per mouse. Kept whether or not the box is ticked, so ticking it redraws without reading
            % anything again)
            P(z, p).habMouse = vm;
            %
        end
    end
end
%
% SV, December 16, 2026: I added (Sam's pick 2E of the habituation mock-ups, "Both": besides the pooled Hab bar in its
% own slot, the Hab days' own tone minus ITI runs as a band behind the preference index, so the baseline is visible on
% both halves of the row. The tones are silent on those days, so this band is what the index reads when the tone means
% nothing, which is the point of showing it)
% SV, December 17, 2026: I changed the test from "it.paired" to "it has a pair at all", which a DIFFERENCE page
% has too (view_data fills pair for signed and paired items alike). The normalization needs each part's own
% habituation level on both kinds of page; only the band below stays paired-only, since a difference page draws
% its band from P.band instead.
hasPairParts = (isfield(it, 'paired') && it.paired) || (isfield(it, 'signed') && it.signed);
if wantHabNumbers && ~noHabBase && ~isempty(habDays) && any(~isHab) && hasPairParts
    habTxt2 = habRangeText(habDays);
    if ~any(isHab), habTxt2 = [habTxt2 ', not plotted']; end
    for z = 1:numel(zones)
        for p = 1:numel(periods)
            if isempty(P(z, p).pair), continue; end
            pairId = pairIdOf(it.id, zones{z});
            dif = pairDiff(pairId);
            per = periods{p};
            if pools, per = 'pooled'; end
            V2 = NaN(numel(mice), numel(habDays));
            A2 = V2; B2 = V2;      % SV, December 17, 2026: I added (the parts' own levels, for the normalization)
            for h = 1:numel(habDays)
                R = runsOf(habDays{h});
                [Ta, Tb] = pairParts(o.cache, habDays{h}, R, pairId, per);
                Ta = keepBins(Ta, [], binPick); Tb = keepBins(Tb, [], binPick);   % SV, December 17, 2026: I added
                s = dif.sign * (mean(Ta, 2, 'omitnan') - mean(Tb, 2, 'omitnan'));
                [tf, loc] = ismember(mice, {R.mouse});
                V2(tf, h) = s(loc(tf));
                % SV, December 17, 2026: I added (the two parts' own habituation levels, for the normalization: on
                % Platform vs reward that is the platform's percent and the reward zone's, each becoming its own 0)
                sa = mean(Ta, 2, 'omitnan'); sb = mean(Tb, 2, 'omitnan');
                A2(tf, h) = sa(loc(tf));
                B2(tf, h) = sb(loc(tf));
                %
            end
            vm = mean(V2, 2, 'omitnan');
            bm = NaN(numel(groups), 1); be = zeros(numel(groups), 1);
            for g = 1:numel(groups)
                x = vm(gIdx(:) == g & isfinite(vm));
                if isempty(x), continue; end
                bm(g) = mean(x);
                if numel(x) > 1, be(g) = std(x) / sqrt(numel(x)); end
            end
            % SV, December 17, 2026: I added (the normalization's own numbers: the difference's level and each part's)
            P(z, p).pair.habMouse = vm;
            P(z, p).pair.habA = mean(A2, 2, 'omitnan');
            P(z, p).pair.habB = mean(B2, 2, 'omitnan');
            if any(isfinite(bm)) && o.habBand && isfield(it, 'paired') && it.paired
                P(z, p).pair.band = struct('m', bm, 'e', be, ...
                    'label', sprintf('Hab baseline, silent tones (%s)', habTxt2));
            end
        end
    end
end
%

% SV, December 17, 2026: I added (Sam, in the Rm C thread: "for each plot i am calculating baselines from the
% habituation days, i want a normalization button where the baseline values from habituation are used as the new 0 for
% those same mice during conflict days"; he named the box "Normalize conflict days to habituation". Each mouse's own
% habituation mean, the very number the Hab baseline band is drawn from, is subtracted from that mouse's own days: the
% per-tone numbers behind the timecourse, the day bars, each paired bar against its own part's level, and the
% right-hand plot. The habituation days stay in, at their normalized values, so the spread around 0 shows how steady
% each baseline was, and the band goes, because the baseline IS 0 now. Nothing is read again, it is arithmetic on what
% the blocks above already worked out. A mouse with no habituation day has no baseline, so its numbers are left out
% here rather than mixed in raw, and the note names it)
normMissing = {};
if o.normHab
    for z = 1:numel(zones)
        for p = 1:numel(periods)
            pan = P(z, p);
            hm = pan.habMouse;
            if isempty(hm), hm = NaN(numel(mice), 1); end
            hm = hm(:);
            for d = 1:nD
                if ~isempty(pan.day{d}), pan.day{d}.M = pan.day{d}.M - hm; end
            end
            pan.summary = pan.summary - hm;
            pan.band = [];
            if ~isempty(pan.pair)
                q = pan.pair;
                ha = q.habA; hb = q.habB; hd = q.habMouse;
                % SV, December 17, 2026: a part with no habituation level is left as it is, never turned into NaN by
                % subtracting one (the first version did, and blanked a difference page's numbers table)
                if ~isempty(ha), q.a = q.a - ha(:); end
                if ~isempty(hb), q.b = q.b - hb(:); end
                if isempty(hd), hd = NaN(numel(mice), 1); end
                %
                q.band = [];
                pan.pair = q;
                if ~isempty(pan.idx), pan.idx = pan.idx - hd(:); end
                hm = hd(:);                      % what this row's right-hand plot was normalized by
            end
            P(z, p) = pan;
            normMissing = [normMissing, mice(~isfinite(hm(:)'))]; %#ok<AGROW>
        end
    end
    normMissing = unique(normMissing, 'stable');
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
% SV, December 9, 2026: I added (FCXD_Plot_SVv1.5.0, the days without tones left out above)
if ~isempty(toneLess)
    if numel(toneLess) == 1, verb = 'is'; hasHave = 'it has'; else, verb = 'are'; hasHave = 'they have'; end
    note = strtrim(sprintf('%s %s %s left out because %s no tones.', note, listText(toneLess), verb, hasHave));
end
% SV, December 17, 2026: I added (which tones the page used, so a saved figure always says it. Sam picked the bin
% buttons knowing the precedent used the first three tones only, so the page must not look like the whole day)
if ~isempty(binPick)
    [~, blab] = fplot.bins(9, 'three');
    k = find(binPick);
    k = k(k <= numel(blab));
    if ~isempty(k)
        note = strtrim(sprintf('%s Tones %s only.', note, listText(blab(k))));
    end
end
%
% SV, December 17, 2026: I added (the normalization: say so, and name any mouse it had no baseline for)
if o.normHab
    note = strtrim(sprintf(['%s Normalized: each mouse''s habituation mean is its 0, so the days show the change ' ...
        'from it.'], note));
    if ~isempty(normMissing)
        verb = 'has'; if numel(normMissing) > 1, verb = 'have'; end
        note = strtrim(sprintf('%s %s %s no habituation day, so %s left out of it.', note, listText(normMissing), ...
            verb, ternaryWord(numel(normMissing) > 1, 'they are', 'it is')));
    end
end
%
% SV, December 17, 2026: I added (Tone preference's habituation days, left out above)
if ~isempty(toneHabLeft)
    if numel(toneHabLeft) == 1, verb = 'is'; else, verb = 'are'; end
    note = strtrim(sprintf(['%s %s %s left out because no tone played on a habituation day, so there is no tone ' ...
        'vs ITI difference to show.'], note, listText(toneHabLeft), verb));
end
%
%
% SV, December 16, 2026: I added (Sam's pick 2E: name the days whose two bars became one, because the view's table
% then shows the same number under Tone and under ITI for them)
% SV, December 17, 2026: I changed
% if isfield(it, 'paired') && it.paired && ~isempty(P) && ~isempty(P(1).pair) && any(P(1).pair.pooled)
%     note = strtrim(sprintf('%s On %s the silent tone window and its ITI are pooled into one baseline bar.', note, ...
%         listText(days(P(1).pair.pooled))));
% end
% to this (the whole block rewritten: a pooled day that keeps its two bars, as on Platform vs reward, needs its own
% wording, because the two numbers there are not the same number)
if isfield(it, 'paired') && it.paired && ~isempty(P) && ~isempty(P(1).pair) && any(P(1).pair.pooled)
    q1 = P(1).pair;
    if any(q1.oneBar)
        note = strtrim(sprintf('%s On %s the silent tone window and its ITI are pooled into one baseline bar.', ...
            note, listText(days(q1.oneBar))));
    end
    rest = q1.pooled & ~q1.oneBar;
    if any(rest)
        note = strtrim(sprintf(['%s On %s there are no tones, so both bars are the silent tone window and its ITI ' ...
            'pooled, hatched on the shaded background.'], note, listText(days(rest))));
    end
end
%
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
V.binPick = binPick;     % SV, December 17, 2026: I added (the bins this page used; empty = every tone)
V.usesBins = usesBins;   % SV, December 17, 2026: I added (whether the bin buttons do anything here at all)

% SV, December 16, 2026: I added (Sam's pick 1A: the preference index beside each paired row, "a preference index for
% each day which usually accompany plots like this ... the cell paper and the Interneuron manuscript". One axis for
% every row of the view, symmetric about 0 like a difference page's, so the rows can be read against each other. A
% pooled Hab day has no tone to compare, so its 0 is left out of the limits)
% SV, December 17, 2026: I changed this whole block (Sam: "can you make them identicle?". The right-hand plot of a
% PAIRED page and of its DIFFERENCE page now draw the same numbers, so they share one axis rule as well: it is worked
% out from the numbers actually drawn, pan.idx on a paired page and pan.summary on a difference page, over every row
% of the view, and stays symmetric about 0. The old block read the difference of the day means and left pooled days out)
V.indexY = [];
if (isfield(it, 'paired') && it.paired) || (isfield(it, 'signed') && it.signed)
    v = []; lab = '';
    for i = 1:numel(P)
        % SV, December 17, 2026: I changed the test from "P(i).pair is not empty" to the item's own paired flag, for
        % the reason in fplot.draw_view rightNums: a difference page fills pair too, so it was reading P.idx, which
        % only a paired page fills, and got an empty axis
        if isfield(it, 'paired') && it.paired
            if isempty(lab), lab = P(i).pair.diff.label; end
            dv = P(i).idx;
            bnd = P(i).pair.band;
        else
            dv = P(i).summary;
            bnd = P(i).band;
        end
        %
        % SV, December 17, 2026: I added (a tone minus ITI plot leaves its habituation days and their band off the
        % axis, fplot.draw_view indexBars, so they don't count toward its limits either)
        if toneIti
            dv(:, startsWith(lower(days), 'hab')) = NaN;
            bnd = [];
        end
        %
        v = [v; dv(:)]; %#ok<AGROW>
        if ~isempty(bnd), v = [v; abs(bnd.m(:)) + bnd.e(:)]; end %#ok<AGROW>
    end
    if isempty(lab), lab = sprintf('%s (%s)', lower(it.name), it.unit); end
    mx = max(abs(v(isfinite(v))));
    if isempty(mx) || ~(mx > 0), mx = 1; end
    [top, step] = niceTop(mx);
    V.indexY = struct('lim', [-top top], 'tick', -top:step:top, 'label', lab);
end
%
%

% SV, December 16, 2026: I added (Avoidance vs reward, Sam's mock-up B: the two axes, one number per mouse per day.
% y = Shocks avoided over the day's tones (the panel above), x = the share of each ITI spent in the reward zone,
% averaged over the day's ITIs. Both are the numbers the Shocks avoided and Time in zone items already show)
if scatterIt
    % SV, December 16, 2026: I changed this block the same day (Sam: "can i chose what to plot on each axis? i can
    % have some common coparisons to preselect"): both axes come from fplot.axis_list now, o.xAxis and o.yAxis, and
    % the old pair (reward zone in the ITI against shocks avoided) is simply its first ready-made pair
    AX = fplot.axis_list();
    [~, PR] = fplot.axis_list();
    if ~isfield(o, 'xAxis') || isempty(o.xAxis), o.xAxis = PR(1).x; end
    if ~isfield(o, 'yAxis') || isempty(o.yAxis), o.yAxis = PR(1).y; end
    ix = find(strcmp({AX.id}, o.xAxis), 1); if isempty(ix), ix = find(strcmp({AX.id}, PR(1).x), 1); end
    iy = find(strcmp({AX.id}, o.yAxis), 1); if isempty(iy), iy = find(strcmp({AX.id}, PR(1).y), 1); end
    X = axisValues(AX(ix), days, nD, mice, runsOf, o.cache);
    Y = axisValues(AX(iy), days, nD, mice, runsOf, o.cache);
    % SV, December 16, 2026: I changed
    % 'xTop', axisTop(AX(ix), X), 'yTop', axisTop(AX(iy), Y));
    % V.XY.xStep = V.XY.xTop / 4;
    % V.XY.yStep = V.XY.yTop / 4;
    % to this (a quarter of the top is not always a round number: Entries topping at 50 read 0, 12.5, 25, 37.5, 50.
    % axisTop gives the step with the top now)
    [xTop, xStep] = axisTop(AX(ix), X);
    [yTop, yStep] = axisTop(AX(iy), Y);
    V.XY = struct('x', X, 'y', Y, 'xLab', AX(ix).label, 'yLab', AX(iy).label, ...
        'xName', AX(ix).name, 'yName', AX(iy).name, 'xId', AX(ix).id, 'yId', AX(iy).id, ...
        'xTop', xTop, 'yTop', yTop);
    V.XY.xStep = xStep;
    V.XY.yStep = yStep;
    %
    if ~isempty(habLeft)
        % SV, December 17, 2026: I changed the wording (Sam: "formatting is a bit off here". Spelled out as
        % "HabD1, HabD2, and HabD3" it ran past the end of the toolbar's note cell and was cut mid-sentence; the
        % range reads the same and fits)
        V.note = strtrim(sprintf('%s %s left out: no shocks on a habituation day.', V.note, ...
            habRangeText(habLeft)));
    end
    if any(strcmpi(days, 'Retr'))
        V.note = strtrim([V.note ' Retrieval has no shocks, so its avoided share counts the last 2 s of each tone.']);
    end
end
%
end

% SV, December 16, 2026: I added the two functions below (Avoidance vs reward's choosable axes, fplot.axis_list)
function M = axisValues(a, days, nD, mice, runsOf, cache)
% one number per mouse per day for one axis: the mean over the day's windows, as the "All tones" bin
M = NaN(numel(mice), nD);
for d = 1:nD
    R = runsOf(days{d});
    key = sprintf('%s|%s|%s|%s', days{d}, a.metric, a.period, a.zone);
    if ~isempty(cache) && isKey(cache, key)
        c = cache(key); T = c{1}; Wt = c{2};
    else
        [T, ~, Wt] = fplot.per_tone(R, a.metric, a.period, a.zone);
        if ~isempty(cache), cache(key) = {T, Wt}; end   % (containers.Map is a handle)
    end
    s = fplot.bin_mean(T, 1:size(T, 2), Wt);
    [tf, loc] = ismember(mice, {R.mouse});
    M(tf, d) = s(loc(tf));
end
end

% SV, December 16, 2026: I changed
% function t = axisTop(a, M)
% % a percentage keeps its own top; anything else stops at a round number above the data
% if ~isempty(a.top), t = a.top; return; end
% v = M(isfinite(M));
% if isempty(v) || max(v) <= 0, t = 1; return; end
% t = niceTop(max(v));
% end
% to this (it gave the top only, and the caller divided it by 4, so an axis could read 0, 12.5, 25, 37.5, 50.
% niceTop already works out a round step, so give that back too)
function [t, st] = axisTop(a, M)
% a percentage keeps its own top; anything else stops at a round number above the data, with a round step
if ~isempty(a.top), t = a.top; st = t / 4; return; end
v = M(isfinite(M));
if isempty(v) || max(v) <= 0, t = 1; st = 0.25; return; end
[t, st] = niceTop(max(v));
end
%
%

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
% SV, December 17, 2026: I added (the tones the picked bins hold. Bins are groups of fplot.bins' BINSIZE tones in
% order, so bin k is tones (k-1)*BINSIZE+1 .. k*BINSIZE, and a day with more tones simply has more bins. Columns
% outside the picked bins are dropped before anything is averaged, so every number on the page, the bars, the index,
% the habituation levels and the numbers table, comes from the same tones)
function [T, Wt] = keepBins(T, Wt, pick)
% SV, December 17, 2026: bins stop at tone 9 (Sam, asked about a 12-tone day: "just keep up to 9 for now"), so pick
% holds three. A day with more tones has no fourth bin: those tones are in the page only when every bin is on, which
% is the case the caller short-circuits, so no day quietly loses tones it had yesterday.
if isempty(pick) || isempty(T), return; end
g = fplot.bins(size(T, 2), 'three');           % the app's own grouping, short last bucket and all
keep = false(1, size(T, 2));
for k = 1:min(numel(g), numel(pick))
    if pick(k), keep(g{k}) = true; end
end
if ~any(keep), return; end                      % nothing picked for this day: leave it whole rather than draw blanks
T = T(:, keep);
if ~isempty(Wt) && size(Wt, 2) == numel(keep), Wt = Wt(:, keep); end
end
%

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
% SV, December 16, 2026: I added the four functions below (they were three lines inside the day loop; the Hab band and
% the preference index ask the same questions about a paired row, so they live here now)
function id = pairIdOf(itId, zone)
% which paired page a row is: its own, except the both-zone pages, whose row says which zone it is
id = itId;
if strcmp(itId, 'reward_tone_iti') && strcmp(zone, 'platform'), id = 'platform_tone_vs_iti'; end
if strcmp(itId, 'zone_tone_vs_iti')
    id = 'reward_tone_vs_iti';
    if strcmp(zone, 'platform'), id = 'platform_tone_vs_iti'; end
end
end

function tf = pairTone(id)
% true when the pair is a tone against its ITI (not Platform against Reward)
tf = any(strcmp(id, {'reward_tone_iti', 'reward_tone_vs_iti', 'platform_tone_vs_iti', 'zone_tone_vs_iti'}));
end

function z = pairZone(id)
% the zone a tone vs ITI pair is measured in
z = 'reward';
if strcmp(id, 'platform_tone_vs_iti'), z = 'platform'; end
end

function dif = pairDiff(id)
% the difference the two bars are the pair of, and which way round it runs (fplot.metric_list pairOf): Tone
% preference = Tone - ITI, so a - b; Place preference = Reward - Platform, so b - a
if pairTone(id)
    dif = struct('sign', 1, 'label', 'tone minus ITI (%)', 'name', 'Tone preference');
else
    dif = struct('sign', -1, 'label', 'reward minus platform (%)', 'name', 'Place preference');
end
end
%

% SV, December 17, 2026: I added (the difference item a paired page is the pair of, from fplot.metric_list's own
% pairOf, so the right-hand plot can be worked out the way that page works it out)
function dId = pairOfId(id)
dId = '';
L = fplot.metric_list();
k = strcmp({L.id}, id);
if any(k) && isfield(L, 'pairOf'), dId = L(k).pairOf; end
end
%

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
% SV, December 17, 2026: I added (one word or the other, so the note reads properly for one mouse or several)
function w = ternaryWord(tf, a, b)
if tf, w = a; else, w = b; end
end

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

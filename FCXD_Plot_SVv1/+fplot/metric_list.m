function L = metric_list()
% FPLOT.METRIC_LIST  The behaviours in the Plot tab's left-hand menu, in order.
%
% Fields: id (for fplot.metric), name (menu text: one plain word where possible, Sam 2026-11-11),
% unit, section, needsZone (true = only makes sense for a zone; the menu then forces Platform when the zone
% is Whole box), yMax ([] = automatic), source (where the definition comes from), allZonesOnly (true = the zone doesn't
% change the number: only All zones can be picked, Platform and Reward are greyed; SV, November 30, 2026), signed (true =
% a difference that can be below 0, its y axis runs both ways with a 0 line; SV, December 5, 2026), paired and pairOf
% (true = the two numbers behind the difference pairOf, drawn as paired bars on their own; SV, December 5, 2026).
% 2026-11-19: merged with BK's PMA Lab 1.4.0 and Sam's pma_extractor_SVv12 (research note
% My Projects\FCXD Pipeline\FCXD_SVv1\notes\Plot add-on research (2026-11-19).md; since 2026-11-29 in Materials & Methods\
% PMA Software\FCXD Pipeline). Sam to confirm the list.
% Later (BK, not built): Success / Escape / Failure outcome, strategy states, freezing after an entry,
% 2-s tone timecourse, PCA.

L = [ ...
    item('freezing',       'Freezing',             '%',    'FREEZING', false, 100, 'BK 5.1 / 5.5 rate')
    item('freezing_where', 'Freezing where',       '%',    'FREEZING', true,  100, 'BK 5.5')
    item('bouts',          'Freezing bouts',       '#',    'FREEZING', false, [],  'new (not in BK)')
    % SV, November 29, 2026: I added the four (#/min) items, each right under its count (Sam: "for every metric that
    % is a count, there should also be a rate"; "it should label Entries (#/min)"): events in a bin's windows / those
    % windows' minutes (fplot.per_tone's weights)
    item('bouts_rate',     'Freezing bouts',       '#/min', 'FREEZING', false, [], 'Sam 2026-11-29: a rate per count')
    %
    item('bout_length',    'Bout length',          's',    'FREEZING', false, [],  'new (not in BK)')
    item('first_freeze',   'Time to first freeze', 's',    'FREEZING', false, [],  'new (not in BK)')
    item('zone_time',      'Time in zone',         '%',    'PLACE',    true,  100, 'BK 5.1, Sam''s report')
    item('on_at_start',    'In zone at tone start','%',    'PLACE',    true,  100, 'BK 5.2')
    item('zone_entries',   'Entries',              '#',    'PLACE',    true,  [],  'Sam''s report (visits)')
    item('zone_entries_rate', 'Entries',           '#/min', 'PLACE',   true,  [],  'Sam 2026-11-29: a rate per count')
    item('zone_latency',   'Time to zone',         's',    'PLACE',    true,  [],  'BK 5.2 (raw zone)')
    % SV, December 5, 2026: I added the two PREFERENCE items (Sam: "input ratio plots into the behavior tab. For
    % instance the cell paper showed a ratio of proportion of time on the platform versus in reward during ITI. And ...
    % the manuscript showed a ratio of proportion of time in reward during tone versus ITI. I think my previous scripts
    % also do this"). Gongwer et al. 2026 Cell Fig 1K-L and Sam's pma_extractor_SVv12 Reward Preference plot the
    % difference, Reward - Platform, so both are differences of % of time (his pick A in his place, 5-min timer):
    % (the same day, Sam: "can you just find better names for the menu on the left to describe these pages": each
    % paired page, "... vs ...", % of time, sits above its difference page, "... preference", % points, as in the
    % paper's left and right panels. The four were 'Reward - Platform' (%), 'Platform vs Reward' (%), 'Reward, tone -
    % ITI' (%), and 'Reward, tone vs ITI' (%), in the order reward_pref, platform_vs_reward, reward_tone_iti,
    % reward_tone_vs_iti)
    % SV, December 5, 2026: I added the two paired items (Sam: "the direct comparison plots between tone and ITI or
    % platform and reward that usually show up to the left of the plots you just made", then "should have their own
    % tab because their units are different": the two numbers behind each difference, % of time, as their own items)
    item('platform_vs_reward', 'Platform vs reward', '%', 'PREFERENCE', false, 100, ...
         'Gongwer et al. 2026 Cell Fig 1K-L, left panels')
    %
    % (and short enough for the menu's width, about 26 characters with the unit: Tone preference; "Tone reward
    % preference  (% points)" put a sideways scrollbar under the menu. The unit was '% pts', then Sam: "what does % pts
    % mean?" and "Yes, plain (%)": plain %, the 0 line and How it's calculated say it is a difference)
    % (then Sam: "rename this one i mean Reward preference (% pts)", to "Place preference (%)"; was 'Reward preference')
    item('reward_pref',    'Place preference', '%', 'PREFERENCE', false, [], ...
         'Gongwer et al. 2026 Cell Fig 1K-L, right panels (Reward - Platform); Sam''s pma_extractor_SVv12 Reward Preference')
    item('reward_tone_vs_iti', 'Reward, tone vs ITI', '%', 'PREFERENCE', false, 100, ...
         'Sam 2026-12-05, the paired comparison behind Tone preference')   % SV, December 5, 2026: I added
    item('reward_tone_iti', 'Tone preference', '%', 'PREFERENCE', false, [], ...
         'Sam 2026-12-05 (the lab manuscript''s reward in tones vs ITIs), as a difference like Place preference')
    % SV, December 5, 2026: I added (Sam: "what about Platform, tone vs ITI (%)": the same paired page on the platform)
    item('platform_tone_vs_iti', 'Platform, tone vs ITI', '%', 'PREFERENCE', false, 100, ...
         'Sam 2026-12-05, Reward, tone vs ITI on the platform')
    %
    %
    item('speed',         'Speed',                'cm/s', 'MOVEMENT', false, [],  'Sam''s report')
    item('distance',       'Distance',             'm',    'MOVEMENT', false, [],  'Sam''s report')
    item('pokes',          'Pokes',                '#',    'REWARD',   false, [],  'reward log')
    item('pokes_rate',     'Pokes',                '#/min', 'REWARD',  false, [],  'Sam 2026-11-29: a rate per count')
    item('rewards',        'Rewards',              '#',    'REWARD',   false, [],  'reward log')
    item('rewards_rate',   'Rewards',              '#/min', 'REWARD',  false, [],  'Sam 2026-11-29: a rate per count')
    item('shocks_avoided', 'Shocks avoided',       '%',    'SHOCK',    false, 100, 'Run tab rule')
    ];
% SV, November 30, 2026: I added (Sam: "you need to think about each behavior and whether it is possible to separate the
% plots by reward and platform ROIs, or whether they should only be All zones. for instance shocks avoided doesn't make
% sense to separate by ROI ... reward pokes # doesn't have anything to do with ROI"; then his look A, greyed out).
% allZonesOnly = true: the number doesn't depend on where the mouse is, so only All zones can be picked. Pokes and
% Rewards come from the reward port's log, Shocks avoided always uses the platform, Distance was whole box already
% (Sam, 2026-11-26). Time to first freeze (per zone it mixes the walk to the zone with the wait to freeze) and Speed (in
% step with Distance) too: Sam on the mock-up with all 8, "this looks good".
% SV, December 5, 2026: I changed
% allOnly = {'first_freeze', 'speed', 'distance', 'pokes', 'pokes_rate', 'rewards', 'rewards_rate', 'shocks_avoided'};
% to this (+ the PREFERENCE items: both zones are in the number):
% SV, December 5, 2026: I changed (+ the two paired items, the same day)
% allOnly = {'first_freeze', 'speed', 'distance', 'pokes', 'pokes_rate', 'rewards', 'rewards_rate', 'shocks_avoided', ...
%     'reward_pref', 'reward_tone_iti'};
% to this:
allOnly = {'first_freeze', 'speed', 'distance', 'pokes', 'pokes_rate', 'rewards', 'rewards_rate', 'shocks_avoided', ...
    'reward_pref', 'reward_tone_iti', 'platform_vs_reward', 'reward_tone_vs_iti', 'platform_tone_vs_iti'};   % (+ platform)
%
%
for k = 1:numel(L)
    L(k).allZonesOnly = any(strcmp(L(k).id, allOnly));
end
%
% SV, December 5, 2026: I added (signed = a difference that can go below 0: its y axis runs both ways, with a 0 line)
for k = 1:numel(L)
    L(k).signed = any(strcmp(L(k).id, {'reward_pref', 'reward_tone_iti'}));
end
%
% SV, December 5, 2026: I added (paired = the two numbers behind a difference, drawn as paired bars on their own;
% pairOf = that difference's id, whose per-tone numbers fill the view's tables)
for k = 1:numel(L)
    L(k).paired = any(strcmp(L(k).id, {'platform_vs_reward', 'reward_tone_vs_iti', 'platform_tone_vs_iti'}));
    L(k).pairOf = '';
end
L(strcmp({L.id}, 'platform_vs_reward')).pairOf = 'reward_pref';
L(strcmp({L.id}, 'reward_tone_vs_iti')).pairOf = 'reward_tone_iti';
L(strcmp({L.id}, 'platform_tone_vs_iti')).pairOf = 'platform_tone_iti';   % (no menu item: fplot.per_tone knows it)
%
end

function s = item(id, name, unit, section, needsZone, yMax, source)
s = struct('id', id, 'name', name, 'unit', unit, 'section', section, 'needsZone', needsZone, 'yMax', yMax, ...
    'source', source);
end

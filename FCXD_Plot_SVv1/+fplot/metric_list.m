function L = metric_list()
% FPLOT.METRIC_LIST  The behaviours in the Plot tab's left-hand menu, in order.
%
% Fields: id (for fplot.metric), name (menu text: one plain word where possible, Sam 2026-11-11),
% unit, section, needsZone (true = only makes sense for a zone; the menu then forces Platform when the zone
% is Whole box), yMax ([] = automatic), source (where the definition comes from), allZonesOnly (true = the zone doesn't
% change the number: only All zones can be picked, Platform and Reward are greyed; SV, November 30, 2026).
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
    item('speed',          'Speed',                'cm/s', 'MOVEMENT', false, [],  'Sam''s report')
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
allOnly = {'first_freeze', 'speed', 'distance', 'pokes', 'pokes_rate', 'rewards', 'rewards_rate', 'shocks_avoided'};
for k = 1:numel(L)
    L(k).allZonesOnly = any(strcmp(L(k).id, allOnly));
end
%
end

function s = item(id, name, unit, section, needsZone, yMax, source)
s = struct('id', id, 'name', name, 'unit', unit, 'section', section, 'needsZone', needsZone, 'yMax', yMax, ...
    'source', source);
end

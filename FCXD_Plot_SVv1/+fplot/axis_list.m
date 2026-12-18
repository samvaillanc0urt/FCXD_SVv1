function [A, P] = axis_list()
% FPLOT.AXIS_LIST  The measures either axis of Avoidance vs reward can show, and the pairs to start from.
%
%   [A, P] = fplot.axis_list()
%   A  struct array, one choosable axis each
%        id      short name kept in the settings file
%        name    menu text
%        metric  an fplot.metric_list id
%        period  'tone', 'iti' or 'toneiti' (fplot.windows / fplot.per_tone)
%        zone    '', 'platform' or 'reward'
%        label   the axis's words on the plot
%        top     a fixed top for the axis ([] = a round number above the data)
%   P  struct array, the ready-made pairs (Sam, 2026-12-16: "i can have some common coparisons to preselect")
%        id, name, x, y   (x and y are A ids)
%
% Every measure here is one the Behavior menu already calculates, read over the whole day (the "All tones" bin), so
% a dot is one mouse on one day.
%
% SV, December 16, 2026: I added this file (Sam: "can i chose what to plot on each axis? i can have some common
% coparisons to preselect").

A = [ ...
    ax('avoided',      'Shocks avoided (%)',              'shocks_avoided', 'tone',   '',         'Shocks avoided (%)', 100)
    ax('reward_iti',   'Reward zone, ITI (% of time)',    'zone_time',      'iti',    'reward',   'Reward zone during the ITI (% of time)', [])
    ax('reward_tone',  'Reward zone, tone (% of time)',   'zone_time',      'tone',   'reward',   'Reward zone during the tone (% of time)', [])
    ax('platform_tone', 'Platform, tone (% of time)',     'zone_time',      'tone',   'platform', 'Platform during the tone (% of time)', [])
    ax('platform_iti', 'Platform, ITI (% of time)',       'zone_time',      'iti',    'platform', 'Platform during the ITI (% of time)', [])
    ax('entries_reward_iti', 'Reward entries, ITI (#/min)', 'zone_entries_rate', 'iti', 'reward', 'Reward zone entries during the ITI (#/min)', [])
    ax('entries_platform_tone', 'Platform entries, tone (#/min)', 'zone_entries_rate', 'tone', 'platform', 'Platform entries during the tone (#/min)', [])
    ax('rewards_iti',  'Rewards, ITI (#/min)',            'rewards_rate',   'iti',    '',         'Rewards during the ITI (#/min)', [])
    ax('pokes_iti',    'Pokes, ITI (#/min)',              'pokes_rate',     'iti',    '',         'Pokes during the ITI (#/min)', [])
    ax('freezing_tone', 'Freezing, tone (%)',             'freezing',       'tone',   '',         'Freezing during the tone (%)', 100)
    ax('freezing_iti', 'Freezing, ITI (%)',               'freezing',       'iti',    '',         'Freezing during the ITI (%)', 100)
    ax('speed_tone',   'Speed, tone (cm/s)',              'speed',          'tone',   '',         'Speed during the tone (cm/s)', [])
    ax('place_pref_tone', 'Place preference, tone (%)',   'reward_pref',    'tone',   '',         'Reward minus platform during the tone (% of time)', [])
    ax('time_to_platform', 'Time to the platform, tone (s)', 'zone_latency', 'tone',  'platform', 'Time to reach the platform in the tone (s)', [])
    ];

P = [ ...
    pr('avoid_reward',  'Avoidance vs reward seeking', 'reward_iti',       'avoided')
    pr('avoid_platform', 'Avoidance vs time on the platform', 'platform_tone', 'avoided')
    pr('avoid_speed',   'Avoidance vs how fast it gets there', 'time_to_platform', 'avoided')
    pr('reward_tone_iti', 'Reward zone, tone against ITI', 'reward_iti',   'reward_tone')
    pr('avoid_freezing', 'Avoidance vs freezing',      'freezing_tone',    'avoided')
    ];
end

function s = ax(id, name, metric, period, zone, label, top)
s = struct('id', id, 'name', name, 'metric', metric, 'period', period, 'zone', zone, 'label', label, 'top', top);
end

function s = pr(id, name, x, y)
s = struct('id', id, 'name', name, 'x', x, 'y', y);
end

% SV, December 5, 2026: I changed
% function L = event_list()
% to this (the TMS tab's events, Sam: "add a tab to only the photometry tab for traces collected during TMS"):
function L = event_list(which)
%
% FPHOT.EVENT_LIST  The events in the Photometry view's left-hand menu, in order, with their default windows.
%
%   L = fphot.event_list()          the PMA tab's events (as before 1.1.3)
%   L = fphot.event_list('tms')     the TMS tab's (1.1.3): TMS train, Whole session
%   L = fphot.event_list('all')     both
%
% Fields
%   id        for fphot.events
%   name      menu text (Sam's simple names)
%   section   menu heading
%   rows      {1 x r} the event's sides, one plot row each (e.g. entry, exit)
%   pre, post seconds of trace before and after the event (Sam's TRANGE_pre, TRANGE_post)
%   base      baseline window [from to] in s RELATIVE TO THE EVENT. The scripts count it from the window's start
%             (BASELINE_PER = base + pre); fphot.trials converts.
%   auc       AUC window [from to] in s relative to the event (AUC_RANGE)
%   when      true = the When menu applies (events that are not tones: During tones, Between tones, ...)
%   tones     true = the event is a tone itself, so the Tones menu picks which tones
%   conflictOnly  true = only on Train and Retr days (needs shock windows)
%   source    where the rule and the windows come from
%   auc2      (1.1.3) a second AUC window, [] = none (TMS train: Sam's v8 AUC_WIN2)
%   tab       (1.1.3) 'pma' or 'tms'
%
% Windows = Sam's per-behaviour defaults in PMA_photometry_complete_SVv1 (behaviorDefaults, 2026-08-13 and 09-09).
% Events Sam's pipeline didn't have got windows picked by Claude on 2026-12-02 (night, listed for Sam to confirm).
%
% SV, December 2, 2026: I added this file (FCXD_Plot_SVv1.1.0, the Photometry view; Sam: "Yes, look B").

L = [ ...
    % SV, December 3, 2026: I changed
    % item('tone',          'Tone onset',                    'TONE',     {'Every tone'}, ...
    %      10, 50, [-10 0], [0 28], false, true, false, 'Sam''s Tone Onset windows')
    % item('tone_platform', 'Tone onset, on vs off platform', 'TONE',    {'On platform at tone start', 'Off platform at tone start'}, ...
    %      10, 50, [-10 0], [0 28], false, true, false, 'Sam''s tone_on_vs_off_platform')
    % to this (Sam: "for the tone onset behavior, this one is better. you can get rid of the behavior listed right above
    % this one, and call this one tone onset". fphot.events still knows 'tone', for the engine check):
    item('tone_platform', 'Tone onset',                    'TONE',     {'On platform at tone start', 'Off platform at tone start'}, ...
         10, 50, [-10 0], [0 28], false, true, false, 'Sam''s tone_on_vs_off_platform')
    %
    item('tone_shock',    'Shocked vs avoided',            'TONE',     {'Shocked', 'Avoided'}, ...
         10, 80, [-10 0], [28 38], false, true, true, 'Sam''s tone_shock_vs_noshock; verdict = the Plot tab''s Shocks avoided')
    % SV, December 3, 2026: I changed
    % item('platform',      'Platform entry and exit',       'PLACE',    {'Platform entry', 'Platform exit'}, ...
    %      10, 30, [-10 -5], [0 20], true, false, false, 'Sam''s platform_entry_exit')
    % item('reward_zone',   'Reward zone entry and exit',    'PLACE',    {'Reward zone entry', 'Reward zone exit'}, ...
    %      10, 30, [-10 -5], [0 20], true, false, false, 'new: platform_entry_exit''s rules on the reward zone')
    % to this (Sam: "we might need to breakup platform entry and exit into 2. So plat entry should show the top plot
    % during tone and the bottom plot during iti. and same for reward entry exit. get rid of the word 'zone'". The
    % rows are the When menu's During tones and Between tones, so When doesn't apply; fphot.events still knows
    % 'platform' and 'reward_zone', for the engine check):
    item('platform_entry', 'Platform entry',               'PLACE',    {'During tones', 'Between tones'}, ...
         10, 30, [-10 -5], [0 20], false, false, false, 'Sam''s platform_entry_exit, split by his epochs')
    item('platform_exit',  'Platform exit',                'PLACE',    {'During tones', 'Between tones'}, ...
         10, 30, [-10 -5], [0 20], false, false, false, 'Sam''s platform_entry_exit, split by his epochs')
    item('reward_entry',   'Reward entry',                 'PLACE',    {'During tones', 'Between tones'}, ...
         10, 30, [-10 -5], [0 20], false, false, false, 'new: platform_entry_exit''s rules on the reward area')
    item('reward_exit',    'Reward exit',                  'PLACE',    {'During tones', 'Between tones'}, ...
         10, 30, [-10 -5], [0 20], false, false, false, 'new: platform_entry_exit''s rules on the reward area')
    %
    % SV, December 4, 2026: I changed
    % item('reward',        'Reward given',                  'REWARD',   {'Reward given'}, ...
    %      10, 50, [-10 0], [0 10], true, false, false, 'Sam''s reward (times from FCXD''s reward log)')
    % to this (Sam: "on conflict days, reward given can be seperated into tone and iti": rows During tones and Between
    % tones, as the entries and exits, so When doesn't apply; fphot.events still knows 'reward', for the engine check):
    item('reward_given',  'Reward given',                  'REWARD',   {'During tones', 'Between tones'}, ...
         10, 50, [-10 0], [0 10], false, false, false, 'Sam''s reward (times from FCXD''s reward log), split by his epochs')
    %
    % SV, December 4, 2026: I changed
    % item('poke',          'Poke',                          'REWARD',   {'Poke'}, ...
    %      10, 50, [-10 0], [0 10], true, false, false, 'new: reward''s windows')
    % to this (Sam: "Yes, Poke too", split as Reward given; fphot.events still knows 'poke'):
    item('pokes',         'Poke',                          'REWARD',   {'During tones', 'Between tones'}, ...
         10, 50, [-10 0], [0 10], false, false, false, 'new: reward''s windows, split by his epochs')
    %
    item('freezing',      'Freezing onset and end',        'FREEZING', {'Freezing onset', 'Freezing end'}, ...
         10, 20, [-10 -5], [0 5], true, false, false, 'new: windows picked 2026-12-02, Sam to confirm')
    item('session',       'Whole session',                 'ONE MOUSE', {}, ...
         0, 0, [0 0], [0 0], false, false, false, 'new: one mouse, one day')
    ];
% SV, December 5, 2026: I added (the TMS tab; windows = Sam's Photometry_Analysis_TMS_SVv8: TRANGE_pre 2, TRANGE_post
% 8, baseline [-2 0], AUC_WIN1 [0 4], AUC_WIN2 [4 8]; Whole session = his whole-session page, 5 s baseline, 2-min bins)
T = [ ...
    % SV, December 7, 2026: I changed
    % item('tms_train',     'TMS train',                     'TMS',      {'Every train'}, ...
    %      2, 8, [-2 0], [0 4], false, false, false, 'Sam''s Photometry_Analysis_TMS_SVv8')
    % to this (Sam: "For the TMS train, default the AUC to be the entire 0 to 8 seconds and default the AUC2 to be 0 to
    % 4 seconds", then "Also default the baseline to be minus 1.5 to minus 0.5"; the trace stays v8's -2 to 8 s):
    item('tms_train',     'TMS train',                     'TMS',      {'Every train'}, ...
         2, 8, [-1.5 -0.5], [0 8], false, false, false, 'Sam''s Photometry_Analysis_TMS_SVv8')
    %
    % SV, December 7, 2026: I changed
    % item('tms_session',   'Whole session',                 'TMS',      {}, ...
    %      0, 0, [0 0], [0 0], false, false, false, 'Sam''s Photometry_Analysis_TMS_SVv8, whole-session page')
    % to this (its baseline is now Sam's to set, from v8's 5 s before the first train):
    % SV, December 7, 2026: I changed
    % item('tms_session',   'Whole session',                 'TMS',      {}, ...
    %      0, 0, [-5 0], [0 0], false, false, false, 'Sam''s Photometry_Analysis_TMS_SVv8, whole-session page')
    % to this (Sam, on his Baseline row of -70 to -10 s: "set these baselines as default For a whole session"):
    item('tms_session',   'Whole session',                 'TMS',      {}, ...
         0, 0, [-70 -10], [0 0], false, false, false, 'Sam''s Photometry_Analysis_TMS_SVv8, whole-session page')
    %
    %
    % SV, December 7, 2026: I added (Sam: "Yes, A, but I want to be able to change the bins, so just call it binned.
    % You can do 1min, 2min, 5min bins": TMS train's trials and windows, the trains grouped by time or the first ten
    % one by one, option A of tms_new_metrics_where_mockups_A-C)
    % SV, December 10, 2026: I changed
    % item('tms_binned',    'Binned',                        'TMS',      {'Every train'}, ...
    %      2, 8, [-1.5 -0.5], [0 8], false, false, false, 'Sam''s TMS train windows, the trains in time bins')
    % to this (Sam: "for the binned tab, call it TMS train binned"):
    item('tms_binned',    'TMS train binned',              'TMS',      {'Every train'}, ...
         2, 8, [-1.5 -0.5], [0 8], false, false, false, 'Sam''s TMS train windows, the trains in time bins')
    %
    % SV, December 7, 2026: I changed
    % item('tms_first',     'First 10 trains',               'TMS',      {'Every train'}, ...
    %      2, 8, [-1.5 -0.5], [0 8], false, false, false, 'Sam''s TMS train windows, the first ten trains')
    % to this (Sam: "Don't they all come right after each other so they can all go on one plot and a longer baseline
    % at the beginning? ... more like the whole session Plot": one trace, z-scored once to Whole session's baseline,
    % with each train's AUC 0-8 s and AUC 2 0-4 s on it; no trace window, as Whole session):
    item('tms_first',     'First 10 trains',               'TMS',      {}, ...
         0, 0, [-70 -10], [0 8], false, false, false, 'Whole session''s baseline, the first ten trains on one trace')
    %
    %
    ];
% SV, December 7, 2026: I changed
% T(1).auc2 = [4 8];
% to this (Sam's new default, above):
T(1).auc2 = [0 4];
%
T(3).auc2 = [0 4]; T(4).auc2 = [0 4];             % SV, December 7, 2026: I added (Binned and First 10 trains, as TMS train)
[T.tab] = deal('tms');
if nargin < 1, which = 'pma'; end
switch which
    case 'tms', L = T;
    case 'all', L = [L; T];
end
%
end

% SV, December 5, 2026: I changed
% function s = item(id, name, section, rows, pre, post, base, auc, when, tones, conflictOnly, source)
% s = struct('id', id, 'name', name, 'section', section, 'rows', {rows}, 'pre', pre, 'post', post, 'base', base, ...
%     'auc', auc, 'when', when, 'tones', tones, 'conflictOnly', conflictOnly, 'source', source);
% end
% to this (+ auc2 and tab, 1.1.3):
function s = item(id, name, section, rows, pre, post, base, auc, when, tones, conflictOnly, source)
s = struct('id', id, 'name', name, 'section', section, 'rows', {rows}, 'pre', pre, 'post', post, 'base', base, ...
    'auc', auc, 'when', when, 'tones', tones, 'conflictOnly', conflictOnly, 'source', source, 'auc2', [], 'tab', 'pma');
end
%

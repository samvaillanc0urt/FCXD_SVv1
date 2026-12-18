function [secs, head] = explain(V, opts)
% FPLOT.EXPLAIN  How the plots shown were calculated, in plain words: one section per choice.
%
%   [secs, head] = fplot.explain(V)          V = the view shown (fplot.view_data result)
%   [secs, head] = fplot.explain(V, opts)    opts.csDur, opts.usDur (s): the tone and shock lengths, for the
%                                            Retr window of Shocks avoided (left out of the text when unknown)
%
% secs  struct array, fields title and text (paragraphs separated by newlines), in this order
%         1 the behavior   2 the bins   3 the zone   4 Tone ON / Tone OFF   5 the lines, band, and bars
% head  one line naming the view (behavior, days, bins, zone, mice)
%
% Every sentence restates a rule in the code, so a change of rule needs a change here too:
%   behaviors  fplot.metric (and fplot.read_session for zones, pokes, rewards, shocks)
%   freezing   FcxdLiveTracker (FCXD_SVv1): speed < 0.52 cm/s, 10 of the last 32 tracked frames, runs >= 0.9 s
%   speed      FcxdLiveTracker: distance moved over the last 0.25 s / that time
%   bins       fplot.bins + fplot.view_data (per tone first, then the mean, NaN left out)
%   windows    fplot.windows      plot   fplot.draw_view (mean, SEM band, bars of each mouse's day mean)
% Sam's writing rules: no colons, semicolons or dashes in the text; Oxford comma; acronyms spelt out.
%
% SV, November 26, 2026: I added this file (FCXD_Plot_SVv1.0.2, Sam: "there needs to be another button that opens
% an info tab on how that data was calculated ... 1 explaining what freezing % means and how it is calculated, 1
% explaining how the 3 tone bins are found and used for the calculations, and 1 explaining how all zones in
% calculated like which zones it uses or whether its using the freezing across the entire box").

if nargin < 2, opts = struct(); end
it = V.item;
z = '';
if ~isempty(V.zones), z = V.zones{1}; end
zn = zoneWords(z);

FRZ = ['Freezing is marked live by the Run tab''s tracker, with the same rule as PMA_Analysis. A tracked frame ' ...
    'is a candidate when the mouse moves slower than 0.52 cm/s. It counts as freezing when at least 10 of the ' ...
    'last 32 tracked frames are candidates, in a stretch that lasts at least 0.9 s. Speed is how far the middle ' ...
    'of the back moved over the last 0.25 s, divided by that time.'];
WEIGHT = ['The tracker skips video frames when the computer is busy, so each tracked frame stands for the time ' ...
    'until the next one. Every percent is a share of video time.'];
SPEED = 'Speed is how far the middle of the back moved over the last 0.25 s, divided by that time.';

% ------------------------------------------------------------------ 1. the behavior
switch it.id
    case 'freezing'
        if isempty(z)
            t = {'The percent of the window the mouse spent freezing, anywhere in the box.', FRZ, WEIGHT};
        else
            t = {sprintf(['The freezing rate in the %s. Of the time the mouse spent in the %s during the window, ' ...
                'the percent it spent freezing. Empty when the mouse was never in the %s during that window.'], ...
                zn, zn, zn), FRZ, WEIGHT};
        end
    case 'freezing_where'
        t = {sprintf(['Of all the time the mouse spent freezing in the window, the percent it spent in the %s. ' ...
            'Empty when the mouse didn''t freeze in that window.'], zn), FRZ, WEIGHT};
    case 'bouts'
        t = {[sprintf('How many freezing stretches start in the window%s. ', inZone(z, zn)) ...
            'A stretch that runs on past the window''s end still counts.'], FRZ};
    case 'bout_length'
        t = {[sprintf('The average length, in seconds, of the freezing stretches that start in the window%s. ', ...
            inZone(z, zn)) 'A stretch that runs on past the window''s end counts at its full length. Empty when ' ...
            'none starts in the window.'], FRZ};
    case 'first_freeze'
        if isempty(z), where = ''; else, where = [' in the ' zn]; end
        t = {sprintf(['Seconds from the window''s start to the first freezing frame%s. Empty when the mouse ' ...
            'didn''t freeze%s in the window.'], where, strrep(where, [' in the ' zn], ' there')), FRZ};
    case 'zone_time'
        t = {sprintf('The percent of the window the mouse spent in the %s.', zn), WEIGHT};
    % SV, December 5, 2026: I added (Sam's ratio plots)
    % (the same day, after Sam's rename of the four pages: the texts name them Reward preference, Tone preference,
    % Platform vs reward, and Reward, tone vs ITI, and give the differences in percentage points. They said "Reward minus
    % Platform" and "Reward, tone minus ITI" where those names are now, and "in percent rather than fractions")
    case 'reward_pref'
        t = {['The percent of the window the mouse spent in the reward zone minus the percent it spent on the ' ...
            'platform, in percentage points. It runs from 100 (all of the window in the reward zone) to minus 100 ' ...
            '(all of it on the platform), and 0 means as much time in one as in the other. This is the reward ' ...
            'preference of Gongwer et al. 2026 (Cell, Fig 1K and 1L, right) and of your pma_extractor_SVv12 (Reward ' ...
            'minus Platform), in percentage points rather than fractions. Time in neither zone counts toward neither. ' ...
            'Platform vs reward shows the two numbers it is made of. This page is Place preference.'], WEIGHT};
    case 'reward_tone_iti'
        % SV, December 10, 2026: I changed
        % t = {['For each tone, the percent of the tone the mouse spent in the reward zone minus the percent of the ' ...
        %     'ITI after it spent there, in percentage points. Above 0, the mouse was in the reward zone more during ' ...
        %     'the tone. Below 0, more during the ITI. It is a difference, like Place preference, not a ratio, so a ' ...
        %     'tone with no reward time still gives a number. Reward, tone vs ITI shows the two numbers it is made of.'], WEIGHT};
        % to this (1.5.1: the reward zone's row and the platform's):
        % SV, December 17, 2026: I changed
        % t = {['For each tone, the percent of the tone the mouse spent in the zone minus the percent of the ITI after ' ...
        %     'it spent there, in percentage points. The top row is the reward zone and the bottom row is the platform. ' ...
        %     'Above 0, the mouse was in that zone more during the tone. Below 0, more during the ITI. It is a ' ...
        %     'difference, like Place preference, not a ratio, so a tone with no time in the zone still gives a ' ...
        %     'number. Reward, tone vs ITI and Platform, tone vs ITI show the numbers it is made of.'], WEIGHT};
        % to this (the whole statement rewritten, not one line of it: Reward, tone vs ITI and Platform, tone vs ITI
        % left the menu on Sam's word, and Tone vs ITI shows the same two numbers):
        t = {['For each tone, the percent of the tone the mouse spent in the zone minus the percent of the ITI after ' ...
            'it spent there, in percentage points. The top row is the reward zone and the bottom row is the platform. ' ...
            'Above 0, the mouse was in that zone more during the tone. Below 0, more during the ITI. It is a ' ...
            'difference, like Place preference, not a ratio, so a tone with no time in the zone still gives a ' ...
            'number. Tone vs ITI shows the numbers it is made of.'], WEIGHT};
        %
        %
    % (then Sam renamed Reward preference to Place preference: "like Reward preference" above and "behind Reward
    % preference" below now say Place preference, and its own text names it)
    %
    % SV, December 5, 2026: I added (the paired items, Sam's "their own tab because their units are different")
    case 'platform_vs_reward'
        t = {['The percent of each window the mouse spent on the platform (the light bar) and in the reward zone ' ...
            '(the full bar), side by side, with a line joining each mouse''s two. These are the two numbers behind ' ...
            'Place preference, as in the left panels of Gongwer et al. 2026 (Cell, Fig 1K and 1L).'], WEIGHT};
    case 'reward_tone_vs_iti'
        t = {['The percent of the tones the mouse spent in the reward zone (the light bar) and the percent of the ' ...
            'ITIs after them (the full bar), side by side, with a line joining each mouse''s two. These are the ' ...
            'two numbers behind Tone preference.'], WEIGHT};
    % SV, December 5, 2026: I added (Sam: "what about Platform, tone vs ITI (%)")
    case 'platform_tone_vs_iti'
        t = {['The percent of the tones the mouse spent on the platform (the light bar) and the percent of the ITIs ' ...
            'after them (the full bar), side by side, with a line joining each mouse''s two. It is Reward, tone vs ' ...
            'ITI on the platform instead of the reward zone.'], WEIGHT};
    % SV, December 17, 2026: I added (this page had no text of its own, so it fell through to the default one. Sam
    % asked for it on 12-16 and renamed it Tone vs ITI on 12-17, which makes it the tone against ITI page)
    case 'zone_tone_vs_iti'
        t = {['The percent of the tones the mouse spent in a zone (the light bar) and the percent of the ITIs after ' ...
            'them (the full bar), side by side, with a line joining each mouse''s two. The top row is the platform ' ...
            'and the bottom row is the reward zone. Beside each row is its preference index, the tone minus the ITI ' ...
            'for every group and day, which is what Tone preference plots. On a habituation day no tone plays, so its ' ...
            'two bars become one bar of the pooled window and the index leaves that day out.'], WEIGHT};
    %
    %
    %
    case 'on_at_start'
        t = {sprintf(['Whether the mouse was in the %s when the window started, 100 for yes and 0 for no. It ' ...
            'uses the last tracked frame at or before the window''s first frame. Averaged over tones, it is the ' ...
            'percent of tones the mouse began in the %s.'], zn, zn)};
    case 'zone_entries'
        t = {sprintf(['How many visits to the %s start in the window. A visit counts only when the mouse stays ' ...
            'in for at least 1 s, and stepping out for less than 1 s doesn''t end it. This is the Run tab''s ' ...
            'rule.'], zn)};
    case 'zone_latency'
        t = {sprintf(['Seconds from the window''s start to the first frame in the %s, 0 when the mouse is ' ...
            'already there. Empty when it doesn''t get there in the window.'], zn)};
    case 'speed'
        if isempty(z), where = ''; else, where = [' in the ' zn]; end
        t = {sprintf('The mouse''s average speed in cm/s, weighted by time, over the frames where it was found%s.', ...
            where), SPEED};
    case 'distance'
        t = {['How far the mouse walked, in meters, by the Run tab''s rule. A step counts once the middle of the ' ...
            'back is more than 0.5 cm from the last counted point, so a still mouse''s jitter adds nothing. When ' ...
            'tracking is lost, or the point jumps further than the tracker allows between frames, counting starts ' ...
            'again from the new point.']};
        if ~isempty(z), t{end + 1} = 'The zone doesn''t change this number. It is always the whole box.'; end
    case 'pokes'
        t = {['How many nose pokes start in the window, from the reward Arduino''s log. A poke is the port''s ' ...
            'infrared beam being broken.' onlyInZone(z, zn, 'pokes')]};
    case 'rewards'
        t = {['How many rewards were given in the window, from the reward Arduino''s log. A reward is the pump ' ...
            'turning on and then off.' onlyInZone(z, zn, 'rewards')]};
    % SV, November 29, 2026: I added (the (#/min) items; Sam: "for every metric that is a count, there should also be
    % a rate")
    case {'bouts_rate', 'zone_entries_rate', 'pokes_rate', 'rewards_rate'}
        RATE = ['A bin adds up the events of its windows and divides by their minutes, so a long window counts for ' ...
            'more than a short one. That puts a 30 s tone and a longer ITI on the same scale.'];
        switch it.id
            case 'bouts_rate'
                t = {sprintf('How many freezing stretches start in the window%s, per minute of the window.', ...
                    inZone(z, zn)), RATE, FRZ};
            case 'zone_entries_rate'
                t = {sprintf(['How many visits to the %s start in the window, per minute of the window. A visit ' ...
                    'counts only when the mouse stays in for at least 1 s, and stepping out for less than 1 s ' ...
                    'doesn''t end it. This is the Run tab''s rule.'], zn), RATE};
            case 'pokes_rate'
                t = {['How many nose pokes start in the window, per minute of the window, from the reward ' ...
                    'Arduino''s log.' onlyInZone(z, zn, 'pokes')], RATE};
            otherwise
                t = {['How many rewards were given in the window, per minute of the window, from the reward ' ...
                    'Arduino''s log.' onlyInZone(z, zn, 'rewards')], RATE};
        end
    %
    case 'shocks_avoided'
        retr = 'Retrieval has no shocks, so the window is the part of the tone where training''s shock came';
        if isfield(opts, 'csDur') && isfield(opts, 'usDur') && ~isempty(opts.csDur) && ~isempty(opts.usDur)
            retr = sprintf('%s, %g to %g s after the tone starts', retr, opts.csDur - opts.usDur, opts.csDur);
        end
        t = {['For each tone, 100 when the mouse avoided the shock and 0 when it didn''t. Averaged over tones, it ' ...
            'is the percent of shocks avoided.'], ...
            ['The mouse avoided the shock when every tracked frame from 0.5 s before the shock to its end is on the ' ...
            'platform, with no break in tracking longer than 0.5 s. A break that long counts as shocked. A tone ' ...
            'with no tracked frame in that stretch is left out. This is the Run tab''s rule.'], ...
            ['On training days the shock times are the rig''s own log of the shock. ' retr '. It''s timed from ' ...
            'the tone''s start, because the tone always plays for its full length.']};
    otherwise
        t = {sprintf('%s (%s).', it.name, it.unit)};
end
secs = section(sprintf('%s (%s)', it.name, it.unit), t);

% ------------------------------------------------------------------ 2. the bins
% SV, November 29, 2026: I added (a (#/min) item's bin is weighted by minutes, said after the bins text below)
rateBins = '';
if endsWith(it.id, '_rate')
    rateBins = [' For a per-minute behavior the bin adds up its tones'' events and divides by their minutes, ' ...
        'rather than averaging the per-minute numbers.'];
end
%
% SV, December 17, 2026: I added (Sam's bin buttons on the Preference pages: there the Bins cell says WHICH tones are
% in the analysis, not how to group them, so "How it's calculated" has to say which ones were used)
if isfield(V, 'usesBins') && V.usesBins
    picked = 'every tone of the day';
    if isfield(V, 'binPick') && ~isempty(V.binPick)
        [~, bl] = fplot.bins(9, 'three');
        k = find(logical(V.binPick));
        k = k(k <= numel(bl));
        if ~isempty(k), picked = ['tones ' strjoin(bl(k), ', ') ' only']; end
    end
    secs(end + 1) = section('Which tones', {sprintf(['This page uses %s. The bin buttons pick them, and several can ' ...
        'be on at once. Every number here, the bars, the preference index and the numbers table, comes from the ' ...
        'same tones. The bins stop at tone 9, so on a day with more tones the later ones are in the page only ' ...
        'when every bin is on.'], picked)});
end
%
switch V.bins
    case 'each'
        secs(end + 1) = section('Each tone', {'Every tone is its own point, numbered in the order the tones played that day.'});
    case 'three'
        secs(end + 1) = section('3-tone bins', {['The day''s tones go in groups of three, tones 1 to 3, 4 to 6, and ' ...
            '7 to 9. For each mouse the behavior is worked out for every tone on its own, then the three numbers ' ...
            'are averaged into one point. A tone with no number, because nothing was tracked, is left out of that ' ...
            'average. When the tones don''t divide by three, the last group is smaller (8 tones give 1 to 3, 4 to 6, ' ...
            'and 7 to 8).']});
    % SV, December 9, 2026: I added (FCXD_Plot_SVv1.5.0, Session bins, Sam's mock-up A picked in his place)
    case 'session'
        secs(end + 1) = section('Session', {['The whole recording is one window, from the video''s first frame to ' ...
            'its last, so each mouse has one point per day. Tones play no part, so it works on a day without tones, ' ...
            'such as an open field day, and on any other day.']});
    %
    otherwise
        secs(end + 1) = section('All tones', {['All of the day''s tones become one point per mouse. For each mouse ' ...
            'the behavior is worked out for every tone on its own, then averaged. A tone with no number, because ' ...
            'nothing was tracked, is left out.']});
end
secs(end).text = [secs(end).text rateBins];      % SV, November 29, 2026: I added

% ------------------------------------------------------------------ 3. the zone
if strcmp(it.id, 'shocks_avoided')
    % SV, November 30, 2026: I changed
    % secs(end + 1) = section('Platform, always', {['Shocks avoided always uses the platform, whichever zone button is ' ...
    %     'picked. The mouse is on the platform when the middle of its back is inside the platform outline saved ' ...
    %     'with each session.']});
    % to this (Sam, 2026-11-30: Shocks avoided is All zones only, the other buttons are greyed):
    secs(end + 1) = section('Platform, always', {['Shocks avoided always uses the platform, so All zones is the only ' ...
        'zone button. The mouse is on the platform when the middle of its back is inside the platform outline saved ' ...
        'with each session.']});
    %
    % SV, December 8, 2026: I added (core 1.7.8's shock review)
    secs(end + 1) = section('Your shock review', {['Where you reviewed a session''s shocks in the Run tab and changed ' ...
        'a call to avoided or shocked, your call is used for that shock. Shocks you didn''t change keep the rule ' ...
        'above. Open the folder again to pick up a review made after it was opened.']});
    %
% SV, December 5, 2026: I added (the PREFERENCE items use both zones, or the reward zone alone)
elseif any(strcmp(it.id, {'reward_pref', 'reward_tone_iti', 'platform_vs_reward', 'reward_tone_vs_iti', ...
        'platform_tone_vs_iti', 'zone_tone_vs_iti'}))   % (+ paired, + the platform's tone vs ITI, + Tone vs ITI)
    uses = 'the reward zone';
    % SV, December 10, 2026: I changed
    % if any(strcmp(it.id, {'reward_pref', 'platform_vs_reward'})), uses = 'the reward zone and the platform'; end
    % to this (+ Tone preference, which has a row for each):
    % SV, December 17, 2026: I changed
    % if any(strcmp(it.id, {'reward_pref', 'platform_vs_reward', 'reward_tone_iti'})), uses = 'the reward zone and the platform'; end
    % to this (+ Tone vs ITI, which has a row for each zone as well):
    if any(strcmp(it.id, {'reward_pref', 'platform_vs_reward', 'reward_tone_iti', 'zone_tone_vs_iti'}))
        uses = 'the reward zone and the platform';
    end
    %
    %
    if strcmp(it.id, 'platform_tone_vs_iti'), uses = 'the platform'; end
    secs(end + 1) = section('Its zones', {sprintf(['%s always uses %s, so All zones is the only zone button, and ' ...
        'Platform and Reward are greyed out for it. The mouse is in a zone when the middle of its back is inside that ' ...
        'zone''s outline, drawn in the Run tab and saved with each session.'], it.name, uses)});
%
elseif isempty(z)
    secs(end + 1) = section('All zones', {['All zones means the whole box. Every tracked frame counts, wherever the ' ...
        'mouse is, and no zone outline is used.']});
    % SV, November 30, 2026: I added (why Platform and Reward are greyed for this behavior, Sam's look A)
    if isfield(it, 'allZonesOnly') && it.allZonesOnly
        if any(strcmp(it.id, {'pokes', 'pokes_rate', 'rewards', 'rewards_rate'}))
            why = sprintf('%s come from the reward port''s own log, and the port sits in the reward zone', it.name);
        else
            why = sprintf('%s is measured over the whole box', it.name);
        end
        secs(end).text = sprintf('%s %s, so Platform and Reward are greyed out for it.', secs(end).text, why);
    end
    %
% SV, December 4, 2026: I added (Hab only with All zones: the platform and the reward zone as two rows)
elseif numel(V.zones) > 1 && all(~cellfun(@isempty, V.zones))
    secs(end + 1) = section('Platform and reward zone', {['Each row counts only the time in its zone. The mouse is ' ...
        'in a zone when the middle of its back is inside that zone''s outline, drawn in the Run tab and saved with ' ...
        'each session. The Plot tab checks every tracked frame against those outlines itself, so every day uses ' ...
        'the same rule.']});
%
else
    t = {sprintf(['Only time in the %s counts. The mouse is in the %s when the middle of its back is inside the %s ' ...
        'outline drawn in the Run tab and saved with each session. The Plot tab checks every tracked frame against ' ...
        'that outline itself, so every day uses the same rule.'], zn, zn, zn)};
    if strcmp(it.id, 'distance'), t{end + 1} = 'Distance ignores the zone, see above.'; end
    secs(end + 1) = section(upperFirst(zn), t);
end

% ------------------------------------------------------------------ 4. Tone ON / Tone OFF
on = ['Tone ON is each tone, from its first video frame to its last, the shock included on training days. The ' ...
    'frames come from the session file.'];
% SV, December 4, 2026: I changed
% if any(strcmp(V.periods, 'iti'))
%     secs(end + 1) = section('Tone ON and Tone OFF', {on, ['Tone OFF is the inter-trial interval (ITI) after each ' ...
%         'tone, from the frame after the tone ends to the frame before the next tone starts. After the last tone ' ...
%         'it runs to the end of the video.']});
% else
%     secs(end + 1) = section('Tone ON', {on, sprintf('%s has only the Tone ON row, one number per tone.', it.name)});
% end
% to this (+ Hab only, Sam 2026-12-04: "pool tone1-3 and iti1-3 in one plot"):
if isfield(V, 'habOnly') && V.habOnly
    hab = ['Only habituation days are plotted. Their tones are set but silent, so splitting a trial into tone and ' ...
        'ITI tells you nothing. Each trial pools the silent tone with the ITI after it, from the tone''s first frame ' ...
        'to the frame before the next tone (after the last tone, to the end of the video), and every behavior ' ...
        'shows that one window. Bin 1-3 is tones 1 to 3 with their ITIs. With All zones picked, a behavior that ' ...
        'needs a zone shows the platform and the reward zone as two rows. Untick Silent tones during habituation ' ...
        'to see the tones and the ITIs apart again.'];
    secs(end + 1) = section('Tone + ITI, pooled', {hab});
% SV, December 5, 2026: I added (Reward, tone - ITI: its one row compares the two windows)
elseif any(strcmp(V.periods, 'toneiti'))
    % SV, December 10, 2026: I changed
    % secs(end + 1) = section(['Tone ' char(8722) ' ITI'], {on, ['The ITI is the inter-trial interval after each ' ...
    %     'tone, from the frame after the tone ends to the frame before the next tone starts, and after the last tone ' ...
    %     'to the end of the video. The one row is each tone''s number minus its ITI''s. On habituation days the tones ' ...
    %     'are silent, so the row compares the silent tone windows with the ITIs, never pooled.']});
    % to this (Tone preference has two rows):
    secs(end + 1) = section(['Tone ' char(8722) ' ITI'], {on, ['The ITI is the inter-trial interval after each ' ...
        'tone, from the frame after the tone ends to the frame before the next tone starts, and after the last tone ' ...
        'to the end of the video. A row is each tone''s number minus its ITI''s. On habituation days the tones ' ...
        'are silent, so a row compares the silent tone windows with the ITIs, never pooled.']});
    %
%
% SV, December 9, 2026: I added (Session bins: one row, no tone windows)
elseif any(strcmp(V.periods, 'session'))
    secs(end + 1) = section('Whole session', {sprintf(['%s has one row, worked out over the whole recording rather ' ...
        'than tone by tone.'], it.name)});
%
elseif any(strcmp(V.periods, 'iti'))
    secs(end + 1) = section('Tone ON and Tone OFF', {on, ['Tone OFF is the inter-trial interval (ITI) after each ' ...
        'tone, from the frame after the tone ends to the frame before the next tone starts. After the last tone ' ...
        'it runs to the end of the video.']});
else
    secs(end + 1) = section('Tone ON', {on, sprintf('%s has only the Tone ON row, one number per tone.', it.name)});
end
%
% SV, November 29, 2026: I added (silent habituation tones, Sam's box)
% SV, December 4, 2026: I changed
% if isfield(V, 'dayHab') && any(V.dayHab)
% to this (Hab only says it above):
if isfield(V, 'dayHab') && any(V.dayHab) && ~(isfield(V, 'habOnly') && V.habOnly)
%
    if V.habPooled
        hab = ['On habituation days the tones are set but silent, so there is no tone and no tone off to compare. ' ...
            'Each trial pools the silent tone with the ITI after it, from the tone''s first frame to the frame before ' ...
            'the next tone, and both rows show that same number. Those days sit on a shaded area with a dashed line, ' ...
            'hollow dots, and hatched bars.'];
    else
        hab = ['On habituation days the tones are set but silent. This behavior depends on how long the window is, ' ...
            'so the silent tone windows (Tone ON) and the ITIs (Tone OFF) stay apart, as on the other days. Those ' ...
            'days sit on a shaded area with a dashed line, hollow dots, and hatched bars.'];
    end
    secs(end).text = [secs(end).text newline hab];
end
%

% ------------------------------------------------------------------ 5. what is drawn
% SV, November 29, 2026: I changed
% t = {['Each faint line is one mouse (Show each mouse turns them on and off). The dark line is the average of the ' ...
%     'mice, and the shaded band is the standard error of the mean (SEM).'], ...
% to this (+ each mouse's own style and the click to highlight one, Sam's "combine them"):
t = {['Each faint line is one mouse (Show each mouse turns them on and off). Every mouse keeps its own line style ' ...
    'and marker, shown beside its name in the Mice panel, and a click on its name there or on its line shows it ' ...
    'in orange. The dark line is the average of the mice, and the shaded band is the standard error of the mean ' ...
    '(SEM).']};
%
t{end + 1} = ['On the right, each dot is one mouse''s average over all of that day''s tones. The bar is the ' ...
    'average of the dots, and the error bar is the SEM. n is the number of mice with a number.'];
% SV, December 5, 2026: I added (a paired item has no lines, only its paired bars)
if isfield(it, 'paired') && it.paired
    t = {['For each day and group there are two bars, the light one first. Each is the average over the mice of ' ...
        'each mouse''s average over that day''s tones, and its error bar is the SEM. A thin line joins each ' ...
        'mouse''s two numbers, and a click on its name in the Mice panel shows it in orange.']};
end
%
if numel(V.groups) > 1, t{end + 1} = 'Each group is averaged on its own and drawn in its own colour.'; end
% SV, November 29, 2026: I added (the Hab baseline band and Sam's Y max)
bandOn = isfield(V, 'P') && isfield(V.P, 'band') && any(arrayfun(@(q) ~isempty(q.band), V.P(:)));
if bandOn
    t{end + 1} = ['The brown dashed line with a shaded band is the habituation baseline. For each mouse it averages ' ...
        'that mouse''s habituation days, then the band is the mean of the mice and its SEM. It is worked out ' ...
        'from the habituation days in the folder even when they aren''t ticked.'];
end
if isfield(V, 'yCap') && ~isempty(V.yCap)
    t{end + 1} = sprintf(['Y max is set to %g for this behavior. A point above it shows as a small brown triangle at ' ...
        'the top with its value. The numbers and averages don''t change.'], V.yCap);
end
%
secs(end + 1) = section('The lines, band, and bars', t);

% ------------------------------------------------------------------ the line on top
if numel(V.days) > 1
    lab = 'All days';
    if isfield(V, 'dayLabel') && ~isempty(V.dayLabel), lab = V.dayLabel; end
    dayTxt = sprintf('%s (%s)', lab, listWords(V.days));
    % SV, November 29, 2026: I added (ticked days with no group name are named by the days themselves: once is enough)
    if strcmp(lab, listWords(V.days)), dayTxt = lab; end
    %
else
    dayTxt = V.days{1};
end
% SV, December 9, 2026: I changed
% binTxt = struct('each', 'each tone', 'three', '3-tone bins', 'all', 'all tones');
% to this (+ Session bins, FCXD_Plot_SVv1.5.0):
binTxt = struct('each', 'each tone', 'three', '3-tone bins', 'all', 'all tones', 'session', 'whole session');
%
zTxt = 'All zones';
if strcmp(it.id, 'shocks_avoided'), zTxt = 'Platform';
elseif ~isempty(z), zTxt = upperFirst(zn); end
head = sprintf('%s (%s), %s, %s, %s, %d mice', it.name, it.unit, dayTxt, binTxt.(V.bins), zTxt, numel(V.mice));
end

function s = section(title, paras)
s = struct('title', title, 'text', strjoin(paras, newline));
end

function w = zoneWords(z)
switch z
    case 'platform', w = 'platform';
    case 'reward',   w = 'reward zone';
    otherwise,       w = z;
end
end

function s = inZone(z, zn)
if isempty(z), s = ''; else, s = [' while the mouse is in the ' zn]; end
end

function s = onlyInZone(z, zn, what)
if isempty(z), s = ''; else, s = sprintf(' Only %s made while the middle of the mouse''s back was in the %s count.', what, zn); end
end

function s = upperFirst(s)
if ~isempty(s), s(1) = upper(s(1)); end
end

function s = listWords(c)
if numel(c) == 1, s = c{1};
elseif numel(c) == 2, s = [c{1} ' and ' c{2}];
else, s = [strjoin(c(1:end - 1), ', ') ', and ' c{end}];
end
end

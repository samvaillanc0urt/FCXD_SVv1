function f = row_icon(id, k, colour)
% FPHOT.ROW_ICON  Sam's PMA epoch icon for row k of a Photometry event: the full path of its PNG ('' if none).
%
%   f = fphot.row_icon('platform', 2, 'Cajal Brown')    -> ...\icons\palette\Cajal Brown\PMA_11_platformExit.png
%
% Sam, 2026-12-03: "just remember to include the logo icons that match the behavior. if you dont already have the
% right one for each behavior, refer to the graphics folder and make some". Rows and icons (the numbers of
% Graphics\Data Graphics\PMA epoch icons; 14 to 19 were made for this view on 2026-12-03, in the same style):
%   tone            Every tone                 8 Tone ON
%   tone_platform   on / off platform          2 Tone ON on platform, 12 Tone ON off platform
%   tone_shock      shocked / avoided          9 Shock onset, 13 Shock avoided
%   platform        entry / exit               10 Platform entry, 11 Platform exit
%   reward_zone     entry / exit               14 Reward zone entry, 15 Reward zone exit
%   reward          reward given               16 Reward given
%   poke            poke                       17 Poke
%   freezing        onset / end                18 Freezing onset, 19 Freezing end
%   platform_entry  during / between tones     20, 21 (10 under the speaker on, crossed out)    } in the menu since
%   platform_exit   during / between tones     22, 23 (11 ...)                                   } 2026-12-03, in place
%   reward_entry    during / between tones     24, 25 (14 ...)                                   } of platform and
%   reward_exit     during / between tones     26, 27 (15 ...)                                   } reward_zone
%   session         (no rows)
% colour = a palette name (the Behavior view's Icon colour); its set is in icons\palette\<colour>\, else the brown
% originals in icons\ are used, as in fplot.row_icon.
%
% SV, December 3, 2026: I added this file.

switch id
    case 'tone',          n = {'PMA_8_toneON'};
    case 'tone_platform', n = {'PMA_2_toneON_onPlatform', 'PMA_12_toneON_offPlatform'};
    case 'tone_shock',    n = {'PMA_9_shockOnset', 'PMA_13_shockAvoided'};
    case 'platform',      n = {'PMA_10_platformEntry', 'PMA_11_platformExit'};
    case 'reward_zone',   n = {'PMA_14_rewardZoneEntry', 'PMA_15_rewardZoneExit'};
    % SV, December 3, 2026: I added (Sam split entries and exits into During tones and Between tones: the speaker on
    % or crossed out above the entry or exit, as icons 1 and 2 do for the platform)
    case 'platform_entry', n = {'PMA_20_platformEntry_toneON', 'PMA_21_platformEntry_toneOFF'};
    case 'platform_exit',  n = {'PMA_22_platformExit_toneON', 'PMA_23_platformExit_toneOFF'};
    case 'reward_entry',   n = {'PMA_24_rewardEntry_toneON', 'PMA_25_rewardEntry_toneOFF'};
    case 'reward_exit',    n = {'PMA_26_rewardExit_toneON', 'PMA_27_rewardExit_toneOFF'};
    case 'silent',         n = {'PMA_7_toneOFF'};      % the muted speaker on a Hab day's tone line (not a row)
    %
    case 'reward_given',   n = {'PMA_28_rewardGiven_toneON', 'PMA_29_rewardGiven_toneOFF'};   % SV, December 4, 2026: I added
    case 'pokes',          n = {'PMA_30_poke_toneON', 'PMA_31_poke_toneOFF'};                 % SV, December 4, 2026: I added
    case 'tms_train',      n = {'PMA_32_tmsTrain'};     % SV, December 5, 2026: I added (made by FCXD_Run's thread)
    case {'tms_binned', 'tms_first'}, n = {'PMA_32_tmsTrain'};   % SV, December 7, 2026: I added (the same trains)
    case 'reward',        n = {'PMA_16_rewardGiven'};
    case 'poke',          n = {'PMA_17_poke'};
    case 'freezing',      n = {'PMA_18_freezingOnset', 'PMA_19_freezingEnd'};
    otherwise,            n = {};
end
f = '';
if k < 1 || k > numel(n), return; end
icons = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'icons');
if nargin >= 3 && ~isempty(colour), f = fullfile(icons, 'palette', colour, [n{k} '.png']); end
if isempty(f) || ~isfile(f), f = fullfile(icons, [n{k} '.png']); end
if ~isfile(f), f = ''; end
end

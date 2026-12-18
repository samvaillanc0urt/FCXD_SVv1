% SV, November 20, 2026: I changed
% function f = row_icon(id, zone, period)
% to this (+ colour: Sam, "the user can be able to change the accent color of the graphics from cajal brown to any of
% the palette colors"; icons\palette\<colour>\, else the original brown set in icons\)
function f = row_icon(id, zone, period, colour)
%
% FPLOT.ROW_ICON  Sam's PMA epoch icon for one plot row: the full path of its PNG ('' if none).
%
%   f = fplot.row_icon('freezing', 'platform', 'tone')      -> ...\icons\PMA_2_toneON_onPlatform.png
%
% Sam, 2026-11-20: "for the behavioral metrics, is it possible to use the graphics i made specifically for these?
% look through my lab meeting presentation for which goes with which". The pairs are the ones on his behaviour slides
% (TMS Meeting, Oct 14th, 2026 / Lab Meeting, Oct 7th, 2026, slides 27-33 and 58-64):
%   platform time / visits      tone ON 2, tone OFF 1
%   reward time / visits        tone ON 3, tone OFF 4
%   velocity / track length     tone ON 8, tone OFF 7      (no zone = All zones here)
%   shocks avoided              13
% The icons are copies of Graphics\Data Graphics\PMA epoch icons\Brown - deck accent 8C6A2F (icons\README.txt).
%
% SV, November 20, 2026: I added this file.

tone = strcmp(period, 'tone');
if strcmp(id, 'shocks_avoided')
    n = 'PMA_13_shockAvoided';
% SV, December 5, 2026: I added (Reward, tone - ITI: one row about the reward port, tone or not)
elseif strcmp(period, 'toneiti')
    n = 'PMA_5_atRewardPort';
    % SV, December 10, 2026: I changed
    % if strcmp(id, 'platform_tone_vs_iti'), n = 'PMA_6_onPlatform'; end   % (the same day: the platform's, icon 6)
    % to this (+ Tone preference's platform row):
    if strcmp(id, 'platform_tone_vs_iti') || strcmp(zone, 'platform'), n = 'PMA_6_onPlatform'; end
    %
%
% SV, December 9, 2026: I added (FCXD_Plot_SVv1.5.0, Session bins: no tone in the window, so the zone's own icon
% without a tone, Sam's icons 6 and 5, and none for the whole box; the tone-off speaker read as "Tone OFF")
elseif strcmp(period, 'session')
    switch zone
        case 'platform', n = 'PMA_6_onPlatform';
        case 'reward',   n = 'PMA_5_atRewardPort';
        otherwise,       f = ''; return;
    end
%
else
    switch zone
        case 'platform'
            if tone, n = 'PMA_2_toneON_onPlatform'; else, n = 'PMA_1_toneOFF_onPlatform'; end
        case 'reward'
            if tone, n = 'PMA_3_toneON_atRewardPort'; else, n = 'PMA_4_toneOFF_atRewardPort'; end
        otherwise
            if tone, n = 'PMA_8_toneON'; else, n = 'PMA_7_toneOFF'; end
    end
end
icons = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'icons');
f = '';
if nargin >= 4 && ~isempty(colour), f = fullfile(icons, 'palette', colour, [n '.png']); end
if isempty(f) || ~isfile(f), f = fullfile(icons, [n '.png']); end
if ~isfile(f), f = ''; end
end

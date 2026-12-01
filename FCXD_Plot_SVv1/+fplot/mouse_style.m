function s = mouse_style(k)
% FPLOT.MOUSE_STYLE  The k-th mouse's own line style and marker, and its key picture for the Mice panel.
%
%   s = fplot.mouse_style(k)      k = the mouse's place in the Mice panel (1, 2, ...)
%   s.line   '-', '--', ':' or '-.'         s.marker  'o', 's', '^', 'd', 'v', '>', '<', 'p' or 'h'
%   s.icon   full path of icons\mouse_styles\style_<line>_<marker>.png ('' if missing)
%
% Sam's pma_extractor_SVv12 report_subject_style, by mouse order (Sam, 2026-11-29, his pick "B and C look pretty
% great", then "combine them": every mouse keeps its own style and marker, the key sits in the Mice panel, and a
% click highlights one mouse). The 36 key pictures are made by dev\make_mouse_style_icons.m.
%
% SV, November 29, 2026: I added this file.
STY = {'-', '--', ':', '-.'};
MK = {'o', 's', '^', 'd', 'v', '>', '<', 'p', 'h'};
a = mod(k - 1, numel(STY)) + 1;
b = mod(k - 1, numel(MK)) + 1;
s.line = STY{a};
s.marker = MK{b};
s.icon = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'icons', 'mouse_styles', sprintf('style_%d_%d.png', a, b));
if ~isfile(s.icon), s.icon = ''; end
end

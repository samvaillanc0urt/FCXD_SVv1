function [names, rgb] = palette()
% FPLOT.PALETTE  Sam's colour palette: the names and colours the group colour menus offer.
%
%   [names, rgb] = fplot.palette()      names {1 x n}, rgb n x 3 (0-1), in the palette's own order
%
% Read from colour_palette.json in the add-on folder: a copy of Graphics\Data Graphics\Colour palette\
% colour_palette.json (copied 2026-11-20), so the add-on works on PCs without Sam's Graphics folder.
% Sam, 2026-11-20: "from my color palette in graphics, let me chose the color for each experimental group".
%
% SV, November 20, 2026: I added this file.

persistent N C
if isempty(N)
    f = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'colour_palette.json');
    P = jsondecode(fileread(f));
    N = {P.name};
    C = zeros(numel(P), 3);
    for k = 1:numel(P), C(k, :) = double(P(k).rgb(:)') / 255; end
end
names = N; rgb = C;
end

function txt = copy_text(T, rowNames, colNames, title, toClipboard)
% FPLOT.COPY_TEXT  The numbers table as tab-separated text (pastes into Excel or Prism as cells).
%
%   txt = fplot.copy_text(T, mice, bins, 'Freezing (%) · Tone · Whole box')        text only
%   fplot.copy_text(..., true)                                                    also to the clipboard
%
% Layout: title line, header (Mouse + bins), one row per mouse, then Mean, SEM and n. Empty cell = no value.

if nargin < 4, title = ''; end
if nargin < 5, toClipboard = false; end
nl = newline;
tab = sprintf('\t');
lines = {};
if ~isempty(title), lines{end + 1} = title; end
lines{end + 1} = strjoin([{'Mouse'}, colNames(:).'], tab);
for i = 1:size(T, 1)
    lines{end + 1} = strjoin([rowNames(i), num(T(i, :))], tab); %#ok<AGROW>
end
n = sum(~isnan(T), 1);
m = mean(T, 1, 'omitnan');
s = std(T, 0, 1, 'omitnan') ./ sqrt(max(n, 1));
s(n < 2) = NaN;
lines{end + 1} = strjoin([{'Mean'}, num(m)], tab);
lines{end + 1} = strjoin([{'SEM'}, num(s)], tab);
lines{end + 1} = strjoin([{'n'}, arrayfun(@(x) sprintf('%d', x), n, 'UniformOutput', false)], tab);
txt = [strjoin(lines, nl) nl];
if toClipboard, clipboard('copy', txt); end
end

function c = num(v)
c = arrayfun(@(x) sprintf('%.4g', x), v, 'UniformOutput', false);
c(isnan(v)) = {''};
end

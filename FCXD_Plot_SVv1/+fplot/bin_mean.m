function m = bin_mean(T, cols, Wt)
% FPLOT.BIN_MEAN  One bin's value per mouse: the mean of its tones' values (NaN left out), or, with weights, the
%   weighted mean (a rate item: Wt = each window's minutes, so the bin = its events / its minutes).
%
%   m = fplot.bin_mean(T, cols)          mean(T(:, cols), 2, 'omitnan')
%   m = fplot.bin_mean(T, cols, Wt)      sum(T .* Wt) / sum(Wt) over the bin's tones with a number
%
% SV, November 29, 2026: I added this file (Sam: "for every metric that is a count, there should also be a rate";
% FCXD_Run's hab_rates.m: "entries summed over the bin's windows / those windows' minutes").
if nargin < 3 || isempty(Wt)
    m = mean(T(:, cols), 2, 'omitnan');
    return;
end
x = T(:, cols);
w = Wt(:, cols);
ok = isfinite(x) & isfinite(w) & w > 0;
x(~ok) = 0;
w(~ok) = 0;
s = sum(w, 2);
m = sum(x .* w, 2) ./ s;
m(s == 0) = NaN;
end

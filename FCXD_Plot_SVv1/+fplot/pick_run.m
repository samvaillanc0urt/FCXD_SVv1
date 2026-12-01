function [S, why] = pick_run(runs)
% FPLOT.PICK_RUN  Choose the run to analyse when a mouse has more than one run on a day.
%
%   [S, why] = fplot.pick_run(runs)
%
% Rule (prototype, to confirm with Sam): the run with the most tones; on a tie, the later one.
% A false start (e.g. 3 of 9 tones) loses to the full run. why = one plain line for the table/log.
% The activity-map PDF (FCXD_SVv1) uses "latest" instead; in the 3 Fib.PMA cases both rules pick the same run.

S = [];
why = '';
if isempty(runs), return; end
nT = arrayfun(@(r) size(r.tones, 1), runs);
st = arrayfun(@(r) r.started, runs);
st(isnan(st)) = -Inf;
[~, order] = sortrows([nT(:) st(:)], [-1 -2]);
S = runs(order(1));
if numel(runs) > 1
    % SV, November 29, 2026: I changed
    % why = sprintf('%d runs in this folder; using the one with %d tones (%s)', numel(runs), nT(order(1)), ...
    %     datestr(S.started, 'HH:MM'));
    % to this (a run with no start time, started = NaN: datestr(NaN) fails "Date number out of range"):
    when = '';
    if isfinite(S.started), when = sprintf(' (%s)', datestr(S.started, 'HH:MM')); end
    why = sprintf('%d runs in this folder; using the one with %d tones%s', numel(runs), nT(order(1)), when);
    %
end
end

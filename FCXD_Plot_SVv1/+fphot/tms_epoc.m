function [name, why, cand] = tms_epoc(epocs, wanted, declutterGap)
% FPHOT.TMS_EPOC  Which TDT epoc store carries the TMS pulses.
%
%   [name, why, cand] = fphot.tms_epoc(epocs)                     find it
%   [name, why, cand] = fphot.tms_epoc(epocs, wanted, declutterGap)  wanted = a store name to use if it has pulses
%
% The rule is v8's tms_detect_epoc: every store but Tick and Note with at least 40 onsets is merged into trains
% (pulses under declutterGap s apart, 5 s) and looks like the aiTBS pattern when it has 40-80 trains whose median
% spacing is 6-14 s. One such store = that one. Several with identical onsets = the first by name. Otherwise v8 asked;
% here, the Room C rig's TMS line (L_Li, iL24 BitIn4, in every Gfp_SamV recording) is used when it has pulses, and
% failing that nothing is picked and why says what each store held.
%
% name   '' = none found
% why    one line for Notes: how the store was picked
% cand   struct array: name, nOnsets, nTrains, interval (median s between trains), matches
%
% SV, December 5, 2026: I added this file (FCXD_Plot_SVv1.1.3, the TMS tab).

if nargin < 2, wanted = ''; end
if nargin < 3 || isempty(declutterGap), declutterGap = 5; end
name = '';
cand = struct('name', {}, 'nOnsets', {}, 'nTrains', {}, 'interval', {}, 'matches', {}, 'onsets', {});
if ~isstruct(epocs), why = 'The recording has no epoc stores.'; return; end
fn = fieldnames(epocs);
fn = fn(~ismember(fn, {'Tick', 'Note'}));
for i = 1:numel(fn)
    if ~isfield(epocs.(fn{i}), 'onset'), continue; end
    on = sort(double(epocs.(fn{i}).onset(:)));
    c = struct('name', fn{i}, 'nOnsets', numel(on), 'nTrains', NaN, 'interval', NaN, 'matches', false, 'onsets', on);
    if c.nOnsets >= 40
        tr = trainsOf(on, declutterGap);
        c.nTrains = numel(tr);
        if c.nTrains >= 2, c.interval = median(diff(tr)); end
        c.matches = c.nTrains >= 40 && c.nTrains <= 80 && c.interval >= 6 && c.interval <= 14;
    end
    cand(end + 1) = c; %#ok<AGROW>
end

if ~isempty(wanted)
    k = find(strcmp({cand.name}, wanted), 1);
    if ~isempty(k) && cand(k).nOnsets > 0
        name = wanted; why = sprintf('%s (chosen)', wanted); return;
    end
end
m = find([cand.matches]);
if isscalar(m)
    name = cand(m).name;
    why = sprintf('%s (%d trains, %.1f s apart)', name, cand(m).nTrains, cand(m).interval);
    return;
end
if numel(m) > 1
    same = all(arrayfun(@(j) isequal(cand(j).onsets, cand(m(1)).onsets), m(2:end)));
    if same
        nm = sort({cand(m).name});
        name = nm{1};
        why = sprintf('%s (%d trains; %s hold the same pulses)', name, cand(m(1)).nTrains, strjoin(nm, ', '));
        return;
    end
end
k = find(strcmp({cand.name}, 'L_Li'), 1);
if ~isempty(k) && cand(k).nOnsets > 0
    name = 'L_Li';
    why = sprintf(['L_Li, the rig''s TMS line (%d pulses, %d trains; not the usual 40-80 trains 6-14 s apart, ' ...
        'so check the session)'], cand(k).nOnsets, cand(k).nTrains);
    return;
end
parts = arrayfun(@(c) sprintf('%s %d pulses', c.name, c.nOnsets), cand, 'UniformOutput', false);
if isempty(parts), parts = {'none'}; end
why = sprintf('No store looks like the TMS pattern (40-80 trains 6-14 s apart). Stores: %s.', strjoin(parts, ', '));
end

function tr = trainsOf(on, gap)
keep = [true; diff(on) >= gap];
tr = on(keep);
end

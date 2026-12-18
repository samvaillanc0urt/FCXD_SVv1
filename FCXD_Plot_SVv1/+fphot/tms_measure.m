function [v, tv] = tms_measure(Z, pre, post, win, kind)
% FPHOT.TMS_MEASURE  One mouse's number for one window of a TMS plot, by the Measure menu.
%
%   [v, tv] = fphot.tms_measure(Z, pre, post, win, kind)
%
%   Z      trials x points, each train z-scored to its own baseline (fphot.tms_trials), from -pre to post s
%   win    [from to] s from the train's start (the AUC or AUC 2 window)
%   kind   'auc'     Area (AUC): the mean of the trials' areas, fphot.auc's meanOfTrials (the number before 1.4.0), z*s
%          'peak'    Peak: the highest point of the mouse's mean trace in the window, z
%          'trough'  Trough: the lowest point of the mouse's mean trace in the window, z
%          'below'   Area below 0: the area under 0 of the mouse's mean trace in the window, z*s (0 or less)
%   v      the number (NaN when Z is empty or the window has under 2 samples)
%   tv     when the peak or trough happens, s from the train's start (NaN for the two areas)
%
% Peak, trough, and area below 0 are read off the mouse's mean trace, the line drawn for it, so each number is what
% its trace shows. The mean of every train's own trough would mostly measure the noise of single trains (on the DCSP
% PV recordings it came out near -3.4 z in TMS and Sham alike, Graphics\Explainers - FCXD Plot\TMS train patterns
% (2026-12-07), section 9).
%
% SV, December 7, 2026: I added this file (FCXD_Plot_SVv1.4.0; Sam picked T2 of tms_troughs_mockups_T1-T2, a Measure
% menu for every bar, then "is low point called trough though", so Trough).

v = NaN; tv = NaN;
if isempty(Z), return; end
if isvector(Z), Z = reshape(Z, 1, []); end
if strcmp(kind, 'auc')
    a = fphot.auc(Z, pre, post, win);
    v = a.meanOfTrials;
    return;
end
x = linspace(-pre, post, size(Z, 2));
m = mean(Z, 1, 'omitnan');
in = x >= win(1) & x <= win(2) & isfinite(m);
if sum(in) < 2, return; end
xa = x(in); ma = m(in);
switch kind
    case 'peak'
        [v, i] = max(ma); tv = xa(i);
    case 'trough'
        [v, i] = min(ma); tv = xa(i);
    case 'below'
        v = trapz(xa, min(ma, 0));
    otherwise
        error('fphot:measure', 'Unknown measure "%s".', kind);
end
end

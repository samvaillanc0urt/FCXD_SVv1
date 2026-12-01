function W = windows(S)
% FPLOT.WINDOWS  The time windows of one run, in video frames.
%
%   W = fplot.windows(S)      S from fplot.read_session / fplot.pick_run
%
% W is a struct array, one row per window, fields kind ('base','tone','iti'), tone (1..k, 0 for base),
% f0, f1 (first/last frame, inclusive).
%   base     frame 1 to the frame before tone 1
%   tone k   the tone's own frames (S.tones(k,:)), shock included (as in BK's and Sam's tone %)
%   iti k    the gap AFTER tone k, up to the frame before tone k+1; after the last tone, to the end of the
%            video. Same convention as Sam's pma_extractor / pma.session_metrics ("ITI 9 runs to the end of
%            the session") and BK's per-day tables (PMA_Analyze_SingleAnimal_v4_3.m:436-450).
% (2026-11-19, first version: the last ITI was the median ITI length; changed to Sam's convention.)
%   pooled k tone k + iti k, from the tone's first frame to the frame before tone k+1 (SV, November 29, 2026: I
%            added, for silent habituation tones)

T = S.tones;
k = size(T, 1);
W = struct('kind', {}, 'tone', {}, 'f0', {}, 'f1', {});
if k == 0, return; end
W(end + 1) = row('base', 0, 1, T(1, 1) - 1);
for i = 1:k
    W(end + 1) = row('tone', i, T(i, 1), T(i, 2)); %#ok<AGROW>
    if i < k, e = T(i + 1, 1) - 1; else, e = S.nFrames; end
    if e >= T(i, 2) + 1
        W(end + 1) = row('iti', i, T(i, 2) + 1, e); %#ok<AGROW>
    end
end
% SV, November 29, 2026: I added (Sam: habituation tones are set but silent, "for the first time bin for instance, we
% would pool all the data from tone1-3 and iti1-3"): pooled k = tone k's first frame to the frame before tone k+1
% (the last one: to the end of the video), i.e. tone k + the ITI after it
for i = 1:k
    if i < k, e = T(i + 1, 1) - 1; else, e = S.nFrames; end
    W(end + 1) = row('pooled', i, T(i, 1), max(e, T(i, 2))); %#ok<AGROW>
end
%
end

function r = row(kind, tone, f0, f1)
r = struct('kind', kind, 'tone', tone, 'f0', f0, 'f1', f1);
end

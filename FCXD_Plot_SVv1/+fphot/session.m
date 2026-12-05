function P = session(S, blockFolder, opt)
% FPHOT.SESSION  One session's photometry, lined up with its video frames and cleaned. Kept in a cache.
%
%   P = fphot.session(S, blockFolder)          S = one run of fplot.read_session
%   P = fphot.session(S, blockFolder, opt)     opt.ds (10), opt.fitSkip (10 s), opt.cacheDir ('' = none),
%                                              opt.reader (@fphot.read_block; checks pass their own)
%
% Steps (the maths are Sam's PMA_photometry_complete_SVv1, the clock rule is FCXD's own):
%  1. Read the block (fphot.read_block).
%  2. Line up the clocks. The tone marks on the TDT clock (the rig's tone line, epoc "tone") are paired with the
%     tones' first video frames (S.tones), and a straight line, TDT seconds = a * frame + b, is fit through the
%     pairs. Every video frame then has a TDT time. The GitHub pipeline drew a piecewise line through the tone starts
%     AND ends (beh2FPfrlu_SVv2); FCXD's tone ends are each tone's start plus the session's mean length, not
%     measured, so only the starts are used. The largest miss of any tone is kept (qc.maxMiss); 9 of 9 tones within
%     0.035 s on HabD1, 2026-12-02.
%  3. Keep every 10th sample (FP_DS_FACTOR 10). Fit the isosbestic to the 465 (and 560) by least squares
%     (fit405toSignal), skipping the first 10 s (fit_skip_sec) and, new here, stopping at the session's last video
%     frame, so minutes recorded after the patch cord came off don't bend the fit. corrected = signal - fit.
%  4. frame2fp(f) = the downsampled sample of video frame f, rounded the way beh2FPfrlu_SVv2 rounds it, so
%     fphot.trials (calc_zall) cuts the same windows the scripts would.
%
% P fields
%   fs (downsampled Hz), fsRaw, ds, fitSkip, stores, block, nSamples
%   startSkip, firstSample  (1.1.2) the recording's first startSkip s (3, opt.startSkip) hold a sharp spike, so the
%                         trials and the Whole session view use samples from firstSample on (the fit already starts
%                         at fitSkip)
%   corrected, corrected2 (single, 1 x n; corrected2 [] = single colour), raw, iso, fit (single, for the QC plots)
%   coeffs, coeffs2       [slope; intercept] of the fit
%   fitWin                [first last] sample used for the fit
%   frame2fp              1 x nFrames (uint32)
%   clock                 [a b]: TDT seconds = a * frame + b
%   toneOn, toneOff       TDT tone marks (s)
%   qc                    .nMarks .nTones .nPaired .maxMiss (s) .fpsFromClock .recordingEnd .sessionEnd .after
%                         (s recorded after the session) .fitR (isosbestic vs signal in the fit window)
%                         .epoc (which TDT store gave the tone marks)
%
% SV, December 2, 2026: I added this file (FCXD_Plot_SVv1.1.0, the Photometry view).

if nargin < 3, opt = struct(); end
% SV, December 4, 2026: I changed
% d = struct('ds', 10, 'fitSkip', 10, 'cacheDir', '', 'reader', @fphot.read_block);
% to this (Sam: every recording opens with a sharp spike in its first 3 s; P.firstSample is the first sample the
% trials and the Whole session view use):
d = struct('ds', 10, 'fitSkip', 10, 'startSkip', 3, 'cacheDir', '', 'reader', @fphot.read_block);
%
f = fieldnames(d);
for k = 1:numel(f), if ~isfield(opt, f{k}), opt.(f{k}) = d.(f{k}); end, end

key = cacheKey(S, blockFolder, opt);
file = '';
if ~isempty(opt.cacheDir)
    file = fullfile(opt.cacheDir, sprintf('%s_%s.mat', safeName(blockFolder), hash(key)));
    if isfile(file)
        try
            C = load(file, 'P', 'key');
            if strcmp(C.key, key), P = C.P; return; end
        catch
        end
    end
end

R = opt.reader(blockFolder);
P = struct();
P.block = char(blockFolder);
P.stores = R.stores;
P.fsRaw = R.fsRaw;
P.ds = opt.ds;
P.fs = R.fsRaw / opt.ds;
P.fitSkip = opt.fitSkip;

% ---- 2. the clocks
[on, off, epocName] = toneMarks(R.epocs, size(S.tones, 1));
F = double(S.tones(:, 1));
fps = S.fps;
if ~isfinite(fps) || fps <= 0, fps = 49.972; end
[pairT, pairF] = pairUp(on, F, fps);
if numel(pairF) < min(3, numel(F)) || numel(pairF) < 2
    error('fphot:clock', ['Could not line up the clocks: %d tone marks in the recording (store "%s"), %d tones ' ...
        'in the video, %d pairs'], numel(on), epocName, numel(F), numel(pairF));
end
p = polyfit(pairF, pairT, 1);
P.clock = p;
P.toneOn = on(:).';
P.toneOff = off(:).';
nF = S.nFrames;
tFrame = polyval(p, 1:nF);
P.frame2fp = uint32(max(1, round(round(tFrame * R.fsRaw) / opt.ds)));

% ---- 3. downsample and fit, within the session
iso = R.iso(1:opt.ds:end);
sig = R.sig(1:opt.ds:end);
n = numel(sig);
P.nSamples = n;
% SV, December 4, 2026: I added (the start spike: samples before firstSample are never used)
P.startSkip = opt.startSkip;
P.firstSample = max(1, round(opt.startSkip * P.fs) + 1);
%
% SV, December 4, 2026: I changed
% i0 = max(1, round(opt.fitSkip * P.fs) + 1);
% to this (the fit never starts inside the start spike, even with a shorter fitSkip):
i0 = max(P.firstSample, round(opt.fitSkip * P.fs) + 1);
%
i1 = min(n, double(P.frame2fp(end)));
if i1 - i0 < 10, i1 = n; end                       % (a session shorter than the skip: the whole recording)
P.fitWin = [i0 i1];
[fit1, P.coeffs] = fitIso(iso, sig, i0, i1);
P.corrected = sig - fit1;                         % single - double -> single, as in the scripts
P.raw = sig;
P.iso = iso;
P.fit = single(fit1);
P.corrected2 = []; P.coeffs2 = [];
if ~isempty(R.sig2)
    sig2 = R.sig2(1:opt.ds:end);
    [fit2, P.coeffs2] = fitIso(iso, sig2, i0, i1);
    P.corrected2 = sig2 - fit2;
end

% ---- QC numbers
q = struct();
q.epoc = epocName;
q.nMarks = numel(on);
q.nTones = numel(F);
q.nPaired = numel(pairF);
q.maxMiss = max(abs(pairT - polyval(p, pairF)));
q.fpsFromClock = 1 / p(1);
q.recordingEnd = R.duration;
q.sessionStart = polyval(p, 1);
q.sessionEnd = polyval(p, nF);
q.after = R.duration - q.sessionEnd;
w = i0:i1;
c = corrcoef(double(iso(w)), double(sig(w)));
q.fitR = c(1, 2);
P.qc = q;

if ~isempty(file)
    try
        if ~isfolder(opt.cacheDir), mkdir(opt.cacheDir); end
        save(file, 'P', 'key', '-v7');
    catch
    end
end
end

% -------------------------------------------------------------------------
function [on, off, name] = toneMarks(ep, n)
% The tone marks on the TDT clock. FCXD's rig sends the tone line to TDT as epoc "tone" (BitIn1), a value-change
% epoc: every change is an onset, value 1 = tone on, 0 = tone off (18 onsets for 9 tones). Other rigs: PC3_, PC2_,
% PC0_ (beh2FPfrlu_SVv2's names), else the epoc whose count of tone-on marks matches the video's tones.
on = []; off = []; name = '';
names = fieldnames(ep);
pref = {'tone', 'PC3_', 'PC2_', 'PC0_'};
order = [pref(ismember(pref, names)), setdiff(names, pref, 'stable')'];
best = {};
for i = 1:numel(order)
    e = ep.(order{i});
    if ~isfield(e, 'onset') || isempty(e.onset), continue; end
    [a, b] = highs(e);
    if any(strcmp(order{i}, pref)), name = order{i}; on = a; off = b; return; end
    if isempty(best) && numel(a) == n, best = {order{i}, a, b}; end
end
if ~isempty(best), name = best{1}; on = best{2}; off = best{3}; end
end

function [on, off] = highs(e)
on = e.onset(:); off = NaN(size(on));
if isfield(e, 'offset'), off = e.offset(:); end
if isfield(e, 'data') && any(e.data(:) == 0) && numel(e.data) == numel(e.onset)
    v = e.data(:);
    hi = find(v ~= 0);
    t = e.onset(:);
    on = t(hi);
    off = NaN(size(on));
    for j = 1:numel(hi)
        nx = find(t > t(hi(j)) & v == 0, 1);
        if ~isempty(nx), off(j) = t(nx); end
    end
end
end

function [pt, pf] = pairUp(on, F, fps)
% pair TDT tone marks with video tones: the lag (TDT s - video s) that lines up the most tones within 1 s
pt = []; pf = [];
if isempty(on) || isempty(F), return; end
v = (F(:) - 1) / fps;
L = on(:) - v(:).';                                 % every possible lag
best = 0; lag = NaN;
for c = L(:).'
    m = sum(any(abs(L - c) < 1, 1));
    if m > best, best = m; lag = c; end
end
used = false(numel(on), 1);
for j = 1:numel(F)
    [m, i] = min(abs(on(:) - v(j) - lag) + used * 1e9);
    if m < 1, used(i) = true; pt(end + 1, 1) = on(i); pf(end + 1, 1) = F(j); end %#ok<AGROW>
end
end

function [y_fit, p] = fitIso(x405, ysig, i0, i1)
% fit405toSignal (PMA_photometry_complete_SVv1) line for line, on samples i0..i1 (the scripts: fit_start..end)
x = double(x405(i0:i1));
y = double(ysig(i0:i1));
valid = isfinite(x) & isfinite(y);
x = x(valid);
y = y(valid);
if numel(x) < 10
    warning('fphot:fit', 'Very few valid points available for 405 fit. Using constant fallback.');
    p = [0; mean(ysig, 'omitnan')];
    y_fit = p(1) .* double(x405) + p(2);
    return;
end
x_range = max(x) - min(x);
x_std = std(x, 'omitnan');
if x_range < 1e-6 || x_std < 1e-4
    warning('fphot:fit', '405 channel has near-zero variance in fit window. Using constant fallback.');
    p = [0; mean(y, 'omitnan')];
    y_fit = p(1) .* double(x405) + p(2);
    return;
end
x_mean = mean(x, 'omitnan');
y_mean = mean(y, 'omitnan');
xc = x - x_mean;
xc_var = sum(xc.^2);
if xc_var < 1e-8
    warning('fphot:fit', 'Centered 405 variance too small for stable fit. Using constant fallback.');
    p = [0; y_mean];
    y_fit = p(1) .* double(x405) + p(2);
    return;
end
slope = sum(xc .* (y - y_mean)) / xc_var;
intercept = y_mean - slope * x_mean;
p = [slope; intercept];
y_fit = slope .* double(x405) + intercept;
end

function k = cacheKey(S, blockFolder, opt)
t = dir(fullfile(blockFolder, '*.tsq'));
r = dir(S.files.rig);
q = dir(S.files.quicktrack);
% SV, December 4, 2026: I changed
% k = sprintf('fphot.session v1|%s|%d|%.8f|%s|%d|%.8f|%d|%.8f|ds%d|skip%g|nF%d|fps%.6f', blockFolder, ...
%     sum([t.bytes]), max([t.datenum, 0]), S.files.rig, sum([r.bytes]), max([r.datenum, 0]), sum([q.bytes]), ...
%     max([q.datenum, 0]), opt.ds, opt.fitSkip, S.nFrames, S.fps);
% to this (+ startSkip, so sessions cached before 1.1.2, without P.firstSample, are made again):
k = sprintf('fphot.session v1|%s|%d|%.8f|%s|%d|%.8f|%d|%.8f|ds%d|skip%g|start%g|nF%d|fps%.6f', blockFolder, ...
    sum([t.bytes]), max([t.datenum, 0]), S.files.rig, sum([r.bytes]), max([r.datenum, 0]), sum([q.bytes]), ...
    max([q.datenum, 0]), opt.ds, opt.fitSkip, opt.startSkip, S.nFrames, S.fps);
%
end

function h = hash(s)
v = uint64(5381);
for c = double(s)
    v = mod(v * 33 + uint64(c), uint64(4294967296));
end
h = sprintf('%08x', v);
end

function s = safeName(folder)
[~, s] = fileparts(char(folder));
s = regexprep(s, '[^A-Za-z0-9_.-]', '_');
if isempty(s), s = 'block'; end
end

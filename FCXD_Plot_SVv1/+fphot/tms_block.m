function T = tms_block(folder, opt)
% FPHOT.TMS_BLOCK  One TMS-day recording, cleaned the way Sam's Photometry_Analysis_TMS_SVv8 cleans it. Kept in a cache.
%
%   T = fphot.tms_block(folder)
%   T = fphot.tms_block(folder, opt)   opt.ds (10), opt.declutterGap (5 s), opt.trimPre (90 s), opt.trimPost (90 s),
%                                      opt.startSkip (3 s), opt.epoc ('' = find it), opt.cacheDir ('' = none),
%                                      opt.reader (@fphot.read_block; checks pass their own)
%
% Steps (v8's section 9, its numbers; the one change is startSkip):
%  1. Read the block (fphot.read_block): the 465 signal, the 405/415 isosbestic, a 560 second colour if there is one.
%  2. The TMS pulses: the epoc that looks like the aiTBS pattern (fphot.tms_epoc, v8's tms_detect_epoc: 40-80 trains
%     6-14 s apart once pulses under 5 s apart are merged). Trains = the first pulse of each burst
%     (tms_declutter_trains); pulseRel = every pulse's time from its own train's start (tms_pulse_rel_times).
%  3. Keep 90 s before the first train to 90 s after the last (PRE_ and POST_RECORDING_TRIM_S), never the recording's
%     first 3 s (new: its opening spike, the same rule as fphot.session since 1.1.2; v8 started at 0). The train times
%     move with the cut.
%  4. Keep every 10th sample. Fit the isosbestic to the signal, centred (polyfit(iso - mean(iso), sig, 1)), and
%     corrected = sig - fit, in double (new: v8 fit TDT's single numbers, which round differently on every MATLAB
%     release and computer; dev\check_tms_engine shows the size of it). The 560, if any, gets its own fit to the same
%     isosbestic (v8's shared isosbestic).
%
% T fields
%   folder, stores, fsRaw, ds, fs (downsampled Hz), duration (s recorded), startSkip
%   epoc, epocWhy      the TDT store used for the pulses, and how it was picked
%   onsetsRaw          every pulse (s, recording clock)
%   trainsRaw          the train starts (s, recording clock)
%   trains             the train starts on the kept trace's clock (s; 0 = the trace's first sample)
%   pulseRel           every pulse's time after its own train's start (s, all trains pooled)
%   offset             recording time of the kept trace's first sample (s)
%   corrected, corrected2   double 1 x n (corrected2 [] = one colour)
%   coeffs, coeffs2    polyfit's [slope intercept]
%
% SV, December 5, 2026: I added this file (FCXD_Plot_SVv1.1.3, the TMS tab; Sam: "add a tab to only the photometry
% tab for traces collected during TMS ... base this on my previous scripts on github").

if nargin < 2, opt = struct(); end
d = struct('ds', 10, 'declutterGap', 5, 'trimPre', 90, 'trimPost', 90, 'startSkip', 3, 'epoc', '', ...
    'cacheDir', '', 'reader', @fphot.read_block);
f = fieldnames(d);
for k = 1:numel(f), if ~isfield(opt, f{k}), opt.(f{k}) = d.(f{k}); end, end
folder = char(folder);

key = cacheKey(folder, opt);
file = '';
if ~isempty(opt.cacheDir)
    file = fullfile(opt.cacheDir, sprintf('tms_%s_%s.mat', safeName(folder), hash(key)));
    if isfile(file)
        try
            C = load(file, 'T', 'key');
            if strcmp(C.key, key), T = C.T; return; end
        catch
        end
    end
end

R = opt.reader(folder);
T = struct();
T.folder = folder;
T.stores = R.stores;
T.fsRaw = R.fsRaw;
T.ds = opt.ds;
T.fs = R.fsRaw / opt.ds;
T.duration = R.duration;
T.startSkip = opt.startSkip;

% ---- 2. the pulses
[T.epoc, T.epocWhy] = fphot.tms_epoc(R.epocs, opt.epoc, opt.declutterGap);
if isempty(T.epoc)
    error('fphot:tms', 'No TMS pulses found in %s. %s', folder, T.epocWhy);
end
T.onsetsRaw = sort(double(R.epocs.(T.epoc).onset(:)));
T.trainsRaw = declutter(T.onsetsRaw, opt.declutterGap);
T.pulseRel = pulseRelTimes(T.onsetsRaw, T.trainsRaw, opt.declutterGap);

% ---- 3. the cut (v8: trains(1) - PRE_RECORDING_TRIM_S, at least 0; here at least startSkip)
sig = R.sig; iso = R.iso; sig2 = R.sig2;
minlen = numel(sig);
startSample = 1;
trains = T.trainsRaw;
if ~isempty(trains)
    startTime = max(opt.startSkip, trains(1) - opt.trimPre);
    startSample = min(minlen, max(1, round(startTime * R.fsRaw) + 1));
    endSample = min(minlen, round((trains(end) + opt.trimPost) * R.fsRaw));
    sig = sig(startSample:endSample);
    iso = iso(startSample:endSample);
    if ~isempty(sig2), sig2 = sig2(startSample:endSample); end
    trains = trains - (startSample - 1) / R.fsRaw;
end
T.trains = trains;
T.offset = (startSample - 1) / R.fsRaw;

% ---- 4. every 10th sample, then the isosbestic fit (v8, centred to keep polyfit well conditioned)
sig = sig(1:opt.ds:end);
iso = iso(1:opt.ds:end);
[T.corrected, T.coeffs] = fitOut(sig, iso);
T.corrected2 = []; T.coeffs2 = [];
if ~isempty(sig2)
    [T.corrected2, T.coeffs2] = fitOut(sig2(1:opt.ds:end), iso);
end

if ~isempty(file)
    try
        if ~isfolder(opt.cacheDir), mkdir(opt.cacheDir); end
        save(file, 'T', 'key', '-v7');
    catch
    end
end
end

function [corrected, coeffs] = fitOut(sig, iso)
% v8's fit, in double: TDT gives single, and polyfit on single rounds differently by MATLAB release and computer (on
% PVFP_30's first recording R2020b's intercept was 0.019 off Sam's own v8 run, R2026a's 0.00005), so the same
% recording gave a slightly different trace on the rig than on his Mac. In double every release agrees to ~1e-12.
sig = double(sig); iso = double(iso);
iso_c = iso - mean(iso);
coeffs = polyfit(iso_c, sig, 1);
fit = coeffs(1) .* iso_c + coeffs(2);
corrected = sig - fit;
end

function train_onsets = declutter(onsets, gapThresh)
% v8's tms_declutter_trains: a pulse within gapThresh s of the one before it belongs to the same train
onsets = sort(onsets(:));
if isempty(onsets)
    train_onsets = onsets;
    return
end
keep = true(size(onsets));
for i = 2:numel(onsets)
    if onsets(i) - onsets(i-1) < gapThresh
        keep(i) = false;
    end
end
train_onsets = onsets(keep);
end

function relTimes = pulseRelTimes(rawOnsets, trainOnsets, gapThresh)
% v8's tms_pulse_rel_times: each train's pulses (up to gapThresh later, or the next train's start if sooner),
% relative to that train's start
rawOnsets = sort(rawOnsets(:));
trainOnsets = sort(trainOnsets(:));
relChunks = cell(numel(trainOnsets), 1);
for k = 1:numel(trainOnsets)
    lo = trainOnsets(k);
    if k < numel(trainOnsets)
        hi = min(lo + gapThresh, trainOnsets(k+1));
    else
        hi = lo + gapThresh;
    end
    inTrain = rawOnsets(rawOnsets >= lo & rawOnsets < hi);
    relChunks{k} = inTrain - lo;
end
relTimes = cell2mat(relChunks);
end

function key = cacheKey(folder, opt)
t = dir(fullfile(folder, '*.tsq'));
s = '';
for i = 1:numel(t), s = sprintf('%s|%s|%d|%.6f', s, t(i).name, t(i).bytes, t(i).datenum); end
key = sprintf('tms2|%s|%s|ds%g|gap%g|pre%g|post%g|skip%g|epoc%s', folder, s, opt.ds, opt.declutterGap, ...
    opt.trimPre, opt.trimPost, opt.startSkip, opt.epoc);
end

function s = safeName(folder)
[~, s] = fileparts(folder);
s = regexprep(s, '[^\w-]', '_');
if numel(s) > 40, s = s(1:40); end
end

function h = hash(s)
% a short, stable text fingerprint (no Java, no toolbox)
v = double(s);
h1 = mod(sum(v .* (1:numel(v))), 2^31);
h2 = mod(sum(v .* mod((1:numel(v)) * 7919, 104729)), 2^31);
h = sprintf('%08x%08x', h1, h2);
end

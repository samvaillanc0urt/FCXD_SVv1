function R = qt_compare_dlc(sessionDir, varargin)
%QT_COMPARE_DLC  Compare QuickTrack against DLC MidBack for one session.
%
%   R = qt_compare_dlc(sessionDir)
%   R = qt_compare_dlc(sessionDir, 'OutDir', 'D:\QuickTrack_cmp', 'Px', [5 10 20])
%
%   sessionDir must contain (searched recursively, first match):
%     *_preprocessed.mp4                 (tracked by QuickTrack if no result yet)
%     *_analyzed\Tracking.mat  (preferred: Tracking.Smooth.MidBack = what the analysis uses)
%       or a DLC *filtered.csv (MidBack = mean(BetwEars, Tailbase), BetwEars = mean(ears))
%     *_analyzed\Params.mat              (Params.roi, Params.roi_names, Params.px2cm)
%     *_csp_cue_frames.csv  (optional)   N x 2 onset/offset frames -> per-tone ROI time
%
%   Options:
%     'OutDir'   where QuickTrack results go / are looked for (default D:\QuickTrack_cmp\<session>)
%                Never the Box folder.
%     'QT'       an already computed QT struct (skips tracking)
%     'Px'       [5 10 20] distance thresholds, mp4 px
%     'Cutoff'   DLC likelihood cutoff when computing MidBack from the csv
%                (default Params.cutoffThreshold if present, else 0.1)
%
%   Coordinates: DLC is 0-based, QuickTrack is MATLAB 1-based. Distances are
%   computed after DLC + 1. ROI scoring of DLC uses the raw DLC values, the
%   same as BehaviorDEPOT / BehDEPOT_Analysis_SVv5 (so it reproduces their
%   inROIvector); QuickTrack is scored in its own (correct) 1-based frame.
%
%   R fields: n, dist_px (per frame), med_px, p90_px, pctWithin, med_cm,
%   roi(i).name/pctDLC/pctQT/agree/kappa, tone (per-CS+ % time in ROI 1),
%   lag (best frame lag), files.

p = inputParser;
p.addParameter('OutDir', '');
p.addParameter('QT', []);
p.addParameter('Px', [5 10 20]);
p.addParameter('Cutoff', []);
p.parse(varargin{:});
o = p.Results;
sessionDir = char(sessionDir);
[~, sname] = fileparts(sessionDir);

f.mp4    = findOne(sessionDir, '*_preprocessed.mp4');
f.params = findOne(sessionDir, 'Params.mat');
f.track  = findOne(sessionDir, 'Tracking.mat');
f.csv    = findOne(sessionDir, '*filtered.csv');
f.cue    = findOne(sessionDir, '*csp_cue_frames.csv');
R.files = f; R.session = sname;

%% QuickTrack
if ~isempty(o.QT)
    QT = o.QT;
else
    outDir = o.OutDir; if isempty(outDir), outDir = fullfile('D:\QuickTrack_cmp', sname); end
    if ~exist(outDir, 'dir'), mkdir(outDir); end
    [~, vn] = fileparts(f.mp4);
    qf = fullfile(outDir, 'quicktrack', [vn '_quicktrack.mat']);
    if exist(qf, 'file')
        S = load(qf); QT = S.QT;
    else
        QT = fcxd_quick_track(f.mp4, 'OutDir', outDir);
    end
end
% SV, November 11, 2026: I added
if isfield(QT, 'Tail') && ~isfield(QT, 'Tailbase'), QT.Tailbase = QT.Tail; end   % saved before the rename
%
q = QT.MidBack;

%% DLC MidBack
Pm = load(f.params); Params = Pm.Params;
if ~isempty(f.track)
    T = load(f.track); dlc = T.Tracking.Smooth.MidBack(1:2, :); R.dlcSource = 'Tracking.Smooth.MidBack';
else
    cut = o.Cutoff;
    if isempty(cut), if isfield(Params, 'cutoffThreshold'), cut = Params.cutoffThreshold; else, cut = 0.1; end, end
    dlc = midbackFromCsv(f.csv, cut); R.dlcSource = sprintf('csv ears+tailbase, cutoff %.2f', cut);
end
n = min(size(q, 2), size(dlc, 2));
R.nQT = size(q, 2); R.nDLC = size(dlc, 2); R.n = n;
q = q(:, 1:n); dlc = dlc(:, 1:n);

%% per-frame distance (DLC shifted to 1-based)
d = hypot(q(1,:) - (dlc(1,:) + 1), q(2,:) - (dlc(2,:) + 1));
both = ~isnan(d);
R.pctBoth = 100 * mean(both);
R.dist_px = d;
R.med_px = median(d(both)); R.mean_px = mean(d(both)); R.p90_px = prctile(d(both), 90);
R.px = o.Px; R.pctWithin = arrayfun(@(t) 100 * mean(d(both) <= t), o.Px);
if isfield(Params, 'px2cm') && ~isempty(Params.px2cm), R.px2cm = Params.px2cm; R.med_cm = R.med_px / Params.px2cm; else, R.px2cm = NaN; R.med_cm = NaN; end
% systematic offset (QuickTrack - DLC) and best lag
R.offset_px = [median(q(1,both) - dlc(1,both) - 1), median(q(2,both) - dlc(2,both) - 1)];
lags = -10:10; md = zeros(size(lags));
for i = 1:numel(lags)
    L = lags(i); a = max(1, 1+L):min(n, n+L); b = a - L;
    md(i) = median(hypot(q(1,a) - dlc(1,b) - 1, q(2,a) - dlc(2,b) - 1), 'omitnan');
end
[~, ib] = min(md); R.lag = lags(ib); R.med_px_bestLag = md(ib);

%% head / tail ends vs DLC points (if the csv has them)
R.ends = struct();
if ~isempty(f.csv) && isfield(QT, 'Head')
    cut0 = 0.6;
    Mc = readmatrix(f.csv, 'NumHeaderLines', 3);
    fid = fopen(f.csv); fgetl(fid); parts = strsplit(fgetl(fid), ','); fclose(fid);
    parts = lower(regexprep(parts, '[^A-Za-z0-9]', ''));
    col = @(name) find(strcmp(parts, name), 1);
    % SV, November 11, 2026: I changed
    % pairs = {'Head', 'implant'; 'Head', 'nose'; 'Tail', 'tailbase'};
    % to this:
    pairs = {'Head', 'implant'; 'Head', 'nose'; 'Tailbase', 'tailbase'};
    %
    for i = 1:size(pairs, 1)
        xy = pick(Mc, col, pairs(i,2), cut0);
        if isempty(xy), continue; end
        a = QT.(pairs{i,1})(:, 1:n); b = xy(1:n, :)' + 1;
        dd = hypot(a(1,:) - b(1,:), a(2,:) - b(2,:));
        % also the distance if head/tail were swapped -> orientation errors
        % SV, November 11, 2026: I changed
        % other = QT.(char(setdiff({'Head','Tail'}, pairs{i,1})))(:, 1:n);
        % to this:
        other = QT.(char(setdiff({'Head','Tailbase'}, pairs{i,1})))(:, 1:n);
        %
        ds = hypot(other(1,:) - b(1,:), other(2,:) - b(2,:));
        g = ~isnan(dd) & ~isnan(ds);
        nm = sprintf('%s_vs_%s', pairs{i,1}, pairs{i,2});
        R.ends.(nm) = struct('med_px', median(dd(g)), 'pctCorrectEnd', 100 * mean(dd(g) < ds(g)));
    end
end

%% time in ROI
for i = 1:numel(Params.roi)
    poly = Params.roi{i};
    inD = inpolygon(dlc(1,:), dlc(2,:), poly(:,1), poly(:,2));
    inQ = inpolygon(q(1,:), q(2,:), poly(:,1), poly(:,2));
    ok = both;
    R.roi(i).name = char(Params.roi_names{i});
    R.roi(i).pctDLC = 100 * mean(inD(ok));
    R.roi(i).pctQT  = 100 * mean(inQ(ok));
    R.roi(i).agree  = 100 * mean(inD(ok) == inQ(ok));
    R.roi(i).kappa  = kappa(inD(ok), inQ(ok));
    R.roi(i).inDLC = inD; R.roi(i).inQT = inQ;
end

%% per CS+ tone (% of tone frames in the first ROI, usually 'platform')
R.tone = [];
if ~isempty(f.cue) && ~isempty(Params.roi)
    cue = readmatrix(f.cue);
    ip = find(strcmpi(cellfun(@char, Params.roi_names, 'UniformOutput', false), 'platform'), 1);
    if isempty(ip), ip = 1; end
    t = NaN(size(cue,1), 2);
    for k = 1:size(cue,1)
        a = max(1, cue(k,1)); b = min(n, cue(k,2));
        if b > a
            t(k,1) = 100 * mean(R.roi(ip).inDLC(a:b));
            t(k,2) = 100 * mean(R.roi(ip).inQT(a:b));
        end
    end
    R.tone = array2table([(1:size(cue,1))', t, t(:,2) - t(:,1)], ...
        'VariableNames', {'tone', 'pctDLC', 'pctQT', 'diff'});
    R.toneROI = R.roi(ip).name;
    R.toneMeanAbsDiff = mean(abs(t(:,2) - t(:,1)), 'omitnan');
end

%% print
fprintf('\n== %s  (%d frames; QT %d, DLC %d; DLC = %s)\n', sname, n, R.nQT, R.nDLC, R.dlcSource);
fprintf('  distance QT vs DLC MidBack: median %.1f px (%.2f cm), p90 %.1f px; within %s px: %s %%\n', ...
    R.med_px, R.med_cm, R.p90_px, mat2str(o.Px), mat2str(round(R.pctWithin, 1)));
fprintf('  offset (QT-DLC) [x y] = %s px; best lag %d frames (median %.1f px)\n', mat2str(round(R.offset_px, 1)), R.lag, R.med_px_bestLag);
for i = 1:numel(R.roi)
    fprintf('  ROI %-9s time-in: DLC %.1f%%  QT %.1f%%  frame agreement %.1f%%  kappa %.3f\n', ...
        R.roi(i).name, R.roi(i).pctDLC, R.roi(i).pctQT, R.roi(i).agree, R.roi(i).kappa);
end
if ~isempty(R.tone)
    fprintf('  per CS+ %% on %s: mean |QT-DLC| = %.1f points over %d tones\n', R.toneROI, R.toneMeanAbsDiff, height(R.tone));
end
fn = fieldnames(R.ends);
for i = 1:numel(fn)
    fprintf('  %-18s median %.1f px, nearer end correct in %.1f%% of frames\n', fn{i}, R.ends.(fn{i}).med_px, R.ends.(fn{i}).pctCorrectEnd);
end
end

%% ------------------------------------------------------------------------
function p = findOne(d, pat)
s = dir(fullfile(d, '**', pat));
s = s(~[s.isdir]);
if isempty(s), p = ''; else, p = fullfile(s(1).folder, s(1).name); end
end

function mb = midbackFromCsv(csvFile, cut)
M = readmatrix(csvFile, 'NumHeaderLines', 3);
fid = fopen(csvFile); fgetl(fid); parts = strsplit(fgetl(fid), ','); fclose(fid);
parts = lower(regexprep(parts, '[^A-Za-z0-9]', ''));
col = @(name) find(strcmp(parts, name), 1);       % first column of a part (x)
le = pick(M, col, {'leftear','lear','earleft'}, cut);
re = pick(M, col, {'rightear','rear','earright'}, cut);
tb = pick(M, col, {'tailbase','tailbse','tail_base','basetail'}, cut);
mbDirect = pick(M, col, {'midback'}, cut);
if ~isempty(mbDirect)
    mb = mbDirect;
else
    ears = (le + re) / 2;
    mb = (ears + tb) / 2;
end
mb = mb';
end

function xy = pick(M, col, names, cut)
xy = [];
for i = 1:numel(names)
    c = col(names{i});
    if ~isempty(c)
        xy = M(:, c:c+1);
        xy(M(:, c+2) <= cut, :) = NaN;
        return
    end
end
end

function k = kappa(a, b)
a = a(:); b = b(:);
po = mean(a == b);
pe = mean(a) * mean(b) + mean(~a) * mean(~b);
k = (po - pe) / max(1 - pe, eps);
end

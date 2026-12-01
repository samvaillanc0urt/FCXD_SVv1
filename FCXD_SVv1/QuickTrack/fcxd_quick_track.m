function QT = fcxd_quick_track(videoFile, varargin)
%FCXD_QUICK_TRACK  Fast BIOBSERVE-style mouse tracking (no DeepLabCut).
%
%   QT = fcxd_quick_track(videoFile)
%   QT = fcxd_quick_track(videoFile, 'Name', value, ...)
%   QT = fcxd_quick_track(videoFile, 'Settings', 'my_rig.json')   % saved by qt_tuner
%
%   videoFile : <session>_preprocessed.mp4  (640 x 480 video under an info bar)
%               or a raw <ID>_camera_<time>.avi  (e.g. 1024x768, no bar)
%
%   Many videos at once: qt_batch.  Sliders + preview: qt_tuner.
%
%   Method (same idea as BIOBSERVE Viewer "contrast filter"):
%     1. Background = 90th percentile of ~240 frames spread over the whole
%        session (dark mouse -> the bright value is the empty floor), then
%        re-estimated as the median with the detected mouse masked out.
%     2. Per frame: gain-normalise (camera auto gain), subtract background,
%        threshold dark pixels, pick the blob that is thickest (body; the
%        fibre cable and tail are thin), with a bonus if the bright head
%        cap / implant sits next to it.
%     3. Body = opening of the blob (drops tail + cable); centroid = body
%        centre (comparable to DLC MidBack).
%     4. Body axis from second moments; head end = end nearest the bright
%        cap if visible, else temporal continuity, else body taper.
%        Tail point = other end (approx. tail base).
%     5. Jump filter (BIOBSERVE "Max. velocity"), short-gap interpolation,
%        light smoothing.
%
%   OUTPUT COORDINATES: pixels of <session>_preprocessed.mp4 (640 x 480+barH),
%   MATLAB 1-based image coordinates, [x;y] = [column;row], bar included,
%   i.e. the same frame as BehaviorDEPOT ROIs (Params.roi) and rois.mp4.
%   For a raw video of W x H px:  x_mp4 = (x_raw-0.5)*640/W + 0.5
%                                 y_mp4 = (y_raw-0.5)*480/H + 0.5 + barH  (barH default 76)
%   (DLC csv coordinates are 0-based: x_matlab = x_dlc + 1.)
%
%   Main outputs (QT struct):
%     QT.MidBack       2 x N body centre, cleaned + smoothed (drop-in for Tracking.Smooth.MidBack)
%   SV, November 11, 2026: I changed
%     QT.Head, QT.Tail 2 x N head end and tail-base end of the body axis (experimental)
%   to this:
%     QT.Head, QT.Tailbase  2 x N head end and tail base of the body axis (experimental)
%                      (Sam: name it Tailbase, not Tail. Results saved before 2026-11-11 have QT.Tail.)
%
%     QT.ok            1 x N logical, mouse found (before gap filling)
%     QT.area_px       body area, mp4 px^2
%     QT.angle_deg     body axis angle tail->head (image coords, y down)
%     QT.raw           unsmoothed per-frame values
%     QT.fps, QT.nFrames, QT.barH, QT.params, QT.timing_s
%
%   Options (BIOBSERVE name in brackets):
%     'Mode'        'dark' (default; dark mouse) | 'bright'      [Tracking mode]
%     'K'           4    threshold in robust noise SDs          [Background filter sensitivity]
%     'MinContrast' 10   min grey-level drop (0-255)            [Background filter sensitivity]
%     'RelContrast' 0.25 min drop as a fraction of the background  [Animal filter]
%     'StrictContrast' 0.55 "very dark" (black fur) drop used for the centroid
%     'MinArea'     250  smallest blob that can be the mouse, mp4 px^2  [min. animal size]
%     'MaxJump'     40   mp4 px per frame; larger = outlier     [Max. velocity]
%     'MaxGap'      25   frames; gaps up to this are interpolated
%     'SmoothWin'   5    frames (moving median then mean)       [track correction]
%     'Mask'        []   Nx2 polygon in mp4 px; track only inside it  [Tracking area]
%     'Settings'    ''   .json file saved by qt_tuner (or a struct): its values
%                        replace the defaults; options passed here still win
%     'BarH'        []   auto: mp4 -> H-480, raw -> 76
%     'WorkWidth'   320  processing width (px) after block averaging
%     'NBg'         240  frames sampled for the background
%     'BgPrct'      90   background percentile (dark mode; 10 in bright mode)
%     'Frames'      []   [first last] frame range (default all)
%     'UseParallel' true parpool workers (Parallel Computing Toolbox)
%     'Workers'     []   pool size ([] = keep the open pool / MATLAB default)
%     'Model'       []   background model from qt_tuner (skips the background pass)
%     'Stage'       'track'  'model' = build the background model and return it
%     'Save'        true write <video>_QuickTrack.csv (DLC layout, point Mid_Back
%                        only; 0-based px; likelihood 1/0.5/0 = tracked/gap-filled/
%                        missing) next to the video, and quicktrack\<video>_quicktrack.mat
%                        (full QT struct) in a subfolder - never a top-level .mat
%     'OutDir'      ''   default: folder of the video
%     'AllowBox'    false refuse to write into a ...\Box\... folder
%     'Verbose'     true
%
%   Example:
%     QT = fcxd_quick_track('D:\data\M1_TrainD1_preprocessed.mp4');
%     plot(QT.MidBack(1,:), QT.MidBack(2,:)); axis ij image
%
%   See also qt_tuner, qt_batch, qt_compare_dlc, qt_qc_frames.

tAll = tic;
p = inputParser;
p.addRequired('videoFile', @(s) ischar(s) || isstring(s));
p.addParameter('Mode', 'dark');
p.addParameter('BarH', []);
p.addParameter('WorkWidth', 320);
p.addParameter('NBg', 240);
p.addParameter('BgPrct', []);
p.addParameter('K', 4);
p.addParameter('MinContrast', 10);
p.addParameter('RelContrast', 0.25);
p.addParameter('StrictContrast', 0.55);
p.addParameter('MinArea', 250);
p.addParameter('MaxJump', 40);
p.addParameter('MaxGap', 25);
p.addParameter('SmoothWin', 5);
p.addParameter('Mask', []);
p.addParameter('Frames', []);
p.addParameter('UseParallel', true);
p.addParameter('Workers', []);
p.addParameter('Settings', []);
p.addParameter('Model', []);
p.addParameter('Stage', 'track');
p.addParameter('Save', true);
p.addParameter('OutDir', '');
p.addParameter('AllowBox', false);
p.addParameter('Verbose', true);
% SV, November 13, 2026: I added
% (FCXD_SVv1 v1.6.0) opt-in: the session's empty-box photo as the background (frames still give the
% noise estimate), and the Setup screen's exclusion brush mask (white = tracked, black = ignored).
% Both are camera pictures (e.g. 1024 x 768); they are scaled to the video's picture area.
p.addParameter('EmptyBox', []);      % uint8 image or .png file
p.addParameter('Exclude', []);       % logical image (true = ignore) or .png file (black = ignore)
%
% SV, November 16, 2026: I added
% (FCXD_SVv1 v1.6.5) the Animal filter's reference capped at the floor's typical brightness (see processStack);
% false = the old rule, for comparisons
p.addParameter('CapRef', true);
%
p.parse(videoFile, varargin{:});
o = p.Results;
o = mergeSettings(o, p.UsingDefaults);
if strcmpi(o.Stage, 'functions'), QT = qtFunctions(); return; end   % for qt_tuner
videoFile = char(videoFile);
say = @(varargin) o.Verbose && fprintf(varargin{:});
if isempty(o.BgPrct), if strcmpi(o.Mode, 'bright'), o.BgPrct = 10; else, o.BgPrct = 90; end, end

%% ---- video geometry ------------------------------------------------------
v = VideoReader(videoFile);
W = v.Width; H = v.Height; fps = v.FrameRate; nAll = v.NumFrames;
[~, vname, vext] = fileparts(videoFile);
isMp4 = strcmpi(vext, '.mp4') || contains(lower(vname), '_preprocessed');
G = makeGeom(W, H, isMp4, o);
if isempty(o.Frames), fr = [1 nAll]; else, fr = [max(1,o.Frames(1)) min(nAll,o.Frames(2))]; end
N = fr(2) - fr(1) + 1;
say('QuickTrack: %s\n  %dx%d @ %.2f fps, frames %d-%d (%d), bar %d px, work %dx%d (1/%d)\n', ...
    [vname vext], W, H, fps, fr(1), fr(2), N, G.barH, G.w, G.h, G.f);
P = makeParams(G, o);
% SV, November 13, 2026: I added  (exclusion brush mask -> left out of the work grid)
if ~isempty(o.Exclude)
    ex = o.Exclude;
    if ischar(ex) || isstring(ex), ex = imread(char(ex)); ex = ex(:, :, 1) < 128; end
    exC = pictureCanvas(logical(ex), G);
    exW = reshape(mean(mean(reshape(double(exC(P.rows, P.cols)), P.f, P.h, P.f, P.w), 1), 3), P.h, P.w) >= 0.5;
    P.mask = P.mask & ~exW;
    say('  exclusion mask: %.1f%% of the picture left out\n', 100 * mean(exW(:)));
end
%

% Parallel Computing Toolbox is optional: without it (or if the pool won't start) track on one core
useP = o.UseParallel && license('test', 'distrib_computing_toolbox') && ~isempty(ver('parallel'));
nW = 1; Cv = [];
if useP
    try
        nW = ensurePool(o.Workers);
        % one VideoReader per worker, reused (each new reader scans the whole file)
        Cv = parallel.pool.Constant(@() VideoReader(videoFile));
    catch e
        useP = false; nW = 1; Cv = [];
        say('  parallel pool would not start (%s): tracking on one core instead\n', e.message);
    end
end

%% ---- background (two passes) ---------------------------------------------
tBg = tic;
if ~isempty(o.Model)
    Mo = o.Model;
    if ~isequal([Mo.G.h Mo.G.w Mo.G.f Mo.G.barH], [G.h G.w G.f G.barH])
        error('QuickTrack:model', 'Model was made for a different video size.');
    end
    P = copyBackground(P, Mo.P);
    say('  background: from model (%s)\n', Mo.videoFile);
else
    bidx = bgFrames(nAll, o.NBg);
    [B, BX] = sampleFrames(videoFile, bidx, P, useP, nW, Cv);
    P = bgFromStack(B, BX, P, o);
    say('  background: %d frames, noise sd %.2f grey levels (%.1fs)\n', numel(bidx), P.sigma, toc(tBg));
    % SV, November 13, 2026: I added
    % (empty-box photo: the background where the mouse never was, e.g. a mouse that sits on the platform
    % all session; the sampled frames still give the noise estimate)
    if ~isempty(o.EmptyBox)
        eb = o.EmptyBox;
        if ischar(eb) || isstring(eb), eb = imread(char(eb)); end
        eb = eb(:, :, 1);
        cv = pictureCanvas(eb, G);
        [Se, Sx] = prepFrames(reshape(cv, size(cv, 1), size(cv, 2), 1, 1), P);
        P.bg = Se; P.bgMax = Sx; P.bgSubMed = median(Se(P.sub));
        P.sigma = noiseSigma(B, Se, P); P.bgS = smoothD(P.bg);
        say('  background: the empty-box photo (noise sd %.2f from the frames)\n', P.sigma);
    end
    %
    if strcmpi(o.Stage, 'model')        % keep the frames: qt_tuner's quick test uses them
        sample = struct('idx', bidx, 'B', uint8(B), 'BX', uint8(BX));
    end
    clear B BX
end
if strcmpi(o.Stage, 'model')
    if ~exist('sample', 'var'), sample = []; end
    QT = struct('kind', 'quicktrack_model', 'videoFile', videoFile, 'G', G, 'P', P, ...
        'opts', rmfield(o, {'Model', 'Settings'}), 'fps', fps, 'nFrames', nAll, 'sample', sample);
    return
end

%% ---- main pass -----------------------------------------------------------
tMain = tic;
bs = 200;                                        % frames per processing block
if useP && N > 4*bs
    nCh = min(ceil(N/bs), 3*nW);
    edges = round(linspace(fr(1)-1, fr(2), nCh + 1));
    chunkRes = cell(1, nCh);
    parfor c = 1:nCh
        chunkRes{c} = trackRange(Cv.Value, edges(c)+1, edges(c+1), bs, P);
    end
    M = cat(1, chunkRes{:});
else
    M = trackRange(videoFile, fr(1), fr(2), bs, P);
end
clear Cv
tm = toc(tMain);
say('  main pass: %d frames in %.1fs (%.0f fps)\n', N, tm, N/tm);

%% ---- assemble ------------------------------------------------------------
QT = finishTrack(M, G, P, o);
QT.videoFile  = videoFile;
QT.frames     = fr;
QT.nFrames    = N;
QT.fps        = fps;
QT.params     = rmfield(o, {'videoFile', 'Model'});
% SV, November 13, 2026: I added  (keep the file names / a note, not the pictures)
for fn = {'EmptyBox', 'Exclude'}
    if ~isempty(o.(fn{1})) && ~(ischar(o.(fn{1})) || isstring(o.(fn{1}))), QT.params.(fn{1}) = 'image given'; end
end
%
QT.params.workFactor = G.f; QT.params.workSize = [G.w G.h]; QT.params.mp4PerWork = G.s2mp4;
QT.params.backgroundFromModel = ~isempty(o.Model);
QT.timing_s   = toc(tAll);
QT = orderfields(QT);
say('  found %.1f%% of frames; total %.1fs = %.2fx real time\n', QT.pctFound, QT.timing_s, QT.timing_s/(N/fps));

if o.Save
    outDir = o.OutDir; if isempty(outDir), outDir = fileparts(videoFile); end
    if ~o.AllowBox && contains(lower(outDir), [filesep 'box' filesep])
        warning('QuickTrack: not writing into Box folder %s (pass OutDir, or AllowBox=true).', outDir);
    else
        % 1) DLC-layout csv next to the video (PMA_Analysis importer contract):
        %    3 header rows, one row per frame, 0-based frame index and 0-based px,
        %    likelihood 1 = tracked, 0.5 = gap-filled, 0 = missing (NaN).
        %    Only Mid_Back: Head/Tail ends were 50-76% correctly oriented vs
        %    DLC (2026-11-09 validation) and stay in the .mat as experimental.
        csvFile = fullfile(outDir, [vname '_QuickTrack.csv']);
        writeDlcCsv(csvFile, fr, {'Mid_Back'}, {QT.MidBack}, {QT.ok});
        % 2) full struct in a subfolder: no extra top-level .mat in session
        %    folders (calcCueFrames / photometry pick up the first .mat)
        sub = fullfile(outDir, 'quicktrack'); if ~exist(sub, 'dir'), mkdir(sub); end
        save(fullfile(sub, [vname '_quicktrack.mat']), 'QT', '-v7.3');
        QT.csvFile = csvFile;
        say('  saved %s\n        and quicktrack\\%s_quicktrack.mat\n', csvFile, vname);
    end
end
end

%% =========================================================================
function o = mergeSettings(o, usingDefaults)
% values from a qt_tuner settings file replace defaults (not explicit options)
S = o.Settings;
if isempty(S), return; end
if ischar(S) || isstring(S), S = jsondecode(fileread(char(S))); end
skip = {'videoFile', 'Settings', 'Model', 'Stage', 'Frames', 'Save', 'OutDir', 'AllowBox', 'Verbose'};
fn = fieldnames(S);
for i = 1:numel(fn)
    if isfield(o, fn{i}) && ismember(fn{i}, usingDefaults) && ~ismember(fn{i}, skip)
        o.(fn{i}) = S.(fn{i});
    end
end
if isfield(o, 'Mask') && ~isempty(o.Mask), o.Mask = reshape(double(o.Mask), [], 2); end
end

% SV, November 13, 2026: I added
function c = pictureCanvas(img, G)
% a camera picture (empty box / exclusion mask) placed on a full video frame: scaled to the picture
% area under the info bar (mp4) or to the whole frame (raw video)
how = 'bilinear'; if islogical(img), how = 'nearest'; end
if G.isMp4
    c = zeros(G.H, G.W, 'like', img);
    % SV, November 13, 2026: I changed
    % c(G.barH + 1:G.H, :) = imresize(img, [G.H - G.barH, G.W], how);
    % to this:
    bb = 0; if isfield(G, 'barBottom'), bb = G.barBottom; end     % (v1.6.4: bottom info bar)
    c(G.barH + 1:G.H - bb, :) = imresize(img, [G.H - G.barH - bb, G.W], how);
    %
else
    c = imresize(img, [G.H G.W], how);
end
end
%

function F = qtFunctions()
% building blocks used by qt_tuner (live preview, test runs, live camera)
F = struct('makeGeom', @makeGeom, 'makeParams', @makeParams, 'prepFrames', @prepFrames, ...
    'processStack', @processStack, 'bgFromStack', @bgFromStack, 'candidatesToMp4', @candidatesToMp4, ...
    'chooseTrack', @chooseTrack, 'finishTrack', @finishTrack, 'sampleFrames', @sampleFrames, ...
    'copyBackground', @copyBackground, 'ensurePool', @ensurePool, 'writeDlcCsv', @writeDlcCsv, ...
    'bgFrames', @bgFrames);
end

function nW = ensurePool(nWant)
pool = gcp('nocreate');
if ~isempty(pool) && ~isempty(nWant) && pool.NumWorkers ~= nWant, delete(pool); pool = []; end
if isempty(pool)
    c = parcluster('local');
    if isempty(nWant)
        pool = parpool(c);
    else
        c.NumWorkers = max(c.NumWorkers, nWant);   % in memory only, profile not saved
        pool = parpool(c, nWant);
    end
end
nW = pool.NumWorkers;
end

function G = makeGeom(W, H, isMp4, o)
% SV, November 13, 2026: I changed
% if isMp4
%     barH = o.BarH; if isempty(barH), barH = H - 480; end
%     rows = barH+1:H; cols = 1:W;
% else
%     barH = o.BarH; if isempty(barH), barH = 76; end
%     rows = 1:H; cols = 1:W;
% end
% to this:
% (FCXD_SVv1 v1.6.4, Sam: a second info bar at the bottom of _preprocessed.mp4 with the live tracking
% numbers, 108 px. The picture is 480 px between the two bars: a video 480 + 108 + 0/76/110 px high has
% the bottom bar. barBottom = rows under the picture)
barBottom = 0;
if isMp4
    barH = o.BarH;
    % SV, November 19, 2026: I changed
    % if isempty(barH)
    %     extra = H - 480;
    %     if any(extra - 108 == [0 76 110]), barBottom = 108; end
    %     barH = extra - barBottom;
    % elseif H - 480 - barH == 108
    %     barBottom = 108;
    % end
    % to this:
    % (FCXD_SVv1 v1.6.9: the sleek top bar is 88 px with the ROI / freezing timelines in it, the bottom bar 70 px
    % (tiles only): 88 + 70 rows; no older layout has 158 or 88 rows outside the picture)
    if isempty(barH)
        extra = H - 480;
        if any(extra - 108 == [0 76 110]), barBottom = 108;
        elseif extra - 70 == 88, barBottom = 70;
        end
        barH = extra - barBottom;
    elseif H - 480 - barH == 108
        barBottom = 108;
    elseif H - 480 - barH == 70
        barBottom = 70;
    end
    %
    rows = barH+1:H-barBottom; cols = 1:W;
else
    barH = o.BarH; if isempty(barH), barH = 76; end
    rows = 1:H; cols = 1:W;
end
%
sx = 640 / numel(cols); sy = 480 / numel(rows);           % content px -> mp4 px
f = max(1, round(numel(cols) / o.WorkWidth));            % block-average factor
h = floor(numel(rows)/f); w = floor(numel(cols)/f);
rows = rows(1:h*f); cols = cols(1:w*f);
s2mp4 = f * [sx sy];                                     % mp4 px per work px
% SV, November 13, 2026: I changed
% G = struct('W', W, 'H', H, 'isMp4', isMp4, 'barH', barH, 'rows', rows, 'cols', cols, ...
%     'f', f, 'h', h, 'w', w, 's2mp4', s2mp4, 'pxs', mean(s2mp4));
% to this:
G = struct('W', W, 'H', H, 'isMp4', isMp4, 'barH', barH, 'rows', rows, 'cols', cols, ...
    'f', f, 'h', h, 'w', w, 's2mp4', s2mp4, 'pxs', mean(s2mp4), 'barBottom', barBottom);
%
end

function P = makeParams(G, o, P)
% thresholds + geometry (keeps background fields of an existing P)
if nargin < 3, P = struct(); end
P.f = G.f; P.rows = G.rows; P.cols = G.cols; P.h = G.h; P.w = G.w;
if ~isempty(o.Mask)
    [U, V] = meshgrid(1:G.w, 1:G.h);
    P.mask = inpolygon((U - 0.5) * G.s2mp4(1) + 0.5, (V - 0.5) * G.s2mp4(2) + 0.5 + G.barH, ...
        o.Mask(:,1), o.Mask(:,2));
else
    P.mask = true(G.h, G.w);
end
pxs = G.pxs;
P.minArea  = o.MinArea / pxs^2;    % mp4 px^2 -> work px^2 (a mouse body is ~2000-6000 mp4 px^2)
P.coreFrac = 0.5;                  % body = opening, radius coreFrac*halfwidth
P.capMin   = 30 / pxs^2;           % bright cap: min area (mp4 px^2 -> work)
P.capMax   = 1500 / pxs^2;
P.K = o.K; P.minC = o.MinContrast; P.relC = o.RelContrast; P.dark = ~strcmpi(o.Mode, 'bright');
P.relStrict = o.StrictContrast;    % "very dark" = drop >= this fraction of the background
P.capRef = ~isfield(o, 'CapRef') || isequal(o.CapRef, true);   % SV, November 16, 2026: I added (v1.6.5, see processStack)
P.strictMinFrac = 0.3;             % use the very-dark part if it covers >= 30% of the body
end

function P = copyBackground(P, Q)
for fn = {'bg', 'bgMax', 'sub', 'bgSubMed', 'sigma', 'bgS'}
    P.(fn{1}) = Q.(fn{1});
end
end

function idx = bgFrames(nAll, nb)
% background frames spread over the whole video. Where possible on the
% 250-frame grid: x264's default keyframe interval, so each seek decodes
% ~1 frame instead of up to 250 (about 2x faster).
nb = min(nb, nAll);
grid = 251:250:nAll-1;
if numel(grid) >= nb
    idx = grid(unique(round(linspace(1, numel(grid), nb))));
else
    idx = unique(round(linspace(1, nAll, nb + 2))); idx = idx(2:end-1);
end
end

function [B, BX] = sampleFrames(videoFile, idx, P, useP, nW, Cv)
% block-mean and block-max images of the given frames (frame-exact read)
% Cv: optional parallel.pool.Constant holding a VideoReader per worker
if nargin < 6, Cv = []; end
if useP && nW > 1
    grp = round(linspace(0, numel(idx), nW + 1));
    Bc = cell(1, nW); Xc = cell(1, nW);
    if isempty(Cv), Cv = parallel.pool.Constant(@() VideoReader(videoFile)); end
    parfor c = 1:nW
        vr = Cv.Value;
        ii = idx(grp(c)+1:grp(c+1));
        Bk = zeros(P.h, P.w, numel(ii), 'single'); Xk = Bk;
        for k = 1:numel(ii), [Bk(:,:,k), Xk(:,:,k)] = prepFrames(read(vr, ii(k)), P); end
        Bc{c} = Bk; Xc{c} = Xk;
    end
    B = cat(3, Bc{:}); BX = cat(3, Xc{:});
else
    vr = VideoReader(videoFile);
    B = zeros(P.h, P.w, numel(idx), 'single'); BX = B;
    for k = 1:numel(idx), [B(:,:,k), BX(:,:,k)] = prepFrames(read(vr, idx(k)), P); end
end
end

function P = bgFromStack(B, BX, P, o)
% background from sampled frames: percentile, then median with the mouse masked
P.bgMax = median(BX, 3);           % background of the block MAX (bright head cap)
P.sub = round(linspace(1, P.h*P.w, min(4000, P.h*P.w)));
if isfield(P, 'bgS'), P = rmfield(P, 'bgS'); end
bg0 = prctile(B, o.BgPrct, 3);
P.bg = bg0; P.bgSubMed = median(bg0(P.sub)); P.sigma = noiseSigma(B, bg0, P);
% pass 2: mask the detected mouse in every sample, median of the rest
[~, masks] = processStack(B, P, true);
Bm = B; Bm(masks) = NaN;
bg1 = median(Bm, 3, 'omitnan');
nUsed = sum(~masks, 3);
fallback = isnan(bg1) | nUsed < 5;
bg1(fallback) = bg0(fallback);
P.bg = bg1; P.bgSubMed = median(bg1(P.sub)); P.sigma = noiseSigma(B, bg1, P);
P.bgS = smoothD(P.bg);                 % for the strict (very dark) mask
end

function QT = finishTrack(M, G, P, o)
% candidate table -> chosen track, head/tail, gap fill, smoothing (mp4 px)
[C, nCand] = candidatesToMp4(M, G);
NC = size(C, 1); K = size(C, 2); N = size(C, 3);
[sel, hwTyp] = chooseTrack(C, o.MaxJump);       % temporal choice among candidates (Viterbi)
ok = sel > 0;
Gs = NaN(NC, N);
for j = 1:K, use = sel == j; Gs(:, use) = squeeze(C(:, j, use)); end
cx = Gs(1,:); cy = Gs(2,:); area_px = Gs(3,:); halfW_px = Gs(4,:);
e1x = Gs(5,:); e1y = Gs(6,:); e2x = Gs(7,:); e2y = Gs(8,:); taper = Gs(9,:);
capx = Gs(10,:); capy = Gs(11,:);
swapped = sel > 1;

x = cx; y = cy;
mx = movmedian(x, 7, 'omitnan'); my = movmedian(y, 7, 'omitnan');
jump = hypot(x - mx, y - my) > o.MaxJump;
x(jump) = NaN; y(jump) = NaN;
valid = ~isnan(x);

xi = fillGaps(x, o.MaxGap); yi = fillGaps(y, o.MaxGap);
sw = o.SmoothWin;
if sw > 1
    xs = movmean(movmedian(xi, sw, 'omitnan'), sw, 'omitnan'); xs(isnan(xi)) = NaN;
    ys = movmean(movmedian(yi, sw, 'omitnan'), sw, 'omitnan'); ys(isnan(yi)) = NaN;
else
    xs = xi; ys = yi;
end

% head direction: 16 directions around the body, scored per frame (holder
% texture etc., see headScores), smoothed over time (Viterbi); head = implant
% position ~1.17 body half-widths out, tail base ~1.2 half-widths the other way
sc = Gs(13:12+nSec(), :); sc(:, ~valid) = 0;
[th, headConf] = headDirection(sc, valid);
hwS = movmedian(halfW_px, 25, 'omitnan'); hwS = fillGaps(hwS, Inf);
hx = xs + 1.17 * hwS .* cos(th); hy = ys + 1.17 * hwS .* sin(th);
tx = xs - 1.20 * hwS .* cos(th); ty = ys - 1.20 * hwS .* sin(th);

QT = struct();
QT.barH       = G.barH;
% SV, November 13, 2026: I changed
% QT.mp4Size    = [640 480+G.barH];
% to this:
QT.mp4Size    = [640 480+G.barH+G.barBottom];     % (v1.6.4: + the bottom info bar, if any)
QT.barBottom  = G.barBottom;
%
QT.coords     = 'mp4 px, MATLAB 1-based [x;y], bar included (same frame as Params.roi / rois.mp4)';
QT.MidBack    = [xs; ys];
QT.Head       = [hx; hy];
% SV, November 11, 2026: I changed
% QT.Tail       = [tx; ty];
% to this:
QT.Tailbase   = [tx; ty];               % the tail base (Sam: call it that, not "Tail")
%
QT.angle_deg  = th * 180 / pi;           % direction centre -> head (image coords, y down)
QT.headConfidence = headConf;            % best direction's score minus the mean (0 = no evidence)
QT.ok         = valid;
QT.area_px    = area_px;
QT.raw = struct('x', cx, 'y', cy, 'ok', ok, 'jumpRejected', jump, 'notThickest', swapped, ...
    'cap', [capx; capy], 'e1', [e1x; e1y], 'e2', [e2x; e2y], 'taper', taper, ...
    'halfW_px', halfW_px, 'halfW_typical', hwTyp, 'nCand', nCand);
QT.background = P.bg;
QT.noiseSigma = P.sigma;
QT.pctFound   = 100 * mean(valid);
QT.method     = 'fcxd_quick_track v1.2: bg subtraction + thickest/cap-adjacent blob + opening centroid; head = 16-direction holder score + Viterbi';
QT.created    = datestr(now, 'yyyy-mm-dd HH:MM:SS');
end

function n = nSec(), n = 16; end                 % head directions
function n = nCol(), n = 12 + nSec(); end        % values per candidate

function [th, conf] = headDirection(sc, valid)
% sc: nSec x N scores (0 where no evidence). Viterbi over directions with a
% turning cost, then refine within +-1 sector and smooth the angle.
nS = nSec(); N = size(sc, 2);
cen = -pi + (0.5:nS) * 2*pi/nS;
ad = abs(angle(exp(1i * (cen' - cen))));
Tc = 3 * min(ad, pi/2) / (pi/8);                 % lambda 3 (2-8 were equivalent vs DLC)
E = -sc; E = E - min(E, [], 1);
cost = E(:, 1); bp = zeros(nS, N, 'uint8');
for k = 2:N
    [mn, ib] = min(cost + Tc, [], 1);
    cost = mn' + E(:, k); bp(:, k) = ib';
end
st = zeros(1, N); [~, s] = min(cost);
for k = N:-1:1, st(k) = s; if k > 1, s = double(bp(s, k)); end, end
% refine: score-weighted mean direction of the chosen sector and its neighbours
idx = [mod(st - 2, nS) + 1; st; mod(st, nS) + 1];
wv = exp(sc(sub2ind(size(sc), idx, repmat(1:N, 3, 1))));
vx = sum(wv .* cos(cen(idx)), 1); vy = sum(wv .* sin(cen(idx)), 1);
vx = movmean(vx ./ sum(wv, 1), 5); vy = movmean(vy ./ sum(wv, 1), 5);
th = atan2(vy, vx);
conf = sc(sub2ind(size(sc), st, 1:N)) - mean(sc, 1);
conf(~valid) = 0;
end

function sc = headScores(bodyIdx, cx, cy, hw, bw, R, Sg, P)
% Score 16 directions around the body centre for "head": features of the ring
% just outside the body (the white implant holder with dark print gives
% texture; the thin tail reaches farther out). Features are z-scored across
% the 16 directions within the frame (no rig-specific scale), then weighted.
% Weights: logistic fit vs DLC implant on 5 PVFP sessions (2026-11-10);
% leave-one-session-out after smoothing: right half 83-100% (mean 94%).
W = [0.383 0.033 2.074 -0.200 -0.453 0.639 -0.505 -0.514];
nS = nSec(); sc = zeros(1, nS);
if isempty(bodyIdx) || ~(hw > 0), return; end
[br, bc] = ind2sub([P.h P.w], bodyIdx);
pad = ceil(2.5 * hw) + 2;
r0 = max(1, min(br) - pad); r1 = min(P.h, max(br) + pad); c0 = max(1, min(bc) - pad); c1 = min(P.w, max(bc) + pad);
body = false(r1 - r0 + 1, c1 - c0 + 1); body(sub2ind(size(body), br - r0 + 1, bc - c0 + 1)) = true;
dB = bwdist(body);
ring = ~body & dB <= max(3, 0.9 * hw);
far = dB > 0.9 * hw & dB <= 2.5 * hw;
[U, V] = meshgrid(c0:c1, r0:r1);
sec = mod(floor((atan2(V - cy, U - cx) + pi) / (2*pi) * nS), nS) + 1;
Rw = double(R(r0:r1, c0:c1)); bw = double(bw(r0:r1, c0:c1)); Sw = Sg(r0:r1, c0:c1);
acc = @(s, v) accumarray(s, v, [nS 1]);
s1 = sec(ring); r = Rw(ring); n1 = acc(s1, 1); d1 = max(n1, 1);
m1 = acc(s1, r) ./ d1; v1 = max(acc(s1, r.^2) ./ d1 - m1.^2, 0) .* n1 ./ max(n1 - 1, 1);
f = [acc(s1, max(r, 0)) ./ d1, acc(s1, max(-r, 0)) ./ d1, sqrt(v1), acc(s1, bw(ring)) ./ d1, ...
     acc(s1, double(Sw(ring) > 200)) ./ d1, acc(s1, double(abs(r) > 25)) ./ d1, zeros(nS, 2)];
s2 = sec(far); rf = Rw(far); n2 = acc(s2, 1); d2 = max(n2, 1);
m2 = acc(s2, rf) ./ d2; v2 = max(acc(s2, rf.^2) ./ d2 - m2.^2, 0) .* n2 ./ max(n2 - 1, 1);
f(:, 7) = acc(s2, bw(far)) ./ d2; f(:, 8) = sqrt(v2);
f(n2 < 3, 7:8) = 0;
f(n1 < 3, :) = 0;
Z = (f - mean(f, 1)) ./ max(std(f, 0, 1), 1e-6);
s = (Z * W')';
sc = (circshift(s, 1, 2) + 2 * s + circshift(s, -1, 2)) / 4;
end

function [C, nCand] = candidatesToMp4(M, G)
% M: N x (1 + K*NC) work-px rows -> C: NC x K x N in mp4 px
% per candidate: [cx cy area hw e1x e1y e2x e2y taper capx capy capAdj headScore(1:16)]
NC = nCol(); K = (size(M,2) - 1) / NC; N = size(M, 1);
nCand = M(:,1)';
C = reshape(M(:,2:end)', NC, K, N);
C([1 5 7 10],:,:) = (C([1 5 7 10],:,:) - 0.5) * G.s2mp4(1) + 0.5;
C([2 6 8 11],:,:) = (C([2 6 8 11],:,:) - 0.5) * G.s2mp4(2) + 0.5 + G.barH;
C(3,:,:) = C(3,:,:) * prod(G.s2mp4); C(4,:,:) = C(4,:,:) * G.pxs;
end

function M = trackRange(vr, a, e, bs, P)
% Read frames a..e sequentially (read(a) is frame-exact, readFrame continues).
% vr: VideoReader (reused per worker) or a file name.
if ischar(vr) || isstring(vr), vr = VideoReader(char(vr)); end
n = e - a + 1;
M = [];
first = read(vr, a);
buf = zeros([size(first, 1), size(first, 2), size(first, 3), bs], 'like', first);
k0 = 0;
while k0 < n
    nb = min(bs, n - k0);
    for j = 1:nb
        if k0 == 0 && j == 1, buf(:,:,:,1) = first; else, buf(:,:,:,j) = readFrame(vr); end
    end
    [S, Smax] = prepFrames(buf(:,:,:,1:nb), P);
    Mb = processStack(S, P, false, Smax);
    if isempty(M), M = NaN(n, size(Mb, 2)); end
    M(k0+1:k0+nb, :) = Mb;
    k0 = k0 + nb;
end
end

function [S, Smax] = prepFrames(F, P)
% H x W x C x n uint8 -> h x w x n single block mean (and block max), grey = channel 2
if size(F, 3) == 3, G = F(P.rows, P.cols, 2, :); else, G = F(P.rows, P.cols, 1, :); end
G = reshape(G, numel(P.rows), numel(P.cols), []);
n = size(G, 3); f = P.f;
if f > 1
    R = reshape(G, f, P.h, numel(P.cols), n);
    S = reshape(sum(single(R), 1), P.h, f, P.w, n);
    S = reshape(sum(S, 2), P.h, P.w, n) / f^2;
    if nargout > 1
        Smax = reshape(max(R, [], 1), P.h, f, P.w, n);
        Smax = single(reshape(max(Smax, [], 2), P.h, P.w, n));
    end
else
    S = single(G); Smax = S;
end
end

function sd = noiseSigma(B, bg, P)
% robust SD of the (smoothed) background residual, same filter as detection
nk = min(size(B,3), 40);
r = zeros(numel(P.sub), nk, 'single');
for k = 1:nk
    s = B(:,:,k); g = P.bgSubMed / max(median(s(P.sub)), 1);
    d = smoothD(bg - s * g);
    r(:,k) = d(P.sub);
end
r = r(:);
sd = max(0.5, 1.4826 * median(abs(r - median(r))));
end

function D = smoothD(D)
% small separable blur: bridges the stripes a mouse makes over the grid
% bars (it only differs from the background where it hides a bright bar)
k = single([1 2 3 2 1] / 9);
D = convn(convn(D, k', 'same'), k, 'same');
end

function [M, masks, D, BW, bodies] = processStack(S, P, wantMask, Smax)
% S: h x w x n single. Vectorised thresholding, then per-frame blob logic.
% Extra outputs for qt_tuner: D (contrast image), BW (thresholded), bodies
% (per frame: work-px indices of the thickest candidate's body, i.e. the
% part used for the centre, without tail and cable).
[h, w, n] = size(S);
sub = reshape(S, h*w, n); sub = sub(P.sub, :);
g = reshape(P.bgSubMed ./ max(median(sub, 1), 1), 1, 1, n);   % auto-gain per frame
S = S .* g;
% SV, November 16, 2026: I added
% (FCXD_SVv1 v1.6.5, Sam's Fib.PMA_04: "something is definitely wrong". Under the light by the reward port
% the background is white (255) while the floor is ~83 grey levels, so "darker than RelContrast x the
% background" asked far more of the mouse there: only its unlit back half counted and the track never
% reached the port. The reference is now capped at the floor's typical brightness (median background
% inside the tracked area), for the Animal filter and the "very dark" rule. Sam: "Live and offline")
cap = Inf;
if P.dark && (~isfield(P, 'capRef') || P.capRef), cap = refCap(P); end
%
if P.dark
    % SV, November 16, 2026: I changed
    % D = P.bg - S; dref = P.bg;
    % to this:
    D = P.bg - S; dref = min(P.bg, cap);
    %
    if nargin > 3 && ~isempty(Smax)       % bright head cap / implant (block max)
        Sm = Smax .* g;            % compare block max with the block-max background
        BR = Sm > 215 & (Sm - P.bgMax) > max(6 * P.sigma, 50);
    else
        BR = false(size(S));
    end
else
    D = S - P.bg; dref = 255 - P.bg; BR = false(size(S));
end
D = smoothD(D);
BW = D > max(P.K * P.sigma, P.minC) & D > P.relC * dref & P.mask;
% strict mask: "very dark" pixels (black fur), used for the centroid when it
% covers enough of the body -> ignores grey cable sleeves / shadows
% SV, November 16, 2026: I changed
% if P.dark && isfield(P, 'bgS'), ST = BW & D > P.relStrict * P.bgS; else, ST = BW; end
% to this:  (v1.6.5: the same cap, see above)
if P.dark && isfield(P, 'bgS'), ST = BW & D > P.relStrict * min(P.bgS, cap); else, ST = BW; end
%
M = NaN(n, 1 + 3*nCol());
if wantMask, masks = false(h, w, n); else, masks = []; end
bodies = cell(n, 1);
for k = 1:n
    [r, idx, hw1] = detectOne(BW(:,:,k), BR(:,:,k), P, ST(:,:,k), S(:,:,k) - P.bg, S(:,:,k));
    M(k,:) = r; bodies{k} = idx;
    if wantMask && ~isempty(idx)
        mk = false(h, w); mk(idx) = true;
        masks(:,:,k) = imdilate(mk, strel('disk', max(3, ceil(2*hw1)), 0));
    end
end
end

% SV, November 16, 2026: I added
function c = refCap(P)
% (FCXD_SVv1 v1.6.5) the floor's typical background brightness: median background inside the tracked
% area (the work-grid mask: tracking area minus the brush). Computed each call, so it follows any change of
% the area, the mask or the background (~1 ms)
v = P.bg(P.mask);
if isempty(v), v = P.bg(:); end
c = median(v(:));
end
%

function [r, bodyIdx, hw1] = detectOne(bw, br, P, st, R, Sg)
% Up to 3 candidates (thickest first):
% [cx cy area hw e1x e1y e2x e2y taper capx capy capAdj headScore(1:16)]
% R: gain-corrected frame minus background, Sg: gain-corrected frame (head scores)
NC = nCol(); K = 3;
r = NaN(1, 1 + K*NC); r(1) = 0; bodyIdx = []; hw1 = NaN;
cc = bwconncomp(bw, 8);
if cc.NumObjects == 0, return; end
nPix = cellfun(@numel, cc.PixelIdxList);
cand = find(nPix >= P.minArea);
r(1) = numel(cand);
if isempty(cand), return; end
caps = zeros(0, 2);
if any(br(:))
    cb = bwconncomp(br, 8);
    np = cellfun(@numel, cb.PixelIdxList);
    for i = find(np >= P.capMin & np <= P.capMax)
        [qr, qc] = ind2sub([P.h P.w], cb.PixelIdxList{i});
        caps(end+1, :) = [mean(qc) mean(qr)]; %#ok<AGROW>
    end
end
% thickness of every candidate (cheap: distance transform of its box)
hw = zeros(size(cand)); boxes = cell(size(cand));
for i = 1:numel(cand)
    [rr, ccol] = ind2sub([P.h P.w], cc.PixelIdxList{cand(i)});
    r0 = max(1, min(rr)-1); r1 = min(P.h, max(rr)+1); c0 = max(1, min(ccol)-1); c1 = min(P.w, max(ccol)+1);
    m = false(r1-r0+1, c1-c0+1);
    m(sub2ind(size(m), rr-r0+1, ccol-c0+1)) = true;
    m = imfill(m, 'holes');
    Dt = bwdist(~m);
    hw(i) = double(max(Dt(:)));
    boxes{i} = struct('r0', r0, 'r1', r1, 'c0', c0, 'c1', c1, 'm', m, 'D', Dt);
end
[~, ord] = sort(hw, 'descend');
for j = 1:min(K, numel(ord))
    bx = boxes{ord(j)}; h1 = hw(ord(j));
    [vals, idx] = bodyOf(bx, h1, P, st(bx.r0:bx.r1, bx.c0:bx.c1));
    capxy = [NaN NaN]; capAdj = 0;
    if ~isempty(caps)    % cap within ~1.5 half-widths of the blob's bounding box
        pad = 1.5 * h1 + 2;
        inb = find(caps(:,1) >= bx.c0 - pad & caps(:,1) <= bx.c1 + pad & caps(:,2) >= bx.r0 - pad & caps(:,2) <= bx.r1 + pad);
        if ~isempty(inb)
            dd = hypot(caps(inb,1) - vals(1), caps(inb,2) - vals(2));
            [~, ii] = min(dd); capxy = caps(inb(ii), :); capAdj = 1;
        end
    end
    hs = zeros(1, nSec());              % thin candidates (tail/cable) rarely win: skip the cost
    if nargin > 4 && (j == 1 || h1 > 0.6 * hw(ord(1))), hs = headScores(idx, vals(1), vals(2), h1, bw, R, Sg, P); end
    r(1 + (j-1)*NC + (1:NC)) = [vals, capxy, capAdj, hs];
    if j == 1, bodyIdx = idx; hw1 = h1; end
end
end

function [vals, idx] = bodyOf(bx, halfW, P, st)
% body = opening of the blob (drops tail + cable); centroid, axis ends, taper
m = bx.m; Dt = bx.D;
rad = max(1, round(P.coreFrac * halfW));
core = Dt >= P.coreFrac * halfW;
cl = bwconncomp(core, 8);
if cl.NumObjects > 1
    [~, im] = max(Dt(:));
    keep = find(cellfun(@(q) any(q == im), cl.PixelIdxList), 1);
    core = false(size(core)); core(cl.PixelIdxList{keep}) = true;
end
body = imdilate(core, strel('disk', rad, 0)) & m;
nBody = nnz(body);
% prefer the very-dark part of the body (black fur) if it is big enough
bs = body & st;
if nnz(bs) >= P.strictMinFrac * nBody
    cs = bwconncomp(bs, 8);
    if cs.NumObjects > 1
        [~, ib] = max(cellfun(@numel, cs.PixelIdxList));
        bs = false(size(bs)); bs(cs.PixelIdxList{ib}) = true;
    end
    if nnz(bs) >= P.strictMinFrac * nBody, body = bs; end
end
[br_, bc_] = find(body);
if numel(br_) < 3, [br_, bc_] = find(m); end
br_ = br_ + bx.r0 - 1; bc_ = bc_ + bx.c0 - 1;
cy = mean(br_); cx = mean(bc_);
Cv = cov([bc_ br_]);
[Vv, Ev] = eig(Cv); [~, ie] = max(diag(Ev)); u = Vv(:, ie);
pr = (bc_ - cx) * u(1) + (br_ - cy) * u(2);
pmin = min(pr); pmax = max(pr);
a1 = sum(pr > pmax/3); a2 = sum(pr < pmin/3);
taper = (a1 - a2) / max(a1 + a2, 1);              % >0: e1 end wider -> e1 = rear
e1 = [cx cy] + u' * pmax; e2 = [cx cy] + u' * pmin;
vals = [cx cy numel(br_) halfW e1 e2 taper];
idx = sub2ind([P.h P.w], br_, bc_);
end

function [sel, hwTyp] = chooseTrack(C, maxJump)
% Viterbi over candidates (C: 12 x K x N, mp4 px). State 0 = mouse not found.
[~, K, N] = size(C);
hw = reshape(C(4,:,:), K, N); capAdj = reshape(C(12,:,:), K, N);
cx = reshape(C(1,:,:), K, N); cy = reshape(C(2,:,:), K, N);
hasC = ~isnan(cx);
% typical mouse half-width: thickest blobs that touch the head cap
ref = hw(1, capAdj(1,:) == 1);
if numel(ref) < 50, ref = hw(1, hasC(1,:)); end
hwTyp = median(ref, 'omitnan');
thin = max(0, 1 - hw / hwTyp); thick = max(0, hw / hwTyp - 1.5);
E = 3 * thin + 2 * thick - 0.8 * (capAdj == 1);
E(~hasC) = Inf;
Elost = 2.5;            % = a blob ~1/6 as thick as the mouse
sig = maxJump / 3;                                % ~13 px/frame
cost = [Elost; E(:,1)];
bp = zeros(K+1, N, 'uint8');
for t = 2:N
    prevX = [NaN; cx(:,t-1)]; prevY = [NaN; cy(:,t-1)];
    curX = cx(:,t)'; curY = cy(:,t)';
    d = hypot(prevX - curX, prevY - curY);        % (K+1) x K
    Tm = min((d / sig).^2 / 2, 12);
    Tm(1, :) = 3;                                 % lost -> found
    Tm(isnan(Tm)) = 12;
    Tall = [[0; 1*ones(K,1)], Tm];                % to-lost cost 1, lost->lost 0
    tot = cost + Tall;                            % (K+1) x (K+1)
    [mn, ib] = min(tot, [], 1);
    cost = mn' + [Elost; E(:,t)];
    bp(:, t) = ib';
end
sel = zeros(1, N);
[~, s] = min(cost);
for t = N:-1:1
    sel(t) = s - 1;
    if t > 1, s = double(bp(s, t)); end
end
end

function y = fillGaps(x, maxGap)
y = x;
nanIdx = isnan(x);
if all(nanIdx) || ~any(nanIdx), return; end
t = 1:numel(x);
yi = interp1(t(~nanIdx), x(~nanIdx), t, 'linear');
d = diff([0 nanIdx 0]);
st = find(d == 1); en = find(d == -1) - 1;
for i = 1:numel(st)
    if en(i) - st(i) + 1 <= maxGap, y(st(i):en(i)) = yi(st(i):en(i)); end
end
end

function writeDlcCsv(file, fr, names, XY, OK)
% DLC multi-index csv: scorer / bodyparts / coords header, then
% frame(0-based), x, y, likelihood per point. Coordinates converted to 0-based.
n = fr(2) - fr(1) + 1; np = numel(names);
D = zeros(n, 1 + 3*np);
D(:,1) = (fr(1)-1:fr(2)-1)';
for i = 1:np
    xy = XY{i} - 1;                                  % MATLAB 1-based -> DLC 0-based
    lik = zeros(1, n);
    lik(~isnan(xy(1,:))) = 0.5;                      % gap-filled
    lik(OK{i} & ~isnan(xy(1,:))) = 1;                % tracked in this frame
    D(:, 1 + 3*(i-1) + (1:3)) = [xy' lik'];
end
fid = fopen(file, 'w');
fprintf(fid, 'scorer%s\n', repmat(',QuickTrack', 1, 3*np));
bp = cellfun(@(s) repmat([',' s], 1, 3), names, 'UniformOutput', false);
fprintf(fid, 'bodyparts%s\n', [bp{:}]);
fprintf(fid, 'coords%s\n', repmat(',x,y,likelihood', 1, np));
fmt = ['%d' repmat(',%.2f,%.2f,%.2f', 1, np) '\n'];
fwrite(fid, sprintf(fmt, D'));                       % untracked frame: NaN,NaN,0
fclose(fid);
end

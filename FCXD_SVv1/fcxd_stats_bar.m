function varargout = fcxd_stats_bar(cmd, varargin)
%FCXD_STATS_BAR  The second info bar at the BOTTOM of _preprocessed.mp4: the live tracking numbers (v1.6.4).
%   Sam (2026-11-13): "if quicktrack is active, the bar of stats at the bottom of the video should also be
%   included in the compressed video. so we have 2 info bars, one at top and one at bottom"; picked
%   "combine A and C" (design\bottom_bar_options (mock-up 2026-11-13).png): A = the 7 Run-tab tiles, C =
%   (v1.6.7: the platform strip also shows the reward ROI's time, in its colour, "PLAT / REW"; Sam)
%   a strip under them with platform time (the platform ROI's colour) and freezing (red) along the
%   session, shown up to the playhead. Same file the analysis reads (Sam's choice "Same file");
%   QuickTrack and pma.rois_for_video know the 108-px bottom bar.
%
%   h = fcxd_stats_bar('height')   108 px
%   V = fcxd_stats_bar('compute', liveMat, rigMat, ev, fps, Dv, roiColors)
%       liveMat:   quicktrack\<video>_live_quicktrack.mat (QT, FcxdLiveTracker.trackTable)
%       rigMat:    the session's rig .mat (rois.names, rois.mp4) for older live tracks without QT.In
%       ev:        the session's events on the VIDEO's timeline (csPlus, csMinus, shock: [on off] s)
%       fps, Dv:   the video's frame rate and length (s)
%       roiColors: struct, field = ROI name (matlab.lang.makeValidName) -> [r g b] 0-255, may be []
%       V.ok = false when there is no usable live track (then no bottom bar)
%   [lines, cur, step, inputs] = fcxd_stats_bar('filter', lines, cur, step, inputs, V, W, y0, D, workDir, prefix)
%       adds the bar's filter lines; the frame must already be padded to y0 + 108 rows. Input numbers
%       continue after the existing ones (inputs{k} = ffmpeg input k).
%
%   The numbers are the Run tab's tiles (FCXD_SVv1.updateTiles from FcxdLiveTracker.readouts), worked
%   out every 0.5 s of video, from the track the app saved:
%     PLATFORM / REWARD / PORT (MidBack, v1.6.4): time and %, "N entries", "n tone . n ITI"
%     TRACK: cm, "mouse tracked N%", "not calibrated" | SPEED: now (last 0.5 s), "avg"
%     FREEZING: %, where (only places with freezing), "FREEZING now on X" in red or "tone n: N%"
%       (v1.6.7, Sam's picks L1 + I3: time and %, "Plat N% . Rew N%" (% of the time in each ROI spent freezing,
%       names in the ROI colours), "Tone N% . ITI N%"; the FREEZING title is grey, white on red while freezing)
%     SHOCKS AVOIDED: k/n, "stayed on platform", "n ? (mouse lost)"
%   Video time of a tracked frame = (frame - 1) / fps. The text is an .ass subtitle file drawn by
%   ffmpeg's ass filter (libass, in the bundled ffmpeg), with the app's fonts copied next to it.
%   The strip: the bars for the whole session are in the static panel; a copy of the empty strip
%   covers everything right of the playhead (crop + overlay that move with t: no per-pixel work).
%
% SV, November 13, 2026: I added this file.
switch cmd
    % SV, November 19, 2026: I changed
    % case 'height', varargout{1} = 108;
    % to this:
    % (v1.6.9: fcxd_stats_bar('height', strips): 108 with the PLAT / REW + FREEZING timelines (Camera only, classic bar),
    % 70 without them: with the sleek top bar they sit under its timeline, Sam's one-timeline design)
    case 'height'
        strips = true; if ~isempty(varargin), strips = logical(varargin{1}); end
        varargout{1} = 108 - 38 * ~strips;
    %
    % SV, November 18, 2026: I added
    % (v1.6.8: the bar's last rows that hold the PLAT / REW and FREEZING timelines and their labels, from the strip area's
    % top (tileLayout stripY0 72) less 2; the QuickTrack map moves them to the top, Sam: "all the timelines should go on
    % the top")
    case 'stripHeight', varargout{1} = 108 - 70;
    %
    case 'compute', varargout{1} = compute(varargin{:});
    case 'filter', [varargout{1:4}] = filterLines(varargin{:});
    otherwise, error('fcxd:statsBar', 'Unknown command %s', cmd);
end
end

% =========================================================================
function V = compute(liveMat, rigMat, ev, fps, Dv, roiColors)
V = struct('ok', false);
if isempty(liveMat) || ~isfile(liveMat), return; end
S = load(liveMat, 'QT');
if ~isfield(S, 'QT'), return; end
Q = S.QT;
if ~isfield(Q, 'frame') || isempty(Q.frame), return; end
C = fcxd_palette();

[tv, ord] = sort((double(Q.frame(:)) - 1) / fps);
pick = @(a) reshape(a(ord), [], 1);
ok = logical(pick(Q.ok)); frz = logical(pick(Q.freezing)); sp = double(pick(Q.speed_cm_s));
X = pick(Q.MidBack(1, :)); Y = pick(Q.MidBack(2, :)); HX = pick(Q.Head(1, :)); HY = pick(Q.Head(2, :));
N = numel(tv);
dt = [0; min(diff(tv), 0.2)]; dt(dt < 0) = 0;
cel = cumsum(dt);
tones = zeros(0, 2);
if isfield(ev, 'csPlus') && ~isempty(ev.csPlus), tones = [tones; ev.csPlus]; end
if isfield(ev, 'csMinus') && ~isempty(ev.csMinus), tones = [tones; ev.csMinus]; end
if ~isempty(tones), tones = sortrows(tones, 1); end
shocks = zeros(0, 2); if isfield(ev, 'shock') && ~isempty(ev.shock), shocks = ev.shock; end
% SV, November 19, 2026: I added
% (v1.6.9, Retrieval without real shocks: the tile counts the last 2 s of each tone, ev.shockAvoid from
% fcxd_build_encode_job, Sam's wording B: "no real shocks" / "last 2 s of tone")
pretend = isfield(ev, 'shockPretend') && ev.shockPretend && isfield(ev, 'shockAvoid');
if pretend, shocks = ev.shockAvoid; end
%
inTone = false(N, 1);
for q = 1:size(tones, 1), inTone = inTone | (tv >= tones(q, 1) & tv <= tones(q, 2)); end

% in ROI k on each tracked frame: what the live tracker decided (QT.In, v1.6.4), else from rois.mp4
if isfield(Q, 'In') && size(Q.In, 1) == N
    IN = logical(Q.In(ord, :)); names = Q.roiNames;
else
    names = {}; polys = {}; refs = {};
    try
        R = load(rigMat, 'rois');
        names = R.rois.names; polys = R.rois.mp4;
    catch
    end
    for k = 1:numel(names)
        refs{k} = 'body'; %#ok<AGROW>  (v1.6.4: zones by MidBack, Sam: no head point)
    end
    IN = false(N, numel(names));
    for k = 1:numel(names)
        p = double(polys{k});
        hx = HX; hy = HY;
        if strcmp(refs{k}, 'head'), use = ~isnan(HX); else, use = false(N, 1); end
        hx(~use) = X(~use); hy(~use) = Y(~use);
        IN(:, k) = ok & inpolygon(hx, hy, p(:, 1), p(:, 2));
    end
end
nR = numel(names);
% SV, November 16, 2026: I added
% (v1.6.5, Sam 2026-11-16: "i want to keep the port ROI so that we have it and can use it ni analysis posthoc
% whenever we get the nose point figured out finally. for now, preserve all the code, but in the GUI just put
% 'under construction' for port for now")
% ROIs in the live track's zoneOff: tile "under construction", left out of where the freezing happened
zoneOff = {}; if isfield(Q, 'zoneOff'), zoneOff = cellstr(Q.zoneOff); elseif ~FCXD_SVv1.PortNumbers, zoneOff = {'port'}; end
% (a live track saved before v1.6.5 has no zoneOff: the app's switch decides)
off = false(1, nR); for k = 1:nR, off(k) = any(strcmpi(names{k}, zoneOff)); end
%
% the three zone tiles: platform, reward, port by name, else the next ROIs (same as updateTiles)
want = {'platform', 'reward', 'port'};
pickR = zeros(1, 3);
for j = 1:3, m = find(strcmpi(names, want{j}), 1); if ~isempty(m), pickR(j) = m; end, end
rest = setdiff(1:nR, pickR, 'stable');
for j = 1:3, if pickR(j) == 0 && ~isempty(rest), pickR(j) = rest(1); rest(1) = []; end, end

cSec = cumsum(dt .* IN, 1);
% SV, November 18, 2026: I changed
% starts = diff([false(1, nR); IN], 1, 1) == 1;
% to this:  (v1.6.8, Sam: "for ROI entries and exits, we need to be more stringent ... they have to exit or enter for
% at least 1sec for it to count"; a setting, default 1 s, entries only. The live track says which rule its tiles used;
% a track saved before v1.6.8 has none, so its video keeps the old count, every 0->1 change)
em = 0; if isfield(Q, 'entryMinSec') && ~isempty(Q.entryMinSec), em = double(Q.entryMinSec); end
starts = false(N, nR);
for k = 1:nR, starts(FcxdLiveTracker.visits(IN(:, k), tv, em), k) = true; end
%
cEnt = cumsum(starts, 1); cEntTone = cumsum(starts & inTone, 1);
% track length: camera px / pxPerCmCamera (same as readouts); steps over MaxJump don't count
sx = 640 / 1024; sy = sx;
if isfield(Q, 'camSize') && isfield(Q, 'mp4Size')
    sx = Q.mp4Size(1) / Q.camSize(1); sy = (Q.mp4Size(2) - Q.barH) / Q.camSize(2);
end
pxcm = 1; if isfield(Q, 'pxPerCmCamera') && ~isempty(Q.pxPerCmCamera), pxcm = Q.pxPerCmCamera; end
maxJ = Inf; if isfield(Q, 'params') && isfield(Q.params, 'MaxJump'), maxJ = Q.params.MaxJump / sx; end
% the same dead band as the live tile (FcxdLiveTracker.pathCum, Sam: the still mouse's wobble is not track)
minStep = 0.5; if isfield(Q, 'minStepCm'), minStep = Q.minStepCm; end
cTrack = FcxdLiveTracker.pathCum(X / sx, Y / sy, ok, maxJ, minStep * pxcm) / pxcm;
cOk = cumsum(ok);
spz = sp; spz(isnan(sp)) = 0; cSp = cumsum(spz); cSpN = cumsum(~isnan(sp));
cFrz = cumsum(dt .* frz);
used = false(N, 1); cFrzIn = zeros(N, nR);
% SV, November 16, 2026: I changed
% for k = 1:nR, w = IN(:, k) & frz & ~used; cFrzIn(:, k) = cumsum(dt .* w); used = used | w; end
% to this:  (v1.6.5, port under construction: not a place the freezing happened)
for k = find(~off), w = IN(:, k) & frz & ~used; cFrzIn(:, k) = cumsum(dt .* w); used = used | w; end
%
cFrzOther = cumsum(dt .* (frz & ~used));
% SV, November 17, 2026: I added
% (v1.6.7, Sam's picks L1 + "% of that time") freezing inside each ROI (of the time in it), during tones and the ITI
cFrzRoi = cumsum(dt .* (IN & frz), 1);
cTone = cumsum(dt .* inTone); cFrzTone = cumsum(dt .* (inTone & frz));
% SV, November 18, 2026: I changed
% zc = {C.poke, C.tone};
% to this:
% (v1.6.8, Sam's pick 3: when a job has no ROI colours, the defaults are the app's ROI colours, not event colours)
RC = {[56 214 232], [236 96 196], [184 226 68]};   % platform cyan, reward pink, port lime (FCXD_SVv1.roiColor)
zc = RC(1:2);
%
for j = 1:2
    if pickR(j) == 0, continue; end
    f = matlab.lang.makeValidName(names{pickR(j)});
    if isstruct(roiColors) && isfield(roiColors, f), zc{j} = double(roiColors.(f)); end
end
tileCol = cellfun(@assCol, zc, 'UniformOutput', false);
inlineMuted = assCol(C.muted);
%
calibrated = isfield(Q, 'calibrated') && isequal(Q.calibrated, true);
plat = find(strcmpi(names, 'platform'), 1);
platIn = false(N, 1); if ~isempty(plat), platIn = IN(:, plat); end

verdict = cell(size(shocks, 1), 1);       % each shock's verdict once (it only uses frames up to its end)
for q = 1:size(shocks, 1)
    verdict{q} = FcxdLiveTracker.shockVerdict(tv, ok, platIn, shocks(q, 1), shocks(q, 2), ~isempty(plat));
end
tk = (0:0.5:max(Dv, 0.5))';
nT = numel(tk);
dash = char(8211);
F = struct('val', {}, 'sub', {}, 'sub2', {}, 'red', {});
for j = 1:7
    F(j).val = repmat({dash}, nT, 1); F(j).sub = repmat({''}, nT, 1);
    F(j).sub2 = repmat({''}, nT, 1); F(j).red = false(nT, 1);
end
dot = [' ' char(183) ' '];
mm = @(s) sprintf('%d:%02d', floor(s / 60), floor(mod(s, 60)));
plural = {'entries', 'entry'};
frzNow = false(nT, 1);   % SV, November 17, 2026: I added (v1.6.7, I3: the title lights up while freezing)
for i = 1:nT
    n = find(tv <= tk(i), 1, 'last');
    for j = 1:3
        if pickR(j) == 0, F(j).sub{i} = 'no ROI'; continue; end
        if off(pickR(j)), F(j).sub{i} = 'under construction'; F(j).sub2{i} = 'needs the nose point'; continue; end   % SV, November 16, 2026: I added (v1.6.5)
        if isempty(n), continue; end
        k = pickR(j); el = max(cel(n), eps);
        F(j).val{i} = sprintf('%s  %.0f%%', mm(cSec(n, k)), 100 * cSec(n, k) / el);
        e = cEnt(n, k);
        F(j).sub{i} = sprintf('%d %s', e, plural{1 + (e == 1)});
        F(j).sub2{i} = sprintf('%d tone%s%d ITI', cEntTone(n, k), dot, e - cEntTone(n, k));
    end
    % SV, November 19, 2026: I changed
    % F(7).sub{i} = 'stayed on platform';
    % to this:  (v1.6.9: Retrieval, Sam's wording B)
    F(7).sub{i} = 'stayed on platform';
    if pretend, F(7).sub{i} = 'no real shocks'; F(7).sub2{i} = 'last 2 s of tone'; end
    %
    if isempty(n), continue; end
    el = max(cel(n), eps);
    F(4).val{i} = sprintf('%.0f cm', cTrack(n));
    F(4).sub{i} = sprintf('mouse tracked %.0f%%', 100 * cOk(n) / n);
    if ~calibrated, F(4).sub2{i} = 'not calibrated'; end
    rec = tv > tk(i) - 0.5 & tv <= tk(i) & ~isnan(sp);
    if any(rec), F(5).val{i} = sprintf('%.1f cm/s', mean(sp(rec))); end
    if cSpN(n) > 0, F(5).sub{i} = sprintf('avg %.1f cm/s', cSp(n) / cSpN(n)); end
    % SV, November 16, 2026: I changed
    % F(6).val{i} = sprintf('%.0f%%', 100 * cFrz(n) / el);
    % to this:  (v1.6.6, Sam: "the freezing counter can have a live time count same as the ROIs platform and reward";
    % the video's bar matches the live tile)
    F(6).val{i} = sprintf('%s  %.0f%%', mm(cFrz(n)), 100 * cFrz(n) / el);
    %
    % SV, November 17, 2026: I changed
    % nf = max(cFrz(n), eps); parts = {};
    % for k = 1:nR
    %     w = 100 * cFrzIn(n, k) / nf;
    %     if round(w) > 0, parts{end + 1} = sprintf('%s %.0f%%', names{k}, w); end %#ok<AGROW>
    % end
    % w = 100 * cFrzOther(n) / nf;
    % if round(w) > 0, parts{end + 1} = sprintf('other %.0f%%', w); end %#ok<AGROW>
    % F(6).sub{i} = strjoin(parts, dot);
    % if frz(n)
    %     where = 'elsewhere';
    %     % SV, November 16, 2026: I changed
    %     % for k = 1:nR, if IN(n, k), where = ['on ' names{k}]; break; end, end
    %     % to this:  (v1.6.5, port under construction)
    %     for k = find(~off), if IN(n, k), where = ['on ' names{k}]; break; end, end
    %     %
    %     F(6).sub2{i} = ['FREEZING now ' where]; F(6).red(i) = true;
    % else
    %     tn = find(tones(:, 1) <= tk(i), 1, 'last');
    %     if ~isempty(tn)
    %         win = tv >= tones(tn, 1) & tv <= min(tones(tn, 2), tk(i));
    %         if any(win)
    %             F(6).sub2{i} = sprintf('tone %d: %.0f%%', tn, 100 * sum(dt(win & frz)) / max(sum(dt(win)), eps));
    %         end
    %     end
    % end
    % to this:  (v1.6.7, Sam's picks L1 + I3 + "% of that time", the same numbers as the Run tab's tile:
    % FcxdLiveTracker.readouts frzInRoi / frzTonePct / frzItiPct. The ROI names in their tile colours (sub is
    % ASS text here, F(6).ass); "freezing now" = the title lit up, V.frzNow)
    pc = @(v) FCXD_SVv1.ifelse(isfinite(v), sprintf('%.0f%%', v), dash);
    parts = {};
    for j = 1:2
        k = pickR(j);
        if k == 0 || off(k), continue; end
        nm = names{k};
        if strcmpi(nm, 'platform'), nm = 'Plat'; elseif strcmpi(nm, 'reward'), nm = 'Rew'; else, nm = nm(1:min(5, end)); end
        v = NaN; if cSec(n, k) > 0, v = 100 * cFrzRoi(n, k) / cSec(n, k); end
        parts{end + 1} = sprintf('%s%s%s %s', tileCol{j}, assEsc(nm), inlineMuted, pc(v)); %#ok<AGROW>
    end
    F(6).sub{i} = strjoin(parts, dot);
    vT = NaN; if cTone(n) > 0, vT = 100 * cFrzTone(n) / cTone(n); end
    vI = NaN; if cel(n) - cTone(n) > 0, vI = 100 * (cFrz(n) - cFrzTone(n)) / (cel(n) - cTone(n)); end
    F(6).sub2{i} = sprintf('Tone %s%sITI %s', pc(vT), dot, pc(vI));
    frzNow(i) = frz(n);
    %
    % shocks avoided: the live tile's rule (FcxdLiveTracker.shockVerdict: lost at the shock = shocked)
    Sk = struct('done', 0, 'avoided', 0, 'unknown', 0, 'shocked', 0, 'lost', 0);
    for q = 1:size(shocks, 1)
        if ~isfinite(shocks(q, 2)) || shocks(q, 2) > tk(i) || tv(n) < shocks(q, 2), continue; end
        Sk.done = Sk.done + 1;
        Sk.(verdict{q}) = Sk.(verdict{q}) + 1;
    end
    if Sk.done - Sk.unknown > 0, F(7).val{i} = sprintf('%d/%d', Sk.avoided, Sk.done - Sk.unknown); end
    % SV, November 19, 2026: I changed
    % F(7).sub2{i} = FcxdLiveTracker.shockNote(Sk);
    % to this:  (v1.6.9: Retrieval's wording when nothing is flagged)
    F(7).sub2{i} = FcxdLiveTracker.shockNote(Sk, pretend);
    %
end
% titles + their colours: zone tiles in the colour each ROI was drawn in (v1.6.2, Sam)
ttl = {'PLATFORM', 'REWARD', 'PORT', 'TRACK', 'SPEED', 'FREEZING', 'SHOCKS AVOIDED'};
% SV, November 17, 2026: I changed
% col = {C.poke, C.tone, C.pump, C.muted, C.muted, C.shock, C.shock};
% to this:  (v1.6.7, I3: FREEZING grey, lit red only while freezing, see writeAss)
% SV, November 18, 2026: I changed
% col = {C.poke, C.tone, C.pump, C.muted, C.muted, C.muted, C.shock};
% to this:  (v1.6.8: the ROI colours as defaults, see RC above)
col = [RC, {C.muted, C.muted, C.muted, C.shock}];
%
%
for j = 1:3
    if pickR(j) == 0, continue; end
    nm = names{pickR(j)};
    if isfield(Q, 'roiRefs') && numel(Q.roiRefs) >= pickR(j)
        isHead = strcmp(Q.roiRefs{pickR(j)}, 'head');
    else
        isHead = false;
    end
    ref = ''; if isHead, ref = ' (HEAD)'; end
    ttl{j} = [upper(nm) ref];
    f = matlab.lang.makeValidName(nm);
    if isstruct(roiColors) && isfield(roiColors, f), col{j} = double(roiColors.(f)); end
end
% SV, November 18, 2026: I changed
% platColor = C.poke;
% to this:
platColor = RC{1};
%
if ~isempty(plat) && isstruct(roiColors) && isfield(roiColors, matlab.lang.makeValidName(names{plat}))
    platColor = double(roiColors.(matlab.lang.makeValidName(names{plat})));
end
V = struct('ok', true, 't', tk, 'F', F, 'titles', {ttl}, 'colors', {col}, 'tv', tv, ...
    'platIn', platIn, 'frz', frz, 'platColor', platColor, 'hasPlatform', ~isempty(plat), 'Dv', Dv);
V.frzNow = frzNow;   % SV, November 17, 2026: I added (v1.6.7, I3)
% SV, November 17, 2026: I added
% (v1.6.7, Sam: "you could put both ROIs (platform and reward) in the same bar. platform can be blue and reward will be
% green. they wont overlap ever because the mouse can only ever be in one at a time": the reward ROI shares the
% platform's strip, in the reward ROI's colour (green when it has none))
rw = find(strcmpi(names, 'reward'), 1);
V.hasReward = ~isempty(rw) && ~off(rw);
V.rewIn = false(N, 1); if V.hasReward, V.rewIn = IN(:, rw); end
% SV, November 18, 2026: I changed
% V.rewColor = C.pump;
% to this:
V.rewColor = RC{2};
%
if V.hasReward && isstruct(roiColors) && isfield(roiColors, matlab.lang.makeValidName(names{rw}))
    V.rewColor = double(roiColors.(matlab.lang.makeValidName(names{rw})));
end
%
end

% SV, November 17, 2026: I added
function s = assCol(rgb)
% (v1.6.7) an inline ASS colour code, as writeAss's inlineCol
s = sprintf('{\\c&H%02X%02X%02X&}', round(rgb(3)), round(rgb(2)), round(rgb(1)));
end
%

% =========================================================================
% SV, November 19, 2026: I changed
% function [lines, cur, step, inputs] = filterLines(lines, cur, step, inputs, V, W, y0, D, workDir, prefix)
% C = fcxd_palette();
% Hb = fcxd_stats_bar('height');
% to this:  (v1.6.9: strips = false -> the tiles only, 70 px; the timelines are in the sleek top bar)
function [lines, cur, step, inputs] = filterLines(lines, cur, step, inputs, V, W, y0, D, workDir, prefix, strips)
if nargin < 11, strips = true; end
C = fcxd_palette();
Hb = fcxd_stats_bar('height', strips);
%
L = tileLayout(W);
pPanel = fullfile(workDir, [prefix '_stats_panel.png']);
pCover = fullfile(workDir, [prefix '_stats_cover.png']);
pPlay  = fullfile(workDir, [prefix '_stats_playhead.png']);
% SV, November 19, 2026: I changed
% renderPanel(pPanel, pCover, W, Hb, L, V, D, C);
% to this:
renderPanel(pPanel, pCover, W, Hb, L, V, D, C, strips);
%
k0 = numel(inputs) + 1;                      % ffmpeg input numbers of the three pictures
% SV, November 19, 2026: I changed
% imwrite(repmat(reshape(uint8(C.text), 1, 1, 3), L.stripY1 - L.stripY0, 2), pPlay);
% inputs = [inputs, {pPanel, pCover, pPlay}];
% to this:  (v1.6.9: without strips only the panel: no cover, no playhead)
if strips
    imwrite(repmat(reshape(uint8(C.text), 1, 1, 3), L.stripY1 - L.stripY0, 2), pPlay);
    inputs = [inputs, {pPanel, pCover, pPlay}];
else
    inputs = [inputs, {pPanel}];
end
%
% even x: overlay rounds x down to even (yuv420), so crop must use the very same column
px = sprintf('2*floor((%d+(min(t\\,%.6f)/%.6f)*%d)/2)', L.stripX0, D, D, L.stripX1 - L.stripX0);
step = step + 1;
lines{end+1} = sprintf('[%s][%d:v]overlay=x=0:y=%d:shortest=1[sb%d]', cur, k0, y0, step);
cur = sprintf('sb%d', step);
if strips    % SV, November 19, 2026: I added (v1.6.9)
% the empty strip covers the future: crop x and overlay x are both the playhead, so it stays aligned
lines{end+1} = sprintf('[%d:v]format=rgba,crop=w=%d:h=%d:x=''%s'':y=0[sbcov]', ...
    k0 + 1, W, L.stripY1 - L.stripY0, px);
step = step + 1;
lines{end+1} = sprintf('[%s][sbcov]overlay=x=''%s'':y=%d:shortest=1[sb%d]', cur, px, y0 + L.stripY0, step);
cur = sprintf('sb%d', step);
step = step + 1;
lines{end+1} = sprintf('[%s][%d:v]overlay=x=''%s-1'':y=%d:shortest=1[sb%d]', cur, k0 + 2, px, y0 + L.stripY0, step);
cur = sprintf('sb%d', step);
end          % SV, November 19, 2026: I added (v1.6.9)
% text: an .ass file, with the fonts next to it
fontDir = fullfile(workDir, 'fonts');
if ~isfolder(fontDir), mkdir(fontDir); end
for f = {'bahnschrift.ttf', 'segoeui.ttf', 'seguisb.ttf'}
    src = fullfile(getenv('WINDIR'), 'Fonts', f{1});
    if isfile(src) && ~isfile(fullfile(fontDir, f{1})), copyfile(src, fontDir); end
end
assPath = fullfile(workDir, [prefix '_stats.ass']);
% SV, November 19, 2026: I changed
% writeAss(assPath, V, W, y0, L, C);
% to this:  (v1.6.9: no strip labels without the strips)
writeAss(assPath, V, W, y0, L, C, strips);
%
step = step + 1;
lines{end+1} = sprintf('[%s]ass=filename=''%s'':fontsdir=''%s''[sb%d]', cur, ffPath(assPath), ffPath(fontDir), step);
cur = sprintf('sb%d', step);
end

% =========================================================================
function L = tileLayout(W)
L.gap = 3; L.x0 = 4; L.y = 4; L.h = 62;
L.w = (W - 2 * L.x0 - 6 * L.gap) / 7;
L.stripY0 = 72; L.stripY1 = 104;              % strip area (rows of the bar, 0-based)
L.platY = [76 84]; L.frzY = [92 100];         % the two tracks
L.stripX0 = 70; L.stripX1 = W - 16;
end

% SV, November 19, 2026: I changed
% function renderPanel(pPanel, pCover, W, Hb, L, V, D, C)
% to this:  (v1.6.9: strips = false -> the tile boxes only)
function renderPanel(pPanel, pCover, W, Hb, L, V, D, C, strips)
if nargin < 9, strips = true; end
%
% the static bar (tile boxes, both tracks, the bars for the whole session) and the cover (the empty
% strip area, opaque, then as wide again fully transparent: the filter crops it at the playhead)
img = repmat(reshape(uint8(C.bg), 1, 1, 3), Hb, W);
for j = 1:7
    x = round(L.x0 + (j - 1) * (L.w + L.gap));
    img = box(img, x, L.y, round(L.w), L.h, C.border);
    img = box(img, x + 1, L.y + 1, round(L.w) - 2, L.h - 2, C.panel);
end
% SV, November 19, 2026: I added
if ~strips
    imwrite(img, pPanel);
    return;
end
%
img = box(img, L.stripX0, L.platY(1), L.stripX1 - L.stripX0, diff(L.platY), C.track);
img = box(img, L.stripX0, L.frzY(1), L.stripX1 - L.stripX0, diff(L.frzY), C.track);
cover = img(L.stripY0 + 1:L.stripY1, :, :);
xs = @(t) L.stripX0 + max(0, min(t, D)) / D * (L.stripX1 - L.stripX0);
col = floor(xs(V.tv)) + 1;                 % 1-based column
img = paintRuns(img, col, V.tv, V.platIn, L.platY, V.platColor, W);
% SV, November 17, 2026: I added  (v1.6.7, Sam: platform and reward in the same strip; the mouse is in one at a time)
if isfield(V, 'hasReward') && V.hasReward, img = paintRuns(img, col, V.tv, V.rewIn, L.platY, V.rewColor, W); end
%
img = paintRuns(img, col, V.tv, V.frz, L.frzY, C.shock, W);
imwrite(img, pPanel);
h = size(cover, 1);
imwrite([cover, zeros(h, W, 3, 'uint8')], pCover, 'Alpha', [255 * ones(h, W, 'uint8'), zeros(h, W, 'uint8')]);
end

function img = paintRuns(img, col, tv, on, yy, rgb, W)
% a flag along the session as a bar: the column of each flagged tracked frame, filled up to the next
% tracked frame when that one is flagged too and comes within 0.5 s (the live track is thinned out)
n = numel(col);
c0 = col(on); c1 = c0;
nx = find(on(1:end - 1) & on(2:end) & diff(tv) <= 0.5);
if ~isempty(nx)
    k = ismember(find(on), nx);
    c1(k) = col(nx + 1) - 1;
end
c1 = max(c0, c1);
m = false(1, W);
for i = 1:numel(c0), m(max(1, c0(i)):min(W, c1(i))) = true; end
if n == 0 || ~any(m), return; end
for c = 1:3, img(yy(1) + 1:yy(2), m, c) = rgb(c); end
end

function img = box(img, x, y, w, h, rgb)
% rows y+1..y+h, columns x+1..x+w (0-based x, y like the layout numbers)
ys = max(1, y + 1):min(size(img, 1), y + h); xs = max(1, x + 1):min(size(img, 2), x + w);
for c = 1:3, img(ys, xs, c) = rgb(c); end
end

% =========================================================================
% SV, November 19, 2026: I changed
% function writeAss(path, V, W, y0, L, C)
% to this:  (v1.6.9: strips = false -> no PLAT / REW and FREEZING strip labels)
function writeAss(path, V, W, y0, L, C, strips)
if nargin < 7, strips = true; end
%
% SV, November 19, 2026: I changed
% Htot = y0 + fcxd_stats_bar('height');
% to this:  (v1.6.9: the frame's real height; libass scales everything if PlayResY is off)
Htot = y0 + fcxd_stats_bar('height', strips);
%
styleCol = @(rgb) sprintf('&H00%02X%02X%02X', round(rgb(3)), round(rgb(2)), round(rgb(1)));
inlineCol = @(rgb) sprintf('{\\c&H%02X%02X%02X&}', round(rgb(3)), round(rgb(2)), round(rgb(1)));
sty = @(name, font, sz, rgb, bold) sprintf(['Style: %s,%s,%d,%s,&H00000000,&H00000000,&H00000000,' ...
    '%d,0,0,0,100,100,0,0,1,0,0,7,0,0,0,1'], name, font, sz, styleCol(rgb), bold);
txt = {'[Script Info]', 'ScriptType: v4.00+', sprintf('PlayResX: %d', W), sprintf('PlayResY: %d', Htot), ...
    'WrapStyle: 2', 'ScaledBorderAndShadow: yes', 'YCbCr Matrix: None', '', '[V4+ Styles]', ...
    ['Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, ' ...
     'Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, ' ...
     'Alignment, MarginL, MarginR, MarginV, Encoding'], ...
    sty('Ttl', 'Segoe UI', 9, C.muted, -1), sty('Val', 'Bahnschrift', 17, C.text, 0), ...
    sty('Sub', 'Segoe UI', 9, C.muted, 0), ...
    sprintf(['Style: Pill,Segoe UI,9,&H00FFFFFF,&H00000000,%s,%s,-1,0,0,0,100,100,0,0,3,2,0,7,0,0,0,1'], ...
    styleCol(C.shock), styleCol(C.shock)), '', '[Events]', ...
    'Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text'};
T1 = V.t(end) + 3600;
    function add(t0, t1, st, x, y, s)
        txt{end+1} = sprintf('Dialogue: 0,%s,%s,%s,,0,0,0,,{\\pos(%d,%d)}%s', assT(t0), assT(t1), st, round(x), round(y), s);
    end
    % SV, November 17, 2026: I changed
    % function runs(vals, red, st, x, y)
    % to this:  (v1.6.7: raw = the text is ASS already (the Freezing tile's ROI names in colour); stLit = the style
    % while red is on (the FREEZING title, I3))
    function runs(vals, red, st, x, y, raw, stLit)
        if nargin < 6, raw = false; end
        if nargin < 7, stLit = ''; end
    %
        n = numel(vals); i0 = 1;
        for i = 2:n + 1
            if i > n || ~strcmp(vals{i}, vals{i0}) || red(i) ~= red(i0)
                if ~isempty(vals{i0})
                    if i > n, t1 = T1; else, t1 = V.t(i); end
                    % SV, November 17, 2026: I changed
                    % pre = ''; if red(i0), pre = inlineCol(C.shock); end
                    % add(V.t(i0), t1, st, x, y, [pre assEsc(vals{i0})]);
                    % to this:  (v1.6.7, see above)
                    pre = ''; s1 = st;
                    if red(i0) && isempty(stLit), pre = inlineCol(C.shock); end
                    if red(i0) && ~isempty(stLit), s1 = stLit; end
                    if raw, tx = vals{i0}; else, tx = assEsc(vals{i0}); end
                    add(V.t(i0), t1, s1, x, y, [pre tx]);
                    %
                end
                i0 = i;
            end
        end
    end
none = false(numel(V.t), 1);
for j = 1:7
    x = L.x0 + (j - 1) * (L.w + L.gap) + 6;
    yb = y0 + L.y;
    % SV, November 17, 2026: I changed
    % add(0, T1, 'Ttl', x, yb + 3, [inlineCol(V.colors{j}) assEsc(V.titles{j})]);
    % runs(V.F(j).val, none, 'Val', x, yb + 15);
    % runs(V.F(j).sub, none, 'Sub', x, yb + 36);
    % to this:  (v1.6.7, Sam's picks L1 + I3: the Freezing tile's title is grey, white on red while freezing (as
    % the Run tab); its first line has the ROI names in colour (ASS text already))
    if j == 6 && isfield(V, 'frzNow')
        tt = repmat({[inlineCol(V.colors{j}) assEsc(V.titles{j})]}, numel(V.t), 1);
        tt(V.frzNow) = {assEsc(V.titles{j})};
        runs(tt, V.frzNow, 'Ttl', x, yb + 3, true, 'Pill');
    else
        add(0, T1, 'Ttl', x, yb + 3, [inlineCol(V.colors{j}) assEsc(V.titles{j})]);
    end
    runs(V.F(j).val, none, 'Val', x, yb + 15);
    runs(V.F(j).sub, none, 'Sub', x, yb + 36, j == 6);
    %
    runs(V.F(j).sub2, V.F(j).red, 'Sub', x, yb + 48);
end
% SV, November 17, 2026: I changed
% add(0, T1, 'Ttl', 8, y0 + L.platY(1) - 2, [inlineCol(V.platColor) 'PLATFORM']);
% to this:  (v1.6.7: the strip has the reward ROI too; "PLAT / REW" fits the 62 px before the strip)
if strips   % SV, November 19, 2026: I added (v1.6.9)
if isfield(V, 'hasReward') && V.hasReward
    add(0, T1, 'Ttl', 8, y0 + L.platY(1) - 2, [inlineCol(V.platColor) 'PLAT' inlineCol(C.muted) ' / ' inlineCol(V.rewColor) 'REW']);
else
    add(0, T1, 'Ttl', 8, y0 + L.platY(1) - 2, [inlineCol(V.platColor) 'PLATFORM']);
end
%
add(0, T1, 'Ttl', 8, y0 + L.frzY(1) - 2, [inlineCol(C.shock) 'FREEZING']);
end        % SV, November 19, 2026: I added (v1.6.9)
fid = fopen(path, 'w', 'n', 'UTF-8');
if fid < 0, error('fcxd:statsBar', 'Could not write %s', path); end
fprintf(fid, '%s\n', txt{:});
fclose(fid);
end

function s = assT(t)
t = max(0, t); cs = floor(t * 100 + 1e-6);
s = sprintf('%d:%02d:%02d.%02d', floor(cs / 360000), floor(mod(cs, 360000) / 6000), floor(mod(cs, 6000) / 100), mod(cs, 100));
end

function s = assEsc(s)
s = strrep(strrep(strrep(s, '\', '\\'), '{', '\{'), '}', '\}');
end

function p = ffPath(p)
% a path inside a filter graph option in single quotes: forward slashes, the drive colon escaped
p = strrep(p, '\', '/'); p = strrep(p, ':', '\:'); p = strrep(p, '''', '');
end

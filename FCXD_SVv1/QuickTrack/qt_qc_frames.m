function qt_qc_frames(QT, outPng, nShow, extra)
%QT_QC_FRAMES  Montage of random frames with QuickTrack points (for checking).
%   qt_qc_frames(QT, 'qc.png')            12 random tracked frames
%   qt_qc_frames(QT, 'qc.png', 12, E)     E = optional 2xN extra track (e.g. DLC MidBack), red
%   Green = body centre (MidBack), white = head, yellow = tail base,
%   cyan line = body axis (BIOBSERVE colours). Drawn in mp4 px; raw videos
%   are resized into the mp4 layout for display. No toolbox beyond MATLAB.
if nargin < 3 || isempty(nShow), nShow = 12; end
if nargin < 4, extra = []; end
% SV, November 11, 2026: I added
if isfield(QT, 'Tail') && ~isfield(QT, 'Tailbase'), QT.Tailbase = QT.Tail; end   % saved before the rename
%
v = VideoReader(QT.videoFile);
idx = find(QT.ok);
rng(1); pick = sort(idx(randperm(numel(idx), min(nShow, numel(idx)))));
tiles = cell(1, numel(pick));
for i = 1:numel(pick)
    k = pick(i); fnum = QT.frames(1) + k - 1;
    F = read(v, fnum); if size(F,3) == 1, F = repmat(F, 1, 1, 3); end
    if ~isequal([size(F,2) size(F,1)], QT.mp4Size)          % raw -> mp4 layout
        F = [zeros(QT.barH, 640, 3, 'uint8'); imresize(F, [480 640])];
    end
    if ~any(isnan(QT.Head(:,k)))
        % SV, November 11, 2026: I changed
        % F = drawLine(F, QT.Tail(:,k), QT.Head(:,k), [0 200 255]);
        % to this:
        F = drawLine(F, QT.Tailbase(:,k), QT.Head(:,k), [0 200 255]);
        %
    end
    % SV, November 11, 2026: I changed
    % F = drawDot(F, QT.Tail(:,k), 4, [255 255 0]);
    % to this:
    F = drawDot(F, QT.Tailbase(:,k), 4, [255 255 0]);
    %
    F = drawDot(F, QT.Head(:,k), 4, [255 255 255]);
    F = drawDot(F, QT.MidBack(:,k), 5, [0 255 0]);
    if ~isempty(extra), F = drawDot(F, extra(:,k), 3, [255 0 0]); end
    F(1:QT.barH, :, :) = 0;                                   % blank bar
    F = drawDigits(F, fnum, [8 8]);
    tiles{i} = F;
end
nc = 4; nr = ceil(numel(tiles)/nc);
tiles(end+1:nr*nc) = {zeros(size(tiles{1}), 'uint8')};
rowsI = cell(nr, 1);
for r = 1:nr, rowsI{r} = cat(2, tiles{(r-1)*nc+1:r*nc}); end
imwrite(imresize(cat(1, rowsI{:}), 0.5), outPng);
end

function F = drawDot(F, q, rad, col)
if any(isnan(q)), return; end
[H, W, ~] = size(F);
[xx, yy] = meshgrid(max(1,floor(q(1)-rad)):min(W,ceil(q(1)+rad)), max(1,floor(q(2)-rad)):min(H,ceil(q(2)+rad)));
in = hypot(xx - q(1), yy - q(2)) <= rad;
for c = 1:3
    ch = F(:,:,c); ch(sub2ind([H W], yy(in), xx(in))) = col(c); F(:,:,c) = ch;
end
end

function F = drawLine(F, a, b, col)
[H, W, ~] = size(F);
n = ceil(hypot(b(1)-a(1), b(2)-a(2))) + 1;
x = round(linspace(a(1), b(1), n)); y = round(linspace(a(2), b(2), n));
ok = x >= 1 & x <= W & y >= 1 & y <= H;
for c = 1:3
    ch = F(:,:,c); ch(sub2ind([H W], y(ok), x(ok))) = col(c); F(:,:,c) = ch;
end
end

function F = drawDigits(F, num, xy)
% tiny 3x5 bitmap font, scaled x4
font = {'111101101101111','010110010010111','111001111100111','111001111001111', ...
        '101101111001001','111100111001111','111100111101111','111001001001001', ...
        '111101111101111','111101111001111'};
s = num2str(num); sc = 4; x0 = xy(1);
for ch = s
    g = reshape(font{ch - '0' + 1} == '1', 3, 5)';
    g = kron(g, ones(sc));
    [r, c] = find(g);
    for k = 1:3
        P = F(:,:,k); P(sub2ind(size(P), r + xy(2) - 1, c + x0 - 1)) = 255; F(:,:,k) = P;
    end
    x0 = x0 + 4*sc;
end
end

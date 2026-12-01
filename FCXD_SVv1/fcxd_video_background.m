function [B, R] = fcxd_video_background(readFn, nAll, camWH, area, exclude, photo, nFrames)
%FCXD_VIDEO_BACKGROUND  An empty-box background made from a session's own video (v1.7.4).
%   [B, R] = fcxd_video_background(readFn, nAll, camWH, area, exclude, photo)
%   [B, R] = fcxd_video_background(..., nFrames)      default 400
%     readFn   @(k, m) frames k..k+m-1 at camera size (fcxd_retrack_prep's C.read)
%     area     the tracking area (N x 2 camera px, [] = all); exclude: the brush mask (true = never tracked, [] = none)
%     photo    the Day's empty-box photo (camera px, [] = none), to say how far it is from the video
%   B: camera px uint8 (H x W). R: frames, mouseFound (frames where the mouse was found and masked out), pctNeverSeen
%   (% of pixels the mouse was always on), pctMismatch (% of the tracking area where the photo and B differ by more than
%   25 grey levels; NaN without a photo), stillMouse (true = the mouse was found in under 3 of 4 frames: it sat still,
%   and B may still hold it).
%
%   Sam (2026-11-26) picked "Auto background in Re-track" for v1.7.4, from the Fib.PMA re-track (QuickTrack guide card
%   A): the Day's empty-box photo did not match the recordings (TrainD1: 43% of the box more than 25 grey levels apart;
%   the platform white in the photo, grey in the video), so Re-track locked onto the platform. A background from the
%   video fixed it. How: nFrames spread over the session; first background = each pixel's 95th percentile (a mouse that
%   sat on one spot for up to 95% of the session stays out of it); in every frame the biggest blob more than 25 grey
%   levels darker (>= 500 mp4 px^2 after an opening) is the mouse, grown by 25 camera px (the tether near the head too)
%   and masked out; B = each pixel's median over the frames where the mouse was not there. Same as the dev script
%   dev\retrack_qc\make_video_background.m that made the Fib.PMA backgrounds.
%
% SV, November 26, 2026: I added this file (Cajal).
if nargin < 7 || isempty(nFrames), nFrames = 400; end
H = camWH(2); W = camWH(1);
kb = unique(round(linspace(1, nAll, nFrames))); n = numel(kb);
F = zeros(H, W, n, 'uint8'); okb = true(1, n);
for i = 1:n
    try f = readFn(kb(i), 1); F(:, :, i) = f(:, :, 1, 1); catch, okb(i) = false; end   % the last frame may not seek
end
F = F(:, :, okb); n = size(F, 3);
S = sort(F, 3); bg0 = S(:, :, max(1, round(0.95 * n))); clear S
valid = true(H, W);
if ~isempty(area) && size(area, 1) >= 3, a = double(area); valid = poly2mask(a(:, 1), a(:, 2), H, W); end
if ~isempty(exclude) && isequal(size(exclude), [H W]), valid = valid & ~exclude; end
se = strel('disk', 5); grow = strel('disk', 25);
minA = 500 * (W / 640) * (H / 480);                 % 500 mp4 px^2 in camera px^2
G = single(F); found = 0;
for i = 1:n
    m = imopen((double(bg0) - double(F(:, :, i))) > 25 & valid, se);
    cc = bwconncomp(m);
    if cc.NumObjects > 0
        np = cellfun(@numel, cc.PixelIdxList); [mx, j] = max(np);
        if mx >= minA
            mm = false(H, W); mm(cc.PixelIdxList{j}) = true; mm = imdilate(mm, grow);
            g = G(:, :, i); g(mm) = NaN; G(:, :, i) = g; found = found + 1;
        end
    end
end
bgM = median(G, 3, 'omitnan'); clear G
never = isnan(bgM); bgM(never) = single(bg0(never));
B = uint8(round(bgM));
R = struct('frames', n, 'mouseFound', found, 'pctNeverSeen', 100 * mean(never(:)), 'pctMismatch', NaN, ...
    'stillMouse', found < 0.75 * n);
if ~isempty(photo)
    ph = photo(:, :, 1); if ~isequal(size(ph), [H W]), ph = imresize(ph, [H W]); end
    R.pctMismatch = 100 * mean(abs(double(ph(valid)) - double(B(valid))) > 25);
end
end

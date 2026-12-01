function [frame, truth] = fcxd_live_scene(t, opts)
%FCXD_LIVE_SCENE  Synthetic rig picture with a "mouse" on a known path (tests of live tracking, v1.6.0).
%   [frame, truth] = fcxd_live_scene(t)           t = s since the session start (scalar)
%   [frame, truth] = fcxd_live_scene([], opts)    the empty box (no mouse)
%   1024 x 768 uint8: grid floor (bright bars on a mid-grey floor, like the rig), darker walls at the
%   edges, a dark wall patch at (950, 100) that blinks (1 s on, 1 s off) and is not in the empty box
%   (for the exclusion brush), noise. The mouse is a dark ellipse
%   (55 x 30 px half-axes) facing its direction of travel, with a thin fibre cable to the top edge.
%   Path (truth.xy, camera px): 0-15 s a circle (r 200 around 512,384, from 312,384); 15-25 s still at
%   312,384 (on the "platform"); 25-30 s straight to 800,400 (the "reward" port); 30-40 s moving
%   around 800,400 (60 x 40 px). truth.still = true during 15-25 s.
%   opts.noise (default 3 grey levels), opts.seed.
%
% SV, November 13, 2026: I added this file.
if nargin < 2, opts = struct(); end
if isfield(opts, 'truthOnly') && opts.truthOnly        % just the path (no picture)
    [xy, hd, still] = pathAt(t);
    frame = []; truth = struct('xy', xy, 'still', still, 'heading', hd);
    return;
end
if ~isfield(opts, 'noise'), opts.noise = 3; end
if isfield(opts, 'seed'), rng(opts.seed); end
persistent base X Y
if isempty(base)
    [X, Y] = meshgrid(1:1024, 1:768);
    base = 140 + 10 * sin(X / 160) .* cos(Y / 210);                % uneven light
    bars = mod(X, 40) < 6 & Y > 60 & Y < 708;                      % grid bars
    base(bars) = 205;
    wall = X < 50 | X > 974 | Y < 30 | Y > 738;
    base(wall) = 95;
end
f = base + opts.noise * randn(768, 1024);
if ~isempty(t) && mod(t, 2) < 1        % a dark patch on the wall that comes and goes (not in the
    f((X - 950) .^ 2 + (Y - 100) .^ 2 < 30 ^ 2) = 45;   % empty-box picture): what the brush is for
end
truth = struct('xy', [NaN NaN], 'still', false, 'heading', NaN);
if ~isempty(t)
    [xy, hd, still] = pathAt(t);
    r0 = max(1, round(xy(2)) - 60):min(768, round(xy(2)) + 60);     % only around the mouse (fast)
    c0 = max(1, round(xy(1)) - 60):min(1024, round(xy(1)) + 60);
    Xs = X(r0, c0); Ys = Y(r0, c0);
    u = (Xs - xy(1)) * cos(hd) + (Ys - xy(2)) * sin(hd);
    v = -(Xs - xy(1)) * sin(hd) + (Ys - xy(2)) * cos(hd);
    body = false(768, 1024); body(r0, c0) = (u / 55) .^ 2 + (v / 30) .^ 2 <= 1;
    f(body) = 35 + opts.noise * randn(nnz(body), 1);
    % fibre cable: from the head end straight up to the top edge, 4 px wide
    hx = xy(1) + 50 * cos(hd); hy = xy(2) + 50 * sin(hd);
    yy = 1:max(1, round(hy)); xx = round(hx + zeros(size(yy)));
    for dx = -2:1
        ok = xx + dx >= 1 & xx + dx <= 1024;
        f(sub2ind([768 1024], yy(ok), xx(ok) + dx)) = 60;
    end
    truth = struct('xy', xy, 'still', still, 'heading', hd);
end
frame = uint8(min(255, max(0, f)));
end

function [xy, hd, still] = pathAt(t)
still = false;
if t < 15
    a = pi + 2 * pi * t / 15;
    xy = [512 + 200 * cos(a), 384 + 200 * sin(a)];
    hd = a + pi / 2;
elseif t < 25
    xy = [312 384]; hd = pi / 2; still = true;
elseif t < 30
    s = (t - 25) / 5; xy = [312 384] + s * ([800 400] - [312 384]);
    hd = atan2(16, 488);
else
    s = t - 30;
    xy = [800 + 60 * sin(s / 1.5), 400 + 40 * sin(s / 2.3)];
    hd = atan2(40 / 2.3 * cos(s / 2.3), 60 / 1.5 * cos(s / 1.5));
end
end

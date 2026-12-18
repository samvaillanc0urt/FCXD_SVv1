function fcxd_selftest_v179_reasonlabel(o, chk)
% SV, December 10, 2026: I added this file (v1.7.9, T51). Sam, 2026-12-10, about the QuickTrack setup view: "the too
% small for mn size this is a good idea, but it jumps around a lot". Pick B (no answer in 5 min,
% Graphics\Explainers - FCXD QuickTrack\reason_label_options (2026-12-10).png): no label while a mouse is tracked,
% the label only after the same reason has held 1 s, and always in the top-left corner, never on a shape.
fprintf('\n--- T51: v1.7.9 the reason label holds still ---\n');
root = fullfile(o.dir, 't51'); if ~isfolder(root), mkdir(root); end

app = FCXD_SVv1('simulate', 'quiet');
cl = onCleanup(@() closeIt(app));
S = app.U.setup; Lv = app.Live;
bgf = zeros(768, 1024, 8, 'uint8'); for k = 1:8, bgf(:, :, k) = fcxd_live_scene([], struct('seed', k)); end
Lv.setBackground(bgf);

% 1. tracked: leftovers (cable, a dark speck) stay orange but get no reason
fr = fcxd_live_scene(20);
fr(100:112, 600:612) = fr(100:112, 600:612) - 70;     % a small dark speck away from the mouse
Lv.setOption('MinArea', 250); Lv.reset();
Lv.step(fr, 0, 1, true);
[keep, rej, why] = app.setupSplitBlobs(Lv.Last.BW, 768, 1024);
chk('T51 mouse tracked: its shape is red, the leftovers orange, and there is no reason to show', ...
    Lv.OK(Lv.N) && any(keep(:)) && any(rej(:)) && isempty(why), sprintf('kept %d, orange %d, why "%s"', nnz(keep), nnz(rej), why));
app.setupRender(fr);
chk('T51 mouse tracked: no label in the large view', isempty(S.resWhy.String), S.resWhy.String);

% 2. lost (Min size far too big): the reason exists, but the label waits 1 s
Lv.setOption('MinArea', 40000); Lv.reset();
Lv.step(fr, 0, 1, true);
[~, ~, why] = app.setupSplitBlobs(Lv.Last.BW, 768, 1024);
chk('T51 mouse under Min size: the reason is "too small for Min size"', strcmp(why, 'too small for Min size'), why);
app.setupRender(fr); fil0 = S.fil.ImageSource;
chk('T51 the first picture with that reason shows no label yet (it must hold 1 s)', isempty(S.resWhy.String), S.resWhy.String);
W = app.SetupWhy; W.since = W.since - 1.5; app.SetupWhy = W;    % 1.5 s later, same reason
app.setupRender(fr); fil1 = S.fil.ImageSource;
p1 = S.resWhy.Position;
chk('T51 after 1 s the large view says "No mouse tracked, too small for Min size"', ...
    strcmp(S.resWhy.String, 'No mouse tracked, too small for Min size'), S.resWhy.String);
chk('T51 ... in the top-left corner, not on the mouse', isequal(p1(1:2), [12 12]) && ...
    strcmp(S.resWhy.HorizontalAlignment, 'left'), sprintf('%g %g', p1(1), p1(2)));
d = any(fil1 ~= fil0, 3); [r, c] = find(d);
chk('T51 the filter view gets the label in its top-left corner too, and nowhere else', ~isempty(r) && ...
    min(r) <= 6 && min(c) <= 6 && max(c) < size(fil1, 2) / 2 && max(r) < size(fil1, 1) / 4, ...
    sprintf('rows %d-%d, cols %d-%d', min(r), max(r), min(c), max(c)));

% 3. the mouse moves (still lost): the label stays exactly where it was
fr2 = fcxd_live_scene(3);
Lv.step(fr2, 3, 2, true);
app.setupRender(fr2); p2 = S.resWhy.Position;
chk('T51 the mouse moves: the label does not', isequal(p2, p1) && ~isempty(S.resWhy.String), ...
    sprintf('%g %g -> %g %g', p1(1), p1(2), p2(1), p2(2)));

% 4. tracked again: the label goes at once, and the next loss waits its 1 s again
Lv.setOption('MinArea', 250); Lv.reset();
Lv.step(fr, 0, 1, true);
app.setupRender(fr);
chk('T51 tracked again: the label is gone at once', isempty(S.resWhy.String), S.resWhy.String);
Lv.setOption('MinArea', 40000); Lv.reset();
Lv.step(fr, 0, 1, true);
app.setupRender(fr);
chk('T51 lost again: the 1 s starts over', isempty(S.resWhy.String), S.resWhy.String);

% 5. while drawing (brush, area, calibrate) the large view never shows it
W = app.SetupWhy; W.since = W.since - 1.5; app.SetupWhy = W;
app.Brush.tool = 'brush'; app.setupRender(fr);
chk('T51 while the brush is out, no label on the large view', isempty(S.resWhy.String), S.resWhy.String);
app.Brush.tool = 'view';
clear cl
end

function closeIt(a)
try
    if isvalid(a), a.shutdown(); if isvalid(a.Fig), delete(a.Fig); end, end
catch
end
end

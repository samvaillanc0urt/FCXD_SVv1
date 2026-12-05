function win = drag_window(win0, dx, mode, lim)
% FPHOT.DRAG_WINDOW  Where a dragged baseline or AUC band ends up (the Photometry view's bands, Sam's pick A).
%
%   win = fphot.drag_window([-10 0], 2.3, 0, [-10 50])     -> [-10 0]   (moved right 2.3 s, but -10 is the start)
%   win0  the band [from to] in s when the drag started
%   dx    how far the mouse moved, in s
%   mode  0 = move the whole band (its length stays), 1 = stretch its start, 2 = stretch its end
%   lim   the trace window [-pre post]: a band never leaves it
% A band is at least 0.5 s long, and its ends land on half seconds.
%
% SV, December 3, 2026: I added this file (Sam: "drag the baseline period around on the actual plot to see how the
% plot gets recalculated. and also drag the AUC period around").

minW = 0.5;
win = win0;
switch mode
    case 0
        len = diff(win0);
        win(1) = min(max(win0(1) + dx, lim(1)), lim(2) - len);
        win(1) = round(win(1) * 2) / 2;
        win(1) = min(max(win(1), lim(1)), lim(2) - len);
        win(2) = win(1) + len;
    case 1
        win(1) = round((win0(1) + dx) * 2) / 2;
        win(1) = min(max(win(1), lim(1)), win0(2) - minW);
    case 2
        win(2) = round((win0(2) + dx) * 2) / 2;
        win(2) = max(min(win(2), lim(2)), win0(1) + minW);
end
end

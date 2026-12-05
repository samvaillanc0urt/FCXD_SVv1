function day_labels(axs)
% FPLOT.DAY_LABELS  Day names centred under their bins, a small yellow bolt after each Train day.
%
%   fplot.day_labels(H.ax)      after fplot.draw_view, and again whenever the plots change size
%
% The names sit a fixed number of pixels under the axis, and the bolt a fixed number of pixels after the name
% (pma_extractor_SVv12 report_bolt). Both are worked out from the axis size in pixels, so they are redrawn when
% the panel is resized (the Plot tab calls this from the panel's SizeChangedFcn). Two-line tick labels would
% avoid that, but R2020b's app axes print "\newline" literally (checked 2026-11-20).
%
% SV, November 20, 2026: I added this file (moved out of fplot.draw_view).

drawnow;
for i = 1:numel(axs)
    ax = axs(i);
    if ~isgraphics(ax), continue; end
    delete(findobj(ax, 'Tag', 'fplotDay'));
    u = ax.UserData;
    if ~isstruct(u) || ~isfield(u, 'mid'), continue; end
    ip = ax.InnerPosition;
    if ip(3) <= 0 || ip(4) <= 0, continue; end
    yl = ax.YLim; xl = ax.XLim;
    py = diff(yl) / ip(4); px = diff(xl) / ip(3);
    % SV, December 4, 2026: I changed
    % y = yl(1) - 19 * py;
    % to this (Sam: "fix the x-axis label formatting". At 19 px the day name touched the middle bin's tick label, e.g.
    % "4-6" sat on "HabD1", on Cajal and on the rig: 9 pt tick labels end about 20 px under the axis):
    y = yl(1) - 27 * py;
    %
    for d = 1:numel(u.mid)
        if isnan(u.mid(d)), continue; end
        th = text(ax, u.mid(d), y, u.days{d}, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', ...
            'FontSize', 10, 'Clipping', 'off', 'Interpreter', 'none', 'Tag', 'fplotDay');
        if startsWith(lower(u.days{d}), 'train')
            ext = th.Extent;
            w = 5 * px; h = ext(4) * 0.55;
            xc = ext(1) + ext(3) + 3 * px + 0.6 * w;
            yc = ext(2) + ext(4) / 2 - 0.25 * h;
            patch(ax, 'XData', xc + w * [0 0.9 0.25 1.0 -0.2 0.35 -0.6], ...
                'YData', yc + h * [1 0.25 0.20 -0.45 0.05 0.10 0.55] * 0.9, ...
                'FaceColor', [0.92 0.78 0.12], 'EdgeColor', [0.6 0.48 0.05], 'LineWidth', 0.3, ...
                'Clipping', 'off', 'Tag', 'fplotDay');
        end
    end
end
end

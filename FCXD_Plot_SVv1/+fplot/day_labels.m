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
    % SV, December 10, 2026: I added (the paired bars, fplot.draw_view pairBars: the bars' names are the tick labels,
    % slanted only when they don't fit, as pma_extractor_SVv12 report_tick_rotation)
    under = 27;                                   % pixels from the axis to the day's name
    % SV, December 16, 2026: I added (the preference index, fplot.draw_view indexBars: its bars have no names of their
    % own, so the group's name IS the label under each bar and it is the one that has to fit. On a narrow index panel
    % "Sham" and "TMS" ran into each other, so the width test reads those names and they slant together)
    pairTicks = isfield(u, 'pairs') && ~isempty(u.pairs) && all(cellfun(@isempty, cellstr(ax.XTickLabel)));
    pairRot = 0;
    %
    if isfield(u, 'pairs')
        % SV, December 16, 2026: I changed
        % chars = max(cellfun(@numel, ax.XTickLabel));
        % to this (an index panel's widths come from the group names, above):
        chars = max(cellfun(@numel, cellstr(ax.XTickLabel)));
        if pairTicks, chars = max(cellfun(@numel, {u.pairs.txt})); end
        %
        wide = chars * ax.FontSize * 96 / 72 * 0.5;                  % a name's width, pixels
        room = min(diff(ax.XTick)) * ax.InnerPosition(3) / diff(ax.XLim);
        rot = 45 * (wide > 0.95 * room);
        % SV, December 16, 2026: I added (an index panel's names are drawn by hand below, not as tick labels, so the
        % axis itself keeps its rotation at 0 and the names carry it)
        if pairTicks, pairRot = rot; rot = 0; end
        %
        if ax.XTickLabelRotation ~= rot, ax.XTickLabelRotation = rot; drawnow; end
        tick = ax.TickLength(1) * max(ax.InnerPosition(3:4));        % the ticks' own length, pixels (long on a wide plot)
        under = tick + 4 + ax.FontSize * 96 / 72 * 1.3;
        if rot > 0, under = tick + 4 + wide * sind(rot) + ax.FontSize * 96 / 72 * cosd(rot); end
    end
    %
    ip = ax.InnerPosition;
    if ip(3) <= 0 || ip(4) <= 0, continue; end
    yl = ax.YLim; xl = ax.XLim;
    py = diff(yl) / ip(4); px = diff(xl) / ip(3);
    % SV, December 4, 2026: I changed
    % y = yl(1) - 19 * py;
    % to this (Sam: "fix the x-axis label formatting". At 19 px the day name touched the middle bin's tick label, e.g.
    % "4-6" sat on "HabD1", on Cajal and on the rig: 9 pt tick labels end about 20 px under the axis):
    % SV, December 10, 2026: I changed
    % y = yl(1) - 27 * py;
    % to this (27, or under the bars' names and the group's on a paired page):
    if isfield(u, 'pairs')
        % SV, December 16, 2026: I changed
        % for k = 1:numel(u.pairs)
        %     text(ax, u.pairs(k).x, yl(1) - under * py, u.pairs(k).txt, 'HorizontalAlignment', 'center', ...
        %         'VerticalAlignment', 'top', 'FontSize', 10, 'FontWeight', 'bold', 'Color', u.pairs(k).col, ...
        %         'Clipping', 'off', 'Interpreter', 'none', 'Tag', 'fplotDay');
        % end
        % to this (+ pairRot: on an index panel the group names are the labels under the bars, and they slant when
        % they don't fit, as a tick label would)
        ph = drawPairs(ax, u, yl(1) - under * py, pairRot);
        % SV, December 16, 2026: I added (the width guess above is an estimate and bold names are wider than it
        % thinks: on the saved page "Sham" and "TMS" still touched. So the names are measured once they are drawn,
        % and redrawn slanted if any two of them overlap)
        if pairRot == 0 && pairTicks && overlapping(ph)
            delete(ph);
            pairRot = 45;
            drawPairs(ax, u, yl(1) - under * py, pairRot);
        end
        %
        %
        if ~isempty(u.pairs), under = under + 17; end
        if pairRot > 0, under = under + 10; end   % SV, December 16, 2026: I added (slanted names reach further down)
    end
    y = yl(1) - under * py;
    % SV, December 16, 2026: I added (Sam, on the bar-label mock-ups: "A. but you can put the day label on top ... of
    % the plot". On a paired page the day now sits above the axis, over its own bars, and the bolt goes with it)
    % (the name sits just INSIDE the top of the axis: a uiaxes clips anything drawn above its own edge, and the bars
    % never reach the top there)
    onTop = isfield(u, 'dayOnTop') && u.dayOnTop;
    if onTop, y = yl(2) - 2 * py; end
    %
    for d = 1:numel(u.mid)
        if isnan(u.mid(d)), continue; end
        va = 'top';
        th = text(ax, u.mid(d), y, u.days{d}, 'HorizontalAlignment', 'center', 'VerticalAlignment', va, ...
            'FontSize', 10, 'Clipping', 'off', 'Interpreter', 'none', 'Tag', 'fplotDay');
        % SV, December 9, 2026: I changed
        % if startsWith(lower(u.days{d}), 'train')
        % to this (FCXD_Plot_SVv1.5.0: FCXD Train days only, not a free day tag such as Training, fplot.day_kind):
        if strcmp(fplot.day_kind(u.days{d}), 'train')
        %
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

% SV, December 16, 2026: I added the two functions below (the group names under an index panel's bars: drawn, then
% measured, then redrawn slanted if they touch)
function th = drawPairs(ax, u, y, rot)
ha = 'center'; va = 'top';
if rot > 0, ha = 'right'; va = 'middle'; end
th = gobjects(1, numel(u.pairs));
for k = 1:numel(u.pairs)
    th(k) = text(ax, u.pairs(k).x, y, u.pairs(k).txt, 'HorizontalAlignment', ha, 'VerticalAlignment', va, ...
        'FontSize', 10, 'FontWeight', 'bold', 'Color', u.pairs(k).col, 'Rotation', rot, 'Clipping', 'off', ...
        'Interpreter', 'none', 'Tag', 'fplotDay');
end
end

function tf = overlapping(th)
% true when any two of these labels, in the order they were drawn, share any width (a 2% gap counts as touching)
tf = false;
if numel(th) < 2, return; end
e = vertcat(th.Extent);                        % x, y, width, height in data units
[~, o] = sort(e(:, 1));
e = e(o, :);
gap = 0.02 * mean(e(:, 3));
tf = any(e(1:end - 1, 1) + e(1:end - 1, 3) + gap > e(2:end, 1));
end

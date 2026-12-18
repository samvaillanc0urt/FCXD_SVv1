% SV, November 20, 2026: I changed
% function H = draw_view(parent, V, showMice)
% to this (a 'print' mode for Save figure: Sam, "it needs to be a vectorized file that i can send to my professors
% and the assets can adjusted in illustrator"):
% SV, November 29, 2026: I changed
% function H = draw_view(parent, V, showMice, mode)
% to this (+ opts: each mouse's own style and the highlighted mouse, Sam's "combine them" pick of B and C):
function H = draw_view(parent, V, showMice, mode, opts)
%
%   opts.styleIdx   1 x mice, each mouse's place in the Mice panel (fplot.mouse_style); missing = its row here
%   opts.highlight  the clicked mouse ('' = none): it turns orange, thick, named at its line's end; the others light
%                   grey with their own styles
%   opts.onMouse    @(mouse) called when a mouse's line is clicked, @('') when the plot background is (clears)
if nargin < 4 || isempty(mode), mode = 'screen'; end
if nargin < 5 || isempty(opts), opts = struct(); end
V.drawOpts = opts;      % this local copy only (the caller's V is unchanged): the plot functions below read it
%
% FPLOT.DRAW_VIEW  Draw a Plot-tab view (fplot.view_data) into a panel, in Sam's pma_extractor look.
%
%   H = fplot.draw_view(panel, V, showMice)              the Plot tab (app axes in a grid)
%   H = fplot.draw_view(fig, V, showMice, 'print')       a normal, hidden MATLAB figure (fixed page in pixels at
%                                                        96 per inch) for a vector PDF: the same plots, with the row
%                                                        names, header and group legend as plain text
%
% One zone   -> one row per period (Tone ON, Tone OFF): a timecourse (days side by side, bins inside each day)
%               and summary bars, one per day (layout A with one day, C with "All days").
% Every zone -> zones x (Tone ON | Tone OFF), timecourses only (layout B; with "All days" the days sit side by
%               side in every panel).
% Look (pma_extractor_SVv12; line numbers in Graphics\Explainers - FCXD Plot\make_plot_tab_mockups.py): each
% mouse a faint line (25% tint, styles - -- : -.), the group mean '-o' over an SEM band (FaceAlpha 0.14), summary
% bars 0.72 wide in the tint with an SEM bar and hollow dots, box off, ticks out, a small yellow bolt after
% every Train day (report_bolt).
%
% H.grid, H.ax (zones x periods, timecourses), H.bars (one per period, one zone only)
%
% SV, November 20, 2026: I added this file.

% SV, November 29, 2026: I changed
% if nargin >= 4 && strcmpi(mode, 'print')
%     H = printLayout(parent, V, showMice);
% to this (+ opts):
if strcmpi(mode, 'print')
    H = printLayout(parent, V, showMice, opts);
%
    return;
end
delete(parent.Children);
% SV, December 16, 2026: I added (Avoidance vs reward, Sam's mock-up B: two measures on two axes, so one big plot
% instead of the timecourse and bars)
if isScatter(V)
    H = scatterLayout(parent, V, showMice);
    return;
end
%
nZ = numel(V.zones); nP = numel(V.periods); nD = numel(V.days);
it = V.item;
% SV, December 10, 2026: I changed
% yLab = sprintf('%s (%s)', it.name, it.unit);
% to this (Place preference says its equation, see yAxisText):
yLab = yAxisText(it);
%
% SV, December 16, 2026: I changed every "H = struct('grid', ...)" in this file (four of them: here, the print layout,
% and the two empty pages), each from
% H = struct(..., 'bars', gobjects(0));
% to this (+ index, the preference index axes beside each paired row, Sam's pick 1A; empty on a page that has none, so
% the Plot tab can place its labels without knowing which page it is):
H = struct('grid', [], 'ax', gobjects(nZ, nP), 'bars', gobjects(0), 'index', gobjects(0));
%
% SV, December 4, 2026: I changed
% if nZ == 1
%     g = uigridlayout(parent, [nP + 1, 3]);
%     g.RowHeight = [{20}, repmat({'1x'}, 1, nP)];
%     % SV, November 20, 2026: I changed
%     % g.ColumnWidth = {118, '1x', 90 + 46 * nD};
%     % to this (full day names under the bars, e.g. TrainD1, need more room):
%     g.ColumnWidth = {118, '1x', 90 + 62 * nD};
%     %
%     H.bars = gobjects(1, nP);
% else
%     g = uigridlayout(parent, [nZ + 2, nP + 1]);
%     g.RowHeight = [{20, 20}, repmat({'1x'}, 1, nZ)];
%     g.ColumnWidth = [{118}, repmat({'1x'}, 1, nP)];
% end
% to this (Sam, 2026-12-04, Hab only: one pooled period, so several zones become the rows, each with its bars, and a
% banner row under the header says the tones and ITIs are pooled):
byZone = nZ > 1 && nP == 1;
nRows = nP;
if byZone, nRows = nZ; end
habOnly = isfield(V, 'habOnly') && V.habOnly;
% SV, December 5, 2026: I added (Sam's paired items, Platform vs Reward and Reward, tone vs ITI: their paired bars across
% the width. First built that day as a third panel in the difference items' rows, his look A; then "this time and zone
% percent plots that we just added should have their own tab because their units are different", so they are their
% own menu items and a difference item is timecourse | bars as before)
paired = isfield(it, 'paired') && it.paired && hasPair(V) && (nZ == 1 || byZone);
%
if nZ == 1 || byZone
    % SV, December 5, 2026: I changed
    % g = uigridlayout(parent, [nRows + 1 + habOnly, 3]);
    % g.RowHeight = [{20}, repmat({24}, 1, habOnly), repmat({'1x'}, 1, nRows)];
    % g.ColumnWidth = {118, '1x', 90 + 62 * nD};
    % to this (a paired item: two columns, its bars across the width):
    % SV, December 16, 2026: I changed
    % g = uigridlayout(parent, [nRows + 1 + habOnly, 3 - paired]);
    % g.RowHeight = [{20}, repmat({24}, 1, habOnly), repmat({'1x'}, 1, nRows)];
    % if paired
    %     g.ColumnWidth = {118, '1x'};
    % else
    %     g.ColumnWidth = {118, '1x', 90 + 62 * nD};
    % end
    % to this (Sam, 2026-12-16, his pick 1A: "instead of an AUC plot on the right side of each of these rows, we
    % should put a preference index for each day". A paired row keeps its third column, and the preference index sits
    % in it, as in Gongwer et al. 2026 Cell Fig 1L-M and the Interneuron manuscript's PMA panels F-G)
    g = uigridlayout(parent, [nRows + 1 + habOnly, 3]);
    g.RowHeight = [{20}, repmat({24}, 1, habOnly), repmat({'1x'}, 1, nRows)];
    if paired
        g.ColumnWidth = {118, '1x', 80 + 52 * nD};
    else
        g.ColumnWidth = {118, '1x', 90 + 62 * nD};
    end
    %
    H.bars = gobjects(1, nRows);
    H.index = gobjects(1, nRows);     % SV, December 16, 2026: I added (the preference index beside a paired row)
else
    g = uigridlayout(parent, [nZ + 2, nP + 1]);
    g.RowHeight = [{20, 20}, repmat({'1x'}, 1, nZ)];
    g.ColumnWidth = [{118}, repmat({'1x'}, 1, nP)];
end
%
g.Padding = [2 2 2 2]; g.RowSpacing = 4; g.ColumnSpacing = 6;
H.grid = g;

% header row across the whole width: what is shown on the left, the groups (colour, n) on the right
hd = uigridlayout(g, [1 2], 'Padding', 0, 'ColumnSpacing', 12);
hd.Layout.Row = 1; hd.Layout.Column = [1 numel(g.ColumnWidth)];
hd.ColumnWidth = {'1x', 'fit'};
% SV, December 4, 2026: I changed
% if nZ == 1
%     t = sprintf('%s  ·  %s', zoneName(V.zones{1}), zoneSub(it, V.zones{1}));
%     label(hd, 1, 1, t, 'bold', zoneColour(V.zones{1}), 'left');
% else
%     label(hd, 1, 1, sprintf('Every zone  ·  %s', lower(it.name)), 'bold', [0 0 0], 'left');
%     for p = 1:nP
%         t = periodName(V.periods{p});
%         if strcmp(V.periods{p}, 'iti'), t = [t ' (ITI)']; end %#ok<AGROW>
%         label(g, 2, p + 1, t, 'bold', [0 0 0], 'center');
%     end
% end
% to this (zones as rows have no Tone ON | Tone OFF column titles):
if nZ == 1
    t = sprintf('%s  ·  %s', zoneName(V.zones{1}), zoneSub(it, V.zones{1}));
    label(hd, 1, 1, t, 'bold', zoneColour(V.zones{1}), 'left');
else
    % SV, December 10, 2026: I changed
    % label(hd, 1, 1, sprintf('Every zone  ·  %s', lower(it.name)), 'bold', [0 0 0], 'left');
    % to this (Tone preference has both zones' rows with All zones, its only zone button):
    label(hd, 1, 1, sprintf('%s  ·  %s', bothZones(it), lower(it.name)), 'bold', [0 0 0], 'left');
    %
    for p = 1:nP * ~byZone
        t = periodName(V.periods{p});
        if strcmp(V.periods{p}, 'iti'), t = [t ' (ITI)']; end %#ok<AGROW>
        label(g, 2, p + 1, t, 'bold', [0 0 0], 'center');
    end
end
%
groupLegend(hd, 1, 2, V);
% SV, December 4, 2026: I changed
% r0 = 1 + (nZ > 1);                             % rows above the first panel row
% to this (+ the banner row; no column titles for zones as rows):
r0 = 1 + (nZ > 1 && ~byZone) + habOnly;        % rows above the first panel row
if habOnly
    bn = uilabel(g, 'Text', habBanner(), 'FontWeight', 'bold', 'FontColor', BROWN, ...
        'BackgroundColor', [0.984 0.949 0.871], 'Tag', 'habBanner');
    bn.Layout.Row = 2; bn.Layout.Column = [1 numel(g.ColumnWidth)];
end
%

% panels
% SV, December 4, 2026: I changed
% if nZ == 1
%     for p = 1:nP
%         rowLabel(g, p + 1, 1, periodName(V.periods{p}), periodSub(V.periods{p}), [0 0 0], ...
%             fplot.row_icon(it.id, V.zones{1}, V.periods{p}, iconColour(V)));      % SV, November 20, 2026: + Sam's epoch icon
%         ax = newAxes(g, p + 1, 2);
%         timecourse(ax, V, V.P(1, p), showMice, yLab);
%         H.ax(1, p) = ax;
%         ab = newAxes(g, p + 1, 3);
%         summary(ab, V, V.P(1, p));
%         H.bars(p) = ab;
%     end
% else
% to this (a row per zone when there is one period; the rows start under the banner):
if nZ == 1 || byZone
    for r = 1:nRows
        if byZone, z = r; p = 1; else, z = 1; p = r; end
        icon = fplot.row_icon(it.id, V.zones{z}, V.periods{p}, iconColour(V));    % Sam's epoch icon
        if byZone
            % SV, December 16, 2026: I changed (was periodSub(V.periods{p}): on Tone vs ITI, both zones that read
            % "tone minus its ITI", but a paired row shows the tone and the ITI side by side, not their difference)
            [~, zsub] = rowName(V, p);
            rowLabel(g, r + r0, 1, zoneName(V.zones{z}), zsub, zoneColour(V.zones{z}), icon);
            %
        else
            % SV, December 5, 2026: I changed
            % rowLabel(g, r + r0, 1, periodName(V.periods{p}), periodSub(V.periods{p}), [0 0 0], icon);
            % to this (a paired page's tone and ITI row reads "Tone vs ITI", rowName):
            [rn, rs] = rowName(V, p);
            rowLabel(g, r + r0, 1, rn, rs, [0 0 0], icon);
            %
        end
        % SV, December 5, 2026: I added (a paired item: only its paired bars, across the width)
        % SV, December 16, 2026: I changed this block (Sam's pick 1A: the paired bars keep the middle column and the
        % preference index takes the third, where the other pages' summary bars are)
        if paired
            ab = newAxes(g, r + r0, 2);
            pairBars(ab, V, V.P(z, p));
            H.bars(r) = ab;
            ai = newAxes(g, r + r0, 3);
            indexBars(ai, V, V.P(z, p));
            H.index(r) = ai;
            continue;
        end
        %
        ax = newAxes(g, r + r0, 2);
        timecourse(ax, V, V.P(z, p), showMice, yLab);
        H.ax(z, p) = ax;
        ab = newAxes(g, r + r0, 3);
        % SV, December 17, 2026: I changed
        % summary(ab, V, V.P(z, p));
        % to this (Sam: "for the place preference tab and the platform v reward tab, i dont think there should be a
        % difference between the plots on the right ... can you make them identicle? same for the tone preference tab
        % and the tone v iti tab". A difference page's right-hand plot is now the same function, and the same numbers,
        % as the paired page's. Every other behavior keeps the summary bars)
        if isSigned(V), indexBars(ab, V, V.P(z, p)); else, summary(ab, V, V.P(z, p)); end
        %
        H.bars(r) = ab;
    end
else
%
    for z = 1:nZ
        rowLabel(g, z + r0, 1, zoneName(V.zones{z}), zoneSub(it, V.zones{z}), zoneColour(V.zones{z}));
        for p = 1:nP
            ax = newAxes(g, z + r0, p + 1);
            timecourse(ax, V, V.P(z, p), showMice, yLab);
            H.ax(z, p) = ax;
        end
    end
end

% day names (and bolts) need the drawn axis size
% SV, December 10, 2026: I changed
% fplot.day_labels(H.ax);
% to this (+ the paired bars, whose days and groups are placed the same way):
% SV, December 16, 2026: I changed (+ the preference index, whose groups and days are placed the same way again)
% fplot.day_labels([H.ax(:); H.bars(:)]);
fplot.day_labels([H.ax(:); H.bars(:); H.index(:)]);
%
end

% ------------------------------------------------------------------ the print page (vector PDF)
% SV, November 29, 2026: I changed
% function H = printLayout(fig, V, showMice)
% to this (opts is already in V.drawOpts; kept as an argument for the call above):
% SV, December 16, 2026: I added the four functions below (Avoidance vs reward, Sam's mock-up B of 2026-12-16,
% "B would be useful": shocks avoided against reward zone time in the ITI, one dot per mouse per day, each mouse's
% days joined faintly and each group's mean joined boldly with the day written beside it)
% SV, December 17, 2026: I added (a difference page, whose right-hand plot is drawn by indexBars, the same one a
% paired page uses; every other behavior keeps the summary bars)
function tf = isSigned(V)
tf = isfield(V.item, 'signed') && V.item.signed;
end

% SV, December 17, 2026: I added (a right-hand plot of tone minus ITI, on Tone preference or a tone vs ITI page: no
% tone played on a habituation day, so that day has no place on it. Sam: "we literally have no baseline")
function tf = isToneDiff(V)
tf = any(strcmp(V.item.id, {'reward_tone_iti', 'zone_tone_vs_iti', 'reward_tone_vs_iti', 'platform_tone_vs_iti'}));
end

function tf = isScatter(V)
tf = isfield(V.item, 'scatter') && V.item.scatter && isfield(V, 'XY') && ~isempty(V.XY);
end

function H = scatterLayout(parent, V, showMice)
g = uigridlayout(parent, [2 1], 'Padding', [2 2 2 2], 'RowSpacing', 4);
g.RowHeight = {20, '1x'};
H = struct('grid', g, 'ax', gobjects(1, 1), 'bars', gobjects(0), 'index', gobjects(0));
hd = uigridlayout(g, [1 2], 'Padding', 0, 'ColumnSpacing', 12);
hd.Layout.Row = 1; hd.Layout.Column = 1;
hd.ColumnWidth = {'1x', 'fit'};
label(hd, 1, 1, sprintf('%s  %s  one dot per mouse per day', V.item.name, char(183)), 'bold', [0 0 0], 'left');
groupLegend(hd, 1, 2, V);
ax = newAxes(g, 2, 1);
scatterPlot(ax, V, showMice);
H.ax(1, 1) = ax;
end

function H = scatterPrint(fig, V, showMice)
W = fig.Position(3); Hh = fig.Position(4);
H = struct('grid', [], 'ax', gobjects(1, 1), 'bars', gobjects(0), 'index', gobjects(0));
ov = axes(fig, 'Units', 'pixels', 'Position', [0 0 W Hh], 'Visible', 'off', 'XLim', [0 W], 'YLim', [0 Hh]);
hold(ov, 'on');
mL = 24; top = Hh - 26;
text(ov, mL, top, sprintf('%s  |  one dot per mouse per day', V.item.name), 'FontWeight', 'bold', ...
    'FontSize', 11, 'Interpreter', 'none');
text(ov, W - 24, top, legendTex(V), 'HorizontalAlignment', 'right', 'FontWeight', 'bold', 'FontSize', 10, ...
    'Interpreter', 'tex');
side = min(W - 2 * mL - 120, Hh - 120);
ax = newPrintAxes(fig, [mL + 80, 60, side, side]);
scatterPlot(ax, V, showMice);
H.ax(1, 1) = ax;
end

function scatterPlot(ax, V, showMice)
XY = V.XY;
nD = numel(V.days);
gi = groupIndex(V);
op = V.drawOpts;
hl = '';
if isfield(op, 'highlight'), hl = op.highlight; end
% each mouse's own days, joined in order (faint), so a mouse that gives up the reward to stay safe is visible
if showMice
    for m = 1:numel(V.mice)
        c = V.colours(max(gi(m), 1), :);
        on = strcmp(V.mice{m}, hl);
        x = XY.x(m, :); y = XY.y(m, :);
        k = isfinite(x) & isfinite(y);
        if ~any(k), continue; end
        lc = tint(c); dc = c; lw = 0.8; mk = 38;
        if ~isempty(hl)
            lc = [0.88 0.88 0.88]; dc = [0.78 0.78 0.78];
            if on, lc = ORANGE; dc = ORANGE; lw = 1.6; mk = 54; end
        end
        plot(ax, x(k), y(k), '-', 'Color', lc, 'LineWidth', lw, 'Tag', 'fplotMouse', 'UserData', V.mice{m});
        for d = find(k)
            sc = scatter(ax, x(d), y(d), mk, 'o', 'MarkerFaceColor', dc, 'MarkerEdgeColor', 'w', ...
                'LineWidth', 0.5, 'MarkerFaceAlpha', dayAlpha(d, nD), 'Tag', 'fplotMouse', 'UserData', V.mice{m});
            try sc.PickableParts = 'all'; catch, end
        end
        if on && any(k)
            d = find(k, 1, 'last');
            text(ax, x(d), y(d), ['  ' V.mice{m}], 'Color', ORANGE, 'FontWeight', 'bold', 'FontSize', 9, ...
                'Clipping', 'on');
        end
    end
end
% each group's mean path, with the day beside each point
for q = 1:numel(V.groups)
    r = gi(:) == q;
    mx = NaN(1, nD); my = NaN(1, nD);
    for d = 1:nD
        a = XY.x(r, d); b = XY.y(r, d);
        k = isfinite(a) & isfinite(b);
        if ~any(k), continue; end
        mx(d) = mean(a(k)); my(d) = mean(b(k));
    end
    k = isfinite(mx) & isfinite(my);
    if ~any(k), continue; end
    plot(ax, mx(k), my(k), '-o', 'Color', V.colours(q, :), 'LineWidth', 1.8, 'MarkerSize', 6, ...
        'MarkerFaceColor', V.colours(q, :), 'MarkerEdgeColor', 'none');
    % the first day's point is hollow, so the direction of travel is readable
    d1 = find(k, 1);
    plot(ax, mx(d1), my(d1), 'o', 'Color', V.colours(q, :), 'LineWidth', 1.8, 'MarkerSize', 9, ...
        'MarkerFaceColor', 'w');
    va = 'top'; if mod(q, 2) == 0, va = 'bottom'; end      % two groups' names never land on each other
    for d = find(k)
        text(ax, mx(d), my(d), ['  ' V.days{d}], 'FontSize', 9, 'Color', V.colours(q, :), ...
            'VerticalAlignment', va, 'Clipping', 'on');
    end
end
xlabel(ax, XY.xLab); ylabel(ax, XY.yLab);
% SV, December 16, 2026: I changed this block the same day (either axis can now be any measure, so both tops come
% from fplot.axis_list through V.XY)
xTop = 100; xStep = 25; yTop = 100; yStep = 25;
if isfield(XY, 'xTop') && isfinite(XY.xTop) && XY.xTop > 0, xTop = XY.xTop; xStep = XY.xStep; end
if isfield(XY, 'yTop') && isfinite(XY.yTop) && XY.yTop > 0, yTop = XY.yTop; yStep = XY.yStep; end
xlim(ax, [0 xTop]); ylim(ax, [0 yTop]);
xticks(ax, 0:xStep:xTop); yticks(ax, 0:yStep:yTop);
% the corner each mouse is learning toward
% SV, December 16, 2026: I changed the corner note the same day (it only fits the shocks-avoided axis, so it is
% written only when that is what the y axis shows)
if isfield(XY, 'yId') && strcmp(XY.yId, 'avoided') && isfield(XY, 'xId') && strcmp(XY.xId, 'reward_iti')
    text(ax, xTop * 0.99, yTop * 0.99, 'avoids the shock and keeps the reward', 'FontSize', 9, ...
        'FontAngle', 'italic', 'Color', [0.55 0.55 0.55], 'HorizontalAlignment', 'right', 'VerticalAlignment', 'top');
end
text(ax, xTop * 0.99, yTop * 0.02, 'hollow circle = first day', 'FontSize', 8, 'FontAngle', 'italic', ...
    'Color', [0.65 0.65 0.65], 'HorizontalAlignment', 'right', 'VerticalAlignment', 'bottom');
end
%

function H = printLayout(fig, V, showMice, ~)
%
% SV, November 20, 2026: I added. The same plots on a fixed page: axes placed in pixels (the figure's Position is the
% page at 96 per inch), the labels as text in an invisible overlay axes, so everything stays a line or a text object
% in the PDF (Illustrator can edit them).
delete(fig.Children);
% SV, December 16, 2026: I added (Avoidance vs reward on a saved page: the same plot, placed in pixels)
if isScatter(V)
    H = scatterPrint(fig, V, showMice);
    return;
end
%
nZ = numel(V.zones); nP = numel(V.periods); nD = numel(V.days);
it = V.item;
% SV, December 10, 2026: I changed
% yLab = sprintf('%s (%s)', it.name, it.unit);
% to this (Place preference says its equation, see yAxisText):
yLab = yAxisText(it);
%
H = struct('grid', [], 'ax', gobjects(nZ, nP), 'bars', gobjects(0), 'index', gobjects(0));
W = fig.Position(3); Hh = fig.Position(4);
ov = axes(fig, 'Units', 'pixels', 'Position', [0 0 W Hh], 'Visible', 'off', 'XLim', [0 W], 'YLim', [0 Hh]);
hold(ov, 'on');
mL = 24; mR = 24; top = Hh - 26; labW = 120; gapY = 64;     % margins, label column, room under each row
% SV, December 4, 2026: I changed
% if nZ == 1
%     t = sprintf('%s  |  %s', zoneName(V.zones{1}), zoneSub(it, V.zones{1}));   % plain characters: the PDF keeps them as text
%     text(ov, mL, top, t, 'FontWeight', 'bold', 'FontSize', 11, 'Color', zoneColour(V.zones{1}), 'Interpreter', 'none');
%     nRows = nP; bw = 60 + 62 * nD;
% else
%     text(ov, mL, top, sprintf('Every zone  |  %s', lower(it.name)), 'FontWeight', 'bold', 'FontSize', 11, ...
%         'Interpreter', 'none');
%     nRows = nZ; bw = 0;
% end
% to this (Hab only, as on screen: zones as rows with their bars when there is one period, and the banner's words
% under the title):
byZone = nZ > 1 && nP == 1;
habOnly = isfield(V, 'habOnly') && V.habOnly;
if nZ == 1
    t = sprintf('%s  |  %s', zoneName(V.zones{1}), zoneSub(it, V.zones{1}));   % plain characters: the PDF keeps them as text
    text(ov, mL, top, t, 'FontWeight', 'bold', 'FontSize', 11, 'Color', zoneColour(V.zones{1}), 'Interpreter', 'none');
    nRows = nP; bw = 60 + 62 * nD;
else
    % SV, December 10, 2026: I changed
    % text(ov, mL, top, sprintf('Every zone  |  %s', lower(it.name)), 'FontWeight', 'bold', 'FontSize', 11, ...
    %     'Interpreter', 'none');
    % to this (as on screen):
    text(ov, mL, top, sprintf('%s  |  %s', bothZones(it), lower(it.name)), 'FontWeight', 'bold', 'FontSize', 11, ...
        'Interpreter', 'none');
    %
    nRows = nZ; bw = (60 + 62 * nD) * byZone;
end
if habOnly
    text(ov, mL, top - 22, habBanner(), 'FontWeight', 'bold', 'FontSize', 10, 'Color', BROWN, 'Interpreter', 'none');
end
%
text(ov, W - mR, top, legendTex(V), 'HorizontalAlignment', 'right', 'FontWeight', 'bold', 'FontSize', 10, ...
    'Interpreter', 'tex');
% SV, December 4, 2026: I changed
% rowsTop = top - 40; rowsBot = 30;
% to this (+ room for the banner's line):
rowsTop = top - 40 - 18 * habOnly; rowsBot = 30;
%
% SV, December 10, 2026: I added (a paired page has the bars' names, the groups, and the days under each row)
if isfield(it, 'paired') && it.paired && hasPair(V), gapY = 104; rowsBot = 50; end
%
rowH = (rowsTop - rowsBot) / nRows;
axH = rowH - gapY;
x0 = mL + labW + 50;                                          % room for the y label
% SV, December 4, 2026: I changed
% if nZ == 1
%     tcW = W - mR - bw - 70 - x0;
%     H.bars = gobjects(1, nP);
%     for p = 1:nP
%         yb = rowsTop - p * rowH + gapY - 6;
%         printRowLabel(ov, mL, yb + axH, periodName(V.periods{p}), periodSub(V.periods{p}), [0 0 0], ...
%             fig, fplot.row_icon(it.id, V.zones{1}, V.periods{p}, iconColour(V)));
%         ax = newPrintAxes(fig, [x0, yb, tcW, axH]);
%         timecourse(ax, V, V.P(1, p), showMice, yLab);
%         H.ax(1, p) = ax;
%         ab = newPrintAxes(fig, [W - mR - bw, yb, bw, axH]);
%         summary(ab, V, V.P(1, p));
%         H.bars(p) = ab;
%     end
% else
% to this (a row per zone when there is one period):
if nZ == 1 || byZone
    tcW = W - mR - bw - 70 - x0;
    % SV, December 5, 2026: I added (a paired item, Sam's own items for the paired bars: its bars across the page)
    paired = isfield(it, 'paired') && it.paired && hasPair(V);
    %
    H.bars = gobjects(1, nRows);
    H.index = gobjects(1, nRows);     % SV, December 16, 2026: I added (the preference index beside a paired row)
    for r = 1:nRows
        if byZone, z = r; p = 1; else, z = 1; p = r; end
        yb = rowsTop - r * rowH + gapY - 6;
        icon = fplot.row_icon(it.id, V.zones{z}, V.periods{p}, iconColour(V));
        if byZone
            % SV, December 16, 2026: I changed (as on screen: a paired row says "each tone and its ITI")
            [~, zsub] = rowName(V, p);
            printRowLabel(ov, mL, yb + axH, zoneName(V.zones{z}), zsub, zoneColour(V.zones{z}), ...
                fig, icon);
        else
            % SV, December 5, 2026: I changed
            % printRowLabel(ov, mL, yb + axH, periodName(V.periods{p}), periodSub(V.periods{p}), [0 0 0], fig, icon);
            % to this (as on screen, rowName):
            [rn, rs] = rowName(V, p);
            printRowLabel(ov, mL, yb + axH, rn, rs, [0 0 0], fig, icon);
            %
        end
        if paired                              % SV, December 5, 2026: I added (a paired item across the page)
            % SV, December 16, 2026: I changed
            % ab = newPrintAxes(fig, [x0, yb, W - mR - x0, axH]);
            % pairBars(ab, V, V.P(z, p));
            % H.bars(r) = ab;
            % to this (Sam's pick 1A, as on screen: the paired bars, then the preference index on the right, with
            % room for its own y label between them)
            iW = min(0.42 * (W - mR - x0), 80 + 52 * nD);
            ab = newPrintAxes(fig, [x0, yb, W - mR - x0 - iW - 60, axH]);
            pairBars(ab, V, V.P(z, p));
            H.bars(r) = ab;
            ai = newPrintAxes(fig, [W - mR - iW, yb, iW, axH]);
            indexBars(ai, V, V.P(z, p));
            H.index(r) = ai;
            %
            continue;
        end
        ax = newPrintAxes(fig, [x0, yb, tcW, axH]);
        timecourse(ax, V, V.P(z, p), showMice, yLab);
        H.ax(z, p) = ax;
        ab = newPrintAxes(fig, [W - mR - bw, yb, bw, axH]);
        % SV, December 17, 2026: I changed
        % summary(ab, V, V.P(z, p));
        % to this (the saved page splits the row the same way the window does, above)
        if isSigned(V), indexBars(ab, V, V.P(z, p)); else, summary(ab, V, V.P(z, p)); end
        %
        H.bars(r) = ab;
    end
else
%
    cw = (W - mR - x0 - (nP - 1) * 70) / nP;
    for p = 1:nP
        t = periodName(V.periods{p});
        if strcmp(V.periods{p}, 'iti'), t = [t ' (ITI)']; end %#ok<AGROW>
        text(ov, x0 + (p - 1) * (cw + 70) + cw / 2, rowsTop + 12, t, 'FontWeight', 'bold', 'FontSize', 10, ...
            'HorizontalAlignment', 'center');
    end
    for z = 1:nZ
        yb = rowsTop - z * rowH + gapY - 6;
        printRowLabel(ov, mL, yb + axH, zoneName(V.zones{z}), zoneSub(it, V.zones{z}), zoneColour(V.zones{z}));
        for p = 1:nP
            ax = newPrintAxes(fig, [x0 + (p - 1) * (cw + 70), yb, cw, axH]);
            timecourse(ax, V, V.P(z, p), showMice, yLab);
            H.ax(z, p) = ax;
        end
    end
end
% SV, December 10, 2026: I changed
% fplot.day_labels(H.ax);
% to this (as on screen):
% SV, December 16, 2026: I changed (+ the preference index, as on screen)
% fplot.day_labels([H.ax(:); H.bars(:)]);
fplot.day_labels([H.ax(:); H.bars(:); H.index(:)]);
%
end

function ax = newPrintAxes(fig, pos)
ax = axes(fig, 'Units', 'pixels', 'Position', pos);
hold(ax, 'on');
ax.Box = 'off'; ax.TickDir = 'out'; ax.XColor = 'k'; ax.YColor = 'k';
ax.FontSize = 8; ax.LineWidth = 0.8; ax.Color = 'none';
end

function printRowLabel(ov, x, y, title, sub, col, fig, icon)
% SV, November 20, 2026: I changed (Sam's epoch icon above the row name, as on his lab meeting slides)
% text(ov, x, y, title, ...
% text(ov, x, y - 18, sub, ...
% to this: the icon (a picture: in Illustrator it can be swapped for the .svg in Graphics), then the two lines
if nargin >= 8 && ~isempty(icon)
    sz = 64;
    [im, ~, a] = imread(icon);
    ia = axes(fig, 'Units', 'pixels', 'Position', [x, y - sz, sz, sz]);
    image(ia, im, 'AlphaData', double(a) / 255);
    axis(ia, 'image', 'off');
    y = y - sz - 6;
end
%
text(ov, x, y, title, 'FontWeight', 'bold', 'FontSize', 11, 'Color', col, 'VerticalAlignment', 'top', ...
    'Interpreter', 'none');
text(ov, x, y - 18, sub, 'FontSize', 9, 'Color', [0.42 0.45 0.50], 'VerticalAlignment', 'top', 'Interpreter', 'none');
end

function s = legendTex(V)
% the groups in their colours, one text object (TeX colour runs)
gi = groupIndex(V);
parts = cell(1, numel(V.groups));
for k = 1:numel(V.groups)
    c = V.colours(k, :);
    nm = strrep(V.groupNames{k}, '_', '\_');
    parts{k} = sprintf('\\color[rgb]{%.3f,%.3f,%.3f}%s (n=%d)', c(1), c(2), c(3), nm, nnz(gi == k));
end
s = strjoin(parts, '     ');
end

function c = iconColour(V)
% SV, November 20, 2026: I added. The icon accent colour Sam picked (palette name; '' = the original brown set)
c = '';
if isfield(V, 'iconColour'), c = V.iconColour; end
end

% ------------------------------------------------------------------ plots
% SV, December 10, 2026: I added (Sam: "for place preference plot, can you put the equation on the y-axis label? ... a
% positive value means more reward preference and negative means platform ... can you make it clear?"; the label is
% read upward, so the second line's platform end is at the bottom and its reward end at the top)
function t = yAxisText(it)
t = sprintf('%s (%s)', it.name, it.unit);
if strcmp(it.id, 'reward_pref')
    t = {'Place preference = % reward - % platform', '\leftarrow more platform      more reward \rightarrow'};
elseif strcmp(it.id, 'reward_tone_iti')          % (Sam: "this tab should mirror the plots in the place preference tab")
    t = {'Tone preference = % in tone - % in ITI', '\leftarrow more in ITI      more in tone \rightarrow'};
end
end
%

% SV, December 10, 2026: I added
function s = bothZones(it)
% the header of a page with a row per zone: the zone button's name on a behavior that only has All zones
s = 'Every zone';
if it.allZonesOnly, s = 'All zones'; end
end
%

function timecourse(ax, V, pan, showMice, yLab)
% SV, November 29, 2026: I changed
% STY = {'-', '--', ':', '-.'};
% to this (the styles come from fplot.mouse_style; a V drawn without draw_view's opts gets none):
if ~isfield(V, 'drawOpts'), V.drawOpts = struct(); end
%
nD = numel(V.days);
xs = cell(1, nD); x0 = 0; ticks = []; labs = {}; mid = NaN(1, nD);
for d = 1:nD
    nb = size(pan.day{d}.M, 2);
    xs{d} = x0 + (1:nb);
    if nb > 0
        ticks = [ticks, xs{d}]; %#ok<AGROW>
        labs = [labs, pan.day{d}.labels]; %#ok<AGROW>
        mid(d) = mean(xs{d});
        x0 = xs{d}(end) + 0.35;               % gap between days: 0.35 of a slot (pma_extractor 7663)
    end
end
gi = groupIndex(V);
% SV, November 29, 2026: I added (silent habituation tones, as FCXD_Run's count_vs_rate_mockup.py that Sam approved:
% the Hab days on a shaded area with their tag; the Hab baseline band behind the other days)
yl = viewYLim(V);
dayHab = habDays(V, nD);
if any(dayHab) && ~isempty(ticks)
    for rr = habRuns(dayHab)'
        hx = [xs{rr(1)}(1) - 0.5, xs{rr(2)}(end) + 0.5];
        patch(ax, hx([1 2 2 1]), yl([1 1 2 2]), [0.945 0.937 0.914], 'EdgeColor', 'none', 'Tag', 'habShade');
        % SV, December 4, 2026: I changed
        % if V.habPooled
        %     tag = 'silent tones: pooled';
        % elseif strcmp(pan.period, 'tone')
        %     tag = 'silent tones: tone windows';
        % else
        %     tag = 'silent tones: ITIs';
        % end
        % text(ax, hx(1) + 0.15, yl(2), tag, 'FontSize', 10, 'FontWeight', 'bold', 'Color', BROWN, ...
        %     'VerticalAlignment', 'top', 'Tag', 'habTag');
        % to this (Sam: "format the silent tones: tone window text as tone window (silent tones) and ITI window (silent
        % tones)", "*windows with an s". Hab only has the banner instead, so no tag there):
        if V.habPooled
            tag = 'Tone + ITI windows pooled (silent tones)';
        % SV, December 5, 2026: I added (Reward, tone - ITI)
        elseif strcmp(pan.period, 'toneiti')
            tag = sprintf('Tone %s ITI windows (silent tones)', char(8722));
        %
        elseif strcmp(pan.period, 'tone')
            tag = 'Tone windows (silent tones)';
        else
            tag = 'ITI windows (silent tones)';
        end
        if ~(isfield(V, 'habOnly') && V.habOnly)
            text(ax, hx(1) + 0.15, yl(2), tag, 'FontSize', 10, 'FontWeight', 'bold', 'Color', BROWN, ...
                'VerticalAlignment', 'top', 'Tag', 'habTag');
        end
        %
    end
end
if isfield(pan, 'band') && ~isempty(pan.band) && ~isempty(ticks)
    first = find(~dayHab, 1);
    if ~isempty(first) && ~isempty(xs{first})
        bandDraw(ax, V, pan.band, [xs{first}(1) - 0.5, ticks(end) + 0.5], 1);
    end
end
%
% SV, November 29, 2026: I changed
% if showMice                                    % faint mice first, means on top
%     for d = 1:nD
%         for r = 1:numel(V.mice)
%             y = pan.day{d}.M(r, :);
%             if all(isnan(y)), continue; end
%             c = tint(V.colours(gi(r), :));
%             if numel(y) == 1
%                 plot(ax, xs{d}, y, 'o', 'MarkerSize', 3.5, 'MarkerEdgeColor', c, 'LineWidth', 0.8);
%             else
%                 plot(ax, xs{d}, y, 'LineStyle', STY{mod(r - 1, 4) + 1}, 'Color', c, 'LineWidth', 0.9);
%             end
%         end
%     end
% end
% to this (Sam's "combine them" of B and C: every mouse its own line style and marker, by its place in the Mice
% panel; a clicked mouse orange, thick and named at its line's end, the others light grey in their own styles; a click
% on a line highlights that mouse, a click on the background clears it):
op = V.drawOpts;
hl = '';
if isfield(op, 'highlight') && ~isempty(op.highlight) && any(strcmp(V.mice, op.highlight)), hl = op.highlight; end
onMouse = [];
if isfield(op, 'onMouse') && isa(op.onMouse, 'function_handle'), onMouse = op.onMouse; end
order = 1:numel(V.mice);
if ~isempty(hl), order = [order(~strcmp(V.mice, hl)), find(strcmp(V.mice, hl))]; end   % the clicked one on top
for r = order
    isHl = ~isempty(hl) && strcmp(V.mice{r}, hl);
    if ~showMice && ~isHl, continue; end       % mice hidden: only a clicked one is drawn
    st = fplot.mouse_style(styleIndex(op, r));
    if isHl
        c = ORANGE; lw = 1.8; ms = 4.5;
    elseif ~isempty(hl)
        c = [0.769 0.769 0.769]; lw = 0.7; ms = 3;   % FCXD_Run's mock-up: #c4c4c4, 0.7 pt
    else
        c = tint(V.colours(gi(r), :)); lw = 0.9; ms = 3;
    end
    last = [];
    for d = 1:nD
        y = pan.day{d}.M(r, :);
        if all(isnan(y)), continue; end
        h = plot(ax, xs{d}, y, 'LineStyle', st.line, 'Marker', st.marker, 'MarkerSize', ms, 'Color', c, ...
            'MarkerFaceColor', 'none', 'LineWidth', lw, 'Tag', 'mouseLine');
        if numel(y) == 1, h.LineStyle = 'none'; end
        h.UserData = V.mice{r};
        if ~isempty(onMouse), h.ButtonDownFcn = @(~, ~) onMouse(V.mice{r}); end
        k = find(isfinite(y), 1, 'last');
        last = [xs{d}(k), y(k)];
    end
    if isHl && ~isempty(last)
        text(ax, last(1), last(2), [V.mice{r} ' '], 'Color', ORANGE, 'FontWeight', 'bold', 'FontSize', 10, ...
            'HorizontalAlignment', 'right', 'VerticalAlignment', 'bottom', 'Tag', 'mouseName');   % above its end, inside

    end
end
%
for d = 1:nD
    for k = 1:numel(V.groups)
        col = V.colours(k, :);
        [m, e] = msem(pan.day{d}.M(gi == k, :));
        ok = ~isnan(m);
        if ~any(ok), continue; end
        x = xs{d}(ok); m = m(ok); e = e(ok);
        if numel(x) >= 2
            patch(ax, [x, fliplr(x)], [m - e, fliplr(m + e)], col, 'FaceAlpha', 0.14, 'EdgeColor', 'none');
        elseif e > 0
            errorbar(ax, x, m, e, 'Color', col, 'LineWidth', 1.1, 'CapSize', 4);
        end
        % SV, November 29, 2026: I changed
        % plot(ax, x, m, '-o', 'Color', col, 'MarkerFaceColor', col, 'MarkerSize', 4, 'LineWidth', 1.8);
        % to this (a silent Hab day: dashed, hollow dots, as in the mock-up Sam approved):
        if dayHab(d)
            plot(ax, x, m, '--o', 'Color', col, 'MarkerFaceColor', [1 1 1], 'MarkerSize', 4, 'LineWidth', 1.5);
        else
            plot(ax, x, m, '-o', 'Color', col, 'MarkerFaceColor', col, 'MarkerSize', 4, 'LineWidth', 1.8);
        end
        %
    end
end
% SV, November 20, 2026: I changed
% ax.YLim = V.yLim; ax.YTick = V.yTicks;
% to this (Sam: "the y-intercept for each plot should be a little under 0 so we can see values sitting at 0, just
% like in my pma-extractor plots. the value at the top of the y axis can stay the same"):
% SV, November 29, 2026: I changed
% ax.YLim = padBottom(V.yLim); ax.YTick = V.yTicks;
% to this (+ Sam's Y max, view only: one top for every axis, points above it as triangles with their value):
[yl2, yt2] = viewYLim(V);
ax.YLim = yl2; ax.YTick = yt2;
capMarks(ax, V);
zeroLine(ax, V);                                % SV, December 5, 2026: I added (a signed item's 0)
%
ylabel(ax, yLab, 'FontSize', 10);
if ~isempty(ticks)
    ax.XLim = [ticks(1) - 0.5, ticks(end) + 0.5];
    ax.XTick = ticks;
    ax.XTickLabel = labs;
end
% SV, December 4, 2026: I changed
% xlabel(ax, ' ', 'FontSize', 12);                % room for the day names under the tick labels
% to this (the day names now sit 27 px under the axis, fplot.day_labels, so a little more room):
xlabel(ax, ' ', 'FontSize', 18);                % room for the day names under the tick labels
%
ax.UserData = struct('mid', mid, 'days', {V.days});
% SV, November 29, 2026: I added (only the mice's lines take clicks; a click anywhere else on the plot clears)
set(findobj(ax, '-not', 'Tag', 'mouseLine', '-not', 'Type', 'axes'), 'PickableParts', 'none');
if ~isempty(onMouse), ax.ButtonDownFcn = @(~, ~) onMouse(''); end
%
end

function summary(ax, V, pan)
nD = numel(V.days); nG = numel(V.groups);
w = 0.72 / max(nG, 1);                         % one bar 0.72 wide; groups share it
gi = groupIndex(V);
dayHab = habDays(V, nD);                       % SV, November 29, 2026: I added
for d = 1:nD
    for k = 1:nG
        v = pan.summary(gi == k, d);
        v = v(~isnan(v));
        if isempty(v), continue; end
        col = V.colours(k, :);
        xc = d + (k - (nG + 1) / 2) * w;
        m = mean(v);
        % SV, November 29, 2026: I changed
        % patch(ax, xc + w / 2 * [-1 1 1 -1], [0 0 m m], tint(col), 'EdgeColor', 'none');
        % to this (a silent Hab day's bar is hatched, as in the mock-up Sam approved):
        if dayHab(d)
            hatchBar(ax, xc - w / 2, xc + w / 2, m, col);
        else
            patch(ax, xc + w / 2 * [-1 1 1 -1], [0 0 m m], tint(col), 'EdgeColor', 'none');
        end
        %
        if numel(v) > 1
            errorbar(ax, xc, m, std(v) / sqrt(numel(v)), 'Color', col, 'LineWidth', 1.1, 'CapSize', 4);
        end
        jit = (mod((1:numel(v))' * 0.6180339887, 1) - 0.5) * 0.55 * w;     % fixed jitter: same dots every time
        plot(ax, xc + jit, v, 'o', 'MarkerSize', 3.5, 'MarkerEdgeColor', col, 'LineWidth', 0.8);
        % SV, November 29, 2026: I added (the clicked mouse's dot, orange and filled, on top)
        if isfield(V, 'drawOpts') && isfield(V.drawOpts, 'highlight') && ~isempty(V.drawOpts.highlight)
            idx = find(gi == k);
            names = V.mice(idx(~isnan(pan.summary(idx, d))));
            j = find(strcmp(names, V.drawOpts.highlight), 1);
            if ~isempty(j)
                plot(ax, xc + jit(j), v(j), 'o', 'MarkerSize', 5, 'MarkerEdgeColor', ORANGE, ...
                    'MarkerFaceColor', ORANGE, 'Tag', 'mouseDot');
            end
        end
        %
    end
end
ax.XLim = [0.4, nD + 0.6];
ax.XTick = 1:nD;
ax.XTickLabel = V.short;
% SV, November 29, 2026: I added (the Hab baseline band over the other days' bars, on top and see-through, as in the
% mock-up Sam approved)
if isfield(pan, 'band') && ~isempty(pan.band)
    first = find(~dayHab, 1);
    if ~isempty(first), bandDraw(ax, V, pan.band, [first - 0.5, nD + 0.5], 0.55); end
end
%
% SV, November 20, 2026: I changed
% ax.YLim = V.yLim; ax.YTick = V.yTicks;
% to this (the same floor under 0 as the timecourse, Sam's pma_extractor report_pad_bottom):
% SV, November 29, 2026: I changed
% ax.YLim = padBottom(V.yLim); ax.YTick = V.yTicks;
% to this (+ Sam's Y max):
[yl2, yt2] = viewYLim(V);
ax.YLim = yl2; ax.YTick = yt2;
capMarks(ax, V);
zeroLine(ax, V);                                % SV, December 5, 2026: I added (a signed item's 0)
%
xlabel(ax, ' ', 'FontSize', 12);
end

% SV, November 29, 2026: I added the functions below (silent habituation tones, the Hab baseline band, Y max)
function [lim, ticks] = viewYLim(V)
% the y limits and ticks every axis uses: Sam's Y max (V.yCap) when set, else the view's own; floor under 0
% SV, December 5, 2026: I added (a signed item: Sam's Y max caps both ends, so 0 stays in the middle)
if isfield(V.item, 'signed') && V.item.signed && isfield(V, 'yCap') && ~isempty(V.yCap) && V.yCap > 0
    lim = [-V.yCap V.yCap];
    ticks = linspace(-V.yCap, V.yCap, 5);
elseif isfield(V, 'yCap') && ~isempty(V.yCap) && V.yCap > 0
%
% if isfield(V, 'yCap') && ~isempty(V.yCap) && V.yCap > 0
    lim = [0 V.yCap];
    ticks = linspace(0, V.yCap, 6);           % FCXD_Run's capped look (make_plot_tab_shots.m), Sam: "i really like"
else
    lim = V.yLim;
    ticks = V.yTicks;
end
lim = padBottom(lim);
end

function capMarks(ax, V)
% Sam's Y max: every point above it (mouse lines, means, bar dots and error bars) stays as a small brown triangle on
% the top edge with its value beside it; the numbers themselves are unchanged (FCXD_Run's make_plot_tab_shots.m)
if ~isfield(V, 'yCap') || isempty(V.yCap) || ~(V.yCap > 0), return; end
cap = V.yCap;
done = zeros(0, 2);
for h = findobj(ax, '-property', 'YData')'
    if ~any(strcmp(h.Type, {'line', 'scatter', 'errorbar'})) || any(strcmp(h.Tag, {'habBand', 'capMark'})), continue; end
    x = h.XData; y = h.YData;
    for j = find(y > cap)
        key = round([x(j), y(j)] * 1000);
        if ismember(key, done, 'rows'), continue; end
        done(end + 1, :) = key; %#ok<AGROW>
        plot(ax, x(j), cap, '^', 'MarkerFaceColor', BROWN, 'MarkerEdgeColor', 'none', 'MarkerSize', 5, ...
            'Clipping', 'off', 'Tag', 'capMark');
        text(ax, x(j), cap, sprintf(' %.0f', y(j)), 'VerticalAlignment', 'bottom', 'FontSize', 8, 'Color', BROWN, ...
            'Clipping', 'off', 'Tag', 'capMark');
    end
    % SV, December 5, 2026: I added (a signed item is capped at -Y max too: the same mark at the bottom edge)
    if ~(isfield(V.item, 'signed') && V.item.signed), continue; end
    for j = find(y < -cap)
        key = round([x(j), y(j)] * 1000);
        if ismember(key, done, 'rows'), continue; end
        done(end + 1, :) = key; %#ok<AGROW>
        plot(ax, x(j), -cap, 'v', 'MarkerFaceColor', BROWN, 'MarkerEdgeColor', 'none', 'MarkerSize', 5, ...
            'Clipping', 'off', 'Tag', 'capMark');
        text(ax, x(j), -cap, sprintf(' %.0f', y(j)), 'VerticalAlignment', 'top', 'FontSize', 8, 'Color', BROWN, ...
            'Clipping', 'off', 'Tag', 'capMark');
    end
    %
end
end

function c = BROWN
c = [0.55 0.42 0.18];                          % FCXD_Run's mock-ups (the deck's brown)
end

% SV, December 5, 2026: I added (Sam: "the direct comparison plots between tone and ITI or platform and reward that
% usually show up to the left of the plots you just made", Gongwer et al. 2026 Fig 1K-L left). For each day and group,
% the two numbers a signed item is the difference of (pan.pair: Platform and Reward, or Tone and ITI, each mouse's day
% mean): a light bar for the first, a full bar for the second, SEM, each mouse's two dots joined by a thin line; the
% clicked mouse in orange. Its own axis, % of time, 0 to 100
function pairBars(ax, V, pan)
Q = pan.pair;
nD = numel(V.days); nG = numel(V.groups);
gi = groupIndex(V);
hl = '';
if isfield(V, 'drawOpts') && isfield(V.drawOpts, 'highlight'), hl = V.drawOpts.highlight; end
gw = 0.84 / nG;                                % a group's share of a day
% SV, December 10, 2026: I changed
% bw = min(gw * 0.4, 0.14);                      % one bar (narrow, as in the paper, even across the whole width)
% to this (room for each bar's name under it):
bw = min(gw * 0.4, 0.17);
xTicks = []; xNames = {}; pairAt = struct('x', {}, 'txt', {}, 'col', {});
%
% SV, December 16, 2026: I added (Sam's pick 2E of the habituation mock-ups: a silent Hab day's tone window and its
% ITI are the same thing, so fplot.view_data pools them into one number and the day gets one hatched baseline bar per
% group, on the shaded background the other pages already use for Hab days)
pooled = pooledDays(Q, nD);
shadeDays(ax, pooled, viewYLim(V));
% SV, December 17, 2026: I added (Sam: "the other problem with the platform v reward tab is that it doesn't have the
% pooled tone window thing that we used for other tabs". A pooled day collapses into ONE bar only where its two
% numbers are the same number, which is the tone vs ITI pages. Platform vs reward keeps its two bars, hatched)
oneBar = oneBarDays(Q, nD);
%
for d = 1:nD
    for k = 1:nG
        col = V.colours(k, :);
        xc = d + (k - (nG + 1) / 2) * gw;
        % SV, December 16, 2026: I added (the pooled Hab day's single bar, the same hatch as the other pages' Hab bars)
        % SV, December 17, 2026: I changed the test from pooled(d) to oneBar(d) (above)
        if oneBar(d)
            xTicks = [xTicks, xc]; xNames = [xNames, {'pooled'}]; %#ok<AGROW>
            if nG > 1, pairAt(end + 1) = struct('x', xc, 'txt', V.groupNames{k}, 'col', col); end %#ok<AGROW>
            v = Q.a(gi == k, d); v = v(~isnan(v));
            if isempty(v), continue; end
            m = mean(v);
            hatchBar(ax, xc - bw * 0.8, xc + bw * 0.8, m, col);
            if numel(v) > 1
                errorbar(ax, xc, m, std(v) / sqrt(numel(v)), 'Color', col, 'LineWidth', 1, 'CapSize', 3);
            end
            jit = (mod((1:numel(v))' * 0.6180339887, 1) - 0.5) * 0.9 * bw;
            plot(ax, xc + jit, v, 'o', 'MarkerSize', 3, 'MarkerEdgeColor', col, 'LineWidth', 0.7, ...
                'MarkerFaceColor', 'w', 'Tag', 'pooledDot');
            continue;
        end
        %
        x = xc + [-0.5 0.5] * bw * 1.1;
        xTicks = [xTicks, x]; xNames = [xNames, Q.names(:)']; %#ok<AGROW>   % SV, December 10, 2026: I added
        if nG > 1, pairAt(end + 1) = struct('x', xc, 'txt', V.groupNames{k}, 'col', col); end %#ok<AGROW>
        idx = find(gi == k);
        A = [Q.a(idx, d), Q.b(idx, d)];
        fills = {col + (1 - col) * 0.78, col + (1 - col) * 0.35};
        for s = 1:2
            v = A(~isnan(A(:, s)), s);
            if isempty(v), continue; end
            m = mean(v);
            patch(ax, x(s) + bw / 2 * [-1 1 1 -1], [0 0 m m], fills{s}, 'EdgeColor', 'none');
            % SV, December 17, 2026: I added (a pooled day that keeps both bars, Platform vs reward on a silent Hab
            % day: the light and the full fill still say which bar is which, and the hatch over them says the window
            % is the tone and its ITI pooled)
            if pooled(d), hatchOver(ax, x(s) - bw / 2, x(s) + bw / 2, m, col); end
            %
            if numel(v) > 1
                errorbar(ax, x(s), m, std(v) / sqrt(numel(v)), 'Color', col, 'LineWidth', 1, 'CapSize', 3);
            end
        end
        for i = 1:numel(idx)
            if any(isnan(A(i, :))), continue; end
            lc = col + (1 - col) * 0.45; lw = 0.6;
            if strcmp(V.mice{idx(i)}, hl), lc = ORANGE; lw = 1.4; end
            plot(ax, x, A(i, :), '-o', 'Color', lc, 'LineWidth', lw, 'MarkerSize', 3, 'MarkerEdgeColor', lc, ...
                'MarkerFaceColor', 'w', 'Tag', 'pairLine');
        end
    end
end
ax.XLim = [0.4, nD + 0.6];
% SV, December 10, 2026: I changed
% ax.XTick = 1:nD;
% ax.XTickLabel = V.short;
% to this (Sam: "the labels for the groups in this bar chart is very confusing. look at my old script for how i labeled
% these plots": as pma_extractor_SVv12 report_panel_paired, each bar's name under it, the group in its color under its
% two bars; then the day, as under the other plots. fplot.day_labels places the last two, and slants the bars' names
% only when they don't fit):
[xTicks, o] = sort(xTicks);
ax.XTick = xTicks; ax.XTickLabel = xNames(o);
% SV, December 16, 2026: I changed
% ax.UserData = struct('mid', 1:nD, 'days', {V.short}, 'pairs', pairAt);
% to this (Sam, 2026-12-16, picking look A of the label mock-ups: "but you can put the day label on top ... of the
% plot". The full day names fit up there, so V.days, not the short ones)
ax.UserData = struct('mid', 1:nD, 'days', {V.days}, 'pairs', pairAt, 'dayOnTop', true);
%
%
% (the same day: the paired items' own axis, 0 to 100 with Sam's Y max, was ax.YLim = padBottom([0 100]); ax.YTick = 0:20:100)
[yl2, yt2] = viewYLim(V);
ax.YLim = yl2; ax.YTick = yt2;
capMarks(ax, V);
% (the same day: the words come with the numbers, fplot.view_data pairParts; was 'time in zone (%)', or 'time in reward
% zone (%)' for Tone and ITI)
where = 'time in zone (%)';
if isfield(Q, 'where'), where = Q.where; end
ylabel(ax, where, 'FontSize', 10);
% SV, December 10, 2026: I changed
% title(ax, sprintf('%s (light) vs %s (full)', Q.names{1}, Q.names{2}), 'FontWeight', 'normal', 'FontSize', 9);
% xlabel(ax, ' ', 'FontSize', 12);
% to this (the bars are named under the axis now; room there for the names, the group, and the day):
title(ax, '');
xlabel(ax, ' ', 'FontSize', 36);
%
end

% SV, December 16, 2026: I added the four functions below (Sam, picking look A of the preference-index mock-ups:
% "instead of an AUC plot on the right side of each of these rows, we should put a preference index for each day
% which usually accompany plots like this, and I'm pretty sure it was used in the cell paper and the Interneuron
% manuscript". Gongwer et al. 2026 Cell Fig 1L-M and the Interneuron manuscript's PMA panels F-G draw it the same
% way: the difference the two bars beside it are the pair of, one bar per group per day, a dot per mouse, SEM, and a
% line at 0. A pooled habituation day keeps its slot but has no difference to show, since its tone and its ITI are
% one number; the Hab days' own difference runs behind as the baseline band, his pick 2E)
function indexBars(ax, V, pan)
% SV, December 17, 2026: I removed "Q = pan.pair;" here (a difference page has no pair, and rightNums below reads
% whichever of the two a page keeps its numbers in)
nD = numel(V.days); nG = numel(V.groups);
gi = groupIndex(V);
hl = '';
if isfield(V, 'drawOpts') && isfield(V.drawOpts, 'highlight'), hl = V.drawOpts.highlight; end
% SV, December 17, 2026: I changed this whole opening (Sam: "for the place preference tab and the platform v reward
% tab, i dont think there should be a difference between the plots on the right, correct? can you make them
% identicle? same for the tone preference tab and the tone v iti tab", then for the habituation look "combine A and B
% like we usually do. that is standard". So this one function now draws the right-hand plot of a paired page AND of a
% difference page, from the numbers fplot.view_data worked out the same way for both, and a habituation day keeps its
% own hatched bar on the shaded slot AND has the baseline band behind the other days. That replaces 2E's "no bar on
% the index at all", which could not hold once the two pages had to look identical)
% D = Q.diff.sign * (Q.a - Q.b);   % the difference of the day means, which was not what the difference page drew
[D, bnd, lab] = rightNums(V, pan);
if isempty(D), D = NaN(numel(V.mice), nD); end % a paired page whose item names no difference: an empty axis, no error
hab = habDays(V, nD);                          % hatched and shaded, as on a difference page's bars
w = 0.72 / max(nG, 1);                         % one bar 0.72 wide, as on the summary bars; groups share it
[yl, yt] = indexYLim(V);
% SV, December 17, 2026: I added (Sam, on Tone preference: "tones and iti's didn't play during this period so we
% literally have no baseline", and Tone vs ITI's right column has to stay identical to Tone preference's, which now
% leaves its habituation days out. So on a tone minus ITI plot a habituation day is off this axis, with no hatched bar
% and no band. Place preference and Platform vs reward keep both, his "combine A and B", since a zone's time on a
% habituation day is a real baseline)
onAxis = true(1, nD);
if isToneDiff(V)
    onAxis = ~hab;
    bnd = [];
    hab = false(1, nD);
end
%
shadeDays(ax, hab, yl);
% SV, December 17, 2026: I changed
% first = find(~hab, 1); last = find(~hab, 1, 'last');
% to this (the first and last days ON this axis, which on a tone minus ITI plot skips the habituation days)
first = find(onAxis & ~hab, 1); last = find(onAxis & ~hab, 1, 'last');
%
if isempty(first), first = 1; last = nD; end   % every day a habituation day: the band has nothing to run behind
if ~isempty(bnd) && any(~hab)
    bandDraw(ax, V, bnd, [first - 0.6, last + 0.6], 0.55);
    % SV, December 17, 2026: I removed the small italic "Hab baseline" label that used to sit here. On the first
    % screenshot it ran through the mouse dots, and moved under the top of the axis it ran into the day name. It also
    % broke the very thing Sam asked for, since a difference page's own band has never carried it, so the two
    % right-hand plots were not identical while it was there. The band is named on the timecourse (bandDraw draws its
    % label only at full strength), the Notes name the pooled days, and How it's calculated explains the band.
    %
end
%
xTicks = []; pairAt = struct('x', {}, 'txt', {}, 'col', {});
for d = 1:nD
    if ~onAxis(d), continue; end               % SV, December 17, 2026: I added (a tone minus ITI plot's Hab day)
    for k = 1:nG
        col = V.colours(k, :);
        xc = d + (k - (nG + 1) / 2) * w;
        xTicks = [xTicks, xc]; %#ok<AGROW>
        if nG > 1, pairAt(end + 1) = struct('x', xc, 'txt', V.groupNames{k}, 'col', col); end %#ok<AGROW>
        idx = find(gi == k);
        v = D(idx, d); keep = ~isnan(v); v = v(keep);
        if isempty(v), continue; end
        m = mean(v);
        % SV, December 17, 2026: I changed
        % patch(ax, xc + w * 0.39 * [-1 1 1 -1], [0 0 m m], tint(col), 'EdgeColor', 'none');
        % to this (his "combine A and B": a habituation day keeps its own bar here, hatched, the way a difference
        % page's day bars have been drawn since 1.0.3)
        if hab(d)
            hatchBar(ax, xc - w * 0.39, xc + w * 0.39, m, col);
        else
            patch(ax, xc + w * 0.39 * [-1 1 1 -1], [0 0 m m], tint(col), 'EdgeColor', 'none');
        end
        %
        if numel(v) > 1
            errorbar(ax, xc, m, std(v) / sqrt(numel(v)), 'Color', col, 'LineWidth', 1.1, 'CapSize', 4);
        end
        jit = (mod((1:numel(v))' * 0.6180339887, 1) - 0.5) * 0.5 * w;     % fixed jitter: same dots every time
        plot(ax, xc + jit, v, 'o', 'MarkerSize', 3.5, 'MarkerEdgeColor', col, 'LineWidth', 0.8);
        if ~isempty(hl)                        % the clicked mouse's dot, orange and filled, on top
            j = find(strcmp(V.mice(idx(keep)), hl), 1);
            if ~isempty(j)
                plot(ax, xc + jit(j), v(j), 'o', 'MarkerSize', 5, 'MarkerEdgeColor', ORANGE, ...
                    'MarkerFaceColor', ORANGE, 'Tag', 'mouseDot');
            end
        end
    end
end
yline(ax, 0, '-', 'Color', [0.25 0.25 0.25], 'LineWidth', 0.8, 'Tag', 'zeroLine', 'HandleVisibility', 'off');
% SV, December 17, 2026: I changed
% ax.XLim = [first - 0.6, last + 0.6];
% ylabel(ax, Q.diff.label, 'FontSize', 10);
% mid = 1:nD; mid(oneBar) = NaN;
% to this (every day has a bar here now, so the axis holds all of them, each one gets its name, and the words come
% from rightNums, which knows both kinds of page)
% SV, December 17, 2026: I changed
% ax.XLim = [0.4, nD + 0.6];
% ... 'mid', 1:nD ...
% to this (the axis holds only the days on it, so a tone minus ITI plot starts at its first training day, the way
% Tone preference's own plot now does once its habituation days are left out, and an off-axis day gets no name)
ax.XLim = [find(onAxis, 1) - 0.6, find(onAxis, 1, 'last') + 0.6];
if ~any(onAxis), ax.XLim = [0.4, nD + 0.6]; end
mid = 1:nD; mid(~onAxis) = NaN;
%
ax.XTick = xTicks;
ax.XTickLabel = repmat({''}, 1, numel(xTicks));       % the group's name goes under each bar, in its colour
ax.YLim = yl; ax.YTick = yt;
ylabel(ax, lab, 'FontSize', 10);
title(ax, '');
capMarks(ax, V);                               % Sam's Y max, as on the plot beside it
ax.UserData = struct('mid', mid, 'days', {V.days}, 'pairs', pairAt, 'dayOnTop', true);
%
xlabel(ax, ' ', 'FontSize', 36);
end

% SV, December 17, 2026: I added (the right-hand plot's numbers, its band and its words, for either kind of page: a
% paired page keeps them under pair, a difference page under its own summary and band. Sam: "i dont think there
% should be a difference between the plots on the right ... can you make them identicle?")
function [D, bnd, lab] = rightNums(V, pan)
% SV, December 17, 2026: I changed the test from "pan.pair is not empty" to the item's own paired flag. A DIFFERENCE
% page fills pan.pair as well (view_data computes the pair parts for signed and paired items alike), so the old test
% sent Place preference and Tone preference to pan.idx, which only a paired page fills, and their right-hand plot came
% out empty with a [-1 1] axis. check_preference caught it.
% SV, December 17, 2026: I added the label rule here (both pages must say the same words, not just draw the same bars.
% view_data gives every page that has a difference a pair.diff, so its label is the one source for both. The two-line
% equation Sam asked for on 12-10 stays on the timecourse, where there is room for it, and check_preference's test that
% exactly two axes carry it still holds)
lab = yAxisText(V.item);
if isfield(pan, 'pair') && ~isempty(pan.pair), lab = pan.pair.diff.label; end
%
if isfield(V.item, 'paired') && V.item.paired
    D = pan.idx;
    bnd = pan.pair.band;
    return;
end
D = pan.summary;
bnd = pan.band;
end

function d = pooledDays(Q, nD)
% SV, December 17, 2026: I changed the comment (pooled now means the numbers come from the pooled tone + ITI window,
% which every paired page does on a silent Hab day; oneBarDays below is the narrower case)
% the days whose numbers are the silent tone window and its ITI pooled (fplot.view_data, a silent Hab day)
d = false(1, nD);
if isfield(Q, 'pooled') && numel(Q.pooled) == nD, d = logical(Q.pooled(:)'); end
end

% SV, December 17, 2026: I added the two functions below (one bar instead of two, and the hatch drawn over a filled
% bar, for a pooled day that keeps both of its bars)
function d = oneBarDays(Q, nD)
% the days whose two bars really are one number, so they are drawn as one bar and left off the index (a tone vs ITI
% page's silent Hab day). An older view with no oneBar field falls back to pooled, which was the same thing then.
if isfield(Q, 'oneBar') && numel(Q.oneBar) == nD
    d = logical(Q.oneBar(:)');
    return;
end
d = pooledDays(Q, nD);
end

function hatchOver(ax, x1, x2, m, col)
% the diagonals of a pooled bar, over a bar that is already filled, so the light and full fills stay readable
if ~isfinite(m) || m == 0, return; end   % SV, December 17, 2026: I changed (a bar below 0 is hatched too, as above)
c = 1 - 0.45 * (1 - col);
n = 4;
dx = (x2 - x1) / n;
for i = 1:n
    plot(ax, [x1 + (i - 1) * dx, x1 + i * dx], [0 m], '-', 'Color', c, 'LineWidth', 0.7, 'Tag', 'habHatch');
end
end

function shadeDays(ax, d, yl)
% the shaded background behind a run of pooled Hab days, the same colour as the other pages' Hab area
for rr = habRuns(d)'
    patch(ax, [rr(1) - 0.5, rr(2) + 0.5, rr(2) + 0.5, rr(1) - 0.5], yl([1 1 2 2]), [0.945 0.937 0.914], ...
        'EdgeColor', 'none', 'Tag', 'habShade');
end
end

function [lim, ticks] = indexYLim(V)
% the right-hand plot's own axis: one for every row of the view, symmetric about 0 (fplot.view_data V.indexY)
% SV, December 17, 2026: I added Sam's Y max here (it caps both ends of a signed axis, as in viewYLim, so the
% right-hand plot answers Y max the same way the plot beside it does)
if isfield(V, 'yCap') && ~isempty(V.yCap) && V.yCap > 0
    lim = [-V.yCap V.yCap];
    ticks = linspace(-V.yCap, V.yCap, 5);
    return;
end
%
lim = [-1 1]; ticks = -1:0.5:1;
if isfield(V, 'indexY') && ~isempty(V.indexY), lim = V.indexY.lim; ticks = V.indexY.tick; end
end
%

function [s, sub] = rowName(V, p)
% a row's name and its line under it: the period's, except on a paired page, whose tone and ITI row shows the two side by
% side ("Tone vs ITI"), not their difference
s = periodName(V.periods{p}); sub = periodSub(V.periods{p});
if strcmp(V.periods{p}, 'toneiti') && isfield(V.item, 'paired') && V.item.paired
    s = 'Tone vs ITI'; sub = 'each tone and its ITI';
end
end

function tf = hasPair(V)
% a signed item's rows carry the two numbers behind its difference (fplot.view_data pan.pair)
tf = isfield(V, 'P') && ~isempty(V.P) && isfield(V.P, 'pair') && ~isempty(V.P(1).pair);
end
%

% SV, December 5, 2026: I added (Sam's ratio plots: a difference such as Reward - Platform runs both ways; a dashed line
% at 0 says which side is which, as in Gongwer et al. 2026 Fig 1K-L)
function zeroLine(ax, V)
if ~isfield(V.item, 'signed') || ~V.item.signed, return; end
% (yline spans the axes whatever its x limits, which the timecourse sets after this)
yline(ax, 0, '--', 'Color', [0.45 0.45 0.45], 'LineWidth', 0.8, 'Tag', 'zeroLine', 'HandleVisibility', 'off');
end
%

% SV, December 16, 2026: I added (Avoidance vs reward: the first day's dots are faint and the last day's solid, so the
% order of the days is readable without a legend)
function a = dayAlpha(d, nD)
if nD < 2, a = 0.75; return; end
a = 0.25 + 0.5 * (d - 1) / (nD - 1);
end
%

function c = ORANGE
c = [0.827 0.329 0];                           % the clicked mouse, #d35400 (FCXD_Run's mock-up Sam combined)
end

function k = styleIndex(op, r)
% a mouse's place in the Mice panel (its style), else its row in this view
k = r;
if isfield(op, 'styleIdx') && numel(op.styleIdx) >= r && op.styleIdx(r) > 0, k = op.styleIdx(r); end
end

function d = habDays(V, nD)
% the silent Hab days of this view (fplot.view_data, "Silent tones during habituation" ticked)
d = false(1, nD);
if isfield(V, 'dayHab') && numel(V.dayHab) == nD, d = logical(V.dayHab); end
end

function r = habRuns(d)
% first and last index of each run of true values (consecutive Hab days share one shaded area)
e = diff([false, d, false]);
r = [find(e == 1); find(e == -1) - 1]';
end

function bandDraw(ax, V, b, xr, alpha)
% the Hab baseline band, one per group: shaded mean +- SEM and a dashed line at the mean; its label over it
for g = 1:numel(b.m)
    if ~isfinite(b.m(g)), continue; end
    if numel(V.groups) == 1, c = BROWN; else, c = V.colours(g, :); end
    lo = b.m(g) - b.e(g); hi = b.m(g) + b.e(g);
    patch(ax, xr([1 2 2 1]), [lo lo hi hi], 1 - 0.18 * (1 - c), 'FaceAlpha', alpha, 'EdgeColor', 'none', ...
        'Tag', 'habBand');
    plot(ax, xr, [b.m(g) b.m(g)], '--', 'Color', c, 'LineWidth', 1.1, 'Tag', 'habBand');
end
if alpha == 1                                  % the label once, on the timecourse
    text(ax, xr(1) + 0.15, max(b.m + b.e), b.label, 'FontSize', 9, 'Color', BROWN, 'FontWeight', 'bold', ...
        'VerticalAlignment', 'bottom', 'Tag', 'habBand');
end
end

function hatchBar(ax, x1, x2, m, col)
% a hatched bar: white, its outline and diagonal lines in the group's tint
c = 1 - 0.45 * (1 - col);
patch(ax, [x1 x2 x2 x1], [0 0 m m], [1 1 1], 'EdgeColor', c, 'LineWidth', 0.8);
% SV, December 17, 2026: I changed
% if ~(m > 0), return; end
% to this (a bar below 0 was drawn with no diagonals at all, so a habituation day whose difference is negative read as
% an ordinary bar. The diagonals run from the baseline to the bar's end either way)
if ~isfinite(m) || m == 0, return; end
%
n = 6;
dx = (x2 - x1) / n;
for i = 1:n
    plot(ax, [x1 + (i - 1) * dx, x1 + i * dx], [0 m], '-', 'Color', c, 'LineWidth', 0.7, 'Tag', 'habHatch');
end
end
%

function lim = padBottom(lim)
% SV, November 20, 2026: I added. pma_extractor_SVv12 report_pad_bottom (lines 8011-8022): when the axis floor is 0,
% drop it by 2.2% of the range so a value at 0 is not hidden by the x axis; the lowest tick stays 0, the top stays.
if abs(lim(1)) < 1e-9, lim = [-0.022 * diff(lim), lim(2)]; end
end

% ------------------------------------------------------------------ pieces
function ax = newAxes(g, r, c)
ax = uiaxes(g);
ax.Layout.Row = r; ax.Layout.Column = c;
hold(ax, 'on');
ax.Box = 'off'; ax.TickDir = 'out'; ax.XColor = 'k'; ax.YColor = 'k';
ax.FontSize = 9; ax.LineWidth = 0.8; ax.Color = [1 1 1];
try ax.Toolbar.Visible = 'off'; catch, end
try disableDefaultInteractivity(ax); catch, end
end

function rowLabel(g, r, c, title, sub, col, icon)
% SV, November 20, 2026: I changed (+ icon: Sam's epoch icon above the row name, as on his lab meeting slides)
% s = uigridlayout(g, [3 1], 'Padding', [2 0 0 0], 'RowSpacing', 0);
% s.RowHeight = {20, 16, '1x'};
% to this:
if nargin < 7, icon = ''; end
s = uigridlayout(g, [4 1], 'Padding', [2 0 0 0], 'RowSpacing', 2);
s.RowHeight = {64 * ~isempty(icon), 20, 16, '1x'};
s.Layout.Row = r; s.Layout.Column = c;
if ~isempty(icon)
    im = uiimage(s, 'ImageSource', icon, 'ScaleMethod', 'fit', 'HorizontalAlignment', 'left');
    im.Layout.Row = 1;
end
%
t = uilabel(s, 'Text', title, 'FontWeight', 'bold', 'FontSize', 13, 'FontColor', col);
t.Layout.Row = 2;
u = uilabel(s, 'Text', sub, 'FontSize', 11, 'FontColor', [0.42 0.45 0.50]);
u.Layout.Row = 3;
end

function label(g, r, c, txt, weight, col, align)
h = uilabel(g, 'Text', txt, 'FontWeight', weight, 'FontColor', col, 'HorizontalAlignment', align);
h.Layout.Row = r; h.Layout.Column = c;
end

function groupLegend(g, r, c, V)
n = numel(V.groups);
s = uigridlayout(g, [1 max(n, 1)], 'Padding', 0, 'ColumnSpacing', 14);
s.Layout.Row = r; s.Layout.Column = c;
s.ColumnWidth = repmat({'fit'}, 1, max(n, 1));
gi = groupIndex(V);
for k = 1:n
    uilabel(s, 'Text', sprintf('%s (n=%d)', V.groupNames{k}, nnz(gi == k)), 'FontWeight', 'bold', ...
        'FontColor', V.colours(k, :), 'HorizontalAlignment', 'center');
end
end

function gi = groupIndex(V)
[~, gi] = ismember(V.group, V.groups);
end

% SV, December 4, 2026: I changed
% function s = periodName(p)
% if strcmp(p, 'tone'), s = 'Tone ON'; else, s = 'Tone OFF'; end
% end
%
% function s = periodSub(p)
% if strcmp(p, 'tone'), s = 'during each tone'; else, s = 'ITI after each tone'; end
% end
% to this (+ 'pooled', Hab only: each silent tone and the ITI after it in one window):
% SV, December 5, 2026: I changed the two functions below (+ 'toneiti', Reward, tone - ITI: each tone against the ITI
% after it, one row)
function s = periodName(p)
switch p
    case 'tone',    s = 'Tone ON';
    case 'pooled',  s = 'Tone + ITI';
    case 'toneiti', s = ['Tone ' char(8722) ' ITI'];
    case 'session', s = 'Whole session';        % SV, December 9, 2026: I added (FCXD_Plot_SVv1.5.0, Session bins)
    otherwise,      s = 'Tone OFF';
end
end

function s = periodSub(p)
switch p
    case 'tone',    s = 'during each tone';
    case 'pooled',  s = 'silent tone + its ITI';
    case 'toneiti', s = 'tone minus its ITI';
    case 'session', s = 'the whole recording';  % SV, December 9, 2026: I added (FCXD_Plot_SVv1.5.0, Session bins)
    otherwise,      s = 'ITI after each tone';
end
end
%

function s = habBanner()
% the banner over a Hab-only view (Sam: "a warning banner ... that since youre only plotting habituation, the tones and
% iti's are being pooled")
s = [char(9888) '  Only habituation days are plotted. No tone plays on them, so each silent tone and the ITI after ' ...
     'it are pooled. Untick Silent tones during habituation to see them apart.'];
end
%

function s = zoneName(z)
switch z
    case '',         s = 'All zones';                % SV, November 20, 2026: was 'Whole box' (Sam's button name)
    case 'platform', s = 'Platform';
    case 'reward',   s = 'Reward zone';
    otherwise,       s = z;
end
end

function s = zoneSub(it, z)
if strcmp(it.id, 'freezing') && ~isempty(z)
    s = 'freezing rate';                       % % of the time in the zone spent freezing (BK 5.5)
else
    % SV, December 5, 2026: I changed
    % s = lower(it.name);
    % to this (Reward, tone - ITI: ITI stays in capitals):
    s = regexprep(lower(it.name), '\<iti\>', 'ITI');
    %
end
end

function c = zoneColour(z)
switch z
    case 'platform', c = [28 170 190] / 255;   % the app's cyan, darkened (as in the mock-ups)
    case 'reward',   c = [206 66 166] / 255;   % the app's pink, darkened
    otherwise,       c = [0 0 0];
end
end

function c = tint(col)
c = 1 - 0.25 * (1 - col);                      % pma_extractor_SVv12 line 8384
end

function [m, e] = msem(M)
n = sum(~isnan(M), 1);
m = mean(M, 1, 'omitnan');
e = std(M, 0, 1, 'omitnan') ./ sqrt(max(n, 1));
e(n < 2 | isnan(e)) = 0;
if isempty(M), m = NaN(1, size(M, 2)); e = zeros(1, size(M, 2)); end
end

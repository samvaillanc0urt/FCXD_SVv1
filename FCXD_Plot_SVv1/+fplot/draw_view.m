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
nZ = numel(V.zones); nP = numel(V.periods); nD = numel(V.days);
it = V.item;
yLab = sprintf('%s (%s)', it.name, it.unit);
H = struct('grid', [], 'ax', gobjects(nZ, nP), 'bars', gobjects(0));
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
    g = uigridlayout(parent, [nRows + 1 + habOnly, 3 - paired]);
    g.RowHeight = [{20}, repmat({24}, 1, habOnly), repmat({'1x'}, 1, nRows)];
    if paired
        g.ColumnWidth = {118, '1x'};
    else
        g.ColumnWidth = {118, '1x', 90 + 62 * nD};
    end
    %
    H.bars = gobjects(1, nRows);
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
    label(hd, 1, 1, sprintf('Every zone  ·  %s', lower(it.name)), 'bold', [0 0 0], 'left');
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
            rowLabel(g, r + r0, 1, zoneName(V.zones{z}), periodSub(V.periods{p}), zoneColour(V.zones{z}), icon);
        else
            % SV, December 5, 2026: I changed
            % rowLabel(g, r + r0, 1, periodName(V.periods{p}), periodSub(V.periods{p}), [0 0 0], icon);
            % to this (a paired page's tone and ITI row reads "Tone vs ITI", rowName):
            [rn, rs] = rowName(V, p);
            rowLabel(g, r + r0, 1, rn, rs, [0 0 0], icon);
            %
        end
        % SV, December 5, 2026: I added (a paired item: only its paired bars, across the width)
        if paired
            ab = newAxes(g, r + r0, 2);
            pairBars(ab, V, V.P(z, p));
            H.bars(r) = ab;
            continue;
        end
        %
        ax = newAxes(g, r + r0, 2);
        timecourse(ax, V, V.P(z, p), showMice, yLab);
        H.ax(z, p) = ax;
        ab = newAxes(g, r + r0, 3);
        summary(ab, V, V.P(z, p));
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
fplot.day_labels(H.ax);
end

% ------------------------------------------------------------------ the print page (vector PDF)
% SV, November 29, 2026: I changed
% function H = printLayout(fig, V, showMice)
% to this (opts is already in V.drawOpts; kept as an argument for the call above):
function H = printLayout(fig, V, showMice, ~)
%
% SV, November 20, 2026: I added. The same plots on a fixed page: axes placed in pixels (the figure's Position is the
% page at 96 per inch), the labels as text in an invisible overlay axes, so everything stays a line or a text object
% in the PDF (Illustrator can edit them).
delete(fig.Children);
nZ = numel(V.zones); nP = numel(V.periods); nD = numel(V.days);
it = V.item;
yLab = sprintf('%s (%s)', it.name, it.unit);
H = struct('grid', [], 'ax', gobjects(nZ, nP), 'bars', gobjects(0));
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
    text(ov, mL, top, sprintf('Every zone  |  %s', lower(it.name)), 'FontWeight', 'bold', 'FontSize', 11, ...
        'Interpreter', 'none');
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
    for r = 1:nRows
        if byZone, z = r; p = 1; else, z = 1; p = r; end
        yb = rowsTop - r * rowH + gapY - 6;
        icon = fplot.row_icon(it.id, V.zones{z}, V.periods{p}, iconColour(V));
        if byZone
            printRowLabel(ov, mL, yb + axH, zoneName(V.zones{z}), periodSub(V.periods{p}), zoneColour(V.zones{z}), ...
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
            ab = newPrintAxes(fig, [x0, yb, W - mR - x0, axH]);
            pairBars(ab, V, V.P(z, p));
            H.bars(r) = ab;
            continue;
        end
        ax = newPrintAxes(fig, [x0, yb, tcW, axH]);
        timecourse(ax, V, V.P(z, p), showMice, yLab);
        H.ax(z, p) = ax;
        ab = newPrintAxes(fig, [W - mR - bw, yb, bw, axH]);
        summary(ab, V, V.P(z, p));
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
fplot.day_labels(H.ax);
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
bw = min(gw * 0.4, 0.14);                      % one bar (narrow, as in the paper, even across the whole width)
for d = 1:nD
    for k = 1:nG
        col = V.colours(k, :);
        xc = d + (k - (nG + 1) / 2) * gw;
        x = xc + [-0.5 0.5] * bw * 1.1;
        idx = find(gi == k);
        A = [Q.a(idx, d), Q.b(idx, d)];
        fills = {col + (1 - col) * 0.78, col + (1 - col) * 0.35};
        for s = 1:2
            v = A(~isnan(A(:, s)), s);
            if isempty(v), continue; end
            m = mean(v);
            patch(ax, x(s) + bw / 2 * [-1 1 1 -1], [0 0 m m], fills{s}, 'EdgeColor', 'none');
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
ax.XTick = 1:nD;
ax.XTickLabel = V.short;
% (the same day: the paired items' own axis, 0 to 100 with Sam's Y max, was ax.YLim = padBottom([0 100]); ax.YTick = 0:20:100)
[yl2, yt2] = viewYLim(V);
ax.YLim = yl2; ax.YTick = yt2;
capMarks(ax, V);
% (the same day: the words come with the numbers, fplot.view_data pairParts; was 'time in zone (%)', or 'time in reward
% zone (%)' for Tone and ITI)
where = 'time in zone (%)';
if isfield(Q, 'where'), where = Q.where; end
ylabel(ax, where, 'FontSize', 10);
title(ax, sprintf('%s (light) vs %s (full)', Q.names{1}, Q.names{2}), 'FontWeight', 'normal', 'FontSize', 9);
xlabel(ax, ' ', 'FontSize', 12);
end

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
if ~(m > 0), return; end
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
    otherwise,      s = 'Tone OFF';
end
end

function s = periodSub(p)
switch p
    case 'tone',    s = 'during each tone';
    case 'pooled',  s = 'silent tone + its ITI';
    case 'toneiti', s = 'tone minus its ITI';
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

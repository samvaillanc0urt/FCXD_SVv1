function [rgb, a] = fcxd_overlay_pill(items, height)
%FCXD_OVERLAY_PILL  A label drawn onto the camera picture, in the live bar's style (v1.6.0).
%   [rgb, a] = fcxd_overlay_pill(items)          rgb: h x w x 3 uint8, a: h x w alpha (0-1)
%   items: struct array, drawn left to right inside one rounded pill:
%     .text   char ('' for none)
%     .color  [r g b] 0-255 (default fcxd_palette muted)
%     .bold   true = 'Segoe UI Semibold' (default), false = 'Segoe UI'
%     .size   font size in pt (default 10)
%     .swatch '' | 'square' | 'open' | 'jet'   (a small marker before the text: filled square,
%             outlined square, or a start->now jet colour bar)
%     .swatchColor [r g b] 0-255
%   Sam (2026-11-13): the text written on the video ("Empty box", "now", "MidBack") was "ugly and not in
%   the style as the other text in this run tab". So: fcxd_palette colours, Segoe UI Semibold like the
%   live bar's labels, a rounded dark pill with the live bar's border, and real transparency (rendered on
%   black and on white; alpha from the difference) instead of a hard box.
%
% SV, November 13, 2026: I added this file.
if nargin < 2 || isempty(height), height = 26; end
C = fcxd_palette();
W = 1200;                                   % wide canvas; cropped to the pill afterwards
[im0, ~] = render([0 0 0]);
[im1, wUsed] = render([1 1 1]);
d = double(im1) - double(im0);              % 255 * (1 - alpha) per channel
a = 1 - mean(d, 3) / 255; a = max(0, min(1, a));
rgb = uint8(min(255, double(im0) ./ max(a, 1e-3)));
rgb(repmat(a < 0.02, 1, 1, 3)) = 0;
cols = 1:min(size(a, 2), ceil(wUsed) + 2);
rgb = rgb(:, cols, :); a = a(:, cols);

    function [im, wEnd] = render(bg)
        f = figure('Visible', 'off', 'Color', bg, 'Units', 'pixels', 'Position', [0 0 W height], ...
            'InvertHardcopy', 'off', 'MenuBar', 'none', 'ToolBar', 'none');
        c = onCleanup(@() delete(f));
        ax = axes(f, 'Units', 'pixels', 'Position', [0 0 W height], 'Visible', 'off', ...
            'XLim', [0 W], 'YLim', [0 height], 'YDir', 'reverse');
        hold(ax, 'on');
        x = 10; y = height / 2;
        hs = gobjects(0);
        for k = 1:numel(items)
            it = items(k);
            sw = field(it, 'swatch', '');
            sc = field(it, 'swatchColor', C.text) / 255;
            switch sw
                case 'square'
                    rectangle(ax, 'Position', [x, y - 4.5, 9, 9], 'FaceColor', sc, 'EdgeColor', sc); x = x + 14;
                case 'open'
                    rectangle(ax, 'Position', [x, y - 4.5, 9, 9], 'FaceColor', 'none', 'EdgeColor', sc, 'LineWidth', 1.4); x = x + 14;
                case 'jet'
                    J = jet(64);
                    for q = 1:64, rectangle(ax, 'Position', [x + (q - 1) * 0.75, y - 4, 0.8, 8], 'FaceColor', J(q, :), 'EdgeColor', 'none'); end
                    x = x + 54;
            end
            txt = field(it, 'text', '');
            if ~isempty(txt)
                fn = 'Segoe UI Semibold'; if ~field(it, 'bold', true), fn = 'Segoe UI'; end
                if any(txt > 9000), fn = 'Segoe UI Symbol'; end      % check marks etc.
                % SV, November 18, 2026: I changed
                % t = text(ax, x, y, txt, 'Color', field(it, 'color', C.muted) / 255, 'FontName', fn, ...
                %     'FontSize', field(it, 'size', 10), 'VerticalAlignment', 'middle', 'Units', 'data');
                % to this:  (v1.6.8: as typed; TeX turned "Fib.PMA_03_TrainD4" into subscripts on the QuickTrack map)
                t = text(ax, x, y, txt, 'Color', field(it, 'color', C.muted) / 255, 'FontName', fn, ...
                    'FontSize', field(it, 'size', 10), 'VerticalAlignment', 'middle', 'Units', 'data', 'Interpreter', 'none');
                %
                e = t.Extent; x = e(1) + e(3) + 9;
                hs(end + 1) = t; %#ok<AGROW>
            end
        end
        wEnd = x + 2;
        % the pill behind everything (drawn last, moved to the back)
        p = rectangle(ax, 'Position', [1, 1, wEnd - 2, height - 2], 'Curvature', [min(1, (height - 2) / (wEnd - 2)) 1], ...
            'FaceColor', C.panel / 255, 'EdgeColor', C.border / 255, 'LineWidth', 1);
        uistack(p, 'bottom');
        drawnow;
        im = print(f, '-RGBImage', '-r96');
        im = im(1:min(end, height), :, :);
        delete(c);
    end
end

function v = field(s, f, d)
if isfield(s, f) && ~isempty(s.(f)), v = s.(f); else, v = d; end
end

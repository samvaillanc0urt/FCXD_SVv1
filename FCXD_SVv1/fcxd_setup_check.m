function fig = fcxd_setup_check(R, onRecheck)
%FCXD_SETUP_CHECK  "Setup check" window: what FCXD_SVv1 needs, what is missing, how to get it.
%   fcxd_setup_check                 check this computer and show the list
%   fcxd_setup_check(R, onRecheck)   show results R from fcxd_requirements; after
%                                    "Check again", onRecheck(Rnew) is called (the app
%                                    uses it to update its banner and lamps)
if nargin < 1 || isempty(R), R = fcxd_requirements(); end
if nargin < 2, onRecheck = []; end
old = findall(0, 'Type', 'figure', 'Tag', 'FCXD_SVv1_setup_check');
if ~isempty(old), delete(old); end
% SV, November 12, 2026: I changed
% fig = uifigure('Name', 'FCXD_SVv1 - setup check', 'Tag', 'FCXD_SVv1_setup_check', ...
%     'Position', [180 40 700 690]);
% to this:
% (v1.5.7: as tall as the screen allows; rows size to their text and the list scrolls)
ss = get(0, 'ScreenSize');
figH = max(500, min(860, ss(4) - 100));
fig = uifigure('Name', 'FCXD_SVv1 - setup check', 'Tag', 'FCXD_SVv1_setup_check', ...
    'Position', [180 50 760 figH]);
%
build(fig, R, onRecheck);
if nargout == 0, clear fig; end
end

% =========================================================================
function build(fig, R, onRecheck)
delete(fig.Children);
% SV, November 11, 2026: I changed
% secs = {'Needed for everything',          {'matlab', 'signal', 'images'}; ...
%         'Needed to record (the rig)',     {'imaq', 'pointgrey', 'arduino'}; ...
%         'Needed to analyze (Analyze tab)', {'stats', 'parallel'}; ...
%         'Included in this app folder (nothing to install)', {'psychtoolbox', 'ffmpeg', 'tdt'}};
% to this:
% (+ the Arduino IDE row: optional, for uploading the reward sketch. One more row still
% fits the 690-px window: about 657 px of rows.)
secs = {'Needed for everything',          {'matlab', 'signal', 'images'}; ...
        'Needed to record (the rig)',     {'imaq', 'pointgrey', 'arduino', 'arduinoide'}; ...
        'Needed to analyze (Analyze tab)', {'stats', 'parallel'}; ...
        'Included in this app folder (nothing to install)', {'psychtoolbox', 'ffmpeg', 'tdt'}};
%
ids = {R.id};
nRows = 1 + size(secs, 1) + numel(R) + 1;
g = uigridlayout(fig, [nRows 3]);
g.ColumnWidth = {26, '1x', 120};
rh = repmat({34}, 1, nRows);           % item rows (two lines of text)
rh{1} = 60;                            % summary (up to 3 lines)
rh{end} = 30;                          % buttons
g.RowSpacing = 3;
try g.Scrollable = 'on'; catch, end    % small screens: scroll instead of cutting rows off

% summary at the top
[txt, col] = summary(R);
s = uilabel(g, 'Text', txt, 'FontSize', 14, 'FontWeight', 'bold', 'FontColor', col, 'WordWrap', 'on');
s.Layout.Row = 1; s.Layout.Column = [1 3];
row = 1;
for i = 1:size(secs, 1)
    row = row + 1;
    rh{row} = 22;                      % section header
    h = uilabel(g, 'Text', secs{i, 1}, 'FontWeight', 'bold', 'FontColor', [0.35 0.35 0.35], ...
        'VerticalAlignment', 'bottom');
    h.Layout.Row = row; h.Layout.Column = [1 3];
    for id = secs{i, 2}
        k = find(strcmp(ids, id{1}), 1);
        if isempty(k), continue; end
        r = R(k);
        row = row + 1;
        if r.ok
            sym = char(10003); c = [0 0.55 0];          % check mark
        elseif r.optional
            sym = char(9675); c = [0.5 0.5 0.5];        % open circle
        else
            sym = char(10007); c = [0.8 0 0];           % cross
        end
        m = uilabel(g, 'Text', sym, 'FontSize', 18, 'FontColor', c, 'HorizontalAlignment', 'center');
        m.Layout.Row = row; m.Layout.Column = 1;
        t = uilabel(g, 'Text', sprintf('%s\n%s  -  %s', r.name, firstUpper(r.usedFor), r.detail), ...
            'WordWrap', 'on', 'FontSize', 12);
        t.Layout.Row = row; t.Layout.Column = 2;
        % SV, November 12, 2026: I added  (long details, e.g. a path, wrap: give them the lines they need)
        line2 = sprintf('%s  -  %s', firstUpper(r.usedFor), r.detail);
        rh{row} = 4 + 17 * (1 + max(1, ceil(numel(line2) / 95)));   % ~95 characters per line at 760 px
        %
        if ~r.ok
            b = uibutton(g, 'Text', 'How to get it', 'ButtonPushedFcn', @(~, ~) howTo(fig, r));
            b.Layout.Row = row; b.Layout.Column = 3;
        end
    end
end
g.RowHeight = rh;
bg = uigridlayout(g, [1 3]);
bg.Layout.Row = nRows; bg.Layout.Column = [1 3];
bg.ColumnWidth = {'1x', 120, 120};
bg.Padding = [0 0 0 0];
c1 = uibutton(bg, 'Text', 'Check again', 'ButtonPushedFcn', @(~, ~) recheck(fig, onRecheck));
c1.Layout.Column = 2;
c2 = uibutton(bg, 'Text', 'Close', 'ButtonPushedFcn', @(~, ~) delete(fig));
c2.Layout.Column = 3;
end

function [txt, col] = summary(R)
need = R(~[R.ok] & ~[R.optional]);
rec = need(ismember({need.group}, {'record', 'both'}));
ana = need(ismember({need.group}, {'analyze', 'both'}));
if isempty(need)
    txt = 'All set: FCXD_SVv1 can record and analyze on this computer.';
    col = [0 0.5 0];
    return;
end
col = [0.75 0.35 0];
parts = {};
if ~isempty(rec), parts{end+1} = sprintf('To record, this computer still needs: %s.', strjoin({rec.name}, ', ')); end
if ~isempty(ana), parts{end+1} = sprintf('To analyze, it still needs: %s.', strjoin({ana.name}, ', ')); end
if isempty(ana), parts{end+1} = 'The Analyze tab works.'; end
if isempty(rec), parts{end+1} = 'Recording works.'; end
txt = [strjoin(parts, ' ') ' Press "How to get it" next to each one.'];
end

function howTo(fig, r)
msg = sprintf('%s\n\nNeeded for: %s.\n\n%s', r.name, r.usedFor, r.steps);
if isempty(r.url)
    uialert(fig, msg, 'How to get it', 'Icon', 'info');
    return;
end
a = uiconfirm(fig, msg, 'How to get it', 'Options', {'Open the download page', 'Close'}, ...
    'DefaultOption', 1, 'CancelOption', 2, 'Icon', 'info');
if strcmp(a, 'Open the download page')
    web(r.url, '-browser');
end
end

function recheck(fig, onRecheck)
R = fcxd_requirements();
build(fig, R, onRecheck);
if ~isempty(onRecheck)
    try onRecheck(R); catch, end
end
end

function s = firstUpper(s)
if ~isempty(s), s(1) = upper(s(1)); end
end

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
% SV, December 2, 2026: I changed
% secs = {'Needed for everything',          {'matlab', 'signal', 'images'}; ...
%         'Needed to record (the rig)',     {'imaq', 'pointgrey', 'arduino', 'arduinoide'}; ...
%         'Needed to analyze (Analyze tab)', {'stats', 'parallel'}; ...
%         'Included in this app folder (nothing to install)', {'psychtoolbox', 'ffmpeg', 'tdt'}};
% %
% ids = {R.id};
% nRows = 1 + size(secs, 1) + numel(R) + 1;
% to this:
% One list in the order fcxd_requirements returns (MATLAB, then the add-ons A-Z, then the rest), with no
% section headers, so it reads the same way as MATLAB's own installer list. What the headers used to say is
% now a short note after each name, from rowNote() below (Sam, 2026-12-02).
% SV, December 8, 2026: I changed
% nRows = 1 + numel(R) + 1;
% to this (+ row 2: where this app lives, with an "Open app folder" button. Sam, 2026-12-08: "in setup check
% could you find a place to print the path location where the app lives and maybe have a button that opens it?"):
nRows = 1 + 1 + numel(R) + 1;
%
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
% SV, December 8, 2026: I changed
% row = 1;
% to this (row 2 = the app folder: the folder MATLAB runs this app from, the installed copy or the source):
appDir = fileparts(mfilename('fullpath'));
fl = uilabel(g, 'Text', sprintf('App folder\n%s', appDir), 'WordWrap', 'on', 'FontSize', 12, ...
    'Tooltip', appDir, 'Tag', 'FCXD_SVv1_app_folder');
fl.Layout.Row = 2; fl.Layout.Column = 2;
rh{2} = 4 + 17 * (1 + max(1, ceil(numel(appDir) / 95)));
fb = uibutton(g, 'Text', 'Open app folder', 'ButtonPushedFcn', @(~, ~) winopen(appDir));
fb.Layout.Row = 2; fb.Layout.Column = 3;
row = 2;
%
% SV, December 2, 2026: I changed the two nested loops (a section header, then its rows) to this one loop
% over R in order. The body of the row is unchanged apart from the note after the name.
for k = 1:numel(R)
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
        % SV, December 2, 2026: I changed
        % t = uilabel(g, 'Text', sprintf('%s\n%s  -  %s', r.name, firstUpper(r.usedFor), r.detail), ...
        % to this (what the section header used to say now sits after the name):
        t = uilabel(g, 'Text', sprintf('%s%s\n%s  -  %s', r.name, rowNote(r), ...
            firstUpper(r.usedFor), r.detail), ...
            'WordWrap', 'on', 'FontSize', 12);
        t.Layout.Row = row; t.Layout.Column = 2;
        %
        % SV, November 12, 2026: I added  (long details, e.g. a path, wrap: give them the lines they need)
        line2 = sprintf('%s  -  %s', firstUpper(r.usedFor), r.detail);
        rh{row} = 4 + 17 * (1 + max(1, ceil(numel(line2) / 95)));   % ~95 characters per line at 760 px
        %
        if ~r.ok
            b = uibutton(g, 'Text', 'How to get it', 'ButtonPushedFcn', @(~, ~) howTo(fig, r));
            b.Layout.Row = row; b.Layout.Column = 3;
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
% SV, December 2, 2026: I added
% Dropping the four section headers made the list about 90 px shorter, which left a band of empty
% window under the buttons on a tall screen. Shrink the window to what the rows need. It never grows
% past the screen-based height set in the caller, and the top edge stays where it was.
want = sum([rh{:}]) + g.RowSpacing * (nRows - 1) + sum(g.Padding([2 4])) + 8;
p = fig.Position;
newH = max(500, min(p(4), want));
if newH < p(4) - 2, fig.Position = [p(1), p(2) + (p(4) - newH), p(3), newH]; end
%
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

% SV, December 2, 2026: I added
function s = rowNote(r)
%ROWNOTE  The short note after a name, carrying what the section headers used to say.
%   'rig' = only needed to record. 'in the app' = shipped in third_party\, nothing to install.
%   'optional' = FCXD_SVv1 works without it.
p = {};
if strcmp(r.group, 'record'), p{end+1} = 'rig'; end
if r.included, p{end+1} = 'in the app'; end
if r.optional, p{end+1} = 'optional'; end
if isempty(p), s = ''; else, s = ['   (' strjoin(p, ', ') ')']; end
end
%

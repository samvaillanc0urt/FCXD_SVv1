function fcxd_selftest_v170(o, chk)
%FCXD_SELFTEST_V170  T31 of fcxd_selftest: v1.7.0, the Analyze tab gone and the Plot tab as the FCXD_Plot_SVv1 add-on
%   (Sam, 2026-11-19: "get rid of the analyze tab"; "unless you install this feature, you won't have it").
%   A. No window: fcxd_find_addon without the add-on (not found, no message) and with a wrong API number (one line).
%   B. The app without the add-on: Design and Run only, no Plot or Analyze tab, no Analyze properties left.
%   C. The app with the add-on (a copy in the test folder, put on the path): a Plot tab; opening it attaches the add-on
%      to the tab's panel with this run's data folder; the side columns fold away and come back on Design (the old
%      T24 check); Plot refuses while recording; the add-on is told when its tab is hidden.
%   D. An add-on with another API: the tab shows that one line, no plots, no error.
%   The add-on is looked for next to the app folder, else in Box\Claude Projects\Materials & Methods\PMA Software (read only, copied to
%   o.dir); C and D are skipped (with a line saying so) when there is none.
%
% SV, November 20, 2026: I added this file (FCXD_Plot_SVv1 thread).
fprintf('\n--- T31: v1.7.0 (no Analyze tab; Plot = the FCXD_Plot_SVv1 add-on) ---\n');
here = fileparts(mfilename('fullpath'));
name = 'FCXD_Plot_SVv1';

% keep any add-on off the path for A and B
onPath = fileparts(which(name));
if ~isempty(onPath), rmpath(onPath); end

% ------------------------------------------------------------- A. the finder
% SV, November 26, 2026: I changed
% [f0, w0, y0] = fcxd_find_addon(name, FCXD_SVv1.PLOT_API);
% sib = fullfile(fileparts(here), name);
% if ~isfolder(sib)
%     chk('T31 no add-on next to the app: not found, no message', ~f0 && isempty(w0) && isempty(y0), w0);
% end
% to this:  (the full v1.7.4 run from the Box app folder: earlier groups loaded the add-on found next to it, the rmpath
% above left the class loaded but its folder off the path, and the finder's feval of compatible then failed, "is removed
% from MATLAB's search path". The finder's result is only checked when there is no add-on next to the app, so it is
% only called then; FCXD_Plot thread's diagnosis, 2026-11-26)
sib = fullfile(fileparts(here), name);
if ~isfolder(sib)
    [f0, w0, y0] = fcxd_find_addon(name, FCXD_SVv1.PLOT_API);
    chk('T31 no add-on next to the app: not found, no message', ~f0 && isempty(w0) && isempty(y0), w0);
end
%

% ------------------------------------------------------------- B. the app without the add-on
if o.ui && ~isfolder(sib)
    app = FCXD_SVv1('simulate', 'quiet');
    tabs = {app.U.midTabs.Children.Title};
    chk('T31 without the add-on: tabs Design and Run only (no Plot, no Analyze)', isequal(tabs, {'Design', 'Run'}), ...
        strjoin(tabs, ', '));
    chk('T31 no Analyze tab left in the app (properties, UI, functions)', ~isprop(app, 'Analyzing') && ...
        ~isfield(app.U, 'anTab') && ~ismethod(app, 'anScan') && ~ismethod(app, 'buildAnalyzeTab'), '');
    app.onMidTab();                                   % no Plot tab: switching tabs must still work
    chk('T31 without the add-on: switching tabs works, columns stay', isequal(app.U.mainGrid.ColumnWidth, app.mainCols()), '');
    app.onClose();
end

% ------------------------------------------------------------- the add-on copy for C and D
src = sib;
% SV, December 8, 2026: I added
% (v1.7.8. In the v1.7.7 full run T31 crashed: "Unrecognized ... 'MeasureText' for class 'fphot.View'". The add-on next to
% the source is the FCXD_Plot thread's work in progress (1.4.0), while the groups before T31 had already loaded the
% installed add-on's older fphot.View, and MATLAB keeps the first class it loads. So when the copy next to the app says
% "in progress" and an installed add-on exists, T31 tests the installed one, the same one the other groups use)
inst = fullfile(getenv('APPDATA'), 'MathWorks', 'MATLAB Add-Ons', 'Apps', name);
if isfolder(sib) && isfile(fullfile(inst, [name '.m'])) && isfile(fullfile(sib, [name '.m'])) && ...
        ~isempty(regexp(fileread(fullfile(sib, [name '.m'])), '^\s*VERSION\s*=\s*''[^'']*in progress', 'lineanchors', 'once'))
    fprintf('  (T31: the add-on next to the app is in progress, so the installed one is tested: %s)\n', inst);
    src = inst;
end
%
% SV, November 29, 2026: I changed
% if ~isfolder(src), src = fullfile(getenv('USERPROFILE'), 'Box', 'Claude Projects', 'PMA_Software', name); end
% to this (PMA_Software moved to Materials & Methods\PMA Software (Sam, 2026-11-29)):
% SV, November 30, 2026: I changed
% if ~isfolder(src), src = fullfile(getenv('USERPROFILE'), 'Box', 'Claude Projects', 'Materials & Methods', 'PMA Software', name); end
% to this (the add-on's source moved into FCXD development, source folder, next to the core's (Sam, 2026-11-30)):
if ~isfolder(src), src = fullfile(getenv('USERPROFILE'), 'Box', 'Claude Projects', 'Materials & Methods', 'PMA Software', ...
        'FCXD development', 'source', name); end
%
%
if ~isfolder(src) || ~isfile(fullfile(src, [name '.m']))
    fprintf('  (T31 C and D skipped: no %s folder found next to the app or in Box)\n', name);
    if ~isempty(onPath), addpath(onPath); end
    return;
end
dst = fullfile(o.dir, 't31_addon', name);
if isfolder(dst), rmdir(dst, 's'); end
copyfile(src, dst);
addpath(dst);
cleanup = onCleanup(@() rmpath(dst));
[f1, w1, y1] = fcxd_find_addon(name, FCXD_SVv1.PLOT_API);
chk('T31 add-on on the path: found, same API, no message', f1 && strcmpi(w1, dst) && isempty(y1), w1);
[~, ~, y2] = fcxd_find_addon(name, FCXD_SVv1.PLOT_API + 1);
chk('T31 add-on with another API: one plain line naming the API', contains(y2, 'API'), y2);

if ~o.ui, fprintf('  (T31 app part skipped: needs ''ui'')\n'); return; end
% ------------------------------------------------------------- C. the app with the add-on
data = fullfile(o.dir, 't31_data');
if ~isfolder(data), mkdir(data); end
app = FCXD_SVv1('simulate', 'quiet');
app.setP('dataDir', data); app.U.dataDir.Value = data;
tabs = {app.U.midTabs.Children.Title};
chk('T31 with the add-on: tabs Design, Run, Plot', isequal(tabs, {'Design', 'Run', 'Plot'}), strjoin(tabs, ', '));
app.setLayout('left', 420);
g = app.U.mainGrid;
app.U.midTabs.SelectedTab = app.U.plotTab; app.onMidTab(); drawnow;
cPlot = g.ColumnWidth;
okAttach = ~isempty(app.Plot) && isvalid(app.Plot) && isa(app.Plot, name) && strcmpi(app.Plot.Root, data) && ...
    isequal(app.Plot.Host, app.U.plotHost);
chk('T31 opening Plot attaches the add-on to the tab''s panel with this data folder', okAttach, '');
chk('T31 Plot folds both side columns; the status line shows the rig', isequal(cPlot, {0, 0, '1x', 0, 0}) && ...
    contains(app.U.plotStatus.Text, 'Rig idle'), app.U.plotStatus.Text);
app.U.midTabs.SelectedTab = app.U.midTabs.Children(1); app.onMidTab();
chk('T31 back on Design the dragged width returns', g.ColumnWidth{1} == 420, '');
app.Running = true;                                   % as during a session
app.U.midTabs.SelectedTab = app.U.plotTab; app.onMidTab(); drawnow;
refused = app.U.midTabs.SelectedTab == app.U.liveTab && ~isequal(g.ColumnWidth, {0, 0, '1x', 0, 0});
% SV, December 17, 2026: I changed
% busy = app.Plot.Info.isBusy();
% to this:
% (v1.7.9: when the add-on refuses to attach, app.Plot is empty and this line stopped the whole run with "Dot
% indexing is not supported for variables of this type", so every group after T31 was skipped. Seen 2026-12-17 with
% FCXD_Plot_SVv1 1.5.3 next to the core, whose multiToggle asks a ToggleButton for ValueChangedFcn, which R2020b
% does not have. The check below fails on its own, which is the right answer, and the run carries on)
busy = false;
if ~isempty(app.Plot) && isvalid(app.Plot)
    try busy = app.Plot.Info.isBusy(); catch, end
end
%
app.Running = false;
chk('T31 while recording: Plot refused (back to Run) and the add-on sees isBusy', refused && busy, '');
app.resetLayout('left');
app.onClose();

% ------------------------------------------------------------- D. another API: one line, no plots
app = FCXD_SVv1('simulate', 'quiet');
app.PlotAddon.why = y2;
app.U.midTabs.SelectedTab = app.U.plotTab; app.onMidTab(); drawnow;
lab = findall(app.U.plotHost, 'Type', 'uilabel');
chk('T31 another API: the tab shows the line, the add-on is not attached', isempty(app.Plot) && ~isempty(lab) && ...
    contains(lab(1).Text, 'API'), '');
app.onClose();
clear cleanup
if ~isempty(onPath), addpath(onPath); end
end

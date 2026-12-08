function fcxd_selftest_v176_plotonly(o, chk)
% SV, December 7, 2026: I added this file (v1.7.6, T36).
% Sam to the FCXD_Plot thread, 2026-12-07: "for this Plot shortcut in apps to lead directly to the plot tab in the app"
% ... "avoid having to run the whole initiation sequence for the run tab, like connecting Arduinos". Mock-up approved
% ("Yes, go ahead"): Graphics\Explainers - FCXD Plot\plot_only_start_mockup (2026-12-07).png. Then, on the first
% build's start window: "I guess you need to build the plot window, but not the run or design window. The point of
% clicking plot was to skip all of these unnecessary steps". So Plot only builds the frame and the Plot tab only: no
% Record-to disk test, no video jobs or timers, no rig, until Design or Run is asked for.
fprintf('\n--- T36: v1.7.6 Plot-only start (the Plot shortcut) ---\n');
leftover = FCXD_SVv1.findOpen(true);
if ~isempty(leftover), try delete(leftover.Fig); catch, end, end   % a test app left by an earlier group
% SV, December 7, 2026: I added (the full run, 652 checks: T36's two timer checks failed on 38 "FCXD_SVv1 jobs" and
% "re-track" timers that earlier groups leave behind when they delete a test app's figure, which skips its shutdown.
% T36 alone passed. So T36 counts only timers that were not there when it started.)
base = timerfindall();
fprintf('  (%d timers left by earlier groups, not counted)\n', numel(base));
%

t0 = tic;
app = FCXD_SVv1.openPlot('simulate', 'quiet');
tOpen = toc(t0);
cl = onCleanup(@() closeIt(app));
if ~(isfield(app.U, 'plotTab') && isvalid(app.U.plotTab))
    chk('T36 the Plot add-on is installed here (needed for the Plot tab)', false, 'no Plot tab: FCXD_Plot_SVv1 not found');
    return;
end
pause(1); drawnow;
fprintf('  (openPlot took %.1f s)\n', tOpen);
chk('T36 openPlot with no FCXD open: a new app in Plot only, on the Plot tab', ...
    app.PlotOnly && app.U.midTabs.SelectedTab == app.U.plotTab, app.U.midTabs.SelectedTab.Title);
chk('T36 only the Plot tab is built: Design and Run empty, no Session or Rig parts, no log box', ...
    isempty(app.U.midTabs.Children(1).Children) && isempty(app.U.liveTab.Children) && ...
    ~isfield(app.U, 'leftCol') && ~isfield(app.U, 'rightCol') && ~isfield(app.U, 'log'), '');
chk('T36 nothing of the rig start-up ran: no video jobs or timers, no Re-track, no setup check, no control Arduino', ...
    isempty(app.JobTimer) && isempty(app.Retrack) && isempty(app.Req) && isempty(app.H.ard) && isempty(app.Jobs), ...
    sprintf('JobTimer %d, Retrack %d, Req %d, ard %d, jobs %d', ~isempty(app.JobTimer), ~isempty(app.Retrack), ...
    numel(app.Req), ~isempty(app.H.ard), numel(app.Jobs)));
% SV, December 7, 2026: I changed
% nm = fcxdTimers();
% to this (only the timers that were not there when T36 started):
nm = fcxdTimers(base);
%
chk('T36 no FCXD_SVv1 timer is running', isempty(nm), strjoin(nm, ', '));
chk('T36 the banner says Plot only, one line, without its button; the status line says Rig not started', ...
    strcmp(app.U.banner.Text, 'Plot only: the rig is not started (no Arduinos, speaker, or camera)') && ...
    app.U.outer.RowHeight{1} > 0 && strcmp(app.U.bannerBtn.Visible, 'off') && ...
    strcmp(app.U.plotStatus.Text, 'Rig not started'), app.U.plotStatus.Text);
chk('T36 the add-on is attached to the Plot tab', ~isempty(app.Plot) && isvalid(app.Plot), '');
chk('T36 log lines before the log box exists are kept (log file + LogEarly)', ...
    ~isempty(app.LogEarly) && any(contains(app.LogEarly, 'Plot only')), sprintf('%d kept', numel(app.LogEarly)));
try
    exportapp(app.Fig, fullfile(o.dir, 'T36_plot_only.png'));
catch e
    fprintf('  (screenshot: %s)\n', e.message);
end

% a second openPlot finds this window: no second copy
app2 = FCXD_SVv1.openPlot('simulate', 'quiet');
nApps = 0;
figs = findall(groot, 'Type', 'figure');
for k = 1:numel(figs), if ~isempty(getappdata(figs(k), 'FCXD_SVv1')), nApps = nApps + 1; end, end
chk('T36 openPlot again: the same app, still one FCXD window', app2 == app && nApps == 1, sprintf('%d window(s)', nApps));
chk('T36 findOpen keeps test and real apps apart: no real app is found here, the test app is', ...
    isempty(FCXD_SVv1.findOpen(false)) && FCXD_SVv1.findOpen(true) == app, '');

% a click on Run: Plot stays and "Start the rig?" is asked (the self-test answers by calling onRigAnswer)
app.U.midTabs.SelectedTab = app.U.liveTab; app.onMidTab(); drawnow;
chk('T36 a click on Run in Plot only: Plot stays shown, the question is open, Run remembered', ...
    app.U.midTabs.SelectedTab == app.U.plotTab && app.RigAsking && isequal(app.RigAskWant, app.U.liveTab), ...
    sprintf('tab %s, asking %d', app.U.midTabs.SelectedTab.Title, app.RigAsking));
app.onRigAnswer('Stay on Plot'); drawnow;
chk('T36 Stay on Plot: Plot shown, still Plot only, nothing built or started', ...
    app.U.midTabs.SelectedTab == app.U.plotTab && app.PlotOnly && isempty(app.H.ard) && ~app.RigAsking && ...
    isempty(app.U.liveTab.Children), '');

% a click on Design, then Start the rig: the usual start-up once, banner gone, Design shown, Plot kept as it was
plotObj = app.Plot; host = app.U.plotHost;
app.U.midTabs.SelectedTab = app.U.midTabs.Children(1); app.onMidTab(); drawnow;
chk('T36 a click on Design asks too', app.RigAsking && strcmp(app.RigAskWant.Title, 'Design'), '');
t0 = tic;
app.onRigAnswer('Start the rig'); drawnow;
fprintf('  (Start the rig took %.1f s)\n', toc(t0));
chk('T36 Start the rig: Plot only ends; Session, Design, Run and Rig are built; the log box has the early lines', ...
    ~app.PlotOnly && isfield(app.U, 'leftCol') && isvalid(app.U.leftCol) && ~isempty(app.U.liveTab.Children) && ...
    isvalid(app.U.rightCol) && isfield(app.U, 'log') && any(contains(app.U.log.Value, 'Plot only')) && isempty(app.LogEarly), '');
chk('T36 ... the video jobs timer and Re-track run, the setup check ran, the simulated control Arduino is connected', ...
    ~isempty(app.JobTimer) && strcmp(app.JobTimer.Running, 'on') && ~isempty(app.Retrack) && ...
    ~isempty(app.Req) && ~isempty(app.H.ard), sprintf('Req %d', numel(app.Req)));
chk('T36 ... the Plot-only banner is gone and Design is shown', ...
    ~strcmp(app.U.banner.Text, 'Plot only: the rig is not started (no Arduinos, speaker, or camera)') && ...
    strcmp(app.U.midTabs.SelectedTab.Title, 'Design'), app.U.midTabs.SelectedTab.Title);
cw = app.U.mainGrid.ColumnWidth;
chk('T36 ... with the Session and Rig columns back (not Plot''s folded layout)', ...
    ~isequal(cw{1}, 0) && ~isequal(cw{5}, 0) && strcmp(app.U.leftCol.Visible, 'on'), ...
    sprintf('columns %s', strjoin(cellfun(@num2str, cw, 'UniformOutput', false), ' | ')));
chk('T36 ... Plot is kept as it was: the same add-on, its panel moved into the new Plot tab', ...
    app.Plot == plotObj && isvalid(host) && host == app.U.plotHost && ...
    isequal(ancestor(host, 'uitab'), app.U.plotTab) && numel(app.U.midTabs.Children) == 3, '');
try
    exportapp(app.Fig, fullfile(o.dir, 'T36_after_start_the_rig.png'));
catch e
    fprintf('  (screenshot: %s)\n', e.message);
end
app.U.midTabs.SelectedTab = app.U.liveTab; app.onMidTab(); drawnow;
chk('T36 after that, Run opens with no question', app.U.midTabs.SelectedTab == app.U.liveTab && ~app.RigAsking, '');
app.U.midTabs.SelectedTab = app.U.plotTab; app.onMidTab(); drawnow;
chk('T36 and Plot still works (shown again, status line back to the rig and video jobs)', ...
    app.U.midTabs.SelectedTab == app.U.plotTab && startsWith(app.U.plotStatus.Text, 'Rig idle'), app.U.plotStatus.Text);

% Run clicked first (not Design): after Start the rig it is Run that shows, with its columns. A second app for this.
clear cl; closeIt(app);
app = FCXD_SVv1.openPlot('simulate', 'quiet');
cl = onCleanup(@() closeIt(app));
app.U.midTabs.SelectedTab = app.U.liveTab; app.onMidTab(); drawnow;
app.onRigAnswer('Start the rig'); drawnow;
cw = app.U.mainGrid.ColumnWidth;
chk('T36 Run clicked, then Start the rig: Run is shown, with the Session and Rig columns', ...
    app.U.midTabs.SelectedTab == app.U.liveTab && ~isequal(cw{1}, 0) && ~isequal(cw{5}, 0), ...
    app.U.midTabs.SelectedTab.Title);

% openPlot on an app that is already running normally: its Plot tab, no Plot only
app.U.midTabs.SelectedTab = app.U.liveTab; app.onMidTab();
app3 = FCXD_SVv1.openPlot('simulate', 'quiet');
chk('T36 openPlot on an open, rig-started app: the same app on Plot, not Plot only', ...
    app3 == app && app.U.midTabs.SelectedTab == app.U.plotTab && ~app.PlotOnly, '');
clear cl; closeIt(app);
% SV, December 7, 2026: I changed
% nm = fcxdTimers();
% to this (only the timers that were not there when T36 started):
nm = fcxdTimers(base);
%
chk('T36 closing it leaves no FCXD_SVv1 timer behind', isempty(nm), strjoin(nm, ', '));

% a normal start is unchanged: rig started, no Plot-only banner, not on Plot
appN = FCXD_SVv1('simulate', 'quiet');
clN = onCleanup(@() closeIt(appN));
chk('T36 FCXD_SVv1 started the usual way: not Plot only, everything built, rig started, not on Plot', ...
    ~appN.PlotOnly && ~isempty(appN.Req) && ~isempty(appN.H.ard) && ~isempty(appN.JobTimer) && ...
    isfield(appN.U, 'log') && appN.U.midTabs.SelectedTab ~= appN.U.plotTab, '');
clear clN; closeIt(appN);
end

% SV, December 7, 2026: I changed
% function nm = fcxdTimers()
% to this (base = the timers there when T36 started, left by earlier groups; they are not counted):
function nm = fcxdTimers(base)
if nargin < 1, base = []; end
%
% names of the timers that belong to FCXD_SVv1 (its timers are named "FCXD_SVv1 ..."), as a cell of char
nm = {};
tm = timerfindall();
for k = 1:numel(tm)
    % SV, December 7, 2026: I changed
    % if startsWith(tm(k).Name, 'FCXD_SVv1'), nm{end + 1} = tm(k).Name; end %#ok<AGROW>
    % to this:
    isOld = false;
    for b = 1:numel(base)
        if base(b) == tm(k), isOld = true; break; end
    end
    if ~isOld && startsWith(tm(k).Name, 'FCXD_SVv1'), nm{end + 1} = tm(k).Name; end %#ok<AGROW>
    %
end
end

function closeIt(a)
try
    if isvalid(a), a.shutdown(); if isvalid(a.Fig), delete(a.Fig); end, end
catch
end
end

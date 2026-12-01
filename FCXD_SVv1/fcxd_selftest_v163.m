function fcxd_selftest_v163(o, chk)
%FCXD_SELFTEST_V163  T24 of fcxd_selftest: resizable panels (v1.6.3, Sam 2026-11-13: "it would be great if
%   the panels could be resized manually").
%   Four drag bars (left column | tabs, tabs | right column, Session / Rig, Run / Video jobs). Checked with the
%   window point set the way a real mouse sets it: which bar a point is on, press-drag-release resizes and
%   keeps sizes inside limits, the window's own mouse callbacks (Plot tab, Tracking setup) are borrowed only
%   during the drag and given back, double-click size = default, the Plot tab still folds the side columns.
%   A real mouse on a real screen can't be used here (wd2la's screen is locked): that is the rig check.
%
% SV, November 13, 2026: I added this file.
fprintf('\n--- T24: resizable panels (v1.6.3) ---\n');
if ~o.ui, fprintf('  (skipped: needs ''ui'')\n'); return; end
app = FCXD_SVv1('simulate', 'quiet');
app.Fig.WindowState = 'normal'; app.Fig.Position = [1 41 1920 1009];
drawnow;
app.P.layout = FCXD_SVv1.layoutDefaults(); app.applyLayout(); drawnow;
g = app.U.mainGrid;
% SV, November 20, 2026: I changed
% chk('T24 four drag bars; the main grid is left | bar | tabs | bar | right (390 / 8 / 1x / 8 / 500)', ...
%     numel(app.U.dividers) == 4 && isequal(g.ColumnWidth, {390, 8, '1x', 8, 500}) && ...
%     app.U.midTabs.Layout.Column == 3 && app.U.rightCol.Layout.Column == 5 && app.U.rigPanel.Layout.Row == 3, '');
% to this:  (v1.7.1, on purpose: a fifth bar, above Re-track (Sam: "can i enlarge the retrack window"); T32 tests it)
chk('T24 five drag bars; the main grid is left | bar | tabs | bar | right (390 / 8 / 1x / 8 / 500)', ...
    numel(app.U.dividers) == 5 && isequal(g.ColumnWidth, {390, 8, '1x', 8, 500}) && ...
    app.U.midTabs.Layout.Column == 3 && app.U.rightCol.Layout.Column == 5 && app.U.rigPanel.Layout.Row == 3, '');
%
% where each bar is, in window px from the bottom left (the way the mouse reports it)
fp = app.Fig.Position; W = fp(3); H = fp(4);
bh = app.U.outer.RowHeight{1}; if ~isnumeric(bh), bh = 0; end
top = H - bh - g.Padding(4); s = g.ColumnSpacing; ymid = (top + g.Padding(2)) / 2;
xl = g.Padding(1) + 390 + s + 4; xr = W - g.Padding(3) - 500 - s - 4;
ys = top - app.U.leftCol.RowHeight{1} - app.U.leftCol.RowSpacing - 4;
yr = top - app.U.rightCol.RowHeight{1} - app.U.rightCol.RowSpacing - 4;
at = @(x, y) app.dividerAt([x y], struct());
chk('T24 the window point finds the right bar (and none in the middle of a panel)', ...
    strcmp(at(xl, ymid), 'left') && strcmp(at(xr, ymid), 'right') && strcmp(at(100, ys), 'session') && ...
    strcmp(at(W - 200, yr), 'run') && isempty(at(W / 2, ymid)) && isempty(at(100, ymid)), ...
    sprintf('%s %s %s %s', at(xl, ymid), at(xr, ymid), at(100, ys), at(W - 200, yr)));
% press-drag-release on the left bar, with other mouse callbacks in place (they must come back)
f0 = @(~, ~) 1; app.Fig.WindowButtonMotionFcn = f0; app.Fig.WindowButtonUpFcn = f0;
app.Fig.CurrentPoint = [xl ymid];
app.dividerPress(struct('HitObject', app.U.divL));
borrowed = ~isempty(app.Drag) && ~isequal(app.Fig.WindowButtonMotionFcn, f0);
app.Fig.CurrentPoint = [xl + 60 ymid]; app.dividerMove();
wMid = g.ColumnWidth{1};
app.Fig.CurrentPoint = [xl + 90 ymid]; app.dividerMove(); app.dividerUp();
chk('T24 left bar: press-drag-release widens the left column; the window''s own mouse callbacks come back', ...
    borrowed && wMid == 450 && g.ColumnWidth{1} == 480 && app.P.layout.left == 480 && isempty(app.Drag) && ...
    isequal(app.Fig.WindowButtonMotionFcn, f0) && isequal(app.Fig.WindowButtonUpFcn, f0), sprintf('%g, %g', wMid, g.ColumnWidth{1}));
app.Fig.WindowButtonMotionFcn = ''; app.Fig.WindowButtonUpFcn = '';
% limits: nothing collapses
app.setLayout('left', 50); a = app.P.layout.left;
app.setLayout('right', 5000); b = app.P.layout.right;
chk('T24 limits: left >= 300 px; right can''t squeeze the tabs below 600 px', a == 300 && ...
    b <= W - 300 - 600, sprintf('left %d, right %d', a, b));
app.resetLayout('left'); app.resetLayout('right');
% Session / Rig and Run / Video jobs bars
S0 = app.U.leftCol.RowHeight{1};
app.Fig.CurrentPoint = [100 ys]; app.dividerPress(struct('HitObject', app.U.divS));
app.Fig.CurrentPoint = [100 ys - 50]; app.dividerMove(); app.dividerUp();
S1 = app.U.leftCol.RowHeight{1};
app.fitStimTabs();                       % a tab change must not undo a dragged height
S2 = app.U.leftCol.RowHeight{1};
R0 = app.U.rightCol.RowHeight{1};
app.Fig.CurrentPoint = [W - 200 yr]; app.dividerPress(struct('HitObject', app.U.divRun));
app.Fig.CurrentPoint = [W - 200 yr + 40]; app.dividerMove(); app.dividerUp();
R1 = app.U.rightCol.RowHeight{1};
chk('T24 Session / Rig and Run / Video jobs bars: dragging down 50 px = 50 px taller, up 40 = 40 shorter; kept', ...
    S1 == S0 + 50 && S2 == S1 && R1 == R0 - 40 && strcmp(app.U.sessionPanel.Scrollable, 'on'), ...
    sprintf('session %g -> %g, run %g -> %g', S0, S1, R0, R1));
app.resetLayout('session'); app.resetLayout('run');
% SV, November 21, 2026: I changed
% chk('T24 default sizes back (double-click on a bar): Session as tall as its content again, Run 290', ...
%     isnan(app.P.layout.session) && app.U.leftCol.RowHeight{1} == S0 && app.U.rightCol.RowHeight{1} == 290, '');
% to this:  (v1.7.3, on purpose: Run's default is 190 now, Sam: "you can make the run dialogue box smaller")
chk('T24 default sizes back (double-click on a bar): Session as tall as its content again, Run at its default', ...
    isnan(app.P.layout.session) && app.U.leftCol.RowHeight{1} == S0 && ...
    app.U.rightCol.RowHeight{1} == FCXD_SVv1.layoutDefaults().run, sprintf('run %g', app.U.rightCol.RowHeight{1}));
%
% the Plot tab still folds the side columns, and the dragged widths come back after it
app.setLayout('left', 420);
% SV, November 20, 2026: I changed
% app.U.midTabs.SelectedTab = app.U.plotTab; app.onMidTab(); drawnow;
% cPlot = g.ColumnWidth; noBar = isempty(app.dividerAt([xl ymid], struct()));
% app.U.midTabs.SelectedTab = app.U.midTabs.Children(1); app.onMidTab();
% chk('T24 Plot tab folds both side columns (no bars there); back on Design the dragged width returns', ...
%     isequal(cPlot, {0, 0, '1x', 0, 0}) && noBar && g.ColumnWidth{1} == 420, '');
% to this:
% (v1.7.0: the Plot tab exists only with the FCXD_Plot_SVv1 add-on; T31 runs this fold check with it installed)
if isfield(app.U, 'plotTab')
    app.U.midTabs.SelectedTab = app.U.plotTab; app.onMidTab(); drawnow;
    cPlot = g.ColumnWidth; noBar = isempty(app.dividerAt([xl ymid], struct()));
    app.U.midTabs.SelectedTab = app.U.midTabs.Children(1); app.onMidTab();
    chk('T24 Plot tab folds both side columns (no bars there); back on Design the dragged width returns', ...
        isequal(cPlot, {0, 0, '1x', 0, 0}) && noBar && g.ColumnWidth{1} == 420, '');
else
    fprintf('  (T24 Plot-tab fold check skipped: no Plot add-on here; T31 covers it)\n');
end
%
app.resetLayout('left');
% while Tracking setup owns the mouse callbacks, a drag borrows and returns them too
app.showTrackingSetup(true);
mv = app.Fig.WindowButtonMotionFcn;
app.Fig.CurrentPoint = [xl ymid]; app.dividerPress(struct('HitObject', app.U.divL));
app.Fig.CurrentPoint = [xl + 20 ymid]; app.dividerMove(); app.dividerUp();
same = isequal(func2str(app.Fig.WindowButtonMotionFcn), func2str(mv));
app.showTrackingSetup(false); app.resetLayout('left');
chk('T24 with Tracking setup open: the drag works and its mouse handling comes back', same && isempty(app.PointerErr), '');
app.setEditing(false); enRec = strcmp(app.U.divL.Enable, 'on') && strcmp(app.U.divRun.Enable, 'on'); app.setEditing(true);
chk('T24 the bars stay usable while recording (not greyed)', enRec, '');
exportapp(app.Fig, fullfile(o.dir, 'v163_dividers.png'));
delete(app.Fig);
end

function fcxd_selftest_v178_idle(o, chk) %#ok<INUSL>
% SV, December 8, 2026: I added this file (v1.7.8, T41).
% The two 2-s timers cost ~24% of one core with FCXD sitting idle (measured 2026-12-07), mostly redrawing the Video jobs
% list and the Re-track list when nothing had changed. Sam OK'd making them cheap when idle, but "i like that it
% constantly reads the CPU". So: both lists draw only when what they show changed; the CPU meter reads every tick.
% Measured after the change (scratch timer_cost_v178): 4.6-5.7% of one core with the timers on, 0.7% off.
fprintf('\n--- T41: v1.7.8 idle timers draw only what changed ---\n');
app = FCXD_SVv1('simulate', 'quiet');
cl = onCleanup(@() closeIt(app));
stop(app.JobTimer); stop(app.Retrack.Timer);   % this test calls the ticks itself
% Video jobs
app.updateJobs(); drawnow;
mark = {'T41 marker', 'x', '0', 'drawn by the test'};
app.U.jobTable.Data = mark;
app.updateJobs(); drawnow;
skipped = isequal(app.U.jobTable.Data, mark);
app.JobsShown = {};                       % as if a job had changed
app.updateJobs(); drawnow;
redrawn = ~isequal(app.U.jobTable.Data, mark);
chk('T41 Video jobs: an unchanged list is not redrawn; a changed one is', skipped && redrawn, '');
app.U.cpuText.Text = 'T41';
app.updateJobs(); drawnow;
chk('T41 the CPU meter still reads every tick (Sam: "i like that it constantly reads the CPU")', ...
    ~strcmp(app.U.cpuText.Text, 'T41'), app.U.cpuText.Text);
% Re-track
Rt = app.Retrack;
Rt.show(); drawnow;
Rt.U.tbl.Data = {'T41 marker', 'x'};
Rt.show(); drawnow;
skipR = isequal(Rt.U.tbl.Data, {'T41 marker', 'x'});
Rt.ShowSig = {};
Rt.show(); drawnow;
chk('T41 Re-track: an unchanged list is not redrawn; a changed one is', skipR && ~isequal(Rt.U.tbl.Data, {'T41 marker', 'x'}), '');
% how long a tick takes now (reported, not checked: the time depends on the PC's load)
t = zeros(1, 20);
for k = 1:20, t0 = tic; app.updateJobs(); Rt.tick(); drawnow; t(k) = 1000 * toc(t0); end
fprintf('  (Video jobs + Re-track tick, %d jobs: median %.1f ms; 2026-12-07 before the change: ~100-140 + ~65 ms)\n', ...
    numel(app.Jobs), median(t));
start(app.JobTimer); app.Retrack.startTimer();
clear cl
end

function closeIt(a)
try
    if isvalid(a), a.shutdown(); if isvalid(a.Fig), delete(a.Fig); end, end
catch
end
end

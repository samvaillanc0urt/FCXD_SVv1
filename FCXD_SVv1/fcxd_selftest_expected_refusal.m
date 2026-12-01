function fcxd_selftest_expected_refusal()
%FCXD_SELFTEST_EXPECTED_REFUSAL  The Launch just refused was the test itself (T15, T26): not a reason to stop the run.
%   fcxd_selftest stops after a group whose Launch was refused and whose checks failed. A test that refuses a Launch
%   on purpose calls this right after, so its refusal never counts.
%
% SV, November 21, 2026: I added this file (v1.7.4 self-test speed-ups).
rf = getappdata(groot, 'FCXD_SVv1_refusals');
if isempty(rf), return; end
rf{end}.expected = true;
setappdata(groot, 'FCXD_SVv1_refusals', rf);
end

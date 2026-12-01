function [mouse, group, day] = parse_id(id)
% FPLOT.PARSE_ID  Mouse, group and day from a session ID or session folder name.
%
%   [mouse, group, day] = fplot.parse_id('Fib.PMA_01_TrainD2_SV_Nov16')     -> 'Fib.PMA_01', '', 'TrainD2'
%   [mouse, group, day] = fplot.parse_id('PMA_03_tms_TrainD1_SV_Nov20')      -> 'PMA_03', 'tms', 'TrainD1'
%
% Subject_group_Day_Initials_MonDD, where the group part is optional. The same rule as read_session's own parseId
% (copied 2026-11-20 for the quick folder listing; read_session is left as it was tested). Unknown layout -> the
% whole name as the mouse, no group or day.
%
% SV, November 20, 2026: I added this file.

mouse = id; group = ''; day = '';
p = strsplit(id, '_');
iDay = find(~cellfun(@isempty, regexpi(p, '^(Hab|Train|Retr|Ext|Test)', 'once')), 1);
if isempty(iDay), return; end
day = p{iDay};
before = p(1:iDay - 1);
if ~isempty(before) && any(strcmpi(before{end}, {'sham', 'tms'}))
    group = lower(before{end});
    before(end) = [];
end
mouse = strjoin(before, '_');
% SV, November 29, 2026: I added (Sam's pick B: the converted HabD folders say Fib.PMA_1 ... 9, every other day
% Fib.PMA_01 ... 09, and the Mice panel listed 18; "Plot merges them". The mouse number at the end is written with at
% least two digits: Fib.PMA_1 -> Fib.PMA_01, Fib.PMA_007 -> Fib.PMA_07; Fib.PMA_10 and PMA_03 stay. No data renamed)
mouse = fplot.mouse_name(mouse);
%
end

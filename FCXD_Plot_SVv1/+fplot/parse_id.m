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
% SV, December 9, 2026: I changed
% iDay = find(~cellfun(@isempty, regexpi(p, '^(Hab|Train|Retr|Ext|Test)', 'once')), 1);
% if isempty(iDay), return; end
% to this (FCXD_Plot_SVv1.5.0, free day tags, core 1.7.8's fcxd_parse_id rule: an FCXD day anywhere wins, else the
% tag just before the initials and the date, e.g. Mouse_01_OFT_SV_Dec9 -> OFT. Then the old first-match rule, so an
% older name reads as it did. The old rule alone took "Habenula" in Habenula_01_TrainD1_SV_Dec9 for the day):
iDay = find(~cellfun(@isempty, regexpi(p, '^(Hab|Train|Retr|Test|Ext)(D|Day)?\d*(s\d+)?$', 'once')), 1);
if isempty(iDay), iDay = freeTag(p); end
if isempty(iDay), iDay = find(~cellfun(@isempty, regexpi(p, '^(Hab|Train|Retr|Ext|Test)', 'once')), 1); end
if isempty(iDay), return; end
%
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

% SV, December 9, 2026: I added (FCXD_Plot_SVv1.5.0, free day tags)
function i = freeTag(p)
% core's free-tag rule (fcxd_parse_id): at least 4 parts, the last a date (3 letters + 1-2 digits, Dec9), the one
% before it initials (1-4 letters), and the one before that the tag (letters and digits, starting with a letter,
% not sham or tms). The tag's place, or [] when the name doesn't end that way.
i = [];
n = numel(p);
if n < 4, return; end
isDate = ~isempty(regexp(p{n}, '^[A-Za-z]{3}\d{1,2}$', 'once'));
isInit = ~isempty(regexp(p{n - 1}, '^[A-Za-z]{1,4}$', 'once'));
isTag = ~isempty(regexp(p{n - 2}, '^[A-Za-z][A-Za-z0-9]*$', 'once')) && ~any(strcmpi(p{n - 2}, {'sham', 'tms'}));
if isDate && isInit && isTag, i = n - 2; end
end
%

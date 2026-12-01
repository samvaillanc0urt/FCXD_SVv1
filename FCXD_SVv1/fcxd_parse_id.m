function I = fcxd_parse_id(id)
%FCXD_PARSE_ID  Read subject / group / day / initials / date from an
%   experiment ID and build the session folder name (PMA repo layout):
%     <SUBJECT>_<group>_<Day>_<Initials>_<MonDD>     e.g. PVFP_01_tms_TrainD1_SV_Nov10
%     group (sham / tms) is optional:                e.g. Fib.PMA_1_HabD1_SV_Nov9
%   Day = HabD1-3, TrainD1-3 or Retr, optionally with s1/s2 (split day).
%   Folder: <root>\<group>_<Day>\<sessionName>\   (or <root>\<Day>\... without a group)
%
% SV, November 12, 2026: I changed
%   I fields: ok, subject, group, day, initials, date, condition, sessionName, message
%
% I = struct('ok', false, 'subject', '', 'group', '', 'day', '', 'initials', '', 'date', '', ...
%     'condition', '', 'sessionName', '', 'message', '');
% to this:
%   Test runs (Sam's convention): test1, test2, ... (any case) -> <root>\test_runs\test1\
%   (isTest true; no subject, group or day needed; never copied to Box).
%
%   I fields: ok, subject, group, day, initials, date, condition, sessionName, message, isTest

I = struct('ok', false, 'subject', '', 'group', '', 'day', '', 'initials', '', 'date', '', ...
    'condition', '', 'sessionName', '', 'message', '', 'isTest', false);
%
id = strtrim(char(id));
if isempty(id)
    I.message = 'Type the experiment ID.';
    return;
end
if any(ismember(id, '\/:*?"<>| '))
    I.message = 'No spaces or \ / : * ? " < > | in the ID.';
    return;
end
% SV, November 12, 2026: I added
if ~isempty(regexpi(id, '^test\d*$', 'once'))
    I.ok = true;
    I.isTest = true;
    I.subject = id;
    I.condition = 'test_runs';
    I.sessionName = id;
    I.message = 'Test run';
    return;
end
%
tok = strsplit(id, '_');
dayIdx = find(~cellfun(@isempty, regexpi(tok, '^(HabD\d+|TrainD\d+|Retr(D\d+)?)(s\d+)?$', 'once')), 1);
if isempty(dayIdx)
    I.message = 'No day found (HabD1-3, TrainD1-3, Retr).';
    return;
end
I.day = tok{dayIdx};
I.day(1) = upper(I.day(1));
grpIdx = find(~cellfun(@isempty, regexpi(tok(1:dayIdx-1), '^(sham|tms)$', 'once')), 1, 'last');
subjEnd = dayIdx - 1;
if ~isempty(grpIdx)
    I.group = lower(tok{grpIdx});
    subjEnd = grpIdx - 1;
end
if subjEnd < 1
    I.message = 'No subject before the day / group.';
    return;
end
I.subject = strjoin(tok(1:subjEnd), '_');
rest = tok(dayIdx+1:end);
if numel(rest) >= 1, I.initials = rest{1}; end
if numel(rest) >= 2, I.date = rest{2}; end
if isempty(I.group)
    I.condition = I.day;
    I.sessionName = strjoin([{I.subject, I.day}, rest], '_');
    I.message = 'No group (sham/tms) in the ID: saved under the day folder only.';
else
    I.condition = [I.group '_' I.day];
    I.sessionName = strjoin([{I.subject, I.group, I.day}, rest], '_');
end
if isempty(I.date)
    I.message = strtrim([I.message ' Add initials and date at the end, e.g. _SV_' datestr(now, 'mmmdd') '.']);
end
I.ok = true;
end

% SV, December 9, 2026: I changed
% function I = fcxd_parse_id(id)
% to this:  (v1.7.8: opt.idFolders = false is the ID-folder switch turned off, see below)
function I = fcxd_parse_id(id, opt)
if nargin < 2 || isempty(opt), opt = struct(); end
%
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
%   (SV, December 8, 2026: also test1_<any ID>, e.g. test1_SDIG_01_tms_TrainD1_SV_Dec8 ->
%   <root>\test_runs\test1_SDIG_01_tms_TrainD1_SV_Dec8\, Every poke, never copied to Box.)
%
%   I fields: ok, subject, group, day, initials, date, condition, sessionName, message, isTest

% SV, December 9, 2026: I changed
% I = struct('ok', false, 'subject', '', 'group', '', 'day', '', 'initials', '', 'date', '', ...
%     'condition', '', 'sessionName', '', 'message', '', 'isTest', false);
% to this:  (v1.7.8: + isFree, a Day tag that is not an FCXD day, e.g. OFT; see below)
I = struct('ok', false, 'subject', '', 'group', '', 'day', '', 'initials', '', 'date', '', ...
    'condition', '', 'sessionName', '', 'message', '', 'isTest', false, 'isFree', false);
%
%
id = strtrim(char(id));
if isempty(id)
    I.message = 'Type the experiment ID.';
    return;
end
% SV, December 9, 2026: I changed
% if any(ismember(id, '\/:*?"<>| '))
%     I.message = 'No spaces or \ / : * ? " < > | in the ID.';
%     return;
% end
% to this:  (v1.7.8: with the ID-folder switch off, spaces are allowed, as Windows allows them in names;
% Sam's own format still refuses them, because its parts are separated by _)
ownIds = isfield(opt, 'idFolders') && ~opt.idFolders;
if any(ismember(id, '\/:*?"<>|')) || (~ownIds && any(id == ' '))
    if ownIds
        I.message = 'No \ / : * ? " < > | in the ID.';
    else
        I.message = 'No spaces or \ / : * ? " < > | in the ID.';
    end
    return;
end
%
% SV, November 12, 2026: I added
% SV, December 8, 2026: I changed
% if ~isempty(regexpi(id, '^test\d*$', 'once'))
% to this (v1.7.7: test1_<the real ID> is a test run too. Sam, on the rig: "i usually like to just add these as a prefix
% so i donbt have to retype the experiment id later on". On 12-08 test1_SDIG_01_tms_TrainD1_SV_Dec8 ran Variable
% interval, was saved in the real tms_TrainD1 folder and copied to Box. Asked whether the prefix should also send the
% files to test_runs and skip the Box copy, he answered "good". So: Every poke, <root>\test_runs\<the whole ID>, no Box):
if ~isempty(regexpi(id, '^test\d*($|_)', 'once'))
%
    I.ok = true;
    I.isTest = true;
    I.subject = id;
    I.condition = 'test_runs';
    I.sessionName = id;
    I.message = 'Test run';
    return;
end
%
% SV, December 9, 2026: I added
% (v1.7.8, Sam 2026-12-09: "the experiment ID creating the folder structure makes a lot of sense to me but is not super
% intuitive to others. i would like to keep this format for me, but for others who want to use it, we could turn this
% option off so that they can set their own IDs however they want and create their folders however they want". With
% the switch off any ID is fine (only characters Windows refuses are still refused, above), nothing is read from it, and
% the session goes in a folder named by the ID inside Record to (his pick 2A, no answer in 5 min: each session in its own
% folder, so nothing overwrites an earlier one). Test runs still go to test_runs (handled above).
if isfield(opt, 'idFolders') && ~opt.idFolders
    I.ok = true;
    I.subject = id;
    I.condition = '';
    I.sessionName = id;
    I.message = 'Your own ID: saved in a folder with this name, inside Record to.';
    return;
end
%
tok = strsplit(id, '_');
dayIdx = find(~cellfun(@isempty, regexpi(tok, '^(HabD\d+|TrainD\d+|Retr(D\d+)?)(s\d+)?$', 'once')), 1);
% SV, December 9, 2026: I changed
% if isempty(dayIdx)
%     I.message = 'No day found (HabD1-3, TrainD1-3, Retr).';
%     return;
% end
% I.day = tok{dayIdx};
% I.day(1) = upper(I.day(1));
% to this:
% (v1.7.8, Sam 2026-12-09: "instead of 'trainD1' or 'HabD2' and stuff, i want to be able to set different day tags,
% like OFT or EZM or whatever i want and have that work". That morning an OFT was refused with "No day found" and had
% to be recorded as TrainD1. An FCXD day name still wins wherever it is. Otherwise the Day is found by its place:
% the token just before the initials and the date at the end, e.g. CrhCreGCaMP_01_OFT_ZA_Dec9 -> OFT. A free tag is
% letters and digits starting with a letter (no _, which separates the parts), and is kept as typed.
% I.isFree says so, so nothing FCXD-specific (reward schedule, Retrieval's pretend shocks) reads anything into it.)
I.isFree = false;
if isempty(dayIdx)
    n = numel(tok);
    isDate = n >= 4 && ~isempty(regexp(tok{n}, '^[A-Za-z]{3}\d{1,2}$', 'once'));
    isInit = n >= 4 && ~isempty(regexp(tok{n - 1}, '^[A-Za-z]{1,4}$', 'once'));
    isTag  = n >= 4 && ~isempty(regexp(tok{n - 2}, '^[A-Za-z][A-Za-z0-9]*$', 'once')) && ...
             isempty(regexpi(tok{n - 2}, '^(sham|tms)$', 'once'));
    if ~(isDate && isInit && isTag)
        dv = datevec(now);
        I.message = ['No day found. Put the day just before your initials and the date, e.g. ..._OFT_ZA_' ...
            datestr(now, 'mmm') sprintf('%d', dv(3)) ' (FCXD days: HabD1-3, TrainD1-3, Retr).'];
        return;
    end
    dayIdx = n - 2;
    I.day = tok{dayIdx};
    I.isFree = true;
else
    I.day = tok{dayIdx};
    I.day(1) = upper(I.day(1));
end
%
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

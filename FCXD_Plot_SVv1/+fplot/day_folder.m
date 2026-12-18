function [day, isFree] = day_folder(parent, name)
% FPLOT.DAY_FOLDER  Is <parent>\<name> one of an experiment's Day folders? Its day name if so, '' if not.
%
%   day = fplot.day_folder(root, 'tms_TrainD1')   -> 'TrainD1'   an FCXD day, from the name alone (as before 1.5.0)
%   day = fplot.day_folder(root, 'OFT')           -> 'OFT'       a free day tag, when a session inside carries it
%   day = fplot.day_folder(root, 'tms_EZM')       -> 'EZM'
%   day = fplot.day_folder(root, 'outdated')      -> ''          no session inside is named ..._outdated_XX_MonDD
%
% FCXD Day folders: [sham_|tms_]<Hab|Train|Retr|Test|Ext>..., the rule Plot always had (no listing needed). A free
% day tag (FCXD_SVv1 1.7.8) is letters and digits starting with a letter, with an optional sham_ or tms_ in front.
% Its folder counts only when at least one folder inside it is named with an Experiment ID whose day is that tag
% (fplot.parse_id), so outdated\, videos\ or Histology\ next to the Day folders are not taken for days. One folder
% listing per free-looking name; nothing is opened. isFree = the day is not an FCXD day (fplot.day_kind).
%
% SV, December 9, 2026: I added this file (FCXD_Plot_SVv1.5.0, free day tags such as OFT and EZM). It replaces the
% day-name pattern that load_experiment, data_stamp, fphot.find_blocks and fphot.tms_find each had.

day = ''; isFree = false;
% one token only: R2020b drops tokens inside optional groups (seen in FCXD_SVv1 v1.5.7, versionNum)
tok = regexpi(name, '^(?:(?:sham|tms)_)?((?:Hab|Train|Retr|Test|Ext)[A-Za-z]*\d*)$', 'tokens', 'once');
if ~isempty(tok)
    day = tok{1};
    isFree = isempty(fplot.day_kind(day));
    return;
end
tag = regexprep(name, '^(?i)(sham|tms)_', '');
if isempty(regexp(tag, '^[A-Za-z][A-Za-z0-9]*$', 'once')) || any(strcmpi(tag, {'sham', 'tms'})), return; end
sub = dir(fullfile(parent, name));
sub = sub([sub.isdir] & ~startsWith({sub.name}, {'.', '_'}));
for j = 1:numel(sub)
    [~, ~, d] = fplot.parse_id(sub(j).name);
    if strcmpi(d, tag)
        day = tag;
        isFree = true;
        return;
    end
end
end

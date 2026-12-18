function k = day_kind(day)
% FPLOT.DAY_KIND  Which FCXD day a day name is: 'hab', 'train', 'retr', 'test' or 'ext', or '' for a free day tag.
%
%   fplot.day_kind('TrainD2')     -> 'train'
%   fplot.day_kind('tms_HabD1')   -> 'hab'      (a sham_ or tms_ group in front is ignored)
%   fplot.day_kind('Retr')        -> 'retr'
%   fplot.day_kind('OFT')         -> ''         a free day tag (FCXD_SVv1 1.7.8: any tag the user types)
%   fplot.day_kind('RetrOFT')     -> ''         free too: core reads nothing FCXD-specific into a free tag
%
% An FCXD day is Hab, Train, Retr, Test or Ext, then D, Day or nothing, then a number or nothing, then s<n> or
% nothing (core's fcxd_parse_id: HabD1, TrainD3, Retr, RetrD1, TrainD1s2; Test and Ext from PMA_Dataset_Layout.md).
% Used where Plot treats FCXD days specially: the Train bolt, the day order, the Retrieval pretend shocks.
%
% SV, December 9, 2026: I added this file (FCXD_Plot_SVv1.5.0, free day tags such as OFT and EZM).

k = '';
if isempty(day), return; end
day = regexprep(char(day), '^(?i)(sham|tms)_', '');
tok = regexpi(day, '^(Hab|Train|Retr|Test|Ext)(?:D|Day)?\d*(?:s\d+)?$', 'tokens', 'once');
if ~isempty(tok), k = lower(tok{1}); end
end

function R = read_block(folder)
% FPHOT.READ_BLOCK  Read one TDT recording: the signal, isosbestic and second-colour streams, and the epocs.
%
%   R = fphot.read_block(folder)
%
% Stores as in Sam's PMA_photometry_complete_SVv1: the isosbestic is x405A or x415A, whichever the block has
% (resolveIsosbesticStore); the signal is the 465 store (x465A); a 560 store, if any, is the second colour. Nothing
% is written.
%
% R fields
%   folder, stores (.sig .iso .sig2; sig2 '' = single colour), fsRaw (Hz), duration (s)
%   sig, iso, sig2   raw streams (single, 1 x n; sig2 [] when single colour), all cut to the shortest
%   epocs            TDTbin2mat's epocs (onset, offset, data per store)
%
% SV, December 2, 2026: I added this file (FCXD_Plot_SVv1.1.0, the Photometry view).

if isempty(fphot.sdk())
    error('fphot:sdk', '%s', ['The TDT MATLAB SDK (TDTbin2mat) was not found. It comes with FCXD_SVv1 ' ...
        '(third_party\TDTMatlabSDK). Open Plot from FCXD_SVv1, or put the SDK on the path.']);
end
folder = char(folder);
[~, data] = evalc('TDTbin2mat(folder, ''TYPE'', {''epocs'', ''streams''}, ''VERBOSE'', 0)');   % (it prints even with VERBOSE 0)
if ~isfield(data, 'streams') || isempty(data.streams)
    error('fphot:block', 'No streams in %s', folder);
end
st = fieldnames(data.streams);
iso = first(st, '^x(405|415)[A-Z]?$');
sig = first(st, '^x465[A-Z]?$');
sig2 = first(st, '^x560[A-Z]?$');
if isempty(iso) || isempty(sig)
    error('fphot:block', 'Needs a 465 and a 405 or 415 stream; %s has %s', folder, strjoin(st, ', '));
end
R = struct();
R.folder = char(folder);
R.stores = struct('sig', sig, 'iso', iso, 'sig2', sig2);
R.fsRaw = double(data.streams.(sig).fs);
n = min(numel(data.streams.(sig).data), numel(data.streams.(iso).data));
if ~isempty(sig2), n = min(n, numel(data.streams.(sig2).data)); end
R.sig = single(data.streams.(sig).data(1:n));
R.iso = single(data.streams.(iso).data(1:n));
R.sig2 = [];
if ~isempty(sig2), R.sig2 = single(data.streams.(sig2).data(1:n)); end
R.sig = R.sig(:).'; R.iso = R.iso(:).'; R.sig2 = R.sig2(:).';
R.duration = n / R.fsRaw;
R.epocs = struct();
if isfield(data, 'epocs') && isstruct(data.epocs), R.epocs = data.epocs; end
end

function s = first(names, re)
s = '';
k = find(~cellfun(@isempty, regexp(names, re, 'once')), 1);
if ~isempty(k), s = names{k}; end
end

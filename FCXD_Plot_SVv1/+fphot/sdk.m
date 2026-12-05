function where = sdk()
% FPHOT.SDK  Make sure the TDT MATLAB SDK (TDTbin2mat) is on the path, and say where it is.
%
%   where = fphot.sdk()      '' = not found (the Photometry view then says so)
%
% FCXD_SVv1 ships the SDK in its third_party folder and puts it on the path when it starts
% (fcxd_add_analysis_paths), so inside the core it is already there. Run on its own, the add-on looks for the core:
% on the path, installed as a MATLAB app, or beside this add-on's folder (dev). Added at the END of the path, as the
% core does, so the SDK's own rms.m doesn't hide MATLAB's rms.
%
% SV, December 2, 2026: I added this file (FCXD_Plot_SVv1.1.0, the Photometry view).

where = '';
if exist('TDTbin2mat', 'file') == 2
    where = fileparts(which('TDTbin2mat'));
    return;
end
cand = {};
core = which('FCXD_SVv1');
if ~isempty(core), cand{end + 1} = fullfile(fileparts(core), 'third_party', 'TDTMatlabSDK'); end
cand{end + 1} = fullfile(getenv('APPDATA'), 'MathWorks', 'MATLAB Add-Ons', 'Apps', 'FCXD_SVv1', 'third_party', ...
    'TDTMatlabSDK');
here = fileparts(fileparts(mfilename('fullpath')));               % the add-on's folder
cand{end + 1} = fullfile(fileparts(here), 'FCXD_SVv1', 'third_party', 'TDTMatlabSDK');
for i = 1:numel(cand)
    if isfile(fullfile(cand{i}, 'TDTbin2mat.m'))
        addpath(cand{i}, '-end');
        where = cand{i};
        return;
    end
end
end

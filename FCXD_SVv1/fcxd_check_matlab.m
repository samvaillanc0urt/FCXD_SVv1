function ok = fcxd_check_matlab(showDialog)
%FCXD_CHECK_MATLAB  FCXD_SVv1 needs MATLAB R2020b or newer (tested on R2020b and R2026a).
%   ok = fcxd_check_matlab        true/false, and a plain-language window if it's too old
%   ok = fcxd_check_matlab(false) only true/false
%   Written with old MATLAB syntax only, so it runs (and explains) even on very old releases.
if nargin < 1, showDialog = true; end
rel = version('-release');                          % e.g. '2019b'
yr = str2double(rel(1:4));
ok = yr > 2020 || (yr == 2020 && rel(5) >= 'b');
if ok || ~showDialog, return; end
msg = sprintf(['FCXD_SVv1 needs MATLAB R2020b or newer.\n' ...
    'This MATLAB is R%s.\n\n' ...
    'If this computer has a newer MATLAB, open that one instead.\n' ...
    'Otherwise install a newer MATLAB from mathworks.com with your university account.'], rel);
try
    a = questdlg(msg, 'FCXD_SVv1 can''t start', 'Get a newer MATLAB', 'Close', 'Close');
    if strcmp(a, 'Get a newer MATLAB')
        web('https://www.mathworks.com/downloads/', '-browser');
    end
catch
    fprintf(2, '%s\n', msg);
end
end

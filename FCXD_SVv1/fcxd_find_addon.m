function [found, where, why] = fcxd_find_addon(name, coreApi)
% FCXD_FIND_ADDON  Look for an installed FCXD_SVv1 add-on (v1.7.0: the Plot tab is the FCXD_Plot_SVv1 add-on).
%
%   [found, where, why] = fcxd_find_addon('FCXD_Plot_SVv1', 1)
%
% Order: (1) already on the path; (2) installed as a MATLAB app (matlab.apputil.getInstalledAppInfo; an
% installed app's folder is only on the path while that app runs, so it is added here); (3) dev only: the
% folder next to the core app folder (PMA_Software\<name>). found = false -> no Plot tab at all.
% why = one plain line when found but the API differs (the tab then shows that line instead of plots).
%
% SV, November 20, 2026: I added this file (v1.7.0; written by the FCXD_Plot_SVv1 thread). An installed core runs from
% Apps\FCXD_SVv1, so step 3 also finds an add-on installed next to it in Apps\FCXD_Plot_SVv1.

found = false; where = ''; why = '';
if exist(name, 'class') == 8
    found = true; where = fileparts(which(name));
else
    try
        apps = matlab.apputil.getInstalledAppInfo;
    catch
        apps = [];
    end
    for k = 1:numel(apps)
        if strcmpi(apps(k).name, name) && isfolder(apps(k).location)
            addpath(genpath(apps(k).location));
            found = exist(name, 'class') == 8;
            where = apps(k).location;
            break;
        end
    end
    if ~found
        sib = fullfile(fileparts(fileparts(mfilename('fullpath'))), name);
        if isfolder(sib) && isfile(fullfile(sib, [name '.m']))
            addpath(sib);
            found = exist(name, 'class') == 8;
            where = sib;
        end
    end
end
if found && nargin >= 2
    [ok, why] = feval([name '.compatible'], coreApi);
    if ok, why = ''; end
end
end

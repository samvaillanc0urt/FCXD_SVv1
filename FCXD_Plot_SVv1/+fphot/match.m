function M = match(B, E, maxMinutes)
% FPHOT.MATCH  Pair each TDT recording with its FCXD session.
%
%   M = fphot.match(B, E)              B = fphot.find_blocks(root), E = fplot.load_experiment(root, [], 'none')
%   M = fphot.match(B, E, maxMinutes)  default 15
%
% The rule of the first Photometry tab (fcxd_find_photometry, 2026-11-11, 30 of 30 right on the PVcre data): the
% same mouse (Synapse's Subject) and a start within maxMinutes of the session's camera start. A block inside a Day
% folder only goes to a session of that day; a block inside a session folder only to that session. Recordings under a
% minute are false starts (SDIG_02 and SDIG_04 on 2026-12-02 were 3.8 s and 13.1 s) and are not used. Two recordings
% for one session: the longer is used. Nothing is moved or written.
%
% M fields
%   bySession   containers.Map, session folder -> index into B
%   blocks      B
%   minutes     (1 x numel(B)) |recording start - camera start| in minutes (NaN = unknown)
%   notes       {n x 1} plain lines for Notes
%   found(d)    sessions with a recording, per day of E.days
%
% SV, December 2, 2026: I added this file (FCXD_Plot_SVv1.1.0, the Photometry view).

if nargin < 3 || isempty(maxMinutes), maxMinutes = 15; end
M = struct('bySession', containers.Map(), 'blocks', B, 'minutes', NaN(1, numel(B)), 'notes', {cell(0, 1)}, ...
    'found', zeros(1, numel(E.days)));
% every session of the listing: day, mouse, folder, camera start
S = struct('day', {}, 'mouse', {}, 'folder', {}, 'start', {});
for d = 1:numel(E.days)
    L = E.list{d};
    for i = 1:numel(L)
        if ~L(i).live, continue; end
        S(end + 1) = struct('day', E.days{d}, 'mouse', fplot.mouse_name(L(i).mouse), 'folder', L(i).folder, ...
            'start', cameraStart(L(i).folder)); %#ok<AGROW>
    end
end
for k = 1:numel(B)
    b = B(k);
    if isfinite(b.minutes) && b.minutes < 1
        M.notes{end + 1, 1} = sprintf('Photometry %s: a false start (%.0f s), not used', b.name, b.minutes * 60);
        continue;
    end
    c = find(strcmpi({S.mouse}, b.mouse));
    if ~isempty(b.session)
        c = c(strcmpi({S(c).folder}, b.session));
    elseif ~isempty(b.day)
        c = c(strcmpi({S(c).day}, b.day));
    end
    if isempty(c)
        where = '';
        if ~isempty(b.day), where = [' on ' b.day]; end
        M.notes{end + 1, 1} = sprintf('Photometry %s: no session of mouse %s%s, not used', b.name, b.subject, where);
        continue;
    end
    dt = abs(b.start - [S(c).start]) * 1440;
    if numel(c) > 1
        [m, j] = min(dt);
        if ~(m <= maxMinutes)
            M.notes{end + 1, 1} = sprintf(['Photometry %s: %d sessions of %s and none started within %d min, ' ...
                'not used'], b.name, numel(c), b.subject, maxMinutes);
            continue;
        end
        c = c(j); dt = dt(j);
    elseif dt > maxMinutes
        M.notes{end + 1, 1} = sprintf(['Photometry %s: started %.0f min from the session''s camera, used ' ...
            'because it is the only session of %s on that day. Check it'], b.name, dt, b.subject);
    end
    M.minutes(k) = dt;
    key = S(c).folder;
    if isKey(M.bySession, key)
        k0 = M.bySession(key);
        if B(k0).minutes >= b.minutes, keep = k0; other = k; else, keep = k; other = k0; end
        M.notes{end + 1, 1} = sprintf('Photometry %s: two recordings (%s, %s), using the longer, %s', ...
            shortName(key), B(k0).name, b.name, B(keep).name);
        M.bySession(key) = keep;
        M.minutes(other) = NaN;
    else
        M.bySession(key) = k;
    end
end
for d = 1:numel(E.days)
    L = E.list{d};
    if isempty(L), continue; end
    M.found(d) = sum(cellfun(@(f) isKey(M.bySession, f), {L([L.live]).folder}));
end
end

function t = cameraStart(folder)
% the camera start in the file names (camera_YYYY-MM-DD_HH-MM-SS): the QuickTrack file first (always there for a
% live session), then the session folder's own files (the video)
t = NaN;
L = [dir(fullfile(folder, 'quicktrack', '*camera_*')); dir(fullfile(folder, '*camera_*'))];
for i = 1:numel(L)
    tok = regexp(L(i).name, 'camera_(\d{4}-\d{2}-\d{2}_\d{2}-\d{2}-\d{2})', 'tokens', 'once');
    if ~isempty(tok), t = datenum(tok{1}, 'yyyy-mm-dd_HH-MM-SS'); return; end
end
end

function s = shortName(folder)
parts = strsplit(folder, {'\', '/'});
s = strjoin(parts(max(1, end - 1):end), '\');
end

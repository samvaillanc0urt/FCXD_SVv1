function R = qt_batch(inputs, varargin)
%QT_BATCH  Track many videos with QuickTrack, one after another at full speed.
%
%   R = qt_batch({'D:\a\x_preprocessed.mp4', 'D:\b\y_preprocessed.mp4'})
%   R = qt_batch('D:\data')                 % every *_preprocessed.mp4 under the folder
%   R = qt_batch('D:\data', 'Settings', 'C:\...\QuickTrack\settings\rig.json')
%
%   Options (anything else is passed on to fcxd_quick_track):
%     'Settings'  ''     .json saved by qt_tuner (same settings for every video)
%     'Pattern'   '*_preprocessed.mp4'  file pattern when a folder is given
%     'Skip'      false  skip videos that already have <video>_QuickTrack.csv
%     'Workers'   []     parallel pool size ([] = MATLAB default)
%     'Progress'  []     @(i, n, row) called after each video (qt_tuner uses it)
%
%   Each video uses all workers, so videos run one after another: that is
%   the fastest order. An error in one video is logged and the batch goes on.
%   R: table (file, status, pctFound, seconds, csv).
%
%   See also fcxd_quick_track, qt_tuner.

p = inputParser; p.KeepUnmatched = true;
p.addRequired('inputs');
p.addParameter('Settings', []);
p.addParameter('Pattern', '*_preprocessed.mp4');
p.addParameter('Skip', false);
p.addParameter('Workers', []);
p.addParameter('Progress', []);
p.parse(inputs, varargin{:});
o = p.Results;
pass = namedargs(p.Unmatched);

files = listVideos(inputs, o.Pattern);
n = numel(files);
R = table(files(:), repmat("queued", n, 1), NaN(n, 1), NaN(n, 1), strings(n, 1), ...
    'VariableNames', {'file', 'status', 'pctFound', 'seconds', 'csv'});
if n == 0, fprintf('qt_batch: no videos found.\n'); return; end
fprintf('qt_batch: %d videos\n', n);
if license('test', 'distrib_computing_toolbox')
    F = fcxd_quick_track('', 'Stage', 'functions');
    F.ensurePool(o.Workers);
end
tAll = tic;
for i = 1:n
    f = char(files(i));
    [d, nm] = fileparts(f);
    csv = fullfile(d, [nm '_QuickTrack.csv']);
    if o.Skip && isfile(csv)
        R.status(i) = "skipped (has csv)"; R.csv(i) = csv;
    elseif contains(lower(d), [filesep 'box' filesep]) && ~any(strcmpi(fieldnames(p.Unmatched), 'AllowBox'))
        R.status(i) = "skipped (Box folder)";
    else
        t = tic;
        try
            QT = fcxd_quick_track(f, 'Settings', o.Settings, pass{:});
            R.status(i) = "done"; R.pctFound(i) = QT.pctFound;
            if isfield(QT, 'csvFile'), R.csv(i) = QT.csvFile; end
        catch e
            R.status(i) = "error: " + string(e.message);
            fprintf(2, '  %s: %s\n', nm, e.message);
        end
        R.seconds(i) = toc(t);
    end
    fprintf('[%d/%d] %s  %s  %.0fs\n', i, n, nm, R.status(i), R.seconds(i));
    if ~isempty(o.Progress), o.Progress(i, n, R(i, :)); end
end
fprintf('qt_batch: %d done, %d skipped, %d errors in %.1f min\n', sum(R.status == "done"), ...
    sum(startsWith(R.status, "skipped")), sum(startsWith(R.status, "error")), toc(tAll) / 60);
end

function files = listVideos(inputs, pattern)
if ischar(inputs) || (isstring(inputs) && isscalar(inputs))
    inputs = cellstr(inputs);
end
files = strings(0, 1);
for k = 1:numel(inputs)
    s = char(inputs{k});
    if isfolder(s)
        L = dir(fullfile(s, '**', pattern));
        L = L(~[L.isdir]);
        files = [files; string(fullfile({L.folder}, {L.name}))']; %#ok<AGROW>
    elseif isfile(s)
        files(end+1, 1) = string(s); %#ok<AGROW>
    else
        warning('qt_batch: not found: %s', s);
    end
end
files = unique(files, 'stable');
end

function c = namedargs(s)
fn = fieldnames(s); c = cell(1, 2*numel(fn));
for i = 1:numel(fn), c{2*i-1} = fn{i}; c{2*i} = s.(fn{i}); end
end

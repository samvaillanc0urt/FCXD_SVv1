classdef FcxdCamera < handle
    %FCXDCAMERA  Point Grey camera, same settings as FCXD (F7 Mono8 1024x768
    %   Mode1, 50 fps, auto exposure/gain/shutter), recorded as UNCOMPRESSED
    %   grayscale AVI.
    %   Why uncompressed: it leaves the most margin. FCXD's Motion JPEG disk
    %   logging DOES keep up at 50 fps on this PC when writing to D: with
    %   nothing else loading it (tested 2026-11-09: 180 s, backlog 1-27
    %   frames, no catch-up). The Nov 9 frame loss (mice 4 and 5) came from
    %   recording into the Box folder while Box uploaded ~140 GB, plus a
    %   stuck MATLAB using a full CPU core, not from MJPEG itself.
    %   Uncompressed writing needs almost no CPU and stops instantly; the
    %   background job compresses the video afterwards.
    %   Frame times: while recording, frames also go to memory and a ~8 Hz
    %   timer takes them out with getdata, keeping each frame's time
    %   (FrameTimes, s after FirstFrameTime). The camera is set to 50 fps but
    %   really runs at ~49.973 fps (old FCXD sessions), so frame number / 50
    %   drifts ~0.7 s late over a session; the frame times fix that.
    %   Simulate = true writes synthetic frames at SimFps (49.973) instead.

    properties
        Simulate   = false
        Vid        = []
        Src        = []
        DefaultROI = []
        FrameRate  = 50
        AviPath    = ''
        Recording  = false
        StartTime  = []    % clock just before start(vid)
        FirstFrameTime = []% vid.InitialTriggerTime (clock of first frame)
        FrameTimes = zeros(0, 1) % s after FirstFrameTime, one per recorded frame
        TimesComplete = true     % false if a frame left memory without its time
        % live view in the app
        LiveImage  = []    % image object in the app's Live tab
        LiveTimer  = []    % ~8 Hz: newest frame -> LiveImage while recording
        IdleLive   = false % camera running (memory mode) just to show the Live tab
        LiveHold   = 0     % SV, December 9, 2026: I added (v1.7.8) how many holdLive holds are open; > 0 = the
                           % live timer is stopped so a photo or snapshot can have the frames to itself
        MaxBuffered = 250  % frames kept in memory for the live view (then flushed)
        % SV, November 12, 2026: I added
        % Crisp live view (Sam: "it needs to be crisp and live", "embed the video inside our
        % app gui"): full-resolution frames into a uiimage, which R2020b draws ~3.5x faster
        % than an image in axes (44 vs 13 frames/s at 1024x768 on wd2la). ROI outlines are
        % drawn into the picture. While ROIs are edited (FastHold) the old axes view is used.
        FastImage  = []    % uiimage in the Run tab (on top of the axes view)
        FastImage2 = []    % SV, November 13, 2026: I added (v1.6.4: second sharp view under FastImage)
        StopProgress = []  % SV, November 13, 2026: I added (v1.6.4: stop = f(written, acquired, sec, timeout) while stopRecording waits)
        SimUnwritten = 0   % SV, November 13, 2026: I added (v1.6.4, testing only: frames the simulated camera never writes)
        StopTimeout  = 120 % SV, November 13, 2026: I added (v1.6.4: stopRecording's wait for the last frames, s)
        FastHold   = false % true: show the axes view (ROI editing) instead
        Overlay    = []    % ROI outlines: .hw [H W], .idx linear pixel indices, .rgb N x 3 uint8
        SlowUntil  = 0     % datenum: show fewer frames until then (camera falling behind)
        Tick       = 0
        LastImg    = []
        %
        % SV, November 12, 2026: I added
        % (v1.5.9) the rig's crisp view jumped between the 4:3 picture and the same picture
        % stretched to fill the view, several times a second (bug report 2026-11-12). Frames are
        % now padded to the view's own shape and drawn with 'stretch': both give the same picture.
        FastBg     = [16 16 16] % padding colour (0-255), the Run tab background
        FastPad    = [0 0]      % rows above, columns left of the picture in the last frame sent
        %
        % SV, November 12, 2026: I added
        % (v1.5.11, Sam's pick C: "Empty box photo" gives feedback: a short white flash, then a
        % green tag in the top-left of the view until the next Launch)
        FlashUntil = 0          % datenum: frames until then are drawn faded to white
        Badge      = []         % RGB uint8 tag pasted into the top-left of the crisp view ([] = none)
        %
        % SV, November 13, 2026: I added
        % (v1.6.0 live tracking) hooks: every frame to the tracker, the track drawn into the view,
        % labels in the live bar's style (struct .rgb + .a alpha, from fcxd_overlay_pill)
        OnFrames   = []         % @(frames HxWx1xn uint8, t n x 1 s, frameNo n x 1, recording)
        Decorate   = []         % @(rgb) rgb: draws the track onto the crisp view
        % SV, November 13, 2026: I added  (v1.6.1)
        PopOpen    = false      % Pop out opened the toolbox preview window
        PopFig     = []         % simulation: the stand-in window
        UnderN     = 0          % frames shown in the sharp view (the view under it is refreshed every 10th)
        %
        % SV, November 16, 2026: I added
        % (v1.6.5, Sam: "you really have to do something about the ridiculous lag frame rate of the live camera while im
        % watching the experiment". Measured on wd2la (dev\live_view\view_bench.m): the tracker takes 4.9 ms per frame for
        % all 50 frames/s, and each picture 33 ms to build and hand to the view, so ~30 pictures/s asked ~1.2 s of work
        % per second: the ticks spread out, frames piled up and the tracker had to skip them (Fib.PMA_04: 10-20% of
        % frames not tracked even with no video job running). While recording the view now gets at most LivePicHz
        % pictures/s, evenly spaced; the ticks in between only take the frames out for the tracker)
        % SV, November 16, 2026: I changed
        % LivePicHz  = 12         % pictures/s in the live view while recording
        % to this:
        % (Sam accepted 12/s "reluctantly": "im not sure. was it using 12 before? if so, that was not good enough", then
        % "ok fine". The rate now adapts: up to LivePicHzMax while the tracker keeps up (each tick takes out few frames),
        % back down when frames pile up, never under LivePicHz. Raise either here if the view looks choppy on the rig)
        LivePicHz    = 12       % pictures/s in the live view while recording: never fewer
        LivePicHzMax = 25       % ... and never more (v1.6.4 showed ~22/s, v1.6.2 ~30/s)
        LiveHzNow    = 12       % the rate now (adapts between the two)
        LastDrainN   = 0        % frames the last tick took out of memory (2-3 when keeping up at 50 frames/s)
        %
        PicT       = uint64(0)  % tic of the last live picture while recording
        ShownRec   = 0          % live pictures shown during this recording
        RecT0      = uint64(0)  % tic at the start of this recording
        RecSec     = 0          % its length in s (set when it stops)
        %
        % SV, November 17, 2026: I added
        % (v1.6.7, lab-PC bug report "live view not smooth while recording": the rate was only in the log box and
        % was lost when MATLAB closed. What the live view did is now measured here and kept in a file, liveStats)
        PicSec     = zeros(0, 1)  % s after the recording start of each live picture shown
        TrkMs      = 0            % the tracker's time (ms) and frames, while recording
        TrkN       = 0
        ShowMs     = 0            % building + handing pictures to the view (ms), and pictures, while recording
        ShowN      = 0
        %
        Legend     = []         % struct .rgb .a: bottom-left label ([] = none)
        SimScene   = []         % testing only: struct .on, .empty -> fcxd_live_scene frames (dark mouse)
        IdleT0     = []         % tic when the idle live view started (Setup preview times)
        %
        % simulation
        SimTimer   = []
        SimWriter  = []
        SimT0      = []
        SimFrames  = 0
        SimImages  = []
        SimFailAfterSec = Inf   % testing only
        SimError   = ''
        SimFps     = 49.973     % simulated camera's TRUE rate (like the real one)
        % SV, November 12, 2026: I added
        SimTarget  = []         % testing only: [x y w h] camera px painted white (ROI check, T18)
        %
        % SV, December 10, 2026: I added
        % (v1.7.9, Sam 2026-12-10: "when i unplug the camera, the green indicator doesnt automatically change to red",
        % "if a live image is not coming through, it should probably be red". See liveSeen)
        OnLive      = []        % f(what): 'live' pictures arrive, 'dead' none for LiveDeadSec, 'off' live view stopped
        LiveDeadSec = 2
        LiveSeenT   = uint64(0) % tic of the last picture
        LiveMiss    = 0         % timer ticks in a row without one
        LiveOk      = []        % [] not known yet, true, false
        ReconnectSec = 10       % Reconnect keeps looking for the camera this long
        %
    end

    methods
        function obj = FcxdCamera(simulate)
            obj.Simulate = simulate;
        end

        function connect(obj)
            % SV, December 9, 2026: I added
            % (v1.7.8) a camera unplugged and plugged in again leaves a dead video object behind. While it sat
            % there, connect() returned at once and Preview could never bring the picture back.
            if ~isempty(obj.Vid) && ~isvalid(obj.Vid), obj.Vid = []; end
            %
            if obj.Simulate || ~isempty(obj.Vid), return; end
            % SV, November 17, 2026: I changed
            % obj.Vid = videoinput('pointgrey', 1, 'F7_Mono8_1024x768_Mode1');
            % to this:  (v1.6.7, Sam: "i have to quit matlab and start it up again and then the camera will be
            % recognized". The toolbox lists the cameras once per MATLAB session; imaqreset makes it look again
            % (MathWorks: it can "force the toolbox to search for new hardware"). Safe here: no camera object
            % exists yet, so nothing is previewing or recording)
            try
                obj.Vid = videoinput('pointgrey', 1, 'F7_Mono8_1024x768_Mode1');
            catch e
                try
                    imaqreset;
                catch
                    rethrow(e);
                end
                obj.Vid = videoinput('pointgrey', 1, 'F7_Mono8_1024x768_Mode1');
            end
            %
            obj.Src = getselectedsource(obj.Vid);
            obj.Vid.FramesPerTrigger = Inf;
            obj.Src.ExposureMode = 'Auto';
            obj.Src.FrameRate    = obj.FrameRate;
            obj.Src.GainMode     = 'Auto';
            obj.Src.ShutterMode  = 'Auto';
            obj.DefaultROI = obj.Vid.ROIPosition;
        end

        function tf = isConnected(obj)
            tf = obj.Simulate || (~isempty(obj.Vid) && isvalid(obj.Vid));
        end

        % SV, December 9, 2026: I added
        % (v1.7.8, Sam 2026-12-09: "when i unplug the camera and replug the camera with the app open, when i hit
        % preview i need it to reconnect") Is the camera really sending pictures? A camera unplugged and plugged
        % in again leaves a video object that still exists and still says it is running, but delivers nothing.
        % Cheap: it only waits for a frame when the live stream is supposed to be running.
        function tf = healthy(obj)
            tf = true;
            if obj.Simulate || obj.Recording, return; end
            if isempty(obj.Vid) || ~isvalid(obj.Vid), tf = false; return; end
            if ~obj.IdleLive, return; end
            if ~isrunning(obj.Vid), tf = false; return; end
            hold_ = obj.holdLive(); %#ok<NASGU>
            try flushdata(obj.Vid); catch, end
            tf = ~isempty(obj.peekIdle(1.5));
        end

        function preview(obj)
            if obj.Simulate
                figure('Name', 'Simulated camera'); imshow(obj.simFrame(1)); return;
            end
            obj.connect();
            preview(obj.Vid);
        end

        function attachLive(obj, himage)
            % Show the camera in the app (image object in the Live tab).
            obj.LiveImage = himage;
        end

        % SV, November 12, 2026: I added
        % SV, November 12, 2026: I changed
        % function attachFast(obj, uiimg)
        %     % the crisp full-resolution view (uiimage on top of the axes view)
        %     obj.FastImage = uiimg;
        % end
        % to this:
        % SV, November 13, 2026: I changed
        % function attachFast(obj, uiimg, bg)
        % to this:  (v1.6.4: uiimg2 = a second sharp view under it, see showFrame)
        function attachFast(obj, uiimg, bg, uiimg2)
        %
            % the crisp full-resolution view (uiimage on top of the axes view);
            % bg = padding colour (0-255), the background around the picture
            obj.FastImage = uiimg;
            if nargin > 2 && ~isempty(bg), obj.FastBg = double(bg(:)'); end
            if nargin > 3, obj.FastImage2 = uiimg2; end     % SV, November 13, 2026: I added (v1.6.4)
        end
        %

        % SV, November 13, 2026: I changed
        % function setOverlay(obj, polys, cols, hw)
        % to this:
        % (v1.6.1, Sam: ROIs while recording = thin outlines and small labels, no fills; names = the
        % labels, a small see-through pill in the ROI's colour above each outline)
        function setOverlay(obj, polys, cols, hw, names)
            if nargin < 5, names = {}; end
        %
            % ROI outlines drawn into the crisp view: polys = cell of N x 2 [x y] camera px,
            % cols = K x 3 (0-1), hw = [H W] of the camera frame. Empty polys = none.
            obj.Overlay = [];
            if isempty(polys), return; end
            idx = []; rgb = zeros(0, 3, 'uint8');
            for k = 1:numel(polys)
                p = double(polys{k});
                if size(p, 1) < 2, continue; end
                p = [p; p(1, :)]; %#ok<AGROW>
                xs = []; ys = [];
                for j = 1:size(p, 1) - 1
                    n = max(2, ceil(max(abs(p(j + 1, :) - p(j, :)))) + 1);
                    xs = [xs, linspace(p(j, 1), p(j + 1, 1), n)]; %#ok<AGROW>
                    ys = [ys, linspace(p(j, 2), p(j + 1, 2), n)]; %#ok<AGROW>
                end
                xx = round([xs, xs + 1, xs, xs + 1]); yy = round([ys, ys, ys + 1, ys + 1]);   % 2 px wide
                ok = xx >= 1 & xx <= hw(2) & yy >= 1 & yy <= hw(1);
                ii = unique(sub2ind(hw, yy(ok), xx(ok)));
                idx = [idx; ii(:)]; %#ok<AGROW>
                rgb = [rgb; repmat(uint8(round(cols(k, :) * 255)), numel(ii), 1)]; %#ok<AGROW>
            end
            % SV, November 13, 2026: I changed
            % obj.Overlay = struct('hw', hw, 'idx', idx, 'rgb', rgb);
            % to this:
            labels = struct('rgb', {}, 'a', {}, 'x', {}, 'y', {});
            for k = 1:min(numel(polys), numel(names))
                p = double(polys{k});
                if size(p, 1) < 2 || isempty(names{k}), continue; end
                try
                    [lr, la] = fcxd_overlay_pill(struct('text', upper(names{k}), ...
                        'color', round(cols(k, :) * 255), 'size', 8), 18);
                    x = round(min(p(:, 1))); y = round(min(p(:, 2))) - size(lr, 1) - 3;
                    if y < 1, y = round(min(p(:, 2))) + 3; x = x + 3; end          % no room above: inside
                    x = max(1, min(x, hw(2) - size(lr, 2))); y = max(1, min(y, hw(1) - size(lr, 1)));
                    labels(end + 1) = struct('rgb', lr, 'a', la, 'x', x, 'y', y); %#ok<AGROW>
                catch
                end
            end
            obj.Overlay = struct('hw', hw, 'idx', idx, 'rgb', rgb, 'labels', {labels});
            %
        end

        function toAxesView(obj)
            % hide the crisp view; its last frame goes into the axes view
            try
                if isempty(obj.FastImage) || ~isvalid(obj.FastImage), return; end
                if strcmp(obj.FastImage.Visible, 'on') && ~isempty(obj.LastImg)
                    hold0 = obj.FastHold;
                    obj.FastHold = true;
                    obj.showFrame(obj.LastImg);
                    obj.FastHold = hold0;
                end
                obj.FastImage.Visible = 'off';
                % SV, November 13, 2026: I added  (v1.6.4)
                if ~isempty(obj.FastImage2) && isvalid(obj.FastImage2), obj.FastImage2.Visible = 'off'; end
                %
            catch
            end
        end

        function popOut(obj)
            % MATLAB's own camera window (old FCXD's "Preview PG"): 50 fps, separate window
            % SV, November 13, 2026: I changed
            % if obj.Simulate
            %     figure('Name', 'Simulated camera'); imshow(obj.simFrame(1)); return;
            % end
            % obj.connect();
            % preview(obj.Vid);
            % to this:
            % (v1.6.1: Pop out also works while recording; PopOpen lets closePopOut shut it if the camera
            % falls behind)
            if obj.Simulate
                obj.PopFig = figure('Name', 'Simulated camera'); imshow(obj.simFrame(1));
                obj.PopOpen = true; return;
            end
            obj.connect();
            preview(obj.Vid);
            obj.PopOpen = true;
            %
        end

        % SV, November 13, 2026: I added
        function closed = closePopOut(obj)
            % shut the Pop out window (if Pop out opened it); true if it was open
            closed = false;
            if ~obj.PopOpen, return; end
            obj.PopOpen = false;
            try
                if obj.Simulate
                    if ~isempty(obj.PopFig) && isvalid(obj.PopFig), close(obj.PopFig); closed = true; end
                elseif ~isempty(obj.Vid) && isvalid(obj.Vid)
                    closepreview(obj.Vid); closed = true;
                end
            catch
            end
        end
        %
        %

        function inApp = previewIdle(obj)
            % Live picture while NOT recording (positioning the box).
            % Tries the app's Live tab first; falls back to the toolbox window.
            inApp = false;
            % SV, November 13, 2026: I added
            % (v1.6.1: never during a recording. The Preview button stayed active while recording, and this
            % stopped the camera (and with it the disk logging) and restarted it in memory: on the rig the
            % camera's count restarted 3.7 s before the end and ~6 s of video were not written)
            if obj.Recording, inApp = true; return; end
            %
            if obj.Simulate
                if ~isempty(obj.LiveImage) && isvalid(obj.LiveImage)
                    obj.showFrame(obj.simFrame(1));
                    inApp = true;
                end
                return;
            end
            obj.connect();
            if isempty(obj.LiveImage) || ~isvalid(obj.LiveImage)
                preview(obj.Vid);          % no app image: toolbox preview window
                return;
            end
            % NOT preview(vid, image): pushing 50 fps into an app window locks
            % MATLAB up (seen 2026-11-09). Run the camera into memory and show
            % ~8 frames/s from the live timer instead (frames flushed each tick).
            if obj.IdleLive, inApp = true; return; end
            if isrunning(obj.Vid), stop(obj.Vid); end
            obj.Vid.LoggingMode = 'memory';
            start(obj.Vid);
            obj.IdleLive = true;
            obj.startLiveTimer();
            inApp = true;
        end

        function stopIdle(obj)
            % SV, November 12, 2026: I changed
            % if ~obj.IdleLive, return; end
            % to this:
            if ~obj.IdleLive, return; end
            obj.toAxesView();     % last frame stays in the axes view (with the ROIs)
            %
            obj.stopLiveTimer();
            try
                if isrunning(obj.Vid), stop(obj.Vid); end
                flushdata(obj.Vid);
            catch
            end
            obj.IdleLive = false;
            % SV, December 10, 2026: I added  (v1.7.9: the Camera light goes grey, no live view is asked for)
            obj.LiveOk = [];
            if ~isempty(obj.OnLive), try obj.OnLive('off'); catch, end, end
            %
        end

        % SV, December 10, 2026: I added
        % (v1.7.9, Sam 2026-12-10: "if a live image is not coming through, it should probably be red") Called by the
        % live view's own timer on each tick (no timer of its own, so nothing runs while the live view is off).
        % got = a picture arrived since the last tick. OnLive is called only when the answer changes.
        function liveSeen(obj, got)
            if got
                obj.LiveSeenT = tic; obj.LiveMiss = 0;
                ok = true;
            else
                % 5 empty ticks in a row as well as the 2 s: when MATLAB itself was busy for 2 s, one tick can find
                % nothing (counts() may have just taken the frames out) although the camera is fine
                obj.LiveMiss = obj.LiveMiss + 1;
                if obj.LiveMiss < 5 || toc(obj.LiveSeenT) < obj.LiveDeadSec, return; end
                ok = false;
            end
            if isequal(obj.LiveOk, ok), return; end
            obj.LiveOk = ok;
            if isempty(obj.OnLive), return; end
            if ok, obj.OnLive('live'); else, obj.OnLive('dead'); end
        end

        function showSnapshot(obj)
            % one camera frame into the Live tab (to draw ROIs on)
            if isempty(obj.LiveImage) || ~isvalid(obj.LiveImage), return; end
            obj.showFrame(obj.snapshot());
        end

        % SV, November 12, 2026: I added
        function showImage(obj, img)
            % a given frame into the Run tab view (e.g. the empty-box photo just taken)
            if isempty(obj.LiveImage) || ~isvalid(obj.LiveImage), return; end
            obj.showFrame(img);
        end

        function flash(obj, sec)
            % draw the next sec seconds of frames faded to white (photo feedback)
            obj.FlashUntil = now + sec / 86400;
        end
        %

        % SV, November 13, 2026: I added
        function B = burst(obj, n, sec)
            % n frames over about sec seconds (the empty-box background: its median is the photo,
            % its spread the camera noise for the tracker's threshold)
            % SV, December 9, 2026: I added
            % (v1.7.8) one hold for the whole burst, so the live timer never flushes a frame this photo is
            % waiting for. See holdLive.
            hold_ = obj.holdLive(); %#ok<NASGU>
            %
            first = obj.snapshot(); first = first(:, :, 1);
            B = zeros(size(first, 1), size(first, 2), n, 'like', first); B(:, :, 1) = first;
            for k = 2:n
                pause(sec / n);
                f = obj.snapshot(); B(:, :, k) = f(:, :, 1);
            end
            if obj.Simulate && ~isempty(obj.SimScene) && obj.SimScene.on      % fresh noise per frame
                % SV, November 13, 2026: I changed
                % for k = 2:n, B(:, :, k) = fcxd_live_scene([], struct('seed', k)); end
                % to this:
                % (v1.6.4, simulation only: the mouse is in the burst when the scene has one, so Confirm ROIs'
                % mouse check can be tested; the mouse sits still at 20 s of the synthetic path)
                for k = 2:n
                    if obj.SimScene.empty, B(:, :, k) = fcxd_live_scene([], struct('seed', k));
                    else, B(:, :, k) = fcxd_live_scene(20, struct('seed', k));
                    end
                end
                if ~obj.SimScene.empty, B(:, :, 1) = fcxd_live_scene(20, struct('seed', 1)); end
                %
            end
        end
        %

        function img = snapshot(obj)
            if obj.Simulate, img = obj.simFrame(1); return; end
            obj.connect();
            % SV, December 9, 2026: I changed
            % if obj.IdleLive && isrunning(obj.Vid)
            %     % camera already running for the Live tab: take its newest frame
            %     t = tic;
            %     while obj.Vid.FramesAvailable == 0 && toc(t) < 2
            %         pause(0.02);
            %     end
            %     img = peekdata(obj.Vid, 1);
            %     img = img(:, :, 1);
            % else
            %     img = getsnapshot(obj.Vid);
            % end
            % to this:
            % (v1.7.8, 5th Flr 2026-12-09: the live stream stopped delivering while the camera still reported that
            % it was running, so peekdata returned 0-by-0 and Empty box photo died with "Unable to perform
            % assignment because the size of the left side is 768-by-1024 and the size of the right side is 0-by-0".
            % A stalled stream is now restarted once, then getsnapshot is tried, and only then does it give up,
            % with a sentence that says what to do instead of a MATLAB assignment error)
            img = [];
            hold_ = obj.holdLive(); %#ok<NASGU>             % the live timer must not flush the frame we wait for
            if obj.IdleLive && ~isempty(obj.Vid) && isvalid(obj.Vid) && isrunning(obj.Vid)
                try flushdata(obj.Vid); catch, end          % drop what is buffered: we want a frame from now
                img = obj.peekIdle(2);
                if isempty(img)
                    obj.restartIdle();                      % the stream stalled: start it again
                    img = obj.peekIdle(2);
                end
            end
            if isempty(img)
                try
                    img = getsnapshot(obj.Vid);
                catch
                    img = [];
                end
            end
            if isempty(img)
                error('FcxdCamera:noFrame', ['The camera sent no picture for 2 seconds, although it reports that it ' ...
                    'is running. Press Reconnect, next to Preview in the Rig panel. If the picture still does not ' ...
                    'come back, unplug the camera''s USB cable and plug it in again.']);
            end
            img = img(:, :, 1);
            %
        end

        % SV, December 9, 2026: I added
        % (v1.7.8, the cause of the 0-by-0 Empty box photo on the 5th Flr rig: liveTick peeks one frame and then
        % flushdata()s the buffer on every tick, about 30 times a second, so a photo waiting for FramesAvailable > 0
        % could lose that race for its whole 2 s wait and get an empty frame back, while the live picture kept
        % moving. Anything that needs its own frame holds the live timer still for as long as the returned object
        % lives. Nested holds count, so a burst holds it once for all of its frames. Never while recording, where
        % the timer is what takes the frames out to disk.)
        function h = holdLive(obj)
            h = [];
            if obj.Simulate || obj.Recording, return; end
            obj.LiveHold = obj.LiveHold + 1;
            if obj.LiveHold == 1, obj.stopLiveTimer(); end
            h = onCleanup(@() obj.releaseLive());
        end

        % SV, December 9, 2026: I added  (v1.7.8) the end of one holdLive; the last one restarts the live timer.
        function releaseLive(obj)
            obj.LiveHold = max(0, obj.LiveHold - 1);
            if obj.LiveHold == 0 && obj.IdleLive && ~obj.Recording
                try obj.startLiveTimer(); catch, end
            end
        end

        % SV, December 9, 2026: I added
        % (v1.7.8) the newest frame of the running live stream, or [] when none arrived within wait seconds.
        function img = peekIdle(obj, wait)
            img = [];
            t = tic;
            while toc(t) < wait
                if obj.Vid.FramesAvailable > 0
                    try
                        img = peekdata(obj.Vid, 1);
                    catch
                        img = [];
                    end
                    if ~isempty(img), return; end
                end
                pause(0.02);
            end
        end

        % SV, December 9, 2026: I added
        % (v1.7.8) start the live stream again after it stalled. Never during a recording, where stopping the
        % camera would cut the video short.
        function restartIdle(obj)
            if obj.Recording, return; end
            try
                if isrunning(obj.Vid), stop(obj.Vid); end
                flushdata(obj.Vid);
                obj.Vid.LoggingMode = 'memory';
                start(obj.Vid);
            catch
            end
        end

        % SV, December 9, 2026: I added
        % (v1.7.8, Sam 2026-12-09: "there was also a camera bug where somehow the app glitched and i had to close
        % the app and reopen it to get the camera live feed reconnected. this was disruptive because i had to wait
        % a while for the compression to finish before closing the app to reconnect the camera". This drops the
        % camera object, makes the toolbox look for the hardware again and brings the live picture back, without
        % touching the video jobs. It refuses while recording)
        function reconnect(obj)
            if obj.Simulate, return; end
            if obj.Recording
                error('FcxdCamera:recording', ['The camera is recording. Reconnect only works between sessions, ' ...
                    'because stopping the camera now would cut the video short.']);
            end
            wasLive = obj.IdleLive;
            try obj.disconnect(); catch, end
            try imaqreset; catch, end
            obj.Vid = [];
            % SV, December 10, 2026: I changed
            % obj.connect();
            % to this:
            % (v1.7.9, 5th Flr 2026-12-10 13:35: Reconnect pressed right after the cable went back in failed, and
            % worked a minute later. Windows only had the camera back 1.5 s AFTER Reconnect had started (its own record:
            % arrival 13:35:09.7), and connect() looks just once. It now keeps looking for ReconnectSec. A camera that
            % is there but not ready yet can also fail part-way through connect(), so its half-made object is dropped)
            t0 = tic;
            while true
                try
                    obj.connect();
                    break;
                catch e
                    try obj.disconnect(); catch, end
                    if toc(t0) >= obj.ReconnectSec, rethrow(e); end
                    pause(1);
                end
            end
            %
            if wasLive, obj.previewIdle(); end
        end

        function setROI(obj, pos)
            if obj.Simulate, return; end
            obj.connect();
            obj.Vid.ROIPosition = round(pos);
        end

        function resetROI(obj)
            if obj.Simulate || isempty(obj.Vid), return; end
            obj.Vid.ROIPosition = obj.DefaultROI;
        end

        function startRecording(obj, aviPath)
            obj.AviPath = aviPath;
            obj.ShownRec = 0; obj.RecT0 = tic; obj.RecSec = 0;   % SV, November 16, 2026: I added (v1.6.5, the live view's rate)
            obj.LiveHzNow = obj.LivePicHz; obj.LastDrainN = 0;   % SV, November 16, 2026: I added (v1.6.5, starts at the floor)
            obj.PicSec = zeros(0, 1); obj.TrkMs = 0; obj.TrkN = 0; obj.ShowMs = 0; obj.ShowN = 0;   % SV, November 17, 2026: I added (v1.6.7)
            obj.SimError = '';
            obj.FrameTimes = zeros(0, 1);
            obj.TimesComplete = true;
            if obj.Simulate
                obj.SimWriter = VideoWriter(aviPath, 'Grayscale AVI');
                obj.SimWriter.FrameRate = obj.FrameRate;
                open(obj.SimWriter);
                obj.SimFrames = 0;
                obj.StartTime = clock;
                obj.SimT0 = tic;
                obj.FirstFrameTime = obj.StartTime;
                obj.SimTimer = timer('ExecutionMode', 'fixedSpacing', 'Period', 0.1, ...
                    'BusyMode', 'drop', 'TimerFcn', @(~, ~) obj.simTick(), ...
                    'Name', 'FCXD_SVv1 simulated camera');
                obj.Recording = true;
                start(obj.SimTimer);
                obj.startLiveTimer();
                return;
            end
            obj.connect();
            if isrunning(obj.Vid), stop(obj.Vid); end
            obj.stopIdle();
            % frames also go to memory: the timer takes them out with their
            % times (and shows the newest one in the Live tab, if open);
            % never more than MaxBuffered kept
            obj.Vid.LoggingMode = 'disk&memory';
            w = VideoWriter(aviPath, 'Grayscale AVI');
            w.FrameRate = obj.FrameRate;
            obj.Vid.DiskLogger = w;
            obj.StartTime = clock;
            start(obj.Vid);
            obj.Recording = true;
            obj.startLiveTimer(true);   % runs even without the Live tab (frame times)
            try
                obj.FirstFrameTime = obj.Vid.InitialTriggerTime;
            catch
                obj.FirstFrameTime = [];
            end
        end

        function [acquired, logged, err] = counts(obj)
            err = '';
            if obj.Simulate
                acquired = obj.SimFrames; logged = obj.SimFrames; err = obj.SimError;
                return;
            end
            if isempty(obj.Vid), acquired = 0; logged = 0; return; end
            acquired = obj.Vid.FramesAcquired;
            logged   = obj.Vid.DiskLoggerFrameCount;
            if obj.Recording && ~isrunning(obj.Vid)
                err = 'Camera stopped on its own';
            end
            % safety net if the live timer stalls: never let memory frames pile up
            if any(strcmp(obj.Vid.LoggingMode, {'disk&memory', 'memory'})) && obj.Vid.FramesAvailable > obj.MaxBuffered
                if obj.Recording
                    obj.drain(false);      % keeps their times
                else
                    flushdata(obj.Vid);
                end
            end
        end

        % SV, November 13, 2026: I added
        function ok = waitSteady(obj, nFrames, timeoutSec, abortFcn)
            % (v1.6.5, the "Starting the experiment" box) after startRecording: wait until nFrames pictures
            % have come in (the camera runs steadily), at most timeoutSec; false = they didn't (or STOP)
            t = tic; ok = false;
            while toc(t) < timeoutSec
                if obj.Simulate, n = obj.SimFrames; else, n = obj.Vid.FramesAcquired; end
                if n >= nFrames, ok = true; return; end
                if nargin > 3 && ~isempty(abortFcn) && abortFcn(), return; end
                pause(0.05);
            end
        end
        %

        function [acquired, logged] = stopRecording(obj, timeoutSec)
            % Stop and wait until every acquired frame is on disk.
            % SV, November 13, 2026: I changed
            % if nargin < 2, timeoutSec = 120; end
            % to this:  (v1.6.4: StopTimeout, 120 s; the self-test shortens it)
            if nargin < 2, timeoutSec = obj.StopTimeout; end
            %
            if obj.RecT0 > 0, obj.RecSec = toc(obj.RecT0); end   % SV, November 16, 2026: I added (v1.6.5)
            obj.stopLiveTimer();
            % SV, November 12, 2026: I added
            obj.toAxesView();
            %
            if obj.Simulate
                if ~isempty(obj.SimTimer) && isvalid(obj.SimTimer)
                    stop(obj.SimTimer); delete(obj.SimTimer);
                end
                obj.SimTimer = [];
                obj.simTick();   % frames up to now
                if ~isempty(obj.SimWriter), close(obj.SimWriter); obj.SimWriter = []; end
                obj.Recording = false;
                % SV, November 13, 2026: I changed
                % acquired = obj.SimFrames; logged = obj.SimFrames;
                % to this:
                % (v1.6.4, testing the "Finishing the session" box: SimUnwritten frames never get written,
                % like Fib.PMA_02 on the rig; StopProgress is called as with the real camera)
                acquired = obj.SimFrames; logged = obj.SimFrames - obj.SimUnwritten;
                if ~isempty(obj.StopProgress)
                    t = tic;
                    while true
                        stopNow = false;
                        try stopNow = obj.StopProgress(logged, acquired, toc(t), timeoutSec); catch, end
                        if stopNow || logged >= acquired || toc(t) >= timeoutSec, break; end
                        pause(0.1);
                    end
                end
                %
                return;
            end
            if isempty(obj.Vid)
                acquired = 0; logged = 0; obj.Recording = false; return;
            end
            if isrunning(obj.Vid), stop(obj.Vid); end
            t = tic;
            % SV, November 13, 2026: I changed
            % while obj.Vid.DiskLoggerFrameCount < obj.Vid.FramesAcquired && toc(t) < timeoutSec
            %     pause(0.1);
            % end
            % to this:
            % (v1.6.4, rig bug Fib.PMA_02: the last 41 frames were never written and this waited the full
            % 2 min with nothing on screen ("it looks like it got frozen"). Sam's pick C: the app shows a
            % "Finishing the session" box. StopProgress(written, acquired, seconds, timeout) is called at
            % once and every 0.1 s; it returns true for "Save now without them". Without it: as before)
            while true
                nW = obj.Vid.DiskLoggerFrameCount; nA = obj.Vid.FramesAcquired;
                if ~isempty(obj.StopProgress)
                    stopNow = false;
                    try stopNow = obj.StopProgress(nW, nA, toc(t), timeoutSec); catch, end
                    if stopNow, break; end
                end
                if nW >= nA || toc(t) >= timeoutSec, break; end
                pause(0.1);
            end
            %
            try
                obj.drain(false);          % times of the frames still in memory
            catch
            end
            try flushdata(obj.Vid); catch, end
            acquired = obj.Vid.FramesAcquired;
            logged   = obj.Vid.DiskLoggerFrameCount;
            obj.TimesComplete = obj.TimesComplete && numel(obj.FrameTimes) == acquired;
            try
                obj.FirstFrameTime = obj.Vid.InitialTriggerTime;
            catch
            end
            obj.Recording = false;
            pause(0.5);   % let the toolbox close the AVI file
        end

        function startLiveTimer(obj, force)
            % force = true: run even without the Live tab (recording: frame times)
            if nargin < 2, force = false; end
            obj.stopLiveTimer();
            if ~force && (isempty(obj.LiveImage) || ~isvalid(obj.LiveImage)), return; end
            % SV, November 12, 2026: I changed
            % obj.LiveTimer = timer('ExecutionMode', 'fixedSpacing', 'Period', 0.125, ...
            % to this:
            % ~30 ticks/s for the crisp view (liveTick draws every 4th tick in the axes view)
            obj.LiveTimer = timer('ExecutionMode', 'fixedSpacing', 'Period', 0.033, ...
                'BusyMode', 'drop', 'TimerFcn', @(~, ~) obj.liveTick(), ...
                'Name', 'FCXD_SVv1 live view');
            %
            obj.LiveSeenT = tic; obj.LiveMiss = 0; obj.LiveOk = [];   % SV, December 10, 2026: I added (v1.7.9: liveSeen's clock starts here)
            start(obj.LiveTimer);
        end

        function stopLiveTimer(obj)
            if ~isempty(obj.LiveTimer) && isvalid(obj.LiveTimer)
                stop(obj.LiveTimer); delete(obj.LiveTimer);
            end
            obj.LiveTimer = [];
        end

        function disconnect(obj)
            obj.stopIdle();
            obj.stopLiveTimer();
            if ~isempty(obj.SimTimer) && isvalid(obj.SimTimer)
                stop(obj.SimTimer); delete(obj.SimTimer);
            end
            if ~isempty(obj.Vid) && isvalid(obj.Vid)
                try, if isrunning(obj.Vid), stop(obj.Vid); end, catch, end
                try, closepreview(obj.Vid); catch, end
                delete(obj.Vid);
            end
            obj.Vid = [];
        end

        function delete(obj)
            obj.disconnect();
        end

        % SV, November 17, 2026: I added
        function S = liveStats(obj)
            % (v1.6.7, lab-PC bug report "live view not smooth while recording") what the live view did in the last
            % recording: pictures/s on average, in the slowest 10 s, the share of seconds at the floor (LivePicHz + 1
            % or fewer), the tracker's ms per frame, ms per picture (built + handed to the view), the view's size
            S = struct('sec', obj.RecSec, 'mean', NaN, 'min10', NaN, 'floorPct', NaN, 'trkMs', NaN, 'picMs', NaN, ...
                'view', [NaN NaN]);
            if obj.RecSec <= 0, return; end
            S.mean = obj.ShownRec / obj.RecSec;
            n = floor(obj.RecSec);
            if n >= 1
                c = histcounts(obj.PicSec, 0:n);
                S.floorPct = 100 * mean(c <= obj.LivePicHz + 1);
                if n >= 10, S.min10 = min(sum(reshape(c(1:10 * floor(n / 10)), 10, []), 1) / 10); end
            end
            if obj.TrkN > 0, S.trkMs = obj.TrkMs / obj.TrkN; end
            if obj.ShowN > 0, S.picMs = obj.ShowMs / obj.ShowN; end
            try S.view = double(obj.FastImage.Position(3:4)); catch, end
        end
        %
    end

    % SV, November 12, 2026: I added
    methods (Static)
        function [out, pad] = padToView(rgb, wh, bg)
            % rgb (H x W x 3 uint8) padded with colour bg (0-255) to the shape of a view
            % wh = [width height] px, centred. pad = [rows above, columns left].
            % A view too small to measure (< 20 px) leaves the frame as it is.
            out = rgb; pad = [0 0];
            if numel(wh) < 2 || any(wh < 20), return; end
            h = size(rgb, 1); w = size(rgb, 2);
            a = wh(1) / wh(2);
            if w / h < a
                w2 = round(h * a); h2 = h;          % view is wider: columns left and right
            else
                h2 = round(w / a); w2 = w;          % view is taller: rows above and below
            end
            if h2 == h && w2 == w, return; end
            pad = [floor((h2 - h) / 2), floor((w2 - w) / 2)];
            out = repmat(reshape(uint8(bg), 1, 1, 3), h2, w2);
            out(pad(1) + (1:h), pad(2) + (1:w), :) = rgb;
        end

        % SV, November 13, 2026: I added
        function rgb = blendLabel(rgb, L, x, y)
            % paste a label (struct .rgb .a from fcxd_overlay_pill, or a plain RGB picture) at (x, y)
            if isempty(L), return; end
            if ~isstruct(L), L = struct('rgb', L, 'a', ones(size(L, 1), size(L, 2))); end
            h = size(L.rgb, 1); w = size(L.rgb, 2);
            if y < 1 || x < 1 || y + h - 1 > size(rgb, 1) || x + w - 1 > size(rgb, 2), return; end
            A = repmat(double(L.a), 1, 1, 3);
            ys = y:y + h - 1; xs = x:x + w - 1;
            rgb(ys, xs, :) = uint8(A .* double(L.rgb) + (1 - A) .* double(rgb(ys, xs, :)));
        end
        %
    end
    %

    methods (Access = private)
        function liveTick(obj)
            % Recording: take the frames out of memory with their times and
            % show the newest one. Idle: show the newest frame, drop the rest.
            got = false;   % SV, December 10, 2026: I added (v1.7.9: did a picture arrive since the last tick? see liveSeen)
            try
                % SV, November 12, 2026: I changed
                % live = ~isempty(obj.LiveImage) && isvalid(obj.LiveImage);
                % to this:
                % the timer now ticks ~30x/s for the crisp view; the axes view (ROI editing)
                % stays at ~8 frames/s, and so does everything while the camera falls behind
                obj.Tick = obj.Tick + 1;
                fastOn = ~isempty(obj.FastImage) && isvalid(obj.FastImage) && ~obj.FastHold;
                live = (~isempty(obj.LiveImage) && isvalid(obj.LiveImage)) || ...
                    (~isempty(obj.FastImage) && isvalid(obj.FastImage));
                slow = ~fastOn || now < obj.SlowUntil;
                % SV, November 13, 2026: I changed
                % show = live && (~slow || mod(obj.Tick, 4) == 0);
                % to this:
                % (v1.6.1: the ROI-edit view at ~15 frames/s when not recording, was ~8)
                if ~fastOn && ~obj.Recording && now >= obj.SlowUntil
                    show = live && mod(obj.Tick, 2) == 0;
                else
                    show = live && (~slow || mod(obj.Tick, 4) == 0);
                end
                %
                %
                % SV, November 16, 2026: I added
                % (v1.6.5, Sam: "you really have to do something about the ridiculous lag frame rate of the live camera while im
                % watching the experiment". Measured on wd2la (dev\live_view\view_bench.m): the tracker takes 4.9 ms per frame for
                % all 50 frames/s, and each picture 33 ms to build and hand to the view, so ~30 pictures/s asked ~1.2 s of work
                % per second: the ticks spread out, frames piled up and the tracker had to skip them (Fib.PMA_04: 10-20% of
                % frames not tracked even with no video job running). While recording the view now gets at most LivePicHz
                % pictures/s, evenly spaced; the ticks in between only take the frames out for the tracker)
                if show && obj.Recording && fastOn
                    % SV, November 16, 2026: I changed
                    % if obj.PicT > 0 && toc(obj.PicT) < 1 / obj.LivePicHz, show = false; else, obj.PicT = tic; obj.ShownRec = obj.ShownRec + 1; end
                    % to this:  (adapts, see LivePicHzMax: up slowly while each tick takes out <= 4 frames, down fast at >= 8)
                    if obj.LastDrainN <= 4
                        obj.LiveHzNow = min(obj.LivePicHzMax, obj.LiveHzNow + 0.5);
                    elseif obj.LastDrainN >= 8
                        obj.LiveHzNow = max(obj.LivePicHz, obj.LiveHzNow - 3);
                    end
                    % SV, November 17, 2026: I changed
                    % if obj.PicT > 0 && toc(obj.PicT) < 1 / obj.LiveHzNow, show = false; else, obj.PicT = tic; obj.ShownRec = obj.ShownRec + 1; end
                    % to this:  (v1.6.7: each picture's time, for liveStats)
                    if obj.PicT > 0 && toc(obj.PicT) < 1 / obj.LiveHzNow
                        show = false;
                    else
                        obj.PicT = tic; obj.ShownRec = obj.ShownRec + 1;
                        if obj.RecT0 > 0, obj.PicSec(end + 1, 1) = toc(obj.RecT0); end
                    end
                    %
                    %
                end
                %
                img = [];
                if obj.Simulate
                    if ~live, obj.stopLiveTimer(); return; end   % sim times come from simTick
                    if show && obj.SimFrames > 0, img = obj.simFrame(obj.SimFrames); end
                elseif ~isempty(obj.Vid) && isrunning(obj.Vid)
                    if obj.Recording
                        img = obj.drain(show);
                        got = obj.LastDrainN > 0;   % SV, December 10, 2026: I added (v1.7.9)
                    elseif ~live
                        obj.stopLiveTimer(); return;
                    elseif obj.Vid.FramesAvailable > 0
                        got = true;   % SV, December 10, 2026: I added (v1.7.9)
                        if show, img = peekdata(obj.Vid, 1); end
                        flushdata(obj.Vid);
                        % SV, November 13, 2026: I added
                        % (v1.6.0) the newest idle frame to the Setup preview / tracker
                        if show && ~isempty(img) && ~isempty(obj.OnFrames)
                            if isempty(obj.IdleT0), obj.IdleT0 = tic; end
                            try obj.OnFrames(img(:, :, 1), toc(obj.IdleT0), NaN, false); catch, end
                        end
                        %
                    end
                end
                % SV, November 13, 2026: I changed
                % if show && ~isempty(img), obj.showFrame(img); end
                % to this:  (v1.6.4: the live stream may alternate between the two sharp views, see showFrame)
                % SV, November 17, 2026: I changed
                % if show && ~isempty(img), obj.showFrame(img, true); end
                % to this:  (v1.6.7: timed while recording, for liveStats)
                if show && ~isempty(img)
                    t0 = tic;
                    obj.showFrame(img, true);
                    if obj.Recording, obj.ShowMs = obj.ShowMs + 1000 * toc(t0); obj.ShowN = obj.ShowN + 1; end
                end
                %
                %
            catch
            end
            % SV, December 10, 2026: I added
            % (v1.7.9) outside the try above: an unplugged camera's dead object makes that one fail, and that is
            % exactly when the light must go red
            if ~obj.Simulate
                try obj.liveSeen(got); catch, end
            end
            %
        end

        function img = drain(obj, wantImage)
            % every frame waiting in memory -> its time into FrameTimes;
            % returns the newest frame if wantImage
            img = [];
            n = obj.Vid.FramesAvailable;
            obj.LastDrainN = max(n, 0);   % SV, November 16, 2026: I added (v1.6.5: the live view's rate adapts to it)
            if n <= 0, return; end
            % SV, November 12, 2026: I added
            if n > 100, obj.SlowUntil = now + 10 / 86400; end   % > 2 s behind: fewer pictures for 10 s
            %
            [data, t] = getdata(obj.Vid, n);
            % SV, November 13, 2026: I added
            k0 = numel(obj.FrameTimes);          % frames already taken out = recording frame numbers
            %
            obj.FrameTimes(end+1:end+numel(t), 1) = t;
            if wantImage, img = data(:, :, :, end); end
            % SV, November 13, 2026: I added
            % (v1.6.0) every recorded frame to the live tracker, with its time and frame number; skipped
            % while the camera is more than 2 s behind (the recording comes first)
            if ~isempty(obj.OnFrames) && n <= 100
                % SV, November 17, 2026: I changed
                % try obj.OnFrames(data(:, :, 1, :), t(:), k0 + (1:numel(t))', true); catch, end
                % to this:  (v1.6.7: timed, for liveStats)
                t0 = tic;
                try obj.OnFrames(data(:, :, 1, :), t(:), k0 + (1:numel(t))', true); catch, end
                obj.TrkMs = obj.TrkMs + 1000 * toc(t0); obj.TrkN = obj.TrkN + numel(t);
                %
            end
            %
        end

        % SV, November 13, 2026: I changed
        % function showFrame(obj, img)
        % to this:  (v1.6.4: stream = a picture of the live stream; single pictures always go to the top view)
        function showFrame(obj, img, stream)
            if nargin < 3, stream = false; end
        %
            % SV, November 12, 2026: I added
            % crisp view: every pixel, ROI outlines drawn in (the axes view below is for editing)
            obj.LastImg = img;
            fast = ~isempty(obj.FastImage) && isvalid(obj.FastImage) && ~obj.FastHold;
            if fast
                g = img(:, :, 1);
                rgb = cat(3, g, g, g);
                O = obj.Overlay;
                if ~isempty(O) && isequal(O.hw, size(g))
                    n = numel(g);
                    rgb(O.idx) = O.rgb(:, 1); rgb(O.idx + n) = O.rgb(:, 2); rgb(O.idx + 2 * n) = O.rgb(:, 3);
                    % SV, November 13, 2026: I added  (v1.6.1: small ROI labels)
                    if isfield(O, 'labels')
                        for q = 1:numel(O.labels), rgb = FcxdCamera.blendLabel(rgb, O.labels(q), O.labels(q).x, O.labels(q).y); end
                    end
                    %
                end
                % SV, November 13, 2026: I added
                % (v1.6.0) the live track (dots, trail or whole track) drawn in by the tracker
                if ~isempty(obj.Decorate)
                    try rgb = obj.Decorate(rgb); catch, end
                end
                %
                % SV, November 12, 2026: I added
                % (v1.5.11) photo feedback: white flash, then the "Empty box" tag top-left
                if now < obj.FlashUntil, rgb = 255 - (255 - rgb) / 5; end
                B = obj.Badge;
                % SV, November 13, 2026: I changed
                % if ~isempty(B) && size(B, 1) + 12 <= size(rgb, 1) && size(B, 2) + 12 <= size(rgb, 2)
                %     rgb(13:12 + size(B, 1), 13:12 + size(B, 2), :) = B;
                % end
                % to this:
                % (Sam 2026-11-13: the on-video text must look like the Run tab's: pills with alpha)
                rgb = FcxdCamera.blendLabel(rgb, B, 13, 13);
                L = obj.Legend;
                if ~isempty(L), rgb = FcxdCamera.blendLabel(rgb, L, 13, size(rgb, 1) - 12 - size(L.rgb, 1)); end
                %
                %
                % SV, November 12, 2026: I changed
                % obj.FastImage.ImageSource = rgb;
                % to this:
                % padded to the view's shape (no 4:3 "fit" step left for the view to get wrong)
                % SV, November 13, 2026: I added
                % (v1.6.1, Sam's two videos: before Start and after the session the picture flickered between
                % this view and an old frame with filled ROIs in the view under it; the PC was busy, so this
                % view missed paints. That view now gets the same finished picture (track, outlines,
                % labels) every 10th frame at quarter size (every 5th at half size cost 2+ frames/s), so a
                % missed paint shows the same thing, a little softer)
                obj.UnderN = obj.UnderN + 1;
                if mod(obj.UnderN, 10) == 1 && ~isempty(obj.LiveImage) && isvalid(obj.LiveImage)
                    obj.LiveImage.CData = rgb(1:4:end, 1:4:end, :);
                end
                %
                [rgb, obj.FastPad] = FcxdCamera.padToView(rgb, obj.FastImage.Position(3:4), obj.FastBg);
                % SV, November 13, 2026: I changed
                % obj.FastImage.ImageSource = rgb;
                % to this:
                % (v1.6.4, rig bug "still shaking at start and finish": a uiimage that gets a new picture is
                % blank for a moment, longer when the PC is busy; on Sam's recording the blocky view under
                % it showed on 114 of 258 frames. Every 4th picture goes to the second sharp view under it
                % instead (the top keeps the one before), so the two never change in the same moment and
                % a blank top shows the same view, at most 3 frames older. Cost: the top shows 3 of 4)
                % (only the live stream alternates: a single picture, e.g. the photo's flash, always goes on
                % top, or it could land under the top view and never show; self-test T20)
                two = stream && ~isempty(obj.FastImage2) && isvalid(obj.FastImage2);
                if two && (mod(obj.UnderN, 4) == 0 || ~strcmp(obj.FastImage2.Visible, 'on'))
                    obj.FastImage2.ImageSource = rgb;
                    if ~strcmp(obj.FastImage2.Visible, 'on'), obj.FastImage2.Visible = 'on'; end
                    if ~strcmp(obj.FastImage.Visible, 'on'), obj.FastImage.ImageSource = rgb; end
                else
                    obj.FastImage.ImageSource = rgb;
                end
                %
                if ~strcmp(obj.FastImage.Visible, 'on'), obj.FastImage.Visible = 'on'; end
                return;
            end
            if ~isempty(obj.FastImage) && isvalid(obj.FastImage) && strcmp(obj.FastImage.Visible, 'on')
                obj.FastImage.Visible = 'off';
            end
            % SV, November 13, 2026: I added  (v1.6.4: the second sharp view goes with it)
            if ~isempty(obj.FastImage2) && isvalid(obj.FastImage2) && strcmp(obj.FastImage2.Visible, 'on')
                obj.FastImage2.Visible = 'off';
            end
            %
            if isempty(obj.LiveImage) || ~isvalid(obj.LiveImage), return; end
            %
            % half-size pixels, drawn at full-size coordinates (ROIs stay in camera pixels)
            [h, w] = size(img(:, :, 1));
            % SV, November 13, 2026: I changed
            % obj.LiveImage.CData = img(1:2:end, 1:2:end, 1);
            % to this:
            % (v1.6.1, Sam on the rig: the ROI-edit view "goes back to pixelated and poor quality".
            % Every pixel when not recording; half-size only while recording, so the recording comes first)
            if obj.Recording
                obj.LiveImage.CData = img(1:2:end, 1:2:end, 1);
            else
                obj.LiveImage.CData = img(:, :, 1);
            end
            %
            obj.LiveImage.XData = [1 w];
            obj.LiveImage.YData = [1 h];
            ax = ancestor(obj.LiveImage, 'axes');
            if ~isequal(ax.XLim, [0.5, w + 0.5]) || ~isequal(ax.YLim, [0.5, h + 0.5])
                ax.XLim = [0.5, w + 0.5];
                ax.YLim = [0.5, h + 0.5];
            end
        end

        function simTick(obj)
            if isempty(obj.SimWriter), return; end
            el = toc(obj.SimT0);
            if el > obj.SimFailAfterSec
                obj.SimError = 'Simulated camera failure (test)';
                return;
            end
            target = floor(el * obj.SimFps);
            n = target - obj.SimFrames;
            if n <= 0, return; end
            frames = zeros(768, 1024, 1, n, 'uint8');
            for k = 1:n
                frames(:, :, 1, k) = obj.simFrame(obj.SimFrames + k);
            end
            writeVideo(obj.SimWriter, frames);
            obj.FrameTimes(end+1:end+n, 1) = ((obj.SimFrames + 1:target)' - 1) / obj.SimFps;
            % SV, November 13, 2026: I added  (v1.6.0: the simulated frames go to the tracker too)
            if ~isempty(obj.OnFrames)
                % SV, November 17, 2026: I changed
                % try obj.OnFrames(frames, ((obj.SimFrames + 1:target)' - 1) / obj.SimFps, (obj.SimFrames + 1:target)', true); catch, end
                % to this:  (v1.6.7: timed, for liveStats)
                t0 = tic;
                try obj.OnFrames(frames, ((obj.SimFrames + 1:target)' - 1) / obj.SimFps, (obj.SimFrames + 1:target)', true); catch, end
                obj.TrkMs = obj.TrkMs + 1000 * toc(t0); obj.TrkN = obj.TrkN + n;
                %
            end
            %
            obj.SimFrames = target;
        end

        function img = simFrame(obj, k)
            % SV, November 13, 2026: I added
            % (v1.6.0 tests) the synthetic rig with a dark mouse on a known path (fcxd_live_scene)
            if ~isempty(obj.SimScene) && obj.SimScene.on
                if obj.SimScene.empty, img = fcxd_live_scene([]); else, img = fcxd_live_scene((k - 1) / obj.SimFps); end
                return;
            end
            %
            if isempty(obj.SimImages)
                base = uint8(40 + 20*rand(768, 1024));
                obj.SimImages = base;
            end
            img = obj.SimImages;
            x = 100 + mod(k*4, 800);
            img(300:380, x:x+60) = 220;   % moving "mouse"
            % SV, November 12, 2026: I added
            if ~isempty(obj.SimTarget)     % columns x..x+w-1, rows y..y+h-1
                t = obj.SimTarget;
                img(t(2):t(2) + t(4) - 1, t(1):t(1) + t(3) - 1) = 255;
            end
            %
        end
    end
end

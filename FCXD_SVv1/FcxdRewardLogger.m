classdef FcxdRewardLogger < handle
    %FCXD_SVv1REWARDLOGGER  Built-in replacement for the "Arduino Data Logger"
    %   (read_reward_arduino_pyapp.exe). Reads the reward Arduino's serial
    %   lines (9600 baud) and writes them unchanged to
    %   <exp_ID>_reward_data_YYYYMMDD_HHMMSS.txt, one line each, CRLF line
    %   endings, plus a blank line at the end. That is byte-for-byte the
    %   same format as the old logger.
    %
    %   The port is opened only during a session. Opening it resets the
    %   Arduino (like the old logger did), so each session starts fresh
    %   (start_ttl line, new VI sequence). Between sessions the port is free,
    %   so you can upload sketches without closing anything.
    %
    %   Simulate = true makes fake beam breaks and rewards (reward_every_poke
    %   style) for testing.
    %
    %   SV, November 11, 2026: I added
    %   Reward schedule (v1.4). With reward_fcxd.ino, open(port, schedule)
    %   waits for its reward_fcxd_ready line, sends "SCHEDULE vi" or
    %   "SCHEDULE every_poke" and checks the reply (Schedule, ScheduleReply).
    %   The sketch also writes the schedule as line 2 of the .txt, right after
    %   start_ttl. open(port) alone still works with the old sketches.
    %   Protocol: Materials & Methods\PMA Software\FCXD Pipeline\FCXD_SVv1\dev\reward_schedule\SPEC.md
    %

    % SV, November 11, 2026: I added
    properties (Constant)
        SCHEDULES = {'vi', 'every_poke'}   % index = "state" of the sketch's schedule_<name> line
    end
    %

    properties
        Simulate  = false
        Port      = ''
        S         = []          % serialport
        Fid       = -1
        FilePath  = ''
        Lines     = 0
        Rewards   = 0           % reward_delivery state 0 (pump on)
        BeamBreaks = 0          % IR_beam_check state == BeamBrokenState
        BeamBrokenState = 0     % reward_sketch / reward_every_poke: LOW = broken
        StartTTLms = []         % Arduino millis() of the start_ttl line
        StartTTLclock = []      % PC clock when start_ttl arrived
        LastLine  = ''
        OnLine    = []          % optional callback @(line)
        % live state (for the live bar)
        PumpOn     = false      % pump dispensing right now
        BeamBroken = false      % mouse at the port right now
        PumpTimes  = zeros(1, 0)  % datenum (PC time) of each pump start
        PokeTimes  = zeros(1, 0)  % datenum of each beam break
        % simulation
        SimTimer  = []
        SimT0     = []
        SimTrigger = false      % set by the session (mirrors pin 10)
        SimNextPoke = 0
        SimSentTTL = false
        SimQueue  = cell(0, 2)  % {due seconds, line format with %d for time}
        % SV, November 11, 2026: I added
        % reward schedule (reward_fcxd.ino, v1.4)
        Schedule      = ''      % schedule the reward Arduino confirmed: 'vi' | 'every_poke' ('' = not asked)
        ScheduleReply = ''      % its reply line
        SketchReady   = ''      % its power-up line ('' = an old sketch, which says nothing)
        SimSchedule   = ''      % simulation: schedule line to send after start_ttl
        SimNextReward = 0       % simulation, vi: no reward before this time (s)
        %
    end

    methods
        function obj = FcxdRewardLogger(simulate)
            obj.Simulate = simulate;
        end

        % SV, November 11, 2026: I changed
        % function open(obj, port)
        %     % Open the port (resets the Arduino) and wait for it to boot.
        %     obj.close();
        %     obj.Port = port;
        %     obj.resetCounts();
        %     if obj.Simulate
        %         obj.SimT0 = tic;
        %         obj.SimSentTTL = false;
        %         obj.SimTrigger = false;
        %         obj.SimNextPoke = 3 + 4*rand;
        %         obj.SimTimer = timer('ExecutionMode', 'fixedSpacing', 'Period', 0.05, ...
        %             'BusyMode', 'drop', 'TimerFcn', @(~, ~) obj.simTick(), ...
        %             'Name', 'FCXD_SVv1 simulated reward Arduino');
        %         start(obj.SimTimer);
        %         return;
        %     end
        %     obj.S = serialport(port, 9600);
        %     configureTerminator(obj.S, "CR/LF");
        %     % Toggle DTR to make sure the board resets, like opening it in the
        %     % old logger did.
        %     try
        %         setDTR(obj.S, false); pause(0.1); setDTR(obj.S, true);
        %     catch
        %     end
        %     pause(2.5);           % bootloader + setup()
        %     flush(obj.S);
        %     configureCallback(obj.S, "terminator", @(src, ~) obj.onSerial(src));
        % end
        % to this:
        function open(obj, port, schedule)
            % Open the port (resets the Arduino) and wait for it to boot.
            % schedule 'vi' | 'every_poke': reward_fcxd.ino. Wait for its ready
            %   line, send SCHEDULE <schedule>, check the reply (errors if not).
            % schedule '' (or left out): an old single-schedule sketch. Wait
            %   2.5 s and send nothing, as before.
            if nargin < 3, schedule = ''; end
            schedule = char(schedule);
            obj.close();
            obj.Port = port;
            obj.resetCounts();
            obj.Schedule = ''; obj.ScheduleReply = ''; obj.SketchReady = '';
            obj.SimSchedule = schedule;
            if obj.Simulate
                if ~isempty(schedule)        % what reward_fcxd.ino would answer
                    obj.SketchReady = '{"pin_name": "reward_fcxd_ready", "pin": 0, "state": 1, "time": 0}';
                    obj.ScheduleReply = FcxdRewardLogger.scheduleLine(schedule, 1);
                    obj.Schedule = schedule;
                end
                obj.SimNextReward = 0;
                obj.SimT0 = tic;
                obj.SimSentTTL = false;
                obj.SimTrigger = false;
                obj.SimNextPoke = 3 + 4*rand;
                obj.SimTimer = timer('ExecutionMode', 'fixedSpacing', 'Period', 0.05, ...
                    'BusyMode', 'drop', 'TimerFcn', @(~, ~) obj.simTick(), ...
                    'Name', 'FCXD_SVv1 simulated reward Arduino');
                start(obj.SimTimer);
                return;
            end
            obj.S = serialport(port, 9600);
            configureTerminator(obj.S, "CR/LF");
            % Toggle DTR to make sure the board resets, like opening it in the
            % old logger did.
            try
                setDTR(obj.S, false); pause(0.1); setDTR(obj.S, true);
            catch
            end
            if isempty(schedule)
                pause(2.5);           % bootloader + setup(); old sketches say nothing at reset
            else
                obj.handshake(port, schedule);
            end
            flush(obj.S);
            configureCallback(obj.S, "terminator", @(src, ~) obj.onSerial(src));
        end
        %

        function startFile(obj, filePath)
            obj.FilePath = filePath;
            obj.Fid = fopen(filePath, 'w');   % binary mode: we write CRLF ourselves
            if obj.Fid < 0
                error('fcxd:logFile', 'Could not create %s', filePath);
            end
        end

        function stopFile(obj, drainSec)
            % Keep reading for drainSec (lines already on their way), then close.
            if nargin < 2, drainSec = 1; end
            t = tic;
            while toc(t) < drainSec
                pause(0.05);
            end
            if obj.Fid >= 0
                fwrite(obj.Fid, sprintf('\r\n'));   % old logger ended with a blank line
                fclose(obj.Fid);
                obj.Fid = -1;
            end
        end

        function close(obj)
            if ~isempty(obj.SimTimer) && isvalid(obj.SimTimer)
                stop(obj.SimTimer); delete(obj.SimTimer);
            end
            obj.SimTimer = [];
            if ~isempty(obj.S)
                try configureCallback(obj.S, "off"); catch, end
                obj.S = [];       % deleting the serialport object closes the port
            end
            if obj.Fid >= 0
                try fclose(obj.Fid); catch, end
                obj.Fid = -1;
            end
        end

        function setTrigger(obj, value)
            % Simulation only: mirrors the control Arduino's D10 -> pin 10.
            obj.SimTrigger = logical(value);
        end

        function delete(obj)
            obj.close();
        end
    end

    methods (Access = private)
        % SV, November 11, 2026: I added
        function handshake(obj, port, schedule)
            % reward_fcxd.ino: wait for its ready line, send the schedule, check
            % the reply. On failure close the port and stop (nothing has started yet).
            obj.SketchReady = obj.waitForLine('reward_fcxd_ready', 4);
            if isempty(obj.SketchReady)
                obj.close();
                % SV, December 8, 2026: I changed
                % error('fcxd:rewardSketch', ['The reward Arduino on %s did not answer within 4 s.\n' ...
                %     'It needs reward_fcxd.ino (FCXD_SVv1\\reward_sketches\\reward_fcxd). Upload it once ' ...
                %     'with the Arduino IDE (steps in reward_sketches\\README.txt). ' ...
                %     'Or untick "Trigger reward Arduino".'], port);
                % to this (v1.7.7: points at the Design tab's new "?" and "Open in Arduino IDE" beside Reward schedule):
                error('fcxd:rewardSketch', ['The reward Arduino on %s did not answer within 4 s.\n' ...
                    'It needs reward_fcxd.ino. Upload it once: Design tab, the "?" next to Reward schedule has ' ...
                    'every step, and "Open in Arduino IDE" opens the sketch. ' ...
                    'Or untick "Trigger reward Arduino".'], port);
                %
            end
            writeline(obj.S, "SCHEDULE " + string(schedule));
            obj.ScheduleReply = obj.waitForLine('schedule_', 1.5);
            if ~startsWith(obj.ScheduleReply, ['{"pin_name": "schedule_' schedule '"'])
                reply = obj.ScheduleReply;
                obj.close();
                error('fcxd:rewardSchedule', ['The reward Arduino did not confirm the "%s" schedule ' ...
                    '(it answered: %s).'], FcxdRewardLogger.scheduleLabel(schedule), reply);
            end
            obj.Schedule = schedule;
        end

        function line = waitForLine(obj, prefix, timeoutSec)
            % Read whole lines until one starts with {"pin_name": "<prefix>.
            % '' after timeoutSec.
            line = '';
            buf = '';
            t = tic;
            while toc(t) < timeoutSec
                n = obj.S.NumBytesAvailable;
                if n == 0
                    pause(0.01);
                    continue;
                end
                buf = [buf, char(read(obj.S, n, "char"))]; %#ok<AGROW>
                k = find(buf == newline, 1);
                while ~isempty(k)
                    % SV, November 12, 2026: I changed
                    % s = strtrim(buf(1:k));
                    % to this:
                    % the real board sends ~7 junk bytes at reset, on the same line as the ready
                    % line (Sam's first hardware run, 2026-11-12): read from '{"pin_name"' on
                    s = FcxdRewardLogger.cleanLine(buf(1:k));
                    %
                    buf = buf(k + 1:end);
                    if startsWith(s, ['{"pin_name": "' prefix])
                        line = s;
                        return;
                    end
                    k = find(buf == newline, 1);
                end
            end
        end
        %

        function resetCounts(obj)
            obj.Lines = 0; obj.Rewards = 0; obj.BeamBreaks = 0;
            obj.StartTTLms = []; obj.StartTTLclock = []; obj.LastLine = '';
            obj.PumpOn = false; obj.BeamBroken = false;
            obj.PumpTimes = zeros(1, 0); obj.PokeTimes = zeros(1, 0);
            obj.SimQueue = cell(0, 2);
        end

        function onSerial(obj, src)
            try
                line = readline(src);
            catch
                return;
            end
            obj.handleLine(char(line));
        end

        function handleLine(obj, line)
            line = strtrim(line);
            if isempty(line), return; end
            if obj.Fid >= 0
                fwrite(obj.Fid, [line sprintf('\r\n')]);
            end
            obj.Lines = obj.Lines + 1;
            obj.LastLine = line;
            try
                rec = jsondecode(line);
                switch rec.pin_name
                    case 'start_ttl'
                        if isempty(obj.StartTTLms)
                            obj.StartTTLms = double(rec.time);
                            obj.StartTTLclock = clock;
                        end
                    case 'reward_delivery'
                        if rec.state == 0
                            obj.Rewards = obj.Rewards + 1;
                            obj.PumpOn = true;
                            obj.PumpTimes(end+1) = now;
                        else
                            obj.PumpOn = false;
                        end
                    case 'IR_beam_check'
                        if rec.state == obj.BeamBrokenState
                            obj.BeamBreaks = obj.BeamBreaks + 1;
                            if ~obj.BeamBroken, obj.PokeTimes(end+1) = now; end
                            obj.BeamBroken = true;
                        else
                            obj.BeamBroken = false;
                        end
                end
            catch
                % not JSON: still written to the file, just not counted
            end
            if ~isempty(obj.OnLine)
                try obj.OnLine(line); catch, end
            end
        end

        function simTick(obj)
            ms = round(toc(obj.SimT0) * 1000);
            if ~obj.SimTrigger, return; end
            if ~obj.SimSentTTL
                obj.handleLine(sprintf('{"pin_name": "start_ttl", "pin": 10, "state": 1, "time": %d}', ms));
                % SV, November 11, 2026: I added
                if ~isempty(obj.SimSchedule)     % reward_fcxd.ino logs the schedule right after start_ttl
                    obj.handleLine(FcxdRewardLogger.scheduleLine(obj.SimSchedule, ms));
                end
                obj.SimNextReward = ms/1000 + 1; % vi: the first interval is 1 s
                %
                obj.SimSentTTL = true;
                obj.SimNextPoke = ms/1000 + 2 + 3*rand;
                return;
            end
            if ms/1000 >= obj.SimNextPoke
                % SV, November 11, 2026: I changed
                % % a poke and a reward, spread over time like the real sketch
                % t = ms / 1000;
                % obj.SimQueue(end+1:end+5, :) = { ...
                %     t,         '{"pin_name": "IR_beam_check", "pin": 3, "state": 0, "time": %d}'; ...
                %     t + 0.068, '{"pin_name": "reward_delivery", "pin": 4, "state": 0, "time": %d}'; ...
                %     t + 0.668, '{"pin_name": "reward_delivery", "pin": 4, "state": 1, "time": %d}'; ...
                %     t + 0.736, '{"pin_name": "interval_check", "pin": 7, "state": 0, "time": %d}'; ...
                %     t + 0.900, '{"pin_name": "IR_beam_check", "pin": 3, "state": 1, "time": %d}'};
                % to this:
                t = ms / 1000;
                if strcmp(obj.SimSchedule, 'vi') && t < obj.SimNextReward
                    % vi: interval not over yet, so a poke without a reward
                    obj.SimQueue(end+1:end+2, :) = { ...
                        t,         '{"pin_name": "IR_beam_check", "pin": 3, "state": 0, "time": %d}'; ...
                        t + 0.300, '{"pin_name": "IR_beam_check", "pin": 3, "state": 1, "time": %d}'};
                else
                    % a poke and a reward, spread over time like the real sketch
                    obj.SimQueue(end+1:end+5, :) = { ...
                        t,         '{"pin_name": "IR_beam_check", "pin": 3, "state": 0, "time": %d}'; ...
                        t + 0.068, '{"pin_name": "reward_delivery", "pin": 4, "state": 0, "time": %d}'; ...
                        t + 0.668, '{"pin_name": "reward_delivery", "pin": 4, "state": 1, "time": %d}'; ...
                        t + 0.736, '{"pin_name": "interval_check", "pin": 7, "state": 0, "time": %d}'; ...
                        t + 0.900, '{"pin_name": "IR_beam_check", "pin": 3, "state": 1, "time": %d}'};
                    obj.SimNextReward = t + 0.668 + 5 + 4;   % vi: 5 s timeout + a 4 s interval
                end
                %
                obj.SimNextPoke = t + 2 + 4*rand;
            end
            while ~isempty(obj.SimQueue) && obj.SimQueue{1, 1} <= ms / 1000
                obj.handleLine(sprintf(obj.SimQueue{1, 2}, round(obj.SimQueue{1, 1} * 1000)));
                obj.SimQueue(1, :) = [];
            end
        end
    end

    % SV, November 11, 2026: I added
    methods (Static)
        % SV, November 12, 2026: I added
        function s = cleanLine(s)
            % one received line, trimmed, from its '{"pin_name"' on: reset junk before it goes
            s = strtrim(char(s));
            k = strfind(s, '{"pin_name"');
            if ~isempty(k) && k(1) > 1, s = s(k(1):end); end
        end
        %

        function s = scheduleLine(name, t)
            % the line reward_fcxd.ino sends for a schedule (the simulation uses it)
            code = find(strcmp(FcxdRewardLogger.SCHEDULES, name));
            s = sprintf('{"pin_name": "schedule_%s", "pin": 0, "state": %d, "time": %d}', name, code, round(t));
        end

        function s = scheduleLabel(name)
            % name in the GUI
            switch name
                case 'every_poke', s = 'Every poke';
                case 'vi',         s = 'Variable interval';
                otherwise,         s = char(name);
            end
        end

        function s = scheduleText(name)
            % one line for session_info.reward_schedule
            switch name
                case 'every_poke'
                    s = '600 ms pump at every new beam break (10 ms debounce), at most 1 reward start per 1 s';
                case 'vi'
                    s = ['Variable interval (VI): intervals 1,4,8,12,18,24,31,41,57,99 s in order from start_ttl; ' ...
                         '600 ms pump at the first beam break after each interval; 5 s timeout after each reward'];
                otherwise
                    s = '';
            end
        end
    end
    %
end

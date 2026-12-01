classdef FcxdArduino < handle
    %FCXD_SVv1ARDUINO  The MATLAB-controlled Arduino (tone TTLs, shock, laser, light,
    %   miniscope, reward port, reward-Arduino trigger). Same pins as FCXD.
    %   Simulate = true logs pin writes without hardware (for testing).
    %   Every write is logged (time, pin, value), so tests can check exactly
    %   what the rig did.

    properties (Constant)
        % FCXD pin map (launch_fc_reward.m)
        PIN_TONE_CSP   = 'D3'   % CS+ tone TTL
        PIN_SHOCK      = 'D4'
        PIN_TONE_CSM   = 'D5'   % CS- tone TTL
        PIN_LASER      = 'D6'
        PIN_LIGHT      = 'D7'
        PIN_REWARD     = 'D9'   % reward port: ON = LOW
        PIN_REWARD_ARD = 'D10'  % trigger for the reward Arduino (its pin 10)
        PIN_REWARD_LT  = 'D11'  % reward-port light: ON = LOW
        PIN_MINISCOPE  = 'D13'
        % FCXD_SVv1: sync pulses to the TDT (wire D8 + GND -> iL24 Bit In 2,
        % Synapse Epoc Store ID "Sync"; see notes\RIG_HARDWARE.md)
        PIN_SYNC       = 'D8'
    end

    properties
        Simulate = false
        Port     = ''
        A                       % arduino object (real mode)
        Log      = struct('t', {}, 'pin', {}, 'value', {})
        T0       = []           % tic reference for Log times
        FailAfterWrites = Inf   % testing only: throw after this many writes
    end

    properties (SetAccess = private)
        State                   % containers.Map pin -> last value written
        Writes = 0
    end

    methods
        function obj = FcxdArduino(port, simulate)
            obj.Port = port;
            obj.Simulate = simulate;
            obj.State = containers.Map();
            obj.T0 = tic;
            if ~simulate
                obj.A = arduino(port);
            end
            obj.setIdle();
        end

        function write(obj, pin, value)
            obj.Writes = obj.Writes + 1;
            if obj.Writes > obj.FailAfterWrites
                error('fcxd:testFault', 'Simulated Arduino failure (test)');
            end
            if ~obj.Simulate
                obj.A.writeDigitalPin(pin, value);
            end
            obj.State(pin) = value;
            obj.Log(end+1) = struct('t', toc(obj.T0), 'pin', pin, 'value', value);
        end

        function setIdle(obj)
            % Same start-up states as FCXD (D2-D7 low, D9 high, D10 low), plus
            % D11 high (reward light off), D13 low (miniscope trigger off)
            % and D8 low (TDT sync). Shock goes first.
            obj.write(obj.PIN_SHOCK, 0);
            for p = {'D2', 'D3', 'D5', 'D6', 'D7'}
                obj.write(p{1}, 0);
            end
            obj.write(obj.PIN_REWARD, 1);
            obj.write(obj.PIN_REWARD_ARD, 0);
            obj.write(obj.PIN_REWARD_LT, 1);
            obj.write(obj.PIN_MINISCOPE, 0);
            obj.write(obj.PIN_SYNC, 0);
        end

        function ok = safeOff(obj)
            % Best-effort: shock off first, then everything else idle.
            % Never throws (used after errors).
            ok = true;
            pins = {obj.PIN_SHOCK, 0; obj.PIN_TONE_CSP, 0; obj.PIN_TONE_CSM, 0; ...
                    obj.PIN_LASER, 0; obj.PIN_LIGHT, 0; obj.PIN_REWARD, 1; ...
                    obj.PIN_REWARD_LT, 1; obj.PIN_REWARD_ARD, 0; obj.PIN_MINISCOPE, 0; ...
                    obj.PIN_SYNC, 0};
            saved = obj.FailAfterWrites;
            obj.FailAfterWrites = Inf;
            for k = 1:size(pins, 1)
                try
                    obj.write(pins{k, 1}, pins{k, 2});
                catch
                    ok = false;
                end
            end
            obj.FailAfterWrites = saved;
        end

        function v = get(obj, pin)
            if isKey(obj.State, pin), v = obj.State(pin); else, v = NaN; end
        end

        function clearLog(obj)
            obj.Log = struct('t', {}, 'pin', {}, 'value', {});
            obj.T0 = tic;
        end

        function delete(obj)
            obj.A = [];
        end
    end
end

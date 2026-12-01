classdef FcxdAudio < handle
    %FCXD_SVv1AUDIO  Tone / FM sweep / white-noise playback with Psychtoolbox
    %   (PsychPortAudio, Windows WASAPI), like FCXD.
    %   Sounds are made once before the session, at the speaker's own sample
    %   rate. (FCXD made FM sweeps and noise at 44.1 kHz but played them on a
    %   48 kHz device, so they came out ~9% higher in pitch and shorter.)
    %   Simulate = true: no sound, same timing calls.

    properties
        Simulate    = false
        Handle      = []
        DeviceIndex = []
        DeviceName  = ''
        SampleRate  = 48000
        Buffers     = struct()   % name -> PsychPortAudio buffer handle
        Sounds      = struct()   % name -> samples (row vector)
        Plays       = struct('name', {}, 't', {})   % log of play() calls
        Volume      = 1          % output level 0-1 (PsychPortAudio's own volume; 0 = silent tones)
    end

    methods (Static)
        function devs = listDevices()
            % WASAPI output devices: struct array (DeviceIndex, DeviceName)
            InitializePsychSound(1);
            all = PsychPortAudio('GetDevices');
            keep = arrayfun(@(d) strcmp(d.HostAudioAPIName, 'Windows WASAPI') && ...
                d.NrOutputChannels > 0, all);
            devs = all(keep);
        end

        function idx = legacyDeviceIndex()
            % The device FCXD opens: DeviceIndex = (1-based position of the
            % first WASAPI device in the GetDevices list). See launch_fc_reward.m.
            InitializePsychSound(1);
            all = PsychPortAudio('GetDevices');
            idx = [];
            for i = 1:numel(all)
                if strcmp(all(i).HostAudioAPIName, 'Windows WASAPI')
                    idx = i;
                    return;
                end
            end
        end

        function [y, Fs] = makeTone(freq, dur, Fs)
            % FCXD prepSineWave: freq == 1 means filtered white noise 5-10 kHz
            if freq == 1
                [y, Fs] = FcxdAudio.makeNoise(dur, Fs);
                return;
            end
            T = 0:1/Fs:(dur);
            y = sin(2*pi*freq*T);
        end

        function [y, Fs] = makeNoise(dur, Fs)
            % FCXD prepNoise: Gaussian white noise band-passed 5-10 kHz
            % (Kaiser FIR + filtfilt). Clipped to +-1 like audiowrite did.
            fcuts = [4900 5000 10000 10100];
            mags  = [0 1 0];
            devs  = [0.05 0.01 0.05];
            [n, Wn, beta, ftype] = kaiserord(fcuts, mags, devs, Fs);
            n = n + rem(n, 2);
            hh = fir1(n, Wn, ftype, kaiser(n+1, beta), 'scale');
            s = randn(1, round(dur*Fs));
            y = filtfilt(hh, 1, s);
            y = max(min(y, 1), -1);
        end

        function [y, Fs] = makeFM(f0, f1, sweepDur, dur, Fs)
            % FCXD prepFMSweep: one sweep per second, repeated round(dur) times
            t = 0:1/Fs:sweepDur;
            f = linspace(f0, f1, numel(t));
            y1 = sin(2*pi*cumsum(f/Fs));
            if sweepDur ~= 1
                y1 = [y1, zeros(1, Fs - numel(y1))];
            end
            y = repmat(y1, [1, round(dur/1)]);
        end
    end

    methods
        function obj = FcxdAudio(simulate)
            obj.Simulate = simulate;
        end

        function open(obj, deviceIndex)
            if obj.Simulate
                obj.DeviceIndex = -1;
                obj.DeviceName = 'Simulated speaker';
                obj.SampleRate = 48000;
                return;
            end
            InitializePsychSound(1);
            obj.close();
            obj.Handle = PsychPortAudio('Open', deviceIndex);
            st = PsychPortAudio('GetStatus', obj.Handle);
            obj.SampleRate = st.SampleRate;
            obj.DeviceIndex = deviceIndex;
            all = PsychPortAudio('GetDevices');
            m = find([all.DeviceIndex] == deviceIndex, 1);
            if ~isempty(m), obj.DeviceName = all(m).DeviceName; end
            PsychPortAudio('Volume', obj.Handle, obj.Volume);
        end

        function setVolume(obj, v)
            % 0 = silent (tones still "play", so timing and logs are unchanged), 1 = full.
            % Only this app's sound output changes, not the Windows volume.
            obj.Volume = max(0, min(1, double(v)));
            if ~obj.Simulate && ~isempty(obj.Handle)
                PsychPortAudio('Volume', obj.Handle, obj.Volume);
            end
        end

        function prepare(obj, name, y)
            % y: row vector at obj.SampleRate
            obj.Sounds.(name) = y;
            if obj.Simulate, return; end
            if isfield(obj.Buffers, name)
                try PsychPortAudio('DeleteBuffer', obj.Buffers.(name)); catch, end
            end
            obj.Buffers.(name) = PsychPortAudio('CreateBuffer', obj.Handle, [y; y]);
        end

        function t = play(obj, name)
            % Start playback; returns clock right after the sound starts
            % (same as FCXD's psychsound()).
            if ~obj.Simulate
                PsychPortAudio('Stop', obj.Handle);
                PsychPortAudio('FillBuffer', obj.Handle, obj.Buffers.(name));
                PsychPortAudio('Start', obj.Handle, 1, 0, 1);
            end
            t = clock;
            obj.Plays(end+1) = struct('name', name, 't', t);
        end

        function stop(obj)
            if ~obj.Simulate && ~isempty(obj.Handle)
                try PsychPortAudio('Stop', obj.Handle); catch, end
            end
        end

        function close(obj)
            if ~obj.Simulate && ~isempty(obj.Handle)
                try PsychPortAudio('Close', obj.Handle); catch, end
            end
            obj.Handle = [];
            obj.Buffers = struct();
        end

        function delete(obj)
            obj.close();
        end
    end
end

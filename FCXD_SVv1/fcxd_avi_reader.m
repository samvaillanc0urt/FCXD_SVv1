function A = fcxd_avi_reader(path)
%FCXD_AVI_READER  Fast frame reader for the rig's raw Grayscale AVI (v1.7.1).
%   A = fcxd_avi_reader(path)
%   fr = A.read(m)     the next m frames, H x W x 1 x m uint8 (fewer at the end of the file, empty after it)
%   A.close()
%   A.W, A.H           frame size
%
%   Why: MATLAB's VideoReader takes ~19 ms per 1024 x 768 frame of these files (wd2la, R2020b), 4x the live tracker's
%   own ~4 ms, so re-tracking (fcxd_retrack_session) ran slower than live. The rig's .avi (VideoWriter 'Grayscale
%   AVI') is uncompressed 8-bit: each frame is one '00db' chunk of W x H bytes (rows padded to 4 bytes, bottom row
%   first), so reading the bytes straight from the file is limited only by the disk.
%   Walks the file in order: RIFF / LIST 'movi' (and the OpenDML 'AVIX' parts of files over 1 GB) are entered, every
%   other chunk (headers, JUNK, indexes) is skipped. Anything else (compressed, not 8-bit) is refused with an error,
%   and the caller uses VideoReader instead.
%
% SV, November 20, 2026: I added this file.
fid = fopen(path, 'r', 'l');
if fid < 0, error('fcxd:avi', 'Cannot open %s', path); end
try                       % (the file stays open until A.close)
    if ~strcmp(char(fread(fid, 4, '*uint8')'), 'RIFF'), error('fcxd:avi', 'Not a RIFF file'); end
    fread(fid, 1, 'uint32');
    if ~strcmp(char(fread(fid, 4, '*uint8')'), 'AVI '), error('fcxd:avi', 'Not an AVI file'); end
    head = fread(fid, 65536, '*uint8')';
    k = strfind(char(head), 'strf');
    if isempty(k), error('fcxd:avi', 'No stream format in the first 64 KB'); end
    b = head(k(1) + 8:k(1) + 8 + 39);                    % BITMAPINFOHEADER
    W = double(typecast(b(5:8), 'int32')); H = double(typecast(b(9:12), 'int32'));
    bits = double(typecast(b(15:16), 'uint16')); comp = double(typecast(b(17:20), 'uint32'));
    if bits ~= 8 || comp ~= 0, error('fcxd:avi', 'Not uncompressed 8-bit (bits %d, compression %d)', bits, comp); end
catch e
    fclose(fid); rethrow(e);
end
bottomUp = H > 0; H = abs(H);
stride = 4 * ceil(W / 4);
fsize = stride * H;
fseek(fid, 12, 'bof');
% SV, November 21, 2026: I changed
% A = struct('W', W, 'H', H, 'read', @readNext, 'close', @closeIt);
% to this:
% (v1.7.3, Re-track Watch: going back and forth in the video. Every frame's place in the file is remembered as it is
% read, so A.seek(k) back to any frame read before is instant; a frame further on is reached by reading up to it.
% A.pos() = the number of the frame the next read starts with)
offs = zeros(0, 1); nRead = 0;
A = struct('W', W, 'H', H, 'read', @readNext, 'close', @closeIt, 'seek', @seekTo, 'pos', @posNow);
%

    function fr = readNext(m)
        fr = zeros(H, W, 1, m, 'uint8'); got = 0;
        while got < m
            p = ftell(fid);                                  % SV, November 21, 2026: I added (v1.7.3: the frame's place)
            id = fread(fid, 4, '*uint8');
            if numel(id) < 4, break; end
            sz = fread(fid, 1, 'uint32');
            if isempty(sz), break; end
            id = char(id');
            if any(strcmp(id, {'RIFF', 'LIST'}))
                typ = char(fread(fid, 4, '*uint8')');
                if ~any(strcmp(typ, {'movi', 'AVIX', 'rec '}))
                    fseek(fid, sz - 4 + mod(sz, 2), 'cof');  % hdrl, INFO, odml: skip the whole list
                end
                continue;                                    % movi / AVIX / rec: walk into it
            end
            if sz == fsize && numel(id) == 4 && any(strcmp(id(3:4), {'db', 'dc'}))
                d = fread(fid, fsize, '*uint8');
                if numel(d) < fsize, break; end
                f = reshape(d, stride, H)';
                f = f(:, 1:W);
                if bottomUp, f = flipud(f); end
                got = got + 1; fr(:, :, 1, got) = f;
                % SV, November 21, 2026: I added  (v1.7.3: remember where this frame starts)
                nRead = nRead + 1;
                if nRead > numel(offs), offs(nRead, 1) = p; end
                %
            else
                fseek(fid, sz + mod(sz, 2), 'cof');          % JUNK, ix00, idx1, ...
            end
        end
        fr = fr(:, :, :, 1:got);
    end

    function closeIt()
        try fclose(fid); catch, end
    end

    % SV, November 21, 2026: I added
    function k = posNow()
        % (a nested function: it sees nRead as it is now; an anonymous @() would keep the value it had at the start)
        k = nRead + 1;
    end

    function seekTo(k)
        % the next read starts with frame k (1-based)
        k = max(1, round(k));
        if k <= numel(offs)
            fseek(fid, offs(k), 'bof'); nRead = k - 1;
        else
            if ~isempty(offs), fseek(fid, offs(end), 'bof'); nRead = numel(offs) - 1; end
            while nRead + 1 < k
                got = readNext(min(200, k - nRead - 1));
                if isempty(got), break; end
            end
        end
    end
    %
end

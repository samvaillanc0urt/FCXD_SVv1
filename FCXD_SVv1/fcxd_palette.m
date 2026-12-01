function C = fcxd_palette()
%FCXD_PALETTE  Colours shared by the live bar (app) and the video info bar.
%   0-255 RGB. Flat dark theme.
C.bg      = [14 17 22];     % panel background
C.panel   = [24 29 37];     % unlit pill
C.border  = [44 51 61];     % pill outline / dividers
C.track   = [40 46 56];     % timeline track
C.noVideo = [86 34 38];     % part of the session with no video
C.text    = [233 238 244];  % values
C.muted   = [128 137 150];  % labels
C.dark    = [12 15 20];     % text on a lit pill
C.tone    = [246 186 62];   % amber   - tone (CS)
C.shock   = [242 82 78];    % red     - shock
C.poke    = [86 168 255];   % blue    - beam broken (mouse at the port)
C.pump    = [64 214 142];   % green   - pump dispensing
C.laser   = [170 140 250];  % violet  - laser
C.light   = [236 236 236];  % white   - light CS
end

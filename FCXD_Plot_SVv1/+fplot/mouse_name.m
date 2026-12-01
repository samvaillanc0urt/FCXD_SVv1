function m = mouse_name(m)
% FPLOT.MOUSE_NAME  One spelling per mouse: the number at the end of the name with at least two digits.
%
%   fplot.mouse_name('Fib.PMA_1')    -> 'Fib.PMA_01'
%   fplot.mouse_name('Fib.PMA_007')  -> 'Fib.PMA_07'
%   fplot.mouse_name('Fib.PMA_10')   -> 'Fib.PMA_10'      ('PMA_03', 'weird_name' and 'test1' stay as they are)
%
% SV, November 29, 2026: I added this file. FCXD_Run's converted HabD1-3 folders name the mice Fib.PMA_1 ... 9 and
% every other day Fib.PMA_01 ... 09, so the Mice panel listed 18 mice; Sam picked "Plot merges them" (no data
% renamed). Used by fplot.parse_id and fplot.read_session, so the folder listing and the runs agree.
tok = regexp(m, '^(.*_)0*(\d+)$', 'tokens', 'once');
if isempty(tok), return; end
m = sprintf('%s%02d', tok{1}, str2double(tok{2}));
end

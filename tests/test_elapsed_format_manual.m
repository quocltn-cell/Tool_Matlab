function test_elapsed_format_manual
%TEST_ELAPSED_FORMAT_MANUAL MATLAB unit smoke tests; run inside MATLAB.
assert(strcmp(formatElapsedHMS(0),'00:00:00'));
assert(strcmp(formatElapsedHMS(1.9),'00:00:01'));
assert(strcmp(formatElapsedHMS(59.99),'00:00:59'));
assert(strcmp(formatElapsedHMS(60),'00:01:00'));
assert(strcmp(formatElapsedHMS(3661),'01:01:01'));
assert(strcmp(formatElapsedHMS(90061),'25:01:01'));
% Verify MATLAB char arrays are assembled as text, never arithmetic.
assert(strcmp(sprintf('Elapsed: %s',formatElapsedHMS(1.9)), ...
    'Elapsed: 00:00:01'));
assert(strcmp(sprintf('Run elapsed: %s',formatElapsedHMS(3661)), ...
    'Run elapsed: 01:01:01'));
assert(strcmp(sprintf('Run elapsed before error: %s',formatElapsedHMS(60)), ...
    'Run elapsed before error: 00:01:00'));
disp('PASS elapsed time formats incl. hours > 24 and UI/log strings');
end

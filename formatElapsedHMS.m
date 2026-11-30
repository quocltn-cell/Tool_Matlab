function text = formatElapsedHMS(secondsElapsed)
%FORMATELAPSEDHMS Render nonnegative elapsed seconds as HH:MM:SS.
% Hours can exceed 24; floor means the timer never rounds into the future.
validateattributes(secondsElapsed,{'numeric'},{'scalar','real','finite','nonnegative'});
whole = floor(double(secondsElapsed));
hours = floor(whole/3600);
minutes = floor(mod(whole,3600)/60);
secondsPart = mod(whole,60);
text = sprintf('%02d:%02d:%02d',hours,minutes,secondsPart);
end

% The last sample is not a point out of range when the sample period is not
% exact in floating point (250 Hz), and a point really out of range still is.

function pass_roundoff()

        srate = 250;
        n     = 10;
        xmin  = 0;
        xmax  = xmin + (n-1)/srate;
        lastsample = ((n-2)/srate + xmin) + 1/srate; % one eps above xmax, as in pop_select

        [rnewlat, flag] = eeg_lat2point( [ 0 lastsample ], 1, srate, [xmin xmax]);
        if flag ~= 0 || ~isequal(rnewlat, [ 1 n ])
            error('EEGLAB:unittesting', 'Error in eeg_lat2point(): last sample flagged as out of range');
        end

        % one thousandth of a sample after the last sample: replaced and flagged
        [rnewlat, flag] = eeg_lat2point( [ 0 xmax+0.001/srate ], 1, srate, [xmin xmax]);
        if flag ~= 1 || ~isequal(rnewlat, [ 1 n ])
            error('EEGLAB:unittesting', 'Error in eeg_lat2point(): point out of range not flagged');
        end

        % same point with 'outrange' 0: error
        iserror = false;
        try
            eeg_lat2point( [ 0 xmax+0.001/srate ], 1, srate, [xmin xmax], 1, 'outrange', 0);
        catch
            iserror = true;
        end
        if ~iserror
            error('EEGLAB:unittesting', 'Error in eeg_lat2point(): no error for a point out of range');
        end

% The last sample is not a point out of range when the sample period is not
% exact in floating point (250 Hz), and a point really out of range still is.

function pass_roundoff()

        n    = 10;
        xmin = 0;
        for srate = [ 250 500 1000 ]
            xmax = xmin + (n-1)/srate;
            lastsample = ((n-2)/srate + xmin) + 1/srate; % one eps above xmax, as in pop_select

            [rnewlat, flag] = eeg_lat2point( [ 0 lastsample ], 1, srate, [xmin xmax]);
            if flag ~= 0 || ~isequal(rnewlat, [ 1 n ])
                error('EEGLAB:unittesting', 'Error in eeg_lat2point(): last sample flagged as out of range');
            end

            % one thousandth of a sample after the last sample: replaced and flagged,
            % with the last sample in the same call
            [rnewlat, flag] = eeg_lat2point( [ 0 lastsample xmax+0.001/srate ], 1, srate, [xmin xmax]);
            if flag ~= 1 || ~isequal(rnewlat, [ 1 n n ])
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
        end

        % time limits so large that one eps is more than a sample: a point one
        % sample after the end is still flagged
        [rnewlat, flag] = eeg_lat2point( 1e12+1+0.001, 1, 1000, [1e12 1e12+1]);
        if flag ~= 1 || rnewlat ~= 1001
            error('EEGLAB:unittesting', 'Error in eeg_lat2point(): point out of range not flagged for large time limits');
        end

% A point range that ends one sample before the end of the data returns the
% requested samples at every sampling rate (the last sample was kept at
% 250, 500 and 1000 Hz, where the sample period is not exact in floating point).

function pass_lastsample()

n = 10;
for srate = [100 250 256 500 1000]
    EEG = eeg_emptyset;
    EEG.data  = 0:n-1;
    EEG.srate = srate;
    EEG = eeg_checkset(EEG);
    for a = 1:3
        OUT = pop_select(EEG, 'point', [a n-1]);
        if ~isequal(OUT.data, a-1:n-2)
            error('EEGLAB:unittesting', 'Error in pop_select(): [%d %d] at %d Hz returns samples %s', a, n-1, srate, int2str(OUT.data+1));
        end
    end
    % a range that ends at the last sample keeps it
    OUT = pop_select(EEG, 'point', [2 n]);
    if ~isequal(OUT.data, 1:n-1)
        error('EEGLAB:unittesting', 'Error in pop_select(): [2 %d] at %d Hz returns samples %s', n, srate, int2str(OUT.data+1));
    end
end

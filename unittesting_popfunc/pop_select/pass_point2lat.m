% Point ranges on continuous data must not lose or keep the last sample due
% to eeg_point2lat rounding sample times to 1e-9 s (300, 1024, 2048, 30000 Hz).

function pass_point2lat()

for srate = [300 1024 2048 30000]
    for n = [10 37]
        EEG = eeg_emptyset;
        EEG.data  = 0:n-1;
        EEG.srate = srate;
        EEG = eeg_checkset(EEG);

        for a = [1 2 3]
            OUT = pop_select(EEG, 'point', [a n-1]);
            if ~isequal(OUT.data, a-1:n-2)
                error('EEGLAB:unittesting', ...
                    'Error in pop_select(): point [%d %d] on %d samples at %d Hz returned %d samples', ...
                    a, n-1, n, srate, OUT.pnts);
            end
        end

        % Boundary events and integer input class on [3 n-1]
        OUT = pop_select(EEG, 'point', int32([3 n-1]));
        if ~isequal(OUT.data, 2:n-2) || numel(OUT.event) ~= 2 || ...
                ~isequal([OUT.event.latency], [0.5 n-2.5]) || ...
                ~isequal([OUT.event.duration], [2 1])
            error('EEGLAB:unittesting', ...
                'Error in pop_select(): boundary events wrong for int32([3 %d]) at %d Hz', n-1, srate);
        end

        % Ranges ending at the last sample keep it
        OUT = pop_select(EEG, 'point', [3 n]);
        if ~isequal(OUT.data, 2:n-1) || numel(OUT.event) ~= 1 || ...
                OUT.event(1).latency ~= 0.5 || OUT.event(1).duration ~= 2
            error('EEGLAB:unittesting', ...
                'Error in pop_select(): point [3 %d] failed at %d Hz', n, srate);
        end

        % Removing the last sample with nopoint / rmpoint (failed at 1024 Hz on n=10)
        for key = {'nopoint', 'rmpoint'}
            OUT = pop_select(EEG, key{1}, [n n]);
            if ~isequal(OUT.data, 0:n-2)
                error('EEGLAB:unittesting', ...
                    'Error in pop_select(): %s [%d %d] failed on %d samples at %d Hz', ...
                    key{1}, n, n, n, srate);
            end
        end
    end
end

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

        % A range after the end of the data removes nothing, as before
        OUT = pop_select(EEG, 'nopoint', [n+1 n+1]);
        if ~isequal(OUT.data, 0:n-1)
            error('EEGLAB:unittesting', ...
                'Error in pop_select(): nopoint [%d %d] changed %d samples at %d Hz', n+1, n+1, n, srate);
        end

        % An event on the first removed sample is removed with it (it was kept
        % at 1024 Hz, where the region started 1e-7 sample after the event)
        EEG2 = EEG;
        EEG2.event = struct('type', 'a', 'latency', 2);
        EEG2 = eeg_checkset(EEG2, 'eventconsistency');
        OUT = pop_select(EEG2, 'nopoint', [2 4]);
        if ~isequal(OUT.data, [0 4:n-1]) || numel(OUT.event) ~= 1 || ...
                OUT.event(1).latency ~= 1.5 || OUT.event(1).duration ~= 3
            error('EEGLAB:unittesting', ...
                'Error in pop_select(): event on the first removed sample kept at %d Hz', srate);
        end
    end
end

% Removal ranges after the end of continuous data (> 1 s) must remove nothing,
% whatever whole second follows EEG.xmax (issue 1012).
EEG1000 = eeg_emptyset;
EEG1000.data  = 0:999;
EEG1000.srate = 100;
EEG1000 = eeg_checkset(EEG1000);

EEG1050 = eeg_emptyset;
EEG1050.data  = 0:1049;
EEG1050.srate = 100;
EEG1050 = eeg_checkset(EEG1050);

for key = {'nopoint', 'rmpoint'}
    OUT = pop_select(EEG1000, key{1}, [1001 1001]);
    if ~isequal(OUT.data, 0:999) || ~isempty(OUT.event) || OUT.xmax ~= EEG1000.xmax
        error('EEGLAB:unittesting', 'Error in pop_select(): %s [1001 1001] changed 1000-sample data', key{1});
    end
end

for r = [1051 1051; 1100 1100; 1101 1101]'
    OUT = pop_select(EEG1050, 'nopoint', r');
    if ~isequal(OUT.data, 0:1049) || ~isempty(OUT.event) || OUT.xmax ~= EEG1050.xmax
        error('EEGLAB:unittesting', 'Error in pop_select(): nopoint [%d %d] changed 1050-sample data', r(1), r(2));
    end
end

for r = [10.495 10.6; 10.5 10.6; 11 12]'
    OUT = pop_select(EEG1050, 'notime', r');
    if ~isequal(OUT.data, 0:1049) || ~isempty(OUT.event) || OUT.xmax ~= EEG1050.xmax
        error('EEGLAB:unittesting', 'Error in pop_select(): notime [%g %g] changed 1050-sample data', r(1), r(2));
    end
end
OUT = pop_select(EEG1050, 'rmtime', [11 12]);
if ~isequal(OUT.data, 0:1049) || ~isempty(OUT.event) || OUT.xmax ~= EEG1050.xmax
    error('EEGLAB:unittesting', 'Error in pop_select(): rmtime [11 12] changed 1050-sample data');
end
OUT = pop_select(EEG1000, 'notime', [10 10.5]);
if ~isequal(OUT.data, 0:999) || ~isempty(OUT.event) || OUT.xmax ~= EEG1000.xmax
    error('EEGLAB:unittesting', 'Error in pop_select(): notime [10 10.5] changed 1000-sample data');
end

% Multi-row removal ranges where one or all rows start after the end
OUT = pop_select(EEG1000, 'nopoint', [1 10; 1001 1005]);
if ~isequal(OUT.data, 10:999)
    error('EEGLAB:unittesting', 'Error in pop_select(): nopoint [1 10; 1001 1005] wrong');
end
OUT = pop_select(EEG1000, 'nopoint', [1001 1005; 1 10]);
if ~isequal(OUT.data, 10:999)
    error('EEGLAB:unittesting', 'Error in pop_select(): nopoint [1001 1005; 1 10] lost sample 1000');
end
OUT = pop_select(EEG1050, 'nopoint', [1051 1055; 1 10]);
if ~isequal(OUT.data, 10:1049)
    error('EEGLAB:unittesting', 'Error in pop_select(): nopoint [1051 1055; 1 10] lost sample 1050');
end
OUT = pop_select(EEG1050, 'notime', [10.5 10.6; 0 0.09]);
if ~isequal(OUT.data, 10:1049)
    error('EEGLAB:unittesting', 'Error in pop_select(): notime [10.5 10.6; 0 0.09] lost sample 1050');
end
OUT = pop_select(EEG1050, 'nopoint', [1051 1055; 1101 1105]);
if ~isequal(OUT.data, 0:1049) || ~isempty(OUT.event)
    error('EEGLAB:unittesting', 'Error in pop_select(): nopoint [1051 1055; 1101 1105] changed data');
end

% Unchanged behaviours: overlap clipped, last sample removed, lower limit and epoched errors
OUT = pop_select(EEG1050, 'nopoint', [1040 1060]);
if ~isequal(OUT.data, 0:1038)
    error('EEGLAB:unittesting', 'Error in pop_select(): nopoint [1040 1060] failed');
end
OUT = pop_select(EEG1050, 'nopoint', [1040 1200; 1 10]);
if ~isequal(OUT.data, 10:1038)
    error('EEGLAB:unittesting', 'Error in pop_select(): nopoint [1040 1200; 1 10] failed');
end
OUT = pop_select(EEG1050, 'nopoint', [1050 1050]);
if ~isequal(OUT.data, 0:1048)
    error('EEGLAB:unittesting', 'Error in pop_select(): nopoint [1050 1050] failed');
end

EEG2500 = eeg_emptyset;
EEG2500.data  = 0:2499;
EEG2500.srate = 100;
EEG2500 = eeg_checkset(EEG2500);
OUT = pop_select(EEG2500, 'notime', [2499*(1/100) 2499*(1/100)]);
if ~isequal(OUT.data, 0:2498)
    error('EEGLAB:unittesting', 'Error in pop_select(): notime [2499*(1/100) 2499*(1/100)] failed');
end

did_err = false;
try
    pop_select(EEG1050, 'nopoint', [-5 0]);
catch err
    did_err = ~isempty(strfind(err.message, 'Time/point range exceed lower data limits'));
end
if ~did_err
    error('EEGLAB:unittesting', 'Error in pop_select(): nopoint [-5 0] did not raise lower limit error');
end

EEGe = eeg_emptyset;
EEGe.data  = zeros(1, 100, 3);
EEGe.srate = 100;
EEGe = eeg_checkset(EEGe);
for args_ep = {{'notime', [1.5 2]}, {'nopoint', [101 110]}}
    did_err = false;
    try
        pop_select(EEGe, args_ep{1}{:});
    catch err
        did_err = ~isempty(strfind(err.message, 'Wrong notime range'));
    end
    if ~did_err
        error('EEGLAB:unittesting', 'Error in pop_select(): epoched %s past end did not raise Wrong notime range', args_ep{1}{1});
    end
end

% Warning emitted for a removal range after the end, none at the last sample
if exist('OCTAVE_VERSION', 'builtin')
    % eeg_checkset calls "warning backtrace off", which overwrites lastwarn in Octave
    txt = evalc('pop_select(EEG1000, ''nopoint'', [1001 1001]);');
    if isempty(strfind(txt, 'after the end of the data'))
        error('EEGLAB:unittesting', 'Error in pop_select(): expected warning for nopoint [1001 1001]');
    end
    txt = evalc('pop_select(EEG1050, ''notime'', [10.5 10.6]);');
    if isempty(strfind(txt, 'after the end of the data'))
        error('EEGLAB:unittesting', 'Error in pop_select(): expected warning for notime [10.5 10.6]');
    end
    txt = evalc('pop_select(EEG1050, ''nopoint'', [1050 1050]);');
    if ~isempty(strfind(txt, 'after the end of the data'))
        error('EEGLAB:unittesting', 'Error in pop_select(): unexpected warning for nopoint [1050 1050]');
    end
    txt = evalc('OUT = pop_select(EEG2500, ''notime'', [2499*(1/100) 2499*(1/100)]);');
    if ~isequal(OUT.data, 0:2498) || ~isempty(strfind(txt, 'after the end of the data'))
        error('EEGLAB:unittesting', 'Error in pop_select(): unexpected warning for notime [2499*(1/100) 2499*(1/100)]');
    end
else
    lastwarn('');
    pop_select(EEG1000, 'nopoint', [1001 1001]);
    if isempty(strfind(lastwarn, 'after the end of the data'))
        error('EEGLAB:unittesting', 'Error in pop_select(): expected warning for nopoint [1001 1001]');
    end
    lastwarn('');
    pop_select(EEG1050, 'notime', [10.5 10.6]);
    if isempty(strfind(lastwarn, 'after the end of the data'))
        error('EEGLAB:unittesting', 'Error in pop_select(): expected warning for notime [10.5 10.6]');
    end
    lastwarn('');
    pop_select(EEG1050, 'nopoint', [1050 1050]);
    if ~isempty(lastwarn)
        error('EEGLAB:unittesting', 'Error in pop_select(): unexpected warning for nopoint [1050 1050]: %s', lastwarn);
    end
    lastwarn('');
    OUT = pop_select(EEG2500, 'notime', [2499*(1/100) 2499*(1/100)]);
    if ~isequal(OUT.data, 0:2498) || ~isempty(lastwarn)
        error('EEGLAB:unittesting', 'Error in pop_select(): unexpected warning for notime [2499*(1/100) 2499*(1/100)]: %s', lastwarn);
    end
end

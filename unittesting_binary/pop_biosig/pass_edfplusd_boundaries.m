% pop_biosig places a boundary event at each gap of a discontinuous EDF+D file.
%
% edf_plus_d_gaps.edf (written by tools/write_edf_plus_d_gaps.py of sccn/eegprep)
% holds 3 channels at 50 Hz in 8 records of 1 s that start at 0, 1, 3, 4, 5.25,
% 6.25, 7.25 and 10.25 s: 1 s is missing before the third record, 0.25 s before
% the fifth and 2 s before the eighth. The records are joined (400 samples; the
% channel 'ramp' counts them from 1 to 400) and each gap gets a boundary half a
% sample before the first sample after it, whose duration is the missing time
% in samples, not rounded. The expected values are those of EEGPrep's reader
% in Python (pop_readedf, sccn/eegprep pull request 868).

function pass_edfplusd_boundaries()

filename = fullfile(fileparts(which('pass_edfplusd_boundaries')), 'edf_plus_d_gaps.edf');
expected = [ 100.5 50; 200.5 12.5; 350.5 100 ]; % latency and duration in samples

EEG = pop_biosig(filename);
if EEG.trials ~= 1 || EEG.pnts ~= 400 || EEG.srate ~= 50 || ~isequal(double(EEG.data(1,:)), 1:400)
    error('EEGLAB:unittesting', 'Error in pop_biosig(): the records of the EDF+D file are not joined as expected');
end
checkboundaries(EEG, expected, 'whole file');

% a data range keeps the boundaries inside it, counted from its first sample
EEG = pop_biosig(filename, 'blockrange', [1 6]);
if ~isequal(double(EEG.data(1,:)), 51:300)
    error('EEGLAB:unittesting', 'Error in pop_biosig(): wrong samples for the data range [1 6]');
end
checkboundaries(EEG, [ 50.5 50; 150.5 12.5 ], 'data range [1 6]');

% a continuous EDF+ file gets no boundary
EEG = pop_biosig(fullfile(binarytestlocation, 'EDF+', 'S001R01.edf'));
if ~isempty(eeg_findboundaries(EEG))
    error('EEGLAB:unittesting', 'Error in pop_biosig(): boundary events in a continuous EDF+ file');
end

function checkboundaries(EEG, expected, label)
indBound = eeg_findboundaries(EEG);
found    = [ [ EEG.event(indBound).latency ]' [ EEG.event(indBound).duration ]' ];
if ~isequal(size(found), size(expected)) || any(abs(found(:) - expected(:)) > 1e-9)
    error('EEGLAB:unittesting', 'Error in pop_biosig(): boundaries of the EDF+D file (%s) are [%s], expected [%s]', ...
        label, num2str(found(:)'), num2str(expected(:)'));
end

% pop_biosig turns the annotations of EDF+ and BDF+ files into events as the
% EDF+ specification gives them (issue 1010 of sccn/eeglab):
% - an onset in seconds from the start of the file is sample onset*srate+1,
%   so an annotation at time 0 is at latency 1 and is kept;
% - the duration is optional;
% - the text is UTF-8;
% - with 'blockrange', latencies are counted from the first sample read;
% - in a file with gaps (EDF+D, BDF+D) an annotation stays in the record
%   that holds its time.
%
% test_utf8_annotations.edf (mne-testing-data, BSD 3-Clause license) holds 11
% signals at 200 Hz for 10 s, the annotation 'RECORD START' at 0 s without a
% duration and a two-character Chinese annotation at 2 s for 0.5 s.
% edf_plus_d_gaps.edf and bdf_plus_d_gaps.bdf (see pass_edfplusd_boundaries)
% hold 'stim' at 3.5 s, in the third record that starts at 3 s (sample 101),
% and 'resp' at 5.75 s for 0.2 s, in the fifth record that starts at 5.25 s
% (sample 201), at 50 Hz. The expected values are those of BIOSIG's C library
% (libbiosig 4.0.2) and of EEGPrep's reader (pop_readedf).

function pass_edfplus_annotations()

folder  = fileparts(which('pass_edfplus_annotations'));
chinese = char([ 20208 21351 ]);

EEG = pop_biosig(fullfile(folder, 'test_utf8_annotations.edf'));
checkevents(EEG, { 'RECORD START' chinese }, [ 1 401 ], [ 0 100 ], 'whole file');

% a data range: the annotation at 2 s is 1 s after the first sample read
EEG = pop_biosig(fullfile(folder, 'test_utf8_annotations.edf'), 'blockrange', [1 5]);
checkevents(EEG, { chinese }, 201, 100, 'data range [1 5]');

% annotations are not imported when the option is off
EEG = pop_biosig(fullfile(folder, 'test_utf8_annotations.edf'), 'importannot', 'off');
checkevents(EEG, {}, [], [], 'importannot off');

% files with gaps, in EDF+D and in BDF+D
files = { 'edf_plus_d_gaps.edf' 'bdf_plus_d_gaps.bdf' };
for iFile = 1:length(files)
    EEG = pop_biosig(fullfile(folder, files{iFile}));
    checkevents(EEG, { 'stim' 'resp' }, [ 126 226 ], [ 0 10 ], files{iFile});
end

% events that are not boundaries: types, latencies and durations in samples
function checkevents(EEG, types, latencies, durations, label)
events = EEG.event;
if ~isempty(events)
    events(eeg_findboundaries(EEG)) = [];
end
found = '';
for iEvent = 1:length(events)
    found = [ found sprintf('%s at %g for %g, ', events(iEvent).type, events(iEvent).latency, events(iEvent).duration) ]; %#ok<AGROW>
end
if length(events) ~= length(types)
    error('EEGLAB:unittesting', 'Error in pop_biosig(): %d annotation events instead of %d (%s): %s', length(events), length(types), label, found);
end
if isempty(events), return; end
if ~isequal({ events.type }, types) || any(abs([ events.latency ] - latencies) > 1e-9) || any(abs([ events.duration ] - durations) > 1e-9)
    error('EEGLAB:unittesting', 'Error in pop_biosig(): wrong annotation events (%s): %s', label, found);
end

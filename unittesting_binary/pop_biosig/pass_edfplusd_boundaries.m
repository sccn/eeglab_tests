% pop_biosig places a boundary event at each gap of a discontinuous EDF+D or
% BDF+D file.
%
% edf_plus_d_gaps.edf (written by tools/write_edf_plus_d_gaps.py of sccn/eegprep)
% holds 3 channels at 50 Hz in 8 records of 1 s that start at 0, 1, 3, 4, 5.25,
% 6.25, 7.25 and 10.25 s: 1 s is missing before the third record, 0.25 s before
% the fifth and 2 s before the eighth. The records are joined (400 samples; the
% channel 'ramp' counts them from 1 to 400) and each gap gets a boundary half a
% sample before the first sample after it, whose duration is the missing time
% in samples, not rounded. bdf_plus_d_gaps.bdf is the same recording with
% 24-bit samples. The expected values are those of EEGPrep's reader in Python
% (pop_readedf, sccn/eegprep pull request 868).

function pass_edfplusd_boundaries()

folder   = fileparts(which('pass_edfplusd_boundaries'));
filename = fullfile(folder, 'edf_plus_d_gaps.edf');
expected = [ 100.5 50; 200.5 12.5; 350.5 100 ]; % latency and duration in samples

EEG = pop_biosig(filename);
checkdata(EEG, 1:400, 'whole file');
checkboundaries(EEG, expected, 'whole file');

% the same recording in a BDF+D file
EEG = pop_biosig(fullfile(folder, 'bdf_plus_d_gaps.bdf'));
checkdata(EEG, 1:400, 'BDF+D file');
checkboundaries(EEG, expected, 'BDF+D file');

% a data range keeps the boundaries inside it, counted from its first sample
EEG = pop_biosig(filename, 'blockrange', [1 6]);
checkdata(EEG, 51:300, 'data range [1 6]');
checkboundaries(EEG, [ 50.5 50; 150.5 12.5 ], 'data range [1 6]');

% a gap counts from one sample on: the last record starts 0.75 sample, then
% 1 sample, after the end of the one before it
fid = fopen(filename, 'r'); bytes = fread(fid, Inf, '*uint8')'; fclose(fid);
tmpfile = [ tempname '.edf' ];
laststart = { '+8.265' '+8.270' };
lastbound = { zeros(0,2) [ 350.5 1 ] };
for iCase = 1:2
    fid = fopen(tmpfile, 'w'); fwrite(fid, uint8(strrep(char(bytes), '+10.25', laststart{iCase}))); fclose(fid);
    EEG = pop_biosig(tmpfile);
    checkboundaries(EEG, [ expected(1:2,:); lastbound{iCase} ], [ 'last record at ' laststart{iCase} ]);
end
delete(tmpfile);

% a continuous EDF+ file gets no boundary
EEG = pop_biosig(fullfile(binarytestlocation, 'EDF+', 'S001R01.edf'));
if ~isempty(eeg_findboundaries(EEG))
    error('EEGLAB:unittesting', 'Error in pop_biosig(): boundary events in a continuous EDF+ file');
end

function checkdata(EEG, ramp, label)
if EEG.trials ~= 1 || EEG.srate ~= 50 || ~isequal(double(EEG.data(1,:)), ramp)
    error('EEGLAB:unittesting', 'Error in pop_biosig(): the records are not joined as expected (%s)', label);
end

function checkboundaries(EEG, expected, label)
indBound = eeg_findboundaries(EEG);
found    = zeros(0,2);
if ~isempty(indBound)
    found = [ [ EEG.event(indBound).latency ]' [ EEG.event(indBound).duration ]' ];
end
% written so that a NaN in the result fails the test
if ~isequal(size(found), size(expected)) || ~all(abs(found(:) - expected(:)) <= 1e-9)
    error('EEGLAB:unittesting', 'Error in pop_biosig(): boundaries (%s) are [%s], expected [%s]', ...
        label, num2str(found(:)'), num2str(expected(:)'));
end

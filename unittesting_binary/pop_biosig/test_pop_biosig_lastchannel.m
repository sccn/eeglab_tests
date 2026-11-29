function test_pop_biosig_lastchannel
% The last channel of a file that gives no event becomes events and is
% removed only when its label names a trigger channel and it holds few
% different values (biosig2eeglab, issue 1004 of sccn/eeglab). A signal
% stays a data channel.

% a file with fewer than 100 samples is read (the test of the first 100
% samples stopped with "Index in position 2 exceeds array bounds")
testfolder = fileparts(fileparts(binarytestlocation));
EEG = pop_biosig(fullfile(testfolder, 'unittesting_sigprocfunc', 'openbdf', 'test_chan_types.bdf'));
if EEG.nbchan ~= 7 || ~isempty(EEG.event)
    error('EEGLAB:unittesting', 'Error in biosig2eeglab(): a file with fewer than 100 samples must keep its 7 channels');
end

% 'EEG O2' holds 48 different values, one in its first 100 samples: the
% label says it is a signal, it stays data (issue 989)
EEG = pop_biosig(fullfile(fileparts(which('eeglab.m')), 'sample_data', 'test_data', 'test.edf'));
if EEG.nbchan ~= 16 || ~isempty(EEG.event)
    error('EEGLAB:unittesting', 'Error in biosig2eeglab(): the last EEG channel of test.edf must stay a data channel');
end

% an EEG signal that starts flat (sleep recording): stays data
EEG = pop_biosig(fullfile(binarytestlocation, 'BDF', '5038.edf'), 'blockrange', [0 10]);
if EEG.nbchan ~= 8
    error('EEGLAB:unittesting', 'Error in biosig2eeglab(): the last EEG channel of 5038.edf must stay a data channel');
end

% the BioSemi Status channel is not concerned: 120 events, 256 channels
EEG = pop_biosig(fullfile(binarytestlocation, 'BDF', 'jo1_3.bdf'));
if EEG.nbchan ~= 256 || length(EEG.event) ~= 120
    error('EEGLAB:unittesting', 'Error in biosig2eeglab(): the Status channel of jo1_3.bdf must give 120 events');
end

% A sine wave that stays data and a trigger channel named 'DIG DTRIG' that
% becomes 12 events are tested in sccn/eegprep (tests/fixtures/edf) with
% values from this function: the two recordings could not be added here.

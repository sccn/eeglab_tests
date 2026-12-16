function test_std_precomp_psdboundary
% regression test for sccn/eeglab issue 1035: 'psd' spectrum of continuous
% data with a boundary event, or of two continuous datasets of one subject
tmpdir = tempname; mkdir(tmpdir);
EEG = pop_loadset('eeglab_data.set', fullfile(fileparts(which('eeglab')), 'sample_data'));
EEG = pop_select(EEG, 'channel', 1:4);
EEGNB = EEG;
EEG = pop_select(EEG, 'notime', [3 4]); % inserts a boundary event
if ~any(strcmpi({EEG.event.type}, 'boundary')), error('no boundary event inserted'); end
EEG = pop_saveset(EEG, 'filename', 'bound.set', 'filepath', tmpdir);
chans = {EEG.chanlocs.labels};

% reference: spectopo on each 1 s epoch that does not span the boundary
REF = eeg_regepochs(EEG, 0.5, [0 1]);
ref = zeros(REF.nbchan, 0, REF.trials);
for iTrial = 1:REF.trials
    tmp = spectopo(REF.data(:,:,iTrial), REF.pnts, REF.srate, 'plot', 'off', 'verbose', 'off');
    ref(:,1:size(tmp,2),iTrial) = 10.^(tmp/10);
end

% single trials (std_spec line 376, OK button of pop_precomp)
opts = {'channels', chans, 'recompute', 'on', 'savefile', 'off', 'trialinfo', struct('condition', ''), 'specmode', 'psd', 'logtrials', 'off'};
[X, f] = std_spec(EEG, opts{:}, 'savetrials', 'on');
if ~isequal(size(X), size(ref)), error('wrong size [%s] instead of [%s]', num2str(size(X)), num2str(size(ref))); end
if max(abs(double(X(:))-ref(:))./ref(:)) > 1e-5, error('single trial spectra differ from the reference'); end
if f(1) ~= 0 || abs(f(end)-EEG.srate/2) > 1e-9, error('wrong frequencies'); end

% average of trials (std_spec line 394, Test button of pop_precomp)
Xm = std_spec(EEG, opts{:});
if max(abs(double(Xm(:))-reshape(mean(ref,3),[],1))./reshape(mean(ref,3),[],1)) > 1e-5, error('mean spectrum differs from the reference'); end

% two continuous datasets of the same subject, no boundary event inside
% (eeg_getdatact adds a boundary between them, this stopped with an error too)
EEGA = pop_saveset(EEGNB, 'filename', 'nobound1.set', 'filepath', tmpdir);
EEGB = pop_saveset(EEGNB, 'filename', 'nobound2.set', 'filepath', tmpdir);
X1 = std_spec(EEGA, opts{:}, 'savetrials', 'on');
X2 = std_spec([EEGA EEGB], opts{:}, 'savetrials', 'on', 'trialinfo', struct('condition', {'' ''}));
if size(X2,3) ~= 2*size(X1,3), error('wrong number of epochs for two datasets'); end
if ~isequal(X2(:,:,1:size(X1,3)), X1) || ~isequal(X2(:,:,size(X1,3)+1:end), X1), error('spectra of two datasets differ from those of one'); end

% full STUDY path
[STUDY, ALLEEG] = std_editset([], [], 'name', 'continuous', 'commands', {{'index', 1, 'load', fullfile(tmpdir, 'bound.set'), 'subject', 'S1'}}, 'updatedat', 'off');
[STUDY, ALLEEG] = std_precomp(STUDY, ALLEEG, {}, 'savetrials', 'on', 'recompute', 'on', 'spec', 'on', 'specparams', {'specmode', 'psd', 'logtrials', 'off'});
[STUDY, specdata, freqs] = std_readdata(STUDY, ALLEEG, 'channels', chans(1), 'datatype', 'spec');
if size(specdata{1},1) ~= length(freqs) || length(freqs) ~= length(f), error('wrong size of the spectrum read from the STUDY'); end
rmdir(tmpdir, 's');

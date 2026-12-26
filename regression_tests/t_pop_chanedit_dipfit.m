function tests = t_pop_chanedit_dipfit
% Regression tests for channel location lookup with and without DIPFIT (sccn/eeglab issues 933, 1024).
tests = functiontests(localfunctions);
end

function setupOnce(testCase)
root = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'eeglab');
testCase.applyFixture(matlab.unittest.fixtures.PathFixture(root));
testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root, 'functions'), 'IncludingSubfolders', true));
testCase.TestData.root = root;
testCase.TestData.dipfit = fullfile(root, 'plugins', 'dipfit');
testCase.TestData.EEG = pop_loadset('filename', 'eeglab_data.set', 'filepath', fullfile(root, 'sample_data'));
end

function setup(testCase)
testCase.TestData.path = path;
end

function teardown(testCase)
path(testCase.TestData.path);
end

function testAliasWithoutDipfitGivesClearError(testCase)
removeDipfit();
verifyEqual(testCase, exist('dipfitdefs', 'file'), 0);
message = '';
try
    pop_chanedit(testCase.TestData.EEG, 'lookup', 'standard-10-5-cap385.elp');
catch err
    message = err.message;
end
verifySubstring(testCase, message, 'requires the DIPFIT plugin');
end

function testShippedTemplateWithoutDipfit(testCase)
removeDipfit();
file = fullfile(testCase.TestData.root, 'functions', 'supportfiles', 'Standard-10-5-Cap385_witheog.elp');
EEG = pop_chanedit(testCase.TestData.EEG, 'lookup', file);
verifyNotEmpty(testCase, EEG.chanlocs(1).X);
end

function testAliasWithDipfit(testCase)
assumeTrue(testCase, isfile(fullfile(testCase.TestData.dipfit, 'dipfitdefs.m')), 'DIPFIT plugin not installed');
addpath(genpath(testCase.TestData.dipfit)); % the plugin startup adds its subfolders too
EEG = pop_chanedit(testCase.TestData.EEG, 'lookup', 'standard-10-5-cap385.elp');
verifyNotEmpty(testCase, EEG.chanlocs(1).X);
end

function testStandard1005DatasetInput(testCase)
assumeTrue(testCase, isfile(fullfile(testCase.TestData.dipfit, 'dipfitdefs.m')), 'DIPFIT plugin not installed');
addpath(genpath(testCase.TestData.dipfit));
names = {'standard_1005.elc', 'standard_1005.ced', ...
    fullfile(testCase.TestData.dipfit, 'standard_BEM', 'elec', 'standard_1005.elc')};
results = cell(size(names));
for k = 1:numel(names)
    EEG = pop_chanedit(testCase.TestData.EEG, 'lookup', names{k});
    idx = find(strcmpi({EEG.chanlocs.labels}, 'FPz'), 1);
    verifyNotEmpty(testCase, idx);
    verifyEqual(testCase, EEG.chanlocs(idx).X, 88.247, 'AbsTol', 1e-3);
    verifyEqual(testCase, EEG.chanlocs(idx).Y, -0.1123, 'AbsTol', 1e-3);
    verifyEqual(testCase, EEG.chanlocs(idx).Z, -1.713, 'AbsTol', 1e-3);
    verifyEqual(testCase, EEG.chanlocs(idx).theta, 0.0729, 'AbsTol', 1e-3);
    verifyEqual(testCase, EEG.chaninfo.nosedir, '+X');
    verifyEqual(testCase, EEG.chaninfo.originalnosedir, '+Y');
    results{k} = EEG;
end
verifyTrue(testCase, isequaln(results{1}.chanlocs, results{2}.chanlocs));
verifyTrue(testCase, isequaln(results{1}.chanlocs, results{3}.chanlocs));
end

function testStandard1005ChanlocsInput(testCase)
assumeTrue(testCase, isfile(fullfile(testCase.TestData.dipfit, 'dipfitdefs.m')), 'DIPFIT plugin not installed');
addpath(genpath(testCase.TestData.dipfit));
baseEEG = testCase.TestData.EEG;
idx = find(strcmpi({baseEEG.chanlocs.labels}, 'FPz'), 1);
verifyNotEmpty(testCase, idx);
names = {'standard_1005.elc', 'standard_1005.ced', ...
    fullfile(testCase.TestData.dipfit, 'standard_BEM', 'elec', 'standard_1005.elc')};
allLocs = cell(size(names));
for k = 1:numel(names)
    [locs, info] = pop_chanedit(baseEEG.chanlocs, baseEEG.chaninfo, 'lookup', names{k});
    verifyEqual(testCase, locs(idx).X, 88.247, 'AbsTol', 1e-3);
    verifyEqual(testCase, locs(idx).Y, -0.1123, 'AbsTol', 1e-3);
    verifyEqual(testCase, locs(idx).Z, -1.713, 'AbsTol', 1e-3);
    verifyEqual(testCase, locs(idx).theta, 0.0729, 'AbsTol', 1e-3);
    verifyEqual(testCase, info.nosedir, '+X');
    verifyEqual(testCase, info.originalnosedir, '+Y');
    allLocs{k} = locs;
end
verifyTrue(testCase, isequaln(allLocs{1}, allLocs{2}));
verifyTrue(testCase, isequaln(allLocs{1}, allLocs{3}));

locsOnly = pop_chanedit(baseEEG.chanlocs, 'lookup', 'standard_1005.elc');
verifyEqual(testCase, locsOnly(idx).X, 88.247, 'AbsTol', 1e-3);

[~, infoElp] = pop_chanedit(baseEEG.chanlocs, baseEEG.chaninfo, 'lookup', 'standard-10-5-cap385.elp');
verifyEqual(testCase, infoElp.nosedir, '+X');
verifyFalse(testCase, isfield(infoElp, 'originalnosedir'));
end

function testStandard1005NoSecondTurn(testCase)
assumeTrue(testCase, isfile(fullfile(testCase.TestData.dipfit, 'dipfitdefs.m')), 'DIPFIT plugin not installed');
addpath(genpath(testCase.TestData.dipfit));
names = {'standard_1005.elc', 'standard_1005.ced'};
for k = 1:numel(names)
    EEG1 = pop_chanedit(testCase.TestData.EEG, 'lookup', names{k});
    EEG2 = eeg_checkset(EEG1);
    verifyTrue(testCase, isequaln(EEG1.chanlocs, EEG2.chanlocs));
end
end

function testStandard1005PreservesDipfitTransform(testCase)
assumeTrue(testCase, isfile(fullfile(testCase.TestData.dipfit, 'dipfitdefs.m')), 'DIPFIT plugin not installed');
addpath(genpath(testCase.TestData.dipfit));
names = {'standard_1005.elc', 'standard_1005.ced'};
for k = 1:numel(names)
    EEG = testCase.TestData.EEG;
    EEG.dipfit.coord_transform = [0 0 0 0 0 -pi/2 1 1 1];
    EEG = pop_chanedit(EEG, 'lookup', names{k});
    verifyEqual(testCase, EEG.dipfit.coord_transform(6), -pi/2, 'AbsTol', 1e-12);
end
end

function removeDipfit
% Take every folder providing dipfitdefs off the path (restored by teardown).
found = which('dipfitdefs');
while ~isempty(found)
    rmpath(fileparts(found));
    found = which('dipfitdefs');
end
end

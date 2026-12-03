function tests = binary_pop_biosig_wrapperTest
tests = functiontests(localfunctions);


function test_test_pop_biosig(~)
test_pop_biosig

function test_test_pop_biosig_timerange(~)
test_pop_biosig_timerange
close

function test_test_pop_biosig_lastchannel(~)
test_pop_biosig_lastchannel

function test_pass_edfplusd_boundaries(~)
pass_edfplusd_boundaries

function test_pass_edfplus_annotations(~)
pass_edfplus_annotations

import sys
import os
from .util import get_test_ensembles


sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'CCCma_tools', 'ensemble'))
from canesm import CanESMensemble, CanESMsetup


def test_build():
    """
        Setup continuous test run, failing if executables don't get compiled
    """

    # get all the ci ensembles, and loop through, submitting each one
    for ensemble in get_test_ensembles():
        ens = ensemble.ensemble

        # setup and submit
        ens.submit_ensemble = True
        ens.setup_ensemble()

        # get information on the ONE job (hard coded), a loop should be added if more ensemble members are added
        job = ens.jobs[0]

        if job.config == 'ESM':
            exes = {'ab':
                        { 'exists' : False, 'location' : 'runpath' },
                    'cpl.exe': 
                        { 'exists' : False, 'location' : 'runpath' },
                    '_nemo.exe': 
                        { 'exists' : False, 'location' : 'ccrnsrc' }}
        elif job.config == 'AMIP':
            exes = {'ab':
                        { 'exists' : False, 'location' : 'runpath' },
                    'cpl.exe': 
                        { 'exists' : False, 'location' : 'runpath' }}
        elif job.config == 'OMIP':
            exes = {'_nemo.exe': 
                        { 'exists' : False, 'location' : 'ccrnsrc' }}
        else:
            raise ValueError('unrecognized runmode')

        # check that the execs have been produced
        check_for_exes(exes, job)

        # raise error if any failed
        for exe, exe_info in exes.items():
            assert exe_info['exists']

def check_for_exes(exes, job):
    """
        Given a dictionary describing the desired executables, confirm that they have been
        compiled successfully

        Note: we can probably optimize this significantly if this becomes a slow process.
            - most notably, we iterate over the file lists
    """
    for exe, exe_info in exes.items():
        # check what files exist at the desired location
        if exe_info['location'] == 'runpath':
            # should be saved on RUNPATH
            ls_output = job.run_command(f'ls {job.runpath}')
        elif exe_info['location'] == 'ccrnsrc':
            # should be stored in CCRNSRC/executables
            ls_output = job.run_command(f'ls {job.ccrnsrc}/executables')
        else:
            raise ValueError('unsupported executable location!')

        # set exists to True if file exists
        for file in ls_output.stdout.strip().split('\n'):
            if exe in file:
                exe_info['exists'] = True
    

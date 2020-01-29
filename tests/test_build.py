import sys
import os
from .util import get_test_ensembles


sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'CCCma_tools', 'ensemble'))
from canesm import CanESMensemble, CanESMsetup


def test_build():

    # get all the ci ensembles, and loop through, submitting each one
    for ensemble in get_test_ensembles():
        ens = ensemble.ensemble

        # setup and submit
        ens.submit_ensemble = True
        ens.setup_ensemble()

        # get information on the ONE job (hard coded), a loop should be added if more ensemble members are added
        job = ens.jobs[0]

        if job.config == 'ESM':
            exes = {'ab': False, 'cpl.exe': False, '_nemo.exe': False}
        elif job.config == 'AMIP':
            exes = {'ab': False}
        elif job.config == 'OMIP':
            exes = {'_nemo.exe': False}
        else:
            raise ValueError('unrecognized runmode')

        # get list of executables created and check that the necessary ones were built
        result = job.run_command(f'ls {job.runpath}')
        for file in result.stdout.strip().split('\n'):
            for key in exes:
                if key in file:
                    exes[key] = True

        # raise error if any failed
        for key in exes:
            assert exes[key]

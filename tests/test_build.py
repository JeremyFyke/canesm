import sys
import os
from .util import get_test_ensembles


sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'CCCma_tools', 'ensemble'))
from canesm import CanESMensemble, CanESMsetup


def test_build():

    for ensemble in get_test_ensembles():

        ens = ensemble.ensemble
        ens.submit_ensemble = True
        ens.setup_ensemble()

        job = ens.jobs[0]

        if job.config == 'ESM':
            exes = {'ab': False, 'cpl.exe': False, '_nemo.exe': False}
        elif job.config == 'AMIP':
            exes = {'ab': False}
        elif job.config == 'OMIP':
            exes = {'_nemo.exe': False}
        else:
            raise ValueError('unrecognized runmode')

        result = job.run_command(f'ls {job.runpath}')

        # check that all the required executables were created
        for file in result.stdout.strip().split('\n'):
            for key in exes:
                if key in file:
                    exes[key] = True

        for key in exes:
            assert exes[key]

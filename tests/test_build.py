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
            exes = {'atmos':
                        { 'exists' : False, 'location' : 'runpath', 'file_pattern' : 'mc_*_ab.*' },
                    'coupler': 
                        { 'exists' : False, 'location' : 'runpath', 'file_pattern' : 'mc_*_cpl.exe.*'},
                    'ocean': 
                        { 'exists' : False, 'location' : 'ccrnsrc', 'file_pattern' : 'mc_*_nemo.exe' }}
        elif job.config == 'AMIP':
            exes = {'atmos':
                        { 'exists' : False, 'location' : 'runpath', 'file_pattern' : 'mc_*_ab.*' },
                    'coupler': 
                        { 'exists' : False, 'location' : 'runpath', 'file_pattern' : 'mc_*_cpl.exe.*' }}
        elif job.config == 'OMIP':
            exes = {'ocean': 
                        { 'exists' : False, 'location' : 'ccrnsrc', 'file_pattern' : 'mc_*_nemo.exe' }}
        else:
            raise ValueError('unrecognized runmode')

        # check that the execs have been produced
        check_for_exes(exes, job)

        # raise error if any failed
        for exe, exe_info in exes.items():
            assert exe_info['exists'], f'{exe} executable not found! Did compilation fail?????'

def check_for_exes(exes, job):
    """
        Given a dictionary describing the desired executables, confirm that they have been
        compiled successfully
    """
    for exe, exe_info in exes.items():
        # build suitable find command
        #   - '-not xtype l' avoids broken links being returned
        exe_pat = exe_info['file_pattern']
        if exe_info['location'] == 'runpath':
            # should be saved on RUNPATH
            find_cmd = f'find {job.runpath}/ -maxdepth 1 -not -xtype l -name "{exe_pat}"'
        elif exe_info['location'] == 'ccrnsrc':
            # should be stored in CCRNSRC/executables
            find_cmd = f'find {job.ccrnsrc}/executables/ -maxdepth 1 -not -xtype l -name "{exe_pat}"'
        else:
            raise ValueError('unsupported executable location!')

        # check for existence of exec
        find_output = job.run_command(find_cmd)

        # find should have returned output if exe exists
        if find_output.stdout.strip():
            exe_info['exists'] = True
    

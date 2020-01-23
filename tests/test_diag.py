import os
import shutil
import sys
from .util import get_test_ensembles, pause_for_file


sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'CCCma_tools', 'ensemble'))
from canesm import CanESMensemble, CanESMsetup


def check_diag_files(ensemble_info):

    print("boo",flush=True)
    ens = ensemble_info.ensemble
    sha = ensemble_info.sha['diag']['files']
    failed_stages = []
    print("hoo",flush=True)

    # pause until run is finished
    job = ens.jobs[0]
    queue_dir = f'/home/{job.user}/.queue'
    stored_output_dir = os.path.join(queue_dir,".ci_failures")

    print("foo",flush=True)
    for s in sha:
        file = s.replace('{runid}', job.runid)
        print("goo",flush=True)
        file = pause_for_file(job, file, directory=queue_dir)
        for f in file:
            contents = job.load_file(f, directory=queue_dir)
            if not 'Job Successful' in contents:
                # store information on which stage failed
                failed_stages.append(f)
                shutil.move(os.path.join(queue_dir,f),os.path.join(stored_output_dir,f))

    # if a stage didn't produce the 'Job Successful' string, print info and throw exception
    if failed_stages:
        print("***********************************")
        print("     Failed Stages noted!          ")
        print("***********************************")
        print("Unsuccessful stages:")
        for stg in failed_stages:
            print("\t{}".format(stg))
        raise Exception("Failures noted in diags!")

def test_diag_files():
    
    print("Checking diagnostic progress",flush=True)
    ensembles = get_test_ensembles()
    for ens_info in ensembles:
        check_diag_files(ens_info)

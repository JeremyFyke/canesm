import sys
import time
import pandas as pd
import os

sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'CCCma_tools', 'ensemble'))

from canesm import CanESMensemble

setup_file = sys.argv[1]

ens = CanESMensemble.from_config_file(setup_file)
job = ens.jobs[0]

sha = pd.read_csv('sha_tests.txt', delim_whitespace=True, header=None)

# pause until run is finished
events = job.events
run_finished = False
while not run_finished:
    for e in events.Event.values:
        if 'create-dump-job-string' in e:
            run_finished = True
            break
    else:
        print('waiting for output files...')
        time.sleep(60)
        events = job.events

runpath = job.runpath.replace('work', 'sitestore')
for s, file in sha.values:
    file = file.replace('{runid}', job.runid)
    remote_sha = job.run_command(f'sha1sum {file}', setup_env=False, run_directory=runpath)
    remote_sha = remote_sha.stdout.strip().split()[0]
    if s != remote_sha:
        raise ValueError(f'sha from {file} does not match expected')

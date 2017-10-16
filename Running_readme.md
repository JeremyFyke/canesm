# Running CanESM/CanAM from version control

This document describes the basic steps required to run CanESM5/CanAM from Version Control. For
instructions on how to modify the code see [Developing\_readme.md](Developing_readme.md). For more
information on the system and its rationale see [README.md](README.md) and 
[twiki](http://wiki.cccma.ec.gc.ca/~acrnncs/CanESM5_development_guide.pdf).

NB: This document will be updated as the system is modified.

Last updated: NCS, 2017/10/11

## Setting up a run (full instructions)

### One-time setup

It is recommended to run in a production account, not a user account, because your environment must be clean.
If your environment is not clean for the entire duration of the run, it could crash or go haywire. By clean we
mean that `~/.profile` does not source the CCCma environment (and preferably, should be nearly empty). The line 

    . /home/scrd101/generic/sc_cccma_setup_profile

which appears by default in CCCma user accounts MUST be deleted or commented out. You do require access to
one script (setup-canesm). To get this modify `~/.profile` to include the line:

    export PATH=/home/scrd101/canesm_bin_latest:$PATH

(and make sure to log back in or to source ~/.profile). It is suggested that every time you use an account to
start or continue a run, you first verify that "~/.profile" is clean.

You must also make sure that the account that you are using has its SSH keys added to gitlab. If you get prompted
for a password during cloning/setup then this has not been done. Follow 
[these](https://wiki.cmc.ec.gc.ca/wiki/Subscribing_To_Gitlab) instructions to add your keys.

### Setup a new run

These steps are mostly the same for CanESM and CanAM AMIP runs, with differences noted below. As of writing, 
runs have only been done on brooks. Runs on hare should work. Runs on the PPPs are not currently supported.
Everything below assumes you are logged into brooks.

1. **Call `setup-canesm`**

    In the directory where you want to setup the run (normally ~/PRODUCTION/runid), call `setup-canesm`, specifying
    at a minimum the runid and version of the code to use, e.g. (CHANGE at least runid!):

        setup-canesm  ver=3be3649b0 config=AMIP runid=XXX

    where `ver` is a commit/SHA1 checksum from the CanESM5 "super repo" (which will be provided or can be looked for on 
    [gitlab](https://gitlab.science.gc.ca/CanESM/CanESM5)); `config=AMIP` (default) OR `config=ESM` for a coupled run
    and `runid` is the unqiue runid (usually 3 letters for an official run). Your call to `setup-canesm` will:
    - clone the source code (for ver) to a place called RUNID_ROOT, which is the runtime directory on $RUNPATH.
    - extract an example make_job and basefiles for the user to edit as they need.
    - extract a compilation script for the user to compile the source code.
    - create soft links to the `env_setup-file`, and to the CanESM source code in RUNID_ROOT (`CanESM_source_link`) 
    - append an entry to .setup-canesm.log, detailing what you have done.

    for more help and options see:

        setup-canesm -h

    REMEMBER: source the env\_setup\_file as instructed by `setup-canesm` to get an interactive environment:

        . env_setup_file

    If you ever log-off or start up a new terminal, you need to be sure to source this file. This may seem onerous, but
    it is being done to try and ensure that each run in self-contained and repeatable. 

    CAUTION: the environment is particular to one run. To work on another run you should start a clean shell (e.g. `ssh brooks`),
             and source the correct environment for that run. If you work on run "abc" using the environment for run "def" it
             will very likely cause problems (resolving this is an outstanding issue).

    CAUTION: you can also specify a branch as a `ver`. This is dangerous to reproducibility, because branches change in time.
             By using a SHA1 checksum, you are guaranteed to be able to use the exact same code in the future.<br><br>

2. **Create the job string**

    Edit the `make_job` (extracted by `setup-canesm`) and create the job string

        vi make_job_XXX
        ...              # Change start and end dates, etc. runid has been set already by setup-canesm

        ./make_job_XXX   # Create the job string by executing the make_job 

    This is the same as in the old system. This creates a jobstring which is needed for compilation, and which is ultimately 
    submitted to start the run. <br><br>

3. **Compile the executables**

    This is a change from the old system. Executables are currently compiled interactively by the user. `setup-canesm` will have extracted a file called 
  ` compile_XXX` (where XXX is the runid). The user needs to edit this file and insert the name of the jobstring created in step 2 into 
    the variable "MODEL_JOB", e.g.:

        vi compile_XXX      

        MODEL_JOB=XXX_2652m01_2656m12_job  # insert the relevant job name

    After this insertion, execute the compile script to do the compilation:

        ./compile_XXX

    The compilation will take about 20 minutes. The executables are automatically saved with the correct name onto RUNPATH. Once the executables 
    have been created and the correct restarts are available, the jobstring can be submitted to run the job. For information on modifying the
    code and recompiling see [Developing_CanESM_VCS.md](Developing_CanESM_VCS.md). This is an interactive compilation. The compilation job
    may prompt the user for responses to questions.

    PRO-TIP: If you want the job to be submitted automatically after compilation finishes, add to the bottom of you compile script: 

        rsub brooks $MODEL_JOB

    (but in this case you must complete step 4 beforehand).

    NOTE: compilation has changed as we modernize the code and begin to use real makefiles. We are currently in a transition period, but ultimately
    the new system should be significantly faster and provide more functionality and flexibility for developers. <br><br>

4. **Save restarts to RUNPATH**

    As before, users are responsible for making sure they have the correct restarts saved on RUNPATH for their run. At present there is no
    "hacker job" to setup restarts. All runs are being continued off restarts existing on disk. 

    For example, to copy over restarts from an old run, change the definitions of `runid` and `date` below and execute the lines below:
   
    a. For AMIP runs:

        runid_in=amip01_ad07b02_xc40   # this is a well established AMIP run
        runid_out=XXX                  # this is the runid for your run
        date_in=2002_m12               # input run restart date         
        date_out=2002_m12              # your run restart date (currently the same)

        access x mc_${runid_in}_${date_in}_an; save x mc_${runid_out}_${date_out}_an ; release x
        access x mc_${runid_in}_${date_in}_rs; save x mc_${runid_out}_${date_out}_rs ; release x
        access x mc_${runid_in}_${date_in}_cplrs.tar ; save x mc_${runid_out}_${date_out}_cplrs.tar ; release x

    b. For a coupled model:

        runid_in=ccpl03-07b02_xc40v2        # this is a well established ESM run
        runid_out=XXX                       # this is the runid for your run
        date_in=2651_m12                    # input run restart date         
        date_out=2651_m12                   # your run restart date (currently the same)

        access x mc_${runid_in}_${date_in}_an; save x mc_${runid_out}_${date_out}_an ; release x
        access x mc_${runid_in}_${date_in}_rs; save x mc_${runid_out}_${date_out}_rs ; release x
        access x mc_${runid_in}_${date_in}_cplrs.tar ; save x mc_${runid_out}_${date_out}_cplrs.tar ; release x
        access x mc_${runid_in}_${date_in}_nemors.tar ; save x mc_${runid_out}_${date_out}_nemors.tar ; release x
    <br>

5. **Submit the job**


    As before, e.g.:

        rsub brooks XXX_2652m01_2656m12_job

    Note that you MUST have sourced the correct environment (see step 1) to have access to rsub. <br><br>

6. **Record the run in the database**

    Currently this must be done manually, but will be automated in future. Edit the relevant table 
    [on twiki](http://wiki.cccma.ec.gc.ca/twiki/bin/view/Main/CanESM5DevRuns), starting a new one if required.<br><br>

## Continue an existing run

  This is similar to the procedure before. That is, modify the dates in the `make_job` and create a new jobstring and
  submit this. 

  CAUTION:
  One thing to be aware of is that you must ensure you are in the correct environment for your rund. That
  is, you should start off in a clean shell, and then source the `env_setup_file` for your run 
  (as in step 1 above). A quick check is to do `which rsub`. If `rsub` is found, it means that you are not in a clean
  environment. In this case make sure that `~/.profile` is clean, and spawn a new shell with e.g. `ssh brooks`.


## Quickstarting a run:

If this is your first time read the full instructions below. For quick reference:

1. Go to PRODUCTION/runid and setup, changing runid e.g.:

        setup-canesm  ver=3be3649b0 config=AMIP runid=XXX
        . env_setup_file
   
2. Edit the make_job and create the string

        ./make_job_XXX

3. Modify the MODEL_JOB variable and execute the compile script:

        ./compile_XXX

4. Ensure correctly named restarts are saved.

5. Submit the job

        rsub brooks XXX_2652m01_2656m12_job

6. Record the run on [twiki](http://wiki.cccma.ec.gc.ca/twiki/bin/view/Main/CanESM5DevRuns)


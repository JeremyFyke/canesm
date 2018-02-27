# Running CanESM/CanAM from version control

## Latest updates

Last updated: NCS, 2017/12/15

- a fresh shell is no longer required. You can use a single shell and reliably move
  between different environments just by sourcing `env_setup_file`
- Note, you still need to use the correct environment for each run. If you try to rsub a j
  ob which has a runid that does not match the environment, you will see an abort.
- code is now being placed on /home/ords (no relevance to most users)
- diagnostics with xfer job can now be run on ppp.
- compilation scripts have been updated to ask no questions (force recompile) and to be faster
- compilation scripts produce log files under `.compile-canesm*`
- CanDIAG does an "incremental compile". Only changed code is compiled. Unchanged code/libraries are linked to
  a reference version.
- setup, compile, and submit a run straight out of VCS in one step using `setup-canesm -a`

## Introduction

This document describes the basic steps required to run CanESM5/CanAM from Version Control. For
instructions on how to modify the code see [Developing\_readme.md](Developing_readme.md). For more
information on the system and its rationale see [README.md](README.md) and
[twiki](http://wiki.cccma.ec.gc.ca/~acrnncs/CanESM5_development_guide.pdf).

NB: This document will be updated as the system is modified.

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

These steps are mostly the same for CanESM and CanAM AMIP runs, with differences noted below. Setup is done
on hare or brooks.

1. **Call `setup-canesm`**

    In the directory where you want to setup the run (normally ~/PRODUCTION/runid), call `setup-canesm`, specifying
    at a minimum the runid and version of the code to use, e.g. (CHANGE at least runid and ver!):

    AMIP:

        setup-canesm  ver=ABC config=AMIP runid=XXX

    Coupled:

        setup-canesm  ver=ABC config=ESM runid=XXX

    where `ver` is a commit/SHA1 checksum from the CanESM5 "super repo" (which will be provided or can be looked for on
    [gitlab](https://gitlab.science.gc.ca/CanESM/CanESM5) or you could use the branch name such as develop_canesm, but
    using a SHA1 is better for reproducibility, since branches change in time);
    `config=AMIP` (default) OR `config=ESM` for a coupled run
    and `runid` is the unique runid (usually 3 letters for an official run). Your call to `setup-canesm` will:
    - clone the source code (for ver) to a place called RUNID_ROOT, now in /home/ords/.
    - extract an example make_job and basefiles for the user to edit as they need (for both the model and diagnostics).
    - extract a compilation script for the user to compile the source code.
    - create soft links to the `env_setup-file`, and to the CanESM source code in RUNID_ROOT (`CanESM_source_link`)
    - append an entry to .setup-canesm.log, detailing what you have done.

    For more help and options see:

        setup-canesm -h

    REMEMBER: source the env\_setup\_file as instructed by `setup-canesm` to get an interactive environment:

        . env_setup_file

    If you ever log-off or start up a new terminal, you need to be sure to source this file. This may seem onerous, but
    it is being done to try and ensure that each run in self-contained and repeatable.

    NOTE: you no longer need a clean shell for each run. So long as you source the correct env_setup_file you are good to go.

    NOTE: `setup-canesm` will optionally compile, save restarts and submit the job for you (see options -a, -c)

    CAUTION: you can specify a branch as a `ver`. This is somewhat dangerous to reproducibility, because branches change in time.
             By using a SHA1 checksum, you are guaranteed to be able to use the exact same code in the future.<br><br>

2. **Create the job string**

    Edit the `make_job_XXX` (extracted by `setup-canesm`) and create the job string

        vi make_job_XXX
        ...              # Change start and end dates, etc. runid has been set already by setup-canesm

        ./make_job_XXX   # Create the job string by executing the make_job

    This is the same as in the old system. This creates a jobstring which is needed for compilation, and which is ultimately
    submitted to start the run. <br><br>

3. **Edit diagnostic make job file**

    Edit the `make_diag_job_XXX` (extracted by `setup-canesm`).

        vi make_job_XXX
        ...              # Change `rtdiag_start_year`, `with_rtd`, `with_diag`, `with_time_series` and other parameters.

    Set `with_rtd=1` as AGCM run-time diagnostics are typically needed. Don't forget to set the the correct value of
    the `year_rtdiag_start` parameter to indicate the first year of the simulation.

    Set `with_diag=1` if you want to run AGCM diagnostics. The diagnostic string will run each year on ppp.

    Set `with_time_series=1` if you want to create 1-year time series. Merging of yearly time series is not supported yet.

    No need to modify the start and stop parameters as they will be substituted automatically.


4. **Save restarts to RUNPATH**

    As before, users are responsible for making sure they have the correct restarts saved on RUNPATH for their run. At present there is no
    "hacker job" to setup restarts. All runs are being continued off restarts existing on disk. `setup-canesm` will extract the script
    `save_restart_files_runid`, which you can execute to save the default restarts (modify as appropriate).<br><br>


5. **Compile the executables and submit the job**

    This is a change from the old system. Executables are currently compiled interactively by the user. `setup-canesm` will have extracted a file called
  ` compile_XXX` (where XXX is the runid). Execute the compile script to do the compilation, specifying the model job as the first command line argument:

        ./compile_XXX XXX_2652m01_2656m12_job

    The compilation will take about 20 minutes. The executables are automatically saved with the correct name onto RUNPATH. Once the executables
    have been created and the correct restarts are available, the jobstring can be submitted to run the job. For information on modifying the
    code and recompiling see [Developing_CanESM_VCS.md](Developing_CanESM_VCS.md). This is an interactive compilation. The compilation job
    may prompt the user for responses to questions.

    NOTE: compilation has changed as we modernize the code and begin to use real makefiles. We are currently in a transition period, but ultimately
    the new system should be significantly faster and provide more functionality and flexibility for developers. <br><br>

    If you want the job to be submitted automatically after compilation finishes, add to the bottom of you compile script:

        rsub brooks $MODEL_JOB

    You could alternatively do this as:

        ./compile_XXX XXX_2652m01_2656m12_job ; rsub brooks XXX_2652m01_2656m12_job

    Note that you MUST have sourced the correct environment (see step 1) to have access to rsub. <br><br>

    **TIP**: When debugging AGCM code, it is useful to go directly to the build directory
<<<<<<< HEAD
    
        cd /home/ords/crd/ccrn/$USER/$runid/code/build/agcm/build/
    
    There should be a makefile created by the compilation script. After modifying your code, you can do the following:
    
=======

        cd /home/ords/crd/ccrn/$USER/$runid/code/build/agcm/build/

    There should be a makefile created by the compilation script. After modifying your code, you can do the following:

>>>>>>> origin/canam-32bit
        release mc_${runid}_${rsyear}_m12_ab    # remove the existing model binary, if it exists
        make                                    # create a new model binary
        save mc_${runid}_${rsyear}_m12_ab mc_${runid}_${rsyear}_m12_ab # save the binary in $RUNPATH
        release mc_${runid}_${rsyear}_m12_ab    # clean up again
<<<<<<< HEAD
    
    If only a few subroutines are modified, the compilation process should take much less time. 
    When testing compilation flags, they can be modified in `makefile` (search for FFLAGS variable).
    Please note that after changing the compilation flags, a clean recompile may be required:
    
        make clean
        
    After that, repeate the above steps.
    
5. **Record the run in the database**
=======
>>>>>>> origin/canam-32bit

    If only a few subroutines are modified, the compilation process should take much less time.
    When testing compilation flags, they can be modified in `makefile` (search for FFLAGS variable).
    Please note that after changing the compilation flags, a clean recompile may be required:

        make clean

    After that, repeat the above steps.

6. **Record the run in the database**

    Currently this must be done manually, but will be automated in future. Edit the relevant table
    [on twiki](http://wiki.cccma.ec.gc.ca/twiki/bin/view/Main/CanESM5DevRuns), starting a new one if required.<br><br>

## Continue an existing run

  This is similar to the procedure before. That is, modify the dates in the `make_job` and create a new jobstring and
  submit this.

  CAUTION:
  One thing to be aware of is that you must ensure you are in the correct environment for your runid. That
  is, you should source the `env_setup_file` for your run   (as in step 1 above). A quick check is to do `which rsub`.

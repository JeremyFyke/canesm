# Overview and resources

CanESM5 has been ported to compile with the GNU compiler, and a Docker container established.

At the time of writing, the relevant CanESM5 branch is `gcc-compile`. 

The code has been tested on the Compute Canada Cedar cluster. This requires converting the Docker
container to singularity, and also interacting with the SLURM workload manager. There are several
other customizations to sequencing required to run on Compute Canada. 

This document provides an overview of these procedures. 

We are going to use the space `~/project/$USER` to store some persistent data. You may changes this if you so desire (e.g. to `~/scratch`).

**NB: Only a small number of model configurations are made available. There is no support whatsoever available for using CanESM. We do not certify that
the code runs correctly. This is strictly an alpha testing project with no guarantees whatsoever.**

# Basic requirements

- Recursively clone the CanESM source code and checkout the `gcc-compile` branch.

```
    cd ~/project/$USER
    git clone --recursive https://gitlab.com/cccma/canesm
    cd canesm

    # Use a utility script to checkout the same branch across submodules
    CCCma_tools/tools/git-scheckout gcc-compile
```

- Build the singularity image from the Docker Hub image (should be done in project space), In order to
  build the container, you might have to create an interactive session on a compute-node first:

```
    # start an interactive session and go to a tmpdir 
    salloc --time=1:0:0 --constraint=cascade --nodes=1 --ntasks-per-node=1 --mem-per-cpu=5000
    cd $SLURM_TMPDIR

    # Build the image, then copy it back
    singularity build canesm-docker_latest.sif docker://swartn/canesm-docker
    mv canesm-docker_latest.sif ~/project/$USER
    exit
```

- Download the input data for the basic model configuration required, e.g.:

```
    cd ~/project/$USER
    mkdir -p canesm_input_data/canesm5_piControl_config
    cd canesm_input_data/canesm5_piControl_config
    wget ftp://ftp.cccma.ec.gc.ca/pub/CCCMA/nswart/canesm5_piControl_config/*
```

# Compiling the source code

Compiling the source code requires launching an interactive session, running the singularity container, and then compiling and saving the model executables.

- Launch an interactive session, move to a tmp directory, and launch an interactive singularity container from the image built earlier:

```
    salloc --time=1:0:0 --constraint=cascade --nodes=1 --ntasks-per-node=8 --mem-per-cpu=5000
    cd $SLURM_TMPDIR
    singularity shell --cleanenv -B /home -B /project -B /scratch -B /localscratch ~/project/$USER/canesm-docker_latest.sif
```

- Copy in the source code and compile the model using the provided utility script:

```
    # Alternatively, reclone. It might be faster given how slow ~/project is!
    cp -rp ~/project/$USER/canesm . 
 
    # Compile the code with the utility script provided 
    canesm/CCCma_tools/tools/container_tools/compile_cedar

    # Copy the executables for later usage
    mv canesm_exes ~/project/$USER
```

- Note, in the above step, any compilation time settings must be applied before compilation. The most obvious are the mpi size to be used for CanAM, which
  is set in `canesm/CanAM/build/cppdef_sizes.h` with the variable `_PAR_NNODE_A`. By default this should be `16`. The `cppdef_config.h` file defines the model
  configuration being used for CanAM. This varies between runs and setups. The default is for the piControl run.

# Running a job

The runtime configuration of the model must match the compilation options, input data, and so on. The model is run in batch mode, within the singularity container.
One often configured setting is the runtime of the model. This must match between CanNEMO and CanAM. The number of CanNEMO steps is specified in the NEMO `namelist`
file (see input files). For CanESM5, the nemo timestep is 1 hour, and the number of steps is specified in hours (e.g. 8760 steps for 1 year). In the AGCM, the
timers are configured both by the date in the restart (known as kstart), and by the `kfinal` value given in the namelist file `modl.dat`. The default restart 
`kstart` value is `194436960` (which corresponds to 31 December 5549). In CanESM the CanAM timestep is 15 minutes. The desired `kfinal` value can be set in 
modl.dat as `4 x 24 x 365 x year_end`, where `year_end` corresponds to the end date of the simulation (shorter periods can also be run). Below we rely on the
default values having been set correctly.

- Launch the run in a batch session (batch jobs must be launched from `~/scratch`):

```
   cd ~/scratch

   # If needed, copy this file and modify it for your case.
   sbatch ~/project/$USER/canesm/CCCma_tools/tools/container_tools/batch_run_cedar
```

- The outputs will appear in `~/scratch/canesm_output_XXX` where `XXX` is the SLURM jobid.








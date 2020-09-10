# Overview and resources

CanESM5 has been ported to compile with the GNU compiler, and a Docker container established.

At the time of writing, the relevant CanESM5 branch is `gcc-compile`. The CanESM source code is at:

The code has been tested on the Compute Canada Cedar cluster. This requires converting the Docker
container to singularity, and also interacting with the SLURM workload manager. There are several
other customizations to sequencing required to run on Compute Canada. This document provides an
overview of these procedures.

We are going to use the space `~/project/$USER` to store some persistent data. You may changes this if you so desire (e.g. to `~/scratch`).

# Basic requirements

- Recursively clone the CanESM source code and checkout the `gcc-compile` branch (can be done in ~/).

    git clone -- recursive https://gitlab.com/cccma/canesm
    cd canesm
    git checkout gcc-compile

- Build the singularity image from the Docker Hub image (should be done in project space), In order to
  build the container, you might have to create an interactive session on a compute-node first:

    # start an iunteractive session and go to a tmpdir 
    salloc --time=1:0:0 --constraint=cascade --nodes=1 --ntasks-per-node=1 --mem-per-cpu=5000
    cd $SLURM_TMPDIR

    # Build the image, then copy it back
    singularity build canesm-docker_latest.sif docker://swartn/canesm-docker
    mv canesm-docker_latest.sif ~/project/$USER
    exit

- Download the input data for the basic model configuration required, e.g.:
    cd ~/project/$USER
    wget ftp://ftp.cccma.ec.gc.ca/pub/CCCMA/nswart/canesm5_piControl_config/*

-  
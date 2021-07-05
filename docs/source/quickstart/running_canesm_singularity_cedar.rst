********************************************************
 Running CanESM on Compute Canada / Cedar (Singularity)
********************************************************

Overview and resources
######################

This document provides instructions for running the CanESM5 model on the
Compute Canada machine *Cedar*. It is an opinionated guide that suggests a
recommended approach. These instructions are likely relevant to other Compute
Canada systems, but it has not been tested.

To enable external use of the model, ``CanESM`` has been ported to compile with
the GNU compiler, and suitable ``Docker`` and ``Singularity`` containers created.
Tagged versions of the model should have been tested to function on Cedar.
There is no guarantee for non-tagged versions. At the time of writing, the
latest tagged version verfied on Cedar is ``v5.0.9``.

Working with ``CanESM`` on Cedar requires working with `singularity <https://sylabs.io/>`_ and
interacting with the `SLURM workload manager <https://slurm.schedmd.com/documentation.html>`_.
For information on these software, interested readers are directored to the provided links, as
as the `Cedar specific <https://docs.computecanada.ca/wiki/Cedar>`_ and more general 
`Compute Canada <https://docs.computecanada.ca/wiki/Compute_Canada_Documentation>`_ wiki. 

We are going to use the space ``~/project/$USER`` to store some persistent data,
and we'll put some important files in ``$HOME``. You may changes this if you so
desire (e.g. to ``~/scratch``, but note that this space is temporary and
periodically deleted).

For setting up a model run, we are going to use the ``~/scratch`` space, which is
temporary space that can handle lots of data (note, data here will be deleted
after 60 days or so). For ``CanESM``, we often use the concept of a ``RUNID`` as a
unique identifier of an individual run. We normally create a dedicated
directory to work in for each ``RUNID``.

**NB: Only a small number of model configurations are made available. There is
no support whatsoever available for using CanESM. We do not certify that
the code runs correctly. This is strictly an alpha testing project with no guarantees whatsoever.**

Initial Setup (One Time)
########################

Get the source code
*******************

Recursively clone the ``CanESM`` source code and checkout the desired *tag* for
the model. We'll put the source code in our home directory as it is small, we
want to keep it permanently, and home has relatively fast access::

      cd ~/
      # clone the code and the desired submodules
      git clone --recursive https://gitlab.com/cccma/canesm

.. note::  

   you might want to clone from `git@gitlab.com:cccma/canesm.git` instead.
   This will avoid having to enter your password on every push. It requires
   setting up SSH keys and entering your public SSH key into gitlab 
   (`see here <https://docs.gitlab.com/ee/ssh/>`_). 

Once the code is cloned, you should check out an appropriate tag. To see what
tags are available run ``git tag`` within the repository, or check the tags
`on the gitlab repository <https://gitlab.com/cccma/canesm/-/tags>`_. It should be noted
that by convention, tags are created across all sub-repos, as well as the
``canesm`` super-repo. The tags are the most tested versions of ``CanESM`` and 
represent stable versions of the model. However, only tags ``v5.0.9`` and newer are 
suitable to be ran on Cedar, and as of writing this, ``v5.0.9`` is the 
recommended tag for use on Cedar.::

   # checkout the desired tag across the submodules
   cd canesm

   # Use a utility script to checkout the same branch across submodules
   CCCma_tools/tools/git-scheckout v5.0.9

Add Tools to your $PATH
***********************
To help with the setup/development and running of ``CanESM``, it is advised to 
add a few things to your environment.

1. CCCma "*s-scripts*"

   As discussed :ref:`here <The S-Scripts>`,
   these scripts help manage all the sub-repos across the super-repo. To get these, add the
   following to your ``.bashrc`` (or execute every time you log in)::

       export PATH=${PATH}:/path/to/cloned/canesm/CCCma_tools/tools

2. ``setup-containerized-canesm``

   This tool was specifically designed to setup a *self-contained* run, with
   independent source code and a configured "run directory". This tool exists
   at ``/path/to/cloned/canesm/CCCma_tools/container/tools``, which _could_ be added
   to your ``$PATH``. However, that will add _all_ executable scripts in said 
   directory, which could have unintented consequences. As such, the recommended
   solution is to copy or link the file to your ``~/bin`` directory (making sure
   that that directory is on your ``PATH``). For example::

       ln -s /path/to/cloned/canesm/CCCma_tools/container/tools/setup-containerized-canesm ~/bin/

Get the Singularity image (once)
********************************

The model is compiled and run inside a Docker or Singularity container, which
provides all the required dependencies. Using the container alleviates the
need to port the model dependencies to each individual HPC system. It is in
principle possible to compile the model on the native HPC. However, then all
dependencies must be met, including the ESMF library. We do not provide
instructions for this, and assume use of the container. 
  
Singularity is available on Compute Canada machines, is designed for HPC, and
does not significantly degrade performance relative to bare metal, and thus this guide
recommends the use of Singularity - the ``CanESM`` container can be accessed 
`here <https://cloud.sylabs.io/library/cccma/canesm/canesm-singularity>`_ or
by simply executing

.. code-block::

    singularity pull --arch amd64 library://cccma/canesm/canesm-singularity:latest 

Download the Basic required input data
**************************************

The basic input data needed to run CanESM is available on FTP for some
selected experiments. You need to download the data for the experiment that
you want to run. We typically use standard, CMIP define experiment names. The
example below is for the ``piControl`` experiment. This data also contains a
default restart file.

.. code-block::

    cd ~/project/$USER
    mkdir -p canesm_input_data/piControl
    cd canesm_input_data/piControl
    wget ftp://ftp.cccma.ec.gc.ca/pub/CCCMA/nswart/canesm5_piControl_config_04-06-2021/*


The ``pdSST-pdSIC`` experiment from PAMIP is also available at
``ftp://ftp.cccma.ec.gc.ca/pub/CCCMA/nswart/canesm5_pamip_config/``. Forcing
for other CMIP6 experiments can be made available.

Executing a Run
###############
Once you a stored version of ``canesm``, the input data, and the required ``singularity``
image, you are ready to setup your first run. Which can be done by:

1. Setup your run directory
***************************
Provided you've added ``setup-containerized-canesm`` to a suitable location, it can be used to
easily setup a suitable, *self-contained* run directory for a desired ``RUNID``. For details on using
this script, see the interface via ``-h``:

.. code-block::

    $ setup-containerized-canesm -h
    Setup containerized canesm run

    Creates a run directory for the given runid, using the defined repository/version, in the present working directory

    Usage: setup-containerized-canesm [-h] runid=RUNID repo=SOURCE_REPOSITORY version=VERSION

    RUNID                     : the alphanumeric string identifier for the given run.
    SOURCE_REPOSITORY         : the repository address/path that be cloned and used for the run.
    VERSION                   : the commit hash or branch-name to checkout for this run.


For example, to setup a run from ``v5.0.9`` from the main gitlab repository:

.. code-block::

    setup-containerized-canesm runid=canesm-test-run01 repo=git@gitlab.com:cccma/canesm.git version=v5.0.9

which would create a directory name ``canesm-test-run01`` in the ``PWD``, with some useful directories and high level
configuration files, such as ``canesm.cfg``.

*Note:* this script clones down *another* copy of the ``canesm`` source repository within the run directory. This 
is done to allow the user to make changes/develop the source code with out affecting other on-going runs.

2. Configure the run
********************

Once you run directory is setup, navigate into it and modify ``canesm.cfg`` as
necessary for your run. As of writing this only two experiments are supported,
``piControl`` or ``pdSST-pdSIC``, where the former is an ESM simulation using the
ocean, atmosphere, and the coupler, while the latter is an AMIP simulation and
only uses the atmosphere and ocean. To set which run you want, simply set the 
``EXPERIMENT`` variable within ``canesm.cfg``. 

Including ``EXPERIMENT``, the most imporant variables to set are:

- ``CONTAINER_IMAGE``
- ``CC_ACCOUNT``
- ``EXPERIMENT``
- ``INPUT_DIR``
- ``START_YEAR`` 
- ``STOP_YEAR``

Once you have decided on these settings, pull in the necessary configuration files 
by running:

.. code-block::
    bin/config-canesm

which will populate ``${WRK_DIR}/config`` with many different configuration files that 
are used to compile/run the model.

Note that informed/curious users can go into the resulting files in ``config/`` and 
modify them further for their needs - some of the more important settings will
be discussed below. With that said, to simply get one of the two experiments running,
users can leave them as they are.

3. Compile the source code
**************************

COME BACK TO AFTER CREATING A GENERAL COMPILATION PAGE

Compilation settings
********************

Any required compilation time settings must be applied before compilation.
These might include setting the correct cpp keys for the experiment, and
setting the correct model sizes. 

MPI size of CanAM
^^^^^^^^^^^^^^^^^
The number of MPI tasks to be used for CanAM must currently be specified at
compile time. This value  is set in ``canesm/CanAM/build/cppdef_sizes.h`` using
the variable ``_PAR_NNODE_A``. The default value in testing on Cedar was ``32``.
Note this specifies the number of MPI tasks - but CanAM also uses openmp, so
this is not the total number of cores. The total number of cores used is
``_PAR_NNODE_A x OMP_NUM_THREADS``, where ``OMP_NUM_THREADS`` is specified in the
runtime script (see below). Also note, the number of MPI tasks specified must
match with the resources supplied at runtime. 

Model / experiment configuration of CanAM
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

The ``canesm/CanAM/build/cppdef_config.h`` file defines the model configuration
being used for CanAM. This varies between experiments. The default ``cppdef``
files are for the piControl experiment. The nominal procedure is simply to
replace the contents of ``cppdef_config.h`` with that from the relevant file.
Various different ``cppdef`` files can be found in ``canesm/CONFIG/ESM/cppdefs`` or
``canesm/CONFIG/AMIP/cppdefs``, and these can be copied into
``canesm/CanAM/build/cppdef_config.h`` to configure a different experiment. Some
experiments might require modification of ``canesm/CanAM/build/cppdef_sizes.h``
(e.g. free CO2 experiments), however this is less common, and no current
guidance exists for this. Further work will be done to enable more easily
selecting different experiment types (Note, within ECCC machines, cppdefs are
typically specified by the ``runmode`` construct, and the sizes are computed and
set by the compilation script. It might be helpful looking in
``canesm/CONFIG/ESM/canesm.cfg`` to determine the correct ``cppdef`` file to use
for an experiment).

Batch compile the model using utility scripts
*********************************************

Some utility scripts have been developed to assist with compiling the model.
These are examples, not infallible systems. The script
``canesm/CCCma_tools/container/tools/batch_compile_cedar`` will compile the model
automatically as a batch job, and return the executable for later use. Some
basic information must be provided. This information must be supplied in the
file ``canesm.cfg``. An example of this file can be found at
``canesm/CCCma_tools/container/tools/canesm.cfg``. You must edit the paths in
this file to reflect the location where you have put your code, etc. On Cedar,
batch jobs must be launched from ``~/scratch``. The following shows an example of
launching the batch compilation. Note we use a directory called
``canesm-test-run``. This is the RUNID we are using for this run, and this RUNID
appears in the ``canesm.cfg`` configuration file. We can change the RUNID, but
the paths in the configuration file must be adjusted accordingly.

.. code-block:: 

    # Go to the scratch space and make a directory to work in
    cd ~/scratch
    mkdir canesm-test-run   # Note this "runid" is arbitrary. You can use another name.
    cd canesm-test-run

    # Copy in the config file, and edit the paths to point to the correct places. 
    cp ~/canesm/CCCma_tools/container/tools/canesm.cfg .

    # Launch the bash compilation script

    sbatch --account=XXX ~/canesm/CCCma_tools/container/tools/batch_compile_cedar

where ``XXX`` is your account or resource allocation.

You can monitor the progress of this job with ``sq`` command (or ``squeue``). Upon
compeletion, we should expect to see in ``~/scratch/canesm-test-run/bin`` the
three model executables:

.. code-block::

    AGCM
    CPL
    nemo.exe

Interactively compile the source code manually
**********************************************

Compiling the source code manually requires launching an interactive session,
running the singularity container, and then compiling and saving the model
executables. Since we need to singularity container to meet the dependencies,
it is generally not possible to compile Interactively on the cedar headnodes.
Note, users may attempt to compile the model on the native machine with the
container (but this requires compiling all the dependencies including ESMF).

- Launch an interactive session, move to a tmp directory, and launch an
  interactive singularity container from the image built earlier::


   salloc --time=1:0:0 --constraint=cascade --nodes=1 --ntasks-per-node=8 --mem-per-cpu=5000
   cd $SLURM_TMPDIR
   singularity shell --cleanenv -B /home -B /project -B /scratch -B /localscratch ~/project/$USER/singularity_images/canesm-docker_latest.sif


- Copy in the source code and compile the model using the provided utility script::

   # Alternatively, reclone and scheckout gcc-compile. It might be faster given how slow ~/project is!
   cp -rp ~/canesm . 
    
   # Compile the code with the utility script provided. See the script for individual steps. 
   canesm/CCCma_tools/tools/container_tools/compile_cedar

- Remember to copy the executables for later usage, because the ``$SLURM_TMPDIR`` will be deleted after the session ends. e.g::

   mkdir -p ~/project/$USER/canesm_exes/
   cp AGCM CPL nemo.exe ~/project/$USER/canesm_exes/
   
   # exit the container & the interactive session
   exit ; exit 

Running a job
#############

The runtime configuration of the model must match the compilation options,
input data, and so on. The model is run in batch mode, within the singularity
container. Some basic runtime configuration is set in the ``canesm.cfg`` file
(including relevant paths for binaries, input data, outputs, etc). This section
assumes you have edited the ``canesm.cfg`` file appropriately.

Configuring simulation length
*****************************

Note, if you use the ``batch_run_cedar`` script below, the timers will be
configured automatically. The information below is provded to help users
customize the simulation step-size, if they so desire. The specified length of
the simulation must match between CanNEMO and CanAM. 

- The number of CanNEMO steps is specified in the NEMO ``namelist`` file (found
  in the input directory). For CanESM5, the nemo timestep is 1 hour, and the
  number of steps is specified in hours (e.g. 8760 steps for 1 year). 

- In the CanAM, the timers are configured both by the date in the restart
  (known as kstart), and by the ``kfinal`` value given in the namelist file
  ``modl.dat``. The default restart ``kstart`` value is ``194436960`` (which
  corresponds to 31 December 5549). In CanESM the CanAM timestep is 15 minutes.
  The desired ``kfinal`` value can be set in modl.dat as ``4 x 24 x 365 x
  year_end``, where ``year_end`` corresponds to the end date of the simulation
  (shorter periods can also be run, but again, the number of steps must be
  consistent between NEMO and CanAM.)

- Note in CanESM5, CanAM takes 4 steps (15 m each) for each single NEMO
  timestep (1hr each). Coupling occurs every three hours, which is 3 NEMO
  timesteps and 12 CanAM steps. Below we rely on the default values having been
  set correctly. If the timers in model.dat and namelist are not set correctly,
  the run with not work.

Launching a batch run
*********************

- Launch the run in a batch session (batch jobs must be launched from ``~/scratch``)::

   cd ~/scratch/canesm-test-run

   # Assume that canesm.cfg is here, and the paths are configured appropriately. The executables must be pre-compiled and available in
   # $BIN_DIR

   # If needed, copy this file and modify it for your case. Submit to the queue with `sbatch`.
   sbatch --account=XXX ~/canesm/CCCma_tools/tools/container_tools/batch_run_cedar

  where ``XXX`` is your account or resource allocation.

- The outputs will appear in the location defined in ``canesm.cfg`` by thge
  variable ``OUTPUT_DIR``. These are unpacked raw model history files on tiles.

Launching an interactive run
****************************

- As with compilation, users can launch an interactive batch session, and then
  run the model interactively. Simply start the batch session with the
  appropriate resources, copy in the inputs and executables, start the
  container, and run the model. This might look something like::

   cd ~/scratch

   # Launch interactive session
   salloc --time=1:0:0 --constraint=cascade --nodes=1 --ntasks-per-node=48 --mem-per-cpu=1000
   
   # Move to SLURM_TMPDIR to run, since ~
   cd $SLURM_TMPDIR
   
   # Copy in the input files and executables
   cp ~/project/$USER/canesm_input_data/piControl/* .
   cp ~/project/$USER/canesm_exes/* .                  # must have AGCM, CPL and nemo.exe
   
   # Load the correct modules
   module load StdEnv/2016.4 nixpkgs/16.09 gcc/7.3.0 mpich/3.2.1 netcdf-fortran/4.4.4
   module unload intel openmpi
   
   # Create a conf. file that allows us to run the model in multiple program multiple data mode. 
   # SLURM does not support this very well. Note the specification of CPUs for each exe. The total
   # number cannot exceed the resource request.
   
   CONTAINER_IMAGE=~/project/$USER/singularity_images/canesm-docker_latest.sif
   
   echo -e "0-15 singularity exec -B /localscratch ${CONTAINER_IMAGE} ./AGCM \n 16 singularity exec -B /localscratch ${CONTAINER_IMAGE} ./CPL \n 17-41 singularity exec -B /localscratch ${CONTAINER_IMAGE} ./nemo.exe" > run.conf
   
   # Launch the run
   export OMP_NUM_THREADS=1
   time srun -n 42 -l --multi-prog run.conf 

Post-processing model data
##########################

- Creating usable output from the raw model history files requires several
  steps (repacking, joining tiles, computing diagnostics, converting to
  timeseries, and finally conversion to CMOR compliant NetCDF). Within ECCC,
  this is achieved by a diagnostic string, which comprises many jobs, and
  relies on several pieces of software, including the CanAM diagnostics package
  (CanDIAG). At this time, this processing pipeline has not been ported to
  Cedar, but work is ongoing.

  An interim series of diagnostics has been put it place to provide a basic level
  of usable netcdf output from the model. In summary:

- ``canesm/CCCma_tools/container/tools/batch_diag_cedar`` is a batch script that
  will run these diagnostics. This is automatically launched by
  ``batch_run_cedar`` at the end of each year of simulation, but it can also be
  submitted by itself, if the output is available.
- ``canesm/CCCma_tools/container/tools/basic_diag`` is the underlying diagnostics
  script that will:

    - rebuild the NEMO NetCDF files from individual tiles to global files (via
      ``rebuild_nemo.exe``).
    - rebuild the CanAM CCCma binary formatted output from individual tiles to
      global files (via ``candiag_mwe.exe``).
    - Compute monthly mean 2D variables output in NetCDF (via
      ``candiag_mwe.exe``).
    - Use modified CCCma diagnostic recipes to compute monthly mean 3D
      temperature and wind fields (via ``temp_recipe`` and ``winds_recipe``).
    - Convert the 3D CCCma binary files to NetCDF format, using the
      ``ccc2nc_linux`` utility (note, this is currently not compiled, and a
      container-compatiable compiled version can temporarily be obtained from:
      ``ftp://ftp.cccma.ec.gc.ca/pub/CCCMA/nswart/ccc2nc_linux``, and placed in the
      run bin directory)   
  

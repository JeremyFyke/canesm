*************************************************************
 Running CanESM on Compute Canada / Niagara (imsi/bare metal)
**************************************************************

Overview and resources
######################

This document provides instructions for running the CanESM5 model on the
Compute Canada machine *Niagara*, using bare metal (no container). This
guide is relying on a model configuration system in development called
*imsi*. 

To get a pre-installed, stable version of imsi, and some required modules:

.. code-block:: bash

    module load git
    module load python/3.9.8
    source /project/p/cp4c/cp4c/pyenvs/pyenv-imsi-cp4c-0.3/bin/activate


You may also install imsi yourself (see `imsi repo <https://gitlab.com/cccma/imsi>`_).
Read the `imsi documentation <https://imsi.readthedocs.io/en/latest/?version=latest>`_ to get an
overview of how the tools work.

Setup a piControl run
#####################

Navigate to your scratch space and setup a new piControl run as follows:

.. code-block:: bash
    
    cd $SCRATCH
    imsi setup --repo=git@gitlab.com:cccma/canesm.git --ver=v5.1_cp4c --exp=cmip6-piControl --model=canesm51_p1 --runid=imsi-test


Change into the run directory and build the executables:


.. code-block:: bash
    
    cd imsi-test
    imsi build

Save the default restart files:

.. code-block:: bash
    
    ./save_restart_files.sh

Submit the run to the batch queue:

.. code-block:: bash
    
    imsi submit

This run will complete a year, and output will appear by year in the `output` directory.

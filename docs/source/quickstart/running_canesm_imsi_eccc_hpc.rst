******************************************************** 
 Running CanESM on ECCC U2 using imsi
********************************************************

.. TODO: consider splitting this page

.. contents::
   :local:
   :depth: 1

Overview and resources
######################

This document provides instructions for running the CanESM model on the
ECCC HPC systems using IMSI. 

Read the `imsi documentation <https://imsi.readthedocs.io/en/latest/?version=latest>`_ to get an
overview of how the tools work.

Accessing IMSI Commands
-------------------------

To activate the IMSI CLI environment:

.. code-block:: bash

    source /home/scrd102/cccma_libs/imsi/latest/bin/activate

.. note::

   **Versions will change**.
   The above command gives you access to the latest version of imsi, but this will change over time.
   Look at environments deployed beside the ``latest`` softlink for specific version, or
   refer to ``IMSI_VENV`` from your run's ``config/shell_parameters`` if you want to use the same env
   originally used on the run.

You may also install imsi yourself (not recommended unless you are an imsi developer, see `imsi repo <https://gitlab.com/cccma/imsi>`_).


Setup a test run
##################

Navigate to your scratch space (ords or sitestore is good since all code is kept in the setup directory) and setup a new piControl run as follows:

.. code-block:: bash
    
    imsi setup --repo=git@gitlab.science.gc.ca:CanESM/CanESM5.git --ver=<branch-name> --exp=<experiment-name> --model=<model-name> --runid=<unique-runid>

where you should set the desired branch and appropriate model and experiment
names. Use `imsi list` or see :ref:`here <Supported Models/Experiments>` for details on how
to query what models/experiments are available for your repo/version. Be sure to specify a unique runid,
that won't clash with other users, and keep it below 20 characters. Using initials is good. 
e.g. ``--runid=ncs-hist-tst-01``

.. note::
   You can use **imsi setup-menu**  instead of `setup`, to select options from a menu, 
   based on a curated set of on disk repositories. See `imsi setup-menu -h` for details.

If all goes right, you'll eventually see:

.. code-block:: bash

   IMSI setup complete. You can now:

                    cd <runid>
   to continue with configuration/compilation/submission, see:
                    imsi -h

So follow the directions and build the executables (or see `here <#how-to-alter-develop-configurations>`_
to make config modifications prior):

.. code-block:: bash
    
    imsi build

Save the configured restart files:

.. code-block:: bash
    
    imsi save-restarts

Submit the run to the batch queue:

.. code-block:: bash
    
    imsi submit

By default, ``imsi`` will work with ``maestro``, so this will launch the imsi
maestro suite, which has the same structure as the regular maestro suite.
To monitor a run, you can ``export SEQ_EXP_HOME=$(pwd)/sequencer`` and use ``xflow`` as per normal, 
or chain together via:

.. code-block:: bash

   export SEQ_EXP_HOME=$(pwd)/sequencer; xflow

As `another` option, you can make use of `imsi status <https://imsi.readthedocs.io/en/latest/usage.html#monitoring-a-run>`_

.. code-block:: bash

   imsi status

or, if you're using the ensemble tool, use ``imsi ensemble --config-path={ensemble-config.yaml} status`` to see the status of various jobs in your simulation.


Supported Models/Experiments
############################

In order to see what models/experiments are supported, you can utilize ``imsi
list``. You can either call it from within a setup run directory, or
you can utilize ``--repo /path/to/repo`` to query a specific on-disk repo.
See ``imsi list -h`` for additional details, but simply put:

.. code-block:: bash

    imsi list

or

.. code-block:: bash

   imsi list --repo /path/to/repo 

which will give you output about the supported options in the provided repo!

.. note::

   Both models and experiments are known to ``imsi`` as a "selection". If you'd like to change
   the values used after setting up a run, you can utilize ``imsi set`` to reload the configuration
   for the desired model experiment.

   For example - say you wanted to change to a historical experiment, you could:

   .. code-block::

      imsi set -s experiment_name=cmip6-historical

   Or if you want to change to an amip model/experiment

   .. code-block::

      imsi set -s experiment_name=cmip6-amip -s model_name=canam51_p1 # note the second -s

.. warning::

   Not every experiment supports all models contained in the ``imsi`` configurations. To see what models
   are supported for a given experiment, the final source of truth is the ``supported_models``
   in the experiment config files.

   **Note that if you give an inconsistent set of models and experiments,** ``imsi`` **will tell you the supported options**

How to alter/develop configurations
###################################

Following the directions above, and using supported ``experiment`` and ``model`` combinations, developers and users
can easily setup and launch "canned configurations". However, there will be a time when one wishes
to modify existing configurations to suit their needs or build entirely new experiments, models, post processing
profiles, etc.

To do this, users are directed to the `imsi documentation for common
modifcations <https://imsi.readthedocs.io/en/main/usage.html#modifying-basic-run-parameters>`_, or the more specific links below:

- `changing restarts <https://imsi.readthedocs.io/en/main/usage.html#changing-restarts>`_, ``parent_runid``/``parent_branchtime``
- `altering namelist parameters <https://imsi.readthedocs.io/en/main/usage.html#changing-namelist-parameters>`_
- `changing input files <https://imsi.readthedocs.io/en/main/usage.html#changing-input-files>`_
- `altering diagnostic settings <https://imsi.readthedocs.io/en/main/usage.html#altering-post-processing-settings>`_
- `altering sequencing/resource settings <https://imsi.readthedocs.io/en/main/usage.html#altering-resource-settings>`_
- `adding new experiments and or models <https://imsi.readthedocs.io/en/main/developing_configurations.html#adding-new-models-or-experiments>`_

Notes on model versions
#######################

As of June 2025, ``imsi`` supports multiple versions of ``canesm``, see below for notes on these versions and how
to access them:

* ``v5.1``: 

   * via the ``v5.1.8`` `tag <https://gitlab.science.gc.ca/CanESM/CanESM5/-/tags/v5.1.8>`_

* ``v5.3``:

   * via ``develop_canesm`` on the `central repository <https://gitlab.science.gc.ca/CanESM/CanESM5>`_

* ``v6.0``:

   * via ``v6.0_release`` on the `central repository <https://gitlab.science.gc.ca/CanESM/CanESM5>`_

    .. note::

       some experiments may be setup to start from rest by default. If this is the case and you want to
       instead start from a restart - to achieve this (after setting up):

       1. open ``imsi_configuration_<runid>.yaml`` and, depending on if you're running and ``AMIP``, ``ESM``, or ``OMIP`` experiment, search for ``ocean_from_initialization``, ``coupler_from_initialization``, and ``agcm_from_initialization`` and set them to ``off``.
       2. search for and change ``parent_runid`` and ``parent_branch_time`` as you would in the ``config-canesm`` system
       3. save the updated ``imsi_configuragion_<runid>.yaml`` file
       4. run ``imsi config`` to apply the changes
       5. run ``imsi save-restarts`` to save the desired restarts


Setting up a test ensemble
##########################

To make it easier to set up test, development, or production ensembles, 
imsi comes with built-in ensemble support. You can find comprehensive details in the imsi readthedocs, 
`<https://imsi.readthedocs.io/en/main/ensemble.html>`_, which walks through configuring ensembles. 
The links below are a good place to start if you're getting up and running with canesm.

`Simple ensemble with varying adjustable params <https://imsi.readthedocs.io/en/main/ensemble.html#simple-ensemble-with-varying-adjustable-params>`_
------------------------------------------------------------------------------------------------------------------------------------------------------

`Simple ensemble for testing experiments <https://imsi.readthedocs.io/en/main/ensemble.html#simple-ensemble-for-testing-experiments>`_
------------------------------------------------------------------------------------------------------------------------------------------

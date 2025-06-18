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
ECCC U2 system. This guide is relying on a model configuration system in 
development called ``imsi``, which is in beta testing to replace ``config-canesm`` and ``canesm.cfg``.


Accessing IMSI Commands
-------------------------

To interface with imsi, we provide group environments to call imsi functions from.

To activate the CLI environments

.. code-block:: bash

    source /home/scrd102/cccma_libs/imsi/pyenv_3.10_imsi_v0.7.1_2025-06-03/bin/activate

You may also install imsi yourself (see `imsi repo <https://gitlab.com/cccma/imsi>`_).
Read the `imsi documentation <https://imsi.readthedocs.io/en/latest/?version=latest>`_ to get an
overview of how the tools work.

Setup a test run
##################

Navigate to your scratch space (ords or sitestore is good since all code is kept here) and setup a new piControl run as follows:

.. code-block:: bash
    
    imsi setup --repo=git@gitlab.science.gc.ca:CanESM/CanESM5.git --ver=<branch-name> --exp=<experiment-name> --model=<model-name> --runid=<unique-runid>

where you should set the desired branch and appropriate model and experiment
names. See :ref:`here <Supported Models/Experiments>` for details on how
to query what models/experiments are available for your repo/version. Be sure to specify a unique runid,
that won't clash with other users, and keep it below 20 characters. Using initials is good. e.g. ``--runid=ncs-hist-tst-01``

If all goes right, you'll eventually see:

.. code-block:: bash

   IMSI setup complete. You can now:

                    cd <runid>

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

or ``imsi ensemble --config-path=... status`` to see the status of various jobs in your simulation.


Supported Models/Experiments
############################

In order to see what models/experiments are supported, you can utilize ``imsi
list``. You can either call it from within a setup run directory, or
you can utilize ``--repo /path/to/repo`` to query a specific ondisk repo.
See ``imsi list -h`` for additional details, but simply put:

.. code-block:: bash

    cd /path/to/setup/dir
    imsi list -m # to get models
    imsi list -e # to get experiments

or

.. code-block:: bash

   imsi list --repo /path/to/repo -m
   imsi list --repo /path/to/repo -e

which will give you output about the supported options!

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
to modify existing configurations to suite their needs or build entirely new experiments, models, post processing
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

   * via the ``v5.1.7-imsi`` `tag <https://gitlab.science.gc.ca/CanESM/CanESM5/-/tags/v5.1.7-imsi>`_

* ``v5.3``:

   * via ``develop_canesm`` on the `central repository <https://gitlab.science.gc.ca/CanESM/CanESM5>`_

    .. note::

       the ``v5.3`` support is a work in progress, and may require ``imsi`` version ``0.6``
       which is installed into ``pyenv_3.10_imsi_v0.6.0_2025-04-25`` (at the same location as
       the other noted environments) to function. Work should be completed soon such that
       the most recent version of ``imsi`` supports it.

* ``v6.0``:

   * via ``v6.0-imsi-integration`` on the `central repository <https://gitlab.science.gc.ca/CanESM/CanESM5>`_

    .. note::

       some experiments may be setup to start from rest by default. If this is the case and you want to
       instead start from a restart - to achieve this (after setting up):

       1. open ``imsi_configuration_<runid>.yaml`` and, depending on if you're running and ``AMIP``, ``ESM``, or ``OMIP`` experiment, search for ``ocean_from_initialization``, ``coupler_from_initialization``, and ``agcm_from_initialization`` and set them to ``off``.
       2. search for and change ``parent_runid`` and ``parent_branch_time`` as you would in the ``config-canesm`` system
       3. save the updated ``imsi_configuragion_<runid>.yaml`` file
       4. run ``imsi config`` to apply the changes
       5. run ``imsi save-restarts`` to save the desired restarts

    .. warning::

       users may wish to compare the results of this branch against ``v6.0_release``
       with the "config-canesm" system, but it must be noted that the ``imsi`` based system **does not
       use the legacy** ``NODE_FILE_HACK``, while the ``config-canesm`` system does. This is because:

          * it was originally assumed that the AGCM would use ``OMP`` threading, so the node file hack implemented within the ``maestro`` sequencing system. This is because ``ord_soumet`` has no way of requesting heterogenous ``OMP``/``mpi`` configurations across nodes. However,
          * as development has progressed, the main configuration of the AGCM in ``CanESM6`` does **not** use ``OMP`` threading.
          * thus all components are using ``OMP_NUM_THREADS==1`` which means the node file hack is not required in the ``maestro`` suite for ``CanESM6`` and thus it was not implemented within the ``imsi`` suite.

       As such, **for true bit pattern comparison tests, users should set** ``NODE_FILE_HACK==0`` **in the**
       ``config-canesm`` **system**.

Setting up a test ensemble
##########################

To aid in the setup of test/development/production ensembles, ``imsi`` has full
ensemble support integrated directly into the tool.  Documentation on this
useful extension can be found `here
<https://imsi.readthedocs.io/en/main/ensemble.html>`_ - see there for specifics
on the commands used to setup/launch an ensemble. To help get users 
started in the ``canesm`` world, we provide some simple ensemble config files here.

Simple ensemble with varying adjustable params:
-----------------------------------------------

A very common use case of an ensemble is to use it to assess the affects of adjusting parameters. Say we
are working with ``CanESM6`` and want to assess affect of varying ``ap_uicefac`` and ``ap_facacc``, where we
we `also` want:

* to share the source repo and executables
* make the simulations go until year ``3000``


Using the ``config_table`` parameter
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

This argument lets you organize member differences into a separate table file - either in ``*.csv`` or ``*.yaml`` format
- see `here <https://imsi.readthedocs.io/en/latest/ensemble.html#supported-configuration-formats-for-ensemble-level-config-table>`_ for details.
With this in mind, we can setup this ensemble with the following local files:

``.csv`` format
^^^^^^^^^^^^^^^

The csv format offers a more explicitly controlled table format that `feels` similar to text file
approach from the old ensemble tool. However, it improves on it by adding explicit delimiters
and adds the ability to create aliases to limit the column length of the tables.

.. code-block:: yaml

    # config.yaml
    ensemble_level:
        user: ${oc.env:USER}
        config_table: table.csv
        share_repo: true
        aliases:
            uicefac: components:CanAM:namelists:model_settings.nml:adjustable_parm:ap_uicefac # these allow us to keep the csv table clean
            facacc: components:CanAM:namelists:model_settings.nml:adjustable_parm:ap_facacc

    member_level: # since these values are all single values, they will be broadcast to all members
        model: canesm6_p1
        exp: dev-repeated-cycle-phy53
        ver: v6.0-imsi-integration
        sequencing:
            run_dates:
                run_segment_stop_time: 3000

.. code-block:: text

    # table.csv
    runid, uicefac, facacc
    myrun01, 4078.0351998582, 9.15046755786538
    myrun02, 4084.30063527445, 14.0613122621687
    myrun03, 3935.17992548678, 11.5656114129704

``yaml`` format
^^^^^^^^^^^^^^^

The yaml format lets you organize your run information explicitly and cleanly, and also makes it `easier` to
only define the modifications you want applied to that single run - i.e. say you only want to modify
the default value for one run.

.. code-block:: yaml

    # config.yaml
    ensemble_level:
        user: ${oc.env:USER}
        config_table: table.yaml
        share_repo: true

    member_level: # since these values are all single values, they will be broadcast to all members
        model: canesm6_p1
        exp: dev-repeated-cycle-phy53
        ver: v6.0-imsi-integration

.. code-block:: yaml

    # table.yaml
    - runid: myrun01
      sequencing:
         run_dates:
            run_segment_stop_time: 3000
      components:
         CanAM:
            namelists:
               model_settings.nml:
                  adjustable_parm:
                     ap_uicefac: 4078.0351998582
                     ap_facacc: 9.15046755786538

    - runid: myrun02
      sequencing:
         run_dates:
            run_segment_stop_time: 3000
      components:
         CanAM:
            namelists:
               model_settings.nml:
                  adjustable_parm:
                     ap_uicefac: 4084.30063527445
                     ap_facacc: 14.0613122621687

    - runid: myrun03
      sequencing:
         run_dates:
            run_segment_stop_time: 3000
      components:
         CanAM:
            namelists:
               model_settings.nml:
                  adjustable_parm:
                     ap_uicefac: 3935.17992548678
                     ap_facacc: 11.5656114129704

.. note::

	Due to limitations around broadcasting of nested keys, if using the yaml ``config_table`` nested keys like ``sequencing:run_dates:run_segment_stop_time`` will need to be explicitly set in each member `within the yaml table`. This behaviour should be updated in upcoming patches


Using a single config file
~~~~~~~~~~~~~~~~~~~~~~~~~~

For simple experiments like this, it is also possible to set all the configuration in a single file. For example, we
can create a single ``config.yaml`` file to mimic the above ensemble with:

.. code-block:: yaml

    # config.yaml
    ensemble_level:
        user: ${oc.env:USER}
        config_table: table.csv
        share_repo: true

    member_level:
        model: canesm6_p1
        exp: dev-repeated-cycle-phy53
        ver: v6.0-imsi-integration
        runid: [myrun01, myrun02, myrun03]
        uicefac: 
        facacc:
        components:
           CanAM:
              namelists:
                 model_settings.nml:
                    adjustable_parm:
                       ap_uicefac: [ 4078.0351998582, 4084.30063527445, 3935.17992548678 ]
                       ap_facacc: [ 9.15046755786538, 14.0613122621687, 11.5656114129704 ]
        sequencing:
           run_dates:
              run_segment_stop_time: 3000



Simple ensemble for testing experiments:
----------------------------------------

To help launch production/test ensembles, users may wish to launch an ensemble of multiple canned experiments. For example,
for ``CanESM6``, we might want to test 2 years of the AMIP, ESM, and OMIP models in the same ensemble. This can easily be done with
the following config file

.. code-block:: yaml

    # define a runid prefix to refer to runs in the ensemble
    prefix: v6-sys

    ensemble_level:
        user: ${oc.env:USER} # pick up the user from the account running `imsi ensemble ...`
        share_repo: true     # share execs and repo
    
    member_level:
        repo: git@gitlab.science.gc.ca:CanESM/CanESM5.git
        ver: v6.0-imsi-integration
        runid: [
            "${oc.select:prefix}-amip53",
            "${oc.select:prefix}-omip",
            "${oc.select:prefix}-esm53"
        ]
        exp: [
            "dev-amip-v6-phy53",
            "dev-omip1-v6",
            "dev-repeated-cycle-phy53"
        ]
        model: [
            "canam6_p1",
            "cannemo6_p1",
            "canesm6_p1"
        ]
        sequencing:
            run_dates:
                run_segment_start_time: [
                    "2003",
                    "0001",
                    "1001"
                ]
                run_segment_stop_time: [
                    "2004",
                    "0002",
                    "1002"
                ]

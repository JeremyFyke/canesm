******************************************************** 
 Running CanESM on ECCC U2 using imsi
********************************************************

.. contents::
   :local:
   :depth: 3

Overview and resources
######################

This document provides instructions for running the CanESM model on the
ECCC U2 system. This guide is relying on a model configuration system in 
development called ``imsi``, which is in alpha testing to replace ``config-canesm`` and ``canesm.cfg``.

.. note::
   - setup should occur on the ``ppp`` machines for now


Accessing IMSI Commands
-------------------------

To interface with imsi, we provide group cli environments to call imsi functions from.

To activate the CLI environments

.. code-block:: bash

    source /home/scrd102/cccma_libs/imsi/pyenv_3.10_imsi-cli-pp_2024-09-25/bin/activate

You may also install imsi yourself (see `imsi repo <https://gitlab.com/cccma/imsi>`_).
Read the `imsi documentation <https://imsi.readthedocs.io/en/latest/?version=latest>`_ to get an
overview of how the tools work.

.. warning::

    UPDATE NEEDED ONCE NEW CLI DEPLOYED

Setup a piControl run
#####################

Navigate to your scratch space (ords or sitestore is good since all code is kept here) and setup a new piControl run as follows [#f1]_:

.. code-block:: bash
    
    imsi setup --repo=https://gitlab.science.gc.ca/CanESM/CanESM5.git --ver=imsi-integration --exp=cmip6-piControl --model=canesm51_p1 --runid=<unique-runid>

where you replace `--ver` and `--exp` as needed. Be sure to specify a unique runid, that won't clash with other
users, and keep it below about 15 characters. Using initials is good. e.g. `--runid=ncs-hist-tst-01`


Next change into the run directory (named for <runid>) and build the executables:

.. code-block:: bash
    
    imsi build

Save the default restart files:

.. code-block:: bash
    
    ./save_restart_files.sh

Submit the run to the batch queue:

.. code-block:: bash
    
    imsi submit

This will launch the imsi maestro suite, which has the same structure as the regular maestro suite.
To monitor a run, you can ``export SEQ_EXP_HOME=$(PWD)/sequencer`` and use ``xflow`` as per normal, 
or chain together via:

.. code-block:: bash

   export SEQ_EXP_HOME=$(PWD)/sequencer; xflow

Supported Models/Experiments
############################

.. note::

   Add list of supported models and experiments, OR simply how to find them

How to alter/develop configurations
###################################

Following the directions above, and using supported ``experiment`` and ``model`` combinations, developers and users
can easily setup and launch "canned configurations". However, there will be a time when one wishes
to modify existing configurations to suite their needs or build entirely new experiments, models, post processing
profiles, etc.

To do this, users are directed to the `imsi documentation for common
modifcations <nolink>`_, or the more specific links below:

- `changing restarts <nolink>`_, ``parent_runid``/``parent_branchtime``
- `altering namelist parameters <nolink>`_
- `changing input files <nolink>`_
- `altering diagnostic settings <nolink>`_
- `altering sequencing/resource settings <nolink>`_
- `adding new experiments and or models <nolink>`_

.. note::

   Add true links once added to the imsi documentation


Setting up a test ensemble
##########################

.. note::

   Placeholder. Add docs when ensemble tool is merged in

.. rubric:: Footnotes

.. [#f1] Note, using the `https` address for gitlab is used here as it has no additional requirements. In general using `--repo=git@gitlab.com:cccma/canesm.git` is superior, but requires `adding your ssh keys to gitlab <https://docs.gitlab.com/ee/user/ssh.html>`_. 

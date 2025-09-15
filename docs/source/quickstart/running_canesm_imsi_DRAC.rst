********************************************************
 Running CanESM on DRAC Platforms
********************************************************

Overview and resources
######################

This document provides instructions for running the CanESM5 model on the DRAC machines launched as a part of the 2025 DRAC Infrastructure Renewal. On these machines, CanESM runs using bare metal (no container). 

Support for running CanESM on the updated DRAC machines will be rolled out over 2025-26. The following machines are currently supported:

- Trillium (Scinet, hosted at the University of Toronto)

There are plans to support the following machines in the future:
- Rorqual (Calcul Québec, hosted at the École de technologie supérieure).
- Fir (hosted at Simon Fraser University)
- Nibi (SHARCNET, hosted at the University of Waterloo)


.. note::
   Users who wish to use the RTD Browser to view simulation outputs need to grant read permissions to the DRAC account cp4c. This was not required on Niagara. See the section on the RTD Browser for more details.

Activating the imsi python environment
##########################################
This guide is relying on a model configuration system in development called *imsi*. 

To get a pre-installed, stable version of imsi, and load the required modules:

.. code-block:: bash

    source /project/rpp-cp4c/cp4c/pyenvs/activate_pyenv-imsi_v0.7.6.sh


You may also install imsi yourself (see `imsi repo <https://gitlab.com/cccma/imsi>`_).
Read the `imsi documentation <https://imsi.readthedocs.io/en/latest/?version=latest>`_ to get an
overview of how the tools work.

Setup a piControl run
#####################

Navigate to your scratch space and setup a new piControl run as follows [#f1]_:

.. code-block:: bash
    
    cd $SCRATCH
    imsi setup --repo=https://gitlab.com/cccma/canesm.git --ver=v5.1_cp4c --exp=cmip6-piControl --model=canesm51_p1 --runid=<unique-runid>

where you replace `--ver` and `--exp` as needed. Be sure to specify a unique runid, that won't clash with other
users, and keep it below about 15 characters. The latest version of imsi will enforce the character limit for runid. Using initials is good. e.g. `--runid=ncs-hist-tst-01` (see guidance below)


Next change into the run directory (named for <runid>) and build the executables:


.. code-block:: bash
    
    imsi build

Save the default restart files:

.. code-block:: bash
    
    imsi save-restarts

At present, the default behavior for this run will execute 11 years, one year at a time, resubmitting jobs to the Slurm queue after each year. If you would like to change that or other run settings, see the IMSI documentation `here <https://imsi.readthedocs.io/en/latest/usage.html#modifying-basic-run-parameters>`_. 

If you would like to configure email notifications for your jobs or use a non-default allocation account see :ref:`below <Specifying SLURM Directives>` and the `Slurm documentation <https://slurm.schedmd.com/documentation.html>`_.

Submit the run to the batch queue:

.. code-block:: bash
    
    imsi submit

This run will complete a year, and output will appear by year in the `output` directory.

Runid Guidance
^^^^^^^^^^^^^^
 As part creating a run, users must select a "runid", or run identifier, that
 will be used to differeniate their runs from others. In *general* the chosen
 runids are free form, but there are *some* restrictions, specifically, they
 must contain **only lower case alphanumeric characters [a-z] and [0-9], the
 hyphen "-" and the period "."**

    .. warning::

        **Do not** re-use runids of existing runs
        
Specifying SLURM Directives
#################################

Arguments passed to SLURM during the job submissions (model run and postprocessing) can be set by modifying ``imsi_configuration_<runid>.yaml``, and then calling ``imsi config``. The relevant section is under the following keys:

.. code-block:: yaml
   sequencing:
     sequencing_flow:
       jobs:
         model:
           resources:
             directives:
               - <SLURM directives for model run job>
         postproc:
           resources:
             directives:
               - <SLURM directives for post processing job>

Setting the DRAC account
~~~~~~~~~~~~~~~~~~~~~~~~~~

.. note::
   You must be granted access by CP4C in order to use the ``rpp-cp4c`` allocation.

Jobs will automatically run under your default group allocation. For some users, this will be for their primary research group and not the CP4C Research Platforms and Portals allocation ``rpp-cp4c``. Users can specify which allocation to use by setting the following SLURM directive:

.. code-block:: yaml
   - --account=<allocation-name>

Configuring email notifications
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
Email notifications can be set by adding the following SLURM directives:

.. code-block:: yaml
   - --mail-type=<mail-option>
   - --mail-user=<email-address>

Replace <email-address> above with your email. See the `Slurm documentation <https://slurm.schedmd.com/documentation.html>`_ for a list of values for <mail-option>, but some useful options are ``BEGIN`` (notify you when run begins execution), ``END`` (notify when run ends), ``FAIL`` (notify when run fails), and ``ALL`` (notify `almost` any time Slurm does something).

CanESM Output
################

Runtime Diagnostics Browser
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
CanESM produces runtime diagnostic (RTD) files which contain high-level summaries of the simulation results. These include annual averages and monthly climatologies of global mean quantities. 
An interactive webpage called the `RTD Broswer <http://206.12.97.61:8500/>`_ can be used to plot the data stored in the RTD files. The RTD files are automatically copied from DRAC machines to the web server that runs the RTD browser. `Read the RTD Browser README <https://gitlab.com/CP4C/cp4c-docs/-/wikis/uploads/4ea8283de00d07a43d665934bcc58fd1/RTD_Browser_README.pdf>`_ for more info. The `CP4C Reference Runs Table <https://gitlab.com/CP4C/cp4c-docs/-/wikis/reference-runs>`_ contains a list of runids for simulations that can be used as benchmarks.

The RTD files are staged in the cp4c account's scratch directory before they are copied to the cloud server. In order for your RTD files to be copied, you need to give the user cp4c permission to read the files. Do this using the following commands:

.. code-blck:: bash
   setfacl -d -Rm u:cp4c:r $SCRATCH
   setfacl -d -Rm o::r $SCRATCH

This will assign the necessary permissions to new files created in your personal scratch directory and any sub-directories. See the DRAC Wiki page on `Sharing data <https://docs.alliancecan.ca/wiki/Sharing_data/en>`_ for more info.

netCDF files
~~~~~~~~~~~~~~~~~~~~~
With imsi v0.7 and later, the simulation output files are written to $SCRATCH/canesm_runs/<runid>/data. This differs from previous versions, where the ouput was saved to the case directory ($SCRATCH/<runid>/output).

The model postprocessing job converts the output files from CCCma format to netCDF, which is a standard format for climate data. The `CanESM Output Tutorial <https://gitlab.com/CP4C/cp4c-docs/-/blob/e7ddb71995951d510992af6303cf6620a14e0483/cp4c-tutorial-apr-2024/canesm_output_tutorial.ipynb>`_ from the 2024 CP4C Workshop provides basic instructions for analyzing the netCDF output.
       
.. rubric:: Footnotes

.. [#f1] Note, using the `https` address for gitlab is used here as it has no additional requirements. In general using `--repo=git@gitlab.com:cccma/canesm.git` is superior, but requires `adding your ssh keys to gitlab <https://docs.gitlab.com/ee/user/ssh.html>`_. 

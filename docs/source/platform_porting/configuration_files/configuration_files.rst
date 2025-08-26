Configuration Files
===================

Unfortunately, Clint did not have a huge amount of time to add to this page, so it is pretty bare bones.
Nevertheless, the ``imsi`` dev team, Neil Swart, and Nicolas Lambert are well equipped to elaborate and build on this.

.. contents::
   :local:
   :depth: 2

imsi
----

``imsi`` reads several machine-specific settings from the YAML files under ``canesm/CONFIG/imsi-config``. These include software modules, directory paths for inputs and outputs (e.g. forcing files, RTD files), compilers, and sequencing flows. The following files need to be added or modified in the source repository in order to set up, build, and run a simulation.

- ``machines/imsi-sites-config.yaml``: Add the name of the new machine under an existing site or create a new site for the new machine.
- ``machines/imsi-machine-config-<MACHINE>.yaml``: General machine-specific info not covered in another file.
    - Directory paths
    - Software modules (on DRAC systems)
    - Machine-specific resource info (e.g. CPUs per node, node names, etc.)
    - Supported compiler keys from ``imsi-compiler-config-XXX.yaml`` files
    - Environment variables
    - Supported sequencers
    - Scheduler name (e.g. slurm)
- ``compilers/imsi-compiler-config-gnu.yaml`` and/or ``imsi-compiler-config-intel.yml``: Add a new key with machine-specific compilers (e.g. ``mpif90``) and flags (e.g. ``-qmkl``).
- ``sequencing/imsi-sequencing-flow-<MACHINE>.yaml``: Machine specific flow definitions for desired model configurations (e.g. coupled model, AMIP).
    - Model run commands (e.g. ``mpirun`` with specific flags like ``bind-to`` and ``map-by``)
    - Scheduler directive (e.g. ``ntasks-per-node``, etc.)
- ``sequencing/imsi_sequencer_config_iss.yaml`` and/or ``sequencing/imsi_sequencer_config_maestro.yaml``: Add the new machine name under ``supported_machines``.
    - ``maestro`` is only used internally within ECCC. DRAC machines use the ``iss`` sequencer.

Changing the PE Layout
~~~~~~~~~~~~~~~~~

Based on the contraints of the machine you're porting to, you may need to alter the number of parallel processes involved in running the model. For CanAM, this means altering the number of OMP threads, and for CanNEMO, this means altering the number of MPI tasks. These settings are specified in the component-specific files in ``imsi-config/models``. 

.. note::
   CanAM (with the spectral_canesm dynamical core) is highly limited in the number of MPI tasks it can use. It is not reccomended to alter from the default of 32 MPI tasks. Additionally, there is not much (if anything) to be gained by using more than 2 OMP threads with CanAM.



config-canesm system
--------------------

the ``config-canesm`` system will need:

- a new directory under ``CONFIG/PLATFORM`` (see the ``eccc-u2`` directory for what files are needed)
- a new "site profile" under ``CCCma_tools/generic``
- consideration in the ``raw_env_setup_file``, under ``CCCma_tools/generic``, to detect/support the new hostname
- a new host specific env file under ``CCCma_tools/generic``, which gets sourced by the processed ``env_setup_file``
- a new ``fcm`` compiler file for ``CanNEMO`` (I believe under the ``ARCH`` directory, but Nicolas/Neil can confirm)

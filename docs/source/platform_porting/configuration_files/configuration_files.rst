Configuration Files
===================

Unfortunately, Clint did not have a huge amount of time to add to this page, so it is pretty bare bones.
Nevertheless, the ``imsi`` dev team, Neil Swart, and Nicolas Lambert are well equipped to elaborate and build on this.

.. contents::
   :local:
   :depth: 2

imsi
----

``imsi`` will need the following:

- a new machine configuration file
- machine specific flow definitions (under the sequencer configs)
- a new compiler config file

config-canesm system
--------------------

the ``config-canesm`` system will need:

- a new directory under ``CONFIG/PLATFORM`` (see the ``eccc-u2`` directory for what files are needed)
- a new "site profile" under ``CCCma_tools/generic``
- consideration in the ``raw_env_setup_file``, under ``CCCma_tools/generic``, to detect/support the new hostname
- a new host specific env file under ``CCCma_tools/generic``, which gets sourced by the processed ``env_setup_file``
- a new ``fcm`` compiler file for ``CanNEMO`` (I believe under the ``ARCH`` directory, but Nicolas/Neil can confirm)

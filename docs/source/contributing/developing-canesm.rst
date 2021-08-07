Developing CanESM
=================

The section :ref:`CanESM source code <CanESM source code>`, provides
an overview of the source code repositories and structure.
The CanESM version control system and development workflow
make use of advanced features, such as nested submodules and forks,
and a series of CanESM-specific conventions are used. This chapter 
provides detailed guidance for interacting with the 
CanESM repositories and on the workflow used for development.  

.. note::
    CanESM developers should be comfortable using ``git``.
    This document is not meant to be a basic ``git`` tutorial. 
    Please refer to the abundant :ref:`online documention <Basic git references>`.

CanESM development workflow
---------------------------
.. note::
    This content is covered in the :ref:`CanESM screencasts <CanESM VCS Tutorials and Screencasts>`

:ref:`Modifying CanESM <Modifying CanESM>` provides step-by-step instructions for
following the CanESM development workflow. This section provides a broader conceptual
picture of the workflow and further practical guidelines. For context on how changes
are brought together to form a new model version, see :ref:`CanESM Development Cycle <CanESM Development Cycle>`.

.. figure:: /images/workflow.jpg
    :align: center

    The CanESM development workflow


1. Users must (once off), fork the CanESM repositories on gitlab (:ref:`Using forks <Using forks>`).  
    
   - The main development integration branch is `develop_canesm`. The "official" version lives in the central 
     repository on gitlab, and mirrors reside on users forks.
  
2.  Developers recursively clone CanESM from their fork to local disk. 

3. All development is done on `feature branches`. Use `sbranch` from the :ref:`S-Scripts <The S-Scripts>` to create 
   a new branch feature branch across all submodules. A different branch should be used for each discrete piece of 
   development, rather than grouping large amounts of unrelated changes onto one branch.
  
4. Developers follows the :ref:`Fortran Style Guide <Fortran Style Guide>` when implementing code changes.
   
   - Developers must isolate any bit-pattern altering code changes using namelist switches and in-code branches. 
     This allows the original (official minor version) bit pattern to be preserved when a new feature is merged back to `develop_canesm`. 
     That is, changes that alter the bit pattern of the model will generally not be accepted. Here, bit-identity means bit-identical 
     with the same simulation from the current official minor version of the model, under the production level compilation flags. 
     Changes that maintain the bit pattern using a lower (non-optimized) compilation, will be considered, but might experience
     delays in their integration. Bit-altering changes at the debug-optimization level will require significantly more extensive 
     vetting and justification before being accepted, and this will only occur in exceptional cases. 

5.  Use `sbranch` from the :ref:`S-Scripts <The S-Scripts>` to add changes across all submodules.
6.  Use `scommit` from the :ref:`S-Scripts <The S-Scripts>` to commit changes across all submodules, leaving a 
    `meaningful commit message <https://chris.beams.io/posts/git-commit/>`_.
      
7. The latest version of `develop_canesm` from the central repo must be merged into a feature branch *before* a merge request can 
   be made back to `develop_canesm`, and the developer must resolve the conflicts in consultation with others if needed.
  
8. Use `spush` from the :ref:`S-Scripts <The S-Scripts>` to push changes back to your fork. 
   
9. Make a merge request from your feature branch on your fork back to ``develop_canesm`` in the central repo. Do this for the
   super repo and ALSO for each submodule that you have modified. In the super-repo merge request, insert links to the merge
   requests in each submodule that you have altered, to assist the merging process.


Some general considerations:

- See :ref:`CanESM release workflow <CanESM release workflow>` for diagram indicating the branching flow of the code.

- Feature branches should be merged back *early* and *often*, so that any emerging code conflicts can be resolved. Feature 
  branches should not diverge from `develop_canesm` for long periods. At a maximum, `feature_branches` must be updated using the 
  `tagged release` made at the end of each development cycle - as the starting point for the next cycle.
  
- Note that there is no requirement whatsoever that a feature be finished or functional in order to be merged back. As long as the 
  feature is appropriately isolated by a namelist switch, even a bare stub can be merged back to `develop_canesm`. In fact, frequent 
  small merges back are highly encouraged (as above). 
  
- The readiness for feature branches to be merged back is indicated by making a Merge Request (MR) from the users fork and 
  `feature branch`, to `develop_canesm` in the central repository.
  
- Before being merged back, feature branches will have their code reviewed, normally by experts from the relevant area. Developers 
  should expect feedback. MR's must pass Continuous Integration testing prior to being merged (must be functional and bit identical). 
  Ultimately, acceptance of a feature into the code base falls to the lead of the relevant model component working group.
     

Using forks
-----------

``CanESM`` development is done using a forks. This means that
individual developers create forks (copies) of the official repositories on 
gitlab, rather than all sharing a single central repository. This approach 
helps to prevent branch clutter in the central repository. 

Detailed practical guidance is provided on :ref:`Forking CanESM <Forking CanESM>`.

In working with forks in the ``CanESM`` context, there are a few things to note:

1. User forks are to be used for development, however CCCma production runs MUST continue to occur 
   from clones/setups off the central repo.
2. Issues should continue to be posted on the central repository.


Interacting with the CanESM submodules
--------------------------------------

For generic information on submodules, see :ref:`Git submodule references <Git submodule references>`.
For an overview of the submodule structure in the CanESM code see :ref:`Code structure <Code structure>`.

When working with the ``CanESM`` source code, developers should be aware of the following:

1. To clone to super-repo **and** the submodules in one command, developers should use:

   .. code-block:: text

        git clone --recurisve [Git url]

2. To aid developers and maintainers in executing merges across all components, 
   along with tracking *what versions* of the sub-components work with each other, feature branches
   should be created across **all** repositories (i.e. your branch ``feature1`` should exist in 
   each repository).

The S-Scripts
"""""""""""""
To aid in working across the various submodules, the technical development
team has created a suite of ``git-s*`` scripts (or "*s-scripts*"), that are
version controlled `here
<https://gitlab.com/cccma/cccma_tools/-/tree/develop_canesm/tools>`_. Using these
scripts automates operations across all the submodules, and helps to reduce both
user workload and human error. It is recommended to use these scripts when interacting
with the CanESM repositories.

To gain access them, you can manually add the path to them to your ``PATH``
variable, or if operating on the internal ECCC machines, you can run:

.. code-block::

    . /home/scrd102/generic/sc_cccma_setup_profile

which setups the "CCCma Environment". Once done you should be able to 
utilize the following helper scripts.

- ``git sbranch ARGS``:
    
    used to execute ``git branch ARGS`` across all repos
- ``git scheckout ARGS``:

    used to execute ``git checkout ARGS`` across all repos
- ``git sadd``:

    used to execute ``git add -A`` across all repos, which stages all *possible* changes. 
    
    As discussed :ref:`here <Making Changes>`, when used in combination with ``git scommit``, 
    can be used to easily stage/commit all changes across the repositories.

- ``git scommit ARGS``:

    used to execute ``git commit -a ARGS`` across all repos. 
    
    As discussed :ref:`here <Making Changes>`, when used in combination with
    ``git sadd``, can be used to easily stage/commit all changes across the
    repositories.

- ``git spush remote-name branch-name``:

    used to execute ``git push remote-name branch-name`` across all repos.

- ``git sfetch ARGS``:

    used to execute ``git fetch ARGS`` across all repos.

- ``git smerge branch1 branch2``:

    used to merge ``branch1`` **into** ``branch2`` across all repos. 

    **Note**: before merging this tool checkouts ``branch2``.

- ``git sdel branch-name``:
    
    used to delete branch ``branch-name`` across all repos locally and attempts to delete
    remote versions on ``origin`` (the default remote)

- ``git sfed ARGS``:

    executes ``ARGS`` (which could be another command) across all submodules, taking
    a bottom up approach. 

    **Note**: this script is mainly used within other *s-scripts*.

- ``git sremote username <remote-name>``:

    used to add a new remote for all repos, where it assumes that the new
    remote url follows the same structure as that of the *existing* remote 
    urls in the project (i.e. ``git@gitlab.com:user123/canesm.git`` 
    or ``git@gitlab.science.gc.ca:user123/CanESM5.git``), but switches 
    out the existing user/group-name with ``username``. If the optional
    argument ``remote-name`` is given, ``git sremote`` sets it to be the new
    remote's name, else it makes the name ``username``.

    As an example, lets say we have super-repo with the following remote setup: 

    .. code-block:: text

        >> git remote -v
        origin  git@gitlab.com:cseinen/canesm.git (fetch)
        origin  git@gitlab.com:cseinen/canesm.git (push)

    .. note::

       for developers who cloned from the internal ECCC ``gitlab`` server,
       the remote url would look like:

       .. code-block:: text

            git@gitlab.science.gc.ca:user123/CanESM5.git

    Then, by executing:

    .. code-block:: text

        >> # at the super repo level
        >> git sremote nswart remote2

    ``git sremote`` would add remotes for *each* repo with urls that look like:

    .. code-block:: text

        git@gitlab.com:nswart/${REPO_NAME}.git
        
    where ``${REPO_NAME}`` is replaced with the project name of the repo (i.e.
    ``canesm``, or ``candiag``). ``git sremote`` would also set the remote-name
    to ``remote2``, so the output of ``git remote -v`` would look like:

    .. code-block:: text

        >> git remote -v
        origin  git@gitlab.com:cseinen/canesm.git (fetch)
        origin  git@gitlab.com:cseinen/canesm.git (push)
        remote2 git@gitlab.com:nswart/canesm.git (fetch)
        remote2 git@gitlab.com:nswart/canesm.git (push)

    If the second argument was not provided, ``remote2`` would be replaced
    with the ``username`` argument, which was ``nswart``.

    .. note::

        for developers using the internal ECCC ``gitlab`` server, the
        new url would look like:

        .. code-block:: text

            git@gitlab.science.gc.ca:nswart/CanESM5.git


CanESM VCS Tutorials and Screencasts
------------------------------------
To aid contributors in working with the ``CanESM`` version control system, the technical development
team has prepared the following screencasts tutorials:


- CanESM version control 1: Repository layout and philosophy: https://youtu.be/h6cEF-Q7-Qw
- CanESM version control 2: Establishing and navigating on disk repos: https://youtu.be/BXrqdJVsTQI
- CanESM version control 3: Remotes and forks: https://youtu.be/BA21xRcqFLg
- CanESM version control 3b: Clarification on forks: https://youtu.be/D4qQr-n9Z7E
- CanESM version control 4: Making changes to the source code: https://youtu.be/YIjYPJFD-QE
- CanESM version control 5: Merge request: https://youtu.be/tCYNiP3oD5o
- CanESM version control 6: Merging branches: https://youtu.be/tst-hxAysgQ
- CanESM version control 7: Handling merge conflicts: https://youtu.be/8by7Qo53tdU
- CanESM version control 8: Undoing a merge: https://youtu.be/CLiMO09Ve3M


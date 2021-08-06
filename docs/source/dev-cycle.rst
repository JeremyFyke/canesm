
CanESM Development Cycle
========================

.. toctree::
   :maxdepth: 3

Overview
--------

The ``CanESM`` Development Cycle is the effort that integrates 
improvements in CanESM to form new release versions of the model for scientific
applications. The development cycle coordinates work across multiple development
teams, and includes changes ranging from technical fixes to incorproration of 
new model components. The goals, policies and processes governing the 
development cycle are laid out in this document.

At the highest level, individual features or improvements are continuously 
implemented by developers, in consultation with the CCCma team working in a 
specific area (atmosphere, ocean/biogeochmistry or land surface). The CanESM working group
periodically assembles new versions of the coupled model, with new features actived on
advice of the working team leads. After testing and scientific verification, a new
tagged version of CanESM is released for further development and scientific applications.
This process is further detailed below.

Overarching Goals and Principles
--------------------------------
The overarching goals of this coordinating effort are:

1. To create a series of *functional* versions of ``CanESM``, that represent
   incremental improvements on each other, that can be used for ongoing 
   scientific applications, as well as serving as a basis for model development.
2. To ensure that models used in major scientific applications are as robust
   and thoroughly vetted as possible.  This favours frequent, incrementally
   developed versions which allow time for vetting, and precludes last minute
   combinations.
3. To improve development efficiency by using modern tools and software engineering
   principles.

The development cycle strives to seek a balance between making the latest 
improvements availble, while maintaining stability for developers and avoiding code divergence 
or stagnation.   

Modelling versioning and official releases
------------------------------------------
An official model version is one that has been nominally validated and released by the CanESM
working group for scientific applications and futher development. An official model version is
also referred to as a `tagged release`, because each official version is associated with a tag 
(e.g. ``v5.0.9``) in the CanESM repositories. Official versions are easily locatable on the
branch named ``canesm`` (See :ref:`branches <Official branches in CanESM>`). 

Version numbering for CanESM follows the standard [#f1]_ of **M.m.p**, where:

- **M** is a major version number, indicating substantial changes in the model and subcomponents.
- **m** is a minor version number, generally reflecting incremental scientific and technical changes.
- **p** is a patch version number, generally reflecting smaller changes and bugfixes. In general,
  the bit pattern of the model should not change with patch versions, especially at low optimization levels.

CanESM release workflow
------------------------

The diagram below provides an example of the development workflow for CanESM.

   .. figure:: /images/CanESM-dev-cycle.png
        :align: center

        The CanESM Development Cycle

Bit-identity preserving patch releases will occasionally be minted by the CanESM working group when merited,
for ease of reference. The process for creating and releasing more significant changes found under 
minor versions is as follows:

- The starting point is a previously tagged minor release, and integration of changes is done on the branch ``develop_canesm``.

- Features and infrastructure are developed as described below, at the leisure of developers, and merged 
  into ``develop_canesm`` as they become available, maintaining the bit-pattern of the model (i.e. any new physics 
  has a switch which is deactivate).

- At the beginning of a development cycle, the CanESM working group will mint a new release branch (e.g. ``v5.2_release``).
  The release branch is used to i) activate new physics (via switches) and ii) incorporate any unavoidable bit-altering changes.
  New physics will be activated on the release branch based on the guidance of the sub-component working group leads 
  in conjuction with the CanESM development team. Release branches will be kept up to date with ``develop_canesm`` for the
  duration of their existance.

- Over the course of the development cycle, new features will accumulate on the release branch. Tags on the release branch
  will be used to indicate milestone progress. Tags will proceed from alpha, beta through to release candidates. For example,
  ``v5.2.a1``, ``v5.2.a2``, ``v5.2.b``, ``v5.2.rc1``. Alpha releases will indicate raw combinations, beta releases will reflect 
  harmonized combinations of code, and release candidate releases indicate a near final version of the official version.  

- Release candidates on the release branch will be used by the CanESM group to create a new tuned version of the coupled model,
  in conjuction with evaluation efforts from the Analysis for Development team, and general feedback from sub-component 
  working groups. 

- Prior to each final minor release, relevant DECK+ documenting simulations will be produced for internal reference, and 
  possible publication via appropriate channels (such as ESGF or other open data platforms).

- Once a validated release candiate is accepted, the CanESM group will mint the official new minor verion of
  CanESM. The release branch will be merged back to the ``develop_canesm`` and ``canesm`` branches. The new release will then
  be the official model version. The temperory release branch will be deleted.  

- The process above will naturally create a continuous progression of tuned models, that can be deployed for science 
  applications. 


Feature development workflow
----------------------------
At the lowest level, the process that developers follow to alter the CanESM code follows a 
feature development workflow. The specific technical steps for altering and pushing code changes 
are given in :ref:`Modifying CanESM <Modifying CanESM>`. Below some broader context is provided,
and users might also refer to the :ref:`Screencast videos <CanESM VCS Tutorials and Screencasts>`. 


- The main development integration branch is ``develop_canesm``. The "official" version lives in the central 
  repository on gitlab, and mirrors reside on users forks.

- All development is done on `feature branches`, which exist only in user forks, which branch off ``develop_canesm``, 
  and perhaps a tagged commit.

- Infrastructure code changes will be merged onto ``develop_canesm``, as they become available.

- Development of model features (physics), must adhere to the CanESM coding standards.

- Developers must isolate any bit-pattern altering code changes using namelist switches and in-code branches. 
  This allows the original (official minor version) bit pattern to be preserved when a new feature is merged back to ``develop_canesm``. 
  That is, changes that alter the bit pattern of the model will generally not be accepted. Here, bit-identity means bit-identical 
  with the same simulation from the current official minor version of the model, under the production level compilation flags. 
  Changes that maintain the bit pattern using a lower (non-optimized) compilation, will be considered - but might experience
  delays in their integration. Bit-altering changes at the debug-optimization level will require significantly more extensive 
  vetting and justification before being accepted, and this will only occur in exceptional cases. 
  
- ``develop_canesm`` must be merged into a feature branch *before* a merge request can be made back to ``develop_canesm``, and the 
  developer must resolve the conflicts in consultation with others if needed.

- Feature branches should be merged back *early* and *often*, so that any emerging code conflicts can be resolved. Feature 
  branches should not diverge from ``develop_canesm`` for long periods. At a maximum, `feature_branches` must be updated using the 
  `tagged release` made at the end of each development cycle - as the starting point for the next cycle.

- Note that there is no requirement whatsoever that a feature be finished or functional in order to be merged back. As long as the 
  feature is appropriately isolated by a namelist switch, even a bare stub can be merged back to ``develop_canesm``. In fact, frequent 
  small merges back are highly encouraged (as above). 

- The readiness for feature branches to be merged back is indicated by making a Merge Request (MR) from the users fork and 
  `feature branch`, to ``develop_canesm`` in the central repository.

- Before being merged back, feature branches will have their code reviewed, normally by experts from the relevant area. Developers 
  should expect feedback. MR's must pass Continuous Integration testing prior to being merged (must be functional and bit identical). 
  Ultimately, acceptance of a feature into the code base falls to the lead of the relevant model component working group.

Official branches in CanESM
---------------------------

.. note::
     * ``canesm``: 
     
        this persistent branch is kept completely stable between tagged versions of the
        model. Prior updating this branch with a new tag, it is confirmed that a
        comprehensive set of experiments/configurations are operational using the
        version in question.
  
     * ``develop_canesm``: 
     
        this persitent branch is considered "bleeding-edge" and is version that the
        majority of development is based on.  This branch is updated regularly
        with technical fixes/updates, along with deactivated physical changes.
        Due to this continuous integration, this branch *may not always fully
        functional* - while effort is made to keep it so, users are encouraged to
        use ``canesm`` or a tagged version of the model for their scientific
        applications.
  
     * ``vM.m_release``

        this is a tempory branch, used to activate new physics and any bit-altering
        code changes. The release branch is created from the previous minor release,
        and kept up to date with `develop_canesm` during its life. After the official
        release tag is minted, the release branch is merged back to `canesm` and 
        `develop_canesm`, and is then deleted.
       


.. rubric:: Footnotes

.. [#f1] This version numbering system is commonly used in `software versioning <https://en.wikipedia.org/wiki/Software_versioning>`_  and is also utilized by the `GEM dynamical core <https://wiki.cmc.ec.gc.ca/wiki/GEM/Version_Numbers>`_.

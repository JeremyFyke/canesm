
CanESM Development Cycle
========================

The ``CanESM`` code-base is continually changing and evolving, with updates
ranging from purely technical changes and quality-of-life improvements, to
brand-new or modified physical processes. Given the number of developers
working on ``CanESM`` at any one time, proper coordination must be conducted to
strike a balance between code stability and avoiding code divergence/stagnation.
This coordinated effort and policies coming from that, are described here as the 
``CanESM`` Development Cycle. 

Overarching Goals and Principles
""""""""""""""""""""""""""""""""
Prior to discussing the "how" of the development cycle, it is important to visit
the "why" - i.e. what are the overarching goals of this coordinating effort:

1. To create a series of *functional* versions of ``CanESM``, that represent
   incremental improvements on each other, that can be used for ongoing 
   scientific applications, as well as serving as a basis for model development.
2. To ensure that models used in major scientific applications are as robust
   and thoroughly vetted as possible.  This favours frequent, incrementally
   developed versions which allow time for vetting, and precludes last minute
   combinations.
3. To improve development efficiency by using modern tools and software engineering
   principles.

Overview of the Feature Development Workflow
""""""""""""""""""""""""""""""""""""""""""""
With the goals in mind, we now move on to describing where and how the development
progresses between model versions.

* The only *official* versions of the model are **tagged versions**, which follow a ``vX.y.u`` standard, where ``X`` represents the major model version, ``y`` is the minor version, and ``u`` represents hotfixes/small updates. This system is commonly used in `software versioning <https://en.wikipedia.org/wiki/Software_versioning>`_ and is also utilized by the `GEM dynamical core <https://wiki.cmc.ec.gc.ca/wiki/GEM/Version_Numbers>`_.

* Between minor model versions, the bit pattern result of the model, at a low optimization level, should remain constant - i.e. increments of the 3rd versioning digit (``u`` in the above example) should **not** change the result.

* Prior to minting a new major or minor version tag (i.e. ``v5.2.0``), a "release" branch is created (i.e. ``v5.2_release``), which is used to assess the affects of turning on new/modified physical processes, as well as bit changing technical updates. 

   Each group decides what features they want to contribute the new release,
   and once a grouping of these changes are confirmed to work together, a
   "release candidate" tag is created (``v5.2_rc1``), and tuning/ensemble tests
   are conducted to attempt to produce the final tag. As additional
   tweaks/changes are implemeneted on these release branches, more release
   candidate tags are created until the coupled model development team is happy
   with the new version.

* Outside of the above mentioned tagged versions, there are two "main branches" that persistently exist on the central repository:

   * ``canesm``: 
   
      this branch is kept completely stable between tagged versions of the
      model. Prior updating this branch with a new tag, it is confirmed that a
      comprehensive set of experiments/configurations are operational using the
      version in question.

   * ``develop_canesm``: 
   
      this branch is considered "bleeding-edge" and is version that the
      majority of development is based on.  This branch is updated regularly
      with technical fixes/updates, along with deactivated physical changes.
      Due to this continuous integration, this branch *may not always fully
      functional* - while effort is made to keep it so, users are encouraged to
      use ``canesm`` or a tagged version of the model for their scientific
      applications.

* All development is done on **feature branches** that are generally contained on user forks of the central repository - once completed, these branches **must be updated with** ``develop_canesm`` from the central repo, and a merge request created back. For information on code standards, code reviews, and merge requests, readers are directed to the :ref:`Fortran Style Guide <Fortran Style Guide>` and the :ref:`"making changes" guide <Modifying CanESM>`.

* As alluded to above, when new development changes the bit representation of model, **the development must be protected behind code branching**
    
   * due to development method, there is no requirement that a new feature be fully completed before it is merged back onto ``develop_canesm``. In fact, to reduce conflicts, is is recommended that developers:

      1. merge ``develop_canesm`` back into their branches **often**, and
      2. make merge requests to ``develop_canesm`` **often**

The diagram below provides an example of this development workflow.

   .. figure:: /images/CanESM-dev-cycle.png
        :align: center

        The CanESM Development Cycle

CanESM Version Control System
=============================

.. note::

    this document is not meant to replace the vast amount of ``git``
    documentation that exists online. ``git`` is an extensive, yet will
    documented tool that is utilized by millions of people a day. As a result, many of
    the questions and problems users may run into have already been asked and
    solved online.

Due to the complexities and size of the CanESM code-base, combined with the collaborative 
nature of the respository, interacting with and contributing to it requires users and developers
to be aware of some additional ``git`` topics, over and above basic concepts. This document aims to 
provide guidance in this regard. Specifically, it contains guidance on:

- :ref:`The Forking Workflow <Forking Workflow>`
- :ref:`Interacting with Submodules <Interacting with the Submodules>`

Git Resources and Important Terms 
---------------------------------
In order to work with the CanESM code-base effectively, it the resposibility of developers to have at least a
working understanding of various ``git`` concepts. Specifically, developers should be comfortable with the following
terms:

- "commit" or "SHA1"
- "branch"
- "checked out"
- "staging"
- "commiting"
- "merging"
- "conflicts"
- "submodules" 
- "remotes"

If developers find themselves struggling with these concepts, they should take the time to get up 
to speed by working through external documentation, such as (but not limited to):

- `Official git documentation <https://git-scm.com/doc>`_
- `Atlassian git tutorials <https://www.atlassian.com/git/tutorials>`_
- `Git - submodule docs <https://git-scm.com/book/en/v2/Git-Tools-Submodules>`_
- `Git - working with remotes <https://git-scm.com/book/en/v2/Git-Basics-Working-with-Remotes>`_
- `Atlassian - git merge conflicts <https://www.atlassian.com/git/tutorials/using-branches/merge-conflicts>`_
- `Github - resolving merge conflicts from the command line <https://docs.github.com/en/free-pro-team@latest/github/collaborating-with-issues-and-pull-requests/resolving-a-merge-conflict-using-the-command-line>`_

Forking Workflow
----------------
In an effort to keep the "central" repository clean (as opposed to one
containing hundreds of orphaned branches) and avoid problems such as one
developer deleting another's branch, the CanESM development workflow has been
changed to a forking model, or a "Forking Workflow". In addition to keeping the
central repository cleaner and more controlled, this workflow 
also brings CanESM development more inline with open source development methods.

For developers who are not familiar with this workflow, they are encouraged to take
a look at the following documentation (or other external resources):

- `Atlassian - Forking Workflows <https://www.atlassian.com/git/tutorials/comparing-workflows/forking-workflow>`_
- `Medium - Git Forking Workflow <https://medium.com/dev-genius/git-forking-workflow-bbba0226d39c>`_

of particular note, readers are directed to the `Atlassian documentation
<https://www.atlassian.com/git/tutorials/comparing-workflows/forking-workflow>`_,
as it provides a detailed, yet parseable description. 


What is an Forking Workflow?
^^^^^^^^^^^^^^^^^^^^^^^^^^^^
Prior to discussing what a "fork" is, it is worth laying out what a "remote"
repository is compared a local one. For most of us, the repos we
typically interact with are on-disk or "local" repositories which we can
navigate to and manually modify. In contrast, a remote respository (hereafter
referred to as a "remote"), as laid out in the ``git``
`documentation <https://git-scm.com/book/en/v2/Git-Basics-Working-with-Remotes>`_, 
is a version of your repo that exists *somewhere else* which (often) has stricter read/write
permissions. Typically, these remotes are hosted on an internet server, such as:

- `gitlab.com <gitlab.com>`_
- `github.com <github.com>`_
- `gitlab.science.gc.ca <gitlab.com>`_ - *internal ECCC employees only*
- `bitbucket.com <bitbucket.com>`_

but they can also be stored on local servers. Regardless of where they are
located, developers typically work with their own local repos and then
push/pull changes to and from remotes in order to share changes. 

Now, **in a non-forking workflow there is typically only one remote
repository** which developers clone from and push/pull changes to and from.
This type of workflow is illustrated below:

.. figure:: /images/Single_Remote_Workflow.png
    :width: 600
    :align: center
    :alt: Non-Forking Workflow Schematic

    Single remote (non-forking) workflow

Under this non-forking workflow, it is easy for a team of developers to share
their code through one remote, however, this model can break down when:

- the number of development branches and developers gets large or
- external developers wish to contribute to the code-base.

The first condition can result in a large number of orphaned branches in the
central repo, or worse, lead to one developer overwritting/deleting a
colleague's changes. The second condition causes problems because it requires
explicitly giving external developers access to your central repository, but
depending on the code base and location of the remote, that may not be advised or
possible. 

To avoid these problems, we tag in the forking workflow. In summary, what this
means is that instead of relying on a single remote, **each developer "forks"
the central repo, creating a "server-side" clone of it**, which results in 
many developer specific remotes. Under this workflow, developers push changes
to their fork, and when they want their changes integrated into the central
repository, they make a merge request across remotes (from their remote into
the central one). A schematic of this workflow is shown below:

.. figure:: /images/Forking_Workflow.png
    :width: 700
    :align: center
    :alt: Forking Workflow Schematic

    Forking workflow 

Now, it goes without saying that visually, this information flow looks notably more 
complex than the single remote workflow. However, practically, the differences
experienced by the developer are minor, with the main differences being that:

- developers need to be aware of what remote they are interacting with, and
- how to update their fork when the central repo is updated

On a day to day basis, developers will typically still only interact with **one** 
remote (their personal fork), and only need to interact with the central repo 
when making merge requests or pulling in changes.

With a general idea as to what a forking workflow is, developers are directed
to the next section for guidance on working with forks in the CanESM repository.

Working with CanESM Forks
^^^^^^^^^^^^^^^^^^^^^^^^^

In working with forks in the CanESM context, there are a few things to note:

1. Each developer must now fork the CanESM source code in order to contribute. The central repository
   has had its permissions severly restricted so only a small number of people will have access 
   to it - **most developers will NOT be able to push changes to the central repo**
2. For developers who wish to contribute to CanESM, **they must make merge requests from their personal forks**. 
3. Periodically, **developers will need to manually update** ``develop_canesm`` **on their fork**.  
4. User forks are to be used for development. **All production runs MUST continue to occur 
   from clones/setups off the central repo**.
5. Issues should continue to be posted on the central repository.

For more specific, pratical guidance, developers are directed to the following links:

.. toctree::
    :maxdepth: 2

    canesm-forks.rst 

Interacting with the Submodules
-------------------------------

.. note:: 
    
    TODO:
    Add a brief description about what submodules are and link to external resources. Lay out what 
    are tracked as submodules and explain the ``git-s*`` commands. Then maybe provide a link to other
    internal documentation/videos?

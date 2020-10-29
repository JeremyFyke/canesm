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
provide guidance in this regard. 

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
central CanESM repository in a cleaner and better controlled state, this workflow 
also brings CanESM development more inline with open source development methods.

For developers who are not familiar with this workflow, they are encouraged to take
a look at the following documentation (or do their own digging online):

- `Atlassian - Forking Workflows <https://www.atlassian.com/git/tutorials/comparing-workflows/forking-workflow>`_
- `Medium - Git Forking Workflow <https://medium.com/dev-genius/git-forking-workflow-bbba0226d39c>`_

of particular note, readers are directed to the `Atlassian documentation
<https://www.atlassian.com/git/tutorials/comparing-workflows/forking-workflow>`_,
as it provides a detailed, yet parseable description. 


What is an Forking Workflow?
""""""""""""""""""""""""""""
Prior to discussing what a "fork" is, it is worth laying out what a "remote"
repository is versus an on-disk repository. For most of us, when we imagine 
what a repository is, we think of an on-disk one, or a "local" repository.

Working with CanESM Forks
"""""""""""""""""""""""""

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

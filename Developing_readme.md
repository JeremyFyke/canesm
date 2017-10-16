# Deveveloping CanESM from Version Control

This document describes the basic steps required to modify CanESM5/CanAM source code using Version Control. For more
information on the system and its rationale see [README.md](README.md) and 
[Guidelines](http://wiki.cccma.ec.gc.ca/~acrnncs/CanESM5_development_guide.pdf). Feel free to provide feedback on the
guidelines and rules. 

The version control system is based on git. If you know nothing about git you should educate yourself first. 
These resources may help:

- [official git documentation](https://git-scm.com/doc)
- [Atlassian git tutorials](https://www.atlassian.com/git/tutorials)
- [Git sumodule docs](https://git-scm.com/book/en/v2/Git-Tools-Submodules)
- [CCCma NEMO version control help page](http://wiki.cccma.ec.gc.ca/twiki/bin/view/Main/NemoVersionControl)

Specifically, you should be comfortable with the git definitions of: "commit", "SHA1", "branch", "checked out", "staging", "commiting",
and "submodules".

NB: This document will be updated as the system is modified.

Last updated: NCS, 2017/10/11

## Ground rules

To keep things sane with many developers there needs to be a set of guidelines that control how the code is modified. 
The set of rules governing  how users interact with the VCS and how the branches of the VCS interact is referred to as the 
CCCma workflow ([Guidelines](http://wiki.cccma.ec.gc.ca/~acrnncs/CanESM5_development_guide.pdf)). The most important point is that every logical grouping of work is done on its own branch. All official CMIP6 
development must respect these rules, as repeatability depends on it. 

There are conceptual changes in moving from the old system to version control. Some important notes:

- there are no updates being used whatsoever. All changes are made in the version controlled source code directly.

- no bin directories are used. All runs are self contained (every piece of code used in a run is checked out from version control. 
  This is done automatically by `setup-canesm`, which provides a link to the source code). All changes are made directly in that code,
  which is specific to that run alone. 

- Given the complexity of the ESM and CCCma systems, we have chosen to structure the git repository as a CanESM super-repo, with each
  model component as *submodules*. This provides a great amount of flexibility, since each subcomponent is maintained as its own repo.
  Unfortunately, even if you are familiar with git, submodules can be complex and tricky. You must follow the steps below to make sure
  that you treat the submodules and super-repo correctly.

- Every logical grouping of work is done on its own branch. This branch must exist in the super-repo and all 
  submodules being modified (see below).

- The starting point for each piece of work must be clearly defined. Normally this will be a recent commit off the develop branch.


## Modifying the code

1. **Create an issue**

    Before beggining work, an issue (under a milestone) is created on the gitlab based 
    [CanESM5 issue tracker](https://gitlab.science.gc.ca/CanESM/CanESM5/issues). This allows us to keep track of what was done 
    when and why. When setting up the issue, you should have a clear starting point (i.e. super-repo SHA1). If in doubt, ask Scinocca.<br><br>

2. **Clone the CanESM5 super-repo.**

    If you have setup a run on the XC40s, `setup-canesm` will have made a clone of the code
    and provided a link to it (`CanESM_source_link`), and you could modify the code directly there. However, you may want to work 
    on you laptop or elsewhere, in which case get the clone using:

        git clone --recursive git@gitlab.science.gc.ca:CanESM/CanESM5.git 
        cd CanESM5 

    CAUTION: This might fail if you have not setup your ssh keys on gitlab. Follow [these](https://wiki.cmc.ec.gc.ca/wiki/Subscribing_To_Gitlab) instructions.
    At this stage you should checkout the starting point, e.g.:

        git checkout 3be3649b0 

    where the string following `checkout` is the hash (=SHA1=commit) that you want to checkout. Be sure to update the submodules, e.g.:

        git submodule update --recursive --init --checkout

    Now you are ready to modify the code and proceed.<br><br>

3. **Checkout named branches**

    You must checkout a new branch in the super repo, and in each submodule that you plan to modify. For example, to modify only CanAM, I would:

        # starting in CanESM5 directory / super-repo

        git checkout -b plutos-branch         # checkout super-repo branch
        cd CanAM                              # cd into CanAM submodule
        git checkout -b plutos-branch         # checkout submodule branch, usin the same name
        ...                                   # proceed to modify some code in CanAM
 

    PRO-TIP: If you are modifying many submodules, you can using the git command `git submodule foreach`. For example, to checkout the branch in
             each submodule do this:

        git submodule foreach "git checkout -b plutos-branch"

    You can use `git submodule foreach` in a similar manner for the steps below. Note however, you must still repeat all steps at least twice:
    once the the submodules and once for the super-repo. This might ultimately be hidden beneath convenience scripting, but for now you must 
    do this explictly. You might also look into defining git aliases for your convenience.

    OPTIONAL compile: 
        If you are working on the XC40s, at this stage you might check to see if your current changes compile, before proceeding. To do so,
        go back to your `~/PRODUCTION/runid` directory, and execute the compilation (at least for the components that you have modified.)
        Follow the prompts provided by `compile-canesm`. In theory re-compilation should be very fast, since makefiles are being used,
        and only modified code and its dependencies are recompiled. However, if recompilation fails at first, try again, selecting the options
        to delete the build directories (i.e. rebuild from scratch).<br><br>

4. **Add and commit the changes**


    In each submodule and in the super-repo add and commit your changes. For example

        cd CanAM                                        # Start in CanAM submodule
        git add -A                                      # Add all changes in CanAM / you might do a more selective add.
        git commit -m "Descriptive message on changes"  # The commit in CanAM
        cd ../                                          # cd to CanESM super repo
        git add CanAM                                   # Update the super repo to recognize CanAM changes
        git commit -m "Modifies CanAM - plus desc"      # Commit this change in the super repo. This produces the all important
                                                        # super-repo commit which will be used to setup future runs.
<br>
5. **Push changes back to gitlab** 


    Again, for each submodule and in the super-repo. You might combine this with step 4.

        cd CanAM                                        # Starting in CanESM5/CanAM submodule
        git push origin plutos-branch                   # push CanAM changes to CanAM gitlab repo
        cd ../                                          # cd to CanESM super repo
        git push origin plutos-branch                   # push the super repo to CanESM5 gitlab repo. If combining
                                                        # with step 4, this would be done after commiting in the super repo.
<br>
6. **Launch a test run from gitlab**

    Lauch a test run from scratch using the modified code. To do this use your CanESM5 super repo commit obtained at the end of step 4 
    (you can use `git log` to look though recent commits, or look in the gitlab history to determine which commit you want to test).
    Follow the instructions in [README-Running-CanESM-VCS.md](README-Running-CanESM-VCS.md). 

       Iterate through 4-6 until you are satisfied that you changes are complete, and you want to hand them back for inclusion. At this
       point it is expected that you have a documenting run, done cleanly off a super-repo commit, which is stable.<br><br>

7. **Create a merge request upon completion** 

    On [gitlab](https://gitlab.science.gc.ca/CanESM/CanESM5) make a merge request between your branch and develop. 

<br>
## NOTES:

- According to the [rules](http://wiki.cccma.ec.gc.ca/~acrnncs/CanESM5_development_guide.pdf), only one person should be working
  on a branch at a time. If however you are collaborating on a branch, you must exercise extreme caution. In particular, if
  another user has updated the branch on gitlab, you will have to very carefully pull their changes, making absolutely sure to
  update the submodules (and avoiding catastrophe). Specifically, you must do:

        git submodule update --remote --merge

    But it would be prudent to educate yourself further about submodule merges.


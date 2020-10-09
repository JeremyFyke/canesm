CanESM code structure and version control
=========================================

Availablity and licensing
+++++++++++++++++++++++++

The full CanESM source code, including all utilities is published as open source,
under the
`Open Government License Canada <https://open.canada.ca/en/open-government-licence-canada>`_,
and is available at https://gitlab.com/cccma/canesm.

Download the source code
++++++++++++++++++++++++

The CanESM source code is version controlled using `git <https://git-scm.com/>`_. 
The most effective way to get the CanESM source code is to recursively clone the super repo:

```
git clone --recursive git@gitlab.com:cccma/canesm.git
```

Once the code has been obtained, users must be careful to keep the submodules consistent. A
series of special commands referred to here as `s-commands` have been developed to help
users work with the submodule structure efficiently. More details are provided in the `usage`
sections of this guide, and in the Contributors guide.

Languages and dependencies
++++++++++++++++++++++++++

The model source code is almost exlusively Fortran. There is a mix of free and fixed form Fortran in CanAM,
while the other components are freeform. Other utilities and scripts are written in shell (bash), Python and
Perl.

* All component require a fortran compiler (GNU & Intel are tested).
* CanAM depends on MPI, openmp, and BLAS / LAPACK math libraries
* NEMO depends on Perl, NetCDF and MPI
* CanCPL depends on NetCDF, MPI and `ESMF <https://www.earthsystemcog.org/projects/esmf/>`_.  
    

Code structure
++++++++++++++

To maintain modularity, the code is organized such that each model component has a
dedicated git repository for the version control of its source code. A dedicated
super-repository tracks each of the components as git submodules. In this way,
the super-repo keeps track of which specific versions of each component combine
together to form a functional version of CanESM. A commit of the CanESM
super-repo., which is representable by an eight-character truncated SHA1 checksum,
hence uniquely defines a version of the full CanESM source code.


This CanESM5 repository is referred to as the super-repo. There are six directories
at the top level of the super-repo:

============= ============================================================================================================
Component     Description
============= ============================================================================================================
 CanAM        The Canadian Atmosphere Model source code (also see CanDIAG). This is code strictly used by the model alone.

 CanDIAG      The AGCM diagnostics code, also including all code which overlaps between diagnostics and CanAM.

 CanCPL       The "new" coupler, built for CanAM-CanNEMO.

 CanNEMO      The CCCma configuration of NEMO.

 CCCma_tools  All scripts and utilities, which effectively make up the "CCCma environment".

 CONFIG       Example make_jobs and basefiles (this is not a submodule).
============= ============================================================================================================

The first five directories (CanAM, CanDIAG, CanCPL, CanNEMO and CCCma_tools) are git submodules.
That means each of these directories is an independent git repository, and is tracked by
git in the super-repo. The code in each submodule and the super-repo must be treated as separate
repositories, as described in the development instructions below. 

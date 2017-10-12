# CanESM: The Canadian Earth System Model

*Developed at the Canadian Centre for Climate Modelling and Analysis*

This respository includes all the source code, utilities and scripts required to compile and run CanESM5 and to do diagnostics (excluding 3rd party dependencies such as NetCDF).
The *official* version of the code is on the [ECCC gitlab server](https://gitlab.science.gc.ca/CanESM/CanESM5), which includes 
[issue tracking](https://gitlab.science.gc.ca/CanESM/CanESM5/issues) and a [wiki](https://gitlab.science.gc.ca/CanESM/CanESM5/wikis/home). This is only available from within 
the ECCC/Science networks, and requires a science.gc.ca login (same as for science.gc.ca machines).

## Purpose and scope

This Version Control System is intended to help modernize coding practises and to improve reproducibility of runs. Currently the mandate of the system is strictly only for CMIP6,
but the goal is to adopt this system for general development in the future. On the CCCma twiki page you will find a comprehensive backround document on the 
 [CanESM reproducibility strategy](http://wiki.cccma.ec.gc.ca/twiki/pub/Main/TechnicalDevelopmentAGCMVCS/cmip6_repeatability.pdf) and a practical
[CanESM5/CMIP6 development guide](http://wiki.cccma.ec.gc.ca/~acrnncs/CanESM5_development_guide.pdf). Note: this repository does not include the full history of CanESM, it begins from
a CanESM5 prototype.

## Layout

This CanESM5 repository is referred to as the *super-repo*. There are six directories at the top level of the super-repo:

 - CanAM       : The Canadian Atmosphere Model source code (also see CanDIAG). This is code strictly used by the model alone.

 - CanDIAG     : The AGCM diagnostics code, also including all code which overlaps between diagnostics and CanAM. 

 - CanCPL      : The "new" coupler, built for CanAM-CanNEMO.

 - CanNEMO     : The CCCma configuration of NEMO.

 - CCCma_tools : All scripts and utilities, which effectively make up the "CCCma environment".

 - CONFIG      : Example make_jobs and basefiles (this is not a submodule).
 
The first five directories (CanAM, CanDIAG, CanCPL, CanNEMO and CCCma_tools) are git *submodules*. That means each of these directories is an independent git repository,
and is tracked by git in the super-repo. The code in each submodule and the super-repo must be treated as separate repositories, as described in the development instructions below. 
The purpose of the super-repo is to keep track of which versions of the (submodule) code define a consistent and working version of the ESM (or AMIP configuration). Hence, a verion of the 
ESM is completely defined by a commit (SHA1 checksum) or tag of the super-repo.

## Running and modifying CanESM from Version Control

- Running instructions: [README-Running-CanESM-VCS.md](README-Running-CanESM-VCS.md).

- Developing instructions:  [README-Developing-CanESM-VCS.md](README-Developing-CanESM-VCS.md). 

## Contact

For questions about using the Version Control System: 
<neil.swart@canada.ca>, <jason.cole@canada.ca> or <larry.solheim@canada.ca>
            

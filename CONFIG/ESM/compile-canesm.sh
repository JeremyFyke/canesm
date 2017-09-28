#! /bin/sh
# This is a temporary placeholder based on Jason's script. It it to 
# be replaced by Larry with something better...


# Some parameters used in the build. Replacements done by setup-canesm
RUNID_ROOT=REPLACEMENT_RUNID_ROOT
# Where the source code was extracted to
my_canesm=${RUNID_ROOT}/CanESM
# runid, as always
runid=.
# The name of the cccjob which is used to get compiling parameters
# If you modify the dates in the make_job, modify this too.
my_cccjob=${runid}_2003m01_2004m12_job
# The true host machine
hst=. 

# Where we start, for later reference
WRK_DIR=`pwd`

# Source file to get the environment. This will be inserted by setup-canesm
. REPLACEMENT_PATH_TO_SOURCE
hash -r 

# Compile the diagnostics
if [ -s "$RUNID_ROOT/tools/compile_CanDIAG_${hst}" ] ; then
    cd $RUNPATH/PRODUCTION/${runid}/tools
    # Attempt creating needed program executables under "executables" subdirectory.
    echo $PATH
    time ./compile_CanDIAG_${hst} > compile_log_candiag.txt &
else
     echo "Missing expected $RUNID_ROOT/tools/compile_CanDIAG_${hst} file!"
fi

# Compile the AGCM
cd $WRK_DIR
build-exe -a ${my_cccjob} canesm_root=${my_canesm} > compile_log_canam.txt &

# How to figure dates? Model year dates make no sense in an exe
#save mc_${runid}_2003_m01_ab mc_${runid}_${date_out}_ab

# Compile the coupler

cd $WRK_DIR
build-exe -c ${my_cccjob} canesm_root=${my_canesm} > compile_log_cancpl.txt &

# How to figure dates? Model year dates make no sense in an exe
#save cpl_main mc_${runid}_2003_m01_cpl.exe

# Compile Nemo
# This doesnt work too well. Currently you have to specify a cancpl_ver,
# but it should just be the one already checked out on disk in canesm_root.

build-exe -x -n ${my_cccjob} canesm_root=${my_canesm} \
                             nemo_repo=${my_canesm}/CanNEMO \
                             cancpl_repo=${my_canesm}/CanCPL \
                             nemo_ver=HEAD \
                             cancpl_ver=HEAD > compile_log_cannemo.txt &

wait
# save blah blah

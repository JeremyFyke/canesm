#! /bin/sh
# Compilation script for CanESM5
#
#  *** SETTINGS ***
#
# The name of the model job which is used to get compiling parameters
# This must be set by the user.
#
MODEL_JOB=$1

if [ -z "$MODEL_JOB" ]; then
    echo "You must define MODEL_JOB in the compile script, or pass the job
          name as the first command line argument"
    exit 1
fi
#
# Some parameters used in the build. Replacements done by setup-canesm
# This is the root to the source code for this run. Typically this is
# configured by setup-canesm. The path is normally at a loction of:
# $RUNPATH_ROOT/users/$USER/PRODUCTION/RUNID
#
# Source the setup file. This should be configured by setup-canesm
. REPLACEMENT_PATH_TO_SOURCE

# *** COMPILATION ***
#
# The order IS important. Diagnostics MUST be compiled first.

# 1. Compile the diagnostics / programs
# If CANDIAG_REF_PATH is defined, we first check against this pre-compiled version, and only compile incrementally if anything has changed.
# If CANDIAG_REF_PATH is not defined, CanDIAG is fully compiled from scratch (slower, more space used, and redundant).
CANDIAG_REF_PATH=/home/ords/crd/ccrn/scrd101/ref_env/code ; export CANDIAG_REF_PATH

echo "Compiling CanDIAG..."
compile-canesm -p $CODE_ROOT model_job=$MODEL_JOB runid=$runid_env $CCRNSRC > .compile-canesm-candiag-$$.log 2>&1
status_candiag=$?
echo status_candiag=$status_candiag
if [ $status_candiag -ne 0 ] ; then
    echo "Compiling CanDIAG - ABORT!"
    echo "Please check .compile-canesm-candiag-$$.log"
    exit
else
    echo "Compiling CanDIAG - DONE!"
fi

# 2. Compile CanAM (with saving executable)
echo "Compiling CanAM..."
compile-canesm -as $CODE_ROOT model_job=$MODEL_JOB runid=$runid_env $CCRNSRC > .compile-canesm-canam-$$.log 2>&1 & pid_canam=$!

# 3. Compile CanCPL (with saving executable)
echo "Compiling CanCPL..."
compile-canesm -cs $CODE_ROOT model_job=$MODEL_JOB runid=$runid_env $CCRNSRC > .compile-canesm-cancpl-$$.log 2>&1 & pid_cancpl=$!

# 4. Compile CanNEMO (with saving executable)
echo "Compiling CanNEMO..."
compile-canesm -ns $CODE_ROOT model_job=$MODEL_JOB runid=$runid_env $CCRNSRC > .compile-canesm-cannemo-$$.log 2>&1 & pid_cannemo=$!

# retrieve exit status of background processes
wait $pid_canam ; status_canam=$? 
wait $pid_cancpl ; status_cancpl=$? 
wait $pid_cannemo ; status_cannemo=$? 

# Create symlinks to build directories for CanAM and CanCPL
rm -f build_agcm build_coupler
ln -s $CCRNSRC/build/agcm/build    build_agcm
ln -s $CCRNSRC/build/coupler/build build_coupler

# check exit status
echo status_canam=$status_canam
if [ $status_canam -ne 0 ] ; then
  echo "Compiling CanAM - ABORT!"
  echo "Please check .compile-canesm-canam-$$.log and build_canam/make-*"
fi

echo status_cancpl=$status_cancpl
if [ $status_cancpl -ne 0 ] ; then
  echo "Compiling CanCPL - ABORT!"
  echo "Please check .compile-canesm-cancpl-$$.log and coupler/make-*"
fi

echo status_cannemo=$status_cannemo
if [ $status_cannemo -ne 0 ] ; then
  echo "Compiling CanNEMO - ABORT!"
  echo "Please check .compile-canesm-cannemo-$$.log"
fi

if [ $status_canam -eq 0 -a $status_cancpl -eq 0 -a $status_cannemo -eq 0 ] ; then
  echo "Compiling ALL - DONE!"
else
  echo "Check for compilation errors in build_agcm/make-* and build_coupler/make-*"
fi

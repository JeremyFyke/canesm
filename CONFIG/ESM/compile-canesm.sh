#! /bin/sh
set -e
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

#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#
# config file
canesm_cfg_file=canesm.cfg
#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#

# Source the config file
. ${canesm_cfg_file}

# Run code checking and update logs
[ $production -eq 1 ] && flgs="" || flgs="-d"   # use 'development' mode if production is off
strict_check $flgs $runid compile canesm.cfg compile_${runid} cppdefs_*
[ $? -ne 0 ] && exit 1

# Determine float1 value
eval `grep -m 1 "^ *float1=" $MODEL_JOB`
if [ "$float1" = "on" ] ; then
  flag32bit="b"
else
  flag32bit=""
fi
#echo float1=$float1 flag32bit=$flag32bit

# *** COMPILATION ***
#
# The order IS important. Diagnostics MUST be compiled first.

# 1. Compile the diagnostics / programs
# If CANDIAG_REF_PATH is defined, we first check against this pre-compiled version, and only compile incrementally if anything has changed.
# If CANDIAG_REF_PATH is not defined, CanDIAG is fully compiled from scratch (slower, more space used, and redundant).
CANDIAG_REF_PATH=/home/ords/crd/ccrn/scrd101/ref_env/code ; export CANDIAG_REF_PATH

echo "Compiling CanDIAG..."
compile-canesm -p $CODE_ROOT model_job=$MODEL_JOB runid=$runid $CCRNSRC > .compile-canesm-candiag-$$.log 2>&1
# create merged diagnostic deck
make_merged_diag_deck
echo "Compiling CanDIAG - DONE!"

# 2. Compile CanAM (with saving executable)
echo "Compiling CanAM..."
compile-canesm -as${flag32bit} $CODE_ROOT model_job=$MODEL_JOB runid=$runid $CCRNSRC > .compile-canesm-canam-$$.log 2>&1 &

# 3. Compile CanCPL (with saving executable)
echo "Compiling CanCPL..."
compile-canesm -cs $CODE_ROOT model_job=$MODEL_JOB runid=$runid $CCRNSRC > .compile-canesm-cancpl-$$.log 2>&1 &

# 4. Compile CanNEMO (with saving executable)
echo "Compiling CanNEMO..."
nemo_opts=''
[ -n "$nemo_add_cpp_keys" ] && nemo_opts+=" nemo_add_cpp_keys=$nemo_add_cpp_keys"
[ -n "$nemo_del_cpp_keys" ] && nemo_opts+=" nemo_del_cpp_keys=$nemo_del_cpp_keys"
compile-canesm -ns $CODE_ROOT model_job=$MODEL_JOB runid=$runid_env nemo_config=$nemo_config $nemo_opts $CCRNSRC \
    > .compile-canesm-cannemo-$$.log 2>&1 &


wait

# Create symlinks to build directories for CanAM and CanCPL
rm -f build_agcm build_coupler build_nemo
ln -s $CCRNSRC/build/agcm/build    build_agcm
ln -s $CCRNSRC/build/coupler/build build_coupler
ln -s $CCRNSRC/build/nemo          build_nemo

echo "Compiling ALL - DONE!"

echo "Check for compilation errors in build_agcm/make-* and build_coupler/make-* !"


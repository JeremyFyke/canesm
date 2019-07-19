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

# Compile CanNEMO (with saving executable)
echo "Compiling CanNEMO..."
nemo_opts=''
[ -n "$nemo_add_cpp_keys" ] && nemo_opts+=" nemo_add_cpp_keys=$nemo_add_cpp_keys"
[ -n "$nemo_del_cpp_keys" ] && nemo_opts+=" nemo_del_cpp_keys=$nemo_del_cpp_keys"
[ -n "$nemo_exec" ]         && nemo_opts+=" nemo_exec=$nemo_exec"
[ -n "$nemo_config" ]       && nemo_opts+=" nemo_config=$nemo_config"
build_dir=${CCRNSRC}/build/nemo
build-exe -n -fs canesm_root=${CCRNSRC}/CanESM $MODEL_JOB build_dir=$build_dir runid=$runid $nemo_opts \
> .compile-canesm-cannemo-$$.log 2>&1 &

wait

# Create symlinks to build directories for CanAM and CanCPL
rm -f build_agcm build_coupler build_nemo
ln -s $CCRNSRC/build/nemo          build_nemo

echo "Compiling ALL - DONE!"

echo "Check for compilation errors in build_agcm/make-* and build_coupler/make-* !"


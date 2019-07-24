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
# build extensive list of build-nemo args
nemo_opts="srcpath=${CCRNSRC}/CanESM/CanNEMO cancpl_repo=${CCRNSRC}/CanESM/CanCPL"
[ -n "$nemo_add_cpp_keys" ] && nemo_opts+=" add_key=$nemo_add_cpp_keys"
[ -n "$nemo_del_cpp_keys" ] && nemo_opts+=" del_key=$nemo_del_cpp_keys"
[ -n "$nemo_exec" ]         && nemo_opts+=" exec=$nemo_exec"
[ -n "$nemo_config" ]       && nemo_opts+=" refcfg=$nemo_config cfg=$nemo_config"
[ -n "$nemo_arch" ]         && nemo_opts+=" arch=$nemo_arch"
echo "build-nemo opts: $nemo_opts" > .compile-canesm-cannemo-$$.log 
build-nemo -k -s $nemo_opts >> .compile-canesm-cannemo-$$.log 2>&1 &

wait

echo "Compiling ALL - DONE!"

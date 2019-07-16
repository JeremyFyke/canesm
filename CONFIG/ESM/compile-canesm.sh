#! /bin/bash
set -e
# Compilation script for CanESM5

Usage='Usage:

  compile-canesm.sh [-d] [-a] [-c] MODEL_JOB

  -d compile CanDIAG
  -a compile CanAM
  -c compile CanCPL
  -n compile CanNEMO

  If none of the flags are specified, compile all components.

  MODEL_JOB job must be specified and exist.
'
compile_CanDIAG=0
compile_CanAM=0
compile_CanCPL=0
compile_CanNEMO=0
while [[ "$#" -gt 0 ]] ; do
  case $1 in
    -d) compile_CanDIAG=1
      ;;
    -a) compile_CanAM=1
      ;;
    -c) compile_CanCPL=1
      ;;
    -n) compile_CanNEMO=1
      ;;
    *) MODEL_JOB=$1
      ;;
  esac
  shift
done
if [ -z "$MODEL_JOB" -o ! -s "$MODEL_JOB"  ]; then
  echo "You must define MODEL_JOB in the compile script, or pass the job
  name as the command line argument"
  echo "$Usage"
  exit 1
fi
# set all compile flags to 1 if they are all 0.
if [ $compile_CanDIAG -eq 0 -a $compile_CanAM -eq 0 -a $compile_CanCPL -eq 0 -a $compile_CanNEMO -eq 0 ] ; then
  compile_CanDIAG=1
  compile_CanAM=1
  compile_CanCPL=1
  compile_CanNEMO=1
fi
echo compile_CanDIAG=$compile_CanDIAG
echo compile_CanAM=$compile_CanAM
echo compile_CanCPL=$compile_CanCPL
echo compile_CanNEMO=$compile_CanNEMO
echo MODEL_JOB=$MODEL_JOB
#
#  *** SETTINGS ***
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

if [ $compile_CanDIAG -eq 1 ] ; then
  echo "Compiling CanDIAG..."
  build-exe -d canesm_root=${CCRNSRC}/CanESM $MODEL_JOB > .compile-canesm-candiag-$$.log 2>&1
  # create merged diagnostic deck
  make_merged_diag_deck
  echo "Compiling CanDIAG - DONE!"
fi

# 2. Compile CanAM (with saving executable)
if [ $compile_CanAM -eq 1 ] ; then
  echo "Compiling CanAM..."
  build_dir=${CCRNSRC}/build/agcm
  build-exe -a -fs${flag32bit} canesm_root=${CCRNSRC}/CanESM $MODEL_JOB build_dir=$build_dir runid=$runid \
   > .compile-canesm-canam-$$.log 2>&1 &
fi

# 3. Compile CanCPL (with saving executable)
if [ $compile_CanCPL -eq 1 ] ; then
  echo "Compiling CanCPL..."
  build_dir=${CCRNSRC}/build/coupler
  build-exe -cs canesm_root=${CCRNSRC}/CanESM $MODEL_JOB build_dir=$build_dir runid=$runid \
   > .compile-canesm-cancpl-$$.log 2>&1 &
fi

# 4. Compile CanNEMO (with saving executable)
if [ $compile_CanNEMO -eq 1 ] ; then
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
fi

wait

# create symlinks to build directories
if [ $compile_CanAM -eq 1 ] ; then
  rm -f build_agcm ; ln -s $CCRNSRC/build/agcm/build build_agcm
fi
if [ $compile_CanCPL -eq 1 ] ; then
  rm -f build_coupler ; ln -s $CCRNSRC/build/coupler/build build_coupler
fi

echo "Compiling ALL - DONE!"
echo "Check for compilation errors in build_agcm/make-* and build_coupler/make-* !"

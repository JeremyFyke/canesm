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
#======================
# Set Default variables
#======================
canesm_cfg_file=canesm.cfg
CANDIAG_REF_PATH=/home/ords/crd/ccrn/scrd101/ref_env/code ; export CANDIAG_REF_PATH # location of reference diag executables

#==============
# Parse CL Args
#==============
compile_CanDIAG=0
compile_CanAM=0
compile_CanCPL=0
compile_CanNEMO=0
while [[ "$#" -gt 0 ]] ; do
    case $1 in
        -d) compile_CanDIAG=1 ;;
        -a) compile_CanAM=1 ;;
        -c) compile_CanCPL=1 ;;
        -n) compile_CanNEMO=1 ;;
         *) MODEL_JOB=$1 ;;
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

#=======================
# Setup Run Environment
#=======================

# Source the environment file. 
#   - The path to the proper file is set when setup-canesm is called
. REPLACEMENT_PATH_TO_SOURCE  

# Source the config file
. ${canesm_cfg_file}

#==================================
# Run code checking and update logs
#==================================
[ $production -eq 1 ] && flgs="" || flgs="-d"   # use 'development' mode if production is off
strict_check $flgs $runid compile canesm.cfg compile_${runid}
[ $? -ne 0 ] && exit 1

#===========================
# Compile Desired Components
#===========================
# Note: the order IS important. Diags must be compiled first

# Determine float1 value
eval `grep -m 1 "^ *float1=" $MODEL_JOB`
if [ "$float1" = "on" ] ; then
    flag32bit="b"
else
    flag32bit=""
fi

#-------------------------------
# Compile Diagnostics / Programs
#-------------------------------
# If CANDIAG_REF_PATH is defined, check against the pre-compiled version, and only compile incrementally 
# if anything has changed. 
# If CANDIAG_REF_PATH is not defined, CanDIAG is fully compiled from scratch (slower, more space used, and redundant).
if [ $compile_CanDIAG -eq 1 ] ; then
    echo "Compiling CanDIAG..."
    compile_CanDIAG > .compile-canesm-candiag-$$.log 2>&1
    # create merged diagnostic script
    make_merged_diag_script
    echo "Compiling CanDIAG - DONE!"
fi

#-----------------------
# Compile and Save CanAM 
#-----------------------
# TO DO:
#   - add consideration for "sizes"
if [ $compile_CanAM -eq 1 ] ; then
    echo "Compiling CanAM..."
    AGCM_build_dir=${CCRNSRC}/CanESM/CanAM/build
    CPPDEF_CONFIG_FILE=${AGCM_build_dir}/cppdef_config.h
    CPPDEF_SIZES_FILE=
    
    # setup build environment
    cd $AGCM_build_dir
    source comp_env

    # create cpp file from canesm.cfg definitions
    if [[ ! -f "$CPPDEF_CONFIG_FILE" ]]; then
        cat $cppdefs_file > $CPPDEF_CONFIG_FILE 
        cat $cppdefs_diag >> $CPPDEF_CONFIG_FILE
    else
        printf "\n\t $CPPDEF_CONFIG_FILE already exists in $AGCM_build_dir...\n"
        printf "\t Using existing copy... delete it if you want a new one created from your canesm.cfg settings\n\n"
    fi

    # compile and place into background
    make > ${WRK_DIR}/.compile-canesm-canam-$$.log 2>&1 &
    cd ${WRK_DIR}

    #build_dir=${CCRNSRC}/build/agcm
    #build-exe -a -s${flag32bit} canesm_root=${CCRNSRC}/CanESM $MODEL_JOB build_dir=$build_dir runid=$runid \
    #    > .compile-canesm-canam-$$.log 2>&1 &
fi

#------------------------
# Compile and Save CanCPL
#------------------------
# TO DO:
#   - add consideration for "sizes"
if [ $compile_CanCPL -eq 1 ] ; then
    echo "Compiling CanCPL..."
    CPL_build_dir=${CCRNSRC}/CanESM/CanCPL/build
    CPPDEF_CONFIG_FILE=${CPL_build_dir}/cppdef_config.h
    CPPDEF_SIZES_FILE=

    # setup build environment
    cd $CPL_build_dir
    source comp_env

    # create cpp file from canesm.cfg definitions
    if [[ ! -f "$CPPDEF_CONFIG_FILE" ]]; then
        cat $cppdefs_file > $CPPDEF_CONFIG_FILE 
        cat $cppdefs_diag >> $CPPDEF_CONFIG_FILE
    else
        printf "\n\t $CPPDEF_CONFIG_FILE already exists in $CPL_build_dir...\n"
        printf "\t Using existing copy... delete it if you want a new one created from your canesm.cfg settings\n\n"
    fi

    # compile and place into background
    make > ${WRK_DIR}/.compile-canesm-cancpl-$$.log 2>&1 &
    cd ${WRK_DIR}

    #build_dir=${CCRNSRC}/build/coupler
    #build-exe -c -s canesm_root=${CCRNSRC}/CanESM $MODEL_JOB build_dir=$build_dir runid=$runid \
    #    > .compile-canesm-cancpl-$$.log 2>&1 &
fi

#-------------------------
# Compile and Save CanNEMO
#-------------------------
# Put into background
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

# derive date string to be used in the saving of the executable
if (( compile_CanAM == 1 )) || (( compile_CanCPL == 1 )) ; then
  start_date=(${start_time//:/ }) # replace : with " " and turn into array
  start_year=${start_date[0]}     # first element will always be the year
  start_month=${start_date[1]:-1} # IF a mnth was given use it, else default to 1

  if (( start_month == 1 )); then
    # we start from a restart from start_year-1, at the end of the 12 month
    save_year=$(( start_year - 1 ))
    save_mnth=12
  else 
    # just use previous month
    save_year=$start_year
    save_mnth=$(echo $start_month | awk '{printf "%02d", $1-1}')
  fi
fi

# create symlinks to build directories and save required executables
if [ $compile_CanAM -eq 1 ] ; then
  rm -f build_agcm ; ln -s $AGCM_build_dir build_agcm
  cd build_agcm
  save AGCM mc_${runid}_${save_year}_m${save_mnth}_ab
  cd $WRK_DIR
fi
if [ $compile_CanCPL -eq 1 ] ; then
  rm -f build_coupler ; ln -s $CPL_build_dir build_coupler
  cd build_coupler
  save CPL mc_${runid}_${save_year}_m${save_mnth}_cpl.exe
  cd $WRK_DIR
fi

echo "Compiling ALL - DONE!"
echo "Check for compilation errors in .compile-canesm-* !"

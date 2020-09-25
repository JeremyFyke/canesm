#! /bin/bash
set -e
# Compilation script for CanESM5

Usage='Usage:

  compile-canesm.sh [-d] [-a] [-c] [-n] [-f] MODEL_JOB

  -d compile CanDIAG
  -a compile CanAM
  -c compile CanCPL
  -n compile CanNEMO
  -f force a clean compilation

  If none of the flags are specified, compile all components reusing files that 
  may have already been generated.

  MODEL_JOB job must be specified and exist.
'
#======================
# Set Default variables
#======================
canesm_cfg_file=canesm.cfg
cppdef_config_file=$(pwd)/cppdef_config.h
cppdef_sizes_file=$(pwd)/cppdef_sizes.h

#==============
# Parse CL Args
#==============
compile_diags=0
compile_atmos=0
compile_cpl=0
compile_nemo=0
clean_compile=0
while [[ "$#" -gt 0 ]] ; do
    case $1 in
        -d) compile_diags=1 ;;
        -a) compile_atmos=1 ;;
        -c) compile_cpl=1 ;;
        -n) compile_nemo=1 ;;
        -f) clean_compile=1 ;;
         *) MODEL_JOB=$1 ;;
    esac
    shift
done

# user must provide a jobstring file that is non-zero in size
if [[ -z "$MODEL_JOB" ]] || [[ ! -s "$MODEL_JOB" ]]; then
    echo "MODEL_JOB must be provided as a command line argument and be a file of non-zero size!"
    echo "$Usage"
    exit 1
fi

# set all compile flags to 1 if they are all 0.
if (( compile_diags == 0 )) && (( compile_atmos == 0 )) && (( compile_cpl == 0 )) && (( compile_nemo == 0 )); then
    compile_diags=1
    compile_atmos=1
    compile_cpl=1
    compile_nemo=1
fi
echo compile_diags=$compile_diags
echo compile_atmos=$compile_atmos
echo compile_cpl=$compile_cpl
echo compile_nemo=$compile_nemo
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
[[ $production -eq 1 ]] && flgs="" || flgs="-d"   # use 'development' mode if production is off
strict_check $flgs $runid compile canesm.cfg compile_${runid}
[[ $? -ne 0 ]] && exit 1

#======================
# Generate cppdef files
#======================
# clean existing cppfiles if clean compile is requested
if (( clean_compile == 1 )); then
    [[ -f "$cppdef_sizes_file" ]] && rm $cppdef_sizes_file
    [[ -f "$cppdef_config_file" ]] && rm $cppdef_config_file
fi

# generate sizes file to be used by AGCM, Coupler, and external coupler code in NEMO
if [[ ! -f "$cppdef_sizes_file" ]]; then
    printf "\ngenerating $cppdef_sizes_file from $MODEL_JOB\n"
    set_sizes $MODEL_JOB $cppdef_sizes_file
else
    printf "\n$cppdef_sizes_file already exists ...\n"
    printf "Using existing copy... delete it or compile with '-f' if you want a new one created from $MODEL_JOB \n\n"
fi

# generate cpp file from canesm.cfg definitions
if [[ ! -f "$cppdef_config_file" ]]; then
    printf "\ngenerating $cppdef_config_file from $canesm_cfg_file\n"
    cat $cppdefs_file > $cppdef_config_file 
    cat $cppdefs_diag >> $cppdef_config_file
else
    printf "\n$cppdef_config_file already exists ...\n"
    printf "Using existing copy... delete it or compile with '-f' if you want a new one created from $canesm_cfg_file settings\n\n"
fi

#===========================
# Compile Desired Components
#===========================
# Note: the order IS important. Diags must be compiled first
#-------------------------------
# Compile Diagnostics / Programs
#-------------------------------
if (( compile_diags == 1 )) ; then
    # To Do: Add consideration for sizes file - at the moment it just uses the default

    echo "Compiling CanDIAG..."
    CanDIAG_build_dir=${CCRNSRC}/CanESM/CanDIAG/build

    if (( clean_compile == 1 )); then 
        ( cd $CanDIAG_build_dir; make clean )
    fi
    cd $CanDIAG_build_dir
    source comp_env
    make -j4 all > ${WRK_DIR}/.compile-canesm-candiag-$$.log 2>&1
    cd -

    # create merged diagnostic script
    make_merged_diag_script
    echo "Compiling CanDIAG - DONE!"
fi

#---------------
# Compile CanAM 
#---------------
if (( compile_atmos == 1 )) ; then
    echo "Compiling CanAM..."
    AGCM_build_dir=${CCRNSRC}/CanESM/CanAM/build
    AGCM_cppdef_config_link=${AGCM_build_dir}/$(basename $cppdef_config_file)
    AGCM_cppdef_sizes_link=${AGCM_build_dir}/$(basename $cppdef_sizes_file)

    if (( clean_compile == 1 )); then
        # clean files/links in build dirs such that newly generated ones will be used
        [[ -f "$AGCM_cppdef_sizes_link" ]] && rm $AGCM_cppdef_sizes_link
        [[ -f "$AGCM_cppdef_config_link" ]] && rm $AGCM_cppdef_config_link
    fi

    # handle cpp sizes file
    if [[ ! -f "$AGCM_cppdef_sizes_link" ]]; then
        # link in file
        ln -s $cppdef_sizes_file $AGCM_cppdef_sizes_link
    fi

    # handle cpp config file
    if [[ ! -f "$AGCM_cppdef_config_link" ]]; then
        # link in file
        ln -s $cppdef_config_file $AGCM_cppdef_config_link
    fi

    # setup build environment
    cd $AGCM_build_dir
    source comp_env

    # compile and place into background
    #   - save happens below
    (( clean_compile == 1 )) && make clean
    make agcm32bit=$agcm32bit > ${WRK_DIR}/.compile-canesm-canam-$$.log 2>&1 &
    cd $WRK_DIR
fi

#----------------
# Compile CanCPL
#----------------
if (( compile_cpl == 1 )) ; then
    echo "Compiling CanCPL..."
    CPL_build_dir=${CCRNSRC}/CanESM/CanCPL/build
    CPL_cppdef_config_link=${CPL_build_dir}/$(basename $cppdef_config_file)
    CPL_cppdef_sizes_link=${CPL_build_dir}/$(basename $cppdef_sizes_file)

    if (( clean_compile == 1 )); then
        # clean files/links in build dirs such that newly generated ones will be used
        [[ -f "$CPL_cppdef_sizes_link" ]] && rm $CPL_cppdef_sizes_link
        [[ -f "$CPL_cppdef_config_link" ]] && rm $CPL_cppdef_config_link
    fi

    # handle cpp sizes file
    if [[ ! -f "$CPL_cppdef_sizes_link" ]]; then
        # link in file
        ln -s $cppdef_sizes_file $CPL_cppdef_sizes_link
    fi

    # handle cpp config file
    if [[ ! -f "$CPL_cppdef_config_link" ]]; then
        # link in file
        ln -s $cppdef_config_file $CPL_cppdef_config_link
    fi

    # setup build environment
    cd $CPL_build_dir
    source comp_env

    # compile and place into background
    #   - save happens below
    (( clean_compile == 1 )) && make clean
    make > ${WRK_DIR}/.compile-canesm-cancpl-$$.log 2>&1 &
    cd $WRK_DIR
fi

#-----------------
# Compile CanNEMO
#-----------------
if (( compile_nemo == 1 )) ; then
    echo "Compiling CanNEMO..."
    # build array of arguments for build-nemo
    #   -> array needed to handle space delimited list that may come from add_key/del_key
    NEMO_repo_path=${CCRNSRC}/CanESM/CanNEMO
    nemo_opts=( srcpath=${NEMO_repo_path} exec=${nemo_exec} cfg=${nemo_config} arch=${nemo_arch} )
    [[ -n "$nemo_add_cpp_keys" ]] && nemo_opts+=( add_key="${nemo_add_cpp_keys}" )
    [[ -n "$nemo_del_cpp_keys" ]] && nemo_opts+=( del_key="${nemo_del_cpp_keys}" )
    (( clean_compile == 1 ))      && nemo_opts=( "-f" "${nemo_opts[@]}")

    # compile and save nemo executable
    # Note: we may prefer to save the executable in the same way as the other executables
    echo 'build-nemo -p $CCRNSRC/executables -j 12 '"${nemo_opts[@]}" > ${WRK_DIR}/.compile-canesm-cannemo-$$.log
    build-nemo -p $CCRNSRC/executables -j 12 "${nemo_opts[@]}" >> ${WRK_DIR}/.compile-canesm-cannemo-$$.log 2>&1 &
fi

wait
echo "Compiling ALL - DONE!"

#================================================
# Save Executables (ocean done within build-nemo)
#================================================

# derive date string to be used in the saving of the executable
if (( compile_atmos == 1 )) || (( compile_cpl == 1 )) ; then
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
if (( compile_atmos == 1 )) ; then
    rm -f build_agcm ; ln -s $AGCM_build_dir build_agcm
    cd build_agcm
    save AGCM mc_${runid}_${save_year}_m${save_mnth}_ab
    cd $WRK_DIR
fi
if (( compile_cpl == 1 )) ; then
    rm -f build_coupler ; ln -s $CPL_build_dir build_coupler
    cd build_coupler
    save CPL mc_${runid}_${save_year}_m${save_mnth}_cpl.exe
    cd $WRK_DIR
fi

echo "Check for compilation errors in .compile-canesm-* !"

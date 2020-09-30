#! /bin/bash
set -e
# Compilation script for CanESM5

Usage='Usage:

  compile-canesm.sh [-d] [-a] [-c] [-f] MODEL_JOB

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
compile_CanDIAG=0
compile_CanAM=0
compile_CanCPL=0
compile_CanNEMO=0
clean_compile=0
while [[ "$#" -gt 0 ]] ; do
    case $1 in
        -d) compile_CanDIAG=1 ;;
        -a) compile_CanAM=1 ;;
        -c) compile_CanCPL=1 ;;
        -n) compile_CanNEMO=1 ;;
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
if (( compile_CanDIAG == 0 )) && (( compile_CanAM == 0 )) && (( compile_CanCPL == 0 )) && (( compile_CanNEMO == 0 )); then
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
if (( compile_CanDIAG == 1 )) ; then
    # "clean" compile is not currently supported with diag programs, warn user
    if (( clean_compile == 1 )); then 
        printf "\nWarning: clean compile option is currently not supported by the diag program compilation\n\n"
    fi
    echo "Compiling CanDIAG..."
    compile_CanDIAG > .compile-canesm-candiag-$$.log 2>&1
    # create merged diagnostic script
    make_merged_diag_script
    echo "Compiling CanDIAG - DONE!"
fi

#---------------
# Compile CanAM 
#---------------
if (( compile_CanAM == 1 )) ; then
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
if (( compile_CanCPL == 1 )) ; then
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
if (( compile_CanNEMO == 1 )) ; then
    echo "Compiling CanNEMO..."
    NEMO_build_dir=${CCRNSRC}/CanESM/CanNEMO/nemo/CONFIG
    NEMO_ext_src_dir=${CCRNSRC}/CanESM/CanNEMO/nemo/NEMO/external
    needed_cpl_src_file=${CCRNSRC}/CanESM/CanCPL/src/comm/com_cpl.F90
    NEMO_cpl_src_file=${NEMO_ext_src_dir}/com_cpl.F90

    # nemo compilation utils only respect header files with ".h90" extensions, so make links compliant with this
    NEMO_cppdef_config_link=${NEMO_ext_src_dir}/$(basename $cppdef_config_file .h).h90
    NEMO_cppdef_sizes_link=${NEMO_ext_src_dir}/$(basename $cppdef_sizes_file .h).h90

    if (( clean_compile == 1 )); then
        # clean files/links to ensure clean compilation
        [[ -f "$NEMO_cppdef_sizes_link" ]] && rm $NEMO_cppdef_sizes_link
        [[ -f "$NEMO_cppdef_config_link" ]] && rm $NEMO_cppdef_config_link

        NEMO_tmp_build_dirs="BLD WORK"
        for tmpdir in $NEMO_tmp_build_dirs; do
            dir2clean=${NEMO_build_dir}/${nemo_config}/${tmpdir}
            [[ -d "$dir2clean" ]] && rm -rf $dir2clean 
        done
    fi

    # link in external cpp sizes file
    if [[ ! -f "$NEMO_cppdef_sizes_link" ]]; then
        # link in file
        ln -s $cppdef_sizes_file $NEMO_cppdef_sizes_link
    fi

    # link in external cpp config file 
    if [[ ! -f "$NEMO_cppdef_config_link" ]]; then
        # link in file
        ln -s $cppdef_config_file $NEMO_cppdef_config_link
    fi

    # copy in external coupler code, and alter include statements to use .h90 files
    cp -f $needed_cpl_src_file $NEMO_cpl_src_file
    sed -i "s/$(basename $cppdef_config_file)/$(basename $NEMO_cppdef_config_link)/g" $NEMO_cpl_src_file
    sed -i "s/$(basename $cppdef_sizes_file)/$(basename $NEMO_cppdef_sizes_link)/g" $NEMO_cpl_src_file

    # navigate to build location and get compilation environment
    cd $NEMO_build_dir
    source comp_env

    # build additional argument list
    add_nemo_opts=""
    [[ -n "$nemo_add_cpp_keys" ]] && add_nemo_opts+='add_key "'$nemo_add_cpp_keys'"'
    [[ -n "$nemo_del_cpp_keys" ]] && add_nemo_opts+='del_key "'$nemo_del_cpp_keys'"'

    # compile and place into background
    #   - save happens below
    ./makenemo -j 12 -m $nemo_arch -n $nemo_config $add_nemo_opts > ${WRK_DIR}/.compile-canesm-cannemo-$$.log 2>&1 &
    cd $WRK_DIR
fi

wait
echo "Compiling ALL - DONE!"

#=================
# Save Executables
#=================

# derive date string to be used in the saving of the executable
if (( compile_CanAM == 1 )) || (( compile_CanCPL == 1 )) ; then
    start_date=(${start_time//:/ }) # replace : with " " and turn into array
    start_year=${start_date[0]}     # first element will always be the year
    start_month=${start_date[1]:-1} # IF a mnth was given use it, else default to 1

    if (( start_month == 1 )); then
        # we start from a restart from start_year-1, at the end of the 12 month
        save_year=$(echo $start_year | awk '{printf "%04d", $1-1}')
        save_mnth=12
    else 
        # just use previous month
        save_year=$(echo $start_year | awk '{printf "%04d", $1}')
        save_mnth=$(echo $start_month | awk '{printf "%02d", $1-1}')
    fi
fi

# create symlinks to build directories and save required executables
if (( compile_CanAM == 1 )) ; then
    rm -f build_agcm ; ln -s $AGCM_build_dir build_agcm
    cd build_agcm
    save AGCM mc_${runid}_${save_year}_m${save_mnth}_ab
    cd $WRK_DIR
fi
if (( compile_CanCPL == 1 )) ; then
    rm -f build_coupler ; ln -s $CPL_build_dir build_coupler
    cd build_coupler
    save CPL mc_${runid}_${save_year}_m${save_mnth}_cpl.exe
    cd $WRK_DIR
fi
if (( compile_CanNEMO == 1 )); then
    rm -f build_nemo ; ln -s $NEMO_build_dir build_nemo
    cd build_nemo
    save ${nemo_config}/BLD/bin/nemo.exe $nemo_exec
    cd $WRK_DIR
fi

echo "Check for compilation errors in .compile-canesm-* !"

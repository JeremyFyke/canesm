#! /bin/bash
set -e
# Compilation script for CanESM5

Usage='Usage:

  compile-canesm.sh [-d] [-a] [-c] [-n] [-f] [-h] [config_file=/path/to/config/file] [agcm_nl=/path/to/agcm/crit/parm/namelist]

  Flags:
      -d compile CanDIAG
      -a compile CanAM
      -c compile CanCPL
      -n compile CanNEMO
      -f force a clean compilation
      -l copy the code compile code locally, as opposed to in the source repository
      -h display this usage message!

  If none of the flags are specified, compile all components for the config specified in the 
  main config file, reusing files that may have already been generated.

  Arguments:
    config_file :   (optional) file containing the configuration parameters to be used in this compilation.
                               Defaults to canesm.cfg in the current working directory.
    agcm_nl     :   (optional) namelist file containing critical agcm parameters that is used to generate
                               a consistent cpp key "sizes" file to be used in the agcm compilation.
                               Defaults to config/modl.dat_${runid} in the current working directory.
'
#=====================
# Set Default Options
#=====================
compile_diags=0
compile_atmos=0
compile_cpl=0
compile_nemo=0
local_compilation=0
user_defined_compilation=0
generate_cpp_files=0
clean_compile=0

#==============
# Parse CL Args
#==============
# FLAGS
while getopts dacnflh opt; do
    case $opt in
        d) compile_diags=1; user_defined_compilation=1 ;;
        a) compile_atmos=1; user_defined_compilation=1 ;;
        c) compile_cpl=1;   user_defined_compilation=1 ;;
        n) compile_nemo=1;  user_defined_compilation=1 ;;
        f) clean_compile=1      ;;
        l) local_compilation=1  ;;
        h) echo "$Usage"; exit    ;;
        ?) echo "$Usage"; exit 1  ;;
    esac
done
shift $(( OPTIND - 1 ))

# ARGUMENTS
for arg in "$@"; do
    case $arg in
        *=*)
            var=$(echo $arg | awk -F\= '{printf "%s",$1}')
            val=$(echo $arg | awk -F\= '{printf "%s",$2}')
            case $var in
                config_file) user_canesm_cfg_file="$val" ;; # user defined config file 
                    agcm_nl) user_agcm_namelist="$val"   ;; # user defined agcm_namelist file
                          *) echo "Invalid command line arg --> $arg <--"
                             echo "$Usage"
                             exit 1 ;;
            esac ;;
          *) echo "Invalid command line arg --> $arg <--"
             echo "$Usage"
             exit 1 ;;
    esac
done

#===================================
# Source high level config settings 
#===================================
if [[ -z "$user_canesm_cfg_file" ]]; then
    canesm_cfg_file=canesm.cfg
else
    canesm_cfg_file=$user_canesm_cfg_file
fi
. ${canesm_cfg_file}

# Make sure the compilation script has the correct variables
[[ -z "$WRK_DIR" ]]             && { echo "WRK_DIR must be defined and point to the setup directory! Check your config/envionment files"; exit 1; }
[[ -z "$EXEC_STORAGE_DIR" ]]    && { echo "EXEC_STORAGE_DIR must be defined! Check your config/environment files"; exit 1; }
[[ -z "$CANESM_SRC_ROOT" ]]     && { echo "CANESM_SRC_ROOT must be defined! Check your config/environment files"; exit 1; }
[[ -z "$COMPILER" ]]            && { echo "COMPILER must be defined! Check your config/environment files"; exit 1; }
[[ -z "$PLATFORM" ]]            && { echo "PLATFORM must be defined! Check your config/environment files"; exit 1; }
[[ -z "$RUNID" ]]               && { echo "RUNID must be defined! Check your config/environment files"; exit 1; }
[[ -z "$CONFIG" ]]              && { echo "CONFIG must be defined! Check you confi/environment files"; exit 1; }

#=========================
# Set inherited variables
#=========================
# define target names
agcm_target=${EXEC_STORAGE_DIR}/mc_${RUNID}_ab
cpl_target=${EXEC_STORAGE_DIR}/mc_${RUNID}_cpl.exe
nemo_target=${EXEC_STORAGE_DIR}/${nemo_exec}
diag_bin_dir=${EXEC_STORAGE_DIR}/bin_diag

# define the namelist that contains AGCM settings
#   - this is used to generate the cpp "sizes" file for the AGCM, but eventually the AGCM
#     should be updated to truely read these params in via a namelist read
if [[ -z "$user_agcm_namelist" ]]; then
    agcm_namelist=${WRK_DIR}/config/namelists/modl.dat
else
    agcm_namelist=${user_agcm_namelist}
fi

# define cpp key files
cppdef_config_file=${WRK_DIR}/config/cppdef_config.h
cppdef_sizes_file=${WRK_DIR}/config/cppdef_sizes.h

# determine the targets for this config, and if necessary, determine what to compile
case $CONFIG in
    ESM) targets="$agcm_target $cpl_target $nemo_target";
         generate_cpp_files=1; 
         [[ $user_defined_compilation -eq 0 ]] && compile_atmos=1; compile_cpl=1; compile_nemo=1; compile_diags=1 ;;
   AMIP) targets="$agcm_target $cpl_target";
         generate_cpp_files=1; 
         [[ $user_defined_compilation -eq 0 ]] && compile_atmos=1; compile_cpl=1; compile_diags=1 ;;
   OMIP) targets="$nemo_target";
         [[ $user_defined_compilation -eq 0 ]] && compile_nemo=1 ;;
      *) echo "Unknown 'CONFIG' value! config must equal one of ESM/AMIP/OMIP! Check your config/environment files"; exit 1;;
esac
echo "compile_diags=$compile_diags"
echo "compile_atmos=$compile_atmos"
echo "compile_cpl=$compile_cpl"
echo "compile_nemo=$compile_nemo"

# determine where the compilation will happen
if (( local_compilation == 1 )); then
    # compile locally
    canesm_src="$(pwd)/canesm"
    echo "compiling in a local, temporary, source location: $canesm_src"
    cp -rp ${CANESM_SRC_ROOT} ${canesm_src}
else 
    # compile in the source location
    canesm_src=${CANESM_SRC_ROOT}
fi

#==================================
# Setup the compilation environment
#==================================
compilation_env_file=${WRK_DIR}/config/compilation_environment
source $compilation_env_file

#==========================================================
# Run code checking and update logs for ECCC platforms
#==========================================================
if (( CODE_CHECKS == 1 )) ; then 
    [[ $production -eq 1 ]] && flgs="" || flgs="-d"   # use 'development' mode if production is off
    strict_check $flgs $RUNID compile canesm.cfg compile_${RUNID}
    [[ $? -ne 0 ]] && exit 1
fi

#======================
# Generate cppdef files
#======================
# QUESTION: should this be moved to `make_job`?
if (( generate_cpp_files == 1 )); then 

    # clean existing cppfiles if clean compile is requested
    if (( clean_compile == 1 )); then
        [[ -f "$cppdef_sizes_file" ]] && rm $cppdef_sizes_file
        [[ -f "$cppdef_config_file" ]] && rm $cppdef_config_file
    fi

    # generate AGCM sizes file, which is (in addition to the AGCM) is used in the compilation of CanCPL and CanNEMO due to coupling interfaces
    if [[ ! -f "$cppdef_sizes_file" ]]; then
        printf "\ngenerating $cppdef_sizes_file from $agcm_namelist\n"
        set_sizes $agcm_namelist $cppdef_sizes_file
    else
        printf "\n$cppdef_sizes_file already exists ...\n"
        printf "Using existing copy... delete it or compile with '-f' if you want a new one created from $agcm_namelist\n\n"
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

fi

#===========================
# Compile Desired Components
#===========================
mkdir -p ${EXEC_STORAGE_DIR}
#-------------------------------
# Compile Diagnostics / Programs
#-------------------------------
if (( compile_diags == 1 )) ; then

    # compare against reference library at CANDIAG_REF_PATH if it exists
    if [[ -n $CANDIAG_REF_PATH ]] && [[ -d $CANDIAG_REF_PATH ]]; then
        candiag_ref_exists=1
    else
        candiag_ref_exists=0
    fi

    if (( candiag_ref_exists == 1 )); then
        user_candiag_src=${canesm_src}/CanDIAG
        user_tmp_md5sum_file=${WRK_DIR}/.user_candiag_md5sums
        ref_tmp_md5sum_file=${WRK_DIR}/.ref_candiag_md5sums
        candiag_updates=0

        # create a file that contains the checksum info for every file in user/reference diag source dir
        get_candiag_checksum_file(){
            src_dir=$1
            md5sum_file=$2
            invoke_dir=$(pwd)
            cd $src_dir
            find lssub lspgm -type f -exec md5sum {} + | sort -k 2 > $md5sum_file
            md5sum diag_sizes.f90 >> $md5sum_file
            cd $invoke_dir
        }
        get_candiag_checksum_file $user_candiag_src $user_tmp_md5sum_file
        get_candiag_checksum_file $CANDIAG_REF_PATH $ref_tmp_md5sum_file

        # check for differences
        diff -u $user_tmp_md5sum_file $ref_tmp_md5sum_file > /dev/null 2>&1 || candiag_updates=1
        rm -f $user_tmp_md5sum_file
        rm -f $ref_tmp_md5sum_file
    fi

    # if there are differences, recompile, else use precompiled version
    CanDIAG_build_dir=${canesm_src}/CanDIAG/build
    cd $CanDIAG_build_dir
    if (( candiag_updates == 1 || clean_compile == 1 || candiag_ref_exists == 0 )) ; then
        echo "Compiling CanDIAG..."

        # check if the reference library was previously linked in
        if [[ -L "bin" ]]; then
            make clean 2> /dev/null # swallow warnings about no arguments
        fi

        # clean if user requested it
        if (( clean_compile == 1 )); then 
            make clean 2> /dev/null # swallow warnings about no arguments
        fi

        # link in necessary make template
        make_template=make.template.${COMPILER}
        [[ -e $make_template ]] || ln -s ${WRK_DIR}/config/${make_template}

        # compile
        make COMPILER_TEMPLATE=${make_template} \
            -j 4 > ${WRK_DIR}/.compile-canesm-candiag-$$.log 2>&1

        echo "Compiling CanDIAG - DONE!"
    else
        echo "Using CanDIAG Reference Library..."
        make clean 2> /dev/null # clean existing links/dirs and swallow warnings about no arguments
        ln -s ${CANDIAG_REF_PATH}/build/bin bin
        ln -s ${CANDIAG_REF_PATH}/build/lib64 lib64
        ln -s ${CANDIAG_REF_PATH}/build/lib32 lib32
    fi
    cd $WRK_DIR
fi

#---------------
# Compile CanAM
#---------------
if (( compile_atmos == 1 )) ; then
    echo "Compiling CanAM..."
    AGCM_build_dir=${canesm_src}/CanAM/build

    if (( clean_compile == 1 )); then
        ( cd $AGCM_build_dir; make clean 2> /dev/null) # hide warnings from make caused by zero arguments
    fi

    # compile and place into background
    #   - save happens below
    (   cd $AGCM_build_dir;                                                     \
        make agcm32bit=$agcm32bit                                               \
             CPP_CONFIG_FILE=$cppdef_config_file                                \
             CPP_SIZES_FILE=$cppdef_sizes_file                                  \
             MKMF_TEMPLATE=${WRK_DIR}/config/mkmf.template.${COMPILER}          \
             > ${WRK_DIR}/.compile-canesm-canam-$$.log 2>&1                     \
    ) &
fi

#----------------
# Compile CanCPL
#----------------
if (( compile_cpl == 1 )) ; then
    echo "Compiling CanCPL..."
    CPL_build_dir=${canesm_src}/CanCPL/build

    if (( clean_compile == 1 )); then
        ( cd $CPL_build_dir; make clean 2> /dev/null ) # hide warnings from make caused by zero arguments
    fi

    # compile and place into background
    #   - save happens below
    (   cd $CPL_build_dir;                                                      \
        make CPP_CONFIG_FILE=$cppdef_config_file                                \
             CPP_SIZES_FILE=$cppdef_sizes_file                                  \
             MKMF_TEMPLATE=${WRK_DIR}/config/mkmf.template.${COMPILER}          \
             > ${WRK_DIR}/.compile-canesm-cancpl-$$.log 2>&1                    \
    ) &
fi

#-----------------
# Compile CanNEMO
#-----------------
if (( compile_nemo == 1 )) ; then
    echo "Compiling CanNEMO..."
    # build array of arguments for build-nemo
    #   -> array needed to handle space delimited list that may come from add_key/del_key
    NEMO_repo_path=${canesm_src}/CanNEMO
    nemo_opts=(     srcpath=${NEMO_repo_path} )
    nemo_opts+=(    exec=${nemo_exec} )
    nemo_opts+=(    cfg=${nemo_config} )
    nemo_opts+=(    nemo_arch=${COMPILER}.${PLATFORM} )
    nemo_opts+=(    util_arch=${WRK_DIR}/config/make.template.${COMPILER} )
    nemo_opts+=(    comp_env=${compilation_env_file} )
    [[ -n "$nemo_add_cpp_keys" ]] && nemo_opts+=( add_key="${nemo_add_cpp_keys}" )
    [[ -n "$nemo_del_cpp_keys" ]] && nemo_opts+=( del_key="${nemo_del_cpp_keys}" )
    (( clean_compile == 1 ))      && nemo_opts=( "-f" "${nemo_opts[@]}")
    (( local_compilation == 1 ))  && nemo_opts=( "-c" "${nemo_opts[@]}")

    # compile and save nemo executable
    # Note: we may prefer to save the executable in the same way as the other executables
    echo 'build-nemo -p $EXEC_STORAGE_DIR -j 12 '"${nemo_opts[@]}" > ${WRK_DIR}/.compile-canesm-cannemo-$$.log
    build-nemo -p $EXEC_STORAGE_DIR -j 12 "${nemo_opts[@]}" >> ${WRK_DIR}/.compile-canesm-cannemo-$$.log 2>&1 &
fi

wait
echo "Compiling ALL - DONE!"
echo "Check for compilation errors in .compile-canesm-* !"

#================================================
# Store Executables (ocean done within build-nemo)
#================================================
if (( local_compilation == 1 )); then
    # hard copy executables 
    (( compile_atmos == 1 )) && cp -f ${AGCM_build_dir}/bin/AGCM $agcm_target
    (( compile_cpl == 1 ))   && cp -f ${CPL_build_dir}/CPL $cpl_target
    (( compile_diags == 1 )) && cp -rf ${CanDIAG_build_dir}/bin $diag_bin_dir

    # clean up temporary local repo
    rm -rf ${canesm_src} 
else
    # use links
    (( compile_atmos == 1 )) && { rm -f $agcm_target  ; ln -s ${AGCM_build_dir}/bin/AGCM $agcm_target ; }
    (( compile_cpl == 1 ))   && { rm -f $cpl_target   ; ln -s ${CPL_build_dir}/CPL $cpl_target ; }
    (( compile_diags == 1 )) && { rm -f $diag_bin_dir ; ln -s ${CanDIAG_build_dir}/bin $diag_bin_dir ; }
fi

#========================================================================
# Bundle Execs into directory on $RUNPATH and save for archiving purposes
#========================================================================
# NOTE: this is only done on ECCC platforms to maintain convention with the restart archiving system
#   - during the run, executables are always retrieved from $EXEC_STORAGE_DIR - NOT the saved directory on runpath
if (( EXEC_BUNDLE == 1 )) && (( compile_atmos == 1 || compile_cpl == 1 || compile_nemo == 1  )); then

    # check that the target exists, else skip bundling
    #-------------------------------------------------
    for target in $targets; do
        if ! [[ -f $target ]]; then
            echo "$target doesn't exist or points to a broken link! Check the hidden compilation logs (ls -a)!"
            echo "It is likely that the compilation failed for $target!"
            exit
        fi
    done

    # derive date string and set file prefix
    #---------------------------------------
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
    stored_exe_dir=mc_${RUNID}_${save_year}_m${save_mnth}_exes

    # create exe directory and save
    #------------------------------
    cd $EXEC_STORAGE_DIR
    mkdir $stored_exe_dir
    for target in $targets; do 
        cp $target $stored_exe_dir
    done
    save $stored_exe_dir $stored_exe_dir
    rm -rf $stored_exe_dir
    cd -
fi

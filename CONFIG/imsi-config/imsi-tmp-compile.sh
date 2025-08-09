#! /bin/bash
#set -e
# Compilation script for CanESM5

#==============
# Define usage
#==============
Usage='Usage:

  compile-canesm.sh [-d] [-a] [-c] [-n] [-f] [-h] [config_file=/path/to/config/file] [opt_lvl=debug/repro/opt]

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
    opt_lvl   :   (optional) specify additional optimization level information for component (agcm/nemo/coupler) compilation
                                "debug" -> use debugging symbols during compilation (for use with DDT or other debuggers)
                                "repro" -> reduce optimization to allow for reproducible settings
                                "opt"   -> use optimization compilation settings
                               If not specified, compilation defaults to using settings equivalent to "opt".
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
clean_compile=0
optimization_level="default" # can be overwritten at CLI or in the config_file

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
                config_file) user_defined_canesm_cfg_file="$val"        ;; # user/CLI defined config file
                    opt_lvl) user_defined_optimization_level="$val"     ;; # user/CLI defined optimization level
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

source config/shell_parameters
# override the optimization level with CLI option, if necessary
if ! [[ -z "$user_defined_optimization_level" ]]; then
    optimization_level=$user_defined_optimization_level
fi
CONFIG=${model_config}

# Make sure the compilation script has the correct variables
[[ -z "$WRK_DIR" ]]             && { echo "WRK_DIR must be defined and point to the setup directory! Check your config/envionment files"; exit 1; }
[[ -z "$EXEC_STORAGE_DIR" ]]    && { echo "EXEC_STORAGE_DIR must be defined! Check your config/environment files"; exit 1; }
[[ -z "$CANESM_SRC_ROOT" ]]     && { echo "CANESM_SRC_ROOT must be defined! Check your config/environment files"; exit 1; }
#[[ -z "$COMPILER" ]]            && { echo "COMPILER must be defined! Check your config/environment files"; exit 1; }
#[[ -z "$PLATFORM" ]]            && { echo "PLATFORM must be defined! Check your config/environment files"; exit 1; }
[[ -z "$runid" ]]                && { echo "runid must be defined! Check your config/environment files"; exit 1; }
[[ -z "$CONFIG" ]]              && { echo "CONFIG must be defined! Check you confi/environment files"; exit 1; }

#=========================
# Set inherited variables
#=========================
agcm_target=${EXEC_STORAGE_DIR}/${CanAM_EXEC}
cpl_target=${EXEC_STORAGE_DIR}/${CanCPL_EXEC}
nemo_target=${EXEC_STORAGE_DIR}/${CanNEMO_EXEC}
diag_bin_dir=${EXEC_STORAGE_DIR}/bin_diag

# Build a concatenated mkmf.template for use in CanAM and CanCPL
cat ${WRK_DIR}/config/compilation_template ${WRK_DIR}/config/CanAM/compilation/mkmf.template > ${WRK_DIR}/config/mkmf.template

# determine the targets for this config, and if necessary, determine what to compile
case $CONFIG in
    ESM) targets="$agcm_target $cpl_target $nemo_target";
         [[ $user_defined_compilation -eq 0 ]] && { compile_atmos=1; compile_cpl=1; compile_nemo=1; compile_diags=1; } ;;
   AMIP) targets="$agcm_target $cpl_target";
         [[ $user_defined_compilation -eq 0 ]] && { compile_atmos=1; compile_cpl=1; compile_diags=1; } ;;
   OMIP) targets="$nemo_target";
         [[ $user_defined_compilation -eq 0 ]] && { compile_nemo=1; } ;;
      *) echo "Unknown 'CONFIG' value! config must equal one of ESM/AMIP/OMIP! Check your config/environment files"; exit 1;;
esac
echo "compile_diags=$compile_diags"
echo "compile_atmos=$compile_atmos"
echo "compile_cpl=$compile_cpl"
echo "compile_nemo=$compile_nemo"
# Detect the optimization level for mkmf-based builds
# NOTE imsi - not used
case $optimization_level in
    'debug'|'none')
        agcm_mode="DEBUG=1"
        cpl_mode="DEBUG=1"
        nemo_mode="--debug"
        xios_mode="--debug"
        ;;
    'repro')
        agcm_mode="REPRO=1"
        cpl_mode="REPRO=1"
        nemo_mode="--repro"
        xios_mode="--dev"
        ;;
    'opt'|'default')
        agcm_mode="OPT=1"
        cpl_mode="OPT=1"
        nemo_mode="--prod"
        xios_mode="--prod"
        ;;
    *)
        echo "Unsupported optimization level! Must be one of none/debug/repro/opt/default."; exit 1
        ;;
esac

# determine where the compilation will happen
if (( local_compilation == 1 )); then
    # compile locally
    #   - use readlink to avoid just copying a link to another source repo
    canesm_src="$(pwd)/tmp_canesm_build"
    echo "compiling in a local, temporary, source location: $canesm_src"
    cp -rp $(readlink -f ${CANESM_SRC_ROOT}) ${canesm_src}
else
    # compile in the source location
    canesm_src=${CANESM_SRC_ROOT}
fi

#==================================
# Setup the compilation environment
#==================================
compilation_env_file=${WRK_DIR}/config/computational_environment
source $compilation_env_file

# errors counter
nb_error=0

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

        # clean the build directory if the reference lib was previously linked in,
        #   or requested by the user
        if [[ -L "bin" ]] || (( clean_compile == 1 )) ; then
            make clean 2> /dev/null # swallow warnings about no arguments
        fi

        # link in necessary make template
        make_template=compilation_template
        [[ -e $make_template ]] || ln -s ${WRK_DIR}/config/${make_template}
        # compile
        ( make COMPILER_TEMPLATE=${make_template} \
            -j 4 > ${WRK_DIR}/.compile-canesm-candiag-$$.log 2>&1 \
            && echo '  CanDIAG:Compilation Succeed' || ( echo '  CanDIAG:Compilation failed' ; nb_error+=1 ) ) &


    else
        echo "Using CanDIAG Reference Library..."
        # clean existing links/dirs and swallow warnings about no arguments
        ( make clean 2>&1                    \
              && echo '  CanDIAG:Compilation Succeed' || ( echo '  CanDIAG:Compilation failed' ; nb_error+=1 )
        ln -s ${CANDIAG_REF_PATH}/build/bin bin ) &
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
    (   cd $AGCM_build_dir;                                                     \
        make $agcm_mode AGCM_32BIT=1 MKMF_TEMPLATE=${WRK_DIR}/config/mkmf.template         \
             > ${WRK_DIR}/.compile-canesm-canam-$$.log 2>&1                     \
             && echo '  CanAM:Compilation Succeed' || (echo '  CanAM:Compilation failed' ; nb_error+=1 )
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
    (   cd $CPL_build_dir;                                                      \
             make $cpl_mode MKMF_TEMPLATE=${WRK_DIR}/config/mkmf.template     \
             > ${WRK_DIR}/.compile-canesm-cancpl-$$.log 2>&1                    \
             && echo '  CanCPL:Compilation Succeed' || ( echo '  CanCPL:Compilation failed' ; nb_error+=1 )
    ) &
fi

function _create_nemo_fcm_template () {
    # Convert a shell-like compilation template to the fcm format for NEMO
    # Certain FLAGS are assumed to be in the input compilation template.
    #
    # The first input is the compilation template name / path
    # The second input the fcm template output name / path
    #
    # This could also be exanded to key of repo/debug settings, like the mkmf templates

    [ -f "$1" ] || ( echo "make to_fcm: Input file $1 does not exist. Specify input as first arg" ; exit 1 )
    [ -f "$2" ] && ( echo "make to_fcm:  Warning, overwriting output fcm file $2" )
    local comp_template=$1
    local target_fcm_file=$2
    local nemo_mode="$3"
    # Set nemo_mode based on third argument
    if [ -z "$nemo_mode" ]; then
         echo "make to_fcm:  Warning, nemo_mode not defined, set to --prod by default"
        nemo_mode="--prod"
    fi

    # The compilation template variables need to be quoted to use in shell
    sed 's/=/="/ ; /^#/! s/.$/&"/' $comp_template > tmp_compilation_template_bash
    source tmp_compilation_template_bash
    rm tmp_compilation_template_bash

    [ -z ${FFLAGS_DEFAULT_NEMO+x} ] && ( echo "make to_fcm: Input file $comp_template does not contain FFLAGS_DEFAULT_NEMO, but these are required" ; exit 1 )

    touch $target_fcm_file
    [ -f "$target_fcm_file" ] || ( echo "make to_fcm:  Could not create output file $target_fcm_file" ; exit 1 )
    
    # Set FFLAGS based on nemo_mode
    case "$nemo_mode" in
        --prod)
            FFLAGS_NEMO="${FFLAGS_DEFAULT_NEMO}"
        ;;
        --repro)
            FFLAGS_NEMO="${FFLAGS_REPRO_NEMO}"
        ;;
        --debug)
            FFLAGS_NEMO="${FFLAGS_DEBUG_NEMO}"
        ;;
        *)
            FFLAGS_NEMO="${FFLAGS_DEFAULT_NEMO}"
        ;;
    esac

    echo "
            %NCDF_INC           ${FFLAGS_NETCDF}
            %NCDF_LIB           ${LDFLAGS_NETCDF}

            %XIOS_INC           ${FFLAGS_INCLUDE_XIOS}
            %XIOS_LIB           ${LDFLAGS_XIOS} ${LDFLAGS_XIOS_C}

            %CPP                cpp
            %FC                 ${FC}
            %FCFLAGS            ${FFLAGS_NEMO}
            %FFLAGS             ${FFLAGS_NEMO}
            %LD                 ${LD}
            %LDFLAGS            ${LDFLAGS_DEFAULT}
            %FPPFLAGS           -P -traditional
            %AR                 ar
            %ARFLAGS            rs
            %MK                 make
            %USER_INC           %NCDF_INC %XIOS_INC
            %USER_LIB           %NCDF_LIB %XIOS_LIB

            %CC                 ${CC}
            %CFLAGS             ${CFLAGS_BASE}
    " | sed 's/^[ ]*//' > $target_fcm_file

}

function _create_xios_fcm_template () {
		# convert a shell-like compilation template to the fcm format for xios
		# certain flags are assumed to be in the input compilation template.
		#
		# the first input is the compilation template name / path
		# the second input the fcm template output name / path
		#
		# this could also be expanded to key of repo/debug settings, like the mkmf templates
        local comp_template=$1
        local target_fcm_file=$2
		[[ -f "$comp_template" ]]   || ( >&2 echo "$funcname: input file $comp_template does not exist. specify input as first arg" ; exit 1 )
		[[ -f "$target_fcm_file" ]] && ( >&2 echo "$funcname:  warning, overwriting output fcm file $target_fcm_file" )

		# the compilation template variables need to be quoted to use in shell
		sed 's/=/="/ ; /^#/! s/.$/&"/' $comp_template > .tmp_compilation_template_bash
		source .tmp_compilation_template_bash
		rm .tmp_compilation_template_bash

        # make sure we have the information we need
		[[ -z ${FFLAGS_DEFAULT} ]] && ( >&2 echo "$funcname: input file $comp_template does not contain FFLAGS_DEFAULT or its set to an empty string! this is needed for nemo compilation" ; exit 1 )

        # create the fcm file!
		touch $target_fcm_file
		[[ -f "$target_fcm_file" ]] || ( >&2 echo "$funcname:  could not create output file $target_fcm_file" ; exit 1 )
        echo "
            %CCOMPILER      ${MPICC}
            %FCOMPILER      ${FC}
            %LINKER         ${LD}

            %BASE_CFLAGS    

            %PROD_CFLAGS    ${CFLAGS_PROD_XIOS}
            %DEV_CFLAGS     ${CFLAGS_DEV_XIOS}
            %DEBUG_CFLAGS   ${CFLAGS_DEBUG_XIOS}

            %BASE_FFLAGS    ${FFLAGS_BASE_XIOS}

            %PROD_FFLAGS    ${FFLAGS_PROD_XIOS}
            %DEV_FFLAGS     ${FFLAGS_DEV_XIOS}
            %DEBUG_FFLAGS   ${FFLAGS_DEBUG_XIOS}

            %BASE_INC       -D__NONE__
            %BASE_LD        ${LDFLAGS_XIOS_C} ${LDFLAGS_NETCDF}

            %CPP            cpp
            %FPP            cpp -P
            %MAKE           make
        " | sed 's/^[ ]*//' > $target_fcm_file
    }

#-----------------
# Compile CanNEMO
#-----------------
if (( compile_nemo == 1 )) ; then
    echo "Compiling XIOS+CanNEMO..."

    # Convert the standard shell make template to one usable by NEMOs FCM build System.
    _create_nemo_fcm_template ${WRK_DIR}/config/compilation_template ${WRK_DIR}/config/arch-nemo-imsi.fcm "$nemo_mode"
    cp ${WRK_DIR}/config/arch-nemo-imsi.fcm ${canesm_src}/CanNEMO/nemo/arch/
    # Convert the standard shell make template to one usable by XIOS FCM build System.
    _create_xios_fcm_template ${WRK_DIR}/config/compilation_template ${WRK_DIR}/config/arch-xios-imsi.fcm
    cp ${WRK_DIR}/config/arch-xios-imsi.fcm ${canesm_src}/CanNEMO/nemo/xios-2.6/arch/

    # build array of arguments for build-nemo
    #   -> array needed to handle space delimited list that may come from add_key/del_key
    NEMO_repo_path=${canesm_src}/CanNEMO
    nemo_opts=(     srcpath=${NEMO_repo_path} )
    nemo_opts+=(    exec=${CanNEMO_EXEC} )
    nemo_opts+=( refcfg=${CanNEMO_CONFIG} )
    nemo_opts+=(    cfg=${CanNEMO_CONFIG} )
    nemo_opts+=(    nemo_arch=nemo-imsi )
    nemo_opts+=(    util_arch=${WRK_DIR}/config/compilation_template)
    nemo_opts+=( xios_arch=xios-imsi xios_mode=${xios_mode} )
    nemo_opts+=( xios_comp_np=8 xios_server=0 )
    [[ -n "$nemo_add_cpp_keys" ]] && nemo_opts+=( add_key="${nemo_add_cpp_keys}" )
    [[ -n "$nemo_del_cpp_keys" ]] && nemo_opts+=( del_key="${nemo_del_cpp_keys}" )
    (( clean_compile == 1 ))      && nemo_opts=( "-f" "${nemo_opts[@]}")
    (( local_compilation == 1 ))  && nemo_opts=( "-c" "${nemo_opts[@]}")

    # compile and save nemo executable
    # Note: we may prefer to save the executable in the same way as the other executables
    echo 'build-nemo -p $EXEC_STORAGE_DIR -j 12 '"${nemo_opts[@]}" > ${WRK_DIR}/.compile-canesm-cannemo-$$.log
    ${NEMO_repo_path}/bin/build-nemo -p $EXEC_STORAGE_DIR -j 12 "${nemo_opts[@]}" >> ${WRK_DIR}/.compile-canesm-cannemo-$$.log 2>&1 &&
    rm -f ${canesm_src}/CanNEMO/nemo/arch/arch-nemo-imsi.fcm  && 
    rm -f ${canesm_src}/CanNEMO/nemo/xios-2.6/arch/arch-xios-imsi.fcm &&
    echo '  CanNEMO:Compilation Succeed' || ( echo '  CanNEMO:Compilation failed' ; nb_error+=1 ) &
fi

wait
if (( nb_error == 0  )); then
    echo "Compiling ALL - DONE!"
    echo "Check for compilation logs in .compile-canesm-*$$.log !"
else
    echo "Compiling ALL - FAILED!"
    echo "Check for compilation errors in .compile-canesm-*$$.log !"
fi

#================================================
# Store Executables (ocean done within build-nemo)
#================================================
if (( local_compilation == 1 )); then
    # hard copy executables
    (( compile_atmos == 1 )) && cp -f ${AGCM_build_dir}/bin/${CanAM_EXEC} $agcm_target
    (( compile_cpl == 1 ))   && cp -f ${CPL_build_dir}/${CanCPL_EXEC} $cpl_target
    (( compile_diags == 1 )) && cp -rf ${CanDIAG_build_dir}/bin $diag_bin_dir

    # clean up temporary local repo
    rm -rf ${canesm_src}
else
    # use links
    (( compile_atmos == 1 )) && { rm -f $agcm_target  ; ln -s ${AGCM_build_dir}/bin/${CanAM_EXEC} $agcm_target ; }
    (( compile_cpl == 1 ))   && { rm -f $cpl_target   ; ln -s ${CPL_build_dir}/${CanCPL_EXEC} $cpl_target ; }
    (( compile_diags == 1 )) && { rm -f $diag_bin_dir ; ln -s ${CanDIAG_build_dir}/bin $diag_bin_dir ; }
fi

#============================================
# Make sure all desired targets were created
#============================================

function is_file_or_valid_link(){
    local obj
    local exit_status
    obj=$1
    if [[ -L $obj ]]; then
        obj=$(readlink $obj)
    fi
    if [[ -e $obj ]]; then
        exit_status=0
    else
        exit_status=1
    fi
    return $exit_status
    }
if (( compile_atmos == 1 )); then
    is_file_or_valid_link ${agcm_target} || echo "Failed to build agcm target!"
fi
if (( compile_nemo == 1 )); then
    is_file_or_valid_link ${nemo_target} || echo "Failed to build nemo target!"
fi
if (( compile_cpl == 1 )); then
    is_file_or_valid_link ${cpl_target} || echo "Failed to build coupler target!"
fi
if (( compile_diags == 1 )); then
    is_file_or_valid_link ${diag_bin_dir} || echo "Failed to build candiag binaries!"
fi

#!/bin/bash

# start by assuming no compilation (see parse_args)
compile_agcm=0
compile_nemo=0
compile_xios=0
compile_coupler=0
compile_candiag=0
clean_compile=0
full_compile=0
local_compilation=0
optimization_level="default"

#~~~~~~~~~~~
# Functions
#~~~~~~~~~~~
function usage(){
    echo "$(basename $0) [-a] [-c] [-n] [-d] [-f] [-h] [opt_lvl=debug/opt/default]"
    echo "  Flags:"
    echo "      -a compile CanAM"
    echo "      -d compile CanDIAG"
    echo "      -c compile CanCPL"
    echo "      -n compile CanNEMO"
    echo "      -x if building NEMO, additionally compile XIOS from source"
    echo "      -l copy the code compile code locally, as opposed to in the source repository"
    echo "      -r remove compilation objects"
    echo "      -f force a clean compilation"
    echo "      -h display this usage message"
    echo ""
    echo "  If none of the flags are specified, compile all components for the config specified in the"
    echo "  main config file, reusing files that may have already been generated."
    echo ""
    echo "  Arguments:"
    echo "      opt_lvl : (optional) specify additional optimization level information for component compilation"
    echo "                  debug       -> use debugging compilation flags/optimization settings"
    echo "                  debug-lite  -> use debugging-lite compilation flags/optimization settings"
    echo "                  repro       -> use bit-pattern reproducible compilation flags/optimization settings"
    echo "                  opt|default -> (default) use optimization compilation settings"
    echo ""
    return 0
}

function parse_args(){
    local var val arg opt

    # Flags
    user_defined_comp=0
    while getopts acnxhdlrf opt; do
        case $opt in
            a) user_defined_comp=1; compile_agcm=1;;
            c) user_defined_comp=1; compile_coupler=1;;
            n) user_defined_comp=1; compile_nemo=1;;
            x)                      compile_xios=1;;
            d) user_defined_comp=1; compile_candiag=1;;
            l) local_compilation=1  ;;
            r) clean_compile=1      ;;
            f) full_compile=1      ;;
            h) usage; exit 0;;
            ?) echo "Invalid flag! --> $opt <--" >&2; usage; exit 1;;
        esac
    done
    shift $(( OPTIND - 1 ))


    for arg in "$@"; do
        case $arg in
            *=*)
                var=$(echo $arg | awk -F\= '{printf "%s",$1}')
                val=$(echo $arg | awk -F\= '{printf "%s",$2}')
                case $var in
                    opt_lvl) user_defined_optimization_level="$val"     ;; # user/CLI defined optimization level
                    *) echo "Invalid command line arg --> $arg <--" >&2
                    echo "$Usage"
                    exit 1 ;;
                esac ;;
            *) echo "Invalid command line arg --> $arg <--" >&2
            echo "$Usage"
            exit 1 ;;
        esac
    done

    # Check if "src/" is not writable AND local_compilation is 0
    #   (the user is trying to compile inside a pretected shared repository)
    if ! test -w src/ && [ "$local_compilation" -eq 0 ]; then
        echo "You don't have the permission to write in the src/ directory."
        echo "Do you want to:"
        echo "(1) Create a temporary copy of src/ for compilation"
        echo "(2) Abort"
        read -p "Enter your choice (1 or 2): " choice

        case "$choice" in
            1)
                local_compilation=1
                echo "Proceeding with local compilation (option \"-l\" forced)..."
                ;;
            2)
                echo "Aborting script." >&2
                exit 1
                ;;
            *)
                echo "Invalid choice. Aborting script." >&2
                exit 1
                ;;
        esac
    fi
    if (( clean_compile == 1 && full_compile == 1 )); then
        echo "Warning: \"-f\" and \"-r\" options incompatible. Remove \"-r\", full compilation proceed."
        clean_compile=0
    fi

    return 0
}

function determine_required_compilation(){
    if (( user_defined_comp == 0 )); then
        # only use the config if the user hasn't defined the compilation explicitly at the CLI
        if [[ "${USE_CANAM}" == 1 ]]; then
            compile_agcm=1; compile_candiag=1
        fi

        if [[ "${USE_CANCPL}" == 1 ]]; then
            compile_coupler=1
        fi
            
        if [[ "${USE_CANNEMO}" == 1 ]]; then
            compile_nemo=1
        fi
    fi

    # override the optimization level with CLI option, if necessary
    if ! [[ -z "$user_defined_optimization_level" ]]; then
        optimization_level=$user_defined_optimization_level
    fi

    # Detect the optimization level for mkmf-based builds
    case $optimization_level in
        'debug'|'none')
            MAKE_CMD="make DEBUG=1"
            nemo_opt_suffix="-debug"
            gem_cmake_command="make cmake-all-debug"
            nemo_mode="--debug"
            xios_mode="--debug"
            ;;
        'debug-lite')
            MAKE_CMD="make DEBUGLITE=1"
            nemo_opt_suffix="-debug-lite"
            gem_cmake_command="make cmake-all-debug-lite"
            nemo_mode="--debug-lite"
            xios_mode="--dev"
            ;;
        'repro')
            MAKE_CMD="make REPRO=1"
            nemo_opt_suffix="-repro"
         #   gem_cmake_command="cmake-all-repro"
            gem_cmake_command="cmake-all-debug-lite"
            xios_mode="--dev"
            nemo_mode="--repro"
            ;;
        'opt'|'default')
            MAKE_CMD="make OPT=1"
            nemo_opt_suffix=""
            gem_cmake_command="make cmake-all"
            nemo_mode="--prod"
            xios_mode="--prod"
            ;;
        *)
            echo "Unsupported optimization level! Must be one of none/debug/repro/opt/default." >&2; exit 1
            ;;
    esac

    # determine where the compilation will happen
    if (( local_compilation == 1 )); then
        # compile locally
        #   - use readlink to avoid just copying a link to another source repo
        export canesm_src="$(pwd)/tmp_canesm_build"
        echo "compiling in a local, temporary, source location: $canesm_src" >&1
        cp -rp $(readlink -f ${CANESM_SRC_ROOT}) ${canesm_src}
        chmod -R u+w ${canesm_src}
    else
        # compile in the source location
        export canesm_src=${CANESM_SRC_ROOT}
    fi

    # The check on "CanAM6" may need to change, depending on naming convention 
    # for spectral and GEM versions, once settled
    if [[ "$CanAM_CONFIG" == "CanAM6"* ]]; then
        canam_use_gem=1
    else
        canam_use_gem=0
    fi

    return 0
}

function check_env(){
    [[ -z $WRK_DIR ]]                   && { >&2 echo "WRK_DIR must be defined!" >&2; exit 1; }
    [[ -z $EXEC_STORAGE_DIR ]]          && { >&2 echo "EXEC_STORAGE_DIR must be defined!" >&2; exit 1; }
    [[ -z $CANESM_SRC_ROOT ]]           && { >&2 echo "CANESM_SRC_ROOT must be defined!" >&2; exit 1; }
    if (( compile_agcm == 1 )); then
        [[ -z $CanAM_EXEC ]]            && { >&2 echo "CanAM_EXEC must be defined!" >&2; exit 1; }
    fi
    if (( compile_coupler == 1 )); then
        [[ -z $CanCPL_EXEC ]]           && { >&2 echo "CanCPL_EXEC must be defined!" >&2; exit 1; }
    fi
    if (( compile_nemo == 1 )); then
        [[ -z $CanNEMO_CONFIG ]]        && { >&2 echo "CanNEMO_CONFIG must be defined!" >&2; exit 1; }
        [[ -z $CanNEMO_EXEC ]]          && { >&2 echo "CanNEMO_EXEC must be defined!" >&2; exit 1; }
    fi
    return 0
}

function load_config(){
    source config/computational_environment
    source config/shell_parameters
    return 0
}

function get_candiag_checksum_file(){
    local src_dir
    local md5sum_file
    local invoke_dir
    src_dir=$1
    md5sum_file=$2
    invoke_dir=$(pwd)
    cd $src_dir
    find lssub lspgm -type f -exec md5sum {} + | sort -k 2 > $md5sum_file
    md5sum diag_sizes.f90 >> $md5sum_file
    cd $invoke_dir
}

function compile_CanDIAG(){
    set -e  # required so any failure in the function will return 1
    local candiag_ref_exist
    local user_candiag_src
    local user_tmp_md5sum_file
    local ref_tmp_md5sum_file
    local candiag_updates
    local candiag_build_dir

    # check if the reference library exists
    if [[ -n $CANDIAG_REF_PATH ]] && [[ -d $CANDIAG_REF_PATH ]]; then
        candiag_ref_exist=1
    else
        candiag_ref_exist=0
    fi

    # if ref exists.. compare against current version
    if (( candiag_ref_exist == 1 )); then
        user_candiag_src=${canesm_src}/CanDIAG
        user_tmp_md5sum_file=${WRK_DIR}/.user_candiag_md5sums
        ref_tmp_md5sum_file=${WRK_DIR}/.ref_candiag_md5sums
        candiag_updates=0

        # get checksum files
        get_candiag_checksum_file $user_candiag_src $user_tmp_md5sum_file
        get_candiag_checksum_file $CANDIAG_REF_PATH $ref_tmp_md5sum_file

        # check for diffs
        diff -u $user_tmp_md5sum_file $ref_tmp_md5sum_file > /dev/null 2>&1 || candiag_updates=1
        rm -f $user_tmp_md5sum_file
        rm -f $ref_tmp_md5sum_file
    fi

    # if there are diffs, recompile, or use precompiled library
    candiag_build_dir=${canesm_src}/CanDIAG/build
    cd $candiag_build_dir
    # clean and quit if this is to clean the compilation objects
    if (( clean_compile == 1 )); then
       rm -rf lib*  # make clean will remove bin/, which is linked in wrk_dir/bin and we want to keep it.
       return 0
    fi
    if (( candiag_updates == 1 || full_compile == 1 || candiag_ref_exist == 0 )); then
        echo "Compiling CanDIAG.." >&1

		# clean the build directory if the reference lib was previously linked in
        if [[ -L "bin" ]] || (( full_compile == 1 )); then
            make clean 2> /dev/null # swallow warnings about no arguments
        fi

        # link in necessary make template
        make_template=compilation_template
        [[ -e $make_template ]] || ln -s ${WRK_DIR}/config/${make_template}

		# compile (get everything for now)
        make all_diag_bins -j 4 COMPILER_TEMPLATE=${make_template}
        rm $make_template
    else
        echo "Using CanDIAG reference library.." >&1
        make clean 2> /dev/null # clean existing links/dirs and swallow warnings about no arguments
        ln -s ${CANDIAG_REF_PATH}/build/bin bin
    fi
    rm -rf $EXEC_STORAGE_DIR/bin_diag
    ln -s ${canesm_src}/CanDIAG/build/bin $EXEC_STORAGE_DIR/bin_diag 
    return 0
}

function compile_CanAM-spectral(){
    set -e  # required so any failure in the function will return 1
    # TODO
    #   - integrate compilation flag/environment configuration with imsi system
    local AGCM_build_dir
    AGCM_build_dir=${canesm_src}/CanAM/build
    files2combine_into_template="$WRK_DIR/config/compilation_template ${WRK_DIR}/config/CanAM/compilation/mkmf.template"
    full_template="$WRK_DIR/config/CanAM/compilation/mkmf.template.with_flags"
    cat $files2combine_into_template > $full_template

    cd $AGCM_build_dir
    if (( clean_compile == 1 )); then
        make clean
        return 0 # retunr when only for clean
    fi
    if (( full_compile == 1 )); then
        make clean
    fi

    # compile and place into background
    $MAKE_CMD AGCM_32BIT=1 MKMF_TEMPLATE=${full_template}
    store_exec $EXEC_STORAGE_DIR ${AGCM_build_dir}/bin/${CanAM_EXEC}
    return 0
}

function compile_CanAM-gem(){
    set -e  # required so any failure in the function will return 1
    # TODO
    #   - integrate compilation flag/environment configuration with imsi system
    local build_dir work_dir gem_dir
    gem_dir=${canesm_src}/CanAM/gem/RPN_GEM
    cd ${gem_dir}

    # The compilation template variables need to be quoted to use in shell
    sed 's/=/="/ ; /^#/! s/.$/&"/' $WRK_DIR/config/compilation_template > .tmp_compilation_template_bash
    source .tmp_compilation_template_bash
    rm .tmp_compilation_template_bash
    source ${GEM_setup}

    # GEM_ARCH and GEM_WORK are defined by .eccc_setup_intel above
    GEM_WRK_BINDIR=${gem_dir}/${GEM_WORK}/bin
    echo "GEM_WRK_BINDIR=${gem_dir}/${GEM_WORK}/bin"
    
    # check for existing build directories
    build_dir=build-${GEM_ARCH}
    if (( clean_compile == 1 )); then
       make distclean
       return 0
    fi
    if (( full_compile == 1 )); then
       make distclean
    fi
    if [[ ! -d $build_dir ]] || [[ ! -d ${GEM_WORK} ]]; then
        # need to initiate the build directories
        source .initial_setup
    fi

    # check if the cmake files have been generated and make them if needed
    if [[ ! -d ${build_dir}/CMakeFiles ]]; then
        $gem_cmake_command
    fi

    make -j 16
    make -j work

    # Copy executable
    store_exec $EXEC_STORAGE_DIR ${GEM_WRK_BINDIR}/${CanAM_EXEC}
    fst_tools="editfst pgsm r.fstinfo canam_fst2nc"
    for fst_tool in ${fst_tools} ; do
        exec_path=$(find ${GEM_WRK_BINDIR} -type f -name "${fst_tool}*")
        exec_path=$(readlink -f $exec_path)
          if [ "${fst_tool}" == "canam_fst2nc" ]; then
             store_exec $EXEC_STORAGE_DIR $exec_path ${fst_tool}
          else
             store_exec $EXEC_STORAGE_DIR $exec_path ${fst_tool}
          fi
    done
    return 0
}

function compile_CanCPL(){
    set -e  # required so any failure in the function will return 1
    local full_template
    local cpl_build_dir

    # set local vars
    full_template="$WRK_DIR/config/CanCPL/compilation/mkmf.template"
    cpl_build_dir="$canesm_src/CanCPL/build"

	# Source the compilation_template. 
    # The compilation template variables need to be quoted to use in shell
	sed 's/=/="/ ; /^#/! s/.$/&"/' ${WRK_DIR}/config/compilation_template > .tmp_compilation_template_bash
	source .tmp_compilation_template_bash
	rm .tmp_compilation_template_bash

    # build!
    cd $cpl_build_dir
    if (( clean_compile == 1 )); then
       make clean
       return 0
    fi
    if (( full_compile == 1 )); then
       make clean
    fi
    $MAKE_CMD \
         MKMF_TEMPLATE=$full_template \
         USE_GEM=$canam_use_gem \
         CPL_EXE=${CanCPL_EXEC}

    store_exec $EXEC_STORAGE_DIR ${cpl_build_dir}/$CanCPL_EXEC

    return 0
}

function compile_CanNEMO(){
    set -e  # required so any failure in the function will return 1

    function _create_nemo_fcm_template(){
		# Convert a shell-like compilation template to the fcm format for NEMO
		# Certain FLAGS are assumed to be in the input compilation template.
		#
		# The first input is the compilation template name / path
		# The second input the the fcm template output name / path
		#
		# This could also be expanded to key of repo/debug settings, like the mkmf templates
        local target_fcm_file=$1
		[[ -f "$target_fcm_file" ]] && ( >&2 echo "$FUNCNAME:  Warning, overwriting output fcm file $target_fcm_file" >&1 )
        if [ -z "$nemo_mode" ]; then
           echo "make to_fcm:  Warning, nemo_mode not defined, set to --prod by default"
           nemo_mode="--prod"
        fi

        # create the fcm file!
		echo > $target_fcm_file
		[[ -f "$target_fcm_file" ]] || ( >&2 echo "$FUNCNAME:  Could not create output file $target_fcm_file" >&2 ; exit 1 )
        #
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
            --debug-lite)
                FFLAGS_NEMO="${FFLAGS_DEBUG_NEMO_LITE}"
            ;;
            *)
                FFLAGS_NEMO="${FFLAGS_DEFAULT_NEMO}"
            ;;
        esac
        FFLAGS_INCLUDE_XIOS_COMP=${FFLAGS_INCLUDE_XIOS}
        LDFLAGS_XIOS_COMP=$LDFLAGS_XIOS
        if (( compile_xios == 1 )); then
          FFLAGS_INCLUDE_XIOS_COMP=${canesm_src}/CanNEMO/nemo/xios-2.6/inc
          LDFLAGS_XIOS_COMP="${canesm_src}/CanNEMO/nemo/xios-2.6/lib -lxios"
        fi

        echo "
            %NCDF_INC           ${FFLAGS_NETCDF}
            %NCDF_LIB           ${LDFLAGS_NETCDF}

            %XIOS_INC           -I${FFLAGS_INCLUDE_XIOS_COMP}
            %XIOS_LIB           -L${LDFLAGS_XIOS_COMP} ${LDFLAGS_XIOS_C}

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
        " | sed 's/^[ ]*//' >> $target_fcm_file
    }
    function _create_xios_fcm_template(){
		# Convert a shell-like compilation template to the fcm format for NEMO
		# Certain FLAGS are assumed to be in the input compilation template.
		#
		# The first input is the compilation template name / path
		# The second input the the fcm template output name / path
		#
		# This could also be expanded to key of repo/debug settings, like the mkmf templates
        local target_fcm_file=$1
		[[ -f "$target_fcm_file" ]] && ( >&2 echo "$FUNCNAME:  Warning, overwriting output fcm file $target_fcm_file" >&1 )


        # create the fcm file!
		echo > $target_fcm_file
		[[ -f "$target_fcm_file" ]] || ( >&2 echo "$FUNCNAME:  Could not create output file $target_fcm_file" >&2 ; exit 1 )

        echo "
            %CCOMPILER      mpicxx
            %FCOMPILER      ${FC}
            %LINKER         ${LD}

            %BASE_CFLAGS    -Wno-register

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
        " | sed 's/^[ ]*//' >> $target_fcm_file
    }
    function _create_xios_path_template(){
		# Convert a shell-like compilation template to the fcm format for NEMO
		# Certain FLAGS are assumed to be in the input compilation template.
		#
		# The first input is the compilation template name / path
		# The second input the the fcm template output name / path
		#
		# This could also be expanded to key of repo/debug settings, like the mkmf templates
        local target_path_file=$1
		[[ -f "$target_path_file" ]] && ( >&2 echo "$FUNCNAME:  Warning, overwriting output path file $target_path_file" >&1 )

        # create the path file!
		echo > $target_path_file
		[[ -f "$target_path_file" ]] || ( >&2 echo "$FUNCNAME:  Could not create output file $target_path_file" >&2 ; exit 1 )

        echo "
            NETCDF_INCDIR=\"${FFLAGS_NETCDF}\"
            NETCDF_LIBDIR=\"\"
            NETCDF_LIB=\"${LDFLAGS_NETCDF}\"

            MPI_INCDIR=\"\"
            MPI_LIBDIR=\"\"
            MPI_LIB=\"\"

            HDF5_INCDIR=\"\"
            HDF5_LIBDIR=\"\"
            HDF5_LIB=\"\"

            BOOST_INCDIR=\"\"
            BOOST_LIBDIR=\"\"
            BOOST_LIB=\"\"

            OASIS_INCDIR=\"\"
            OASIS_LIBDIR=\"\"
            OASIS_LIB=\"\"
        " | sed 's/^[ ]*//' >> $target_path_file
    }
    local ARGS
    local nemo_config_path

	# The compilation template variables need to be quoted to use in shell
	sed 's/=/="/ ; /^#/! s/.$/&"/' ${WRK_DIR}/config/compilation_template > .tmp_compilation_template_bash
	source .tmp_compilation_template_bash
	rm .tmp_compilation_template_bash

    if (( compile_xios == 0 )) && [[ ! -d "${FFLAGS_INCLUDE_XIOS}" ]]; then
        echo "${FFLAGS_INCLUDE_XIOS}" does not exist, compiling the local XIOS libraries >&1
        compile_xios=1
    fi

    # generate fcm template file and place in appropriate location
    _create_nemo_fcm_template ${canesm_src}/CanNEMO/nemo/arch/CCCMA/arch-nemo-imsi.fcm

    _create_xios_fcm_template ${canesm_src}/CanNEMO/nemo/xios-2.6/arch/arch-xios-imsi.fcm

    _create_xios_path_template ${canesm_src}/CanNEMO/nemo/xios-2.6/arch/arch-xios-imsi.path

    # built XIOS (only if requested)
    if (( compile_xios == 1 )); then
        cd ${canesm_src}/CanNEMO/nemo/xios-2.6/
        if (( full_compile == 1 )); then
            ./make_xios --job 12 --arch xios-imsi $xios_mode --full
        elif (( clean_compile == 1 )); then
            ./make_xios --job 12 --arch xios-imsi $xios_mode --clean
        else
            ./make_xios --job 12 --arch xios-imsi $xios_mode
        fi
    fi

    # built CanNEMO with makenemo
    cd ${canesm_src}/CanNEMO/nemo/
    ARGS=( -j 12 -m nemo-imsi -n $CanNEMO_CONFIG -r $CanNEMO_CONFIG )
    if (( full_compile == 1 )); then
        ./makenemo "${ARGS[@]}" -r $CanNEMO_CONFIG clean
        ./makenemo "${ARGS[@]}"
        store_exec $EXEC_STORAGE_DIR ${canesm_src}/CanNEMO/nemo/cfgs/$CanNEMO_CONFIG/BLD/bin/$CanNEMO_EXEC
    elif (( clean_compile == 1 )); then
        ./makenemo "${ARGS[@]}" -r $CanNEMO_CONFIG clean
    else
        ./makenemo "${ARGS[@]}"
        store_exec $EXEC_STORAGE_DIR ${canesm_src}/CanNEMO/nemo/cfgs/$CanNEMO_CONFIG/BLD/bin/$CanNEMO_EXEC
    fi

    # build rbld tool, rtds, diag 
    make_build_dirs="${canesm_src}/CanNEMO/rtd/build
                     ${canesm_src}/CanNEMO/diag/build
                     ${canesm_src}/CanNEMO/nemo/tools/REBUILD_NEMO/src/build"
    for build_dir in $make_build_dirs; do
        cd $build_dir
        if (( full_compile == 1 )); then
            make clean
            make COMPILER_TEMPLATE="${WRK_DIR}/config/compilation_template"
        elif (( clean_compile == 1 )); then #Clean compilation
            make clean
            continue # skip here to not try to "store_exec" when only clean compile
        else
            make COMPILER_TEMPLATE="${WRK_DIR}/config/compilation_template"
        fi
        for exec_path in *.exe; do
            store_exec $EXEC_STORAGE_DIR $exec_path
        done

    done

    rm -f ${canesm_src}/CanNEMO/nemo/arch/arch-nemo-imsi.fcm
    rm -f ${canesm_src}/CanNEMO/nemo/xios-2.6/arch/arch-xios-imsi.fcm
    rm -f ${canesm_src}/CanNEMO/nemo/xios-2.6/arch/arch-xios-imsi.path

    return 0
}

function store_exec(){
    local storage_dir
    local exec_path
    local target_name
    local target_path
    storage_dir=$1
    exec_path=$2
    target_name=$3
    if [[ -z $target_name ]]; then
        target_path=${storage_dir}/$(basename $exec_path)
    else
        target_path=${storage_dir}/${target_name}
    fi

    if [[ ! -d $storage_dir ]]; then
        mkdir -p $storage_dir
    fi

    if [[ -e $target_path ]]; then
        rm $target_path
    fi
    cp $exec_path $target_path
}

function check_repo_status(){
    local is_available=1
	local flgs

    # check if we have the tracking program
    which strict_check > /dev/null 2>&1 || is_available=0
    if (( is_available == 0 )); then
        >&2 echo "strick_check unavailable! It must be on your PATH to check the repo status" >&2
        exit 1
    fi

    [[ $PRODUCTION -eq 1 ]] && flgs="" || flgs="-d"   # use 'development' mode if production is off
    strict_check $flgs $runid compilation
    [[ $? -ne 0 ]] && exit 1
    return 0
}

#~~~~~~~~~~~~~~
# Main Program
#~~~~~~~~~~~~~~
parse_args $@
load_config
determine_required_compilation
check_env
(( CODE_CHECKS == 1 )) && check_repo_status
canam_bld_log="${WRK_DIR}/.compile-canam_$$.log"
cancpl_bld_log="${WRK_DIR}/.compile-cancpl_$$.log"
cannemo_bld_log="${WRK_DIR}/.compile-cannemo_$$.log"
candiag_bld_log="${WRK_DIR}/.compile-candiag_$$.log"
echo "Compiling!"  >&1

# Launch all the compilation, keep the pids for later
if (( compile_agcm == 1)); then
    if (( canam_use_gem == 1 )); then
        echo "  compiling AGCM (GEM) ..."  >&1
        ( compile_CanAM-gem   > $canam_bld_log 2>&1)   & pid_agcm=($!)
    else
        echo "  compiling AGCM (spectral) ..."
        ( compile_CanAM-spectral   > $canam_bld_log 2>&1)   & pid_agcm=($!)
    fi
    sleep 1 # pause 1sec to avoid compiling launched at the same time
fi
if (( compile_coupler == 1)); then
    echo "  compiling Coupler ..."  >&1
    ( compile_CanCPL  > $cancpl_bld_log 2>&1)  & pid_cpl=($!)
    sleep 1 # pause 1sec to avoid compiling launched at the same time
fi
if (( compile_nemo == 1 )); then
    if (( compile_xios == 1 )); then
        echo "  compiling Ocean+XIOS ..."  >&1
    else
        echo "  compiling Ocean ..."  >&1
    fi
    ( compile_CanNEMO > $cannemo_bld_log 2>&1) & pid_nemo=($!)
    sleep 1 # pause 1sec to avoid compiling launched at the same time
fi
if (( compile_candiag == 1 )); then
    echo "  compiling CanDIAG lib ..."  >&1
    ( compile_CanDIAG > $candiag_bld_log 2>&1) & pid_diag=($!)
    sleep 1 # pause 1sec to avoid compiling launched at the same time
fi

# wait that the background compilation on after the other 
# (will work even in disorder)
echo Waiting for the builds  >&1
echo ...  >&1
fail_count=0
if (( compile_candiag == 1 )); then
    wait $pid_diag 
    status=$?
    if  [[ $status -eq 0 ]]; then
        echo "  Built CanDIAG successful"  >&1
    else
        echo "  Failed to build CanDIAG"  >&1
        ((fail_count++))
    fi
fi
if (( compile_coupler == 1 )); then
    wait $pid_cpl 
    status=$?
    if  [[ $status -eq 0 ]]; then
        echo "  Built CanCPL successful"  >&1
    else
        echo "  Failed to build CanCPL"  >&1
        ((fail_count++))
    fi
fi
if (( compile_nemo == 1 )); then
    wait $pid_nemo 
    status=$?
    if  [[ $status -eq 0 ]]; then
        echo "  Built CanNEMO & tools successful"  >&1
    else
        echo "  Failed to build CanNEMO & tools"  >&1
        ((fail_count++))
    fi
fi
if (( compile_agcm == 1 )); then
    wait $pid_agcm 
    status=$?
    if  [[ $status -eq 0 ]]; then
        echo "  Built CanAM & tools successful"  >&1
    else
        echo "  Failed to build CanAM & tools"  >&1
        ((fail_count++))
    fi
fi

if (( local_compilation == 1 )); then
    # clean up temporary local repo
    rm -rf ${canesm_src}
fi

# quit if this is to clean the compilation objects
if (( clean_compile == 1 )); then
    echo "Compilation objects cleaned."  >&1
    exit 0
fi

if (( fail_count == 0 )); then
    echo "Compilation complete! See .compile*_$$.log files for logs"  >&1
    exit 0
else
    echo "Compilation FAILED! See .compile*_$$.log files for errors" >&2
    exit 1
fi


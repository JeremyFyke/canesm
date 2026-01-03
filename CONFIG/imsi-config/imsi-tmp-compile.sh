#!/bin/bash
# TODO: integrate compilation of this mode with the normal canesm build script
set -e

# start by assuming no compilation (see parse_args)
compile_agcm=0
compile_nemo=0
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
    echo "                  opt|default -> (default) use optimization compilation settings"
    echo ""
    return 0
}

function parse_args(){
    local var val arg opt

    # Flags
    user_defined_comp=0
    while getopts acnhdlrf opt; do
        case $opt in
            a) user_defined_comp=1; compile_agcm=1;;
            c) user_defined_comp=1; compile_coupler=1;;
            n) user_defined_comp=1; compile_nemo=1;;
            d) user_defined_comp=1; compile_candiag=1;;
            l) local_compilation=1  ;;
            r) clean_compile=1      ;;
            f) full_compile=1      ;;
            h) usage; exit 0;;
            ?) echo "Invalid flag! --> $opt <--"; usage; exit 1;;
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
                    *) echo "Invalid command line arg --> $arg <--"
                    echo "$Usage"
                    exit 1 ;;
                esac ;;
            *) echo "Invalid command line arg --> $arg <--"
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
                echo "Aborting script."
                exit 1
                ;;
            *)
                echo "Invalid choice. Aborting script."
                exit 1
                ;;
        esac
    fi
    if (( clean_compile == 1 && full_compile == 1 )); then
        echo "Warning: \"-f\" and \"-r\" options incompatible. Remove \"-r\""
        clean_compile=0
    fi
    return 0
}

function determine_required_compilation(){
    if (( user_defined_comp == 0 )); then
        # only use the config if the user hasn't defined the compilation explicitly at the CLI
        # case $config in
        #     ESM)  compile_agcm=1; compile_coupler=1; compile_candiag=1; compile_nemo=1 ;;
        #     AMIP) if (( USE_SAS == 1 )) ; then
        #              compile_agcm=1; compile_coupler=1; compile_candiag=1; compile_nemo=1  
        #           else
        #              compile_agcm=1; compile_coupler=0; compile_candiag=1; compile_nemo=0  
        #           fi
        #           ;;
        #     OMIP) compile_agcm=0; compile_coupler=0; compile_candiag=0; compile_nemo=1 ;;
        #     *) >&2 echo "Unsupported config!"; exit 1 ;;
        # esac
        if [[ -n "$CanAM_EXEC" ]]; then
            compile_agcm=1; compile_candiag=1
        fi

        if [[ -n "$CanCPL_EXEC" ]]; then
            compile_coupler=1
        fi
            
        if [[ -n "$CanNEMO_EXEC" ]]; then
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
            gem_cmake_command="cmake-all-repro"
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
            echo "Unsupported optimization level! Must be one of none/debug/repro/opt/default."; exit 1
            ;;
    esac

    # determine where the compilation will happen
    if (( local_compilation == 1 )); then
        # compile locally
        #   - use readlink to avoid just copying a link to another source repo
        export canesm_src="$(pwd)/tmp_canesm_build"
        echo "compiling in a local, temporary, source location: $canesm_src"
        cp -rp $(readlink -f ${CANESM_SRC_ROOT}) ${canesm_src}
        chmod -R u+w ${canesm_src}
    else
        # compile in the source location
        export canesm_src=${CANESM_SRC_ROOT}
    fi

    if [[ "$CanAM_CONFIG" == "CanAM6"* ]]; then
        canam_use_gem=1
    else
        canam_use_gem=0
    fi

    return 0
}

function check_env(){
    [[ -z $WRK_DIR ]]                   && { >&2 echo "WRK_DIR must be defined!"; exit 1; }
    [[ -z $EXEC_STORAGE_DIR ]]          && { >&2 echo "EXEC_STORAGE_DIR must be defined!"; exit 1; }
    [[ -z $CANESM_SRC_ROOT ]]           && { >&2 echo "CANESM_SRC_ROOT must be defined!"; exit 1; }
    if (( compile_agcm == 1 )); then
        [[ -z $CanAM_EXEC ]]            && { >&2 echo "CanAM_EXEC must be defined!"; exit 1; }
    fi
    if (( compile_coupler == 1 )); then
        [[ -z $CanCPL_EXEC ]]           && { >&2 echo "CanCPL_EXEC must be defined!"; exit 1; }
    fi
    if (( compile_nemo == 1 )); then
        [[ -z $CanNEMO_CONFIG ]]        && { >&2 echo "CanNEMO_CONFIG must be defined!"; exit 1; }
        [[ -z $CanNEMO_EXEC ]]          && { >&2 echo "CanNEMO_EXEC must be defined!"; exit 1; }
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
        echo "Compiling CanDIAG.."

		# clean the build directory if the reference lib was previously linked in
        if [[ -L "bin" ]]; then
            make clean 2> /dev/null # swallow warnings about no arguments
        fi

        # link in necessary make template
        make_template=compilation_template
        [[ -e $make_template ]] || ln -s ${WRK_DIR}/config/${make_template}

		# compile (get everything for now)
        make all_diag_bins -j 4 COMPILER_TEMPLATE=${make_template}
    else
        echo "Using CanDIAG reference library.."
        make clean 2> /dev/null # clean existing links/dirs and swallow warnings about no arguments
        ln -s ${CANDIAG_REF_PATH}/build/bin bin
    fi
}

function check_CanDIAG_compilation_and_store_execs(){
    # would probably be good to more indepth checks here, but we don't need that for the
    #   GEM dev system
    local bin_exists
    local target
    bin_exists=0
    find $canesm_src/CanDIAG/build -name "bin" | grep . > /dev/null && bin_exists=1
    if (( bin_exists == 1 )); then
        if [[ -L ${canesm_src}/CanDIAG/build/bin ]]; then
            # make sure its a valid link
            target=$(readlink ${canesm_src}/CanDIAG/build/bin)
            if [[ ! -e $target ]]; then
                >&2 echo "Produced a BROKEN link in CanDIAG/build/bin!"
                return 0
            fi
        fi

        # create link back to CanDIAG/build/bin
        echo "Produced CanDIAG/build/bin!"
        if (( local_compilation == 1 )); then
            echo "  creating copy in ${EXEC_STORAGE_DIR}.."
            rm -rf $EXEC_STORAGE_DIR/bin_diag
            cp -r ${canesm_src}/CanDIAG/build/bin $EXEC_STORAGE_DIR/bin_diag
        else
            echo "  creating link in ${EXEC_STORAGE_DIR}.."
            ( cd $EXEC_STORAGE_DIR; rm -rf bin_diag ;ln -s ${canesm_src}/CanDIAG/build/bin bin_diag ; ) 
        fi
    else
        >&2 echo "Failed to produce any CanDIAG binaries!"
        return 0
    fi
}

function compile_CanAM(){
    # TODO
    #   - integrate compilation flag/environment configuration with imsi system
    local build_dir work_dir gem_dir
    gem_dir=${canesm_src}/CanAM/gem/RPN_GEM
    cd ${gem_dir}
    source .eccc_setup_intel

    # GEM_ARCH and GEM_WORK are defined by .eccc_setup_intel above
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
    return 0
}

function check_CanAM_compilation_and_store_execs(){
    # TODO:
    #   - do we need the special consideration for the extra diag utils?
    local gem_exec_exists
    local gem_exec_was_built_in_current_invocation
    local editfst_exists
    local rfstinfo_exists
    local pgsm_exists
    local exec_path

    # first check if the exec exists
    gem_exec_exists=0

    eval "$(grep "GEM_WRK_BINDIR=" $canam_bld_log)"
    [[ -z $GEM_WRK_BINDIR ]] && { >&2 echo "GEM_WRK_BINDIR must be defined!"; exit 1; }

    find ${GEM_WRK_BINDIR} -name "${CanAM_EXEC}" | grep . > /dev/null && gem_exec_exists=1

    if (( gem_exec_exists == 1 )); then
        # make sure that this was built in the most recent invocation
        #   (as opposed to a stale one)
        gem_exec_was_built_in_current_invocation=0
        grep "Built target ${CanAM_EXEC}" $canam_bld_log > /dev/null && gem_exec_was_built_in_current_invocation=1
        if (( gem_exec_was_built_in_current_invocation == 0 )); then
            >&2 echo "Failed to build ${CanAM_EXEC}!"
        else
            echo "Built ${CanAM_EXEC} successful"
            exec_path=$(find ${GEM_WRK_BINDIR} -name "${CanAM_EXEC}")
            store_exec $EXEC_STORAGE_DIR $exec_path
        fi
    else
        >&2 echo "Failed to build ${CanAM_EXEC}!"
    fi

    # check if needed FST utilities are built successffully, and if so, save them to appropriate paths
    fst_tools="editfst pgsm r.fstinfo canam_fst2nc"
    for fst_tool in ${fst_tools} ; do
       tool_exists=0
       find ${GEM_WRK_BINDIR} -type f -name "${fst_tool}*" | grep . > /dev/null && tool_exists=1
       if (( tool_exists == 1 )); then
          exec_path=$(find ${GEM_WRK_BINDIR} -type f -name "${fst_tool}*")
          exec_path=$(readlink -f $exec_path)
          if [ "${fst_tool}" == "canam_fst2nc" ]; then
             store_exec $EXEC_STORAGE_DIR $exec_path ${fst_tool}
          else
             store_exec $WRK_DIR/bin $exec_path ${fst_tool}
          fi
          echo "Built ${fst_tool} successful"
       else
          echo "Failed to build ${fst_tool}!"
       fi
    done
    
    return 0
}

function compile_CanCPL(){
    local files2combine_into_template
    local full_template
    local cpl_build_dir

    # set local vars
    files2combine_into_template="$WRK_DIR/config/compilation_template $WRK_DIR/config/CanCPL/compilation/mkmf.template"
    full_template="$WRK_DIR/config/CanCPL/compilation/mkmf.template.with_flags"
    cpl_build_dir="$canesm_src/CanCPL/build"

    # generate full template file (overwriting if already present)
    cat $files2combine_into_template > $full_template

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
    return 0
}

function check_CanCPL_compilation_and_store_execs(){
    local exec_exists
    local exec_was_built_in_current_invocation
    local exec_path
    local cpl_build_dir="$canesm_src/CanCPL/build"

    # first check if the exec exists
    exec_exists=0
    find ${cpl_build_dir} -name "${CanCPL_EXEC}" | grep . > /dev/null && exec_exists=1

    if (( exec_exists == 1 )); then
        # make sure that this was built in the most recent invocation
        #   (as opposed to a stale one)
        exec_was_built_in_current_invocation=0
        grep "compilation aborted" $cancpl_bld_log > /dev/null || exec_was_built_in_current_invocation=1
        if (( exec_was_built_in_current_invocation == 0 )); then
            >&2 echo "Failed to build ${CanCPL_EXEC}!"
        else
            echo "Built ${CanCPL_EXEC} successful"
            exec_path=$(find ${cpl_build_dir} -name "${CanCPL_EXEC}")
            store_exec $EXEC_STORAGE_DIR $exec_path
        fi
    else
        >&2 echo "Failed to build ${CanCPL_EXEC}"
    fi
    return 0
}

function compile_CanNEMO(){
    # NOTES:
    #   - hard coded the switch to avoid trying to compile detached xios

    function _create_nemo_fcm_template(){
		# Convert a shell-like compilation template to the fcm format for NEMO
		# Certain FLAGS are assumed to be in the input compilation template.
		#
		# The first input is the compilation template name / path
		# The second input the the fcm template output name / path
		#
		# This could also be expanded to key of repo/debug settings, like the mkmf templates
        local comp_template=$1
        local target_fcm_file=$2
        local nemo_mode="$3"
		[[ -f "$comp_template" ]]   || ( >&2 echo "$FUNCNAME: Input file $comp_template does not exist. Specify input as first arg" ; exit 1 )
		[[ -f "$target_fcm_file" ]] && ( >&2 echo "$FUNCNAME:  Warning, overwriting output fcm file $target_fcm_file" )
        if [ -z "$nemo_mode" ]; then
           echo "make to_fcm:  Warning, nemo_mode not defined, set to --prod by default"
           nemo_mode="--prod"
        fi

		# The compilation template variables need to be quoted to use in shell
		sed 's/=/="/ ; /^#/! s/.$/&"/' $1 > .tmp_compilation_template_bash
		source .tmp_compilation_template_bash
		rm .tmp_compilation_template_bash

        # make sure we have the information we need
		[[ -z ${FFLAGS_DEFAULT_NEMO} ]] && ( >&2 echo "$FUNCNAME: Input file $comp_template does not contain FFLAGS_DEFAULT_NEMO or its set to an empty string! This is needed for nemo compilation" ; exit 1 )

        # create the fcm file!
		echo > $target_fcm_file
		[[ -f "$target_fcm_file" ]] || ( >&2 echo "$FUNCNAME:  Could not create output file $target_fcm_file" ; exit 1 )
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
                FFLAGS_NEMO="${FFLAGS_DEBUG_LITE_NEMO}"
            ;;
            *)
                FFLAGS_NEMO="${FFLAGS_DEFAULT_NEMO}"
            ;;
        esac

        echo "
            %NCDF_INC           ${FFLAGS_NETCDF}
            %NCDF_LIB           ${LDFLAGS_NETCDF}

            %XIOS_INC           -I${canesm_src}${FFLAGS_INCLUDE_XIOS}
            %XIOS_LIB           -L${canesm_src}${LDFLAGS_XIOS} ${LDFLAGS_XIOS_C}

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
        local comp_template=$1
        local target_fcm_file=$2
		[[ -f "$comp_template" ]]   || ( >&2 echo "$FUNCNAME: Input file $comp_template does not exist. Specify input as first arg" ; exit 1 )
		[[ -f "$target_fcm_file" ]] && ( >&2 echo "$FUNCNAME:  Warning, overwriting output fcm file $target_fcm_file" )

		# The compilation template variables need to be quoted to use in shell
		sed 's/=/="/ ; /^#/! s/.$/&"/' $1 > .tmp_compilation_template_bash
		source .tmp_compilation_template_bash
		rm .tmp_compilation_template_bash

        # make sure we have the information we need
		[[ -z ${FFLAGS_DEFAULT_NEMO} ]] && ( >&2 echo "$FUNCNAME: Input file $comp_template does not contain FFLAGS_DEFAULT_NEMO or its set to an empty string! This is needed for nemo compilation" ; exit 1 )

        # create the fcm file!
		echo > $target_fcm_file
		[[ -f "$target_fcm_file" ]] || ( >&2 echo "$FUNCNAME:  Could not create output file $target_fcm_file" ; exit 1 )

        echo "
            %CCOMPILER      mpicxx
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
        local comp_template=$1
        local target_path_file=$2
		[[ -f "$comp_template" ]]   || ( >&2 echo "$FUNCNAME: Input file $comp_template does not exist. Specify input as first arg" ; exit 1 )
		[[ -f "$target_path_file" ]] && ( >&2 echo "$FUNCNAME:  Warning, overwriting output path file $target_path_file" )

		# The compilation template variables need to be quoted to use in shell
		sed 's/=/="/ ; /^#/! s/.$/&"/' $1 > .tmp_compilation_template_bash
		source .tmp_compilation_template_bash
		rm .tmp_compilation_template_bash

        # make sure we have the information we need
		[[ -z ${FFLAGS_DEFAULT_NEMO} ]] && ( >&2 echo "$FUNCNAME: Input file $comp_template does not contain FFLAGS_DEFAULT_NEMO or its set to an empty string! This is needed for nemo compilation" ; exit 1 )

        # create the path file!
		echo > $target_path_file
		[[ -f "$target_path_file" ]] || ( >&2 echo "$FUNCNAME:  Could not create output file $target_path_file" ; exit 1 )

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

    # generate fcm template file and place in appropriate location
    _create_nemo_fcm_template ${WRK_DIR}/config/compilation_template ${WRK_DIR}/config/CanNEMO/compilation/arch-nemo-imsi.fcm  "$nemo_mode"
    cp ${WRK_DIR}/config/CanNEMO/compilation/arch-nemo-imsi.fcm ${canesm_src}/CanNEMO/nemo/arch/CCCMA/

    _create_xios_fcm_template ${WRK_DIR}/config/compilation_template ${WRK_DIR}/config/CanNEMO/compilation/arch-xios-imsi.fcm
    cp ${WRK_DIR}/config/CanNEMO/compilation/arch-xios-imsi.fcm ${canesm_src}/CanNEMO/nemo/xios-2.6/arch/

    _create_xios_path_template ${WRK_DIR}/config/compilation_template ${WRK_DIR}/config/CanNEMO/compilation/arch-xios-imsi.path
    cp ${WRK_DIR}/config/CanNEMO/compilation/arch-xios-imsi.path ${canesm_src}/CanNEMO/nemo/xios-2.6/arch/

    # build array of arguments for build nemo
    ARGS=( )
    if (( full_compile == 1 )); then
        ARGS+=( -f )
    elif (( clean_compile == 1 )); then
        ARGS+=( -r )
    fi
    ARGS+=(  srcpath=${canesm_src}/CanNEMO )
    ARGS+=( exec=$CanNEMO_EXEC )
    ARGS+=( cfg=$CanNEMO_CONFIG )
    ARGS+=( refcfg=$CanNEMO_CONFIG )
    ARGS+=( nemo_arch=nemo-imsi )
    ARGS+=( xios_arch=xios-imsi xios_mode=${xios_mode} )
    ARGS+=( xios_comp_np=8 xios_server=0 )
    ARGS+=( util_arch=${WRK_DIR}/config/compilation_template )
    build-nemo -s "move" -j 12 -p $EXEC_STORAGE_DIR "${ARGS[@]}"
    rm -f ${canesm_src}/CanNEMO/nemo/arch/arch-nemo-imsi.fcm
    rm -f ${canesm_src}/CanNEMO/nemo/xios-2.6/arch/arch-xios-imsi.fcm
    rm -f ${canesm_src}/CanNEMO/nemo/xios-2.6/arch/arch-xios-imsi.path
    return 0
}

function check_CanNEMO_compilation(){
    # we only need to check the compilation as build-nemo stores it
    if is_file_or_valid_link ${EXEC_STORAGE_DIR}/${CanNEMO_EXEC}; then
        echo "Built $CanNEMO_EXEC successful"
        echo "  stored in ${EXEC_STORAGE_DIR} .."
    else
        >&2 echo "Failed to build ${CanNEMO_EXEC}"
    fi
    return 0
}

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
    echo "  storing $(basename $target_path) in $storage_dir .."
    cp $exec_path $target_path
    # Note for future development (nil001, oct 2025): 
    #     executables can't be moved if local_compilation == 1
}

function check_repo_status(){
    local is_available=1
	local flgs

    # check if we have the tracking program
    which strict_check > /dev/null 2>&1 || is_available=0
    if (( is_available == 0 )); then
        >&2 echo "strick_check unavailable! It must be on your PATH to check the repo status"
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
# Build a concatenated mkmf.template for use in CanAM and CanCPL
echo "Compiling!"
if (( compile_agcm == 1)); then
    echo "  compiling AGCM ..."
    ( compile_CanAM   > $canam_bld_log 2>&1)   &
    sleep 1 # pause 1sec to avoid compiling launched at the same time
fi
if (( compile_coupler == 1)); then
    echo "  compiling Coupler ..."
    ( compile_CanCPL  > $cancpl_bld_log 2>&1)  &
    sleep 1 # pause 1sec to avoid compiling launched at the same time
fi
if (( compile_nemo == 1 )); then
    echo "  compiling XIOS+Ocean ..."
    ( compile_CanNEMO > $cannemo_bld_log 2>&1) &
    sleep 1 # pause 1sec to avoid compiling launched at the same time
fi
if (( compile_candiag == 1 )); then
    echo "  compiling CanDIAG lib ..."
    ( compile_CanDIAG > $candiag_bld_log 2>&1) &
    sleep 1 # pause 1sec to avoid compiling launched at the same time
fi
wait
# quit if this is to clean the compilation objects
if (( clean_compile == 1 )); then
    echo "Compilation objects cleaned."
    exit 0
fi

if (( compile_agcm == 1 )); then
    check_CanAM_compilation_and_store_execs
fi
if (( compile_coupler == 1 )); then
    check_CanCPL_compilation_and_store_execs
fi
if (( compile_nemo == 1 )); then
    check_CanNEMO_compilation
fi
if (( compile_candiag == 1 )); then
    check_CanDIAG_compilation_and_store_execs
fi

if (( local_compilation == 1 )); then
    # clean up temporary local repo
    rm -rf ${canesm_src}
fi

echo "Compilation complete! See .compile*_$$.log files for errors"

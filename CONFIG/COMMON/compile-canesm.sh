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
    echo "      -r remove compilation objects"
    echo "      -f force a full compilation"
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
    while getopts acnhdrf opt; do
        case $opt in
            a) user_defined_comp=1; compile_agcm=1;;
            c) user_defined_comp=1; compile_coupler=1;;
            n) user_defined_comp=1; compile_nemo=1;;
            d) user_defined_comp=1; compile_candiag=1;;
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

    if (( clean_updates == 1 || full_compile == 1 )); then
        echo "Warning: \"-f\" and \"-c\" options incompatible. Remove \"-c\""
        clean_compile=0
    fi
    return 0
}

function determine_required_compilation(){
    if (( user_defined_comp == 0 )); then
        # only use the config if the user hasn't defined the compilation explicitly at the CLI
        case $config in
            ESM)  compile_agcm=1; compile_coupler=1; compile_candiag=1; compile_nemo=1 ;;
            AMIP) if (( USE_SAS == 1 )) ; then
                     compile_agcm=1; compile_coupler=1; compile_candiag=1; compile_nemo=1  
                  else
                     compile_agcm=1; compile_coupler=0; compile_candiag=1; compile_nemo=0  
                  fi
                  ;;
            OMIP) compile_agcm=0; compile_coupler=0; compile_candiag=0; compile_nemo=1 ;;
            *) >&2 echo "Unsupported config!"; exit 1 ;;
        esac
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
            xios_mode="--debug"
            ;;
        'debug-lite')
            MAKE_CMD="make DEBUGLITE=1"
            nemo_opt_suffix="-debug-lite"
            gem_cmake_command="make cmake-all-debug-lite"
            xios_mode="--dev"
            ;;
        'repro')
            MAKE_CMD="make REPRO=1"
            nemo_opt_suffix="-repro"
            gem_cmake_command="cmake-all-repro"
            xios_mode="--dev"
            ;;
        'opt'|'default')
            MAKE_CMD="make OPT=1"
            nemo_opt_suffix=""
            gem_cmake_command="make cmake-all"
            xios_mode="--prod"
            ;;
        *)
            echo "Unsupported optimization level! Must be one of none/debug/repro/opt/default."; exit 1
            ;;
    esac

    return 0
}

function check_env(){
    [[ -z $WRK_DIR ]]                   && { >&2 echo "WRK_DIR must be defined!"; exit 1; }
    [[ -z $EXEC_STORAGE_DIR ]]          && { >&2 echo "EXEC_STORAGE_DIR must be defined!"; exit 1; }
    [[ -z $CANESM_SRC_ROOT ]]           && { >&2 echo "CANESM_SRC_ROOT must be defined!"; exit 1; }
    [[ -z $COMPILER ]]                  && { >&2 echo "COMPILER must be defined!"; exit 1; }
    [[ -z $PLATFORM ]]                  && { >&2 echo "PLATFORM must be defined!"; exit 1; }
    if (( compile_agcm == 1 )); then
        [[ -z $GEM_DIR ]]               && { >&2 echo "GEM_DIR must be defined!"; exit 1; }
        [[ -z $GEM_EXEC ]]              && { >&2 echo "GEM_EXEC must be defined!"; exit 1; }
    fi
    if (( compile_coupler == 1 )); then
        [[ -z $CPL_BUILD_DIR ]]         && { >&2 echo "CPL_BUILD_DIR must be defined!"; exit 1; }
        [[ -z $coupler_exec ]]          && { >&2 echo "coupler_exec must be defined!"; exit 1; }
    fi
    if (( compile_nemo == 1 )); then
        [[ -z $CanNEMO_CONFIG ]]           && { >&2 echo "CanNEMO_CONFIG must be defined!"; exit 1; }
        [[ -z $nemo_ref_config ]]       && { >&2 echo "nemo_ref_config must be defined!"; exit 1;}
        [[ -z $nemo_exec ]]             && { >&2 echo "nemo_exec must be defined!"; exit 1; }
    fi
    return 0
}

function load_config(){
    source ${WRK_DIR}/config/canesm-shell-params.sh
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
        user_candiag_src=${CANESM_SRC_ROOT}/CanDIAG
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

    candiag_build_dir=${CANESM_SRC_ROOT}/CanDIAG/build
    cd $candiag_build_dir
    # clean and quit if this is to clean the compilation objects
    if (( clean_compile == 1 )); then
       rm -rf lib*  # make clean will remove bin/, which is linked in wrk_dir/bin and we want to keep it.
       return 0
    fi
    # if there are diffs, recompile, or use precompiled library
    if (( candiag_updates == 1 || full_compile == 1 || candiag_ref_exist == 0 )); then
        echo "Compiling CanDIAG.."
        source ${WRK_DIR}/config/compilation_environment

		# clean the build directory if the reference lib was previously linked in
        if [[ -L "bin" ]]; then
            make clean 2> /dev/null # swallow warnings about no arguments
        fi

        # link in necessary make template
        make_template=make.template.${COMPILER}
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
    local failures_noted_in_compilation
    failures_noted_in_compilation=0
    bin_exists=0
    find $CANESM_SRC_ROOT/CanDIAG/build -name "bin" | grep . > /dev/null && bin_exists=1
    if (( bin_exists == 1 )); then
        if [[ -L ${CANESM_SRC_ROOT}/CanDIAG/build/bin ]]; then
            # make sure its a valid link
            target=$(readlink ${CANESM_SRC_ROOT}/CanDIAG/build/bin)
            if [[ ! -e $target ]]; then
                >&2 echo "Produced a BROKEN link in CanDIAG/build/bin!"
                return 0
            fi
        fi

        # create link back to CanDIAG/build/bin
        echo "Produced CanDIAG/build/bin!"
        echo "  creating link in ${EXEC_STORAGE_DIR}.."
        ( cd $EXEC_STORAGE_DIR; rm -f bin_diag >> /dev/null 2>&1 ; ln -s ${CANESM_SRC_ROOT}/CanDIAG/build/bin bin_diag; )
    else
        >&2 echo "Failed to produce any CanDIAG binaries!"
        return 0
    fi
}

function compile_CanAM(){
    local build_dir work_dir
    cd ${GEM_DIR}
    source .eccc_setup_intel_2025.1.0

    # GEM_ARCH and GEM_WORK are defined by .eccc_setup_intel above
    echo "GEM_WRK_BINDIR=${GEM_DIR}/${GEM_WORK}/bin"
    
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
    # TODO: DRY PRINCIPLE - there is a lot of repeated jazz here
    local gem_exec_exists
    local gem_exec_was_built_in_current_invocation
    local tool_exists
    local exec_path

    # first check if the exec exists
    gem_exec_exists=0

    eval "$(grep "GEM_WRK_BINDIR=" $canam_bld_log)"
    [[ -z $GEM_WRK_BINDIR ]] && { >&2 echo "GEM_WRK_BINDIR must be defined!"; exit 1; }

    find ${GEM_WRK_BINDIR} -name "${GEM_EXEC}" | grep . > /dev/null && gem_exec_exists=1

    if (( gem_exec_exists == 1 )); then
        # make sure that this was built in the most recent invocation
        #   (as opposed to a stale one)
        gem_exec_was_built_in_current_invocation=0
        grep "Built target ${GEM_EXEC}" $canam_bld_log > /dev/null && gem_exec_was_built_in_current_invocation=1
        if (( gem_exec_was_built_in_current_invocation == 0 )); then
            >&2 echo "Failed to build ${GEM_EXEC}!"
        else
            echo "Built ${GEM_EXEC}"
            exec_path=$(find ${GEM_WRK_BINDIR} -name "${GEM_EXEC}")
            store_exec $EXEC_STORAGE_DIR $exec_path
        fi
    else
        >&2 echo "Failed to build ${GEM_EXEC}!"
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
             ( cd $WRK_DIR/bin; rm -f ${fst_tool}; ln -s $EXEC_STORAGE_DIR/${fst_tool} ${fst_tool}; )
          else
             store_exec $WRK_DIR/bin $exec_path ${fst_tool}
          fi
          echo "Built ${fst_tool}"
       else
          echo "Failed to build ${fst_tool}!"
       fi
    done

    return 0
}

function compile_CanCPL(){
    source ${WRK_DIR}/config/compilation_environment
    cd $CPL_BUILD_DIR
    if (( clean_compile == 1 )); then
       make clean
       return 0
    fi
    if (( full_compile == 1 )); then
       make clean
    fi
    $MAKE_CMD \
         MKMF_TEMPLATE=${WRK_DIR}/config/mkmf.template.${COMPILER} \
         USE_GEM=1 \
         CPL_EXE=${coupler_exec}
    return 0
}

function check_CanCPL_compilation_and_store_execs(){
    local exec_exists
    local exec_was_built_in_current_invocation
    local exec_path

    # first check if the exec exists
    exec_exists=0
    find ${CPL_BUILD_DIR} -name "${coupler_exec}" | grep . > /dev/null && exec_exists=1

    if (( exec_exists == 1 )); then
        # make sure that this was built in the most recent invocation
        #   (as opposed to a stale one)
        exec_was_built_in_current_invocation=0
        grep "compilation aborted" $cancpl_bld_log > /dev/null || exec_was_built_in_current_invocation=1
        if (( exec_was_built_in_current_invocation == 0 )); then
            >&2 echo "Failed to build ${coupler_exec}!"
        else
            echo "Built ${coupler_exec}"
            exec_path=$(find ${CPL_BUILD_DIR} -name "${coupler_exec}")
            store_exec $EXEC_STORAGE_DIR $exec_path
        fi
    else
        >&2 echo "Failed to build ${coupler_exec}"
    fi
    return 0
}

function compile_CanNEMO(){
    local ARGS
    local nemo_config_path

    # build array of arguments for build nemo
    ARGS=(  )
    if (( full_compile == 1 )); then
      ARGS+=( -f )
    elif (( clean_compile == 1 )); then
      ARGS+=( -r )
    fi
    ARGS+=(  srcpath=${CANESM_SRC_ROOT}/CanNEMO )
    ARGS+=( exec=$nemo_exec )
    ARGS+=( cfg=$CanNEMO_CONFIG )
    ARGS+=( refcfg=$nemo_ref_config )
    ARGS+=( nemo_arch=${COMPILER}.${PLATFORM}-nemo-par${nemo_opt_suffix} )
    ARGS+=( xios_arch=${COMPILER}.${PLATFORM}-xios-par )
    ARGS+=( xios_comp_np=8 xios_server=$nemo_use_xios_server  xios_mode=${xios_mode} )
    ARGS+=( util_arch=${WRK_DIR}/config/make.template.${COMPILER} )
    [[ -n "${nemo_add_cpp_keys}" ]] && ARGS+=( add_key="${nemo_add_cpp_keys}" )
    [[ -n "${nemo_del_cpp_keys}" ]] && ARGS+=( del_key="${nemo_del_cpp_keys}" )
    build-nemo -s "move" -p $EXEC_STORAGE_DIR "${ARGS[@]}"
    return 0
}

function check_CanNEMO_compilation(){
    # we only need to check the compilation as build-nemo stores it
    if is_file_or_valid_link ${EXEC_STORAGE_DIR}/${nemo_exec}; then
        echo "Built $nemo_exec"
        echo "  stored in ${EXEC_STORAGE_DIR} .."
    else
        >&2 echo "Failed to build ${nemo_exec}"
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

# compile
echo "Compiling!"
build_pids=""
if (( compile_agcm == 1)); then
    echo "  compiling AGCM ..."
    ( compile_CanAM   > $canam_bld_log 2>&1)   &
    build_pids="$build_pids $!:AGCM"
fi
if (( compile_coupler == 1)); then
    echo "  compiling Coupler ..."
    ( compile_CanCPL  > $cancpl_bld_log 2>&1)  &
    build_pids="$build_pids $!:CPL"
fi
if (( compile_nemo == 1 )); then
    echo "  compiling XIOS+Ocean ..."
    ( compile_CanNEMO > $cannemo_bld_log 2>&1) &
    build_pids="$build_pids $!:OCN"
fi
if (( compile_candiag == 1 )); then
    echo "  linking to reference or compiling CanDIAG lib ..."
    ( compile_CanDIAG > $candiag_bld_log 2>&1) &
    build_pids="$build_pids $!:CanDIAG"
fi

# check for any failures
failures=""
for build_pid in $build_pids; do
    pid=${build_pid%:*}
    buildname=${build_pid#*:}
    if ! wait "$pid"; then
        failures="$failures $buildname"
    fi
done
if ! [[ -z "$failures" ]]; then
	>&2 echo ""
    >&2 echo "!!!! Failures detected in build process(es) !!!!"
    for f in $failures; do
        >&2 echo "  $f"
    done
	>&2 echo ""
    >&2 echo "See .compile_*.log files for errors"
    exit 1
fi

# quit if this is to clean the compilation objects
if (( clean_compile == 1 )); then
   echo "Compilation objects cleaned."
   exit 0
fi
# check for specific executables and directories and store them in the
#   proper location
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

# add link to exec dir in WRK_DIR if not present to
#   - satisfy RTEXBLS in old envs :(
#   - give users a way to inspect execs
exec_dir_name=$(basename $EXEC_STORAGE_DIR)
if [[ ! -e ${WRK_DIR}/${exec_dir_name} ]]; then
    ln -s ${EXEC_STORAGE_DIR} ${WRK_DIR}/${exec_dir_name}
fi

echo "Compilation complete!"

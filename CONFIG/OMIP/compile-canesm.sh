#! /bin/sh
set -e
# Compilation script for CanESM - OMIP configuration

Usage='Usage:

  compile-canesm.sh [-f]

  -f force a clean compilation

  Compile CanNEMO for CanESM OMIP configuration
'

#======================
# Set Default variables
#======================
canesm_cfg_file=canesm.cfg
exec_strg_dir=${CCRNSRC}/executables

#==============
# Parse CL Args
#==============
clean_compile=0
while [[ "$#" -gt 0 ]] ; do
    case $1 in
        -f) clean_compile=1 ;;
         *) extra_args=$1 ;;
    esac
    shift
done
[[ -n "$extra_args" ]] && echo "WARNING: the compilation script need any arguments! Ignoring $extra_args" 

#======================
# Setup Run Environment
#======================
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

#================
# Compile CanNEMO
#================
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
build-nemo -p $exec_strg_dir -j 12 "${nemo_opts[@]}" >> ${WRK_DIR}/.compile-canesm-cannemo-$$.log 2>&1

echo "DONE!"
echo "Check for compilation errors in .compile-canesm-* !"

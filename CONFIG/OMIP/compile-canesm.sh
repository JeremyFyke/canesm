#! /bin/sh
set -e
# Compilation script for CanESM - OMIP configuration

#======================
# Set Default variables
#======================
canesm_cfg_file=canesm.cfg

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
[ $production -eq 1 ] && flgs="" || flgs="-d"   # use 'development' mode if production is off
strict_check $flgs $runid compile canesm.cfg compile_${runid}
[ $? -ne 0 ] && exit 1

#================
# Compile CanNEMO
#================
echo "Compiling CanNEMO..."

# build array of arguments for build-nemo -> array needed to handle space delimited list that may come from add_key/del_key
NEMO_repo_path=${CCRNSRC}/CanESM/CanNEMO
nemo_opts=( srcpath=${NEMO_repo_path} exec=${nemo_exec} cfg=${nemo_config} arch=${nemo_arch} )
[[ -n "$nemo_add_cpp_keys" ]] && nemo_opts+=( add_key="${nemo_add_cpp_keys}" )
[[ -n "$nemo_del_cpp_keys" ]] && nemo_opts+=( del_key="${nemo_del_cpp_keys}" )

# compile and save nemo executable
# Note: we may prefer to save the executable in the same way as the other executables
echo 'build-nemo -p $CCRNSRC/executables -j 12 '"${nemo_opts[@]}" > ${WRK_DIR}/.compile-canesm-cannemo-$$.log
build-nemo -p $CCRNSRC/executables -j 12 "${nemo_opts[@]}" >> ${WRK_DIR}/.compile-canesm-cannemo-$$.log 2>&1 &

echo "DONE!"
echo "Check for compilation errors in .compile-canesm-* !"

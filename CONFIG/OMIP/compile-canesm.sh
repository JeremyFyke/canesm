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
NEMO_build_dir=${CCRNSRC}/CanESM/CanNEMO/nemo/CONFIG

if (( clean_compile == 1 )); then
    # clean files to ensure clean compilation
    NEMO_tmp_build_dirs="BLD WORK"
    for tmpdir in $NEMO_tmp_build_dirs; do
        dir2clean=${NEMO_build_dir}/${nemo_config}/${tmpdir}
        [[ -d "$dir2clean" ]] && rm -rf $dir2clean 
    done
fi

# navigate to build location and get compilation environment
cd $NEMO_build_dir
source comp_env

# build additional argument list
add_nemo_opts=""
[[ -n "$nemo_add_cpp_keys" ]] && add_nemo_opts+='add_key "'$nemo_add_cpp_keys'"'
[[ -n "$nemo_del_cpp_keys" ]] && add_nemo_opts+='del_key "'$nemo_del_cpp_keys'"'

# compile
./makenemo -j 12 -m $nemo_arch -n $nemo_config $add_nemo_opts > ${WRK_DIR}/.compile-canesm-cannemo-$$.log 2>&1
echo "DONE!"

# save exe
save ${nemo_config}/BLD/bin/nemo.exe $nemo_exec

# navigate back to working directory and link a build-nemo link
cd $WRK_DIR
rm -f build_nemo ; ln -s $NEMO_build_dir build_nemo
echo "Check for compilation errors in .compile-canesm-* !"

#!/bin/bash
# This script runs the canesm / canam / cannemo post-model run scripts.
# This is the imsi specific version, which uses imsi-specific sub-scripts
set -e

if [ "${model_config}" = "ESM" ] || [ "${model_config}" = "AMIP" ]; then
  source ${CANESM_SRC_ROOT}/imsi-config/lib/post_canam_imsi.sh
fi

if [ "${model_config}" = "ESM" ] || [[ "${model_config}" = OMIP* ]] || (( USE_SAS == 1 )); then
    source ${CANESM_SRC_ROOT}/imsi-config/lib/post_nemo_imsi.sh
    nemo_end_step=$(get_namelist_var nn_itend namelist_cfg) # this is required by directory packing below to know the RS to use
fi

# Put the output files into defined directories and save them
source ${WRK_DIR}/config/imsi_directory_packing.sh
year=${job_start_year}
export RUNPATH=${RUNPATH}/${year}
mkdir -p ${RUNPATH}
if (( save_output_files == 1 )); then
  source ${WRK_DIR}/config/imsi_save_output_files.sh
fi

#!/bin/bash
# This script runs the canesm / canam / cannemo post-model run scripts.
# This is the imsi specific version, which uses imsi-specific sub-scripts
set -e

padded_start_month=$(printf "%02d" ${job_start_month})
padded_stop_month=$(printf "%02d" ${job_stop_month})
export model="${prefix}_${job_start_year}_m${padded_start_month}_"
export model_rs="${prefix}_${job_stop_year}_m${padded_stop_month}_"

if [ "${model_config}" = "ESM" ] || [ "${model_config}" = "AMIP" ]; then
  source ${CANESM_SRC_ROOT}/imsi-config/lib/post_canam_imsi.sh
fi

if [ "${model_config}" = "ESM" ] || [ "${model_config}" = "OMIP*" ] || (( USE_SAS == 1 )); then
    source ${CANESM_SRC_ROOT}/imsi-config/lib/post_nemo_imsi.sh
    nemo_end_step=$(get_namelist_var nn_itend namelist_cfg) # this is required by directory packing below to know the RS to use
fi

# output the shell environment, to be saved
env > ${model_rs}env                # This we have to do here.

# Put the output files into defined directories and save them
source ${WRK_DIR}/config/imsi_directory_packing.sh
year=${job_start_year}
export RUNPATH=${RUNPATH}/${year}
mkdir -p ${RUNPATH}
source ${WRK_DIR}/config/imsi_save_output_files.sh

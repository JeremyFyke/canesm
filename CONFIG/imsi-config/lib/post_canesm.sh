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
year=${job_stop_YYYY}
export RUNPATH=${RUNPATH}/${year}
mkdir -p ${RUNPATH}
source ${WRK_DIR}/config/imsi_save_output_files.sh

#
# logging infrastructure
#
if [[ $LOG_STATE_FILE -eq 1 ]]; then
    source ${CANESM_SRC_ROOT}/imsi-config/lib/post_run_logging.sh
    save $runlog_runid runlog_${runid}_${run_start_date_YYYYMMDD}-${job_stop_date_YYYYMMDD}.json
    release $runlog_runid $joblog_file
fi


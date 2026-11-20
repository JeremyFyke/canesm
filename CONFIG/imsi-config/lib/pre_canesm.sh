#!/bin/bash
# This script prepare the input forcings and configuration files needed to run the canesm / canam / cannemo model.
set -e

# set time params needed for accessing files.
year=${job_start_YYYY}

# Sourcing this file will populate variables relying on "inner loop" timers, set directly above
# Notably $model and $model_rs
source ${WRK_DIR}/config/shell_parameters

# NB that this is being called once before model run internal loop, there is a danger if
# the internal loop >12m or crosses the year boundary. In this case, the model run will span multiple years, but
# only the input files for the first year will be obtained (due to getting split files).
# So currently, while a submission can be run for >12m or across year(s), each execution should be <=12m.
# It is possible to add logic to relax this, for instance by looping the imsi_get_scripts over the months in the
# run segment.
source ${WRK_DIR}/config/imsi_get_input_files.sh

# Do model specific preludes
total_mpi_tasks=0
if [ "${model_config}" = "ESM" ] || [ "${model_config}" = "AMIP" ]; then
  prep_config_dir=${prep_output_dir}/atm
  source ${CANESM_SRC_ROOT}/imsi-config/lib/pre_canam_imsi.sh
fi

if [ "${model_config}" = "ESM" ] || ([ "${model_config}" = "AMIP" ] && (( USE_SAS == 1 ))); then
  prep_config_dir=${prep_output_dir}/cpl
  source ${CANESM_SRC_ROOT}/imsi-config/lib/pre_cpl_imsi.sh
fi

if [ "${model_config}" = "ESM" ] || [[ "${model_config}" == OMIP* ]] || (( USE_SAS == 1 )); then
  prep_config_dir=${prep_output_dir}/ocn
  source ${CANESM_SRC_ROOT}/imsi-config/lib/pre_nemo_imsi.sh
fi


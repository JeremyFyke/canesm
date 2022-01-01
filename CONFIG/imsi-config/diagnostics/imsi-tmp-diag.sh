#!/bin/bash
source /fs/xc4lustre/dev/eccc/crd/ccrn/users/ncs001/imsi-test-pict-311221/config/shell_parameters
source /fs/xc4lustre/dev/eccc/crd/ccrn/users/ncs001/imsi-test-pict-311221/config/computational_environment
source /fs/xc4lustre/dev/eccc/crd/ccrn/users/ncs001/imsi-test-pict-311221/config/.simulation.time.state

DATAPATH_LOCAL=${OUTPUT_DIR}/datapath.db
export DATAPATH_DB=${DATAPATH_LOCAL}:$DATAPATH_DB

source $CANESM_SRC_ROOT/CCCma_tools/tools/CanESM_shell_functions.sh
export PATH=$PATH:${CANESM_SRC_ROOT}/CCCma_tools/scripts/subproc/:${CANESM_SRC_ROOT}/CCCma_tools/scripts/comm:${EXEC_STORAGE_DIR}


mon=01
months_gcm=12
year=1001
export RUNPATH=${OUTPUT_DIR}/$year
runid=${RUNID}

run_prefix="mc_${RUNID}_"
mon_rs=12
tail_suffix="_"

# model/restart names
model1=$( printf "%s%04d_m%02d%s" $run_prefix $year $mon )
model_rs=$( printf "%s%04d_m%02d%s" $run_prefix $year $mon_rs $tail_suffix )

nemo_rbld_hist_file_suffix_list='grid_T grid_U grid_V grid_W icemod ptrc_T diad_T grid_T_ar6 grid_U_ar6 grid_V_ar6 grid_W_ar6 grid_T_ar6 grid_U_ar6 grid_V_ar6 icemod diaptr grid_T_ar6 grid_T_ar6'
nemo_rbld_hist_file_freq_list='1m 1m 1m 1m 1m 1m 1m 1m 1m 1m 1m 1d 1d 1d 1d 1d 1y 3h'

start_rtdiag=${START_YEAR}
start_rtdiag_time=(${start_rtdiag//:/ })
year_rtdiag_start=${start_rtdiag_time[0]:-1}
month_rtdiag_start=${start_rtdiag_time[1]:-1}

nemo_physical_rtd_exe=nemo_physical_rtd.exe
nemo_ice_rtd_exe=nemo_ice_rtd.exe
nemo_carbon_rtd_exe=nemo_carbon-cmoc_rtd.exe

# Months for which to execute NEMO RTD
start_mon=01  # These are derived with a complex function in the make diag job. Needs to be revisited with global timers.
last_mon=12
months_run=12
months_gs="+`seq $start_mon $months_run $last_month | awk '{print ($1-1)%12+1}'|tr '\n' ','`"
nemo_rtd_mons=`echo $months_gs | sed 's/+//' | tr ',' ' ' | xargs printf "%02d "`
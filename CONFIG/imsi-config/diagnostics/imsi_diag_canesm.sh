#!/bin/bash
# Diagnostic hack job deluxe

DATAPATH_LOCAL=${OUTPUT_DIR}/datapath.db
export DATAPATH_DB=${DATAPATH_LOCAL}:$DATAPATH_DB

source $CANESM_SRC_ROOT/CCCma_tools/tools/CanESM_shell_functions.sh
export PATH=$PATH:${CANESM_SRC_ROOT}/CCCma_tools/scripts/subproc/:${CANESM_SRC_ROOT}/CCCma_tools/scripts/comm:${EXEC_STORAGE_DIR}:${WRK_DIR}/bin/bin_diag

source ${WRK_DIR}/config/diag_parameters

# Time variables need to be sorted out globally as they are a complete dogs breakfast 
year_rtdiag_start=$START_YEAR
month_rtdiag_start=01
year=$DIAG_YEAR
mon=01
months_gcm=12

rtd_dest_dir=$WRK_DIR/output/

# Months for which to execute NEMO RTD
start_mon=01  # These are derived with a complex function in the make diag job. Needs to be revisited with global timers.
last_mon=12
months_run=12
months_gs="+`seq $start_mon $months_run $last_month | awk '{print ($1-1)%12+1}'|tr '\n' ','`"
nemo_rtd_mons=01 #`echo $months_gs | sed 's/+//' | tr ',' ' ' | xargs printf "%02d "`

#start_rtdiag_time=(${start_rtdiag//:/ })
#year_rtdiag_start=${start_rtdiag_time[0]:-1}
#year_rtdiag_start=$( printf "%04d" $year_rtdiag_start)

#month_rtdiag_start=${start_rtdiag_time[1]:-1}
#month_rtdiag_start=$( printf "%02d" $month_rtdiag_start)

# This should be backported into the imsi setup
export RUNPATH=${OUTPUT_DIR}/$year
runid=${RUNID}

uxxx=mc
parallel_io=on
run_prefix="mc_${RUNID}_"
mon_rs=12
tail_suffix="_"

# model/restart names
model1=$( printf "%s%04d_m%02d%s" $run_prefix $year $mon )
model_rs=$( printf "%s%04d_m%02d%s" $run_prefix $year $mon_rs $tail_suffix )

job_stop_year=$year
job_stop_month=12

export AWK=awk

# These are the actual diagnostic shell scripts
echo "Run nemo_rebuild:"
source ${CANESM_SRC_ROOT}/imsi-config/diagnostics/nemo_rebuild.sh
echo "Run nemo RTD:"
source ${CANESM_SRC_ROOT}/imsi-config/diagnostics/canesm_nemo_runtime_diag.sh
echo "Run gcmpak:"
source ${CANESM_SRC_ROOT}/CanDIAG/diag4/gcmpak.sh
echo "Run rtdiag74:"
source ${CANESM_SRC_ROOT}/CanDIAG/diag4/rtdiag74.sh

next_year=$(( $DIAG_YEAR + 1 ))
completed_year=$(( $CURRENT_YEAR - 1 ))
sed -i "s/DIAG_YEAR=.*/DIAG_YEAR=${next_year}/" ${WRK_DIR}/config/.simulation.time.state
sed -i "s/DIAG_RESUBMIT=.*/DIAG_RESUBMIT=FALSE/" ${WRK_DIR}/config/.simulation.time.state

# and will resubmit themselves until they are as close as possible to model time.                                                                                         
if [ "$next_year" -le "$END_YEAR" ] && [ "$next_year" -lt "$completed_year" ]; then
    echo "REsubmitting diagnostics for $NEXT_YEAR"
    sed -i "s/DIAG_RESUBMIT=.*/DIAG_RESUBMIT=TRUE/" ${WRK_DIR}/config/.simulation.time.state
fi

#!/bin/bash
# Combined diagnostic script. Runs all diagnostic jobs in one, serially.
set -x
set -e

# Get common shell functions and run-specific diag parameters
source $CANESM_SRC_ROOT/CCCma_tools/tools/CanESM_shell_functions.sh
source ${WRK_DIR}/config/diag_parameters

RUNPATH_BASE=${RUNPATH}
export RUNPATH=${RUNPATH}/${job_start_YYYY}

# These timing variables are used fairly extensively.
# This logic is from config-canesm
# There is an assumption on month chunking both here and in the filenames which needs to be relaxed
# Also the right location to compute these numbers TBD.
last_month_in_year=$(( run_segment_start_month + 11 ))
end_month_of_execution_chunk=$(( run_segment_start_month + MODEL_INTERNAL_CHUNK_SIZE_MONTHS - 1 ))
end_month_of_job_chunk=$(( run_segment_start_month + MODEL_CHUNK_SIZE_MONTHS - 1 ))

# determine sequences of integers
export months_gs="$(seq $run_segment_start_month $MODEL_INTERNAL_CHUNK_SIZE_MONTHS $last_month_in_year                   | awk '{print ($1-1)%12+1}'|tr '\n' ',')"
export months_rs="$(seq $end_month_of_execution_chunk $MODEL_INTERNAL_CHUNK_SIZE_MONTHS $last_month_in_year  | awk '{print ($1-1)%12+1}'|tr '\n' ',')"
export months_ab="$(seq $end_month_of_job_chunk $MODEL_CHUNK_SIZE_MONTHS $last_month_in_year                 | awk '{print ($1-1)%12+1}'|tr '\n' ',')"

# These are the actual diagnostic shell scripts, submitted to run in parallel
export cwd=$PWD

if [ "$with_rbld_nemo" -eq 1 ]; then
    mkdir nemo_rebuild
    echo "Run nemo_rebuild:"
    ( cd nemo_rebuild ; source ${CANESM_SRC_ROOT}/CCCma_tools/maestro-suite/default-imsi/modules/postproc/rebuild_loop/rebuild_ocean_tiles.tsk )
fi

if [ "$with_gcmpak" -eq 1 ]; then
    echo "Run gcmpak:"
    mkdir gcmpak
    ( cd gcmpak ;  source ${CANESM_SRC_ROOT}/CCCma_tools/maestro-suite/default-imsi/modules/postproc/rebuild_loop/rebuild_agcm_tiles.tsk )
fi

if [ "$with_rtd_nemo" -eq 1 ]; then
    echo "Run nemo RTD:"
    mkdir nemo_rtd
    (cd nemo_rtd ;  source ${CANESM_SRC_ROOT}/CCCma_tools/maestro-suite/default-imsi/modules/postproc/diagnostics_loop/runtime_diagnostics/ocean_runtime_diag.tsk )
fi

if [ "$with_rtd" -eq 1 ]; then
    echo "Run rtdiag74:"
    mkdir canam_rtd
    (cd canam_rtd ; source ${CANESM_SRC_ROOT}/CCCma_tools/maestro-suite/default-imsi/modules/postproc/diagnostics_loop/runtime_diagnostics/agcm_runtime_diag.tsk )
fi

if [ "$with_diag" -eq 1 ]; then
    echo "Run AGCM monthly diagnostics"
    mkdir canam_diag
    (cd canam_diag; source ${CANESM_SRC_ROOT}/CCCma_tools/maestro-suite/default-imsi/modules/postproc/diagnostics_loop/agcm_diag.tsk
    )
fi

if [ "$with_time_series" -eq 1 ]; then
    echo "Run AGCM file splitting"
    mkdir canam_split
    (cd canam_split; source ${CANESM_SRC_ROOT}/CCCma_tools/maestro-suite/default-imsi/modules/postproc/diagnostics_loop/split_agcm_files.tsk
    )
fi

if [ "$with_nemo_diag" -eq 1 ]; then
    echo "Run OGCM monthly diagnostics"
    mkdir ocean_diag
    (cd ocean_diag; source ${CANESM_SRC_ROOT}/CCCma_tools/maestro-suite/default-imsi/modules/postproc/diagnostics_loop/ocean_diag.tsk
    )
fi

if [ "$with_netcdf_conv" -eq 1 ]; then
    echo "Run netcdf conversion"
    #-- run the conversion!
    mkdir ncconv
    ( cd ncconv;\
      RUNPATH=$RUNPATH_BASE;\
      source ${CANESM_SRC_ROOT}/CCCma_tools/maestro-suite/default-imsi/modules/postproc/wrap_up_loop/netcdf_conv.tsk )
fi

# cleanup (note, not sourcing the maesto task as it alters RUNPATH, which we do not want. 
# But the tsk file just sources the script below too, which is the important consistency.)
source clean_run_files.sh


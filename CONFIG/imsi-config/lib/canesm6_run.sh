#!/bin/bash
# This script runs the canesm / canam / cannemo model. It replaces gcmrun/ogcmrun etc
# This is the imsi specific version, and is using many input and features from imsi
set -e

# control checks
source ${CANESM_SRC_ROOT}/imsi-config/lib/control_check.sh

#
# logging infrastructure
#
log_state_model_run=${log_state_model_run:-1}
LOG_STATE_FILE=0
if [[ $log_state_model_run -eq 1 ]]; then

  if [ ! -e $runlog_metadata_template ]; then
    with_venv "$IMSI_VENV" imsi log-state -m "$log_message" -p "${WRK_DIR}"
  else
    runlog_metadata_template=${CANESM_SRC_ROOT}/imsi-config/templates/runlog_config.json
    log_output_dir=${WRK_DIR}/.imsi/runlogging

    mkdir -p "$log_output_dir"

    # create the log for this model loop
    run_start_date_YYYYMMDD=$(printf "%04d%02d%02d" $run_start_year $run_start_month $run_start_day )
    job_stop_date_YYYYMMDD=$(printf "%04d%02d%02d"  $job_stop_year  $job_stop_month  $job_stop_day )
    job_start_date_YYYYMMDD=$(printf "%04d%02d%02d" $job_start_year $job_start_month $job_start_day )
    log_output_file=log_${runid}_${job_start_date_YYYYMMDD}-${job_stop_date_YYYYMMDD}.json
    log_message="$(basename "${BASH_SOURCE[0]}") : start=${job_start_date} stop=${job_stop_date}"


    # additional metadata
    README="${WRK_DIR}/README.md"
    readme_txt=$( [[ -f $README ]] && sed '1{/^#./d;}' $README || printf 'null' )
    canesm_src_setup_hash="$( with_venv "$IMSI_VENV" imsi show state-init-src -p "${WRK_DIR}" 2>/dev/null || echo 'null')"
    init_imsi_state="$( with_venv "$IMSI_VENV" imsi show state-init-hash -p "${WRK_DIR}" 2>/dev/null || echo 'null')"
    imsi_version="$(with_venv "$IMSI_VENV" imsi --version 2>/dev/null || echo 'null')"

    with_venv "$IMSI_VENV" imsi log-state \
      -m "$log_message" \
      -p "$WRK_DIR" \
      --template $runlog_metadata_template \
      --dump \
      -a user $USER \
      -a readme_txt "$readme_txt" \
      -a imsi_version "$imsi_version" \
      -a current_sys_time $( date --iso-8601=seconds ) \
      -a current_start_datetime $job_start_date \
      -a init_imsi_state "$init_imsi_state" \
      -a canesm_src_setup_hash "$canesm_src_setup_hash" \
      -o "$log_output_file" \
      --verbose

    # merge log files
    joblog_file=runlog_${runid}_${job_start_date_YYYYMMDD}-${job_stop_date_YYYYMMDD}.json
    reformat_imsi_logfile_for_runlog $log_output_file $joblog_file || { echo "reformating runlogs failed" >&2; exit 1; }

    runlog_runid=runlog_${runid}.json
    if [ -e $log_output_dir/$runlog_runid ]; then
      # Create the combined log file
      merge_runlog_for_tracking $log_output_dir/$runlog_runid $joblog_file $runlog_runid || { echo "merging runlogs failed" >&2; exit 1; }
    else
      cp $joblog_file $runlog_runid
    fi
    LOG_STATE_FILE=1
  fi
fi

#~~~~~~~~~~~~~~~~~~
# setup directories
#~~~~~~~~~~~~~~~~~~
job_rundir=$(pwd)/..                 #${TASK_BASEDIR}
job_workspace=$(pwd)                 #${TASK_WORK}
job_input_dir=${job_rundir}/input    #${TASK_INPUT}
job_output_dir=${job_rundir}/output  #${TASK_OUTPUT}
mkdir -p ${job_input_dir} ${job_output_dir}   # This is of course done automatically in maestro

# make sure RUNPATH is created
mkdir -p $RUNPATH

# Sourcing this file will populate variables relying on "inner loop" timers, set directly above
# Notably $model and $model_rs
source ${WRK_DIR}/config/shell_parameters

# set time params needed for updating the component model namelist settings in the model_internal_chunk;
nbclone=$(printf "%d" $((10#${model_run})))
index=$(( nbclone + 1 ))
with_venv "$IMSI_VENV" imsi chunk-manager create-time-env-file from-index --start-time=$job_start_date --stop-time=$job_stop_date \
                      --chunk-size=$model_internal_chunk_size --loop-index=$index --prefix="inner_loop" --output-file="inner_loop_time_params"
source inner_loop_time_params

start_date_yyyymmdd=$(echo $job_start_date | cut -c1-10)
job_segment_start_date=${inner_loop_start_YYYY}-${inner_loop_start_MM}-${inner_loop_start_DD}
job_segment_stop_date=${inner_loop_stop_YYYY}-${inner_loop_stop_MM}-${inner_loop_stop_DD}
fcst_days=$(days_between $start_date_yyyymmdd $job_segment_stop_date)"D"
_status="RS"
if [ "${job_stop_date}" == "${inner_loop_stop_date}" ] ; then
   _status="ED"
fi

# remove execution specific files (for internal chunking)
rm -f ocean.output* rank.* canam_stdout_stderr

total_mpi_tasks=0
if [ "${model_config}" = "ESM" ] || [ "${model_config}" = "AMIP" ]; then
  #~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
  # Set GEM Specific environment
  gem_input_dir=${job_input_dir}
  gem_output_dir=${job_output_dir}
  prep_config_dir=${job_input_dir}/cfg_0000
  if (( nbclone == 0 )) ; then
     mkdir -p ${job_workspace}/cfg_0000
     ln -sf ${PREP_BASEDIR}/atm ${job_input_dir}/cfg_0000
     ln -sf ${PREP_BASEDIR}/atm/model_settings.nml ${job_workspace}/cfg_0000/model_settings.nml
  fi
  cp ${PREP_BASEDIR}/atm/output_settings ${job_workspace}/cfg_0000/output_settings

  Fcst_rstrt_S=${fcst_days}
  mod_nl ${job_workspace}/cfg_0000/model_settings.nml _char_Fcst_rstrt_S
  cp ${WRK_DIR}/bin/${CanAM_EXEC} ./${CanAM_EXEC}
  #  NOTE: it seems this needs to be unset when editfst (maybe other fst utils?) is ran, else
  #      it affects the behaviour of those tools - it seems other tools also used CCARD_ARGS if it
  #      is present in the environment.
  export CCARD_ARGS="-dom_start 0 -dom_end 0 -dom_last 0 -npex $GEM_NPEX -npey $GEM_NPEY -ngrids $GEM_NGRIDS -smtdyn 0 -smtphy 0 -along_Y .true. -input $gem_input_dir -output $gem_output_dir"

  total_mpi_tasks=$(( total_mpi_tasks + CanAM_MPIPROCS ))
fi

if [ "${model_config}" = "ESM" ] || ([ "${model_config}" = "AMIP" ] && (( USE_SAS == 1 ))); then
    total_mpi_tasks=$(( total_mpi_tasks + CanCPL_MPIPROCS ))
    if (( nbclone == 0 )) ; then
       cp -rs ${PREP_BASEDIR}/cpl/* ${job_workspace}/
    else
       for rstr in ${job_workspace}/cpl_*restart.nc ; do
          ln -sf $rstr ${job_workspace}/CPLRS_IN/$(basename $rstr)
       done
    fi
    cp ${WRK_DIR}/bin/${CanCPL_EXEC} ./${CanCPL_EXEC}

    # update the coupler's counters
    update_coupler_counters start_date=${job_segment_start_date} \
                            stop_date=${job_segment_stop_date} \
                            namelist_file=nl_coupler_par \
                            runid=$RUNID
fi

if [ "${model_config}" = "ESM" ] || [[ "${model_config}" == OMIP* ]] || (( USE_SAS == 1 )); then
    total_mpi_tasks=$(( total_mpi_tasks + CanNEMO_MPIPROCS ))
    if (( nbclone == 0 )) ; then
       cp -rs ${PREP_BASEDIR}/ocn/* ${job_workspace}/
    fi
    cp ${WRK_DIR}/bin/${CanNEMO_EXEC} ./${CanNEMO_EXEC}

    #~~~~~~~~~~~~~~~~~
    # Update  nemo's counters
    #~~~~~~~~~~~~~~~~~
    # get nemo timestep info
    #NOTE: we strip the trailing decimal place as its assumed this is
    #      in integer seconds. If this is not true, this will need to be revisited
    nemo_timestep=$( get_namelist_var rn_Dt namelist_cfg | sed 's/\.$//' )
    # counters
    update_nemo_counters start_date=${job_segment_start_date} \
                         stop_date=${job_segment_stop_date} \
                         nemo_timestep=$nemo_timestep \
                         namelist_file=namelist_cfg \
                         ref_date=${run_start_date%%T*}

    if (( USE_SAS == 1 )); then
      ln -sf  namelist_cfg namelist_sas_cfg && ln -sf namelist_ref namelist_sas_ref
      ln -sf time_sas.step time.step && ln -sf sas.output ocean.output && ln -sf timing_sas.output timing.output
    fi

    if (( nbclone > 0 )) ; then
       # apply to namelists so nemo picks up the right restart files
       nemo_rstrt_step=$(get_namelist_var nn_it000 namelist_cfg) # Internal restart step
       ocn_restart_dir=$(get_namelist_var cn_ocerst_indir namelist_cfg)
       nemo_rstrt_step=$(( nemo_rstrt_step - 1 ))
       ln_rstart=.true.
       ln_rsttr=.true.
       nn_istate=0
       restart_prefix=${runid}_$(printf "%08d" ${nemo_rstrt_step})_restart
       cn_ocerst_in=${restart_prefix}
       cn_icerst_in=${restart_prefix}"_ice"
       mod_nl namelist_cfg ln_rstart nn_istate cn_ocerst_in
       mod_nl namelist_ice_cfg cn_icerst_in
       if [ -e namelist_top_cfg ]; then
           cn_trcrst_in=${restart_prefix}"_trc"
           mod_nl namelist_top_cfg ln_rsttr cn_trcrst_in
       fi
       if [ "${job_workspace}" -ef "${job_workspace}/${ocn_restart_dir}" ] ; then
          true
       else
          for rstr in ${job_workspace}/${restart_prefix}_*.nc ; do
             ln -sf $rstr ${job_workspace}/${ocn_restart_dir}/$(basename $rstr)
          done
       fi
    fi
fi

# Create output files into which stdout/err will be written
# This is necessary to have them respect umask permissions. If the scheduler/mpirun creates them
# they will be read only by the user (problem for debugging support)
for i in $(seq 1 $total_mpi_tasks); do
    rank=$((i - 1))
    touch rank.${rank}.oe # this name is a convention, not really necessary to configure
    chmod +r rank.${rank}.oe
done

# Run the model
# Model run script generated within imsi is executed
${WRK_DIR}/config/imsi-model-run.sh && model_status=$? || model_status=$?
printf "Model run completed!\n\t model_status=$model_status\n"

#  ------------------------------- Concatenate the stdout/stderr file for the ATM component
if [ "${model_config}" = "ESM" ] || [ "${model_config}" = "AMIP" ]; then
   touch canam_stdout_stderr
   # preserve the rank.0.oe file for CI/CD check
   cp rank.0.oe saved_rank.0.oe
   for ii in $(seq 1 ${CanAM_MPIPROCS}); do
       rank=$((ii - 1))
       echo "========== CanAM mpi rank ${rank} =============" >> canam_stdout_stderr
       rank_id=$(printf "mpi rank %4s:" $rank)
       sed -e "s/^/$rank_id/" rank.${rank}.oe >> canam_stdout_stderr
       rm -f rank.${rank}.oe
   done
   cat canam_stdout_stderr
   mv saved_rank.0.oe rank.0.oe
fi

#  ------------------------------- Exit if model is aborted
if (( model_status != 0 )) ; then
  bail_message="The model exited with a non-zero exit status!"
  bail_message+=" See rank specific files and ocean.output (if running NEMO) at $(pwd)!"
  bail "$bail_message"
fi

#!/bin/bash
# This script runs the canesm / canam / cannemo model. It replaces gcmrun/ogcmrun etc
# This is the imsi specific version, and is using many input and features from imsi
set -e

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

# set time params needed for updating the component model namelist settings;
### Use logic for internal chunking in days, if present in the configuration system
_status="RS"
if [[ -n "${model_internal_chunk_days}" ]] ; then
   nbclone=$(printf "%d" $((10#${model_run})))
   days_completed0=$(( nbclone * model_internal_chunk_days ))
   start_date_yyyymmdd=$(echo $job_start_date | cut -c1-10 | sed "s/-//g" )
   segment_start_date=$(r.date ${start_date_yyyymmdd} +${days_completed0}D)
   days_completed1=$(( days_completed0 + model_internal_chunk_days - 1 ))
   segment_stop_date=$(r.date ${start_date_yyyymmdd} +${days_completed1}D)
   stop_date_yyyymmdd=$(echo $job_stop_date | cut -c1-10 | sed "s/-//g" )
   date_check=$(r.date ${segment_stop_date} ${stop_date_yyyymmdd})
   if (( date_check >= 0 )) ; then
      segment_stop_date=${stop_date_yyyymmdd}
      _status="ED"
   fi

   job_segment_start_date=${segment_start_date:0:4}"-"${segment_start_date:4:2}"-"${segment_start_date:6:2}
   job_segment_stop_date=${segment_stop_date:0:4}"-"${segment_stop_date:4:2}"-"${segment_stop_date:6:2}
   gem_stop_date=$(r.date ${segment_stop_date} +24H)
   fcst_days="$(r.date ${gem_stop_date} ${start_date_yyyymmdd})H"

### Or, use logic for internal chunking in months, if present in the configuration system
# NOTE: that this logic is limited to run start at the beginning (first day) of the month
elif [[ -n "${MODEL_INTERNAL_CHUNK_SIZE_MONTHS}" ]] ; then
   nbclone=$(printf "%d" $((10#${model_run})))
   months_completed=$(( nbclone * MODEL_INTERNAL_CHUNK_SIZE_MONTHS ))
   start_date_yyyymmdd=$(echo $job_start_date | cut -c1-10)
   if (( nbclone > 0 )) ; then
      job_segment_start_date=$(calc_chunk_stop_date ${start_date_yyyymmdd} ${months_completed})
      job_segment_start_date=$(increment_day ${job_segment_start_date} 1)
   else
      job_segment_start_date=${start_date_yyyymmdd}
   fi
   job_segment_stop_date=$(calc_chunk_stop_date ${job_segment_start_date} ${MODEL_INTERNAL_CHUNK_SIZE_MONTHS})
   stop_date_yyyymmdd=$(echo $job_stop_date | cut -c1-10)
   date_check=$(date_precedes ${job_segment_stop_date} ${stop_date_yyyymmdd})
   if [ "${date_check}" != true ] ; then
      job_segment_stop_date=${stop_date_yyyymmdd}
      _status="ED"
   fi
   fcst_days=$(days_between $start_date_yyyymmdd $job_segment_stop_date)"D"
else
   echo "Exiting!!! No internal chunking mechanism specified"
   exit 1
fi

with_venv "$IMSI_VENV" imsi log-state -m "$(basename "${BASH_SOURCE[0]}") : start=${job_segment_start_date} stop=${job_segment_stop_date}" -p ${WRK_DIR}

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
     ln -sf ${PREP_BASEDIR}/atm/output_settings ${job_workspace}/cfg_0000/output_settings
  fi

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
       nemo_rstrt_step=$(( nemo_rstrt_step - 1 ))
       ln_rstart=.true.
       ln_rsttr=.true.
       nn_istate=0
       cn_ocerst_in=${runid}_$(printf "%08d" ${nemo_rstrt_step})_restart
       cn_icerst_in=${runid}_$(printf "%08d" ${nemo_rstrt_step})_restart_ice
       mod_nl namelist_cfg ln_rstart nn_istate cn_ocerst_in
       mod_nl namelist_ice_cfg cn_icerst_in
       if [ -e namelist_top_cfg ]; then
           cn_trcrst_in=${runid}_$(printf "%08d" ${nemo_rstrt_step})_restart_trc
           mod_nl namelist_top_cfg ln_rsttr cn_trcrst_in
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

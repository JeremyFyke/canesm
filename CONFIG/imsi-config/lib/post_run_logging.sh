# Save and send the runlog to the tracking system after model-run

# log directory in the wrk_dir location
log_output_dir=${WRK_DIR}/.imsi/runlogging
mkdir -p "$log_output_dir"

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

# save the cumulated state and send to the tracking system (if all internal loop succeeded)
cp $joblog_file $runlog_runid $log_output_dir/
if [[ $send_state_to_tracking -eq 1 ]]; then
    chmod a+r $runlog_runid # to make sure scrd104 can read the json file
    cp $runlog_runid ${tracking_staging_dir}/runlog_${runid}_${run_start_date_YYYYMMDD}-${job_stop_date_YYYYMMDD}.json
fi


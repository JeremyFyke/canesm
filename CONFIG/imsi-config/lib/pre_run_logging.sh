# produce the runlog json file prior to the model-run
#
#
# create the log for this model loop

log_output_file=log_${runid}_${job_start_date_YYYYMMDD}-${job_stop_date_YYYYMMDD}.json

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
    -a current_start_datetime $log_date \
    -a init_imsi_state "$init_imsi_state" \
    -a canesm_src_setup_hash "$canesm_src_setup_hash" \
    -o "$log_output_file" \
    --verbose


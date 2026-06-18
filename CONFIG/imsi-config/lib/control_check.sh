#!/bin/bash
# Require: imsi
# Require: ${WRK_DIR}/config/shell_parameters

control_check_config="${control_check_config:-none}"
control_check_src="${control_check_src:-none}"

local_folders=("config" "src")
local_folder_control_settings=("${control_check_config:-none}" "${control_check_src:-none}")

# QA
declare -A valid_controls=([none]=1 [clean]=1 [frozen]=1)
all_valid=true
for item in "${local_folder_control_settings[@]}"; do [[ -z "${valid_controls[$item]}" ]] && all_valid=false && break; done
$all_valid || bail "Invalid control check option: $item"

(
  for i in "${!local_folders[@]}"; do
    wrk_lcl_repo="${local_folders[$i]}"
    control_strategy="${local_folder_control_settings[$i]}"
    if [[ $control_strategy != "none" ]]; then   # clean | frozen
      with_venv $IMSI_VENV imsi assert-repo "$wrk_lcl_repo" clean -p $WRK_DIR || bail "ERROR: CONTROL CHECK FAILED: Repo not clean '$wrk_lcl_repo'"
    fi
    if [[ $control_strategy == "frozen" ]]; then
      with_venv $IMSI_VENV imsi assert-repo "$wrk_lcl_repo" setup -p $WRK_DIR || bail "ERROR: CONTROL CHECK FAILED: Changes detected in '$wrk_lcl_repo' in $WRK_DIR"
    fi
  done
)

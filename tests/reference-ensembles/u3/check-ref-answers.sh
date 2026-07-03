#!/bin/bash
# This script can be run in RUNPATH, above the level of individual run directories.
# It will diff the official answers file (at the path specified below), with the final.state
# file in the restarts of all simulations in the current directory ending in "$runid_suffix" (specified below)
# "flag" can also be switched from "prod" to "repro" as needed
runid_prefix=PLEASE-UPDATE
repo_path=PLEASE-UPDATE
activity=PLEASE-UPDATE #(usually "cmip6" or "cmip7")
answers_dir=${repo_path}/tests/reference-ensembles/u3/answers

# Default flag value
flag="prod"

for i in $runid_prefix-*; do 
  echo "Checking ${i}" 
  exp=${i/${runid_prefix}-/}

  ogcm_present=0
  agcm_present=0

  ogcm_final=${answers_dir}/${activity}.${exp}.${flag}.*.ogcm.final.state
  agcm_final=${answers_dir}/${activity}.${exp}.${flag}.*.agcm.final.state
  if [ -f $ogcm_final ]; then
    cdate=`basename $ogcm_final | cut -d'.' -f4`
    year=$(echo $cdate | cut -d'_' -f1)
    ogcm_present=1
  fi

  if [ -f $agcm_final ]; then
    cdate=`basename $agcm_final | cut -d'.' -f4`
    year=$(echo $cdate | cut -d'_' -f1)
    agcm_present=1
  fi

  if (( agcm_present == 0 && ogcm_present == 0 )); then
    echo "No reference answers found for experiment $exp at time $cdate." 
    continue
  fi

  if (( ogcm_present == 1 )); then
    dev_answer_file=$(find $i/data/${year}/mc_${i}_${cdate}_tiled_nemors.001/ -name *final.state)
    #echo $dev_answer_file
    diff $dev_answer_file $ogcm_final && echo "   ... ocean answers match!" 
  fi

  if (( agcm_present == 1 )); then
    dev_answer_file=$(find $i/data/${year}/mc_${i}_${cdate}_agcmrs.001/ -name *final.state)
    #echo $dev_answer_file
    diff $dev_answer_file $agcm_final && echo "   ... agcm answers match!" 
  fi
done
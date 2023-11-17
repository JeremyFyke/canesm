#!/bin/bash
# Diagnostic hack job deluxe
set -x
set -e

# Get common shell functions and run-specific diag parameters
source $CANESM_SRC_ROOT/CCCma_tools/tools/CanESM_shell_functions.sh
source ${WRK_DIR}/config/diag_parameters
source ${WRK_DIR}/config/.simulation.time.state

# Time variables need to be sorted out globally as they are a complete dogs breakfast 
export year_rtdiag_start=$START_YEAR
export month_rtdiag_start=1
export year=$DIAG_YEAR
export mon=01
export months_gcm=12
export rtd_dest_dir=$rtd_dest_dir
export canam_rtd_staging_dir=$canam_rtd_staging_dir
export cannemo_rtd_staging_dir=$cannemo_rtd_staging_dir
# Months for which to execute NEMO RTD
export start_mon=01  # These are derived with a complex function in the make diag job. Needs to be revisited with global timers.
export last_mon=12
export months_run=12
export months_gs="+`seq $start_mon $months_run $last_month | awk '{print ($1-1)%12+1}'|tr '\n' ','`"
export nemo_rtd_mons=01 #`echo $months_gs | sed 's/+//' | tr ',' ' ' | xargs printf "%02d "`
# This should be backported into the imsi setup
export RUNPATH=${RUNPATH}/$year
export uxxx=mc
export parallel_io=on
export run_prefix="mc_${runid}_"
export mon_rs=12
export tail_suffix="_"
# model/restart names
export model1=$( printf "%s%04d_m%02d%s" $run_prefix $year $mon )
export model_rs=$( printf "%s%04d_m%02d%s" $run_prefix $year $mon_rs $tail_suffix )
export job_start_year=$year
export job_start_month=01
export job_stop_year=$year
export job_stop_month=12
export months_gs=1
export AWK=awk
source ${CANESM_SRC_ROOT}/CONFIG/COMMON/basefile_defaults/agcm_diag_basefile_defaults.cfg
export uxxx=mc
export canesm_diag_decks='delmodinfo.dk gpintstat2.dk gsstats7.dk xstats5.dk xtrachem.dk xtraconv2.dk effrdsrbc1.dk aodpth_volc1.dk lakestats.dk sfctile.dk xtradust_bulk.dk tmstats.dk daily_cmip6.dk epflux_cmip6.dk gwdiag_cmip6.dk cosp4_monthly.dk cleanall.dk'

# These are the actual diagnostic shell scripts, submitted to run in parallel

export cwd=$PWD
mkdir nemo_rebuild

echo "Run nemo_rebuild:"
( cd nemo_rebuild ; source $CANESM_SRC_ROOT/CanNEMO/lib/nemo_rebuild.sh )

echo "Run gcmpak:"
mkdir gcmpak

( cd gcmpak ;  ${CANESM_SRC_ROOT}/CanDIAG/diag4/gcmpak.sh )

echo "Run nemo RTD:"
mkdir nemo_rtd
(cd nemo_rtd ;  source ${CANESM_SRC_ROOT}/CanNEMO/diag/canesm_nemo_runtime_diag.sh )

echo "Run rtdiag74:"
mkdir canam_rtd
(cd canam_rtd ; ${CANESM_SRC_ROOT}/CanDIAG/diag4/rtdiag74.sh )

echo "Run AGCM monthly diagnostics"
mkdir canam_diag
(cd canam_diag; source ${CANESM_SRC_ROOT}/CCCma_tools/maestro-suite/modules/postproc/diagnostics_loop/agcm_diag.tsk
)

echo "Run AGCM file splitting"
mkdir canam_split
(cd canam_split; source ${CANESM_SRC_ROOT}/CCCma_tools/maestro-suite/modules/postproc/diagnostics_loop/split_agcm_files.tsk
)

echo "Run OGCM monthly diagnostics"
mkdir ocean_diag
(cd ocean_diag; source ${CANESM_SRC_ROOT}/CCCma_tools/maestro-suite/modules/postproc/diagnostics_loop/ocean_diag.tsk
)

echo "Run netcdf conversion"
#-- get the run conversion tables if not already created
run_netcdf_conv_config_dir=${WRK_DIR}/config/netcdf_conv
if ! is_directory ${run_netcdf_conv_config_dir}; then
    # define run specific locations
	run_variable_table_dir=${run_netcdf_conv_config_dir}/variable_tables
	run_cmor_table_dir=${run_netcdf_conv_config_dir}/cmor_tables
	run_source_cv_dir=${run_netcdf_conv_config_dir}/source_cv_tables

    # define source locations
    ncconv_dir=${CANESM_SRC_ROOT}/CCCma_tools/data_conv/ncconv
    variable_table_dir=${ncconv_dir}/tables/variable_tables
    cmor_table_dir=${ncconv_dir}/cmor_tools/cmip6-cmor-tables/Tables
    source_cv_dir=${ncconv_dir}/cmor_tools/CMIP6_CVs

    mkdir -p $run_netcdf_conv_config_dir
	mkdir -p $run_variable_table_dir
	mkdir -p $run_cmor_table_dir
    mkdir -p $run_source_cv_dir
    cp -r $variable_table_dir/* $run_variable_table_dir
    cp -r $cmor_table_dir/* $run_cmor_table_dir
    cp -r $source_cv_dir/* $run_source_cv_dir
fi

#--- populate an experiment table for this run
if ! is_file $ncconv_exptab; then
    mkdir -p $(dirname $ncconv_exptab)
    cp ${ncconv_exptab_template} $ncconv_exptab

    # branch time in parent
    BTIP_year=$(strip_leading_zeros ${parent_branch_time%_*})
    BTIP_mnth=$(strip_leading_zeros ${parent_branch_time#*_m})
    if (( BTIP_mnth == 12 )); then 
        tmp_yr=$((BTIP_year+1))
        tmp_yr=$(printf '%04d' "$tmp_yr") # pad to four digits
        branch_time_in_parent=${tmp_yr}:01:01:00
    else
        tmp_yr=$(printf '%04d' "$BTIP_yr") # pad to four digits
        tmp_mnth=$((BTIP_mnth+1))
        tmp_mnth=$(printf '%02d' "$tmp_mnth") # pad to two digits
        branch_time_in_parent=${tmp_yr}:${tmp_mnth}:01:00
    fi

    # branch time in child
    BTIC_array=( ${run_start_time//:/ } )
    branch_time_in_child=${BTIC_array[0]}:${BTIC_array[1]}:01:00

    # set up entry and populate
    NEW_ENTRY="| $runid | $activity_id | $source_id | $experiment_id | $subexperiment_id "
    NEW_ENTRY=${NEW_ENTRY}"| $variant_label | | $parent_runid | $branch_time_in_parent "
    NEW_ENTRY=${NEW_ENTRY}"| $branch_time_in_child | ${run_start_time/:/m}:${run_stop_time/:/m} | $USER | ${compute_system} | | |"
    echo $NEW_ENTRY >> $ncconv_exptab
fi

#-- run the conversion!
mkdir ncconv
( cd ncconv;\
  source ${CANESM_SRC_ROOT}/CCCma_tools/maestro-suite/modules/postproc/wrap_up_loop/netcdf_conv.tsk )

# cleanup
source clean_run_files.sh

next_year=$(( $DIAG_YEAR + 1 ))
completed_year=$(( $CURRENT_YEAR - 1 ))
sed -i "s/DIAG_YEAR=.*/DIAG_YEAR=${next_year}/" ${WRK_DIR}/config/.simulation.time.state
sed -i "s/DIAG_RESUBMIT=.*/DIAG_RESUBMIT=FALSE/" ${WRK_DIR}/config/.simulation.time.state

# and will resubmit themselves until they are as close as possible to model time.                                                                                         
if [ "$next_year" -le "$END_YEAR" ] && [ "$next_year" -lt "$completed_year" ]; then
    echo "Resubmitting diagnostics for $NEXT_YEAR"
    sed -i "s/DIAG_RESUBMIT=.*/DIAG_RESUBMIT=TRUE/" ${WRK_DIR}/config/.simulation.time.state
fi

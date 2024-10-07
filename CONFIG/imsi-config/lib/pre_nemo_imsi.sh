# Cleanup old restarts

# Move new restarts out of archive
if [ -d NEMORS_IN_tiled ]; then
 rm -rf NEMORS_IN
 cp -Lr NEMORS_IN_tiled/*restart*.nc .
elif [ -d NEMORS_IN ]; then
 cp -Lr NEMORS_IN/*restart*.nc .
else
 echo "NEMO restart not available at $PWD"
 exit 1
fi


# Update nemo namelists to recognize the restart input prefix?
# Untiled pattern
nemo_rs_files=`ls -1 *[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]_restart.nc 2>/dev/null` || nemo_rs_files=""

if [ -z "$nemo_rs_files" ] ; then 
    # Tiled pattern
    nemo_rs_files=`ls -1 *[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]_restart_[0-9][0-9][0-9][0-9].nc`
    [ -z "$nemo_rs_files" ] && bail "Could not find valid nemo restart file pattern"
fi

# This is the part including runid and end step, but not including the restart name or tile or .nc
nemo_restart_prefix=`echo $nemo_rs_files | cut -d' ' -f1 | cut -d'_' -f1-2`

# Now update the namelists to reflect this named restart
sed -i "s/.*cn_ocerst_in.*=.*/cn_ocerst_in=${nemo_restart_prefix}_restart/" namelist
sed -i "s/.*cn_icerst_in.*=.*/cn_icerst_in=${nemo_restart_prefix}_restart_ice/" namelist_ice
sed -i "s/.*cn_trcrst_in.*=.*/cn_trcrst_in=${nemo_restart_prefix}_restart_trc/" namelist_top

if [[ "$chunk_start_date" == "$run_start_date" ]]; then
    ln_rstart=.false.
    ln_rsttr=.false.
    nn_istate=1
else
    ln_rstart=.true.
    ln_rsttr=.true.
    nn_istate=0
fi

mod_nl namelist ln_rstart nn_istate
mod_nl namelist_top ln_rsttr 

# update counters
update_nemo_counters start_date=${chunk_start_YYYY}-${chunk_start_MM}-${chunk_start_DD} stop_date=${chunk_stop_YYYY}-${chunk_stop_MM}-${chunk_stop_DD} nemo_timestep=3600 ref_date=${run_start_date} namelist_file=namelist

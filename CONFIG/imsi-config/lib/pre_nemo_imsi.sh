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

# change the output_level in the context.xml file
sed -i "s/output_level=\"\([0-9]\+\)\"/output_level=\"${output_level}\"/" "iodef.xml"

# Update nemo namelists to recognize the restart input prefix?
# Untiled pattern
nemo_rs_files=`ls -1 *[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]_restart.nc 2>/dev/null` || nemo_rs_files=""

if [ -z "$nemo_rs_files" ] ; then 
    # Tiled pattern
    nemo_rs_files=`ls -1 *[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]_restart_[0-9][0-9][0-9][0-9].nc`
    [ -z "$nemo_rs_files" ] && bail "Could not find valid nemo restart file pattern"
fi

# change the output_level in the iodef.xml file
# TODO: replace with xml editing, if/when possible
sed -i "s/output_level=\"\([0-9]\+\)\"/output_level=\"${output_level}\"/" "iodef.xml"

# This is the part including runid and end step, but not including the restart name or tile or .nc
nemo_restart_prefix=`echo $nemo_rs_files | cut -d' ' -f1 | cut -d'_' -f1-2`

# Now update the namelists to reflect this named restart
sed -i "s/.*cn_ocerst_in.*=.*/cn_ocerst_in=${nemo_restart_prefix}_restart/" namelist
sed -i "s/.*cn_icerst_in.*=.*/cn_icerst_in=${nemo_restart_prefix}_restart_ice/" namelist_ice
sed -i "s/.*cn_trcrst_in.*=.*/cn_trcrst_in=${nemo_restart_prefix}_restart_trc/" namelist_top

# For cases where we started NEMO from REST, we need to force followup runs to use restart files instead
if [[ "$inner_loop_start_date" != "$run_start_date" ]]; then
    #Force start NEMO from a set of restart files, regardless of original setting in imsi config json
    ln_rstart=.true.
    ln_rsttr=.true.
    nn_istate=0

    # Update the namelists (depends on CanESM_shell_functions.sh!)
    mod_nl namelist ln_rstart nn_istate
    mod_nl namelist_top ln_rsttr 
fi 


#~~~~~~~~~~~~~~~~~
# Update counters
#~~~~~~~~~~~~~~~~~
# get nemo timestep info
#	NOTE: we strip the trailing decimal place as its assumed this is
#		in integer seconds. If this is not true, this will need to be revisited
nemo_timestep=$( get_namelist_var rn_rdt namelist | sed 's/\.$//' )
run_start_date_with_space="${run_start_date//T/ }"

# counters
update_nemo_counters start_date=${inner_loop_start_YYYY}-${inner_loop_start_MM}-${inner_loop_start_DD} \
					 stop_date=${inner_loop_stop_YYYY}-${inner_loop_stop_MM}-${inner_loop_stop_DD} \
					 nemo_timestep=$nemo_timestep \
					 namelist_file=namelist \
					 ref_date=$run_start_date_with_space

# rename input files with "CurrentYear" token
current_year_list=$(find . -name "*CurrentYear*")
for current_year_file in $current_year_list; do
    mv $current_year_file ${current_year_file/CurrentYear/${inner_loop_start_YYYY}}
done

# rename input files with "NextYear" token
next_year_YYYY=`echo $(( inner_loop_start_YYYY + 1 )) | awk '{printf "%04d",$1}'`
next_year_list=$(find . -name "*NextYear*")
for next_year_file in $next_year_list; do
    mv $next_year_file ${next_year_file/NextYear/${next_year_YYYY}}
done

# rename input files with "PrevYear" token
prev_year_YYYY=`echo $(( inner_loop_start_YYYY - 1 )) | awk '{printf "%04d",$1}'`
prev_year_list=$(find . -name "*PrevYear*")
for prev_year_file in $prev_year_list; do
    if [[ "$inner_loop_start_date" == "$run_start_date" ]]; then
        #for the first run year, remove the PrevYear files
        rm $prev_year_file
    else
        mv $prev_year_file ${prev_year_file/PrevYear/${prev_year_YYYY}}
    fi
done

#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#
# NEMO prelude
#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#

echo "#################### Start NEMO pre-processing #################"

# Toggle initial conditions
if [[ "$ocean_from_initialization" == "on" ]] && [[ "$inner_loop_start_date" == "$run_start_date" ]]; then
    ln_rstart=.false.
    ln_tsd_init=.true.
    ln_rsttr=.false.
    nn_istate=1
    nemo_from_rest="on"
else
    ln_rstart=.true.
    ln_tsd_init=.false.
    ln_rsttr=.true.
    nn_istate=0
    nemo_from_rest="off"
fi
mod_nl namelist_cfg ln_rstart ln_tsd_init nn_istate
if [ -e namelist_top_cfg ]; then
    # we don't use the top file in AMIP + SAS mode
    mod_nl namelist_top_cfg ln_rsttr
fi

# change the output_level in the context.xml file
sed -i "s/output_level=\"\([0-9]\+\)\"/output_level=\"${output_level}\"/" "context_nemo.xml"

if [[ "$nemo_from_rest" == "off" ]]; then
    if [[ -d NEMORS_IN_tiled ]]; then
        restart_dir=NEMORS_IN_tiled
    elif [[ -d NEMORS_IN ]]; then
        restart_dir=NEMORS_IN 
    else
        >&2 echo "No nemo restart available!" 
    fi
    cp -Lr ${restart_dir}/*restart*.nc .

    #~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    # Determine restart prefix and apply to nemo namelist
    #~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    # check untiled pattern
    rs_files=$(ls -1 *[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]_restart.nc || :)
    
    # if non found check tiled pattern
    [[ -z "$rs_files" ]] && rs_files=$(ls -1 *[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]_restart_[0-9][0-9][0-9][0-9].nc || :)
    [[ -z "$rs_files" ]] && { >&2 echo "Failed to find any restart files!"; exit 1; }

    # get the prefix
    #   echo filelist | get first entry in list | using '_' as the deliminter, get first two fields, joined
    #   rs_files="EXP1_00000008_restart_00001.nc EXP1_00000008_restart_00002.nc .."
    #       rs_prefix=EXP1_00000008
    rs_prefix=$(echo $rs_files | cut -d' ' -f1 | cut -d'_' -f1-2)

    # apply to namelists so nemo picks up the right restart files
    cn_ocerst_in=${rs_prefix}_restart
    cn_icerst_in=${rs_prefix}_restart_ice
    mod_nl namelist_cfg cn_ocerst_in
    mod_nl namelist_ice_cfg cn_icerst_in
    if (( USE_SAS == 0 )); then
        cn_trcrst_in=${rs_prefix}_restart_trc
        mod_nl namelist_top_cfg cn_trcrst_in
    fi
fi

#~~~~~~~~~~~~~~~~~
# Update counters
#~~~~~~~~~~~~~~~~~
# get nemo timestep info
#	NOTE: we strip the trailing decimal place as its assumed this is
#		in integer seconds. If this is not true, this will need to be revisited
nemo_timestep=$( get_namelist_var rn_Dt namelist_cfg | sed 's/\.$//' )

# counters
update_nemo_counters start_date=${inner_loop_start_YYYY}-${inner_loop_start_MM}-${inner_loop_start_DD} \
					 stop_date=${inner_loop_stop_YYYY}-${inner_loop_stop_MM}-${inner_loop_stop_DD} \
					 nemo_timestep=$nemo_timestep \
					 namelist_file=namelist_cfg \
					 ref_date=${run_start_date%%T*}

# rename input files with "CurrentYear" token
current_year_list=$(find . -name "*CurrentYear*")
for current_year_file in $current_year_list; do
    mv $current_year_file ${current_year_file/CurrentYear/${inner_loop_start_YYYY}}
done

# rename input files with "NextYear" token
next_year_YYYY=`echo $(( inner_loop_start_YYYY + 1 )) | awk '{printf "%04d",$1}'`
next_year_list=$(find . -name "*NextYear*")
for next_year_file in $next_year_list; do
    if [[ "$inner_loop_stop_date" == "$run_stop_date" ]]; then
        #for the last run year, remove the NextYear files
        #this is for consistency with config-canesm runs, and should be re-assessed
        rm $next_year_file
    else
        mv $next_year_file ${next_year_file/NextYear/${next_year_YYYY}}
    fi
done

# rename input files with "PrevYear" token
prev_year_YYYY=`echo $(( inner_loop_start_YYYY - 1 )) | awk '{printf "%04d",$1}'`
prev_year_list=$(find . -name "*PrevYear*")
for prev_year_file in $prev_year_list; do
    mv $prev_year_file ${prev_year_file/PrevYear/${prev_year_YYYY}}
done

# temporary fix for cmoc/canoe ESM configs without cfc enabled!
# needs to be replaced with imsi functionality that can parse/edit xml files!
if [[ $CanNEMO_CONFIG == *"CANOE" ]]; then
    if  [[ "$experiment_id" != "historical" ]] && [[ "$experiment_id" != "omip1" ]]; then 
        sed -i '/cfc_T/s/enabled=".TRUE."/enabled=".FALSE."/' file_def_nemo-canoe.xml
    fi
fi

if [[ $CanNEMO_CONFIG == *"CMOC" ]]; then
    if  [[ "$experiment_id" != "historical" ]] && [[ "$experiment_id" != "omip1" ]]; then 
        sed -i '/cfc_T/s/enabled=".TRUE."/enabled=".FALSE."/' file_def_nemo-cmoc.xml
    fi
fi

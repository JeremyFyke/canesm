# useless renaming for convenctions
nemo_restart_files="ocean.output timing.output ${CanNEMO_EXEC} time.step namelist_cfg namelist_top_cfg namelist_ice_cfg namelist_cmoc_cfg namelist_ref namelist_top_ref namelist_ice_ref namelist_cmoc_ref final.state"

for f in $nemo_restart_files; do
    rm -f rs_${f}
    if [ -e ${f} ]; then  #Might want to rethink this. Only needed because some configs don't have all of the above. If we ditch the rs_ prefix we can specify the file list in directory packing
        if [ -L ${f} ]; then  #Needed because when SAS is used the log files are symlinks
            cp -f ${f} rs_${f}
        else
            mv ${f} rs_${f}
        fi
    fi
done

# if a DADA run, then remove temporary files from the database
if [[ $model_config == "OMIP-DADA" ]] ; then
  # get loop parameters
  inner_loop_count=$(( number_of_model_internal_chunks / number_of_model_chunks ))
  for index in $(seq 1 $inner_loop_count); do
    with_venv "$IMSI_VENV" imsi chunk-manager create-time-env-file from-index --start-time=$job_start_date --stop-time=$job_stop_date \
                    --chunk-size=$model_internal_chunk_size --loop-index=$index --prefix="inner_loop" --output-file="inner_loop_time_params"
    source inner_loop_time_params

    echo "Processing inner loop: $inner_loop_start_date to $inner_loop_stop_date"
    
    # if final chunk, delete all files in local database
    if [[ "$inner_loop_stop_date" == "$run_stop_date" ]] ; then
      for dbFile in ${RUNPATH}/*dada_*.nc.* ; do
        release tmp.nc
        # check that it is not a history file or an RTD file
        if [[ $dbFile != "mc_"* ]] && [[ $dbFile != "sc_"* ]] ; then
          # delete file
          bFile=$(basename $dbFile)
          (access tmp.nc ${bFile%.nc*} && delete tmp.nc) || ( echo "Could not delete $dbFile" && release tmp.nc )
        fi
      done
    else
      # if not the final chunk, then only delete files that are two years prior to the current year (if they exist) and any ic files
  
      # calculate forcing year minus 2
      # no matter the loop_year parameter, DADA files get labelled with the model year
      yearca=$(( inner_loop_start_year - run_start_year + 1 ))
      fym2=$(( yearca - 2 ))
      if [[ ! -z $iaf_loop_year ]] && [[ ! -z $iaf_year_offset ]] ; then
        # identify appropriate forcing year given loop and offsets
        yd=$(( iaf_loop_year - iaf_year_offset ))
        fym2=$(( iaf_year_offset + 1 + (yd+fym2-1)%yd ))
      fi
      fym2=$(echo ${fym2} | awk  '{printf "%04d",$1}')
  
      # get list of all forcing files
      # start by copying imsi_get_input_files (will be modified to identify only the relevant files)
      \cp ${WRK_DIR}/config/imsi_get_input_files.sh imsi_del_input_files.txt
      # delete all lines in that do not access a dada file
      sed -i '/access/!d; /dada/!d' imsi_del_input_files.txt
      # remove all NextYear and PreviousYear files from list (avoid duplication)
      sed -i '/NextYear\|PrevYear/d' imsi_del_input_files.txt
      # remove everything after .nc
      sed -i 's/\.nc.*/.nc/' imsi_del_input_files.txt
      # remove access from lines
      sed -i 's/access //g' imsi_del_input_files.txt
  
      # loop through each file remaining in the list of names
      while read lne ; do
        # get the name of the file to delete and delete if it is associated
        # with the current year minus 2
        echo "$lne" >> /home/joi000/tmp_lne.txt
        fle=${lne/yCurrentYear/y${fym2}}
        echo "$fle" >> /home/joi000/tmp_lne.txt
        if [[ $fle == *"dada_"* ]] && [[ "$fle" == *"_y${fym2}"* ]] ; then
          echo "accessing and deleting..." >> /home/joi000/tmp_lne.txt
          ( access tmp.nc $fle && delete tmp.nc && echo "Deleted $fle" ) || ( echo "Could not delete $fle" && release tmp.nc )
        fi
        #if [[ $fle == *"dada_"* ]] && [[ -L $fle ]] && [[ -e $fle ]]  ; then
          #if  [[ $ile == *"dada_"* ]] && [[ $lnkFile == *"_y${fy}"* ]] ; then
          #lnkFile=$(basename $(readlink $fle))
          ## if a DADA initial condition file
          ##if [[ $lnkFile == *"_ic_"* ]] && [[ $lnkFile == *"dada_"* ]] ; then
          ##  # remove the IC file from the database
          ##  ( delete $fle && echo "Deleted $lnkFile" ) || echo "Could not delete $lnkFile"
          ## otherwise, an annual forcing file
          #if [[ $lnkFile == *"dada_"* ]] && [[ $lnkFile == *"_y${fy}"* ]] ; then
            ## access the file two years prior to now (if available) and delete it
            #lnkm2=${lnkFile/_y${fy}/_y${fym2}}
            #release tmp.nc
            #(access tmp.nc ${lnkm2%.*} && delete tmp.nc && echo "Deleted $lnkm2" ) #|| (echo "Could not delete $lnkm2" && release tmp.nc)
            #release $fle
          #fi
        #fi
      done < imsi_del_input_files.txt 
    fi
  done
fi

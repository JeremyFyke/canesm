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

# if DADA, then remove temporary files from the database
if [[ $experiment == *"DADA"* ]] ; then

  # if final chunk, delete all files in local database
  if [[ "$inner_loop_end_date" == "$run_end_date" ]] ; then
    for dbFile in ${RUNPATH}/*dada_*.nc.* ; do
      release tmp.nc
      # check that it is not a history file or an RTD file
      if [[ $dbFile != "mc_"* ]] && [[ $dbFile != "sc_"* ]] ; then
        # delete file
        (access tmp.nc ${dbFile/.00*/} && delete tmp.nc) || ( echo "Could not delete $dbFile" && release tmp.nc )
      fi
    done
  else
    # if not the final chunk, then only delete files that are two years prior to the current year (if they exist) and any ic files

    # caluclate forcing year minus 2
    # no matter the loop_year parameter, DADA files get labelled with the model year
    yearca=$(( job_start_year - run_start_year + 1 ))
    fy=$(echo ${yearca} | awk  '{printf "%04d",$1}')
    fym2=$(echo $(( yearca - 2 )) | awk  '{printf "%04d",$1}')

    # get list of all forcing files
    # start by copying imsi_get_input_files (will be modified to identify only the relevant files)
    \cp ${WRK_DIR}/config/imsi_get_input_files.sh imsi_del_input_files.txt
    # delete all lines in that do not access a dada file
    sed -i '/access/!d' imsi_del_input_files.txt
    sed -i '/dada/!d' imsi_del_input_files.txt
    # remove all NextYear and PreviousYear files from list (avoid duplication)
    sed -i '/NextYear\|PrevYear/d' imsi_del_input_files.txt
    # remove everything after .nc
    sed -i 's/\.nc.*/.nc/' imsi_del_input_files.txt
    # remove access from lines
    sed -i 's/access //g' imsi_del_input_files.txt

    # loop through each file remaining in the list of names
    while read lne ; do
      # get the name of the linked file
      fle=${lne/yCurrentYear/${fy}}
      if [[ -L $fle ]] ; then
        lnkFile=$(basename $(readlink $fle))
        # if a DADA initial condition file
        if [[ $lnkFile == *"_ic_"* ]] && [[ $lnkFile == *"dada_"* ]] ; then
          # remove the IC file from the database
          ( delete $fle && echo "Deleted $lnkFile" ) || echo "Could not delete $lnkFile"
        # otherwise, an annual forcing file
        elif [[ $lnkFile == *"dada_"* ]] && [[ $lnkFile == *"_y${fy}"* ]] ; then
          # access the file two years prior to now (if available) and delete it
          lnkm2=${lnkFile/_y${fy}/_y${fym2}}
          release tmp.nc
          (access tmp.nc ${lnkm2%.*} && delete tmp.nc && echo "Deleted $lnkm2" ) || (echo "Could not delete $lnkm2" && release tmp.nc)
        fi
      fi
    done < imsi_del_input_files.txt 
  fi
fi

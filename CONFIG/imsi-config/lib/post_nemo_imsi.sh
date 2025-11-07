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

#TODO: BE CAREFUL NOT TO DELETE ACTUAL REPO FILES!!
# if DADA, then remove temporary files from the database
if [[ $dada_run == 1 ]] ; then
  # loop over years and remove files
  if FINAL CHUNK ; then
    # remove all temporary DADA files
    # delete river forcing
    # delete sssr
    # if CanTODS, delete boundary files
    # atmospheric files are only linked, so do not need to alter (will be deleted when cleaned)
    # TODO: should atmospheric files be copied for consistency?? Extra step, but useful??
  else
    # remove only DADA files from two years prior to current chunk (if they exist)
    # year prior, current year, and future year could all be reused by subsequent loops
    # delete river forcing
    # delete sssr
    # if CanTODS, delete boundary files
    # atmospheric files are only linked, so do not need to alter (will be deleted when cleaned)
    # TODO: should atmospheric files be copied for consistency?? Extra step, but useful??
  fi
fi

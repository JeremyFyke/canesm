# useless renaming for convenctions
# nemo_restart_files="ocean.output timing.output ${CanNEMO_EXEC} time.step namelist_cfg namelist_top_cfg namelist_ice_cfg namelist_cmoc_cfg namelist_ref namelist_top_ref namelist_ice_ref namelist_cmoc_ref"

# for f in $nemo_restart_files; do
#     rm -f rs_${f}
#     if [ -e ${f} ]; then  #Might want to rethink this. Only needed because some configs don't have all of the above. If we ditch the rs_ prefix we can specify the file list in directory packing
#         if [ -L ${f} ]; then  #Needed because when SAS is used the log files are symlinks
#             cp -f ${f} rs_${f}
#         else
#             mv ${f} rs_${f}
#         fi
#     fi
# done

# Clean old restarts
rm -rf OLDRS OLDTS

# Extract new restarts from incoming directory
cp -Lr AGCMRS_IN/OLDRS OLDRS || cp -Lr AGCMRS_IN/agcmrs_OLDRS OLDRS # agcmrs_OLDRS is with older restarts
cp -Lr AGCMRS_IN/OLDTS OLDTS || cp -Lr AGCMRS_IN/agcmrs_OLDTS OLDTS # agcmrs_OLDTS is with older restarts

# update counters
update_agcm_counters start_date=${inner_loop_start_YYYY}-${inner_loop_start_MM}-${inner_loop_start_DD} stop_date=${inner_loop_stop_YYYY}-${inner_loop_stop_MM}-${inner_loop_stop_DD} agcm_timestep=900 namelist_file=modl.dat


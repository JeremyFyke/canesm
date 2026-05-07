# Clean the working directory of any existing restart files
rm -rf cpl_restart.nc

# Unpack restart files from restart bundled directories:
cp -Lr CPLRS_IN/cpl_restart.nc cpl_restart.nc || cp -Lr CPLRS_IN/cplrs_cpl_restart.nc cpl_restart.nc
cp -Lr CPLRS_IN/cpl_ocn_grid.nc cpl_ocn_grid.nc || cp -Lr CPLRS_IN/cplrs_ocn_grid.nc cpl_ocn_grid.nc
cp -Lr CPLRS_IN/cpl_atm_grid.nc cpl_atm_grid.nc || cp -Lr CPLRS_IN/cplrs_atm_grid.nc cpl_atm_grid.nc

# Update namelist counters
update_coupler_counters start_date=${inner_loop_start_YYYY}-${inner_loop_start_MM}-${inner_loop_start_DD} stop_date=${inner_loop_stop_YYYY}-${inner_loop_stop_MM}-${inner_loop_stop_DD} runid=$runid namelist_file=nl_coupler_par


# Deal with creating a new restart
# most of this is useless renaming to follow existing conventions.
rm -f cplrs_cpl_restart.nc
mv cpl_restart_out.nc cplrs_cpl_restart.nc

mv cpl_history.nc cplrs_history.nc

mv cpl_history_riv.nc cplrs_history_riv.nc || :           #will not exist in AMIP-SAS case
mv cpl_river_restart_out.nc cplrs_river_restart.nc || :   #will not exist in AMIP-SAS case
mv cpl_river_parameters.nc cplrs_river_parameters.nc || : #will not exist in AMIP-SAS case

cp -f cpl_atm_grid.nc cplrs_atm_grid.nc || :
cp -f cpl_ocn_grid.nc cplrs_ocn_grid.nc || :

mv ${CanCPL_EXEC} cplrs_${CanCPL_EXEC}
mv nl_coupler_par cplrs_nl_coupler_par
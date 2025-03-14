# Deal with creating a new restart
# most of this is useless renaming to follow existing conventions.
rm -f cplrs_cpl_restart.nc
mv cpl_restart_out.nc cplrs_cpl_restart.nc

if [ -f cpl_history.nc ]; then # need better way to handle these missing files, so we don't have silent failures. Can we replace these by just naming them in configs??
    mv cpl_history.nc cplrs_cplhist.nc  # not guaranteed to exist yet. update when land mask MR is merged
fi
if [ -f cpl_history_riv.nc ]; then
    mv cpl_history_riv.nc cplrs_cplhist_riv.nc
fi
if [ -f cpl_river_restart_out.nc ]; then
    mv cpl_river_restart_out.nc cplrs_river_restart.nc
fi 
if [ -f cpl_river_parameters.nc ]; then
    mv cpl_river_parameters.nc cplrs_river_parameters.nc
fi 

cp -f cpl_atm_grid.nc cplrs_atm_grid.nc || :
cp -f cpl_ocn_grid.nc cplrs_ocn_grid.nc || :

mv ${CanCPL_EXEC} cplrs_${CanCPL_EXEC}
mv nl_coupler_par cplrs_nl_coupler_par
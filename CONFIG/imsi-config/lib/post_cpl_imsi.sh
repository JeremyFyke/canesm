# Deal with creating a new restart
# most of this is useless renaming to follow existing conventions.
rm -f cpl_restart.nc
mv cpl_restart_out.nc cpl_restart.nc

rm -f cpl_river_restart.nc
mv cpl_river_restart_out.nc cpl_river_restart.nc || :   #will not exist in AMIP
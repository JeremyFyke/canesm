# Deal with creating a new restart
rm -f cpl_restart.nc
mv cpl_restart_out.nc cpl_restart.nc

rm -f cpl_river_restart.nc
mv cpl_river_restart_out.nc cpl_river_restart.nc || :   #will not exist in AMIP

cp ${WRK_DIR}/config/netcdf_conv/experiments_table/experiments.txt experiments_cpl.txt || touch experiments_cpl.txt

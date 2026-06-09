# Deal with creating a new restart
rm -f cpl_restart.nc
mv cpl_restart_out.nc cpl_restart.nc

# copy table for restart bundle
cp ${WRK_DIR}/config/netcdf_conv/experiments_table/experiments.txt experiments_cpl.txt || touch experiments_cpl.txt

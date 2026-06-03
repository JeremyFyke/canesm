#move the init file to tiled_nemors only if they exist 
mkdir -p tiled_nemors
find . -maxdepth 1 -type f -name 'output.init*_[0-9][0-9][0-9][0-9].nc' -exec mv -t tiled_nemors -- {} + 

cp ${WRK_DIR}/config/netcdf_conv/experiments_table/experiments.txt experiments_nemo.txt || touch experiments_nemo.txt

#!/bin/bash
#########################################################
# Perform post simulation operations on CanNEMO files
#########################################################

#move the init file to tiled_nemors only if they exist
csf_mv_files_to_dir "output.init*_[0-9][0-9][0-9][0-9].nc" "tiled_nemors" "verify"

cp ${WRK_DIR}/config/netcdf_conv/experiments_table/experiments.txt experiments_nemo.txt || touch experiments_nemo.txt

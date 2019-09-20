#!/bin/bash

#dry run

rsync -an --delete -v -z -SH --progress --stats --exclude "Makefile" --exclude "NETCDF/*" --exclude "objectFiles/*" --exclude "*.mod" --exclude "outputFiles/*" -e ssh lxlp16.cccma.ec.gc.ca:~/CLASSCTEM_netcdf/ /home/raa/CLASSCTEM_netcdf/

rsync -an --delete -v -z -SH --progress --stats --exclude "configurationFiles/*.txt" --exclude "temp_dir/*" --exclude "*.sh" --exclude "t63_files_permuted_for_netcdf_io/*" --exclude "plots/*" --exclude "outputFiles/*" -e ssh lxlp16.cccma.ec.gc.ca:~/CLASSCTEM_netcdf_runs/ /home/raa/CLASSCTEM_netcdf_runs/

read -p "Press [Enter] key to start transfer if this looks good"

# real run
rsync -a --delete -v -z -SH --progress --stats --exclude "Makefile" --exclude "NETCDF/*" --exclude "objectFiles/*" --exclude "*.mod" --exclude "outputFiles/*" -e ssh lxlp16.cccma.ec.gc.ca:~/CLASSCTEM_netcdf/ /home/raa/CLASSCTEM_netcdf/

rsync -a --delete -v -z -SH --progress --stats --exclude "configurationFiles/*.txt" --exclude "temp_dir/*" --exclude "*.sh" --exclude "t63_files_permuted_for_netcdf_io/*" --exclude "plots/*" --exclude "outputFiles/*" -e ssh lxlp16.cccma.ec.gc.ca:~/CLASSCTEM_netcdf_runs/ /home/raa/CLASSCTEM_netcdf_runs/



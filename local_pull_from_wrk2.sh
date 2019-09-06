#!/bin/bash

#dry run

rsync -an --delete -v -z -SH --progress --stats --exclude "*.o" --exclude "*.mod" --exclude "outputFiles/*" -e ssh /home/raa/CLASSCTEM_netcdf/src/ lxlp04.cccma.ec.gc.ca:~/CLASSCTEM_netcdf/src/

rsync -an --delete -v -z -SH --progress --stats --exclude "*.o" --exclude "*.mod" --exclude "outputFiles/*" -e ssh /home/raa/CLASSCTEM_netcdf/src/ lxlp04.cccma.ec.gc.ca:~/CLASSCTEM_netcdf/documentation/

read -p "Press [Enter] key to start transfer if this looks good"

# real run
rsync -a --delete -v -z -SH --progress --stats --exclude "*.o" --exclude "*.mod" --exclude "outputFiles/*" -e ssh /home/raa/CLASSCTEM_netcdf/src/ lxlp04.cccma.ec.gc.ca:~/CLASSCTEM_netcdf/src/

rsync -a --delete -v -z -SH --progress --stats --exclude "*.o" --exclude "*.mod" --exclude "outputFiles/*" -e ssh /home/raa/CLASSCTEM_netcdf/src/ lxlp04.cccma.ec.gc.ca:~/CLASSCTEM_netcdf/documentation/

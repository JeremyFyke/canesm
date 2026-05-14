#!/bin/bash

# Rename restarts to stick to old convention 
# The list could come from a variable, but better, the useless renaming could be 
# avoided altogether with a minial refactor. RS files should ideally contain a counter in the name to be unique.
# For all other files, the fact that they are in the restart tells you there are "agcmrs" files. Renaming is not needed
# or beneficial in any obvious way other than that it was arbitrarily done for NEMO once years ago.

rm -f  OLDRS
mv NEWRS OLDRS
rm -f OLDTS
mv NEWTS OLDTS

# copy table for restart bundle
cp ${WRK_DIR}/config/netcdf_conv/experiments_table/experiments.txt experiments_agcm.txt || touch experiments_agcm.txt


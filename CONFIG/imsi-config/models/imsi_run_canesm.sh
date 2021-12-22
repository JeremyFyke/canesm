#!/bin/bash
#
# This is a simple shell sequencer designed to run CanESM in one year chunks.
# It assumes the input of certain variables. Typically these comes from
# files created by imsi, but they could come from elsewhere.
#
# The sequencer does as follows
#   1. Check expected variables exist (typical incoming from `computational_environment` and `shell_parameters`)
#   2. Copy in the contents of ${WRK_DIR}/run
#   3. Copy in required forcing files for ${CURRENT_YEAR}
#   4. If ${CURRENT_YEAR} > ${START_YEAR}, copy in restarts from ${OUTPUT}/${LAST_YEAR}
#   5. Set namelist counters based on ${CURRENT_YEAR}
#   6. Run CanESM
#   7. Copy outputs to ${OUTPUT}/${CURRENT_YEAR}
#   8. If ${CURRENT_YEAR} < ${STOP_YEAR}, set RESUMBIT=TRUE


# Check required variables are defined
# there should be a function defined to just do this on a list of vars!
[[ ! -d "${CANESM_SRC_ROOT}" ]]     && ( echo "Required code CANESM_SRC_ROOT does not exist" ; exit 1 )
[[ -z "${OUTPUT_DIR}" ]]            && ( echo "OUTPUT_DIR must be defined" ; exit 1 )
[[ -z "${WRK_DIR}" ]]               && ( echo "WRK_DIR must be defined"; exit 1 )
[[ -z "${CanAM_EXEC}" ]]            && ( echo "CanAM_EXEC must be defined"; exit 1 )
[[ -z "${CanCPL_EXEC}" ]]            && ( echo "CanAM_CPL must be defined"; exit 1 )


# Time state
source ${WRK_DIR}/config/.simulation.time.state

# Get useful CanESM shell functions. Is it still worth constructing an external environment file?
source $CANESM_SRC_ROOT/CCCma_tools/tools/CanESM_shell_functions.sh
export PATH=$PATH:${CANESM_SRC_ROOT}/CCCma_tools/scripts/subproc/:${CANESM_SRC_ROOT}/CCCma_tools/scripts/comm

config_dir="${WRK_DIR}/config"

# GET required files and data

# Generic / static inputs
cp -rp ${WRK_DIR}/run/* .

# Dynamic inputs
export year=${CURRENT_YEAR}
source ${WRK_DIR}/config/input_files

# Get new restarts if we are not in the first year
if [ "$CURRENT_YEAR" -gt "$START_YEAR" ]; then
    LAST_YEAR=$(( CURRENT_YEAR -1 )) 

   cp -rp ${OUTPUT_DIR}/${LAST_YEAR}/cpl_restart_out.nc ./cpl_restart.nc
   cp -rp ${OUTPUT_DIR}/${LAST_YEAR}/NEWRS ./OLDRS
   cp -rp ${OUTPUT_DIR}/${LAST_YEAR}/NEWTS ./OLDTS
   
   # Ocean restart files
   # Do we really need this much code just to get some restarts?
   cn_ocerst_in='restart'
   cn_ocerst_out='restart'
   rm -f ${cn_ocerst_in}*
   found_rs=`(ls -1 ${OUTPUT_DIR}/${LAST_YEAR}/*_${cn_ocerst_out}_[0-9][0-9][0-9][0-9].nc || : ) 2>/dev/null`
   for rsfile in $found_rs; do
       sfx=`echo $rsfile|sed 's/^.*\(_[0-9][0-9][0-9][0-9].nc\).*$/\1/'`
       #[ "x$sfx" = "x$rsfile" ] && sfx=`echo $rsfile|sed 's/^.*\(\.nc\).*$/\1/'`
       cp -rp $rsfile ./${cn_ocerst_in}$sfx
   done

   # Ice restart files
   cn_icerst_out='restart_ice'
   cn_icerst_in='restart_ice_in'
   rm -f ${cn_icerst_in}*
   found_rs=`(ls -1 ${OUTPUT_DIR}/${LAST_YEAR}/*_${cn_icerst_out}_[0-9][0-9][0-9][0-9].nc || : ) 2>/dev/null`
   for rsfile in $found_rs; do
       sfx=`echo $rsfile|sed 's/^.*\(_[0-9][0-9][0-9][0-9].nc\).*$/\1/'`
       cp -rp $rsfile ./${cn_icerst_in}$sfx
   done

   # trc restart files
   cn_trcrst_out='restart_trc'
   cn_trcrst_in='restart_trc_in'
   rm -f ${cn_trcrst_in}*
   found_rs=`(ls -1 ${OUTPUT_DIR}/${LAST_YEAR}/*_${cn_trcrst_out}_[0-9][0-9][0-9][0-9].nc || : ) 2>/dev/null`
   for rsfile in $found_rs; do
       sfx=`echo $rsfile|sed 's/^.*\(_[0-9][0-9][0-9][0-9].nc\).*$/\1/'`
       cp -rp $rsfile ./${cn_trcrst_in}$sfx
   done
fi

# update counters
# Consider re-implementing as an imsi utility
update_agcm_counters start_date=${CURRENT_YEAR}-01-01 stop_date=${CURRENT_YEAR}-12-31 agcm_timestep=900 namelist_file=modl.dat
update_coupler_counters start_date=${CURRENT_YEAR}-01-01 stop_date=${CURRENT_YEAR}-12-31 runid=$RUNID namelist_file=nl_coupler_par
#if [[ $CONFIG == "ESM" ]]; then
    update_nemo_counters start_date=${CURRENT_YEAR}-01-01 stop_date=${CURRENT_YEAR}-12-31 nemo_timestep=3600 namelist_file=namelist
#fi

# Run the model
# Create output files
for i in $(seq -f "%05g" 0 33)
do
  touch oe$i
done

# This should rather be constructed programatically from imsi input.
#chmod +x gcmcpl_script
#PMI_NO_FORK=1 aprun -n 16 -N 16 -S 8 -d 2 -j 1 -cc numa_node env OMP_NUM_THREADS=2 ./gcmcpl_script  : -n 17 -N 17 -S 9 -d 2 -j 1 -cc numa_node env OMP_NUM_THREADS=2 ./gcmcpl_script  : -n 160 -N 40 -d 1 -cc none ./nemo.exe

# First, weak attempt at programatic construction. More like just a copy from machine_config, but can be improved.
# To improve it, programatically fill in things like size of each component.
chmod +x imsi-model-run.sh
source imsi-model-run.sh

# check things completed as expected and resubmit for the next chunk if necessary
time_step=$(cat time.step)
nemo_end_step=`get_namelist_var nn_itend namelist`

if (( ${time_step} == ${nemo_end_step} )) ; then
   
    # copy the output files back
    export OUTPUT_DIR=${OUTPUT_DIR}/${CURRENT_YEAR}
    mkdir -p ${OUTPUT_DIR}
    cp -rp * ${OUTPUT_DIR}

    # Increment CURRENT_YEAR. If <= $STOP_YEAR, resubmit
    NEXT_YEAR=$(( $CURRENT_YEAR + 1 ))
    
    if (( $NEXT_YEAR <= $END_YEAR )) ; then
        # update current year
        sed -i "s/CURRENT_YEAR=.*/CURRENT_YEAR=${NEXT_YEAR}/" ${WRK_DIR}/config/.simulation.time.state

        # Set launch state for next year
        sed -i "s/IMSI_RESUBMIT=.*/IMSI_RESUBMIT=TRUE/" ${WRK_DIR}/config/.simulation.time.state      
    else
        sed -i "s/IMSI_RESUBMIT=.*/IMSI_RESUBMIT=FALSE/" ${WRK_DIR}/config/.simulation.time.state
    fi

else
    bail "IT LOOKS LIKE THE MODEL CRASHED AND DIDN'T PROPERLY COMPLETE! Check the output files in $OUTPUT_DIR"
    
fi



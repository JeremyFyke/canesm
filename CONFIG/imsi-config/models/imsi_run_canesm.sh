#!/bin/bash
#
# This is a simple shell sequencer designed to run CanESM in one year chunks.
# It assumes the input of certain variables. Typically these comes from
# files created by imsi, but they could come from elsewhere.
#
#
# TODO:
#   - Restart files should be accessed not copied. This requires an input file definition change in imsi model/exp
#   - The resubmission from the compute node does not work on all machines, e.g. niagara. Might need an ssh step. Annoyingly.
#   - NEMO should have consistent conventions for the restart naming. Decide whether to change the names or keep the same same and apply across all.
#   - NEMO restarts should be able to handle tiled and rebuilt restarts. Should move away from tar archives.
#   - It is inconsistent that input files are deleted in rebuild_nemo. This means if diagnostics are re-run, they will fail as input files are missing.

set -x

# Check required variables are defined
# there should be a function defined to just do this on a list of vars!
[[ ! -d "${CANESM_SRC_ROOT}" ]]     && ( echo "Required code CANESM_SRC_ROOT does not exist" ; exit 1 )
[[ -z "${OUTPUT_DIR}" ]]            && ( echo "OUTPUT_DIR must be defined" ; exit 1 )
[[ -z "${WRK_DIR}" ]]               && ( echo "WRK_DIR must be defined"; exit 1 )
[[ -z "${CanAM_EXEC}" ]]            && ( echo "CanAM_EXEC must be defined"; exit 1 )
[[ -z "${CanCPL_EXEC}" ]]            && ( echo "CanAM_CPL must be defined"; exit 1 )


# Get useful CanESM shell functions. Is it still worth constructing an external environment file?
# Could be defined in configs if we can figure out internal references.
source $CANESM_SRC_ROOT/CCCma_tools/tools/CanESM_shell_functions.sh
export PATH=$PATH:${CANESM_SRC_ROOT}/CCCma_tools/scripts/subproc/:${CANESM_SRC_ROOT}/CCCma_tools/scripts/comm

# Get inputs
export year=$CURRENT_YEAR # should not be necessary - make consistent use of time info everywhere!!!!
source ${WRK_DIR}/config/imsi_get_input_files.sh

# Get new restarts if we are not in the first year
# This is kind of stupid. The default CanESM5 way of just accessing files for the previous year makes more
# sense. We should return to that. However, the rs would still need "renaming". This could also be solved
# but requires looking at how the model outputs rs names.
if [ "$CURRENT_YEAR" -gt "$START_YEAR" ]; then
    echo "Beyond first year, getting new restarts"
    LAST_YEAR=$(( CURRENT_YEAR -1 )) 

    rm -rf *restart*.nc
    rm -rf cpl_restart.nc
    rm -rf OLDRS OLDTS

   cp -rp ${OUTPUT_DIR}/${LAST_YEAR}/*cplrs*/cpl_restart_out.nc ./cpl_restart.nc
   cp -rp ${OUTPUT_DIR}/${LAST_YEAR}/*agcmrs*/OLDRS ./OLDRS
   cp -rp ${OUTPUT_DIR}/${LAST_YEAR}/*agcmrs*/OLDTS ./OLDTS
   
   # Ocean restart files
   # Do we really need this much code just to get some restarts?
   # In part needed only due to the choice to make cn_ocerst_in different from cn_ocerst_out for the physical model.
   cn_ocerst_in='restart'
   cn_ocerst_out='restart'
   rm -f ${cn_ocerst_in}*
   found_rs=`(ls -1 ${OUTPUT_DIR}/${LAST_YEAR}/*nemors*/*_${cn_ocerst_out}_[0-9][0-9][0-9][0-9].nc || : ) 2>/dev/null`
   [[ -z "$found_rs" ]] && found_rs=`(ls -1 ${OUTPUT_DIR}/${LAST_YEAR}/*nemors*/*_${cn_ocerst_out}.nc || : ) 2>/dev/null`
   [[ -z "${found_rs}" ]]            && ( echo "Could not find valid ocean restart files"; exit 1 )

   for rsfile in $found_rs; do
       sfx=`echo $rsfile|sed 's/^.*\(_[0-9][0-9][0-9][0-9].nc\).*$/\1/'`
       #[ "x$sfx" = "x$rsfile" ] && sfx=`echo $rsfile|sed 's/^.*\(\.nc\).*$/\1/'`
       cp -rp $rsfile ./${cn_ocerst_in}$sfx
   done

   # Ice restart files
   cn_icerst_out='restart_ice'
   cn_icerst_in='restart_ice_in'
   rm -f ${cn_icerst_in}*
   found_rs=`(ls -1 ${OUTPUT_DIR}/${LAST_YEAR}/*nemors*/*_${cn_icerst_out}_[0-9][0-9][0-9][0-9].nc || : ) 2>/dev/null`
   [[ -z "$found_rs" ]] && found_rs=`(ls -1 ${OUTPUT_DIR}/${LAST_YEAR}/*nemors*/*_${cn_icerst_out}.nc || : ) 2>/dev/null`
   [[ -z "${found_rs}" ]]            && ( echo "Could not find valid ice restart files"; exit 1 )
   for rsfile in $found_rs; do
       sfx=`echo $rsfile|sed 's/^.*\(_[0-9][0-9][0-9][0-9].nc\).*$/\1/'`
       cp -rp $rsfile ./${cn_icerst_in}$sfx
   done

   # trc restart files
   cn_trcrst_out='restart_trc'
   cn_trcrst_in='restart_trc_in'
   rm -f ${cn_trcrst_in}*
   found_rs=`(ls -1 ${OUTPUT_DIR}/${LAST_YEAR}/*nemors*/*_${cn_trcrst_out}_[0-9][0-9][0-9][0-9].nc || : ) 2>/dev/null`
   [[ -z "$found_rs" ]] && found_rs=`(ls -1 ${OUTPUT_DIR}/${LAST_YEAR}/*nemors*/*_${cn_trcrst_out}.nc || : ) 2>/dev/null`
   [[ -z "${found_rs}" ]]            && ( echo "Could not find valid ocean bgc restart files"; exit 1 )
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
  chmod a+r oe$i
done

# First, weak attempt at programatic construction. More like just a copy from machine_config, but can be improved.
# To improve it, programatically fill in things like size of each component.
source  ${WRK_DIR}/config/imsi-model-run.sh
echo "Finished run for ${CURRENT_YEAR}"

# check things completed as expected and resubmit for the next chunk if necessary
time_step=$(cat time.step)
nemo_end_step=`get_namelist_var nn_itend namelist`

# This is the CCCma output naming convention (suboptimal)
run_prefix="mc_${RUNID}_"
mon=01
mon_rs=12
tail_suffix="_"

  # model/restart names
  model=$( printf "%s%04d_m%02d%s" $run_prefix $CURRENT_YEAR $mon $tail_suffix )
  model_rs=$( printf "%s%04d_m%02d%s" $run_prefix $CURRENT_YEAR $mon_rs $tail_suffix )
  echo model=$model
  echo model_rs=$model_rs

if (( ${time_step} == ${nemo_end_step} )) ; then

    # Move the AGCM RS names around. Should make this (or rather lack of it) more consistent across components.
    # A reasonable restart name would have kfinal in it, making this uncessary.
     release  OLDRS
     mv NEWRS OLDRS
     release  OLDTS
     mv NEWTS OLDTS
     
    # copy the output files back
    source ${WRK_DIR}/config/imsi_directory_packing.sh

    DATAPATH_LOCAL=${OUTPUT_DIR}/datapath.db
    [ -s "$DATAPATH_LOCAL" ] || ( mkdir -p ${OUTPUT_DIR} ; DATAPATH_DB=${DATAPATH_LOCAL} fdb empty )
    export DATAPATH_DB=${DATAPATH_LOCAL}:$DATAPATH_DB

    mkdir -p ${OUTPUT_DIR}/${CURRENT_YEAR}
    export RUNPATH=${OUTPUT_DIR}/${CURRENT_YEAR}
    source ${WRK_DIR}/config/imsi_save_output_files.sh

    # Increment CURRENT_YEAR. If <= $STOP_YEAR, resubmit
    NEXT_YEAR=$(( $CURRENT_YEAR + 1 ))
    
    if (( $NEXT_YEAR <= $END_YEAR )) ; then
        # update current year
        sed -i "s/CURRENT_YEAR=.*/CURRENT_YEAR=${NEXT_YEAR}/" ${WRK_DIR}/config/.simulation.time.state

        # Set launch state for next year
        sed -i "s/IMSI_RESUBMIT=.*/IMSI_RESUBMIT=TRUE/" ${WRK_DIR}/config/.simulation.time.state      
        echo "Resubmit for ${NEXT_YEAR}"
    else
        sed -i "s/IMSI_RESUBMIT=.*/IMSI_RESUBMIT=FALSE/" ${WRK_DIR}/config/.simulation.time.state
        echo "Run complete in ${CURRENT_YEAR}"
    fi

else
    bail "IT LOOKS LIKE THE MODEL CRASHED AND DIDN'T PROPERLY COMPLETE! Check the output files in $OUTPUT_DIR"
    
fi



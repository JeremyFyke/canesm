#!/bin/bash
#########################################################
# Perform post simulation operations on CanAM-GEM files
#########################################################

#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# Make sure we have the expected inputs
#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# is_defined $inner_loop_start_date     || { >&2 echo "inner_loop_start_date must be defined!"; exit 1; }
# is_defined $inner_loop_stop_date      || { >&2 echo "inner_loop_stop_date must be defined!"; exit 1; }

#~~~~~~~~~~~~~~~~~
# Set environment
#~~~~~~~~~~~~~~~~~
unset CCARD_ARGS # this needs to be cleared to avoid messing with other RPN tools
export chunk_start_date=${inner_loop_start_YYYY}-${inner_loop_start_MM}-${inner_loop_start_DD} # used by gem_bundle_restart.sh
export chunk_stop_date=${inner_loop_stop_YYYY}-${inner_loop_stop_MM}-${inner_loop_stop_DD}     # used by gem_bundle_restart.sh
export gemdyn_rstrt_bundle=GEMDYN_RESTART.fst
export gemdyn_rstrt_inp_prefix_list=dm
export gemphys_rstrt_bundle=GEMPHYS_RESTART.fst
export gemphys_rstrt_inp_prefix=rs
export agcm_restart_identifier=agcmrs

#~~~~~~~~~~~~~~~~~~~~~~~
# Prep GEM restart files
#~~~~~~~~~~~~~~~~~~~~~~~
source $CANESM_SRC_ROOT/CanAM/scripts/gem_bundle_restart.sh

#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# Bundle the AGCM restart and save it
#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
agcm_restart_files="${gemphys_rstrt_bundle} ${gemdyn_rstrt_bundle}"
rm -rf ${model_rs}${agcm_restart_identifier}
mkdir ${model_rs}${agcm_restart_identifier}
for f in $agcm_restart_files; do
    mv ${f} ${model_rs}${agcm_restart_identifier}/
done
save ${model_rs}${agcm_restart_identifier} ${model_rs}${agcm_restart_identifier}

#~~~~~~~~~~~~~~~~~~~
# Save output files
#~~~~~~~~~~~~~~~~~~~
source $CANESM_SRC_ROOT/CanAM/scripts/gem_save_output.sh

#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# Additional files to be picked up by imsi_directory_packing
#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
agcm_restart_files="${CanAM_EXEC}"  #TODO: is there anything else we want saved?

for f in $agcm_restart_files; do
    rm -f agcmrs_${f}
    mv ${f} agcmrs_${f}
done


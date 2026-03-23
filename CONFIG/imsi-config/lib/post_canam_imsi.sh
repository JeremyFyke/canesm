#!/bin/bash
#########################################################
# Perform post simulation operations on CanAM-GEM files
#########################################################

#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# Make sure we have the expected inputs
#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
is_defined $job_start_date     || { >&2 echo "job_start_date must be defined!"; exit 1; }
is_defined $job_stop_date      || { >&2 echo "job_stop_date must be defined!"; exit 1; }

#~~~~~~~~~~~~~~~~~
# Set environment
#~~~~~~~~~~~~~~~~~
unset CCARD_ARGS # this needs to be cleared to avoid messing with other RPN tools
export gemdyn_rstrt_bundle=GEMDYN_RESTART.fst
export gemphys_rstrt_bundle=GEMPHYS_RESTART.fst
export agcm_restart_identifier=agcmrs

#~~~~~~~~~~~~~~~~~~~~~~~
# Prep GEM restart files
#~~~~~~~~~~~~~~~~~~~~~~~
# vars used by gem_bundle_restart.sh
export chunk_start_date=$(echo ${job_start_date} | cut -c1-10)
export chunk_stop_date=$(echo ${job_stop_date} | cut -c1-10)
export gemdyn_rstrt_inp_prefix_list=dm
export gemphys_rstrt_inp_prefix=rs

# We need to fetch the timestep!
namelist_file=${prep_config_dir}/model_settings.nml
delt=$(get_namelist_var Step_dt ${namelist_file}); export delt

source $CANESM_SRC_ROOT/CanAM/scripts/gem_bundle_restart.sh

#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# Bundle the AGCM restart and save it
#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
agcm_restart_files="${gemphys_rstrt_bundle} ${gemdyn_rstrt_bundle}"
rm -rf AGCMRS
mkdir AGCMRS
for f in $agcm_restart_files; do
    mv ${f} AGCMRS
done
# save ${model_rs}agcmrs ${model_rs}agcmrs

#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# Additional files to be picked up by imsi_directory_packing
#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
agcm_restart_files="${CanAM_EXEC}"  #TODO: is there anything else we want saved?

for f in $agcm_restart_files; do
    rm -f agcmrs_${f}
    cp -p ${WRK_DIR}/bin/${f} agcmrs_${f}
done

#~~~~~~~~~~~~~~~~~~~
# Save output files
#~~~~~~~~~~~~~~~~~~~
# source $CANESM_SRC_ROOT/CanAM/scripts/gem_save_output.sh
# Tracers info file
#   Note: this file is constant throughout the simulation so we only need one
tracers_info_file=$(find ${gem_output_dir}/cfg_0000 -name "TRACERS_INFO" | head -n 1)
mv $tracers_info_file .

#Save a copy of the output setting file, for use in post-processing script(s)
cp ${prep_config_dir}/output_settings ./

# Raw Gem Output 
mkdir GEM_OUTPUT
mv ${gem_output_dir}/cfg_0000/laststep_* GEM_OUTPUT

#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# Additional files to be picked up by imsi_directory_packing
#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
agcm_restart_files="${CanAM_EXEC}"  #TODO: is there anything else we want saved?

# for f in $agcm_restart_files; do  #need to check what happens at beginning--is agcmrs_maingemdm pulled from the restart bundle??
#     rm -f agcmrs_${f}
#     mv ${f} agcmrs_${f}
# done

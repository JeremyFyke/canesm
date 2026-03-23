#~~~~~~~~~~~~~~~~~~~~~~~~~
# imsi prelude for CanAMg
#~~~~~~~~~~~~~~~~~~~~~~~~~

#~~~~~~~~~~~~~~~~~~~~~~
# Setup File Structure
mkdir -p ${prep_config_dir}
phys_forcing_dir=${prep_config_dir}/MODEL_INPUT
phys_sst_input_dir=${prep_config_dir}/MODEL_INREP
mkdir -p ${phys_forcing_dir}
mkdir -p ${phys_sst_input_dir}
CANAM_SRC_ROOT=${CANESM_SRC_ROOT}/CanAM

#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# Move config files into GEM's assumed directory structure
#   TODO: could do this better (looping/getting a list from the config)
export config_namelist=${prep_config_dir}/model_settings.nml
config_output_settings=${prep_config_dir}/output_settings
config_phys_inp_table=${prep_config_dir}/physics_input_table
cat gem_settings.nml >> model_settings.nml
cat canam_settings >> model_settings.nml
cat classic_settings >> model_settings.nml
[[ -e $config_namelist ]] || mv model_settings.nml $config_namelist

# if using full_cmorization, then get the correct output_settings file
if [[ ${full_cmorization} == "on" ]]; then
    specific_output_settings_file=output_settings_full_cmorize
else 
    specific_output_settings_file=output_settings_monthly
fi

# if the output settings file has a suffix, remove it and set to expected name
if [[ -e $specific_output_settings_file ]]; then
    mv $specific_output_settings_file output_settings
fi

[[ -e $config_output_settings ]] || mv output_settings $config_output_settings
[[ -e $config_phys_inp_table ]]  || mv physics_input_table $config_phys_inp_table

#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# Get config info from namelists
#   TODO: assess if we can do this some other way
em_aerosol_scn_mode=$( get_namelist_var em_aerosol_scn_mode $config_namelist )
conc_ozone_scn_mode=$( get_namelist_var conc_ozone_scn_mode $config_namelist )
vtau_scn_mode=$( get_namelist_var vtau_scn_mode $config_namelist )
agcm_classic=$( get_namelist_var agcm_classic $config_namelist )
lndcvrmod=$( get_namelist_var lndcvrmod $config_namelist )
issp=$( get_namelist_var issp $config_namelist )
if [[ "${agcm_classic}" == ".true." ]]; then
    Ncycle_on=$( get_namelist_var Ncycle_on $config_namelist )
else
    Ncycle_on=.false.
fi

#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# Determine if initialization chunk or not
phys_from_rest=.false.
if [[ $agcm_from_initialization == "on" ]] && [[ $job_start_date == $run_start_date ]]; then
    phys_from_rest=.true.
fi

#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# Process inputs for GEM to pick up
source ${CANAM_SRC_ROOT}/scripts/imsi/gem_prep_physics_forcings.sh

#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# Store GEM's GEOPHY file in the expected location
# TODO: Assess what can be linked here
geophy_target=$prep_config_dir/GEOPHY/Gem_geophy.fst
analysis_target=${prep_config_dir}/ANALYSIS
climato_target=${prep_config_dir}/CLIMATO
mkdir -p $(dirname $geophy_target)
mkdir -p $(dirname $analysis_target)
cp -L geophy_inputs $geophy_target
mv $(pwd)/analysis.fst $analysis_target
ln -s $phys_forcing_dir/canam_gem_clim_forcings.fst $climato_target

# The next 5 lines are work-around against the earlier creation of "input_agcm_restart" in the
# "get_imsi_input_file.sh" script.
if [ -e input_agcm_restart ] ; then
  rm -rf input_agcm_restart
fi
padded_restart_MM=$(printf "%02d" ${job_restart_month})
access input_agcm_restart mc_${runid}_${job_restart_year}_m${padded_restart_MM}_agcmrs na nocp=off
source ${CANAM_SRC_ROOT}/scripts/imsi/gem_prep_restart.sh

#~~~~~~~~~~~~~~~~~
# Set date-time information in the model input namelist
update_gem_counters start_date=$(echo ${job_start_date} | cut -c1-10) \
                    stop_date=$(echo ${job_stop_date} | cut -c1-10) \
                    namelist_file=$config_namelist \
                    output_settings_file=$config_output_settings \
                    phys_from_rest_switch=$phys_from_rest 

# make sure we have the right MPI config
# NOTE: it would _likely_ be better to have this validated at the config step but that requires model
#   specific validators
_local_gem_mpi_tasks=$(( GEM_NPEX * GEM_NPEY * GEM_NGRIDS ))
if (( CanAM_MPIPROCS != _local_gem_mpi_tasks )); then
    >&2 echo "Invalid configuration: update CanAM's mpiprocs for the selected model"
    exit 1
fi

#~~~~~~~~~~~~~~~~~~~~~~~~~
# imsi prelude for CanAMg
#~~~~~~~~~~~~~~~~~~~~~~~~~

#~~~~~~~~~~~~~~~~~~~~~~
# Setup File Structure
gem_input_dir=${tmp_rundir}/input
gem_output_dir=${tmp_rundir}/output
gem_config_dir=${tmp_workspace}/cfg_0000
phys_forcing_dir=$gem_input_dir/cfg_0000/MODEL_INPUT
mkdir -p ${gem_output_dir}/cfg_0000
mkdir -p ${gem_input_dir}/cfg_0000
mkdir -p ${gem_config_dir}
mkdir -p ${phys_forcing_dir}
CANAM_SRC_ROOT=${CANESM_SRC_ROOT}/CanAM

#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# Move config files into GEM's assumed directory structure
#   TODO: could do this better (looping/getting a list from the config)
config_output_settings=${gem_config_dir}/output_settings
config_phys_inp_table=${gem_input_dir}/cfg_0000/physics_input_table
export config_namelist=${gem_config_dir}/model_settings.nml
cat gem_settings.nml >> model_settings.nml
cat canam_settings >> model_settings.nml
cat classic_settings >> model_settings.nml
[[ -e $config_namelist ]] || mv model_settings.nml $config_namelist

# Select the rigth output_settings file to use based on the ${agcm_output_level}
[[ -z "$agcm_output_level" ]] && { >&2 echo "agcm_output_level must be defined!"; exit 1; }
specific_output_settings_file="output_settings_level"${agcm_output_level}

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
em_aerosol_bc_scn_mode=$( get_namelist_var em_aerosol_bc_scn_mode $config_namelist )
em_aerosol_oc_scn_mode=$( get_namelist_var em_aerosol_oc_scn_mode $config_namelist )
em_aerosol_sulf_scn_mode=$( get_namelist_var em_aerosol_sulf_scn_mode $config_namelist )
em_co2_scn_mode=$( get_namelist_var em_co2_scn_mode $config_namelist )
conc_ozone_scn_mode=$( get_namelist_var conc_ozone_scn_mode $config_namelist )
vtau_scn_mode=$( get_namelist_var vtau_scn_mode $config_namelist )
em_co2_scn_mode=$( get_namelist_var em_co2_scn_mode $config_namelist )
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
if [[ $agcm_from_initialization == "on" ]] && [[ $inner_loop_start_date == $run_start_date ]]; then
    phys_from_rest=.true.
fi

#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# Process inputs for GEM to pick up
source ${CANAM_SRC_ROOT}/scripts/imsi/gem_prep_physics_forcings.sh

#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# Store GEM's GEOPHY file in the expected location
# TODO: Assess what can be linked here
geophy_target=$gem_input_dir/cfg_0000/GEOPHY/Gem_geophy.fst
analysis_target=${gem_input_dir}/cfg_0000/ANALYSIS
climato_target=${gem_input_dir}/cfg_0000/CLIMATO
mkdir -p $(dirname $geophy_target)
mkdir -p $(dirname $analysis_target)
cp -L geophy_inputs $geophy_target
ln -s $(pwd)/analysis.fst $analysis_target
ln -s $(pwd)/canam_gem_climato.fst $climato_target

source ${CANAM_SRC_ROOT}/scripts/imsi/gem_prep_restart.sh

#~~~~~~~~~~~~~~~~~
# Update counters
update_gem_counters start_date=${inner_loop_start_YYYY}-${inner_loop_start_MM}-${inner_loop_start_DD} \
                    stop_date=${inner_loop_stop_YYYY}-${inner_loop_stop_MM}-${inner_loop_stop_DD} \
                    namelist_file=$config_namelist \
                    output_settings_file=$config_output_settings \
                    phys_from_rest_switch=$phys_from_rest 
                    
#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# Set GEM Specific environment
#   NOTE: it seems this needs to be unset when editfst (maybe other fst utils?) is ran, else
#       it affects the behaviour of those tools - it seems other tools also used CCARD_ARGS if it
#       is present in the environment.
export CCARD_ARGS="-dom_start 0 -dom_end 0 -dom_last 0 -npex $GEM_NPEX -npey $GEM_NPEY -ngrids $GEM_NGRIDS -smtdyn 0 -smtphy 0 -along_Y .true. -input $gem_input_dir -output $gem_output_dir"

# make sure we have the right MPI config
# NOTE: it would _likely_ be better to have this validated at the config step but that requires model
#   specific validators
_local_gem_mpi_tasks=$(( GEM_NPEX * GEM_NPEY * GEM_NGRIDS ))
if (( CanAM_MPIPROCS != _local_gem_mpi_tasks )); then
    >&2 echo "Invalid configuration: update CanAM's mpiprocs for the selected model"
    exit 1
fi

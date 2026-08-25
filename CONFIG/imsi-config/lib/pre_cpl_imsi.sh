#!/bin/bash
#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#
# Coupler set up prior to execution
#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#


# Determine if we're starting from initialization or not
if [[ "$coupler_from_initialization" == "on" ]] && [[ "$job_start_date" == "$run_start_date" ]]; then
    cpl_use_initial_conditions=".true."
else
    cpl_use_initial_conditions=".false."
fi
mod_nl nl_coupler_par cpl_use_initial_conditions

mkdir -p ${prep_config_dir}
# process restart if necessary
if [[ "$cpl_use_initial_conditions" == ".false." ]]; then
    rm -f cpl_restart.nc
    ln -sf CPLRS_IN/cpl_restart.nc ${prep_config_dir}/cpl_restart.nc

    # check if river routing is running
    # NOTE: this could be avoided if we make assuptions about filenaming in the
    #   the coupler restart
    cancpl_river_route=$( get_namelist_var cpl_river_route nl_coupler_par )
    if [[ "$cancpl_river_route" == ".true." ]]; then
        # get the river restart file
        rm -f cpl_river_restart.nc
        ln -sf CPLRS_IN/cpl_river_restart.nc ${prep_config_dir}/cpl_river_restart.nc
    fi

    # get the .RH traceroute from ESMF for the remaping
    cancpl_routehandle=$( get_namelist_var use_routehandle_files nl_coupler_par )
    if [[ "$cancpl_routehandle" == ".true." ]]; then
        # get the river restart file
        for rhf in CPLRS_IN/*.RH ; do
          ln -sf $rhf ${prep_config_dir}/$(basename ${rhf})
        done
    fi
else
# create any necessary directory for cpl_rs_file_name_in (file is created by the coupler if not provided)
    cpl_rs_file_name_in=$( get_namelist_var cpl_rs_file_name_in nl_coupler_par )
    cpl_dir_in=$(dirname $cpl_rs_file_name_in)
    if [[ "${cpl_dir_in}" != "." ]] ; then
      mkdir -p $cpl_dir_in
    fi
fi

mv nl_coupler_par ${prep_config_dir}/

#!/bin/bash
#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#
# Coupler set up prior to execution
#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#=#


# Determine if we're starting from initialization or not
if [[ "$coupler_from_initialization" == "on" ]] && [[ "$inner_loop_start_date" == "$run_start_date" ]]; then
    cpl_use_initial_conditions=".true."
else
    cpl_use_initial_conditions=".false."
fi
mod_nl nl_coupler_par cpl_use_initial_conditions

# process restart if necessary
if [[ "$cpl_use_initial_conditions" == ".false." ]]; then
    rm -f cpl_restart.nc
    mv -f CPLRS_IN/cplrs_cpl_restart.nc cpl_restart.nc
    mv -f CPLRS_IN/cplrs*grid* . || :      # if exists - cplrs_ocn_grid cplrs_atm_grid

    # check if river routing is running
    # NOTE: this could be avoided if we make assuptions about filenaming in the
    #   the coupler restart
    cancpl_river_route=$( get_namelist_var cpl_river_route nl_coupler_par )
    if [[ "$cancpl_river_route" == ".true." ]]; then
        # get the river restart file
        rm -f cpl_river_restart.nc
        mv -f CPLRS_IN/cplrs_river_restart.nc cpl_river_restart.nc
        mv -f CPLRS_IN/cplrs_river_parameters.nc cpl_river_parameters.nc || :
    fi
fi

# update counters
update_coupler_counters start_date=${inner_loop_start_YYYY}-${inner_loop_start_MM}-${inner_loop_start_DD} \
                        stop_date=${inner_loop_stop_YYYY}-${inner_loop_stop_MM}-${inner_loop_stop_DD} \
                        namelist_file=nl_coupler_par \
                        runid=$RUNID

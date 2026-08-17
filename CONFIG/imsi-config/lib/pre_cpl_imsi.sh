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

    # get the .RH traceroute from ESMF for the remaping
    cancpl_routehandle=$( get_namelist_var use_routehandle_files nl_coupler_par )
    if [[ "$cancpl_routehandle" == ".true." ]]; then
        # get the river restart file
        for rhf in CPLRS_IN/*.RH ; do
          ln -sf $rhf $(basename ${rhf})
        done
    fi
fi

# update counters
update_coupler_counters start_date=${inner_loop_start_YYYY}-${inner_loop_start_MM}-${inner_loop_start_DD} \
                        stop_date=${inner_loop_stop_YYYY}-${inner_loop_stop_MM}-${inner_loop_stop_DD} \
                        namelist_file=nl_coupler_par \
                        runid=$RUNID

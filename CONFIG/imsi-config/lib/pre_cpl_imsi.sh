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
        for rhf in CPLRS_IN/*.RH ; do
          [ -f "$rhf" ] || continue
          cp $rhf ./ # it needs to be "cp" so it is stored in the cplrs bundle for next year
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

# update counters
update_coupler_counters start_date=${inner_loop_start_YYYY}-${inner_loop_start_MM}-${inner_loop_start_DD} \
                        stop_date=${inner_loop_stop_YYYY}-${inner_loop_stop_MM}-${inner_loop_stop_DD} \
                        namelist_file=nl_coupler_par \
                        runid=$RUNID

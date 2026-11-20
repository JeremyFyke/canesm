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
    mkdir -p ${prep_config_dir}/CPLRS_IN
    rm -f ${prep_config_dir}/CPLRS_IN/cpl_*restart.nc
    for rstr in CPLRS_IN/cpl_*restart.nc ; do
       ln -sf $PWD/$rstr ${prep_config_dir}/$rstr
    done

    # get the .RH traceroute from ESMF for the remaping
    cancpl_routehandle=$( get_namelist_var use_routehandle_files nl_coupler_par )
    if [[ "$cancpl_routehandle" == ".true." ]]; then
        for rhf in CPLRS_IN/*.RH ; do
          if [ -f $rhf ] ; then
            # ln -sf $PWD/$rhf ${prep_config_dir}/$(basename ${rhf})
            cp $PWD/$rhf ${prep_config_dir}/ # it needs to be "cp" so it is stored in the cplrs bundle for next year??
          fi
        done
    fi
else
# create any necessary directory for cpl_rs_file_name_in (file is created by the coupler if not provided)
    cpl_rs_file_name_in=$( get_namelist_var cpl_rs_file_name_in nl_coupler_par )
    cpl_dir_in=$(dirname $cpl_rs_file_name_in)
    if [[ "${cpl_dir_in}" != "." ]] ; then
      mkdir -p ${prep_config_dir}/$cpl_dir_in
    fi
fi

mv nl_coupler_par ${prep_config_dir}/

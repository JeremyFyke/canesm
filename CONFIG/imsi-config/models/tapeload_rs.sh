#!/bin/bash
set -e
#
# load files from tape and save them for a new runid / year
#===========================================================

# define usage message
Usage='Usage:

  tapeload_rs [config_file=/path/to/file.cfg]

    Retrieve restart archives from tape and save processed version for this run.

    Args: 
        config_file : [optional] path to file containing the high level config settings 
                        for this run (i.e. parent runid). Defaults to `canesm.cfg` in the 
                        working directory.
'
if [ -z "$agcm_restart_identifier" ]; then 
    agcm_restart_identifier=agcmrs
fi

config_file="config/shell_parameters" # unless user specifies this file assume it is present in calling directory
call_dir=$(pwd)
access_log_file="${call_dir}/.tapeload_rs_$$_access.log"
#~~~~~~~~~~~~~~~
# Parse Options
#~~~~~~~~~~~~~~~
# build arrays of namelist files to pull from the restarts and use for the run
while getopts h opt; do
    case $opt in
        h) echo "$Usage"; exit 0;;
        *) echo "$Usage" >&2; exit 1;;
    esac
done
shift $(( OPTIND - 1 ))

#~~~~~~~~~~~~~~~~~
# Parse Arguments
#~~~~~~~~~~~~~~~~~
for arg in "$@"; do
    case $arg in
        *=*)
            var=$(echo $arg | awk -F\= '{printf "%s",$1}')
            val=$(echo $arg | awk -F\= '{printf "%s",$2}')
            case $var in
                config_file) config_file="$val" ;; # file containing high level config settings
                          *) echo "Invalid command line arg --> $arg <--" >&2; exit 1 ;;
            esac ;;
          *) echo "Invalid command line arg --> $arg <--" >&2; exit 1 ;;
    esac
done
[[ -z $config_file ]] && { echo "tapeload_rs needs to know the config file" >&2; exit 1;}
source ${config_file}

# get useful shell functions
source ${CANESM_SRC_ROOT}/CCCma_tools/tools/CanESM_shell_functions.sh


# make sure the RUNPATH is created
mkdir -p $RUNPATH

# Hardcoding some GEM restart info. Could be made configurable later
gemphys_rstrt_bundle="GEMPHYS_RESTART.fst"
gemdyn_rstrt_bundle="GEMDYN_RESTART.fst"
gemdyn_rstrt_inp_prefix_list=dm
gemphys_rstrt_inp_prefix=rs

#~~~~~~~~~~~~~~~~~~~~~~~~~
# Set inherited variables
#~~~~~~~~~~~~~~~~~~~~~~~~~
# parent information is taken from canesm.cfg file but can be overwritten below
runid_in=${override_restart_runid:-$parent_runid}     # Parent runid to be used as restart
date_in=${override_restart_time:-$parent_branch_time} # Restart date in the parent run as YYYY_m12
#Update for new restart name convention if necessary
if [[ ${parent_branch_time} =~ "_m" ]] ; then
  runid_in_a=${runid_in}                              # Parent runid to be used as AGCM restart
  runid_in_o=${runid_in}                              # Parent runid to be used as NEMO restart
else #new restart name
  runid_in_a=${runid_in}"_"${grid_label_atm}          # Parent runid to be used as AGCM restart
  runid_in_o=${runid_in}"_"${grid_label_ocn}          # Parent runid to be used as NEMO restart
fi
runid_in_c=${runid_in}                                # Parent runid to be used as Coupler restart

# use parent archive settings from canesm.cfg
archive_user=${parent_archive_user}     # username of the RS archive, if you know (e.g cpd103)
archive_class=${parent_archive_class}   # long or short term class

# set hpcarchive user flag
if [[ $archive_user == unknown ]] || ! is_defined $archive_user ; then
    # search over all users
    archive_user_arg="-U"
else
    # search for given user archives
    archive_user_arg="-u $archive_user"
fi

# check what restarts are needed and throw errors if user provided erroneous options for namelists
case $config in
     ESM) save_agcm_files=1; save_coupler_files=1; save_nemo_files=1;
          required_restarts="CanAM: mc_${runid_in_a}_${date_in} CanCPL: mc_${runid_in_c}_${date_in} CanNEMO: mc_${runid_in_o}_${date_in}";;
    AMIP) save_agcm_files=1; save_coupler_files=1; save_nemo_files=0;
          required_restarts="CanAM: mc_${runid_in_a}_${date_in}";;
    OMIP*) save_agcm_files=0; save_coupler_files=0; save_nemo_files=1;
          required_restarts="CanNEMO: mc_${runid_in_o}_${date_in}";;
    *) >&2 echo "Unsupported config!"; exit 1 ;;
esac

# disable the save_nemo_files if NEMO start from rest (no restart)
if [[ $save_nemo_files == 1 ]] && [[ $ocean_from_initialization == "on" ]]; then
    echo "Ignoring nemo save as ocean_from_initialization is on"
    save_nemo_files=0
fi

# disable coupler save if initial conditions are to be used
if [[ $save_coupler_files == 1 ]] && [[ $coupler_from_initialization == "on" ]]; then
    echo "Ignoring coupler save as coupler_from_initialization is on"
    save_coupler_files=0
fi

# disable the agcm restart grabbing if initialzing AGCM fields
if [[ $save_agcm_files == 1 ]] && [[ $agcm_from_initialization == "on" ]]; then
    echo "Ignoring agcm save as agcm_init == 1"
    save_agcm_files=0
fi

if (( save_agcm_files + save_nemo_files + save_coupler_files == 0 )); then
    echo "No restarts needed."
    exit 0
fi

runid_out=${runid}                 # runid of your run
date_out=$(increment_day $(echo ${run_start_date} | cut -c1-10) -1) # restart date of your run
date_out=$(echo ${date_out} | sed "s/-//g")
echo runid_in_a=${runid_in_a} date_in_a=${date_in}
echo runid_in_c=${runid_in_c} date_in_c=${date_in}
echo runid_in_o=${runid_in_o} date_in_o=${date_in}
echo runid_out=${runid_out} date_out=${date_out}

#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# Retrieve, Process, and Save restart files
#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# create a temp dir not to interfere with files in local directory
tmpdir=$RUNPATH/tmp.restart.$$

# set a trap to remove $tmpdir on exit
trap "cleanup" 0 1 2 3 6 15
cleanup()
{
  exit_status=$?
  echo exit_status=$exit_status
  echo "Caught Signal ... cleaning up."
  rm -rf $tmpdir
  echo "Done cleanup ... quitting."
  if (( exit_status != 0 )) ; then
    echo "*** ERROR in the tapeload_rs script!!! ***"
    echo "Please verify input restart files are archived:"
    echo "$required_restarts"

    echo "For access errors, see ${access_log_file}"
  fi
  exit $exit_status
}
mkdir -p $tmpdir
cd $tmpdir

# pull archive that contains the restarts
#-----------------------------------------
# first check for new archive type
hpcarchive_pfx="rs_${runid_in}_${date_in}_"
hpcarchive=$(hpcarchive -p $archive_class $archive_user_arg -L -x -s -c "^$hpcarchive_pfx" | grep $hpcarchive_pfx | head -1)
if [[ $hpcarchive == "" ]] ; then
  # if not found, try "mc" archive
  echo "WARNING: no HPC archive is found with prefix: $hpcarchive_pfx!"
  hpcarchive_pfx="mc_${runid_in}_${date_in}_"
  echo "Try another prefix: $hpcarchive_pfx"
  hpcarchive=$(hpcarchive -p $archive_class $archive_user_arg -L -x -s -c "^$hpcarchive_pfx" | grep $hpcarchive_pfx | head -1)
  if [[ $hpcarchive == "" ]] ; then
    echo "ERROR: no HPC archive is found with this prefix: $hpcarchive_pfx!" >&2
    exit 1
  fi
fi
# extract archive name and user from the retrieved listen
hpcarcuser=$(echo $hpcarchive | cut -f1 -d' ' | cut -c2-)
hpcarcname=${hpcarchive##* }

# pull full tape archive
echo hpcarchive -p $archive_class -u ${hpcarcuser} -r -c ${hpcarcname}
     hpcarchive -p $archive_class -u ${hpcarcuser} -r -c ${hpcarcname}
if is_directory ${hpcarcname}; then
  mv ${hpcarcname}/* .
fi

if (( save_agcm_files == 1 )); then

    # we need some stuff for fst functionality
    command -v r.fstliste >/dev/null 2>&1  || { >&2 echo "r.fstliste tool must be built!"; exit 1; }
    command -v editfst >/dev/null 2>&1     || { >&2 echo "editfst tool must be built!"; exit 1; }
    command -v r.date >/dev/null 2>&1      || { >&2 echo "r.date too must be built!"; exit 1; }

    # rename restart
    agcm_restart_in=${uxxx}_${runid_in_a}_${date_in}_${agcm_restart_identifier}
    agcm_restart=${uxxx}_${runid_out}_${grid_label_atm}_${date_out}_${agcm_restart_identifier}
    
    # we just need to rename the restart if the restart is from a different run/date
    if ! [[ $agcm_restart_in == $agcm_restart ]]; then
        mv $agcm_restart_in $agcm_restart
    fi

    gem_date_string=$(printf "%04d%02d%02d.000000" $run_start_year $run_start_month $run_start_day)

    # Process the Physics Restart (Physics Bus)
    #------------------------------------------
    # alter the timestamps as necessary
    if [[ "$phys_restart_type" == "binary" ]]; then
        # NOTES:
        #   all that is required for the physics restart is that we change the date
        #   in the file name. Check if needed before we do
        phys_input_files=$(find ${agcm_restart} -name "${gemphys_rstrt_inp_prefix}*")
        [[ -z $phys_input_files ]] &&
            { >&2 echo "No binary files found in ${agcm_restart}! Is this the right restart type?"; exit 1; }
        for f in ${phys_input_files}; do
            [[ $f == *"_${gem_date_string}" ]] || mv $f ${f%_*}_${gem_date_string}
        done
    elif [[ "$phys_restart_type" == "fst" ]]; then
        phys_input_file=$(find ${agcm_restart} -name "${gemphys_rstrt_bundle}")
        [[ -z $phys_input_file ]] &&
            { >&2 echo "No physics fst restart file found in ${agcm_restart}! This this the right restart type?"; exit 1; }

        # Hack the date using the same method used on the dynamics restart using
        #   "H2O" as a representative variable
        #   TODO: it might be good to functionalize this
        hour_of_sim_values=( $(r.fstliste -izfst ${phys_input_file} -nomvar "H2O" -col 4) )
        final_hour_of_sim_in_parent=0
        for hr in "${hour_of_sim_values[@]}"; do
            if (( hr > final_hour_of_sim_in_parent )); then
                final_hour_of_sim_in_parent=${hr}
            fi
        done
        echo "Final hour of sim. in parent gemphys file: $final_hour_of_sim_in_parent"
        offset_date=$(r.date $gem_date_string -${final_hour_of_sim_in_parent}H)
        echo "Setting date of origin to $offset_date in gemphys file"
        gem_encoded_date_stamp=$(r.date $offset_date)

        #-- create directive file to modify the date stamps!
        directive_file=tmp_gemphys_datestamp_change.directive
        echo " desire("P",-1,-1,-1,-1,-1)"                          >  $directive_file # select all non-positional fields
        echo " zap(-1,-1,-1,${gem_encoded_date_stamp},-1,-1,-1)"    >> $directive_file # change the date
        echo " stdcopi(-1)"                                         >> $directive_file # copy fields
        echo " desire("X",-1,-1,-1,-1,-1)"                          >> $directive_file # select positional fields
        echo " stdcopi(-1)"                                         >> $directive_file # add them to file
        echo " desire("Y",-1,-1,-1,-1,-1)"                          >> $directive_file # select Y gridded scalar data
        echo " stdcopi(-1)"                                         >> $directive_file # add them to file

        #-- modify the original phys file, creating a copy, and finally overwritting the old one
        editfst -s $phys_input_file -d ${phys_input_file}.new -i $directive_file > .editfst$$.log 2>&1
        rm $directive_file $phys_input_file
        mv ${phys_input_file}.new ${phys_input_file}
    else
        >&2 echo "Unsupported physics restart type! --> $phys_restart_type <--"
        exit 1
    fi

    # Process the Dyanamics Restart
    #-------------------------------
    # NOTES:
    #   - this currently requires r.date, which isn't in the source tree
    #       We will either need to bring in, or think of some other way to handle this
    gemdyn_file=$(find -name "${gemdyn_rstrt_bundle}")

    # extract the hour of sim, for the last datestamp, using 'P0' as a representative dyanmics variable
    hour_of_sim_values=( $( r.fstliste -izfst ${gemdyn_file} -nomvar "P0" -col 4 ) )
    final_hour_of_sim_in_parent=0
    for hr in "${hour_of_sim_values[@]}"; do
        if (( hr > final_hour_of_sim_in_parent )); then
            final_hour_of_sim_in_parent=${hr}
        fi
    done
    echo "Final hour of sim. in parent gemdyn file : $final_hour_of_sim_in_parent"

    # get the offset date (desired timestemp - hour of sim)
    offset_date=$(r.date $gem_date_string -${final_hour_of_sim_in_parent}H)
    echo "Setting date of origin to $offset_date in gemdyn file"

    # now encode the offset date into a cmc date stamp
    gem_encoded_date_stamp=$(r.date $offset_date)

    # create an editfst directive to modify the date of origin
    directive_file=tmp_gemdyn_datestamp_change.directive
    echo " desire("P",-1,-1,-1,-1,-1)"                          >  $directive_file # select all non-positional fields
    echo " zap(-1,-1,-1,${gem_encoded_date_stamp},-1,-1,-1)"    >> $directive_file # change the date
    echo " stdcopi(-1)"                                         >> $directive_file # copy fields
    echo " desire("X",-1,-1,-1,-1,-1)"                          >> $directive_file # select positional fields
    echo " stdcopi(-1)"                                         >> $directive_file # add them to file

    # modify the file, creating a new one, and then overwrite the old one
    editfst -s $gemdyn_file -d ${gemdyn_file}.new -i $directive_file > .editfst$$.log 2>&1
    rm $directive_file $gemdyn_file
    mv ${gemdyn_file}.new ${gemdyn_file}

    # save
    save ${agcm_restart} ${agcm_restart}
    release ${agcm_restart}
fi

if (( save_coupler_files == 1 )); then
    coupler_restart_in="${uxxx}_${runid_in_c}_${date_in}_cplrs"
    coupler_restart="${uxxx}_${runid_out}_${date_out}_cplrs"

    # rename if necesary
    if ! [[ $coupler_restart_in == $coupler_restart ]]; then
        mv $coupler_restart_in $coupler_restart
    fi

    cd $coupler_restart

    # for backwards compatibility, remove cplrs_ prefix
    # there's a couple of files with a slightly different renaming pattern
    if is_file "cplrs_cpl_restart.nc"; then
        mv cplrs_cpl_restart.nc cpl_restart.nc
    fi

    if is_file "cplrs_nl_coupler_par"; then
        mv cplrs_nl_coupler_par nl_coupler_par
    fi

    for file_tmp in *; do 
        if [[ "$file_tmp" == "cplrs_"* ]]; then
            #all other files fit this pattern (cplrs_ <--> cpl_)
            mv $file_tmp ${file_tmp/cplrs_/cpl_}
        fi
    done
    cd $tmpdir

    # save
    save ${coupler_restart} ${coupler_restart}
    release ${coupler_restart}
fi

if (( save_nemo_files == 1 )) ; then
    # get NEMO restart bundle
    nemo_restart_in="${uxxx}_${runid_in_o}_${date_in}_nemors"
    nemo_restart="${uxxx}_${runid_out}_${grid_label_ocn}_${date_out}_nemors"
   
    # Try tiled restart if the rebuilt one doesn't exist
    if [[ ! -d ${nemo_restart_in} ]]; then
        nemo_restart_in="${uxxx}_${runid_in_o}_${date_in}_tiled_nemors"
    fi

    # Lastly try to look for a tar file
    if [[ ! -d ${nemo_restart_in} ]]; then
        tmp_nemo_restart_in="${uxxx}_${runid_in_o}_${date_in}_nemors.tar"
        mkdir $nemo_restart_in
        cd $nemo_restart_in
        tar -xvf ../${tmp_nemo_restart_in} >> /dev/null 2>&1
        cd -
    fi
    
    # If the NEMO restart is already the directory simply rename it (starting at CanESM5.2)
    if is_directory $nemo_restart_in; then
        if ! [[ $nemo_restart_in == $nemo_restart ]]; then
            mv $nemo_restart_in $nemo_restart
        fi
    else
        bail "No nemo restart available in the retrieved archive!"
    fi
    
    cd $nemo_restart

    #for backwards compatibility, remove rs_ prefix
    for file_tmp in *; do 
        if [[ "$file_tmp" == "rs_"* ]]; then
            mv $file_tmp ${file_tmp/rs_/}
        fi
    done
    cd $tmpdir

    # save
    save ${nemo_restart} ${nemo_restart}
    release $nemo_restart
fi

cd $call_dir

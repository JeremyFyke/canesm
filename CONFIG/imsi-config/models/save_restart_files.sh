#!/bin/bash
set -e
# save restart files script
#==========================

# define usage message
Usage='
  Usage:

  save_restart_files [config_file=/path/to/file.cfg]

    Access saved restart files; process them and save for this run.

    Args:
        config_file : [optional] path to file containing the high level config settings
                        for this run (i.e. parent runid) defaults to `canesm.cfg` in the
                        working directory.
'
if [ -z "$agcm_restart_identifier" ]; then 
    agcm_restart_identifier=agcmrs
fi

config_file="config/shell_parameters" # unless user specifies this file assume it is present in calling directory
call_dir=$(pwd)
access_log_file="${call_dir}/.save_restarts_$$_access.log"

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
[[ -z $config_file ]] && { echo "save_restart_files needs to know the config file" >&2; exit 1;}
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
runid_in_a=${override_restart_runid:-$parent_runid}     # Parent runid to be used as AGCM restart
date_in_a=${override_restart_time:-$parent_branch_time} # Restart date in the parent run for AGCM

runid_in_c=${override_restart_runid:-$parent_runid}     # Parent runid to be used as Coupler/NEMO restart
date_in_c=${override_restart_time:-$parent_branch_time} # Restart date in the parent run for Coupler/NEMO

# Optional local database to access files from another run on the same machine:
# edit $USER of the input runid, if it comes from a different user.
DATAPATH_DB_OPT=${RUN_TEMP_FILES_STORAGE_DIR}/${runid_in_a}/datapath_local.db

# what restarts do we need
case $config in
    ESM)  save_agcm_files=1; save_coupler_files=1; save_nemo_files=1 ;;
    AMIP) save_agcm_files=1; save_coupler_files=0; save_nemo_files=1 ;;
    OMIP) save_agcm_files=0; save_coupler_files=0; save_nemo_files=1 ;;
    OMIP-DADA) save_agcm_files=0; save_coupler_files=0; save_nemo_files=1 ;;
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

# disable the agcm restart grabbing if initializing AGCM fields
if [[ $save_agcm_files == 1 ]] && [[ $agcm_from_initialization == "on" ]]; then
    echo "Ignoring agcm save as agcm_init == 1"
    save_agcm_files=0
fi

if (( save_agcm_files + save_nemo_files + save_coupler_files == 0 )); then
    echo "No restarts needed."
    exit 0
fi

# get start_year and start_month
start_year=${run_start_year}
start_month=${run_start_month}

# derive date_out from start_year/start_month
if (( $start_month == 1 )) ; then
  year_out=$(( start_year - 1 ))
  year_out=$(pad_integer $year_out 4 )
  month_out=12
else
  year_out=$start_year
  month_out=$(( start_month - 1 ))
  month_out=$(pad_integer $month_out 2 )
fi

runid_out=${runid}                 # runid of your run
date_out=${year_out}_m${month_out} # restart date of your run
echo runid_in_a=${runid_in_a} date_in_a=${date_in_a}
echo runid_in_c=${runid_in_c} date_in_c=${date_in_c}
echo runid_out=${runid_out} date_out=${date_out}

DATAPATH_DB1=$DATAPATH_DB
# append optional local database from another run
if [ -n "$DATAPATH_DB_OPT" ] ; then
  DATAPATH_DB1="$DATAPATH_DB1:$DATAPATH_DB_OPT"
fi
# modify DATAPATH_DB to search for restart files in system-wide database on ppp
DATAPATH_DB1="$DATAPATH_DB1:$SITESTORE_ROOT/../ppp_data/database_dir/datapath_$(echo $CMCFEDEST | cut -f2 -d-).db"
echo $DATAPATH_DB1

# extract year from date_out
year_out=$(echo $date_out | cut -f1 -d'_')
month_out=$(echo $date_out | cut -f2 -d'_' | cut -c2-3)
# initial year
if [[ $month_out == "12" ]] ; then
  iyear=$(( year_out + 1 ))
else
  iyear=$year_out
fi
echo year_out=$year_out month_out=$month_out iyear=$iyear

# compare restart months
month_in_a=$(echo $date_in_a | cut -f2 -d'_' | cut -c2-3)
month_in_c=$(echo $date_in_c | cut -f2 -d'_' | cut -c2-3)
if [[ $month_in_a != $month_out ]] || [[ $month_in_a != $month_in_c ]]; then
  echo "month_in_a=$month_in_a month_in_c=$month_in_c month_out=$month_out" >&2
  echo "ERROR in save_restart_files: Input and output restart months must be the same." >&2
  exit 1
fi

#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# Retrieve, Process, and Save restart files
#~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# create a temp dir not to interfere with files in local directory
tmpdir=$RUNPATH/tmp.restart.$$

# create a trap to remove $tmpdir on exit
trap "cleanup" 0 1 2 3 6 15
cleanup()
{
  exit_status=$?
  echo exit_status=$exit_status
  echo "Caught Signal ... cleaning up."
  rm -rf $tmpdir
  echo "Done cleanup ... quitting."
  if (( exit_status != 0 )) ; then
    echo "*** ERROR in the save_restart_files script!!! ***"
    echo "Please verify input restart files are accessible:"
    echo "$required_restarts"

    echo "For access errors, see ${access_log_file}"
  fi
  exit $exit_status
}
mkdir -p $tmpdir
cd $tmpdir

if (( save_agcm_files == 1 )); then

    # we need some stuff for fst functionality
    command -v r.fstliste >/dev/null 2>&1  || { >&2 echo "r.fstliste tool must be built!"; exit 1; }
    command -v editfst >/dev/null 2>&1     || { >&2 echo "editfst tool must be built!"; exit 1; }
    command -v r.date >/dev/null 2>&1      || { >&2 echo "r.date tool must be built!"; exit 1; }

    # get restart
    agcm_restart=${uxxx}_${runid_out}_${date_out}_${agcm_restart_identifier}
    env DATAPATH_DB=$DATAPATH_DB1 access ${agcm_restart} ${uxxx}_${runid_in_a}_${date_in_a}_${agcm_restart_identifier} nocp=no na >> ${access_log_file} 2>&1
    gem_date_string=$(printf "%04d%02d%02d.000000" $start_year $start_month 1)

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
    #   - FST files rely on "date of origin" and "hour of forecast" (ip2) to determine the actual
    #       date stamp - "date of validity". When modifying the files, we are able to modify
    #       the date of origin. Currently, we don't know of a way to consistently reset the hour
    #       of forecast back to 0, so we need to set the date of origin N hours back, where N is
    #       the hour of forecast in the parent's file. It IS possible modify ip2 explicitly, but
    #       when looking at fst2nc or when the model loads the file, it doesn't seem to respect it.
    #       This is likely cuz there is another combination of vars tha get used (deet and npas
    #       which represent timestep, and num of time steps, repsectively in the parent run)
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
    # get coupler restart bundle
    coupler_restart=${uxxx}_${runid_out}_${date_out}_cplrs
    env DATAPATH_DB=$DATAPATH_DB1 access ${coupler_restart} mc_${runid_in_c}_${date_in_c}_cplrs nocp=off >> ${access_log_file} 2>&1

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
    nemo_restart=${uxxx}_${runid_out}_${date_out}_nemors
    env DATAPATH_DB=$DATAPATH_DB1 access ${nemo_restart} mc_${runid_in_c}_${date_in_c}_nemors nocp=off na >> ${access_log_file} 2>&1

    # Try tiled restart if the rebuilt one doesn't exist
    if [[ ! -d ${nemo_restart} ]]; then
        env DATAPATH_DB=$DATAPATH_DB1 access ${nemo_restart} mc_${runid_in_c}_${date_in_c}_tiled_nemors nocp=off na >> ${access_log_file} 2>&1
    fi

    # Lastly try to look for a tar file
    if [[ ! -d ${nemo_restart} ]]; then
        env DATAPATH_DB=$DATAPATH_DB1 access tmp_${nemo_restart} mc_${runid_in_c}_${date_in_c}_nemors.tar nocp=off
        mkdir $nemo_restart
        cd $nemo_restart
        tar -xvf ../tmp_${nemo_restart} >> /dev/null 2>&1
        cd -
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

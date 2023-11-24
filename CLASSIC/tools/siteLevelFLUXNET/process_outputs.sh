# Pass the same run folder given to prep_jobopts.sh and run_sites.sh as well as the folder the container will use as its root folder.
# Note that the root folder for the container must have both your CLASSIC folder and run folder in it so the container can see them both.
# Usage:
#   process_outputs.sh runfolder container_root

# Comment this var out if you are not running this script on the HPC.
on_HPC=true

runfolder=$1
container_root=$2

# Check if runfolder exists
if [[ ! -d $runfolder ]]; then
  echo 'stop: runfolder does not exist:'$runfolder
  exit 2
fi

if [[ ! -d $container_root ]]; then
  echo 'stop: the folder you would like to use as the root for the container does not exist:'$container_root
  exit 2
fi

script_location="$( cd "$( dirname "${BASH_SOURCE[0]}" )" >/dev/null 2>&1 && pwd )"
rootdir=${script_location%%/tools*}
container=/home/rjs001/uploads/updatedCLASSICcontainer.simg #$rootdir/CLASSIC_container.simg

# Iterate through the FLUXNET output directories. Any non-empty directories will
# have their outputs converted to csv files, then moved into an appropriate csv
# sub-directory
for f in $runfolder/outputFiles/*; do
  rm -rf $f/csv
  files=$(ls $f/netCDF | wc -l)
  [ -z "$(ls $f/netCDF | grep .nc)" ] && continue
  echo "Converting netCDF for ${f##*/}"
  if [ "$files" -gt "0" ]; then
    #singularity exec -B $container_root:$container_root $container python3 $rootdir/tools/convertOutputToCSV/convertNetCDFOutputToCSV_batch.py $f/netCDF
    python3 $rootdir/tools/convertOutputToCSV/convertNetCDFOutputToCSV_batch.py $f/netCDF
    mkdir -p $f/csv
    yes | mv $f/netCDF/*.csv $f/csv
  fi
done


# Run the plot generator on the FLUXNET outputs. Output may be quite substantial
# if not all sites have output. This is to be expected and is not a problem.
echo "Creating folder for plots..."
rm -rf $runfolder/outputFiles/plots
mkdir $runfolder/outputFiles/plots

echo "Creating world maps of site locations..."
#singularity exec -B $container_root:$container_root $container python3 $rootdir/tools/siteLevelFLUXNET/worldmap.py $rootdir/inputFiles/FLUXNETsites $runfolder/outputFiles/plots
python3 $rootdir/tools/siteLevelFLUXNET/worldmap.py $rootdir/inputFiles/FLUXNETsites $runfolder/outputFiles/plots

echo "Creating Canada maps of site locations..."
#singularity exec -B $container_root:$container_root $container python3 $rootdir/tools/siteLevelFLUXNET/canadamap.py $rootdir/inputFiles/FLUXNETsites $runfolder/outputFiles/plots
python3 $rootdir/tools/siteLevelFLUXNET/canadamap.py $rootdir/inputFiles/FLUXNETsites $runfolder/outputFiles/plots

#sed -i "/observationalData =/s|\".*\"|\"$rootdir/inputFiles/obsFiles\"|" $rootdir/tools/siteLevelFLUXNET/comparative_plot_generator.py

#singularity exec -B $container_root:$container_root $container python3 $rootdir/tools/siteLevelFLUXNET/comparative_plot_generator.py $runfolder/outputFiles -o $runfolder/outputFiles/plots
#python3 $rootdir/tools/siteLevelFLUXNET/comparative_plot_generator.py $runfolder/outputFiles -o $runfolder/outputFiles/plots

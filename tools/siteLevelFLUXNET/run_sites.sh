# Pass the same run folder given to prep_jobopts.sh and the folder the container will use as its root folder.
# Note that the root folder for the container must have both your CLASSIC folder and run folder in it so the container can see them both.
# Usage:
#   run_sites.sh runfolder container_root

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
# Iterate through the sites and start a run for each one sequentially (using the container)
for f in $runfolder/*; do
  current=${f##*/}
  if [[ -d $f && ${current} != "outputFiles" ]]; then
    echo
    echo
    echo "Running $current..."
    echo
    singularity exec -B $container_root:$container_root $container $rootdir/bin/CLASSIC_serial_gnu $f/job_options_file.txt 0/0/0/0
    # $rootdir/bin/CLASSIC_serial_gnu $f/job_options_file.txt 0/0/0/0
  fi
done

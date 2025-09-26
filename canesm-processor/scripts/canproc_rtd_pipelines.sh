#!/bin/bash
#source activate py3_canesm-processor_v2

export CANPROC_DIR=${CANESM_SRC_ROOT}/canesm-processor
export PATH=${CANPROC_DIR}/src:${CANPROC_DIR}/src/canproc:${PATH}

is_defined $runid             || { >&2 echo "runid must be defined!"; exit 1; }
is_defined $job_start_year    || { >&2 echo "job_start_year must be defined!"; exit 1; }
is_defined $job_start_month   || { >&2 echo "job_start_month must be defined!"; exit 1; }
is_defined $job_stop_year     || { >&2 echo "job_stop_year must be defined!"; exit 1; }
is_defined $job_stop_month    || { >&2 echo "job_stop_month must be defined!"; exit 1; }
is_defined $uxxx              || { >&2 echo "uxxx (model file prefix) must be defined!"; exit 1; }
is_defined $year_rtdiag_start       || bail "year_rtdiag_start must be defined!"
is_defined $canam_rtd_staging_dir   || bail "canam_rtd_staging_dir must be defined!"
is_defined $keep_old_rtdiag         || keep_old_rtdiag=off
is_defined $keep_old_rtdiag_number  || keep_old_rtdiag_number=3
is_on_path access             || { >&2 echo "access must be on your PATH!"; exit 1; }
is_on_path cdo                || { >&2 echo "cdo must be on your PATH!"; exit 1; }
is_on_path save               || { >&2 echo "save must be on your PATH!"; exit 1; }

pipeline_config=${CANPROC_DIR}/config/rtd/core_rtd.yaml

rm -rf canproc_inp_dir
mkdir -p canproc_inp_dir
diag_input_dir=$PWD/canproc_inp_dir
diag_output_dir=$PWD/canproc_out_all
mkdir -p $diag_output_dir
for mm in $(seq $job_start_month $job_stop_month) ; do
  mo=$(printf "%02d" ${mm})
  saved_nc_output_directory=${uxxx}_${runid}_${job_start_year}_m${mo}_nc
  access canproc_inp_dir/agcm_output_${mo} $saved_nc_output_directory
done
time python3.12 ${CANPROC_DIR}/src/canproc-pipeline.py $pipeline_config $diag_input_dir $diag_output_dir -s distributed -w 2 -t 1

year_rtdiag_start=`echo $year_rtdiag_start | awk '{printf "%04d", $1}'`;
year=`echo ${job_stop_year} | awk '{printf "%04d", $1}'`;
yearm1=$(( year - 1 ))
yearm1=$(pad_integer $yearm1 4)
canproc_rtdfile=sc_${runid}-ng_${year_rtdiag_start}01_${job_stop_year}${job_stop_month}_rtdnc.nc
if [ $year -gt $year_rtdiag_start ]; then # ASSUMPTION: this relies on the yearly assumptions
    # get the previous rtd file and append to it
    access previous_year sc_${runid}-ng_${year_rtdiag_start}01_${yearm1}${job_stop_month}_rtdnc.nc

    # Concantenate previous year rtd file with current year
    cdo -mergetime previous_year $diag_output_dir/rtd_monthly.nc latest_rtd_monthly.nc
    rm -f $diag_output_dir/rtd_monthly.nc ; mv latest_rtd_monthly.nc $diag_output_dir/rtd_monthly.nc
fi

save $diag_output_dir/rtd_monthly.nc ${canproc_rtdfile}

## clean old rtd files
#difference=$((year - year_rtdiag_start))
#if [ $difference -gt $keep_old_rtdiag_number ]; then # ASSUMPTION: this relies on the yearly assumptions
#    year2del=$(( year - keep_old_rtdiag_number ))
#    year2del=$( pad_integer $year2del 4 )
#    release old
#    access  old sc_${runid}-ng_${year_rtdiag_start}01_${year2del}${job_stop_month}_rtdnc.nc na nocp
#    delete  old na || true
#fi

# send file to staging directory
rm -f ${canam_rtd_staging_dir}/${canproc_rtdfile}
cp -p $diag_output_dir/rtd_monthly.nc ${canam_rtd_staging_dir}/${canproc_rtdfile}

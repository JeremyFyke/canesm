#!/bin/sh

# Use this to move CLASSCTEM_netcdf code from local(i.e., laptop) to hare

# DON'T transfer the joboption file.


scp src/*.f* raa001@sci-eccc-in.science.gc.ca:/home/raa001/CLASSCTEM_netcdf/src
scp src/*.F* raa001@sci-eccc-in.science.gc.ca:/home/raa001/CLASSCTEM_netcdf/src



#scp Makefile raa001@sci-eccc-in.science.gc.ca:/home/raa001/CLASSCTEM_netcdf/.


#---restart files
#scp /HOME/raa/CLASSCTEM_netcdf_runs/initializationfiles/rsFile_nsc_plus_n_GLOBAL_in_01_Feb_2019.nc raa001@sci-eccc-in.science.gc.ca:/home/raa001/CLASSCTEM_netcdf/.
#scp /HOME/raa/CLASSCTEM_netcdf_runs/initializationfiles/rsFile_nsc_plus_n_GLOBAL_out_01_Feb_2019.nc raa001@sci-eccc-in.science.gc.ca:/home/raa001/CLASSCTEM_netcdf/.
#ssh raa001@sci-eccc-in.science.gc.ca 'cd CLASSCTEM_netcdf ; scp *.nc hare:/space/hall1/work/eccc/crd/ccrn/users/raa001/outputs'
#ssh raa001@sci-eccc-in.science.gc.ca 'cd CLASSCTEM_netcdf; rm *.nc'

#---.xml & run_parameters files 
#scp /HOME/raa/CLASSCTEM_netcdf_runs/configurationFiles/outputVariableDescriptors_nsc_plus_N.xml raa001@sci-eccc-in.science.gc.ca:/home/raa001/CLASSCTEM_netcdf/.
#ssh raa001@sci-eccc-in.science.gc.ca 'cd CLASSCTEM_netcdf ; scp outputVariableDescriptors_nsc_plus_N.xml hare:/space/hall1/work/eccc/crd/ccrn/users/raa001/outputs'
#scp /HOME/raa/CLASSCTEM_netcdf_runs/configurationFiles/run_parameters_nsc_plus_n.txt raa001@sci-eccc-in.science.gc.ca:/home/raa001/CLASSCTEM_netcdf/.
#ssh raa001@sci-eccc-in.science.gc.ca 'cd CLASSCTEM_netcdf ; scp run_parameters_nsc_plus_n.txt hare:/space/hall1/work/eccc/crd/ccrn/users/raa001/outputs'
#ssh raa001@sci-eccc-in.science.gc.ca 'cd CLASSCTEM_netcdf; rm outputVariableDescriptors_nsc_plus_N.xml run_parameters_nsc_plus_n.txt'

#---job_options files
#scp /HOME/raa/CLASSCTEM_netcdf_runs/configurationFiles/job_options_284p06_43p25_single_grid_102_48_nsc_plus_n_11_Dec_2018.txt raa001@sci-eccc-in.science.gc.ca:/home/raa001/CLASSCTEM_netcdf
#ssh raa001@sci-eccc-in.science.gc.ca 'cd CLASSCTEM_netcdf ; scp job_options_284p06_43p25_single_grid_102_48_nsc_plus_n_11_Dec_2018.txt hare:/space/hall1/work/eccc/crd/ccrn/users/raa001/outputs/job_options'
#ssh raa001@sci-eccc-in.science.gc.ca 'cd CLASSCTEM_netcdf; rm job_options_284p06_43p25_single_grid_102_48_nsc_plus_n_11_Dec_2018.txt'

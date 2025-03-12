# useless renaming for convenctions
nemo_restart_files="ocean.output timing.output ${CanNEMO_EXEC} time.step namelist_cfg namelist_top_cfg namelist_ice_cfg namelist_cmoc_cfg namelist_ref namelist_top_ref namelist_ice_ref namelist_cmoc_ref"

for f in $nemo_restart_files; do
    rm -f rs_${f}
    if [ -e ${f} ]; then
        mv ${f} rs_${f}
    fi
done

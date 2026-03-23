#!/bin/bash
#########################################################
# Perform post simulation operations on CanNEMO files
#########################################################

# Raw CanNEMO Output
mkdir NEMO_OUTPUT
mv ${runid}_1m_*[0-9]_*[0-9]*_*.nc NEMO_OUTPUT/
mv ${runid}_1ts_*[0-9]_*[0-9]*_*.nc NEMO_OUTPUT/
mv ${runid}_1y_*[0-9]_*[0-9]*_*.nc NEMO_OUTPUT/
#csf_mv_files_to_dir ${runid}_1m_*[0-9]_*[0-9]*_*.nc NEMO_OUTPUT
#csf_mv_files_to_dir ${runid}_1ts_*[0-9]_*[0-9]*_*.nc NEMO_OUTPUT
#csf_mv_files_to_dir ${runid}_1y_*[0-9]_*[0-9]*_*.nc NEMO_OUTPUT

import numpy as np
import xarray as xr
from canproc.processors.xarray_ops import to_array, to_dataset


# Mask a dataset below a given latitude with zeros
# (ie, <60S -> mask out Antarctica)
def mask_lat_lt(data: xr.Dataset | xr.DataArray, thresh: float):
    mask = data["lat"] >= thresh
    return data.where(mask, 0)


# Mask a dataset over glaciers
# note: a user-defined function is needed to expand depth to have
# the appropriate number of timesteps
def mask_glc(data: xr.Dataset | xr.DataArray, dpth: xr.Dataset | xr.DataArray, thresh: float):
    dpth_ext = to_array(dpth).data * np.ones(to_array(data).shape)
    mask_array = dpth_ext >= thresh
    mask = data.where(mask_array, 0)
    return mask


# Mask a dataset over latitude bands
def mask_lat_bnds(data: xr.Dataset | xr.DataArray, lat1: float, lat2: float):
    # data: xarray dataset containing grid specs to generate mask
    # lat1: northernmost latitude of masked band
    # lat2: southernmost latitude of masked band
    mask = to_array(data) * 0 + 1
    mask = mask.where((data.lat <= lat1) & (data.lat >= lat2), 0).rename("mask")
    return to_dataset(mask)

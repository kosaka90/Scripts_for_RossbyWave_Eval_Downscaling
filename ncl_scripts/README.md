# NCL Scripts Directory

This directory contains NCL (NCAR Command Language) scripts for processing the reanalysis and downscaling model data.


### 1. Process ERA-Interim data
Process raw cERA-Interim (6-hourly) data.

#### A. concat_ERAI_plevs.ncl

- Read raw 6-hourly pressure-level data from input directory
- Calculate daily average
- Write the daily-mean variables into monthly files in the netcdf format

#### B. concat_ERAI_sfc_daily.ncl

- Read raw 6-hourly surface/2D data from input directory
- Calculate daily statistics (avg, max, etc, available from NCL function **calculate_daily_values**)
- Write the daily-stats variables into yearly files in the netcdf format

### 2. Precess NA-CORDEX data

#### A. patch_LAMs2global.ncl

- Patch the regional model output (anomalies on the global cmip6_256x512_latlon grid) outside the model domain with ERA-Interim data
- Can apply smoothing at the lateral boundaries

### 3. Process CAM-MPAS data

#### A. concat_cammpas_day.ncl

- concatenate daily-mean CAM-MPAS output (created by nco_average2day.sh) to yearly timeseries files

#### B. concat_pinterp_cammpas_day.ncl

- Same as concat_cammpas_day.ncl, except that this script vertically interpolate 3D variables to a specified pressure level.

### 4. Analysis common to all data

#### A. calc_clim.ncl

- Calculate daily or seasonal mean/climatology from yearly concatenated files containing daily averages
- Also can calculate and save running-average for each day 
- Output saved on the data's native grid in the netcdf format

#### B. regrid_clim.ncl

- Regrid the climatology calculated and saved by calc_clim.ncl into the common global grid ("cmip6_256x512_latlon")
- For WRF and RegCM4, the U and V winds have to be regridded together because both u and v are necessary to be rotated to the Earth-relative coordinate from the velocities aligned on the x- and y-coordinates of their reginal curve-linear grids. To do this, the script calls a function regcm4_uvmet defined in myfunc_FACETS.ncl (see below).

#### C. regrid_dailyanom.ncl

- Read climatology (calculated by calc_clim.ncl) and daily-mean data (concatenated to yearly files) to calculate daily anomalies from the climatology.
- Apply band-pass filter to the anomalies
- Regrid the anomalies to the common global grid ("cmip6_256x512_latlon")
- For WRF and RegCM4, rotate the u and v winds

#### D. get_uv_kinematics_dca_clim.ncl

- Calculate kinematic variables from the climatological mean u and v winds: divergence, vorticity, divergent and rotational u and v winds, absolute vorticity, streamfunction, velocity potential, and stationary Rossby wave number.
- Can smooth the wind fields using spherical harmonics

#### E. prepro_Li2015_dca.ncl

- Read in monthly climatology of u and v winds, patch regional model data outside the domain with ERA-Interim data, and smooth using spherical harmonics

#### E. QGWvector_DCA_smsc.ncl

- Calculate the horizontal fluxes of wave activity (W-vector) by Takaya and Nakamura 2001
- Use the climatology geopotential height and anomalies of geopotential height as input
- Can smooth the wind fields using spherical harmonics (results not sensitive)

#### F. Wvec_cor_region.ncl

- Calculate lead/lag correlation between regional-average of W-vector divergence and other 2D variables, such as surface air temperature anomaly

#### G. calc_pctile_clim.ncl

- Get specified percentile values from timeseries on each grid box; e.g., 95th percentile of daily maximum temperature, which is used to diagnose heatwave events

#### H. diag_heatwave.ncl

- Diagnose heatwave from daily maximum surface temperature data and the 95th percentile from calc_pctile_clim.ncl



### Others

#### A. myfunc_FACETS.ncl

- Includes a function regcm4_uvmet that rotates u and v winds from the grid-relative to Earth-relative winds

#### B. calc_dailystats_wrf_rawdata.ncl

- Read in hourly raw WRF output, calculates daily mean, and write NA-CORDEX style time series files




## NCL Resources

- NCL Documentation: https://www.ncl.ucar.edu/
- NCL Examples: https://www.ncl.ucar.edu/Applications/

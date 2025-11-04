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

#### A. XXX.ncl

- Read raw 6-hourly pressure-level data from input directory
- Calculate daily average
- Write the daily-mean variables into monthly files in the netcdf format

### 3. Analysis common to all data

#### A. calc_clim.ncl

- Calculate daily or seasonal mean/climatology from yearly concatenated files containing daily averages
- Also can calculate and save running-average for each day 
- Output saved on the data's native grid in the netcdf format

#### B. regrid_clim.ncl

- Regrid the climatology calculated and saved by calc_clim.ncl into the common global grid ("cmip6_256x512_latlon")
- For WRF and RegCM4, the U and V winds have to be regridded together because they need to be rotated to the Earth-relative coordinate from the velocities alighned on the x- and y-coordinates of their reginal curve-linear grids

## NCL Resources

- NCL Documentation: https://www.ncl.ucar.edu/
- NCL Examples: https://www.ncl.ucar.edu/Applications/

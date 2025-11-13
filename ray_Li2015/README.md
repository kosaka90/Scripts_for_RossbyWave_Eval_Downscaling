# Ray Tracing Code Directory

This directory contains example scripts and input text files used to run the Rossby wave ray tracing program.
The references of the source codes are:

1.   Li, Y., J. Li, F. F. Jin, and S. Zhao, 2015: Interhemispheric propagation of stationary
              Rossby waves in the horizontally nonuniform background flow. J. Atmos. Sci., 72, 3233-3256.
2.   Zhao, S., J. Li, and Y. Li, 2015: Dynamics of an interhemispheric teleconnection across
               the critical latitude through a southerly duct during boreal winter. J. Climate, 28, 7437-7456.

The publicly available version of the source code is hosted at the Github by Yinan Yang:

https://github.com/yinan-codes/Rossby-wave-ray-tracing

The new Python version is described in this reference:

Yang, Y., & Li, J. (2025). Novel monsoon indices based on vector projection and directed angle for measuring the East Asian summer monsoon. Climate Dynamics, 63(5), 210. https://doi.org/10.1007/s00382-025-07696-7

### 1. Converting the input U and V winds from NetCDF to binary

This Fortran code is needed only for the older, Fotran version of the ray tracing code.
#### A. UVclim_netcdf2bin_cmdinput_nml.f90

- Fortran source code to convert climatology U and V data in NetCDF file to binary file format to be read by the ray tracing code

#### B. run_netcdf2bin.sh

- Compile and run the UVclim_netcdf2bin_cmdinput_nml program

#### C. netcdf2bin_namelist.nml

- Fortran namelist for run-time options of the UVclim_netcdf2bin_cmdinput_nml program

### 2. Scripts

#### A. run-batch_ERAI_06.sl

- Example batch script to run the ray tracing program on the NERSC Perlmutter system

#### B. ray_namelist_EPacific.nml

- Example namelist for the ray tracing program


### 3. Workflow

1. Create U and V climatological mean (monthly), saved in NetCDF format

2. Convert the U and V files from netCDF to binary format (run_netcdf2bin.sh): only needed for the older Fortran version)

3. Create a Fortran namelist for a specific source region and season/month (climatology)

   Need to define the source region (southwestern edge coordinate, number of source points, spacing between source points). e.g., ray_namelist_EPacific.nml

4. Run the ray tracing program

5. For plotting the probability of Rossby wave propagation at each grid point, run the Jupyter notebook process_ray-prob.ipynb

6. Use plotcases_ray-prob.ipynb to make contour plots of Rossby ray probability

7. Use plot_ray.ipynb to plot individual rays over a map

**(scripts/Jupyter notebooks for steps 5-7 are located in the jupyter directory)**

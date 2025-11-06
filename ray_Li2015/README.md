# Ray Tracing Code Directory

This directory contains the prototype source code and relevant scripts to run the Rossby wave ray tracing program.
The references of the source codes are:

1.   Li, Y., J. Li, F. F. Jin, and S. Zhao, 2015: Interhemispheric propagation of stationary
              Rossby waves in the horizontally nonuniform background flow. J. Atmos. Sci., 72, 3233-3256.
2.   Zhao, S., J. Li, and Y. Li, 2015: Dynamics of an interhemispheric teleconnection across
               the critical latitude through a southerly duct during boreal winter. J. Climate, 28, 7437-7456.

See the source code file (ray_rk4_nuniform_batch_nml.f90) for the copy right and contact information of the ray tracing code.

According to the copy right license, please do not distribute the modified source code ray_rk4_nuniform_batch_nml.f90

**See the python scripts for processing of the ray tracing output files**


### 1. Ray tracing code

#### A. bld_ray_pm.sh

- Compile the ray tracing code for the NERSC Perlmutter system

#### B. ray_rk4_nuniform_batch_nml.f90

- Fortran source code of the ray tracing program, written by Yanjie Li, Sen Zhao, and Jianping Li.
- Koichi Sakaguchi modified some of the I/O functionalities (NetCDF and Fortran namelist)

#### C. UVclim_netcdf2bin_cmdinput_nml.f90

- Fortran source code to convert climatology U and V data in NetCDF file to binary file format to be read by the ray tracing code

#### D. run_netcdf2bin.sh

- Compile and run the UVclim_netcdf2bin_cmdinput_nml program

#### E. netcdf2bin_namelist.nml

- Fortran namelist for run-time options of the UVclim_netcdf2bin_cmdinput_nml program

### 2. Scripts

#### A. run-batch_ERAI_06.sl

- Example batch script to run the ray tracing program on the NERSC Perlmutter system

#### B. ray_namelist_EPacific.nml

- Example namelist for the ray tracing program


### 3. Workflow

1. Create U and V climatological mean (monthly), saved in NetCDF format

2. Convert the U and V files from netCDF to binary format (run_netcdf2bin.sh)

3. Create a Fortran namelist for a specific source region and season/month (climatology)

   Need to define the source region (southwestern edge coordinate, number of source points, spacing between source points). e.g., ray_namelist_EPacific.nml

4. Run the ray tracing program

5. For plotting the probability of Rossby wave propagation at each grid point, run the Jupyter notebook process_ray-prob.ipynb

6. Use plotcases_ray-prob.ipynb to make contour plots of Rossby ray probability

7. Use plot_ray.ipynb to plot individual rays over a map

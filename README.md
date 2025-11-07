# Scripts for Rossby Wave Evaluation and Downscaling

This repository contains scripts and documentation for processing the NA-CORDEX model data and ERA-Interim reanalysis data for the diagnostics of climatological mean winds, Rossby wave wave activity flux, Rossby wave ray tracing, and visualization of these diagnostics as presented in the manuscript Sakaguchi et al., submitted to Geoscientific Model Development (GMD).

## Requirements

### Software Dependencies

- **NCL (NCAR Command Language)** 
  - Version 6.6.2 is used (Version 6.6.0 or higher recommended)
  - Download from: https://www.ncl.ucar.edu/
  - DOI: http://dx.doi.org/10.5065/D6WD3XH5

- **Python 3** 
  - Version 3.9.18 is used
  - Main packages used:
      - bottleneck
      - cartopy
      - ipykernel
      - jupyter
      - matplotlib
      - numpy
      - scipy
      - wrf-python
      - xarray

## Repository Structure

```
Scripts_for_RossbyWave_Eval_Downscaling/
├── jupyter/                       # Jupyter notebooks for analysis and visualization
│   ├── cont_mean_facets.ipynb     # Create contour plots of climatology variables
│   ├── plot_ray.ipynb             # Plot individual Rossby rays over a map
│   ├── plot_Wvector.ipynb         # Make contour and quiver plots for W-vector 
│   ├── plotcases_ray-prob.ipynb   # Contour plots of Rossby wave propagation probabilities
│   ├── process_ray-prob.ipynb     # Calculate Rossby wave ray statistics
│   └── README.md                  # Documentation for jupyter notebooks
├── ncl_scripts/                   
│   ├── calc_clim.ncl              # Calculate climatological means
│   ├── calc_dailystats_wrf_rawdata.ncl # Calculate daily statistics from WRF raw data
│   ├── calc_pctile_clim.ncl       # Calculate percentile climatology
│   ├── concat_cammpas_day.ncl     # Concatenate CAM-MPAS daily data
│   ├── concat_ERAI_plevs.ncl      # Concatenate ERA-Interim pressure level data
│   ├── concat_ERAI_sfc_daily.ncl  # Concatenate ERA-Interim surface daily data
│   ├── concat_pinterp_cammpas_day.ncl # Concatenate pressure-interpolated CAM-MPAS daily data
│   ├── diag_heatwave.ncl          # Diagnose heatwave conditions
│   ├── get_uv_kinematics_dca_clim.ncl # Get kinematic variables from climatology U and V
│   ├── mynclfunc_FACETS.ncl       # Custom NCL functions
│   ├── patch_LAMs2global.ncl      # Patch Limited Area Models to global grid
│   ├── prepro_Li2015_dca.ncl      # Preprocessing for Li2015 DCA analysis
│   ├── QGWvector_DCA_smsc.ncl     # Calculate quasi-geostrophic W-vector
│   ├── regrid_clim.ncl            # Regrid climatological data
│   ├── regrid_dailyanom.ncl       # Regrid daily anomaly data
│   ├── Wvec_cor_region.ncl        # W-vector correlation analysis
│   └── README.md                  # Documentation for NCL scripts
├── python_scripts/                
│   ├── facets_tools.py            # Tools and utilities for this analysis
│   └── README.md                  # Documentation for Python scripts
├── ray_Li2015/                    # Rossby wave ray tracing by Li et al. 2015
│   ├── code/                      # Fortran source code and build scripts
│   │   ├── bld_ray_pm.sh          # Build script for ray tracing code
│   │   ├── netcdf2bin_namelist.nml # Namelist for NetCDF to binary conversion
│   │   ├── ray_rk4_nuniform_batch_nml.f90 # Main ray tracing Fortran code
│   │   ├── run_netcdf2bin.sh      # Script to run NetCDF to binary conversion
│   │   └── UVclim_netcdf2bin_cmdinput_nml.f90 # UV climatology NetCDF to binary converter
│   ├── scripts/                   
│   │   ├── ray_namelist_EPacific.nml # Namelist configuration for Eastern Pacific example
│   │   └── run-batch_ERAI_06.sl   # Batch job script for ERA-Interim data on NERSC
│   └── README.md                  # Documentation for ray tracing workflow
└── README.md                      # This file
```

## Citation

If you use these scripts in your research, please cite:

```
[Citation information to be added upon publication]
```

## License

Creative Commons Attribution 4.0 International for all files except those under the ray_Li2015/ directory, which is under: 
Copyright (C) 2015, Yanjie Li, Sen Zhao, and Jianping Li

## Repository

https://github.com/kosaka90/Scripts_for_RossbyWave_Eval_Downscaling

## Contact

Koichi Sakaguchi (koichi.sakaguchi@pnnl.gov)

## Acknowledgments

This work is supported by the Department of Energy Office of Science award number DE-SC0016605, “A Framework for Improving Analysis and Modeling of Earth System and Intersectoral Dynamics at Regional Scales.”
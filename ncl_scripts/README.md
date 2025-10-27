# NCL Scripts Directory

This directory contains NCL (NCAR Command Language) scripts for processing climate model data.

## Expected Scripts

The main processing script (`process_climate_data.sh`) expects the following NCL scripts to be placed here:

### 1. process_raw_data.ncl
Process raw climate model output files.

**Expected functionality:**
- Read raw model data from input directory
- Perform quality control and data validation
- Regridding and interpolation if needed
- Save processed data in standard format

**Expected parameters (passed from bash script):**
- `input_dir` - Input data directory
- `output_dir` - Output directory for processed data
- `model_name` - Climate model name (e.g., "CMIP6")
- `experiment` - Experiment name (e.g., "historical")
- `variable` - Variable to process (e.g., "tas", "pr")
- `start_year` - Start year for analysis
- `end_year` - End year for analysis

### 2. calculate_rossby_waves.ncl
Calculate Rossby wave diagnostics and patterns.

**Expected functionality:**
- Compute wave number decomposition
- Calculate phase speeds and amplitudes
- Identify wave patterns and teleconnections
- Output wave diagnostic files

**Expected parameters:**
- `input_dir` - Directory containing processed data
- `output_dir` - Output directory for wave diagnostics
- `model_name` - Climate model name
- `start_year` - Start year for analysis
- `end_year` - End year for analysis

### 3. downscale_data.ncl
Perform statistical downscaling of climate variables.

**Expected functionality:**
- Apply downscaling algorithms
- Bias correction and calibration
- Generate high-resolution output
- Validate downscaled results

**Expected parameters:**
- `input_dir` - Directory containing processed data
- `output_dir` - Output directory for downscaled data
- `model_name` - Climate model name
- `variable` - Variable to downscale

## Usage

These scripts are called automatically by `process_climate_data.sh`. They can also be run manually:

```bash
ncl -Q 'input_dir="/path/to/input"' 'output_dir="/path/to/output"' process_raw_data.ncl
```

## NCL Resources

- NCL Documentation: https://www.ncl.ucar.edu/
- NCL Examples: https://www.ncl.ucar.edu/Applications/

# Scripts for Rossby Wave Evaluation and Downscaling

This repository contains scripts and documentation for processing climate model data, evaluating Rossby wave patterns, and performing downscaling analysis. These scripts accompany a manuscript to be submitted to Geoscientific Model Development (GMD).

## Overview

The scripts in this repository provide a complete workflow for:
- Processing raw climate model data from CMIP6 and other sources
- Calculating Rossby wave diagnostics and patterns
- Performing statistical downscaling of climate variables
- Generating comprehensive plots and visualizations

## Requirements

### Software Dependencies

- **NCL (NCAR Command Language)** - Required for climate data processing
  - Version 6.6.0 or higher recommended
  - Download from: https://www.ncl.ucar.edu/

- **Python 3** - Required for data analysis and visualization
  - Version 3.7 or higher recommended

### Python Packages

Required Python packages (install via pip or conda):
```bash
pip install numpy xarray matplotlib cartopy netCDF4 scipy pandas
```

Or using conda:
```bash
conda install numpy xarray matplotlib cartopy netCDF4 scipy pandas
```

## Repository Structure

```
Scripts_for_RossbyWave_Eval_Downscaling/
├── process_climate_data.sh       # Main bash template script
├── ncl_scripts/                   # NCL scripts for data processing
│   ├── process_raw_data.ncl       # Process raw climate model output
│   ├── calculate_rossby_waves.ncl # Calculate Rossby wave diagnostics
│   └── downscale_data.ncl         # Perform statistical downscaling
├── python_scripts/                # Python scripts for analysis and plotting
│   ├── analyze_data.py            # Analyze processed data
│   ├── generate_plots.py          # Generate standard plots
│   └── plot_rossby_waves.py       # Generate Rossby wave diagnostic plots
├── data/                          # Data directory
│   ├── input/                     # Input climate model data
│   └── output/                    # Processed output and results
│       ├── plots/                 # Generated plots
│       └── logs/                  # Processing logs
└── README.md                      # This file
```

## Usage

### Main Processing Script

The main bash template script `process_climate_data.sh` orchestrates the entire workflow:

```bash
./process_climate_data.sh [OPTIONS]
```

### Command Line Options

- `-h, --help` - Show help message
- `-m, --model MODEL` - Model name (default: CMIP6)
- `-e, --experiment EXP` - Experiment name (default: historical)
- `-v, --variable VAR` - Variable to process (default: tas - temperature)
- `-s, --start-year YEAR` - Start year for analysis (default: 1980)
- `--end-year YEAR` - End year for analysis (default: 2010)
- `--skip-raw` - Skip raw data processing
- `--skip-rossby` - Skip Rossby wave calculation
- `--skip-downscale` - Skip downscaling
- `--skip-plots` - Skip plot generation

### Example Usage

**Basic usage with defaults:**
```bash
./process_climate_data.sh
```

**Process specific model and time period:**
```bash
./process_climate_data.sh --model CMIP6 --experiment historical \
  --variable tas --start-year 1980 --end-year 2010
```

**Skip certain processing steps:**
```bash
./process_climate_data.sh --skip-downscale --skip-plots
```

**Using environment variables:**
```bash
export MODEL_NAME="CMIP6"
export EXPERIMENT="ssp585"
export VARIABLE="pr"
export START_YEAR=2020
export END_YEAR=2050
./process_climate_data.sh
```

## Script Descriptions

### Bash Template Script

**`process_climate_data.sh`** - Main orchestration script
- Configures processing parameters and directory structure
- Calls NCL scripts for climate data processing
- Calls Python scripts for analysis and visualization
- Provides error handling and logging
- Supports flexible configuration via command-line or environment variables

### NCL Scripts (Template)

The following NCL scripts should be placed in the `ncl_scripts/` directory:

1. **`process_raw_data.ncl`** - Process raw climate model output
   - Reads raw model data from input directory
   - Performs quality control and data validation
   - Regridding and interpolation if needed
   - Saves processed data in standard format

2. **`calculate_rossby_waves.ncl`** - Calculate Rossby wave diagnostics
   - Computes wave number decomposition
   - Calculates phase speeds and amplitudes
   - Identifies wave patterns and teleconnections
   - Outputs wave diagnostic files

3. **`downscale_data.ncl`** - Perform statistical downscaling
   - Applies downscaling algorithms
   - Bias correction and calibration
   - Generates high-resolution output
   - Validates downscaled results

### Python Scripts (Template)

The following Python scripts should be placed in the `python_scripts/` directory:

1. **`analyze_data.py`** - Analyze processed climate data
   - Statistical analysis of climate variables
   - Calculate trends and anomalies
   - Compute correlation and regression
   - Generate summary statistics

2. **`generate_plots.py`** - Generate standard visualization plots
   - Time series plots
   - Spatial maps and distributions
   - Comparison plots between models/observations
   - Diagnostic plots

3. **`plot_rossby_waves.py`** - Generate Rossby wave diagnostic plots
   - Wave number spectra
   - Phase space diagrams
   - Propagation patterns
   - Teleconnection maps

## Input Data

Place input climate model data in the `data/input/` directory. Supported formats:
- NetCDF (*.nc)
- GRIB (if NCL/Python tools support it)

Expected variables (examples):
- `tas` - Near-surface air temperature
- `pr` - Precipitation
- `ua` - Zonal wind
- `va` - Meridional wind
- `zg` - Geopotential height

## Output

All output files are saved in the `data/output/` directory:
- Processed data files (NetCDF format)
- Rossby wave diagnostic files
- Downscaled data files
- Generated plots (PNG, PDF formats)
- Processing logs

## Logging

All processing logs are saved in `data/output/logs/`:
- `process.log` - Main processing log with timestamps
- `ncl_*.log` - Individual NCL script logs
- `python_*.log` - Individual Python script logs

## Configuration

The main script uses the following default configuration:

```bash
MODEL_NAME=CMIP6           # Climate model name
EXPERIMENT=historical      # Experiment type
VARIABLE=tas              # Variable to process
START_YEAR=1980           # Start year
END_YEAR=2010             # End year
```

These can be overridden via command-line arguments or environment variables.

## Error Handling

The script includes comprehensive error handling:
- Checks for required dependencies (NCL, Python, packages)
- Validates directory structure
- Logs all operations with timestamps
- Exits gracefully on errors with informative messages
- Continues with warnings for optional steps

## Troubleshooting

**NCL not found:**
- Install NCL from https://www.ncl.ucar.edu/
- Ensure NCL is in your PATH

**Python package not found:**
- Install required packages: `pip install numpy xarray matplotlib cartopy netCDF4`

**Script not executable:**
- Run: `chmod +x process_climate_data.sh`

**No input data:**
- Place climate model data files in `data/input/` directory

## Citation

If you use these scripts in your research, please cite:

```
[Citation information to be added upon publication]
```

## License

[License information to be added]

## Contact

For questions or issues, please open an issue on the GitHub repository.

## Acknowledgments

These scripts accompany research submitted to Geoscientific Model Development (GMD).

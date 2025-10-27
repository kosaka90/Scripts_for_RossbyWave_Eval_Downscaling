# Python Scripts Directory

This directory contains Python scripts for analyzing processed climate data and generating visualizations.

## Expected Scripts

The main processing script (`process_climate_data.sh`) expects the following Python scripts to be placed here:

### 1. analyze_data.py
Analyze processed climate data and compute statistics.

**Expected functionality:**
- Statistical analysis of climate variables
- Calculate trends and anomalies
- Compute correlation and regression
- Generate summary statistics

**Expected command-line arguments:**
```
--input-dir DIR         Input directory with processed data
--output-dir DIR        Output directory for analysis results
--model MODEL           Climate model name
--variable VAR          Variable to analyze
--start-year YEAR       Start year for analysis
--end-year YEAR         End year for analysis
```

**Example usage:**
```bash
python3 analyze_data.py --input-dir data/output --output-dir data/output \
    --model CMIP6 --variable tas --start-year 1980 --end-year 2010
```

### 2. generate_plots.py
Generate standard visualization plots.

**Expected functionality:**
- Time series plots
- Spatial maps and distributions
- Comparison plots between models/observations
- Diagnostic plots

**Expected command-line arguments:**
```
--input-dir DIR         Input directory with processed data
--output-dir DIR        Output directory for plots
--model MODEL           Climate model name
--variable VAR          Variable to plot
--plot-type TYPE        Comma-separated plot types (e.g., "timeseries,spatial,diagnostics")
```

**Example usage:**
```bash
python3 generate_plots.py --input-dir data/output --output-dir data/output/plots \
    --model CMIP6 --variable tas --plot-type timeseries,spatial
```

### 3. plot_rossby_waves.py
Generate Rossby wave diagnostic plots.

**Expected functionality:**
- Wave number spectra
- Phase space diagrams
- Propagation patterns
- Teleconnection maps

**Expected command-line arguments:**
```
--input-dir DIR         Input directory with wave diagnostic data
--output-dir DIR        Output directory for plots
--model MODEL           Climate model name
--start-year YEAR       Start year for analysis
--end-year YEAR         End year for analysis
```

**Example usage:**
```bash
python3 plot_rossby_waves.py --input-dir data/output --output-dir data/output/plots \
    --model CMIP6 --start-year 1980 --end-year 2010
```

## Required Python Packages

All scripts should use the following standard packages:
- `numpy` - Numerical computations
- `xarray` - Working with labeled multi-dimensional arrays (NetCDF data)
- `matplotlib` - Plotting and visualization
- `cartopy` - Geographic plotting
- `netCDF4` - Reading NetCDF files
- `scipy` - Scientific computing
- `pandas` - Data manipulation

## Script Template

Here's a basic template for Python scripts in this directory:

```python
#!/usr/bin/env python3
"""
Script description here.
"""

import argparse
import sys
import numpy as np
import xarray as xr
import matplotlib.pyplot as plt

def main():
    parser = argparse.ArgumentParser(description='Script description')
    parser.add_argument('--input-dir', required=True, help='Input directory')
    parser.add_argument('--output-dir', required=True, help='Output directory')
    parser.add_argument('--model', required=True, help='Model name')
    # Add more arguments as needed
    
    args = parser.parse_args()
    
    # Your processing code here
    print(f"Processing data from {args.input_dir}")
    
    # Save results
    print(f"Saving results to {args.output_dir}")
    
    return 0

if __name__ == '__main__':
    sys.exit(main())
```

## Usage

These scripts are called automatically by `process_climate_data.sh`. They can also be run manually as shown in the examples above.

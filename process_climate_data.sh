#!/bin/bash
################################################################################
# Script: process_climate_data.sh
# Description: Template script for processing climate model data and generating
#              plots using NCL and Python scripts for Rossby Wave evaluation
#              and downscaling analysis
# Author: Scripts for RossbyWave Eval Downscaling
# Date: 2025
################################################################################

set -e  # Exit on error
set -u  # Exit on undefined variable

################################################################################
# Configuration Section
################################################################################

# Directories
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATA_DIR="${SCRIPT_DIR}/data"
INPUT_DIR="${DATA_DIR}/input"
OUTPUT_DIR="${DATA_DIR}/output"
PLOTS_DIR="${OUTPUT_DIR}/plots"
LOG_DIR="${OUTPUT_DIR}/logs"

# NCL Scripts Directory
NCL_SCRIPTS_DIR="${SCRIPT_DIR}/ncl_scripts"

# Python Scripts Directory
PYTHON_SCRIPTS_DIR="${SCRIPT_DIR}/python_scripts"

# Model Configuration
MODEL_NAME="${MODEL_NAME:-CMIP6}"
EXPERIMENT="${EXPERIMENT:-historical}"
VARIABLE="${VARIABLE:-tas}"  # temperature, precipitation, etc.
START_YEAR="${START_YEAR:-1980}"
END_YEAR="${END_YEAR:-2010}"

# Processing Options
PROCESS_RAW_DATA="${PROCESS_RAW_DATA:-true}"
CALCULATE_ROSSBY_WAVES="${CALCULATE_ROSSBY_WAVES:-true}"
DOWNSCALE_DATA="${DOWNSCALE_DATA:-true}"
GENERATE_PLOTS="${GENERATE_PLOTS:-true}"

################################################################################
# Utility Functions
################################################################################

# Print message with timestamp
log_message() {
    local msg
    msg="[$(date '+%Y-%m-%d %H:%M:%S')] $1"
    echo "$msg"
    # Only write to log file if LOG_DIR exists
    if [ -d "${LOG_DIR}" ]; then
        echo "$msg" >> "${LOG_DIR}/process.log"
    fi
}

# Error handling
error_exit() {
    log_message "ERROR: $1"
    exit 1
}

# Check if required directories exist
check_directories() {
    log_message "Checking directories..."
    
    mkdir -p "${INPUT_DIR}" || error_exit "Failed to create input directory"
    mkdir -p "${OUTPUT_DIR}" || error_exit "Failed to create output directory"
    mkdir -p "${PLOTS_DIR}" || error_exit "Failed to create plots directory"
    mkdir -p "${LOG_DIR}" || error_exit "Failed to create logs directory"
    mkdir -p "${NCL_SCRIPTS_DIR}" || log_message "Warning: NCL scripts directory not found"
    mkdir -p "${PYTHON_SCRIPTS_DIR}" || log_message "Warning: Python scripts directory not found"
    
    log_message "Directories checked successfully"
}

# Check if required tools are installed
check_dependencies() {
    log_message "Checking dependencies..."
    
    # Check for NCL
    if command -v ncl &> /dev/null; then
        log_message "NCL found: $(ncl -V 2>&1 | head -n 1)"
    else
        log_message "Warning: NCL not found. NCL scripts will be skipped."
    fi
    
    # Check for Python
    if command -v python3 &> /dev/null; then
        log_message "Python found: $(python3 --version)"
    else
        error_exit "Python3 is required but not found"
    fi
    
    # Check for required Python packages
    python3 -c "import numpy" 2>/dev/null || log_message "Warning: numpy not found"
    python3 -c "import xarray" 2>/dev/null || log_message "Warning: xarray not found"
    python3 -c "import matplotlib" 2>/dev/null || log_message "Warning: matplotlib not found"
    
    log_message "Dependencies checked"
}

################################################################################
# NCL Processing Functions
################################################################################

# Process raw climate model data
process_raw_data_ncl() {
    log_message "Processing raw climate model data with NCL..."
    
    local ncl_script="${NCL_SCRIPTS_DIR}/process_raw_data.ncl"
    
    if [ ! -f "${ncl_script}" ]; then
        log_message "Warning: NCL script not found: ${ncl_script}"
        return 1
    fi
    
    # Run NCL script with parameters
    ncl -Q \
        'input_dir="'${INPUT_DIR}'"' \
        'output_dir="'${OUTPUT_DIR}'"' \
        'model_name="'${MODEL_NAME}'"' \
        'experiment="'${EXPERIMENT}'"' \
        'variable="'${VARIABLE}'"' \
        'start_year='${START_YEAR} \
        'end_year='${END_YEAR} \
        "${ncl_script}" 2>&1 | tee -a "${LOG_DIR}/ncl_process_raw.log"
    
    if [ "${PIPESTATUS[0]}" -eq 0 ]; then
        log_message "Raw data processing completed successfully"
        return 0
    else
        error_exit "NCL raw data processing failed"
    fi
}

# Calculate Rossby wave diagnostics
calculate_rossby_waves_ncl() {
    log_message "Calculating Rossby wave diagnostics with NCL..."
    
    local ncl_script="${NCL_SCRIPTS_DIR}/calculate_rossby_waves.ncl"
    
    if [ ! -f "${ncl_script}" ]; then
        log_message "Warning: NCL script not found: ${ncl_script}"
        return 1
    fi
    
    # Run NCL script for Rossby wave analysis
    ncl -Q \
        'input_dir="'${OUTPUT_DIR}'"' \
        'output_dir="'${OUTPUT_DIR}'"' \
        'model_name="'${MODEL_NAME}'"' \
        'start_year='${START_YEAR} \
        'end_year='${END_YEAR} \
        "${ncl_script}" 2>&1 | tee -a "${LOG_DIR}/ncl_rossby_waves.log"
    
    if [ "${PIPESTATUS[0]}" -eq 0 ]; then
        log_message "Rossby wave calculation completed successfully"
        return 0
    else
        error_exit "NCL Rossby wave calculation failed"
    fi
}

# Perform downscaling
downscale_data_ncl() {
    log_message "Performing downscaling with NCL..."
    
    local ncl_script="${NCL_SCRIPTS_DIR}/downscale_data.ncl"
    
    if [ ! -f "${ncl_script}" ]; then
        log_message "Warning: NCL script not found: ${ncl_script}"
        return 1
    fi
    
    # Run NCL downscaling script
    ncl -Q \
        'input_dir="'${OUTPUT_DIR}'"' \
        'output_dir="'${OUTPUT_DIR}'"' \
        'model_name="'${MODEL_NAME}'"' \
        'variable="'${VARIABLE}'"' \
        "${ncl_script}" 2>&1 | tee -a "${LOG_DIR}/ncl_downscale.log"
    
    if [ "${PIPESTATUS[0]}" -eq 0 ]; then
        log_message "Downscaling completed successfully"
        return 0
    else
        error_exit "NCL downscaling failed"
    fi
}

################################################################################
# Python Processing Functions
################################################################################

# Analyze data with Python
analyze_data_python() {
    log_message "Analyzing data with Python..."
    
    local python_script="${PYTHON_SCRIPTS_DIR}/analyze_data.py"
    
    if [ ! -f "${python_script}" ]; then
        log_message "Warning: Python script not found: ${python_script}"
        return 1
    fi
    
    # Run Python analysis script
    python3 "${python_script}" \
        --input-dir "${OUTPUT_DIR}" \
        --output-dir "${OUTPUT_DIR}" \
        --model "${MODEL_NAME}" \
        --variable "${VARIABLE}" \
        --start-year ${START_YEAR} \
        --end-year ${END_YEAR} \
        2>&1 | tee -a "${LOG_DIR}/python_analyze.log"
    
    if [ "${PIPESTATUS[0]}" -eq 0 ]; then
        log_message "Python analysis completed successfully"
        return 0
    else
        error_exit "Python analysis failed"
    fi
}

# Generate plots with Python
generate_plots_python() {
    log_message "Generating plots with Python..."
    
    local python_script="${PYTHON_SCRIPTS_DIR}/generate_plots.py"
    
    if [ ! -f "${python_script}" ]; then
        log_message "Warning: Python script not found: ${python_script}"
        return 1
    fi
    
    # Run Python plotting script
    python3 "${python_script}" \
        --input-dir "${OUTPUT_DIR}" \
        --output-dir "${PLOTS_DIR}" \
        --model "${MODEL_NAME}" \
        --variable "${VARIABLE}" \
        --plot-type "timeseries,spatial,diagnostics" \
        2>&1 | tee -a "${LOG_DIR}/python_plots.log"
    
    if [ "${PIPESTATUS[0]}" -eq 0 ]; then
        log_message "Plot generation completed successfully"
        return 0
    else
        error_exit "Python plot generation failed"
    fi
}

# Generate Rossby wave plots
generate_rossby_plots_python() {
    log_message "Generating Rossby wave diagnostic plots with Python..."
    
    local python_script="${PYTHON_SCRIPTS_DIR}/plot_rossby_waves.py"
    
    if [ ! -f "${python_script}" ]; then
        log_message "Warning: Python script not found: ${python_script}"
        return 1
    fi
    
    # Run Python Rossby wave plotting script
    python3 "${python_script}" \
        --input-dir "${OUTPUT_DIR}" \
        --output-dir "${PLOTS_DIR}" \
        --model "${MODEL_NAME}" \
        --start-year ${START_YEAR} \
        --end-year ${END_YEAR} \
        2>&1 | tee -a "${LOG_DIR}/python_rossby_plots.log"
    
    if [ "${PIPESTATUS[0]}" -eq 0 ]; then
        log_message "Rossby wave plot generation completed successfully"
        return 0
    else
        error_exit "Python Rossby wave plot generation failed"
    fi
}

################################################################################
# Main Processing Pipeline
################################################################################

main() {
    log_message "========================================="
    log_message "Starting Climate Model Data Processing"
    log_message "========================================="
    log_message "Model: ${MODEL_NAME}"
    log_message "Experiment: ${EXPERIMENT}"
    log_message "Variable: ${VARIABLE}"
    log_message "Period: ${START_YEAR}-${END_YEAR}"
    log_message "========================================="
    
    # Setup
    check_directories
    check_dependencies
    
    # NCL Processing Steps
    if [ "${PROCESS_RAW_DATA}" = "true" ] && command -v ncl &> /dev/null; then
        process_raw_data_ncl || log_message "Warning: Raw data processing skipped or failed"
    fi
    
    if [ "${CALCULATE_ROSSBY_WAVES}" = "true" ] && command -v ncl &> /dev/null; then
        calculate_rossby_waves_ncl || log_message "Warning: Rossby wave calculation skipped or failed"
    fi
    
    if [ "${DOWNSCALE_DATA}" = "true" ] && command -v ncl &> /dev/null; then
        downscale_data_ncl || log_message "Warning: Downscaling skipped or failed"
    fi
    
    # Python Processing Steps
    analyze_data_python || log_message "Warning: Python analysis skipped or failed"
    
    # Plotting Steps
    if [ "${GENERATE_PLOTS}" = "true" ]; then
        generate_plots_python || log_message "Warning: Plot generation skipped or failed"
        generate_rossby_plots_python || log_message "Warning: Rossby wave plot generation skipped or failed"
    fi
    
    log_message "========================================="
    log_message "Processing completed!"
    log_message "========================================="
    log_message "Output directory: ${OUTPUT_DIR}"
    log_message "Plots directory: ${PLOTS_DIR}"
    log_message "Logs directory: ${LOG_DIR}"
    log_message "========================================="
}

################################################################################
# Script Execution
################################################################################

# Display usage information
usage() {
    cat << EOF
Usage: $0 [OPTIONS]

Template script for processing climate model data and generating plots.

Options:
    -h, --help              Show this help message
    -m, --model MODEL       Model name (default: CMIP6)
    -e, --experiment EXP    Experiment name (default: historical)
    -v, --variable VAR      Variable to process (default: tas)
    -s, --start-year YEAR   Start year (default: 1980)
    -e, --end-year YEAR     End year (default: 2010)
    --skip-raw              Skip raw data processing
    --skip-rossby           Skip Rossby wave calculation
    --skip-downscale        Skip downscaling
    --skip-plots            Skip plot generation

Environment Variables:
    MODEL_NAME              Model name
    EXPERIMENT              Experiment name
    VARIABLE                Variable to process
    START_YEAR              Start year for analysis
    END_YEAR                End year for analysis
    PROCESS_RAW_DATA        Process raw data (true/false)
    CALCULATE_ROSSBY_WAVES  Calculate Rossby waves (true/false)
    DOWNSCALE_DATA          Perform downscaling (true/false)
    GENERATE_PLOTS          Generate plots (true/false)

Example:
    $0 --model CMIP6 --experiment historical --variable tas --start-year 1980 --end-year 2010

EOF
    exit 0
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            usage
            ;;
        -m|--model)
            MODEL_NAME="$2"
            shift 2
            ;;
        -e|--experiment)
            EXPERIMENT="$2"
            shift 2
            ;;
        -v|--variable)
            VARIABLE="$2"
            shift 2
            ;;
        -s|--start-year)
            START_YEAR="$2"
            shift 2
            ;;
        --end-year)
            END_YEAR="$2"
            shift 2
            ;;
        --skip-raw)
            PROCESS_RAW_DATA="false"
            shift
            ;;
        --skip-rossby)
            CALCULATE_ROSSBY_WAVES="false"
            shift
            ;;
        --skip-downscale)
            DOWNSCALE_DATA="false"
            shift
            ;;
        --skip-plots)
            GENERATE_PLOTS="false"
            shift
            ;;
        *)
            echo "Unknown option: $1"
            usage
            ;;
    esac
done

# Run main processing
main

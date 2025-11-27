# SAFER Wearables Dataset Examples

This directory contains example notebooks and scripts demonstrating how to access, process, and analyze the SAFER Wearables Dataset.

## Overview

The SAFER Wearables Dataset contains physiological signals and questionnaire responses from a longitudinal study. These examples show common workflows for:

- Loading and exploring dataset metadata
- Processing wearable sensor data
- Analyzing questionnaire responses
- Performing basic statistical analyses
- Creating visualizations

## Getting Started

### Prerequisites

Ensure you have the required dependencies installed. From the repository root:

```bash
# Install the package with all dependencies
pip install -e ".[analysis]"

# Or install just the core dependencies
pip install pandas numpy matplotlib scipy seaborn jupyter ipywidgets
```

### Running the Examples

1. **Start Jupyter Notebook:**
   ```bash
   cd src/safer_wearables/examples
   jupyter notebook
   ```

2. **Open any of the example notebooks** in the `notebooks/` directory

3. **Update data paths:** Modify the data file paths in the notebooks to point to your local copy of the SAFER Wearables Dataset

## Example Notebooks

### Metadata analysis
- **Metadata Analysis**: Examine metadata: _participant characteristics, data coverage, and data characteristics_

### Other auto-generated suggestions
- **Basic Data Loading**: Load and explore the dataset structure
- **Data Quality Assessment**: Check for missing data and signal quality

### Signal Processing
- **Wearable Data Processing**: Process PPG, accelerometer, and other sensor signals
- **Signal Quality Analysis**: Assess signal quality and identify artifacts
- **Feature Extraction**: Extract physiological features from raw signals

### Questionnaire Analysis  
- **Response Analysis**: Analyze questionnaire responses and sentiment
- **Longitudinal Patterns**: Track changes over time
- **Statistical Analysis**: Perform basic statistical tests

### Visualization
- **Time Series Plots**: Visualize physiological signals over time
- **Summary Statistics**: Create summary plots and tables
- **Interactive Plots**: Use widgets for interactive data exploration

## Data Structure

_To be completed with details from Data Descriptor_


## Contributing Examples

If you create useful analysis examples:

1. Follow the existing notebook structure and documentation style
2. Include clear explanations of the analysis steps
3. Add appropriate error handling and data validation
4. Test with different subsets of the dataset
5. Submit a pull request with your contribution

## Support

For questions about the dataset or examples:
- Please see the accompanying 'Data Descriptor' paper, which describes the dataset in detail.
- File an issue in the main repository [issues page](https://github.com/peterhcharlton/safer-wearables/issues)

## Citation

If you use these examples or the SAFER Wearables Dataset in your research, please cite:

[Citation information will be added when the dataset is published]

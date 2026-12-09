# SAFER Wearables Code

This repository contains code used in the [SAFER Wearables Study](https://peterhcharlton.github.io/project/safer-wearables/):
- [Planning](./src/safer_wearables/planning/): Contains a notebook containing calculations used to plan and run the study.
- [Data Curation](./src/safer_wearables/data_curation/): Contains scripts used to curate the SAFER Wearables Dataset.
- [Data Processing](./src/safer_wearables/data_processing/): Contains scripts used to process the SAFER Wearables Dataset.
- [Data Validation](./src/safer_wearables/data_validation/): Contains scripts used for data validation, _i.e._ to explore the contents of the SAFER Wearables Dataset.
- [Data Visualisation](./src/safer_wearables/data_visualisation/): Contains scripts used to generate plots of data.
- [Data Analysis](./src/safer_wearables/data_analysis/): Contains scripts used for data analysis.
- [Examples](./src/safer_wearables/examples/): Contains example notebooks demonstrating how to access and process the SAFER Wearables Dataset.

Further details of each of these are provided in the README files in each directory.

The paths of data files are provided in the [config.py](./src/safer_wearables/utils/config.py) file.

## Quick Start for Dataset Users

To get started with the SAFER Wearables Dataset examples:

### 1. Environment Setup

**Option A: Install the package (recommended)**
```bash
# Clone the repository
git clone https://github.com/peterhcharlton/safer-wearables.git
cd safer-wearables

# Install the package with dependencies
pip install -e .

# For advanced analysis features
pip install -e ".[analysis]"
```

**Option B: Create a virtual environment**
```bash
# Create and activate virtual environment
python -m venv safer-wearables-env
source safer-wearables-env/bin/activate  # On Windows: safer-wearables-env\Scripts\activate

# Install dependencies
pip install pandas numpy matplotlib scipy seaborn jupyter ipywidgets
```

### 2. Running Examples

Navigate to the examples directory and start Jupyter:
```bash
cd src/safer_wearables/examples
jupyter notebook
```

### 3. Dependencies

Core dependencies:
- Python ≥3.9
- pandas ≥2.0.0
- numpy ≥1.20.0
- matplotlib ≥3.5.0
- scipy ≥1.7.0
- seaborn ≥0.11.0
- jupyter ≥1.0.0

Optional dependencies for advanced analysis:
- scikit-learn ≥1.0.0
- statsmodels ≥0.13.0
- pingouin ≥0.5.0
- neurokit2 ≥0.2.0
- wfdb ≥4.0.0
- xarray ≥2022.0.0
# Overview

This readme provides details of:
- [The SAFER Wearables Code](#safer-wearables-code)
- [The SAFER Wearables Dataset](#safer-wearables-dataset)

# SAFER Wearables Code

This repository contains code used in the [SAFER Wearables Study](https://peterhcharlton.github.io/project/safer-wearables/):
- [Planning](./src/safer_wearables/planning/): Contains a notebook containing calculations used to plan and run the study.
- [Data Curation](./src/safer_wearables/data_curation/): Contains scripts used to curate the SAFER Wearables Dataset.
- [Data Annotation](./src/safer_wearables/data_annotation/): Contains scripts used to annotate the SAFER Wearables Dataset.
- [Data Processing](./src/safer_wearables/data_processing/): Contains scripts used to process the SAFER Wearables Dataset.
- [Data Validation](./src/safer_wearables/data_validation/): Contains scripts used for data validation, _i.e._ to explore the contents of the SAFER Wearables Dataset.
- [Data Visualisation](./src/safer_wearables/data_visualisation/): Contains scripts used to generate plots of data.
- [Data Analysis](./src/safer_wearables/data_analysis/): Contains scripts used for data analysis.
- [Examples](./src/safer_wearables/examples/): Contains example notebooks demonstrating how to access and process the SAFER Wearables Dataset.

Further details of each of these are provided in the README files in each directory.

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

# SAFER Wearables Dataset

As well as the code stored in this repository, you will also need the SAFER Wearables Dataset.

This is currently available to approved users via onedrive as follows:
- [`signals_public`](https://universityofcambridgecloud-my.sharepoint.com/:f:/r/personal/pc657_cam_ac_uk/Documents/confidential_docs/safer_wearables/anon_dataset/signals_public?d=w9c2055eab88846df930eee4b05ada999&csf=1&web=1&e=dFKHW6): a folder containing the signal files and participant-level `sw_metadata.csv` file which will be made public
- [`signals_private`](https://universityofcambridgecloud-my.sharepoint.com/:f:/r/personal/pc657_cam_ac_uk/Documents/confidential_docs/safer_wearables/anon_dataset/signals_private?d=we988e65f0a6242e3bdf333a1bf5d736d&csf=1&web=1&e=r7LWbJ): a folder containing the signal files which will not be made public, but which will be made available privately to approved users.

Suggested workflow:
- Download the data (or at least some of it - e.g. data for a few sample subjects, or data for the signal(s) you will work with).
- Update the [`config.py`](./src/safer_wearables/utils/config.py) file with the paths of your downloaded data.

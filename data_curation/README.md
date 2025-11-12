# SAFER Wearables Dataset Curation

## Steps to curate the dataset

The steps taken to curate the SAFER Wearables Dataset were:
1. Download eCRF data from Qualtrics forms
2. Use `collate_qualtrics_exports.ipynb` to collate these into a single CSV file named `combined_SAFER_Wearables.csv`.
3. Use `analyse_qualtrics_exports.ipynb` to calculate participant characteristics using variables in `combined_SAFER_Wearables.csv` which aren't included in the public dataset.
4. Use `export_anon_dataset.ipynb` to load data from `combined_SAFER_Wearables.csv`, anonymise it, and export anonymous metadata in `safer_wearables_metadata.csv` (age, gender, AF status, questionnaire questions, sentiments expressed), as well as the `pulseonarr_recno` variable.

## Ensuring anonymity

The following steps were taken during data curation to ensure anonymity:
- Ages were binned into the following categories: 70-74; 75-79; 80-84; 85+ (in `export_anon_dataset.ipynb`).
- The subject ID (denoted `sw_id`) is a randomised, anonymous ID (from the Qualtrics eCRF).
- Variables which would increase the identifiability of subjects were eliminated, e.g. free-text variables, dates and days of week, health status variables (e.g. pacemaker status, hypertensive status, anticoagulation status, CVD status, ), and skin tone (in `export_anon_dataset.ipynb`).
- Non-participants (e.g. those who withdrew) were excluded (in `export_anon_dataset.ipynb`).
- Only the overall AF status is provided, and not the individual components used to calculate it (SAFER AF status and self-reported AF status during SAFER Wearables) (in `export_anon_dataset.ipynb`).
- GP Practice IDs are not provided (in `export_anon_dataset.ipynb`).
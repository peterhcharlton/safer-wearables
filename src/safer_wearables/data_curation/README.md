# SAFER Wearables Dataset Curation

## Steps to curate the dataset

The steps taken to curate the SAFER Wearables Dataset were:
1. Download eCRF data from the Qualtrics forms in CSV format.
2. Use `collate_qualtrics_exports.ipynb` to collate these CSVs into a single CSV file named `combined_SAFER_Wearables.csv`.
3. Use `export_anon_dataset.ipynb` to load data from `combined_SAFER_Wearables.csv`, anonymise it, and export anonymous metadata in `safer_wearables_metadata.csv` (age, gender, AF status, questionnaire questions, sentiments expressed), as well as the `pulseonarr_recno` variable. In addition, this creates `safer_wearables_links.csv`, a link between the original Study ID and the anonymous subject ID used in the dataset, `sw_id`.
4. Use `sw_import_wearable_data.m` to curate the signal data. This requires `combined_SAFER_Wearables.csv`, `safer_wearables_metadata.csv`, `safer_wearables_links.csv`, and the raw signal files.

## Ensuring anonymity

The following steps were taken during data curation (in `export_anon_dataset.ipynb`) to ensure anonymity:
- Ages were binned into the following categories: 70-74; 75-79; 80-84; 85+.
- Variables which would increase the identifiability of subjects were eliminated, e.g. free-text variables, dates and days of week, health status variables (e.g. pacemaker status, hypertensive status, anticoagulation status, CVD status, ), and skin tone.
- Non-participants (e.g. those who withdrew) were excluded.
- Only the overall AF status is provided, and not the individual components used to calculate it (SAFER AF status and self-reported AF status during SAFER Wearables).
- GP Practice IDs are not provided.

Also, the subject ID (denoted `sw_id`) is a randomised, anonymous ID (obtained from the Qualtrics eCRF).

# SAFER Wearables Dataset Curation

## Steps to curate the dataset

The steps taken to curate the SAFER Wearables Dataset were:
1. Download eCRF data from the Qualtrics forms in CSV format. This should be stored in the folder specified by `QUALTRICS_EXPORT_FOLDER` in `config.py`.
2. **Collate Qualtrics Data:** Use [`collate_qualtrics_exports.ipynb`](collate_qualtrics_exports.ipynb) to collate these CSVs into a single CSV file named `sw_combined.csv`.
3. **Anonymise Data:** Use [`export_anon_dataset.ipynb`](export_anon_dataset.ipynb) to load data from `sw_combined.csv`, anonymise it, and export anonymous metadata in `sw_metadata.csv`.
   - This exports: gender, AF status, questionnaire questions, sentiments expressed.
   - It also creates `sw_links.csv`, a link between the original Study ID and the anonymous subject ID used in the dataset, `sw_id`. It uses the hard-coded links from the Qualtrics forms for this.
4. **Curate Signal Data:** Use the MATLAB script `sw_import_wearable_data.m` to curate the signal data. This requires `sw_combined.csv`, `sw_metadata.csv`, `sw_links.csv`, and the raw signal files. _NB: The raw signal files from the PulseOn Arr device were unzipped using `unzip_pulseonarr_files.m` prior to curation._ This also produces an extended `sw_metadata.csv`, incorporating metadata about the raw signals, as well as the previous metadata.

## Ensuring anonymity

The following steps were taken during data curation (in `export_anon_dataset.ipynb`) to ensure anonymity:
- Ages were binned into the following categories: 70-74; 75-79; 80-84; 85+.
- Variables which would increase the identifiability of subjects were eliminated, e.g. free-text variables, dates and days of week, health status variables (e.g. pacemaker status, hypertensive status, anticoagulation status, CVD status, ), and skin tone.
- Non-participants (e.g. those who withdrew) were excluded.
- Only the overall AF status is provided, and not the individual components used to calculate it (SAFER AF status and self-reported AF status during SAFER Wearables).
- GP Practice IDs are not provided.

Also, the subject ID (denoted `sw_id`) is a randomised, anonymous ID (obtained from the Qualtrics eCRF).

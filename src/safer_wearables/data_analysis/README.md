# SAFER Wearables Analysis

## Summarising SAFER Wearables dataset

- **Characteristics obtained from identifiable data:** Use [`analyse_qualtrics_exports.ipynb`](./analyse_qualtrics_exports.ipynb) to calculate participant characteristics using variables in `sw_combined.csv`, including those which aren't included in the public dataset. _The `sw_combined.csv` file is obtained using `collate_qualtrics_exports.ipynb`, as detailed [here](../data_curation/README.md)._
- **Characteristics obtained from anonymous data:** Key characteristics of the anonymous SAFER Wearables dataset can be obtained from the metadata using `metadata_summary.py`.
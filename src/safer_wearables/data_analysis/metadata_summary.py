# Python script to summarize metadata for safer wearables dataset
# Want to implement the following:

# **Data characteristics**
# - [ ] Chestpatch ECG / ACC sampling freqs
# - [ ] No wristmonitor ECGs

from safer_wearables.utils.config import get_metadata_w_signals_path
import pandas as pd
def summarise_metadata():
    """Summarise the metadata for the safer wearables dataset."""
    print('\nSummarising metadata...\n')
    metadata_path = get_metadata_w_signals_path()
    df = pd.read_csv(metadata_path)

    summary = {}

    # Create mappings for categorical variables
    gender_mapping = {1: 'female', 2: 'male'}
    af_status_mapping = {0: 'no AF', 1: 'AF'}

    # Subject characteristics
    summary['no_subjects'] = len(df)
    summary['gender_distribution'] = df['gender'].map(gender_mapping).value_counts().to_dict()
    summary['af_status_distribution'] = df['AF_status'].map(af_status_mapping).value_counts().to_dict()
    # - print these
    print("Subject Characteristics:")
    print(" - No. Subjects:", summary['no_subjects'])
    print(" - Gender Distribution:", summary['gender_distribution'])
    print(" - AF Status Distribution:", summary['af_status_distribution'])

    # Data coverage
    summary['no_completed_questionnaire'] = df['Q_encouragement_friends_family'].notna().sum() # completed questionnaire if not empty
    summary['no_chestpatch_ecg'] = (df['chestpatch_durn_ecg'] > 0).sum() # has chestpatch ECG if greater than zero
    summary['no_chestpatch_acc'] = (df['chestpatch_durn_acc'] > 0).sum() # has chestpatch ACC if greater than zero
    summary['no_wristband_data'] = (df['wristband_durn'] > 0).sum() # has wristband data if greater than zero
    summary['no_wristmonitor_data'] = (df['wristmonitor_durn_monitoring'] > 0).sum() # has wristmonitor data if greater than zero
    # - print these
    print("Data Coverage:")
    print(" - No. Completed Questionnaire:", summary['no_completed_questionnaire'])
    print(" - No. Chestpatch ECG:", summary['no_chestpatch_ecg'])
    print(" - No. Chestpatch ACC:", summary['no_chestpatch_acc'])
    print(" - No. Wristband Data:", summary['no_wristband_data'])
    print(" - No. Wristmonitor Data:", summary['no_wristmonitor_data'])

    # Data characteristics
    summary['chestpatch_ecg_fs_distribution'] = df['chestpatch_fs_ecg'].value_counts().to_dict()
    summary['chestpatch_acc_fs_distribution'] = df['chestpatch_fs_acc'].value_counts().to_dict()
    # calculate median and IQR of df['wristmonitor_no_ecgs_complete']
    summary['wristmonitor_no_ecgs_complete_median'] = df['wristmonitor_no_ecgs_complete'].median()
    summary['wristmonitor_no_ecgs_complete_lq'] = df['wristmonitor_no_ecgs_complete'].quantile(0.25)
    summary['wristmonitor_no_ecgs_complete_uq'] = df['wristmonitor_no_ecgs_complete'].quantile(0.75)
    # - print these
    print("Data Characteristics:")
    print(" - Chestpatch ECG Sampling Frequency Distribution:", summary['chestpatch_ecg_fs_distribution'])
    print(" - Chestpatch ACC Sampling Frequency Distribution:", summary['chestpatch_acc_fs_distribution'])
    print(" - No. complete ECGs from wristmonitor, median (IQR):", summary['wristmonitor_no_ecgs_complete_median'],
          "(", summary['wristmonitor_no_ecgs_complete_lq'], " - ", summary['wristmonitor_no_ecgs_complete_uq'], ")")

if __name__ == "__main__":
    summarise_metadata()

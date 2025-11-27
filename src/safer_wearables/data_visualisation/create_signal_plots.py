# script to generate sample signal plots for subject sw_001.

from safer_wearables.utils.config import get_public_anon_dataset_folder, get_wristmonitor_ecg_subfolder
import os
import wfdb
import pandas as pd
def generate_signal_plots():
    """Generate signal plots."""
    print('\nGenerating signal plots...\n')

    # specify dataset folder
    dataset_folder = get_public_anon_dataset_folder()

    # select first subject
    sw_id = 'sw_001'

    # find filepath for wrist monitor ECG recording
    wristmonitorECG_subfolder_path = get_wristmonitor_ecg_subfolder(sw_id)
    wristmonitorECG_filepath = os.path.join(wristmonitorECG_subfolder_path, 'sw_001_wristmonitorECG_0056301_filt')

    # load data from WFDB format file
    record = wfdb.rdrecord(wristmonitorECG_filepath)

    # create plot of wrist monitor ECG recording
    wfdb.plot_wfdb(record=record, title='Wrist Monitor ECG Recording for Subject sw_001', time_units='seconds')


    return

if __name__ == "__main__":
    generate_signal_plots()
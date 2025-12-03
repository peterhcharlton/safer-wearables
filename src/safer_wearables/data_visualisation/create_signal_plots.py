# script to generate sample signal plots for subject sw_001.

from safer_wearables.utils.config import get_public_anon_dataset_folder, get_wristmonitor_ecg_subfolder
from safer_wearables.nk_pc.ecg_plot import ecg_plot
import os
import wfdb
import pandas as pd
import numpy as np
import neurokit2 as nk
import matplotlib.pyplot as plt
def generate_signal_plots():
    """Generate signal plots."""
    print('\nGenerating signal plots...\n')

    # specify dataset folder
    dataset_folder = get_public_anon_dataset_folder()

    # select subject and ECG
    sw_id = 'sw_002'
    ecg_start_time = '0061292'
    ecg_start_time = '0080666'
    #sw_id = 'sw_001'
    #ecg_start_time = '0056301'

    # find filepath for wrist monitor ECG recording
    wristmonitorECG_subfolder_path = get_wristmonitor_ecg_subfolder(sw_id)
    wristmonitorECG_filename = f"{sw_id}_wristmonitorECG_{ecg_start_time}"
    wristmonitorECG_filepath = os.path.join(wristmonitorECG_subfolder_path, wristmonitorECG_filename)

    # load data from WFDB format file
    record = wfdb.rdrecord(wristmonitorECG_filepath)
    ecg = record.p_signal[:,0]
    fs = record.fs

    # correct any inversion
    ecg, is_inverted = nk.ecg_invert(ecg, sampling_rate=fs, show=False)

    # select a specific time period
    start_time = 2  # in seconds
    duration = 10   # in seconds
    start_index = int(start_time * fs)
    end_index = int((start_time + duration) * fs)
    ecg = ecg[start_index:end_index]

    # create plot of wrist monitor ECG recording using Neurokit2
    signals, info = nk.ecg_process(ecg, sampling_rate=fs)
    ecg_plot(signals, info, method="signal_only")
    
    # Display the plot (required when running as script)
    plt.show()
    
    #wfdb.plot_wfdb(record=record, title='Wrist Monitor ECG Recording for Subject sw_001', time_units='seconds')

    return

if __name__ == "__main__":
    generate_signal_plots()
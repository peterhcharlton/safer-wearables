# script to generate sample signal plots for subject sw_001.

from safer_wearables.utils.config import get_public_anon_dataset_folder, get_wristmonitor_acc_subfolder, get_wristmonitor_ecg_subfolder, get_plots_folder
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

    # specify dataset folder (from which to get raw data)
    dataset_folder = get_public_anon_dataset_folder()

    # specify plots folder (in which to save plots)
    plots_folder = get_plots_folder()

    # plot wristmonitor ACC recording
    plot_wristmonitor_acc(dataset_folder, plots_folder)

    # plot wristmonitor ECG recording
    plot_wristmonitor_ecg(dataset_folder, plots_folder)

    
    
    return

def plot_wristmonitor_ecg(dataset_folder, plots_folder):

    # select subject and ECG
    sw_id = 'sw_002'
    ecg_start_time = '0080666'
    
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
    #start_time = 2  # in seconds
    #duration = 30   # in seconds
    #start_index = int(start_time * fs)
    #end_index = int((start_time + duration) * fs)
    #ecg = ecg[start_index:end_index]

    # create plot of wrist monitor ECG recording using Neurokit2
    # - process signal
    signals, info = nk.ecg_process(ecg, sampling_rate=fs)
    signals["ECG_Clean"] = nk.ecg_clean(ecg, sampling_rate=fs, method="biosppy")
    # - plot signal
    ecg_plot(signals, info, method="signal_only")
    ftsize = 14
    plt.ylabel("Wrist\nMonitor\nECG", rotation=0, labelpad=40, fontsize=ftsize)
    plt.xlabel("Time (seconds)", fontsize=ftsize)
    plt.xticks(fontsize=ftsize)
    ymin, ymax = plt.ylim()
    plt.ylim(-0.2, 0.2)
    plt.subplots_adjust(bottom=0.15)
    # - save to file
    filename = f"{wristmonitorECG_filename}_signal_plot.png"
    filepath = os.path.join(plots_folder, filename)
    plt.savefig(filepath, dpi=300)
    print(f"Plot saved to: {filepath}")

def plot_wristmonitor_acc(dataset_folder, plots_folder):

    # select subject and ECG
    sw_id = 'sw_001'
    file_start_time = '0035248'
    
    # find filepath for wrist monitor ECG recording
    subfolder_path = get_wristmonitor_acc_subfolder(sw_id)
    load_filename = f"{sw_id}_wristmonitorACC_{file_start_time}"
    load_filepath = os.path.join(subfolder_path, load_filename)

    # load data from WFDB format file
    record = wfdb.rdrecord(load_filepath)
    sig = record.p_signal[:,0]
    fs = record.fs

    # select a specific time period
    start_time = 0  # in seconds
    duration = 30   # in seconds
    start_index = int(start_time * fs)
    end_index = int((start_time + duration) * fs)
    sig = sig[start_index:end_index]

    # create plot of wrist monitor ACC recording
    # - process signal
    # - plot signal
    plt.figure(figsize=(15, 4))
    time_axis = np.linspace(0, len(sig) / fs, len(sig))
    plt.plot(time_axis, sig, color='blue')
    ftsize = 14
    plt.ylabel("Wrist\nMonitor\nACC", rotation=0, labelpad=40, fontsize=ftsize)
    plt.xlabel("Time (seconds)", fontsize=ftsize)
    plt.xticks(fontsize=ftsize)
    # - save to file
    save_filename = f"{load_filename}_signal_plot.png"
    save_filepath = os.path.join(plots_folder, save_filename)
    plt.savefig(save_filepath, dpi=300)
    print(f"Plot saved to: {save_filepath}")

if __name__ == "__main__":
    generate_signal_plots()
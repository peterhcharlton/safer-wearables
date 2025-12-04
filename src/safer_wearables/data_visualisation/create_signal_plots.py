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
    #plot_wristmonitor_ecg(dataset_folder, plots_folder)

    
    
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

    # select subject and signal file
    sw_id = 'sw_002'
    file_start_time = '0044379'
    
    # find filepath for this recording
    subfolder_path = get_wristmonitor_acc_subfolder(sw_id)
    load_filename = f"{sw_id}_wristmonitorACC_{file_start_time}"
    load_filepath = os.path.join(subfolder_path, load_filename)

    # obtain sampling frequency
    record_info = wfdb.rdheader(load_filepath)
    fs = record_info.fs

    # select a specific time period
    start_time = 60  # in seconds
    duration = 30   # in seconds
    start_index = int(start_time * fs)
    end_index = int((start_time + duration) * fs)
    
    # load data from WFDB format file
    record = wfdb.rdrecord(load_filepath, sampfrom=start_index, sampto=end_index)
    sig_names = record.sig_name
    rel_el = sig_names.index('Wrist ACCx')
    sig_x = record.p_signal[:,rel_el]
    rel_el = sig_names.index('Wrist ACCy')
    sig_y = record.p_signal[:,rel_el]
    rel_el = sig_names.index('Wrist ACCz')
    sig_z = record.p_signal[:,rel_el]
    fs = record.fs

    # create plot of wrist monitor ACC recording
    # - setup figure
    plt.figure(figsize=(15, 4))
    time_axis = np.linspace(0, len(sig_x) / fs, len(sig_x))
    # - plot three signals
    plt.plot(time_axis, sig_x, color='blue')
    plt.plot(time_axis, sig_y, color='orange')
    plt.plot(time_axis, sig_z, color='red')
    # - Add horizontal line at y=0
    plt.axhline(y=0, color='black', linestyle='-', linewidth=0.5, alpha=0.7)
    ftsize = 14
    plt.ylabel("Wrist\nMonitor\nAccelerometry\n(mg)", rotation=0, labelpad=30, fontsize=ftsize)
    plt.xlabel("Time (seconds)", fontsize=ftsize)
    plt.xticks(fontsize=ftsize)
    plt.yticks(fontsize=ftsize)
    # - Restrict x-axis to time range
    plt.xlim([time_axis[0], time_axis[-1]])
    # - Set y-limits with padding to avoid x-axis labels overlapping negative data
    y_min, y_max = plt.ylim()
    y_range = y_max - y_min
    plt.ylim(y_min - 0.1 * y_range, y_max + 0.05 * y_range)
    # - Legend
    plt.legend(['x-axis', 'y-axis', 'z-axis'], fontsize=ftsize, loc='lower right')
    # - Remove box
    plt.gca().spines["top"].set_visible(False)
    plt.gca().spines["right"].set_visible(False)
    # - Adjust spacing
    plt.subplots_adjust(bottom=0.15, top=0.95)
    # - save to file
    save_filename = f"{load_filename}_signal_plot.png"
    save_filepath = os.path.join(plots_folder, save_filename)
    plt.savefig(save_filepath, dpi=300)
    print(f"Plot saved to: {save_filepath}")

if __name__ == "__main__":
    generate_signal_plots()
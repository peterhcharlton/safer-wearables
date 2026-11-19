# script to generate sample signal plots for subject sw_001.

from safer_wearables.utils.config import get_public_anon_dataset_folder, get_wristmonitor_acc_subfolder, get_wristmonitor_ibi_subfolder, get_wristmonitor_ecg_subfolder, get_chest_ecg_subfolder, get_chest_acc_subfolder, get_wristband_subfolder, get_plots_folder, get_wristmonitor_ppg_subfolder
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

    # specify subject ID and start time
    sw_id = 'sw_002'
    start_time = '0080666' # must be the start of a wristmonitor ECG (i.e. a file identifier)
    durn = 33.4

    # plot wristband HR recording
    plot_wristband_hr(dataset_folder, plots_folder, sw_id, start_time, durn)

    # plot bittium faros ECG recording
    plot_chest_ecg(dataset_folder, plots_folder, sw_id, start_time, durn)

    # plot bittium faros ACC recording
    plot_chest_acc(dataset_folder, plots_folder, sw_id, start_time, durn)

    # plot wristmonitor IBI recording
    plot_wristmonitor_ibi(dataset_folder, plots_folder, sw_id, start_time, durn)

    # plot wristmonitor ACC recording
    plot_wristmonitor_acc(dataset_folder, plots_folder, sw_id, start_time, durn)

    # plot wristmonitor PPG recording
    plot_wristmonitor_ppg(dataset_folder, plots_folder, sw_id, start_time, durn)

    # plot wristmonitor ECG recording
    plot_wristmonitor_ecg(dataset_folder, plots_folder, sw_id, start_time)

    return

def plot_chest_ecg(dataset_folder, plots_folder, sw_id, start_time, durn):
    
    # find filepath for wrist monitor ECG recording
    subfolder_path = get_chest_ecg_subfolder(sw_id)
    files = os.listdir(subfolder_path)
    # Filter for .hea files
    hea_files = [f for f in files if f.endswith('.hea')]
    # if more than one file, then find file which starts before start_time
    file_start_time = None
    for file in hea_files:
        file_time = file.split('_')[-1].replace('.hea', '')
        if file_time <= start_time:
            file_start_time = file_time
        else:
            break
    if file_start_time is None:
        raise ValueError(f"No suitable chest ECG file found for subject {sw_id} before start time {start_time}.")

    # find filepath for this recording
    load_filename = f"{sw_id}_chestECG_{file_start_time}"
    load_filepath = os.path.join(subfolder_path, load_filename)

    # obtain sampling frequency
    record_info = wfdb.rdheader(load_filepath)
    fs = record_info.fs

    # select the start time
    rel_start_time = float(start_time) - float(file_start_time) # in seconds
    duration = float(durn)   # in seconds
    start_index = int(rel_start_time * fs)
    end_index = int((rel_start_time + duration) * fs)
    
    # load data from WFDB format file
    record = wfdb.rdrecord(load_filepath, sampfrom=start_index, sampto=end_index)
    sig_names = record.sig_name
    rel_el = sig_names.index('Chest ECG')
    sig = record.p_signal[:,rel_el]
    fs = record.fs

    # perform preprocessing
    # - correct any inversion
    sig, is_inverted = nk.ecg_invert(sig, sampling_rate=fs, show=False)
    # - filter signal
    sig = nk.ecg_clean(sig, sampling_rate=fs, method="biosppy")

    # create plot
    # - setup figure
    plt.figure(figsize=(15, 2.6))
    time_axis = np.linspace(0, len(sig) / fs, len(sig))
    # - plot signal
    plt.plot(time_axis, sig, color='blue')
    # - Add horizontal line at y=0
    plt.axhline(y=0, color='black', linestyle='-', linewidth=0.5, alpha=0.7)
    ftsize = 14
    plt.ylabel("Chest-patch\nECG", rotation=0, labelpad=30, fontsize=ftsize)
    plt.xlabel("Time (seconds)", fontsize=ftsize)
    plt.xticks(fontsize=ftsize)
    plt.yticks(fontsize=ftsize)
    # - Restrict x-axis to time range
    plt.xlim([time_axis[0], time_axis[-1]])
    # - Set y-limits with padding to avoid x-axis labels overlapping negative data
    y_min, y_max = plt.ylim()
    y_range = y_max - y_min
    plt.ylim(y_min - 0.05 * y_range, y_max + 0.05 * y_range)
    # - Remove box
    plt.gca().spines["top"].set_visible(False)
    plt.gca().spines["right"].set_visible(False)
    # - Adjust spacing
    plt.subplots_adjust(bottom=0.20, top=0.98)
    # - save to file
    save_filename = f"{load_filename}_signal_plot.png"
    save_filepath = os.path.join(plots_folder, save_filename)
    plt.savefig(save_filepath, dpi=300)
    print(f"Plot saved to: {save_filepath}")

    return

def plot_chest_acc(dataset_folder, plots_folder, sw_id, start_time, durn):
    
    # find filepath for recording
    subfolder_path = get_chest_acc_subfolder(sw_id)
    files = os.listdir(subfolder_path)
    # Filter for .hea files
    hea_files = [f for f in files if f.endswith('.hea')]
    # if more than one file, then find file which starts before start_time
    file_start_time = None
    for file in hea_files:
        file_time = file.split('_')[-1].replace('.hea', '')
        if file_time <= start_time:
            file_start_time = file_time
        else:
            break
    if file_start_time is None:
        raise ValueError(f"No suitable chest ACC file found for subject {sw_id} before start time {start_time}.")

    # find filepath for this recording
    load_filename = f"{sw_id}_chestACC_{file_start_time}"
    load_filepath = os.path.join(subfolder_path, load_filename)

    # obtain sampling frequency
    record_info = wfdb.rdheader(load_filepath)
    fs = record_info.fs

    # select the start time
    rel_start_time = float(start_time) - float(file_start_time) # in seconds
    duration = float(durn)   # in seconds
    start_index = int(rel_start_time * fs)
    end_index = int((rel_start_time + duration) * fs)
    
    # load data from WFDB format file
    record = wfdb.rdrecord(load_filepath, sampfrom=start_index, sampto=end_index)
    sig_names = record.sig_name
    rel_el = sig_names.index('Chest ACCx')
    sig_x = record.p_signal[:,rel_el]
    rel_el = sig_names.index('Chest ACCy')
    sig_y = record.p_signal[:,rel_el]
    rel_el = sig_names.index('Chest ACCz')
    sig_z = record.p_signal[:,rel_el]
    fs = record.fs

    # create plot of wrist monitor ACC recording
    # - setup figure
    plt.figure(figsize=(15, 2.6))
    time_axis = np.linspace(0, len(sig_x) / fs, len(sig_x))
    # - plot three signals
    plt.plot(time_axis, sig_x, color='blue')
    plt.plot(time_axis, sig_y, color='orange')
    plt.plot(time_axis, sig_z, color='red')
    # - Add horizontal line at y=0
    plt.axhline(y=0, color='black', linestyle='-', linewidth=0.5, alpha=0.7)
    ftsize = 14
    plt.ylabel("Chest-patch\nAccelerometry\n(mg)", rotation=0, labelpad=30, fontsize=ftsize)
    plt.xlabel("Time (seconds)", fontsize=ftsize)
    plt.xticks(fontsize=ftsize)
    plt.yticks(fontsize=ftsize)
    # - Restrict x-axis to time range
    plt.xlim([time_axis[0], time_axis[-1]])
    # - Set y-limits with padding to avoid x-axis labels overlapping negative data
    y_min, y_max = plt.ylim()
    y_range = y_max - y_min
    plt.ylim(y_min - 0.05 * y_range, y_max + 0.05 * y_range)
    # - Legend
    plt.legend(['x-axis', 'y-axis', 'z-axis'], fontsize=ftsize, loc='lower center')
    # - Remove box
    plt.gca().spines["top"].set_visible(False)
    plt.gca().spines["right"].set_visible(False)
    # - Adjust spacing
    plt.subplots_adjust(bottom=0.20, top=0.98)
    # - save to file
    save_filename = f"{load_filename}_signal_plot.png"
    save_filepath = os.path.join(plots_folder, save_filename)
    plt.savefig(save_filepath, dpi=300)
    print(f"Plot saved to: {save_filepath}")

    return

def plot_wristmonitor_ecg(dataset_folder, plots_folder, sw_id, start_time):
    
    # find filepath for wrist monitor ECG recording
    subfolder_path = get_wristmonitor_ecg_subfolder(sw_id)
    load_filename = f"{sw_id}_wristmonitorECG_{start_time}"
    load_filepath = os.path.join(subfolder_path, load_filename)

    # load data from WFDB format file
    record = wfdb.rdrecord(load_filepath)
    sig = record.p_signal[:,0]
    fs = record.fs

    # perform preprocessing
    # - correct any inversion
    sig, is_inverted = nk.ecg_invert(sig, sampling_rate=fs, show=False)
    # - filter signal
    sig = nk.ecg_clean(sig, sampling_rate=fs, method="biosppy")

    # create plot
    # - setup figure
    plt.figure(figsize=(15, 2.6))
    time_axis = np.linspace(0, len(sig) / fs, len(sig))
    # - plot signal
    plt.plot(time_axis, sig, color='blue')
    # - Add horizontal line at y=0
    plt.axhline(y=0, color='black', linestyle='-', linewidth=0.5, alpha=0.7)
    ftsize = 14
    plt.ylabel("Wrist\nMonitor\nECG", rotation=0, labelpad=30, fontsize=ftsize)
    plt.xlabel("Time (seconds)", fontsize=ftsize)
    plt.xticks(fontsize=ftsize)
    plt.yticks(fontsize=ftsize)
    # - Restrict x-axis to time range
    plt.xlim([time_axis[0], time_axis[-1]])
    # - Set y-limits with padding to wrap around smallest range over 5-second intervals
    y_range = np.inf # infinity
    for start_sec in range(0, int(time_axis[-1]), 5):
        end_sec = start_sec + 5
        mask = (time_axis >= start_sec) & (time_axis < end_sec)
        curr_y_min = np.min(sig[mask])
        curr_y_max = np.max(sig[mask])
        curr_y_range = curr_y_max - curr_y_min
        if curr_y_range < y_range:
            y_min = curr_y_min
            y_max = curr_y_max
            y_range = curr_y_range
    plt.ylim(y_min - 0.2 * y_range, y_max + 0.2 * y_range)
    # - Remove box
    plt.gca().spines["top"].set_visible(False)
    plt.gca().spines["right"].set_visible(False)
    # - Remove y-ticks and labels
    plt.yticks([])
    # - Adjust spacing
    plt.subplots_adjust(bottom=0.20, top=0.98)
    # - save to file
    save_filename = f"{load_filename}_signal_plot.png"
    save_filepath = os.path.join(plots_folder, save_filename)
    plt.savefig(save_filepath, dpi=300)
    print(f"Plot saved to: {save_filepath}")

    return

def plot_wristmonitor_acc(dataset_folder, plots_folder, sw_id, start_time, durn):

    # select signal file
    subfolder_path = get_wristmonitor_acc_subfolder(sw_id)
    files = os.listdir(subfolder_path)
    # Filter for .hea files
    hea_files = [f for f in files if f.endswith('.hea')]
    # if more than one file, then find file which starts before start_time
    file_start_time = None
    for file in hea_files:
        file_time = file.split('_')[-1].replace('.hea', '')
        if file_time <= start_time:
            file_start_time = file_time
        else:
            break
    if file_start_time is None:
        raise ValueError(f"No suitable ACC file found for subject {sw_id} before start time {start_time}.")

    # find filepath for this recording
    load_filename = f"{sw_id}_wristmonitorACC_{file_start_time}"
    load_filepath = os.path.join(subfolder_path, load_filename)

    # obtain sampling frequency
    record_info = wfdb.rdheader(load_filepath)
    fs = record_info.fs

    # select the start time
    rel_start_time = float(start_time) - float(file_start_time) # in seconds
    duration = float(durn)   # in seconds
    start_index = int(rel_start_time * fs)
    end_index = int((rel_start_time + duration) * fs)
    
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
    plt.figure(figsize=(15, 2.6))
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
    plt.ylim(y_min - 0.05 * y_range, y_max + 0.05 * y_range)
    # - Legend
    plt.legend(['x-axis', 'y-axis', 'z-axis'], fontsize=ftsize, loc='lower center')
    # - Remove box
    plt.gca().spines["top"].set_visible(False)
    plt.gca().spines["right"].set_visible(False)
    # - Adjust spacing
    plt.subplots_adjust(bottom=0.20, top=0.98)
    # - save to file
    save_filename = f"{load_filename}_signal_plot.png"
    save_filepath = os.path.join(plots_folder, save_filename)
    plt.savefig(save_filepath, dpi=300)
    print(f"Plot saved to: {save_filepath}")

def plot_wristmonitor_ppg(dataset_folder, plots_folder, sw_id, start_time, durn):

    # select signal file
    subfolder_path = get_wristmonitor_ppg_subfolder(sw_id)
    files = os.listdir(subfolder_path)
    # Filter for .hea files
    hea_files = [f for f in files if f.endswith('.hea')]
    # if more than one file, then find file which starts before start_time
    file_start_time = None
    for file in hea_files:
        file_time = file.split('_')[-1].replace('.hea', '')
        if file_time <= start_time:
            file_start_time = file_time
        else:
            break
    if file_start_time is None:
        raise ValueError(f"No suitable PPG file found for subject {sw_id} before start time {start_time}.")

    # find filepath for this recording
    load_filename = f"{sw_id}_wristmonitorPPG_{file_start_time}"
    load_filepath = os.path.join(subfolder_path, load_filename)

    # obtain sampling frequency
    record_info = wfdb.rdheader(load_filepath)
    fs = record_info.fs

    # select the start time
    rel_start_time = float(start_time) - float(file_start_time) # in seconds
    duration = float(durn)   # in seconds
    start_index = int(rel_start_time * fs)
    end_index = int((rel_start_time + duration) * fs)
    
    # load data from WFDB format file
    record = wfdb.rdrecord(load_filepath, sampfrom=start_index, sampto=end_index)
    sig_names = record.sig_name
    rel_el = sig_names.index('Wrist PPG')
    sig_x = record.p_signal[:,rel_el]
    fs = record.fs

    # create plot of wrist monitor PPG recording
    # - setup figure
    plt.figure(figsize=(15, 2.6))
    time_axis = np.linspace(0, len(sig_x) / fs, len(sig_x))
    # - plot three signals
    plt.plot(time_axis, sig_x, color='blue')
    # - Add horizontal line at y=0
    plt.axhline(y=0, color='black', linestyle='-', linewidth=0.5, alpha=0.7)
    ftsize = 14
    plt.ylabel("Wrist\nMonitor\nPPG\n", rotation=0, labelpad=30, fontsize=ftsize)
    plt.xlabel("Time (seconds)", fontsize=ftsize)
    plt.xticks(fontsize=ftsize)
    plt.yticks(ticks=None, labels=None)
    # - Restrict x-axis to time range
    plt.xlim([time_axis[0], time_axis[-1]])
    # - Set y-limits with padding to avoid x-axis labels overlapping negative data
    y_min, y_max = plt.ylim()
    y_range = y_max - y_min
    plt.ylim(y_min - 0.05 * y_range, y_max + 0.05 * y_range)
    # - Remove box
    plt.gca().spines["top"].set_visible(False)
    plt.gca().spines["right"].set_visible(False)
    # - Adjust spacing
    plt.subplots_adjust(bottom=0.20, top=0.98)
    # - save to file
    save_filename = f"{load_filename}_signal_plot.png"
    save_filepath = os.path.join(plots_folder, save_filename)
    plt.savefig(save_filepath, dpi=300)
    print(f"Plot saved to: {save_filepath}")

def plot_wristmonitor_ibi(dataset_folder, plots_folder, sw_id, start_time, durn):

    # select signal file
    subfolder_path = get_wristmonitor_ibi_subfolder(sw_id)
    
    # find filepath for this recording
    load_filename = f"{sw_id}_wristmonitorIBI.csv"
    load_filepath = os.path.join(subfolder_path, load_filename)

    # load table from CSV format file
    df = pd.read_csv(load_filepath)

    # extract relevant rows
    end_time = float(start_time) + float(durn)
    df = df[(df['Time (s)'] >= float(start_time)) & (df['Time (s)'] <= end_time)]
    
    # create plot of wrist monitor ACC recording
    # - setup figure
    plt.figure(figsize=(15, 2.6))
    # - plot signal
    plt.plot(df['Time (s)'], df['IBI (ms)'], color='blue')
    ftsize = 14
    plt.ylabel("Wrist\nMonitor\nInter-Beat\nInterval\n(ms)", rotation=0, labelpad=30, fontsize=ftsize)
    plt.xlabel("Time (seconds)", fontsize=ftsize)
    plt.xticks(fontsize=ftsize)
    plt.yticks(fontsize=ftsize)
    # - Restrict x-axis to time range
    plt.xlim([df['Time (s)'].iloc[0], df['Time (s)'].iloc[-1]])
    # - Set y-limits with padding to avoid x-axis labels overlapping negative data
    y_min, y_max = plt.ylim()
    y_range = y_max - y_min
    plt.ylim(y_min - 0.05 * y_range, y_max + 0.05 * y_range)
    # - Remove box
    plt.gca().spines["top"].set_visible(False)
    plt.gca().spines["right"].set_visible(False)
    # - Adjust spacing
    plt.subplots_adjust(bottom=0.20, top=0.98)
    # - save to file
    save_filename = f"{load_filename.replace('.csv', '')}_signal_plot.png"
    save_filepath = os.path.join(plots_folder, save_filename)
    plt.savefig(save_filepath, dpi=300)
    print(f"Plot saved to: {save_filepath}")

def plot_wristband_hr(dataset_folder, plots_folder, sw_id, start_time, durn):

    # select signal file
    subfolder_path = get_wristband_subfolder(sw_id)
    
    # find filepath for this recording
    load_filename = f"{sw_id}_wristband.csv"
    load_filepath = os.path.join(subfolder_path, load_filename)

    # load table from CSV format file
    df = pd.read_csv(load_filepath)

    # extract relevant rows
    end_time = float(start_time) + float(durn)
    df = df[(df['t_secs'] >= float(start_time)) & (df['t_secs'] <= end_time)]
    
    # create plot of wrist monitor ACC recording
    # - setup figure
    plt.figure(figsize=(15, 2.6))
    # - plot signal
    plt.plot(df['t_secs'], df['hr_bpm'], color='blue')
    ftsize = 14
    plt.ylabel("Wristband\nHeart\nRate\n(bpm)", rotation=0, labelpad=30, fontsize=ftsize)
    plt.xlabel("Time (seconds)", fontsize=ftsize)
    plt.xticks(fontsize=ftsize)
    plt.yticks(fontsize=ftsize)
    # - Restrict x-axis to time range
    plt.xlim([df['t_secs'].iloc[0], df['t_secs'].iloc[-1]])
    # - Set y-limits with padding to avoid x-axis labels overlapping negative data
    y_min, y_max = plt.ylim()
    y_range = y_max - y_min
    plt.ylim(y_min - 0.05 * y_range, y_max + 0.05 * y_range)
    # - Remove box
    plt.gca().spines["top"].set_visible(False)
    plt.gca().spines["right"].set_visible(False)
    # - Adjust spacing
    plt.subplots_adjust(bottom=0.20, top=0.98)
    # - save to file
    save_filename = f"{load_filename.replace('.csv', '')}_signal_plot.png"
    save_filepath = os.path.join(plots_folder, save_filename)
    plt.savefig(save_filepath, dpi=300)
    print(f"Plot saved to: {save_filepath}")

if __name__ == "__main__":
    generate_signal_plots()
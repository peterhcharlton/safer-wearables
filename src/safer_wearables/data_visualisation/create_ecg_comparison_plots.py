# script to generate sample signal plots for subject sw_001.

from safer_wearables.utils.config import get_public_anon_dataset_folder, get_wristmonitor_acc_subfolder, get_wristmonitor_ibi_subfolder, get_wristmonitor_ecg_subfolder, get_chest_ecg_subfolder, get_chest_acc_subfolder, get_wristband_subfolder, get_plots_folder
from safer_wearables.utils.loaders import load_signal
from safer_wearables.nk_pc.ecg_plot import ecg_plot
import os
import wfdb
import pandas as pd
import numpy as np
import neurokit2 as nk
import matplotlib.pyplot as plt
import scipy.signal as signal
def create_ecg_comparison_plots():
    """Create ECG comparison plots."""
    print('\nCreating ECG comparison plots...\n')

    # settings
    wristmonitor_ecg_durn = 33.4
    buffer = 60  # in secs
    ds_fs = 250
    
    # specify dataset folder (from which to get raw data)
    dataset_folder = get_public_anon_dataset_folder()

    # specify plots folder (in which to save plots)
    plots_folder = get_plots_folder()

    # specify subject ID and start time
    sw_id = ['sw_001', 'sw_002']
    start_time = ['0215019', '0080666'] # must be the start of a wristmonitor ECG (i.e. a file identifier)
    labels = ['AF', 'non-AF']
    
    for comparison_no in range(len(sw_id)):

        current_sw_id = sw_id[comparison_no]
        current_start_time = start_time[comparison_no]

        # load wristmonitor ECG
        wristmonitor_ecg = load_signal(current_sw_id, 'wristmonitor_ecg', current_start_time)

        # load chest ECG (including 1min either side of wristmonitor ECG)
        current_start_time = int(current_start_time) - buffer
        durn = buffer + wristmonitor_ecg_durn + buffer
        chest_ecg = load_signal(current_sw_id, 'chest_ecg', current_start_time, durn)

        # pre-process ECGs
        ecg_types = ['wristmonitor_ecg', 'chest_ecg']
        for ecg_type_no in range(len(ecg_types)):

            curr_ecg_name = ecg_types[ecg_type_no]
            curr_ecg = wristmonitor_ecg if curr_ecg_name == 'wristmonitor_ecg' else chest_ecg

            # downsample signals to same sampling freq (e.g. 250 Hz), using decimation
            curr_ecg = downsample_sig(curr_ecg, ds_fs)

            # filter signals (e.g. 0.67-40 Hz)
            curr_ecg = bpf_sig(curr_ecg)

            # invert signals if required
            curr_ecg = invert_sig(curr_ecg)

            # normalise signals
            curr_ecg = normalise_sig(curr_ecg)

            # store pre-processed signal
            if curr_ecg_name == 'wristmonitor_ecg':
                wristmonitor_ecg = curr_ecg
            else:
                chest_ecg = curr_ecg

        # time-align signals (by finding lag with max correlation between signals)
        #wristmonitor_ecg = time_align_signals(wristmonitor_ecg, chest_ecg)

        # plot signals (e.g. 10 sec window, centred on middle of wristmonitor ECG)
        do_comparison_plot(wristmonitor_ecg, chest_ecg, current_sw_id)

    return



def load_wristmonitor_ecg(sw_id, start_time):

    # find filepath for wrist monitor ECG recording
    subfolder_path = get_wristmonitor_ecg_subfolder(sw_id)
    load_filename = f"{sw_id}_wristmonitorECG_{start_time}"
    load_filepath = os.path.join(subfolder_path, load_filename)

    # load data from WFDB format file
    record = wfdb.rdrecord(load_filepath)
    sig = record.p_signal[:,0]
    fs = record.fs

    # store in single variable
    wristmonitor_ecg["sig"] = sig
    wristmonitor_ecg["fs"] = fs
    wristmonitor_ecg["start_time"] = start_time

    return wristmonitor_ecg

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
    plt.figure(figsize=(15, 3))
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
    plt.subplots_adjust(bottom=0.15, top=0.95)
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
    plt.figure(figsize=(15, 3))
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
    plt.subplots_adjust(bottom=0.15, top=0.95)
    # - save to file
    save_filename = f"{load_filename}_signal_plot.png"
    save_filepath = os.path.join(plots_folder, save_filename)
    plt.savefig(save_filepath, dpi=300)
    print(f"Plot saved to: {save_filepath}")

    return


def downsample_sig(sig_dict, target_fs):
    """Downsample a signal to a target sampling frequency using decimation."""
    
    # Downsample the signal using decimation
    downsampled_sig = nk.signal_resample(
        sig_dict["sig"], 
        sampling_rate=sig_dict["fs"], 
        desired_sampling_rate=target_fs, 
        method="interpolation"
    )
    
    # Update the signal dictionary
    sig_dict["sig"] = downsampled_sig
    sig_dict["fs"] = target_fs

    return sig_dict


def bpf_sig(sig_dict):
    
    # Apply bandpass filter using neurokit
    #filtered_sig = nk.ecg_clean(sig_dict["sig"], sampling_rate=sig_dict["fs"], method="biosppy")

    # Apply bandpass filter using scipy's butterworth filter
    high_cutoff = 0.67  # Hz
    low_cutoff = 35.0  # Hz
    b, a = signal.butter(3, [high_cutoff, low_cutoff], btype='bandpass', fs=sig_dict["fs"])
    filtered_sig = signal.filtfilt(b, a, sig_dict["sig"])

    # Update the signal dictionary
    sig_dict["sig"] = filtered_sig
    sig_dict["fs"] = sig_dict["fs"]

    return sig_dict


def normalise_sig(sig_dict):

    sig_dict["sig"] = nk.standardize(sig_dict["sig"], robust=True)

    return sig_dict


def invert_sig(sig_dict):

    sig_dict["sig"] = nk.ecg_invert(sig_dict["sig"], sampling_rate=sig_dict["fs"])[0]

    return sig_dict


def time_align_signals(wristmonitor_ecg, chest_ecg):
    """Time-align two ECG signals by finding the lag with maximum correlation.

    The chest ECG is treated as the master reference, and the wrist-monitor
    signal is shifted to align with it.

    Args:
        wristmonitor_ecg (dict): Dictionary containing the wrist-monitor ECG
            signal and metadata, including the signal ("sig"), sampling
            frequency ("fs"), and the start time ("start_time").
        chest_ecg (dict): Dictionary containing the chest ECG signal and
            metadata.

    Returns:
        dict: Updated wristmonitor_ecg dictionary with the time-aligned signal.
    """

    if wristmonitor_ecg["fs"] != chest_ecg["fs"]:
        raise ValueError("Sampling frequencies of the two signals must be the same for time alignment.")

    wrist_sig = np.asarray(wristmonitor_ecg["sig"], dtype=float)
    chest_sig = np.asarray(chest_ecg["sig"], dtype=float)

    # Work with the common length to avoid indexing errors.
    common_len = min(len(wrist_sig), len(chest_sig))
    wrist_sig = wrist_sig[:common_len]
    chest_sig = chest_sig[:common_len]

    # Remove DC offset and scale to unit variance for a more stable correlation.
    wrist_sig = wrist_sig - np.mean(wrist_sig)
    chest_sig = chest_sig - np.mean(chest_sig)
    wrist_sig = wrist_sig / (np.std(wrist_sig) + 1e-12)
    chest_sig = chest_sig / (np.std(chest_sig) + 1e-12)

    # Compute the cross-correlation over a limited lag range.
    max_lag_samples = min(common_len // 2, int(2 * wristmonitor_ecg["fs"]))
    corr_values = []
    lag_samples = []
    for lag in range(-max_lag_samples, max_lag_samples + 1):
        if lag >= 0:
            shifted_wrist = np.pad(wrist_sig, (lag, 0), mode="constant")[:common_len]
        else:
            shifted_wrist = np.pad(wrist_sig, (0, -lag), mode="constant")[-lag:common_len + (-lag)]
            shifted_wrist = shifted_wrist[:common_len]

        corr = np.corrcoef(chest_sig, shifted_wrist)[0, 1]
        corr_values.append(corr)
        lag_samples.append(lag)

    best_idx = int(np.argmax(corr_values))
    best_lag = lag_samples[best_idx]

    # Apply the lag shift to the wrist signal.
    if best_lag >= 0:
        aligned_wrist_sig = np.pad(wrist_sig, (best_lag, 0), mode="constant")[:common_len]
    else:
        aligned_wrist_sig = np.pad(wrist_sig, (0, -best_lag), mode="constant")[-best_lag:common_len + (-best_lag)]
        aligned_wrist_sig = aligned_wrist_sig[:common_len]

    wristmonitor_ecg["sig"] = aligned_wrist_sig
    wristmonitor_ecg["lag_samples"] = best_lag
    wristmonitor_ecg["lag_seconds"] = best_lag / wristmonitor_ecg["fs"]

    return wristmonitor_ecg


def do_comparison_plot(wristmonitor_ecg, chest_ecg, sw_id):
    """Create a comparison plot with two vertically stacked ECG signals."""

    # checks
    if wristmonitor_ecg["fs"] != chest_ecg["fs"]:
        raise ValueError("Sampling frequencies of the two signals must be the same for comparison.")

    # setup
    y_axis_lims = [-5, 15]
    durn = 10  # duration of plot in seconds
    start_buffer = 5
    n_samples = int(durn * wristmonitor_ecg["fs"])
    start_buffer_samples = int(start_buffer * wristmonitor_ecg["fs"])
    fig, axes = plt.subplots(2, 1, figsize=(15, 6), sharex=True)

    # plot each signal in turn
    sigs = [wristmonitor_ecg, chest_ecg]
    curr_axis_no = 0
    for sig in sigs:
        
        # truncate
        sig["sig"] = sig["sig"][start_buffer_samples:start_buffer_samples + n_samples]

        # make time axis
        time_axis = np.arange(n_samples) / sig["fs"]

        # make subplot
        axes[curr_axis_no].plot(time_axis, sig["sig"], color='tab:blue', linewidth=1)
        axes[curr_axis_no].axhline(0, color='black', linestyle='-', linewidth=0.5, alpha=0.7)
        axes[curr_axis_no].set_ylabel(sig["name"], fontsize=14)
        #axes[curr_axis_no].set_title('ECG comparison', fontsize=15)
        axes[curr_axis_no].tick_params(axis='both', labelsize=12)
        axes[curr_axis_no].spines['top'].set_visible(False)
        axes[curr_axis_no].spines['right'].set_visible(False)
        axes[curr_axis_no].set_ylim(y_axis_lims)
        axes[curr_axis_no].grid(True, which='major', axis='x', linestyle='--', linewidth=0.5, alpha=0.7)
        axes[curr_axis_no].set_xticks(np.arange(0, durn + 1, 2))
        axes[curr_axis_no].xaxis.set_minor_locator(plt.MultipleLocator(1))
        axes[curr_axis_no].grid(True, which='minor', axis='x', linestyle='--', linewidth=0.4, alpha=0.5)
        # remove y-ticks
        axes[curr_axis_no].set_yticks([])

        # - specific to second plot
        if curr_axis_no == 1:
            axes[curr_axis_no].set_xlabel('Time (seconds)', fontsize=14)

        curr_axis_no += 1

    # - Adjust spacing
    plt.subplots_adjust(bottom=0.15, top=0.95)

    plt.tight_layout()
    #plt.show()

    # save to disk
    save_filename = f"ecg_comparison_plot_{sw_id}_{wristmonitor_ecg['start_time']}.png"
    save_filepath = os.path.join(get_plots_folder(), save_filename)
    plt.savefig(save_filepath, dpi=300)
    print(f"Plot saved to: {save_filepath}")

    return


if __name__ == "__main__":
    create_ecg_comparison_plots()
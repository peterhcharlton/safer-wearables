
import os
from statsmodels import duration
import wfdb
from safer_wearables.utils.config import get_wristmonitor_acc_subfolder, get_wristmonitor_ibi_subfolder, get_wristmonitor_ecg_subfolder, get_chest_ecg_subfolder, get_chest_acc_subfolder, get_wristband_subfolder

def load_signal(sw_id, signal_type, start_time, durn=None):
    """Load a signal of a given type for a given subject and time range."""
    if signal_type == 'wristmonitor_ecg':
        # find filepath for wrist monitor ECG recording
        subfolder_path = get_wristmonitor_ecg_subfolder(sw_id)
        # create filename
        load_filename = f"{sw_id}_wristmonitorECG_{start_time}"
        # specify signal name in file
        rel_sig_name = 'ECG lead I (raw)'
        # specify duration
        durn = None  # duration is not needed for wrist monitor ECG
        rel_start_time = None
        # specify name for output
        output_name = 'Wrist Monitor ECG'
    elif signal_type == 'chest_ecg':
        # find filepath for chest ECG recording
        subfolder_path = get_chest_ecg_subfolder(sw_id)
        files = os.listdir(subfolder_path)
        # Filter for .hea files
        hea_files = [f for f in files if f.endswith('.hea')]
        # if more than one file, then find file which starts before start_time
        file_start_time = None
        for file in hea_files:
            file_time = file.split('_')[-1].replace('.hea', '')
            if int(file_time) <= start_time:
                file_start_time = file_time
            else:
                break
        if file_start_time is None:
            raise ValueError(f"No suitable chest ECG file found for subject {sw_id} before start time {start_time}.")

        # create filename
        load_filename = f"{sw_id}_chestECG_{file_start_time}"
        # specify signal name in file
        rel_sig_name = 'Chest ECG'
        # select the start time
        rel_start_time = float(start_time) - float(file_start_time) # in seconds
        # specify duration
        durn = float(durn)   # in seconds
        # specify name for output
        output_name = 'Chest ECG'
        
    else:
        raise ValueError(f"Unknown signal type: {signal_type}")
    
    # construct load filepath
    load_filepath = os.path.join(subfolder_path, load_filename)

    # check file exists
    if not os.path.exists(load_filepath + '.hea'):
        raise FileNotFoundError(f"File not found: {load_filepath}.hea")

    # obtain sampling frequency
    record_info = wfdb.rdheader(load_filepath)
    fs = record_info.fs
    # find start and end indices
    if rel_start_time and durn:
        sampfrom = int(rel_start_time * fs)
        sampto = int((rel_start_time + durn) * fs)
    else:
        sampfrom = None
        sampto = None

    # load data from WFDB format file
    if sampfrom:
        record = wfdb.rdrecord(load_filepath, sampfrom=sampfrom, sampto=sampto)
    else:
        record = wfdb.rdrecord(load_filepath)
    # extract relevant signal
    sig_names = record.sig_name
    if rel_sig_name in sig_names:
        rel_el = sig_names.index(rel_sig_name)
    else:
        raise ValueError(f"Signal name {rel_sig_name} not found in record {load_filepath}. Available signals: {sig_names}")
    sig = record.p_signal[:,rel_el]
    fs = record.fs

    # construct variable containing signal and metadata
    loaded_signal = {
        "sig": sig,
        "fs": fs,
        "start_time": start_time,
        "name": output_name,
    }
    
    return loaded_signal
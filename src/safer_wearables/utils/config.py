import os

# Common configuration for SAFER Wearables project
ROOT_FOLDER = '/Users/petercharlton/Library/CloudStorage/OneDrive-UniversityofCambridge/confidential_docs/safer_wearables/'
ROOT_FOLDER = '/Users/petercharlton/Desktop/temp/safer_wearables_dataset/'

# Filenames
FILENAME_COMBINED_CSV = 'sw_combined.csv'
FILENAME_METADATA = 'sw_metadata.csv'
FILENAME_METADATA_W_SIGNALS = 'sw_metadata.csv'
FILENAME_LINKS = 'sw_links.csv'

# Derived folder paths
QUALTRICS_EXPORT_FOLDER = os.path.join(ROOT_FOLDER, 'qualtrics_exports')
ANON_DATASET_FOLDER = os.path.join(ROOT_FOLDER, 'anon_dataset')
PUBLIC_ANON_DATASET_FOLDER = os.path.join(ANON_DATASET_FOLDER, 'signals_public')
PRIVATE_ANON_DATASET_FOLDER = os.path.join(ANON_DATASET_FOLDER, 'signals_private')
PLOTS_FOLDER = os.path.join(ANON_DATASET_FOLDER, 'plots')

# Derived file paths
FILEPATH_COMBINED_CSV = os.path.join(QUALTRICS_EXPORT_FOLDER, FILENAME_COMBINED_CSV)
FILEPATH_METADATA = os.path.join(ANON_DATASET_FOLDER, FILENAME_METADATA)
FILEPATH_METADATA_W_SIGNALS = os.path.join(PUBLIC_ANON_DATASET_FOLDER, FILENAME_METADATA_W_SIGNALS)
FILEPATH_LINKS = os.path.join(ROOT_FOLDER, FILENAME_LINKS)

# subfolder names
wristband_subfolder = 'wristband'
chestECG_subfolder = 'chestECG'
chestACC_subfolder = 'chestACC'
wristmonitorECG_subfolder = 'wristmonitorECG'
wristmonitorACC_subfolder = 'wristmonitorACC'
wristmonitorIBI_subfolder = 'wristmonitorIBI'
wristmonitorPPG_subfolder = 'wristmonitorPPG'

def get_combined_csv_path():
    """Get the full path to the combined CSV file."""
    return FILEPATH_COMBINED_CSV

def get_metadata_path():
    """Get the full path to the safer wearables metadata CSV file."""
    return FILEPATH_METADATA

def get_metadata_w_signals_path():
    """Get the full path to the safer wearables metadata CSV file with signals."""
    return FILEPATH_METADATA_W_SIGNALS

def get_qualtrics_export_folder():
    """Get the path to the Qualtrics export folder."""
    return QUALTRICS_EXPORT_FOLDER

def get_links_path():
    """Get the full path to the safer wearables links CSV file."""
    return FILEPATH_LINKS

def get_metadata_filename():
    """Get the filename for the metadata."""
    return FILENAME_METADATA

def get_combined_filename():
    """Get the filename for the combined qualtrics exports."""
    return FILENAME_COMBINED_CSV

def get_public_anon_dataset_folder():
    """Get the path to the public anonymous dataset folder."""
    return PUBLIC_ANON_DATASET_FOLDER

def get_private_anon_dataset_folder():
    """Get the path to the private anonymous dataset folder."""
    return PRIVATE_ANON_DATASET_FOLDER

def get_wristmonitor_ecg_subfolder(sw_id):
    """Get the name of the wrist monitor ECG subfolder."""
    # generate path from public anon dataset folder and subject ID
    wristmonitorECG_subfolder_path = os.path.join(get_public_anon_dataset_folder(), wristmonitorECG_subfolder, sw_id)
    return wristmonitorECG_subfolder_path

def get_wristmonitor_acc_subfolder(sw_id):
    """Get the name of the wrist monitor ACC subfolder."""
    # generate path from public anon dataset folder and subject ID
    wristmonitorACC_subfolder_path = os.path.join(get_public_anon_dataset_folder(), wristmonitorACC_subfolder, sw_id)
    return wristmonitorACC_subfolder_path

def get_wristmonitor_ppg_subfolder(sw_id):
    """Get the name of the wrist monitor PPG subfolder."""
    # generate path from public anon dataset folder and subject ID
    wristmonitorPPG_subfolder_path = os.path.join(get_private_anon_dataset_folder(), wristmonitorPPG_subfolder, sw_id)
    return wristmonitorPPG_subfolder_path

def get_wristmonitor_ibi_subfolder(sw_id):
    """Get the name of the wrist monitor IBI subfolder."""
    # generate path from public anon dataset folder and subject ID
    wristmonitorIBI_subfolder_path = os.path.join(get_public_anon_dataset_folder(), wristmonitorIBI_subfolder)
    return wristmonitorIBI_subfolder_path

def get_chest_ecg_subfolder(sw_id):
    """Get the name of the chest ECG subfolder."""
    # generate path from public anon dataset folder and subject ID
    chestECG_subfolder_path = os.path.join(get_public_anon_dataset_folder(), chestECG_subfolder, sw_id)
    return chestECG_subfolder_path

def get_chest_acc_subfolder(sw_id):
    """Get the name of the chest ACC subfolder."""
    # generate path from public anon dataset folder and subject ID
    chestACC_subfolder_path = os.path.join(get_public_anon_dataset_folder(), chestACC_subfolder, sw_id)
    return chestACC_subfolder_path

def get_wristband_subfolder(sw_id):
    """Get the name of the wristband subfolder."""
    # generate path from public anon dataset folder and subject ID
    wristband_subfolder_path = os.path.join(get_public_anon_dataset_folder(), wristband_subfolder)
    return wristband_subfolder_path

def get_plots_folder():
    """Get the path to the plots folder."""
    return PLOTS_FOLDER
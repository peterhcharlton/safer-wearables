function sw_import_wearable_data

% imports data from wearables
% - requires combined_SAFER_wearables file, and data export files

%% Setup
up = setup_up;

%% Import combined qualtrics dataset
fprintf('\n - Importing combined qualtrics dataset')
comb_qualtrics = readtable(up.paths.raw.combined_qualtrics);

%% Import link key
fprintf('\n - Importing link key')
link_key = readtable(up.paths.raw.link);

%% Cycle through each subject
for curr_comb_qualtrics_row = 1 : length(comb_qualtrics.studyID)

    fprintf('\n - Subj no. %d: ', curr_comb_qualtrics_row)

    %% Decide whether to skip this subject
    % - skip if not in final dataset
    if ~isequal(comb_qualtrics.pt_status{curr_comb_qualtrics_row}, 'Participated')  
        fprintf('skipping as no data');
        continue
    end
    % - otherwise continue
    fprintf('importing data');

    %% Extract subject details
    subj_details = extract_subject_details(comb_qualtrics, curr_comb_qualtrics_row, link_key);

    %% Extract PulseOn OHR data
    do_this = 1;
    if do_this
        extract_pulseon_ohr_data(subj_details, up);
    end
    
    %% Extract PulseOn Arr data (web)
    do_this = 1;
    if do_this
        extract_pulseon_arr_web_data(subj_details, up);
    end

    %% Extract PulseOn Arr data (signals)
    do_this = 1;
    if do_this
        extract_pulseon_arr_sys_data(subj_details, up);
    end
    
    %% Extract Bittium Faros data
    do_this = 1;
    if do_this
        extract_bittium_faros_data(subj_details, up);
    end

end

%% Collate and save metadata
% need to include metadata from multiple chestECG files in some cases.
do_this = 1;
if do_this
    collate_and_save_metadata(up)
end

end

function up = setup_up

fprintf('\n~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~')
fprintf('\n~~~~~~~~ Importing SAFER Wearables data ~~~~~~~~~')
fprintf('\n~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~')

fprintf('\n - Setting up universal parameters')

%% Paths
% - raw data
use_external_hd = true;
if use_external_hd
    up.paths.raw.sw_transfers_folder = '/Volumes/T7/SAFER_Wearables_raw_data/';
    up.curated.root_folder = '/Volumes/T7/SAFER_Wearables_anon_dataset3/';
else
    up.curated.root_folder = '/Users/petercharlton/Library/CloudStorage/OneDrive-UniversityofCambridge/confidential_docs/safer_wearables/anon_dataset2/';
    up.paths.raw.sw_transfers_folder = '/Users/petercharlton/Library/CloudStorage/OneDrive-UniversityofCambridge/SAFER_wearables_transfers/';
end
up.paths.raw.pulseonarr_web_folder = [up.paths.raw.sw_transfers_folder, 'PulseOnArr_system_downloads/'];
up.paths.raw.bittium_folder = [up.paths.raw.sw_transfers_folder, 'BittiumFaros_data_transfers/'];
up.paths.raw.pulseonarr_signals_folder = [up.paths.raw.sw_transfers_folder, 'PulseOnArr_data_transfers/sensor_data_zips/'];
up.paths.raw.pulseonohr_signals_folder = [up.paths.raw.sw_transfers_folder, 'PulseOnOHR_data_transfers/'];
% - extracted qualtrics data
up.paths.raw.combined_qualtrics = '/Users/petercharlton/Library/CloudStorage/OneDrive-UniversityofCambridge/confidential_docs/safer_wearables/qualtrics_exports/sw_combined.csv';
% - original metadata
up.paths.raw.original_metadata = '/Users/petercharlton/Library/CloudStorage/OneDrive-UniversityofCambridge/confidential_docs/safer_wearables/anon_dataset/sw_metadata.csv';
% - link key
up.paths.raw.link = '/Users/petercharlton/Library/CloudStorage/OneDrive-UniversityofCambridge/confidential_docs/safer_wearables/sw_links.csv';
% - curated datasets
up.curated.public_folder = [up.curated.root_folder, 'signals_public/'];
up.curated.private_folder = [up.curated.root_folder, 'signals_private/'];
up.curated.public_records_file = [up.curated.public_folder, 'RECORDS'];
up.curated.private_records_file = [up.curated.private_folder, 'RECORDS'];
up.curated.interim_folder = [up.curated.root_folder, 'signals_interim/'];

%% Check for WFDB toolbox
if exist('mat2wfdb', 'file') ~= 2
    error('The WFDB toolbox is not installed or not on the MATLAB path. Please install WFDB to use mat2wfdb.');
end

%% Create folders if necessary
if exist(up.curated.root_folder, 'dir')
    if ~exist(up.curated.public_folder, 'dir')
        mkdir(up.curated.public_folder)
    end
    if ~exist(up.curated.private_folder, 'dir')
        mkdir(up.curated.private_folder)
    end
end

%% Analysis settings
up.superfluous_tol = 60*60*24; % in secs, the time delay between IBIs which indicates superfluous data.
up.redo_extraction = false;
up.timed_ecg_tols = [60*-1, 60*5];

end

function path = generate_folder_path(dataset_type, device_type, up)

path = '';

% dataset folder
if strcmp(dataset_type, 'interim')
    path = up.curated.interim_folder;
elseif strcmp(dataset_type, 'public')
    path = up.curated.public_folder;
elseif strcmp(dataset_type, 'private')
    path = up.curated.private_folder;
end

% device folder
if strcmp(device_type, 'chestpatch')
    path = [path, 'chestpatch', filesep];
elseif strcmp(device_type, 'wristmonitorsys')
    path = [path, 'wristmonitorsys', filesep];
elseif strcmp(device_type, 'wristmonitorweb')
    path = [path, 'wristmonitorweb', filesep];
elseif strcmp(device_type, 'wristband')
    path = [path, 'wristband', filesep];
end

% create folder if required
if ~exist(path, 'dir')
    try
        mkdir(path)
    catch
        fprintf("\n Couldn't create folder at %s", path)
    end
end

end

function sw_id = identify_sw_id(studyID, link_key)

rel_row = find(link_key.studyID == studyID);
sw_id = link_key.sw_id(rel_row);

end

function extract_bittium_faros_data(subj_details, up)

%% Check whether bittium data has already been imported
% construct matlab filepath (i.e. interim file in which to save chestpatch data)
matlab_filepath = [generate_folder_path('interim', 'chestpatch', up), 'sw_', sprintf('%03d', subj_details.sw_id), '_chestpatch*.mat'];
% check whether this exists
matching_files = dir(matlab_filepath);
if ~isempty(matching_files) && ~up.redo_extraction
    extract_from_raw_files = false;
else
    extract_from_raw_files = true;
end

%% Extract data from raw bittium files (if required)
if extract_from_raw_files
    fprintf('\n   - Extracting bittium faros data')
    extract_from_raw_bittium_files(subj_details, matlab_filepath, up);
end

%% output data files
% - start with one file per original EDF file
output_bittium_data_files(matlab_filepath, subj_details.sw_id, up);

end

function t = create_time_vector(t_start, t_end, fs)
t = t_start:(1/fs):(t_end+1-(1/fs));
t = t(:);
end

function extract_from_raw_bittium_files(subj_details, matlab_filepath, up)

%% Identify bittium file
fprintf('\n     - Identifying Bittium EDF file(s):')
% - identify folder for raw bittium faros data
if isempty(subj_details.curr_bittium_folder) || isnan(subj_details.curr_bittium_folder)
    return
end
curr_bittium_folder_path = [up.paths.raw.bittium_folder, num2str(subj_details.curr_bittium_folder), filesep];

% identify bittium edf files in this folder and any subfolders
bittium_edf = identify_device_files_in_folder_and_subfolders(curr_bittium_folder_path, '.EDF');

% cycle through EDF files
for file_no = 1:length(bittium_edf)

    fprintf('\n     - Importing from file: %s', bittium_edf(file_no).name)

    % - construct filepath
    bittium_edf_path = [bittium_edf(file_no).folder, filesep, bittium_edf(file_no).name];
    
    % - check which signals are present in the file
    fprintf('\n       - Checking signals present')
    signals_present = check_signals_in_bittium_faros_file(bittium_edf_path);

    % - import data from EDF
    fprintf('\n       - Importing data')
    T = import_data_from_bittium_edf(bittium_edf_path, signals_present);

    % - convert time to seconds since start date
    fprintf('\n       - Extra steps: Removing date')
    T.t = T.t - subj_details.start_date;
    T.t = seconds(T.t);

    % - reformat data from EDF
    fprintf('; Reformatting data')
    T2 = reformat_data_from_edf(T, signals_present);

    % extract data characteristics
    fprintf('; Extracting data characteristics')
    output_data = extract_bittium_data_characteristics(T2, subj_details.sw_id, up);

    % save to matlab file
    fprintf('\n     - Saving to Matlab file')
    new_matlab_filepath = strrep(matlab_filepath, '*.mat', [num2str(file_no), '.mat']);
    save_device_data_to_file(output_data, new_matlab_filepath, 'chestpatch', up);

    clear T T2 signals_present bittium_edf_path

end

end

function device_files = identify_device_files_in_folder_and_subfolders(curr_folder_path, ext)
% identify bittium edf file (assuming the files are not in a subfolder)
device_files = identify_device_files_in_folder(curr_folder_path, ext);
% - search within subfolders too
subfolders = dir(curr_folder_path);
subfolders = subfolders([subfolders.isdir] & ~startsWith({subfolders.name}, '.') & ~strcmp({subfolders.name}, 'archive'));
for subfolder_no = 1 : length(subfolders)
    curr_subfolder = [subfolders(subfolder_no).folder, filesep, subfolders(subfolder_no).name, filesep];
    curr_edf_files = identify_device_files_in_folder(curr_subfolder, ext);
    if ~isempty(curr_edf_files)
        device_files = [device_files; curr_edf_files];
    end
end
fprintf(' %d files identified', length(device_files))
end

function T = import_data_from_bittium_edf(bittium_edf_path, signals_present)

% import data from bittium edf
fprintf('\n         - Reading EDF file')
data = edfread(bittium_edf_path, 'DataRecordOutputType', 'vector', 'TimeOutputType','datetime', 'SelectedSignals',signals_present.array);

% check that each record is one second in duration
if data.Properties.SampleRate ~= 1
    error('The code below assumes the EDF DataRecordDuration is 1 sec')
end
% convert to table and rename variables
fprintf('\n         - Re-formatting data')
T = timetable2table(data);
T.t = T.("Record Time");
T = removevars(T, "Record Time");

% check that data are continuous
if length(unique(diff(T.t))) ~= 1
    error('data not continuous')
end

end

function T = import_data_from_pulseonarr_sig_file(pulseonarr_sig_filepath)

% import data from PulseOn ARR file
fprintf('\n         - Reading PulseOn ARR file')
sig_data = readtable(pulseonarr_sig_filepath);

% convert to struct
T = table2struct(sig_data,"ToScalar",true);

end

function T = import_data_from_pulseonohr_sqlite(pulseon_ohr_path)

% import data from PulseOn OHR file
fprintf('\n         - Reading PulseOn OHR file')
conn = sqlite(pulseon_ohr_path);
tablename = 'ContinuousData';
cont_data = sqlread(conn,tablename);

% convert timestamps from int to double
cont_data.timestamp = double(cont_data.timestamp);

% remove superfluous columns
cont_data = removevars(cont_data, ["id", "rssi", "savetime"]);

% remove data from office before sending device
cont_data = cont_data(cont_data.timestamp < 1000000000000, :); % when the timestamps are above this value they represent real dates, which were only obtained in the office before the device was turned off.

% identify els marking start and end of periods
els = [1; find(diff(cont_data.timestamp)<0)+1; height(cont_data)+1];
start_els = els(1:end-1);
end_els = els(2:end)-1;
% calculate durations of periods
for period_no = 1 : length(start_els)
    period_start = start_els(period_no);
    period_end = end_els(period_no);
    period_durns_mins(period_no) = double(cont_data.timestamp(period_end)-cont_data.timestamp(period_start))/(1000*60);
end

% check that there is only one period, and if not, select the period with
% the longest duration.
if length(start_els)>1
    [~,rel_el] = max(period_durns_mins);
    start_els = start_els(rel_el);
    end_els = end_els(rel_el);
end

% retain only data from this period
fprintf('\n         - Extracting period of duration %.1f days', (cont_data.timestamp(end_els)-cont_data.timestamp(start_els))/(1000*60*60*24) )
cont_data = cont_data(start_els:end_els,:);

% adjust timings to be relative to start of this period (we don't have absolute timestamps)
fprintf('\n         - Resetting timestamps')
cont_data.t_secs = cont_data.timestamp./1000;
cont_data = removevars(cont_data, "timestamp");
cont_data = movevars(cont_data, 't_secs', 'Before', 1);
cont_data.t_secs = cont_data.t_secs - cont_data.t_secs(1);

% convert to struct
T = table2struct(cont_data,"ToScalar",true);

end

function T2 = reformat_data_from_edf(T, signals_present)

% concatenate signals
fprintf('; Concatenating signals')
T2.chestpatch_t_start = T.t(1);
T2.chestpatch_t_end = T.t(end)+1;
if signals_present.ecg
    T2.ecg_fs = length(T.ECG{1}); % based on the assumption that the EDF 'DataRecordDuration' is 1 sec
end
if signals_present.accel
    T2.acc_fs = length(T.Accelerometer_X{1});
end
sig_names = T.Properties.VariableNames; sig_names(strcmp(sig_names, 't')) = [];
for sig_no = 1 : length(sig_names)
    curr_sig_name = sig_names{sig_no};
    eval(['T2.' curr_sig_name ' = vertcat(T.' curr_sig_name '{:});'])
end

% rename variables
fprintf('; Renaming variables')
old_names = {};
new_names = {};
% - Append ECG names if present
if signals_present.ecg
    old_names = [old_names; {'ECG'}];
    new_names = [new_names; {'ecg'}];
end
% - Append Accelerometer names if present
if signals_present.accel
    old_names = [old_names; {'Accelerometer_X', 'Accelerometer_Y', 'Accelerometer_Z'}'];
    new_names = [new_names; {'acc_x', 'acc_y', 'acc_z'}'];
end
% - Rename
for field_no = 1 : length(old_names)
    eval(['T2.' new_names{field_no} ' = T2.' old_names{field_no} ';'])
end
T2 = rmfield(T2, old_names);

end

function rel_files = identify_device_files_in_folder(curr_folder_path, ext)

% identify files with EDF extension
rel_files = dir([curr_folder_path, '*', ext]);

% remove files starting with a '.' (which seem to be present on external drive)
is_valid_entry = true(size(rel_files));
for i = 1:numel(rel_files)
    % Check if the first character of the filename is a dot '.'
    if startsWith(rel_files(i).name, '.')
        is_valid_entry(i) = false;
    end
end
rel_files = rel_files(is_valid_entry);

end

function signals_present = check_signals_in_bittium_faros_file(bittium_edf_path)

% Open the file for reading ('r')
fprintf(': opening file')
[fid, message] = fopen(bittium_edf_path, 'r');

% fgetl reads the next line of the file, discarding the newline character
fprintf('; reading first line')
found_rel_line = false;
line = lower(fgetl(fid));

% Close the file (crucial step!)
fprintf('; closing file')
fclose(fid);

fprintf('; identifying signals')
signals_present = [];
signals_present.ecg = false;
if contains(line, 'ecg')
    signals_present.ecg = true;
    signals_present.array = ["ECG"];
end
signals_present.accel = false;
if contains(line, 'accel')
    signals_present.accel = true;
    signals_present.array = [signals_present.array, "Accelerometer_X", "Accelerometer_Y", "Accelerometer_Z"];
end

end

function extract_pulseon_arr_sys_data(subj_details, up)

%% Check whether PulseOn ARR data has already been imported
% construct matlab filepath (i.e. interim file in which to save data)
matlab_filepath = [generate_folder_path('interim', 'wristmonitorsys', up), 'sw_', sprintf('%03d', subj_details.sw_id), '_wristmonitorsys*.mat'];
% check whether this exists
matching_files = dir(matlab_filepath);
if ~isempty(matching_files) && ~up.redo_extraction
    extract_from_raw_files = false;
else
    extract_from_raw_files = true;
end

%% Extract data from raw bittium files (if required)
if extract_from_raw_files
    fprintf('\n   - Extracting PulseOn ARR data')
    extract_from_raw_pulseonarrsys_files(subj_details, matlab_filepath, up);
end

%% output data files
output_pulseon_arrsys_files(matlab_filepath, subj_details.sw_id, up);

end

function extract_from_raw_pulseonarrsys_files(subj_details, matlab_filepath, up)

%% Identify PulseOn ARR files
fprintf('\n     - Identifying PulseOn ARR file(s):')
% - identify folder for raw data
if isempty(subj_details.pulseonarr_recno)
    return
end
root_folder = up.paths.raw.pulseonarr_signals_folder;
curr_pulseonarr_folder_path = [root_folder, 'recording-', num2str(subj_details.pulseonarr_recno), '-sensor-data', filesep];
% NB: this assumes one recording per subject

% not importing ECG signals at the moment

sigs = {'acc', 'ppg'};
for sig_no = 1 : length(sigs)
    curr_sig = sigs{sig_no};

    % identify file for this sig
    pulseonarr_sig_filepath = [curr_pulseonarr_folder_path, curr_sig, '.csv'];
    
    % import sig data
    fprintf('\n     - Importing %s signal', curr_sig)
    T = import_data_from_pulseonarr_sig_file(pulseonarr_sig_filepath);
    
    % remove date from timestamps
    fprintf('; Removing date')
    T = remove_date_from_pulseon_arr_sys(T, subj_details.start_date, up);

    % fix uneven sampling
    fprintf('; Resampling')
    desired_fs = 25; % sampling freq for PulseOn Arr PPG and ACC signals.
    T = fix_uneven_sampling(T, desired_fs);
    
    % extract data characteristics
    fprintf('; Extracting data characteristics')
    T = extract_pulseonarrsys_data_characteristics(T, subj_details.sw_id, up);

    % save to matlab file
    fprintf('\n     - Saving to Matlab file')
    new_matlab_filepath = strrep(matlab_filepath, '*.mat', [upper(curr_sig), '.mat']);
    save_device_data_to_file(T, new_matlab_filepath, ['wristmonitor' upper(curr_sig)], up);

end

end

function T_new = fix_uneven_sampling(T, desired_fs)

% at fixed fs
T_new.t_secs = T.t(1):(1/desired_fs):T.t(end);
T_new.t_secs = T_new.t_secs(:);

% identify signals
sigs = fieldnames(T);
sigs = sigs(~strcmp(sigs, 't'));

% cycle through each signal
for sig_no = 1 : length(sigs)
    curr_sig = sigs{sig_no};

    % identify unreliable times (where gaps between samples were too large)
    dt = diff(T.t);
    gap_threshold = 0.045; % seconds (seemed reasonable on looking at a sample file)
    unreliable_els = find(dt > gap_threshold);

    % interpolate at fixed sampling freq
    T_new.(curr_sig) = interp1(T.t, T.(curr_sig), T_new.t_secs, 'linear');
    T_new.(curr_sig) = T_new.(curr_sig)(:);

    % insert nans at unreliable times
    for i = 1:length(unreliable_els)
        curr_i = unreliable_els(i);
        T_new.(curr_sig)(T_new.t_secs > T.t(curr_i) & T_new.t_secs < T.t(curr_i+1)) = NaN;
    end
end

end

function extract_pulseon_ohr_data(subj_details, up)

%% Check whether PulseOn OHR data has already been imported
% construct matlab filepath (i.e. interim file in which to save data)
matlab_filepath = [generate_folder_path('interim', 'wristband', up), 'sw_', sprintf('%03d', subj_details.sw_id), '_wristband*.mat'];
% check whether this exists
matching_files = dir(matlab_filepath);
if ~isempty(matching_files) && ~up.redo_extraction
    extract_from_raw_files = false;
else
    extract_from_raw_files = true;
end

%% Extract data from raw bittium files (if required)
if extract_from_raw_files
    fprintf('\n   - Extracting PulseOn OHR data')
    extract_from_raw_pulseonohr_files(subj_details, matlab_filepath, up);
end

%% output data files
output_pulseon_ohr_files(matlab_filepath, subj_details.sw_id, up);

end

function extract_from_raw_pulseonohr_files(subj_details, matlab_filepath, up)

%% Identify PulseOn OHR files
fprintf('\n     - Identifying PulseOn OHR file(s):')
% - identify folder for raw data
if isempty(subj_details.pulseonohr_folder) % || isnan(subj_details.pulseonohr_folder)
    return
end
root_folder = up.paths.raw.pulseonohr_signals_folder;
curr_bittium_folder_path = [root_folder, subj_details.pulseonohr_folder, filesep];

% identify pulseon onhr files in this folder and any subfolders
pulseonohr_sqlite = identify_device_files_in_folder_and_subfolders(curr_bittium_folder_path, '.sqlite');

% cycle through sqlite files
for file_no = 1:length(pulseonohr_sqlite)

    fprintf('\n     - Importing from file: %s', pulseonohr_sqlite(file_no).name)

    % - construct filepath
    pulseonohr_sqlite_path = [pulseonohr_sqlite(file_no).folder, filesep, pulseonohr_sqlite(file_no).name];
    
    % - import data from sqlite
    fprintf('\n       - Importing data')
    T = import_data_from_pulseonohr_sqlite(pulseonohr_sqlite_path);

    % extract data characteristics
    fprintf('; Extracting data characteristics')
    output_data = extract_pulseonohr_data_characteristics(T, subj_details.sw_id, up);

    % save to matlab file
    fprintf('\n     - Saving to Matlab file')
    new_matlab_filepath = strrep(matlab_filepath, '*.mat', [num2str(file_no), '.mat']);
    save_device_data_to_file(output_data, new_matlab_filepath, 'wristband', up);

    clear T T2 signals_present bittium_edf_path

end

end

function extract_pulseon_arr_web_data(subj_details, up)

fprintf('\n   - Extracting PulseOn Arr web data')

% find out whether to load the data or redo the data extraction
mat_filepath = [generate_folder_path('interim', 'wristmonitorweb', up), 'sw_', sprintf('%03d', subj_details.sw_id), '_wristmonitorweb.mat'];
if ~up.redo_extraction && exist(mat_filepath, 'file')
    
    fprintf('\n     - Loading previously extracted data')
    output_data = load(mat_filepath);

else

    filename = ['pulseonarr_system_', subj_details.pulseonarr_systemid];

    % identify pulseon arr web file
    filepath = [up.paths.raw.pulseonarr_web_folder, filename, '.csv'];
    if ~exist(filepath, 'file')
        error('PulseOn Arr Web File not found')
    end

    % import data from file
    fprintf('\n     - Importing from file')
    raw_data = import_pulseonarr_web_data_from_file(filepath);

    % extract data
    fprintf('\n     - Extracting data')
    extracted_data = extract_pulseon_arr_web_data_from_raw_data(raw_data, up);

    % find timed ECGs
    fprintf('\n     - Extra steps: Finding timed ECGs')
    extracted_data = finding_timed_ecgs(extracted_data, subj_details.clock_change_log, up);

    % remove date from timestamps
    fprintf('; Removing date')
    date_removed_data = remove_date_from_pulseon_arr_web(extracted_data, subj_details.start_date, up);

    % remove superfluous data (presumably generated during the download
    % process, rather than the participant wearing it)
    date_removed_data = remove_superfluous_data_from_pulseon_arr_web(date_removed_data, up);

    % extract data characteristics
    fprintf('; Extracting data characteristics')
    output_data = extract_pulseon_arr_web_data_characteristics(date_removed_data, subj_details.sw_id, up);

    % save to matlab file
    fprintf('\n     - Saving to file')
    output_data = save_pulseon_arr_web_to_file(output_data, subj_details.sw_id, mat_filepath, up);

end

% output data files
% - one file per intermittent ECG (as in current files, making sure time is available, perhaps using different names for ECGs that do or don't last 30 secs)
% - one annotation file of IBIs
output_pulseon_arr_web_data_files(output_data, subj_details.sw_id, up);

end

function output_data = save_pulseon_arr_web_to_file(output_data, sw_id, filepath, up)

% rename fields in output_data (with 'wristmonitor_' prefix)
fields = fieldnames(output_data);
for field_no = 1 : length(fields)
    curr_field = fields{field_no};
    new_name = ['wristmonitor_', curr_field];
    output_data.(new_name) = output_data.(curr_field);
    output_data = rmfield(output_data, curr_field);
end

% extract each field to a local variable (now starting with 'wristmonitor_'
fields = fieldnames(output_data);
for field_no = 1 : length(fields)
    curr_field = fields{field_no};
    eval([curr_field ' = output_data.' curr_field ';']);
end

save(filepath, 'wristmonitor_*')

end

function save_device_data_to_file(output_data, filepath, device_name, up)

fields = fieldnames(output_data);
fields = fields(~strcmp(fields, 'chars'));
for field_no = 1 : length(fields)
    curr_field = fields{field_no};
    eval(['curr_var = output_data.' curr_field ';']);
    % check whether can be stored as integers, and if so, convert it
    curr_var = convert_to_integer_array(curr_var);
    % store
    eval([device_name '_' curr_field ' = curr_var;']);
    clear curr_var
end

eval([device_name '_chars = output_data.chars;'])

save(filepath, [device_name, '_*'])

end

function vec = convert_to_integer_array(vec)

% check whether all elements are integers
if sum(rem(vec,1))==0
    minVal = min(vec);
    maxVal = max(vec);
    if minVal >= -128 && maxVal <= 127
        vec = int8(vec);
    elseif minVal >= -32768 && maxVal <= 32767
        vec = int16(vec);
    elseif minVal >= -2147483648 && maxVal <= 2147483647
        vec = int32(vec);
    else
        vec = int64(vec);  % Use int64 if the values are too large for int32
    end
end

end

function pulseonarr_systemid = get_pulseon_systemID(loadfilepath)

% get system ID from this data export's filename

start_str = 'pulseonarr_system_';
end_str = '.csv';

start_el = strfind(loadfilepath, start_str)+length(start_str);
end_el = strfind(loadfilepath, end_str)-1;

pulseonarr_systemid = loadfilepath(start_el:end_el);

end

function raw_data = import_pulseonarr_web_data_from_file(loadfilepath)

opts = delimitedTextImportOptions("NumVariables", 18);

% Specify range and delimiter
opts.DataLines = [1, Inf];
opts.Delimiter = ",";

% Specify column names and types
opts.VariableNames = ["Type", "PatientState", "FirstName", "LastName", "Identifier", "DateOfBirth", "Ssn", "Address", "PhoneNumber", "Organization", "measurementSessionId", "sessionRelatedUsers", "measurementId", "measurementTime", "ECGMeasurementRawData", "ECGMeasurementCLAnalysis", "Annotations", "IBIMeasurementData"];
opts.VariableTypes = ["categorical", "categorical", "double", "double", "double", "datetime", "string", "string", "string", "categorical", "categorical", "categorical", "double", "string", "string", "string", "categorical", "string"];

% Specify file level properties
opts.ExtraColumnsRule = "ignore";
opts.EmptyLineRule = "read";

% Specify variable properties
opts = setvaropts(opts, ["Ssn", "Address", "PhoneNumber", "measurementTime", "ECGMeasurementRawData", "ECGMeasurementCLAnalysis", "IBIMeasurementData"], "WhitespaceRule", "preserve");
opts = setvaropts(opts, ["Type", "PatientState", "Ssn", "Address", "PhoneNumber", "Organization", "measurementSessionId", "sessionRelatedUsers", "measurementTime", "ECGMeasurementRawData", "ECGMeasurementCLAnalysis", "Annotations", "IBIMeasurementData"], "EmptyFieldRule", "auto");
opts = setvaropts(opts, "DateOfBirth", "InputFormat", "dd/MM/yyyy", "DatetimeFormat", "preserveinput");
opts = setvaropts(opts, ["FirstName", "LastName", "Identifier"], "TrimNonNumeric", true);
opts = setvaropts(opts, ["FirstName", "LastName", "Identifier"], "ThousandsSeparator", ",");

% Import the data
raw_data = readtable(loadfilepath, opts);

% remove header rows
if raw_data.Type(1) == 'sep= '
    raw_data(1,:) = [];
end
if raw_data.Type(1) == 'Type '
    raw_data(1,:) = [];
end
if raw_data.Type(1) == 'PatientData'
    raw_data(1,:) = [];
end

% remove un-needed variables
raw_data = removevars(raw_data, {'PatientState', 'FirstName','LastName','Identifier','DateOfBirth','Ssn','Address','PhoneNumber','Organization','measurementSessionId','sessionRelatedUsers','Annotations'});

end

function ecgdata = extract_pulseon_arr_web_data_from_raw_data(raw_data, up)

% set up variables in which to store data from each row
ecgdata.ecg = {};
ibis = {};
ibi_analysis = {};

% extract data from each row in turn
for row_no = 1 : height(raw_data)

    % determine row type
    row_type = raw_data.Type(row_no);
    
    % extract data according to row type, and store
    switch row_type
        case 'ECGMeasurementData'
            row_data = extract_ecgmeasurementdata(raw_data(row_no,:));
            ecgdata.ecg{end+1,1} = row_data.ecg;
        case 'IBIAnalysis'
            row_data = extract_ibianalysisdata(raw_data(row_no,:));
            ibi_analysis{end+1,1} = row_data.ibi_analysis;
        case 'IBIBlobData'
            row_data = extract_ibiblobdata(raw_data(row_no,:));
            ibis{end+1,1} = row_data.ibis;
    end

end

% convert ECG data to table
old_ecgdata = ecgdata; clear ecgdata
ecgdata.ecg = struct;
for s = 1 : length(old_ecgdata.ecg)
    fields = fieldnames(old_ecgdata.ecg{s});
    for field_no = 1 : length(fields)
        ecgdata.ecg(s).(fields{field_no}) = old_ecgdata.ecg{s}.(fields{field_no});
    end
end

% combine IBI data
all_ibis.t = [];
all_ibis.v = [];
for s = 1 : length(ibis)
    all_ibis.t = [all_ibis.t; ibis{s}.t];
    all_ibis.v = [all_ibis.v; ibis{s}.v];
end
[all_ibis.t, order] = sort(all_ibis.t);
all_ibis.v = all_ibis.v(order);
ecgdata.ibis = all_ibis;

% combine IBI analysis data
all_ibi_analysis.t_start = [];
all_ibi_analysis.t_end = [];
all_ibi_analysis.ibi_class = [];
for s = 1 : length(ibi_analysis)
    all_ibi_analysis.t_start = [all_ibi_analysis.t_start; ibi_analysis{s}.t_start];
    all_ibi_analysis.t_end = [all_ibi_analysis.t_end; ibi_analysis{s}.t_end];
    all_ibi_analysis.ibi_class = [all_ibi_analysis.ibi_class; ibi_analysis{s}.ibi_class];
end
[all_ibi_analysis.t_start, order] = sort(all_ibi_analysis.t_start);
all_ibi_analysis.t_end = all_ibi_analysis.t_end(order);
all_ibi_analysis.ver = ibi_analysis{1}.ver;
all_ibi_analysis.ibi_class = all_ibi_analysis.ibi_class(order);
ecgdata.ibi_analysis = all_ibi_analysis;

end

function ext_row_data = extract_ibianalysisdata(raw_row_data)

%% Extract IBI analysis data

% extract
rel_data = char(raw_row_data.IBIMeasurementData);

% decode
jdata = jsondecode(rel_data);

% times
t = jdata.StartTime;
ext_row_data.ibi_analysis.t_start = convert_time_str(t);
t = jdata.EndTime;
ext_row_data.ibi_analysis.t_end = convert_time_str(t);

% store
ext_row_data.ibi_analysis.ver = jdata.Version;
ext_row_data.ibi_analysis.ibi_class = jdata.IBIClassification;

end

function ext_row_data = extract_ibiblobdata(raw_row_data)

%% Extract raw IBI data

% extract
rel_data = char(raw_row_data.IBIMeasurementData);

% decode
jdata = jsondecode(rel_data);

% IBI data
ibichar = char(matlab.net.base64decode(jdata.Data(1:end)));
ibichar = split(ibichar, {',',char(10)}); % for new line
end_el = 5*floor(length(ibichar)/5);
ibis.t = ibichar(1:5:end_el);
ibis.v = ibichar(2:5:end_el);

% convert times to datetime
ibis.t = datetime(str2double(ibis.t)/1000,'ConvertFrom','posixtime');

% store
ext_row_data.ibis.v = str2double(ibis.v);
ext_row_data.ibis.t = ibis.t;

end

function ext_row_data = extract_ecgmeasurementdata(raw_row_data)

%% Extract raw ECG data

% extract
rel_data = char(raw_row_data.ECGMeasurementRawData);

% decode
jdata = jsondecode(rel_data);

% samples
ext_row_data.ecg.v = [];
for s = 1 : length(jdata)
    ext_row_data.ecg.v = [ext_row_data.ecg.v; jdata(s).Samples];
end

% start time
start_t = jdata(1).Time;
ext_row_data.ecg.t = convert_time_str(start_t);

ext_row_data.ecg.fs = 512;

%% Extract CL Analysis data

rel_data = char(raw_row_data.ECGMeasurementCLAnalysis);

if ~isempty(rel_data)
    jdata = jsondecode(rel_data);
    jdata.ECG = squeeze(jdata.ECG);
    counter = 0;
    for s = 1 : size(jdata.ECG,1)
        if length(unique(jdata.ECG(s,:))) > 1
            counter = counter+1;
            temp = jdata.ECG(s,:); temp = temp(:);
            ext_row_data.ecg.cl_v(:,counter) = temp;
            %plot(ext_row_data.ecg.v), hold on, plot(ext_row_data.ecg.cl_v(:,counter))
            %waitfor(gcf)
        end
    end
    ext_row_data.ecg.cl_av_beat = squeeze(jdata.Segments.AvBeats);
    % ext_row_data.ecg.cl_fs = round(str2double(jdata.sampling_rate));
    ext_row_data.ecg.cl_beat_inds = jdata.Beats.pos;
    ext_row_data.ecg.cl_tags = jdata.Segments.tags;
end

end

function t_datetime = convert_time_str(t_str)

start_t = strrep(t_str, 'T', '');
start_t = start_t(1:end-6);
if length(start_t) == 22
    start_t = datetime(start_t, 'InputFormat', 'yyyy-MM-ddHH:mm:ss.SSS');
elseif length(start_t) == 21
    start_t = datetime(start_t, 'InputFormat', 'yyyy-MM-ddHH:mm:ss.SS');
elseif length(start_t) == 20
    start_t = datetime(start_t, 'InputFormat', 'yyyy-MM-ddHH:mm:ss.S');
elseif length(start_t) == 18
    start_t = datetime(start_t, 'InputFormat', 'yyyy-MM-ddHH:mm:ss');
end
t_datetime = start_t;

end

function sig_data = remove_date_from_pulseon_arr_sys(sig_data, start_date, up)

% dates are stored in:
% - sig_data.unixTimeMs

% convert times into datenum
sig_data.t = datenum(datetime(sig_data.unixTimeMs/1000, 'ConvertFrom', 'posixtime'));

% subtract start date from dates in data structure
sig_data.t = sig_data.t - datenum(start_date);

% convert to seconds since midnight at beginning of start date
sig_data.t = sig_data.t*60*60*24;

% remove original times
sig_data = rmfield(sig_data, 'unixTimeMs');

end

function extracted_data = remove_date_from_pulseon_arr_web(extracted_data, start_date, up)

% dates are stored in:
% - extracted_data.ecg{1}.t
% - extracted_data.ibis.t
% - extracted_data.ibi_analysis.t_start ; t_end

% subtract start date from dates in data structure
if ~isempty(fieldnames(extracted_data.ecg))
    for s = 1 : length(extracted_data.ecg)
        extracted_data.ecg(s).t = extracted_data.ecg(s).t - start_date;
    end
end
extracted_data.ibis.t = extracted_data.ibis.t - start_date;
extracted_data.ibi_analysis.t_start = extracted_data.ibi_analysis.t_start - start_date;
extracted_data.ibi_analysis.t_end = extracted_data.ibi_analysis.t_end - start_date;

end

function date_removed_data = extract_pulseon_arr_web_data_characteristics(date_removed_data, sw_id, up)

% ID
date_removed_data.chars.sw_id = sw_id;

% Find start time
rel_start_times = [date_removed_data.ibis.t(1)];
rel_end_times = [date_removed_data.ibis.t(end)];
if ~isempty(fieldnames(date_removed_data.ecg))
    rel_start_times = [rel_start_times, date_removed_data.ecg(1).t];
    rel_end_times = [rel_end_times, date_removed_data.ecg(end).t];
end
date_removed_data.chars.wristmonitor_start_time = round(seconds(min(rel_start_times)));
date_removed_data.chars.wristmonitor_end_time = round(seconds(max(rel_end_times)));
date_removed_data.chars.wristmonitor_durn_monitoring = date_removed_data.chars.wristmonitor_end_time - date_removed_data.chars.wristmonitor_start_time;

% Preallocate
if ~isempty(fieldnames(date_removed_data.ecg))
    num_ecgs = length(date_removed_data.ecg);
else
    num_ecgs = 0;
end
t = duration(zeros(num_ecgs, 1),0,0);
durn = zeros(num_ecgs, 1);

% extract info on ECGs
timed = false(num_ecgs,1);
for s = 1:num_ecgs
    t(s) = date_removed_data.ecg(s).t;
    durn(s) = (length(date_removed_data.ecg(s).v) - 1) / date_removed_data.ecg(s).fs;
    time_day(s,1) = t(s) - floor(days(t(s)));
    timed(s,1) = date_removed_data.ecg(s).timed;
end
compl = durn > 30;
if num_ecgs > 0
    at_night = time_day<hours(6) | time_day>hours(22);
else
    at_night = [];
end

% Target times (as durations)
target_times = hours([9, 12, 16, 20]);

% counter = 0;
% if num_ecgs > 0
%     % Group by day
%     days_rec = unique(floor(days(t(1):t(end))));
%     num_days = length(days_rec);
% 
%     % Iterate through each day
%     for d = 1:num_days
%         current_day = days_rec(d);
% 
%         % Check each target time for the current day
%         for tt = 1: length(target_times)
% 
%             % check whether this was after the start and before the end
%             target_date_time = current_day + target_times(tt);
%             if target_date_time < date_removed_data.chars.wristmonitor_start_time || target_date_time < date_removed_data.chars.wristmonitor_end_time
%                 continue
%             end
% 
%             counter = counter+1;
% 
%         end
%     end
% 
% end
counter = 4*7;  % no possible timed ECGs

% extract characteristics
date_removed_data.chars.wristmonitor_no_ecgs = length(t);
date_removed_data.chars.wristmonitor_no_ecgs_complete = sum(compl);
date_removed_data.chars.wristmonitor_no_ecgs_timed = sum(timed);
date_removed_data.chars.wristmonitor_no_ecgs_complete_timed = sum(compl & timed);
if num_ecgs > 0
    date_removed_data.chars.wristmonitor_no_ecgs_night = sum(at_night);
    date_removed_data.chars.wristmonitor_no_ecgs_complete_night = sum(compl & at_night);
else
    date_removed_data.chars.wristmonitor_no_ecgs_night = 0;
    date_removed_data.chars.wristmonitor_no_ecgs_complete_night = 0;
end
date_removed_data.chars.wristmonitor_no_time_opportunities = counter;
if ~isempty(t)
    date_removed_data.chars.wristmonitor_time_bet_first_last_ecg = round(seconds(t(end)-t(1)));
    date_removed_data.chars.wristmonitor_time_bet_first_last_complete_ecg = round(seconds(t(find(compl,1,'last'))-t(find(compl,1,'first'))));
else
    date_removed_data.chars.wristmonitor_time_bet_first_last_ecg = nan;
    date_removed_data.chars.wristmonitor_time_bet_first_last_complete_ecg = nan;
end
date_removed_data.chars.wristmonitor_time_bet_first_last_ibi = round(seconds(date_removed_data.ibis.t(end)-date_removed_data.ibis.t(1)));
date_removed_data.chars.wristmonitor_prop_ibi_interp = 0.1*round(10*100*mean(date_removed_data.ibi_analysis.ibi_class>0));
date_removed_data.chars.wristmonitor_prop_ibi_no_arr = 0.1*round(10*100*mean(date_removed_data.ibi_analysis.ibi_class==1)/mean(date_removed_data.ibi_analysis.ibi_class>0));
date_removed_data.chars.wristmonitor_prop_ibi_poss_arr = 0.1*round(10*100*mean(date_removed_data.ibi_analysis.ibi_class==2)/mean(date_removed_data.ibi_analysis.ibi_class>0));
ibi_night_log = rem(hours(date_removed_data.ibi_analysis.t_start),24) >= 22 | ...
    rem(hours(date_removed_data.ibi_analysis.t_end),24) <= 6;
date_removed_data.chars.wristmonitor_prop_ibi_interp_night = 0.1*round(10*100*mean(date_removed_data.ibi_analysis.ibi_class(ibi_night_log)>0));
date_removed_data.chars.wristmonitor_prop_ibi_interp_day = 0.1*round(10*100*mean(date_removed_data.ibi_analysis.ibi_class(~ibi_night_log)>0));

% CL tags
[no_pq, no_pq_timed, no_pq_night, no_is, no_is_timed, no_is_night] = deal(0);
for ecg_no = 1 : num_ecgs
    if compl(ecg_no) && sum(date_removed_data.ecg(ecg_no).cl_tags == 0)
        no_pq = no_pq+1;
        if timed(ecg_no)
            no_pq_timed = no_pq_timed+1;
        end
        if at_night(ecg_no)
            no_pq_night = no_pq_night+1;
        end
    end
    if compl(ecg_no) && sum(date_removed_data.ecg(ecg_no).cl_tags == 2)
        no_is = no_is+1;
        if timed(ecg_no)
            no_is_timed = no_is_timed+1;
        end
        if at_night(ecg_no)
            no_is_night = no_is_night+1;
        end
    end
end
date_removed_data.chars.wristmonitor_no_compl_pq_ecgs = no_pq;
date_removed_data.chars.wristmonitor_no_compl_pq_ecgs_timed = no_pq_timed;
date_removed_data.chars.wristmonitor_no_compl_pq_ecgs_night = no_pq_night;
date_removed_data.chars.wristmonitor_no_compl_is_ecgs = no_is;
date_removed_data.chars.wristmonitor_no_compl_is_ecgs_timed = no_is_timed;
date_removed_data.chars.wristmonitor_no_compl_is_ecgs_night = no_is_night;

end

function pulseonohr_data = extract_pulseonohr_data_characteristics(pulseonohr_data, sw_id, up)

% ID
pulseonohr_data.chars.sw_id = sw_id;

% Find duration
pulseonohr_data.chars.wristband_durn_monitoring = max(pulseonohr_data.t_secs)-min(pulseonohr_data.t_secs);

end

function pulseonarrsys_data = extract_pulseonarrsys_data_characteristics(pulseonarrsys_data, sw_id, up)

% ID
pulseonarrsys_data.chars.sw_id = sw_id;

% Find duration
pulseonarrsys_data.chars.wristmonitor_start_time = min(pulseonarrsys_data.t_secs);
pulseonarrsys_data.chars.wristmonitor_end_time = max(pulseonarrsys_data.t_secs);
pulseonarrsys_data.chars.wristmonitor_durn_monitoring = pulseonarrsys_data.chars.wristmonitor_end_time - pulseonarrsys_data.chars.wristmonitor_start_time;

% insert sampling freq
pulseonarrsys_data.chars.wristmonitor_fs = 25;

end

function bittium_data = extract_bittium_data_characteristics(bittium_data, sw_id, up)

% ID
bittium_data.chars.sw_id = sw_id;

% Find start time
bittium_data.chars.chestpatch_start_time = bittium_data.chestpatch_t_start;
bittium_data.chars.chestpatch_end_time = bittium_data.chestpatch_t_end;
bittium_data.chars.chestpatch_durn_monitoring = bittium_data.chars.chestpatch_end_time - bittium_data.chars.chestpatch_start_time;

% Whether each signal available
fields = fieldnames(bittium_data);
if sum(strcmp(fields, 'ecg'))
    bittium_data.chars.ecg_recorded = true;
    bittium_data.chars.ecg_fs = bittium_data.ecg_fs;
    bittium_data = rmfield(bittium_data, {'ecg_fs', 'chestpatch_t_end', 'chestpatch_t_start'});
else
    bittium_data.chars.ecg_recorded = false;
end
if sum(strcmp(fields, 'acc_x'))
    bittium_data.chars.acc_recorded = true;
    bittium_data.chars.acc_fs = bittium_data.acc_fs;
    bittium_data = rmfield(bittium_data, 'acc_fs');
else
    bittium_data.chars.acc_recorded = false;
end

end

function output_pulseon_arr_web_data_files(extracted_data, sw_id, up)

fprintf('\n   - Outputting PulseOn Arr web data files')

% This currently outputs:
% - ECG files (including raw signal and filtered signal)
% - ECG metadata (including time, whether this was a timed measurement, and tags from CL)
% - IBI annotations
% - IBI analysis

% Need to output:
% - ECG beat annotations from CL
% - ECG average beat from CL
% - send participant-level ECG metadata to SAFER Wearables metadata

% - ECG files
export_wecgs(extracted_data, sw_id, up);

% - IBI files
export_wibis(extracted_data, sw_id, up);

% - IBI analysis files
export_wibi_analysis(extracted_data, sw_id, up);

end

function output_pulseon_arrsys_files(matlab_filepath, sw_id, up)

%% Check whether PulseOn Arr signal files have already been outputted in WFDB format
% - Generate folder outpaths
device_signal_folder = 'wristmonitorACC';
[public_outpath, private_outpath] = generate_outpaths(sw_id, device_signal_folder, up);  % subject folders
outpaths = {public_outpath};
% - check whether either of these folders are empty
public_files = dir([public_outpath, '*.hea']);
private_files = dir([private_outpath, '*.hea']);
if (length(public_files) > 0) && (length(private_files) > 0) && ~up.redo_extraction
    % skip as this has been done already
    fprintf('\n   - Already outputted files')
    return
end

%% Output each signal to WFDB format in turn
sigs = {'acc', 'ppg'};
for sig_no = 1 : length(sigs)
    curr_sig = sigs{sig_no};

    fprintf('\n   - Outputting PulseOn ARR %s signal file', curr_sig)

    % identify matlab file
    curr_matlab_filepath = strrep(matlab_filepath, '*.mat', [upper(curr_sig), '.mat']);
    matching_files = dir(curr_matlab_filepath);
    fprintf(': %d files found', length(matching_files))

    % Load extracted data from matlab file
    extracted_data = load(curr_matlab_filepath);

    % - Generate folder outpaths
    device_signal_folder = ['wristmonitor', upper(curr_sig)];
    [public_outpath, private_outpath] = generate_outpaths(sw_id, device_signal_folder, up);  % subject folders
    if strcmp(curr_sig, 'acc')
        outpaths = {public_outpath};
    else
        outpaths = {private_outpath};
    end
    % - extract signal
    chars_field = ['wristmonitor', upper(curr_sig), '_chars'];
    fs = extracted_data.(chars_field).wristmonitor_fs;
    % - create filename
    secs_since_start = extracted_data.(chars_field).wristmonitor_start_time;
    filename = ['sw_', sprintf('%03d', sw_id), '_wristmonitor', upper(curr_sig), '_' sprintf('%07d', floor(secs_since_start))];
    % - save signal
    info_str = '';
    for outpath = outpaths
        % change current directory to folder in which to save file
        cd(outpath{1});

        % save in WFDB format
        if strcmp(curr_sig, 'acc')
            sigs_mat = [extracted_data.wristmonitorACC_xMg, extracted_data.wristmonitorACC_yMg, extracted_data.wristmonitorACC_zMg];
            mat2wfdb(sigs_mat, filename, fs, [], 'mg', info_str, [], {'Wrist ACCx', 'Wrist ACCy', 'Wrist ACCz'});
        elseif strcmp(curr_sig, 'ppg')
            mat2wfdb(extracted_data.wristmonitorPPG_samples, filename, fs, [], 'au', info_str, [], {'Wrist PPG'});
        end

        % add line to records files
        line_to_write = ['sw_', sprintf('%03d', sw_id), filesep, device_signal_folder, filesep, filename];
        if contains(outpath{1}, 'public')
            rel_records_file = up.curated.public_records_file;
        else
            rel_records_file = up.curated.private_records_file;
        end
        writelines(line_to_write, rel_records_file, WriteMode="append");
    end
end

end

function output_bittium_data_files(matlab_filepath, sw_id, up)

%% Check whether bittium files have already been outputted in WFDB format
% - Generate folder outpaths
device_signal_folder = 'chestECG';
[public_outpath, private_outpath] = generate_outpaths(sw_id, device_signal_folder, up);  % subject folders
outpaths = {public_outpath, private_outpath};
% - check whether either of these folders are empty
public_files = dir([public_outpath, '*.hea']);
private_files = dir([private_outpath, '*.hea']);
if (length(public_files) > 0) && (length(private_files) > 0) && ~up.redo_extraction
    % skip as this has been done already
    fprintf('\n   - Already outputted bittium files')
    return
end

%% Load extracted data from matlab file
fprintf('\n   - Loading from Matlab file(s): ')

% identify matlab files
matching_files = dir(matlab_filepath);
fprintf('%d files found', length(matching_files))

% cycle through files
for file_no = 1 : length(matching_files)

    curr_matlab_filepath = fullfile(matching_files(file_no).folder, matching_files(file_no).name);

    extracted_data = load(curr_matlab_filepath);

    fprintf('\n   - Outputting Bittium Faros signal files for file %d', file_no)

    %% Save chest ECG to WFDB format
    if extracted_data.chestpatch_chars.ecg_recorded
        % - Generate folder outpaths
        device_signal_folder = 'chestECG';
        [public_outpath, private_outpath] = generate_outpaths(sw_id, device_signal_folder, up);  % subject folders
        outpaths = {public_outpath};
        % - extract ECG signal
        raw_ecg = extracted_data.chestpatch_ecg;
        fs = extracted_data.chestpatch_chars.ecg_fs;
        % - create filename
        secs_since_start = extracted_data.chestpatch_chars.chestpatch_start_time;
        filename = ['sw_', sprintf('%03d', sw_id), '_chestECG_' sprintf('%07d', floor(secs_since_start))];
        % - save ECG signal
        info_str = '';
        for outpath = outpaths
            % change current directory to folder in which to save file
            cd(outpath{1});

            % save in WFDB format
            mat2wfdb(raw_ecg, filename, fs, [], 'uV', info_str, [], {'Chest ECG'});

            % add line to records files
            line_to_write = ['sw_', sprintf('%03d', sw_id), filesep, device_signal_folder, filesep, filename];
            if contains(outpath{1}, 'public')
                rel_records_file = up.curated.public_records_file;
            else
                rel_records_file = up.curated.private_records_file;
            end
            writelines(line_to_write, rel_records_file, WriteMode="append");
        end
    end


    %% Save chest ACC to WFDB format
    if extracted_data.chestpatch_chars.acc_recorded
        % - Generate folder outpaths
        device_signal_folder = 'chestACC';
        [public_outpath, private_outpath] = generate_outpaths(sw_id, device_signal_folder, up);  % subject folders
        outpaths = {public_outpath};
        % - extract ACC signals
        signal_matrix = [extracted_data.chestpatch_acc_x, ...
            extracted_data.chestpatch_acc_y, ...
            extracted_data.chestpatch_acc_z];
        fs = extracted_data.chestpatch_chars.acc_fs;
        % - create filename
        secs_since_start = extracted_data.chestpatch_chars.chestpatch_start_time;
        filename = ['sw_', sprintf('%03d', sw_id), '_chestACC_' sprintf('%07d', floor(secs_since_start))];
        % - save ECG signal
        info_str = '';
        for outpath = outpaths
            % change current directory to folder in which to save file
            cd(outpath{1});

            % save in WFDB format
            mat2wfdb(signal_matrix, filename, fs, [], 'mg', info_str, [], {'Chest ACCx', 'Chest ACCy', 'Chest ACCz'});

            % add line to records files
            line_to_write = ['sw_', sprintf('%03d', sw_id), filesep, device_signal_folder, filesep, filename];
            if contains(outpath{1}, 'public')
                rel_records_file = up.curated.public_records_file;
            else
                rel_records_file = up.curated.private_records_file;
            end
            writelines(line_to_write, rel_records_file, WriteMode="append");
        end
    end

end

end

function output_pulseon_ohr_files(matlab_filepath, sw_id, up)

%% Check whether files have already been outputted in WFDB format

% - Generate folder outpaths
device_signal_folder = 'wristband';
[public_outpath, private_outpath] = generate_outpaths(sw_id, device_signal_folder, up);  % subject folders

% Generate save filename
filename = sprintf('sw_%03d_wristband.csv', sw_id);

% skip if already done
already_done = true;
if ~exist(fullfile(private_outpath, filename), 'file')
    already_done = false;
end
if already_done && ~up.redo_extraction
    fprintf('\n     - Already outputted wristband data')
    return
end

%% Load extracted data from matlab file
fprintf('\n   - Loading from Matlab file(s): ')

% identify matlab files
matching_files = dir(matlab_filepath);
fprintf('%d files found', length(matching_files))

if length(matching_files) > 1
    error('havent handled multiple PulseOn OHR files')
end

% cycle through files
for file_no = 1 : length(matching_files)
    
    fprintf('\n   - Outputting Wristband files for file %d', file_no)

    % load data from matlab file
    curr_matlab_filepath = fullfile(matching_files(file_no).folder, matching_files(file_no).name);
    extracted_data = load(curr_matlab_filepath);

    % remove chars
    extracted_data = rmfield(extracted_data, 'wristband_chars');

    % remove name prefixes
    fields = fieldnames(extracted_data);
    for field_no = 1 : length(fields)
        curr_field = fields{field_no};
        extracted_data.(strrep(curr_field, 'wristband_', '')) = extracted_data.(curr_field);
    end
    extracted_data = rmfield(extracted_data, fields);

    % add units to some variable names
    old_names = {'hr', 'hr_qi', 'run_distance', 'speed', 'walk_distance'};
    new_names = {'hr_bpm', 'hr_qi_percent', 'run_distance_m', 'speed_km_per_hr', 'walk_distance_m'};
    for name_no = 1 : length(old_names)
        extracted_data.(new_names{name_no}) = extracted_data.(old_names{name_no});
    end
    extracted_data = rmfield(extracted_data, old_names);

    % convert to matrix
    T = struct2table(extracted_data);
    T = movevars(T, 't_secs', 'Before', 1);
    T = movevars(T, 'running_counter', 'Before', 1);
    
    % - Generate folder outpaths
    device_signal_folder = 'wristband';
    [public_outpath, private_outpath] = generate_outpaths(sw_id, device_signal_folder, up);  % subject folders
    outpaths = {public_outpath};
    % - save data to CSV
    for outpath = outpaths
        % change current directory to folder in which to save file
        cd(outpath{1});

        % save to CSV
        writetable(T, filename)
    end

end

end

function export_wibi_analysis(data, sw_id, up)

% Export wrist IBI analysis to a CSV annotation file

% Generate save folders
device_signal_folder = 'wristmonitorIBI';
[public_outpath, private_outpath] = generate_outpaths(sw_id, device_signal_folder, up);

% Generate save filename
filename = sprintf('sw_%03d_wristmonitorIBIanalysis.csv', sw_id);

% skip if already done
already_done = true;
if ~exist(fullfile(private_outpath, filename), 'file')
    already_done = false;
end
if already_done && ~up.redo_extraction
    fprintf('\n     - Already outputted wrist IBI analysis')
    return
end

fprintf('\n     - Outputting wrist IBI analysis')

% Obtain IBIs
T = table(seconds(data.wristmonitor_ibi_analysis.t_start), seconds(data.wristmonitor_ibi_analysis.t_end), data.wristmonitor_ibi_analysis.ibi_class, ...
    'VariableNames', {'Start Time (s)', 'End Time (s)', 'IBI class'}); % Create a table

% Write CSV file to both public and private datasets
writetable(T, fullfile(private_outpath, filename));

fprintf('\n     - CSV files of IBI analysis saved: %s\n', filename);

end

function export_wibis(data, sw_id, up)

% Export wrist IBIs to a CSV annotation file

% Generate save folders
device_signal_folder = 'wristmonitorIBI';
[public_outpath, private_outpath] = generate_outpaths(sw_id, device_signal_folder, up);
paths = {public_outpath, private_outpath};

% Generate save filename
filename = sprintf('sw_%03d_wristmonitorIBI.csv', sw_id);

% skip if already done
already_done = true;
for path_no = 1:length(paths)
    if ~exist(fullfile(paths{path_no}, filename), 'file')
        already_done = false;
    end
end
if already_done && ~up.redo_extraction
    fprintf('\n     - Already outputted wrist IBIs')
    return
end

fprintf('\n     - Outputting wrist IBIs')

% Obtain IBIs
T = table(seconds(data.wristmonitor_ibis.t), data.wristmonitor_ibis.v, ...
    'VariableNames', {'Time (s)', 'IBI (ms)'}); % Create a table

% Write CSV file to both public and private datasets
for path_no = 1:length(paths)
    writetable(T, fullfile(paths{path_no}, filename));
end

fprintf('\n     - CSV files of IBIs saved: %s\n', filename);

end

function export_wecgs(extracted_data, sw_id, up)

do_digital = false;

%% Export wrist ECGs

% Refer to ECGs as: sw_###_wristmonitorECG_####### (sw ID and no. secs since 00:00 on day 1)

wecg_metadata_public = table;
wecg_metadata_private = table;

device_signal_folder = 'wristmonitorECG';
[public_outpath, private_outpath] = generate_outpaths(sw_id, device_signal_folder, up);

public_files = dir([public_outpath, '*.hea']);
private_files = dir([private_outpath, '*.hea']);
if (length(public_files) > 0) && (length(private_files) > 0) && ~up.redo_extraction
    % skip as this has been done already
    fprintf('\n     - Already outputted wrist ECGs')
    return
end

fprintf('\n     - Outputting wrist ECGs')

public_ecg_counter = 0;
if ~isempty(fieldnames(extracted_data.wristmonitor_ecg))
    for ecg_no = 1 : length(extracted_data.wristmonitor_ecg)
        curr_ecg = extracted_data.wristmonitor_ecg(ecg_no);

        % calc no. secs since start
        secs_since_start = seconds(curr_ecg.t);

        % add metadata
        wecg_metadata_private.duration(ecg_no) = (length(curr_ecg.v)-1)/curr_ecg.fs;
        wecg_metadata_private.duration(ecg_no) = floor(10*wecg_metadata_private.duration(ecg_no))/10;  % round to 1 dp
        wecg_metadata_private.t(ecg_no) = floor(secs_since_start);
        wecg_metadata_private.timed(ecg_no) = curr_ecg.timed;

        % only export if duration is >= 30 secs
        if wecg_metadata_private.duration(ecg_no) < 30
            continue
        end

        public_ecg_counter = public_ecg_counter + 1;

        % add more metadata
        wecg_metadata_public.duration(public_ecg_counter) = wecg_metadata_private.duration(ecg_no);
        wecg_metadata_public.t(public_ecg_counter) = wecg_metadata_private.t(ecg_no);
        wecg_metadata_public.t(public_ecg_counter) = wecg_metadata_private.t(ecg_no);
        for tag_no = 0:11
            eval(['wecg_metadata_private.cl_tag_' num2str(tag_no) '(ecg_no) = 0;']);
        end
        for s = 1 : length(curr_ecg.cl_tags)
            curr_tag = curr_ecg.cl_tags(s);
            eval(['wecg_metadata_private.cl_tag_' num2str(curr_tag) '(ecg_no) = 1;']);
        end

        % obtain filename
        filepath_raw = ['sw_', sprintf('%03d', sw_id), '_wristmonitorECG_' sprintf('%07d', floor(secs_since_start))];
        filepath_filt = ['sw_', sprintf('%03d', sw_id), '_wristmonitorECG_' sprintf('%07d', floor(secs_since_start)), '_filt'];
        if ~ismember('filename', wecg_metadata_private.Properties.VariableNames)
            wecg_metadata_private.filename = strings(height(wecg_metadata_private), 1); % Initialize column
            wecg_metadata_public.filename = strings(height(wecg_metadata_public), 1); % Initialize column
        end
        wecg_metadata_public.filename(public_ecg_counter) = filepath_raw;
        wecg_metadata_private.filename(ecg_no) = filepath_raw;

        % obtain signals
        raw_ecg = curr_ecg.v;
        filtered_ecg = curr_ecg.cl_v(:,1);
        fs = curr_ecg.fs;

        % re-scale ECGs
        desired_max = 10;
        desired_min = 0;
        raw_ecg = rescale_ecg(raw_ecg, desired_min, desired_max);
        filtered_ecg = rescale_ecg(filtered_ecg, desired_min, desired_max);

        % filter ECG for visualisation
        low_cutoff = 0.67;
        high_cutoff = 40;
        ds_factor = 2;
        fs_ds = fs/ds_factor;
        if sum(~isnan(raw_ecg))==0
            error('stop here')
        end
        filtered_ecg0 = bandpass_ecg(raw_ecg, fs, low_cutoff, high_cutoff, ds_factor);
        filtered_ecg0 = rescale_ecg(filtered_ecg0, desired_min, desired_max);
        high_cutoff = 15;
        filtered_ecg1 = bandpass_ecg(raw_ecg, fs, low_cutoff, high_cutoff, ds_factor);
        filtered_ecg1 = rescale_ecg(filtered_ecg1, desired_min, desired_max);
        filt_ecgs = [filtered_ecg0, filtered_ecg1];
        filt_ecg_sig_names = {'ECG lead I (filtered 0.67 - 40 Hz)', 'ECG lead I (filtered 0.67 - 15 Hz)'};

        % save public ECG signal
        info_str = '';
        cd(public_outpath);
        if do_digital
            [raw_ecg, raw_ecg_offset, raw_ecg_bit_res] = centre_sig(raw_ecg);
            mat2wfdb(raw_ecg, filepath, fs, raw_ecg_bit_res, 'unknown', info_str, 1, ecg_sig_names, -1*raw_ecg_offset, [], 1); %, 'first_time', curr_ecg.t);
        else
            mat2wfdb(raw_ecg, filepath_raw, fs, [], 'au', info_str, [], {'ECG lead I (raw)'}); %, 'first_time', curr_ecg.t);
            mat2wfdb(filt_ecgs, filepath_filt, fs_ds, [], 'au', info_str, [], filt_ecg_sig_names); %, 'first_time', curr_ecg.t);
        end

        % add line to records files (for public files)
        line_to_write = ['sw_', sprintf('%03d', sw_id), filesep, device_signal_folder, filesep, filepath_raw];
        writelines(line_to_write, up.curated.public_records_file,WriteMode="append");
        line_to_write = ['sw_', sprintf('%03d', sw_id), filesep, device_signal_folder, filesep, filepath_filt];
        writelines(line_to_write, up.curated.public_records_file,WriteMode="append");
        
        % Combine signals into a matrix (each signal as a column)
        if do_digital
            [filtered_ecg, filtered_ecg_offset, filtered_ecg_bit_res] = centre_sig(filtered_ecg);
            offset_matrix = [raw_ecg_offset; filtered_ecg_offset];
            bit_res_matrix = max([raw_ecg_bit_res; filtered_ecg_bit_res]);
        end
        signal_matrix = [raw_ecg, [filtered_ecg; zeros(length(raw_ecg)-length(filtered_ecg),1)]];
        
        % save private ECG signal
        cd(private_outpath)
        if do_digital
            mat2wfdb(signal_matrix, filepath_raw, fs, bit_res_matrix, 'unknown', info_str, 1, {'ECG lead I (raw)', 'ECG lead I (filtered)'}, -1*offset_matrix, [], 1);
        else
            mat2wfdb(signal_matrix, filepath_raw, fs, [], 'au', info_str, [], {'ECG lead I (raw)', 'ECG lead I (filtered)'});
            mat2wfdb(filt_ecgs, filepath_filt, fs_ds, [], 'au', info_str, [], filt_ecg_sig_names);
        end
        
        % add line to records files (for private files)
        line_to_write = ['sw_', sprintf('%03d', sw_id), filesep, device_signal_folder, filesep, filepath_raw];
        writelines(line_to_write, up.curated.private_records_file,WriteMode="append");
        line_to_write = ['sw_', sprintf('%03d', sw_id), filesep, device_signal_folder, filesep, filepath_filt];
        writelines(line_to_write, up.curated.private_records_file,WriteMode="append");

    end
end

%% Export wrist ECG metadata

if ~isempty(wecg_metadata_public)

    % rearrange vars
    wecg_metadata_public = movevars(wecg_metadata_public,"filename",'Before',"duration");
    wecg_metadata_private = movevars(wecg_metadata_private,"filename",'Before',"duration");

    cd(public_outpath);
    filename = ['sw_', sprintf('%03d', sw_id), '_wristmonitorECG_metadata.csv'];
    writetable(wecg_metadata_public, filename);

    cd(private_outpath);
    filename = ['sw_', sprintf('%03d', sw_id), '_wristmonitorECG_metadata.csv'];
    writetable(wecg_metadata_private, filename);

end

end

function raw_ecg = rescale_ecg(raw_ecg, desired_min, desired_max)

x = raw_ecg;

if length(unique(x))==1
    raw_ecg = desired_min*ones(size(raw_ecg));
else
    x_min = min(x);
    x_max = max(x);
    raw_ecg = desired_min + (x - x_min) * (desired_max - desired_min) / (x_max - x_min);
end

end

function filtered_ecg = bandpass_ecg(raw_ecg, fs, low_cutoff, high_cutoff, ds_factor)
    % BANDPASS_ECG Bandpass filters an ECG signal between 0.67 and 40 Hz.
    %
    % Inputs:
    %   raw_ecg - Column vector containing the raw ECG signal.
    %   fs      - Sampling frequency of the ECG signal in Hz.
    %   low_cutoff - Lower cutoff frequency in Hz
    %   high_cutoff - Upper cutoff frequency in Hz
    %   ds_factor - Downsampling factor used in decimation (optional)
    %
    % Output:
    %   filtered_ecg - Bandpass filtered ECG signal.
    
    % Define filter order
    filter_order = 4;  % 4th-order Butterworth filter
    
    % Normalize cutoff frequencies (convert to Nyquist frequency scale)
    nyquist_freq = fs / 2;
    Wn = [low_cutoff high_cutoff] / nyquist_freq;
    
    % Design the Butterworth bandpass filter
    [b, a] = butter(filter_order, Wn, 'bandpass');
    
    % Apply the filter using filtfilt for zero-phase distortion
    filtered_ecg_orig = filtfilt(b, a, raw_ecg);

    if nargin > 4
        filtered_ecg = decimate(filtered_ecg_orig, ds_factor);
    end

end

function [public_outpath, private_outpath] = generate_outpaths(sw_id, device_signal_folder, up)

% define outpaths
sw_id_folder = ['sw_', sprintf('%03d', sw_id)];
public_outpath = [up.curated.public_folder, device_signal_folder, filesep];
private_outpath = [up.curated.private_folder, device_signal_folder, filesep];

% add subject-specific folder for specific device types
if ~sum(strcmp(device_signal_folder, {'wristband', 'wristmonitorIBI'}))
    public_outpath = [public_outpath, sw_id_folder, filesep];
    private_outpath = [private_outpath, sw_id_folder, filesep];
end

% make folders if required
if ~exist(public_outpath, 'dir') && ~strcmp(device_signal_folder, 'wristmonitorPPG')
    mkdir(public_outpath)
end
if ~exist(private_outpath, 'dir') && ~strcmp(device_signal_folder, 'chestACC') ...
         && ~strcmp(device_signal_folder, 'chestECG')  ...
         && ~strcmp(device_signal_folder, 'wristband')  ...
         && ~strcmp(device_signal_folder, 'wristmonitorACC')
    mkdir(private_outpath)
end

end

function [sig, offset,req_bit_res] = centre_sig(sig)

offset = floor((max(sig)+min(sig))/2);

sig = sig - offset;

req_bit_res = 8;
if (min(sig) < -2^(req_bit_res-1)+1) || (max(sig) > (2^(req_bit_res-1)-1 ))
    req_bit_res = 16;
end
if (min(sig) < -2^(req_bit_res-1)+1) || (max(sig) > (2^(req_bit_res-1)-1 ))
    req_bit_res = 32;
end

end

function data = remove_superfluous_data_from_pulseon_arr_web(data, up)

diffs = [0; diff(seconds(data.ibis.t))];
superfluous_els = find(diffs > up.superfluous_tol);

if isempty(superfluous_els)
    return
end

% check that there is only one superfluous el
if length(superfluous_els) > 1
    error('havent accounted for this')
end

fprintf('\n     - REMOVING SUPERFLUOUS PULSEON ARR DATA')

%% Remove superfluous IBIs
last_rel_el = superfluous_els-1;
time_of_last_ibi = data.ibis.t(last_rel_el);

data.ibis.t = data.ibis.t(1:last_rel_el);
data.ibis.v = data.ibis.v(1:last_rel_el);

%% Remove superfluous ECGs
ecg_nos_to_remove = [];
for ecg_no = 1 : length(data.ecg)
    if data.ecg(ecg_no).t > time_of_last_ibi
        ecg_nos_to_remove = [ecg_nos_to_remove, ecg_no];
    end
end
data.ecg(ecg_nos_to_remove) = [];

%% Remove superfluous IBI analyses
els_to_keep = data.ibi_analysis.t_start <= time_of_last_ibi;
data.ibi_analysis.t_start = data.ibi_analysis.t_start(els_to_keep);
data.ibi_analysis.t_end = data.ibi_analysis.t_end(els_to_keep);
data.ibi_analysis.ibi_class = data.ibi_analysis.ibi_class(els_to_keep);

end

function extracted_data = finding_timed_ecgs(extracted_data, clock_change_log, up)

if isempty(fieldnames(extracted_data.ecg))
    return
end

for ecg_no = 1 : length(extracted_data.ecg)
    curr_t = extracted_data.ecg(ecg_no).t;
    curr_t = hour(curr_t) + (minute(curr_t)/60) + (second(curr_t)/ (60*60));
    
    if clock_change_log
        rel_times = [8,9,11,12,15,16,19,20];
    else
        rel_times = [9,12,16,20];
    end
    
    extracted_data.ecg(ecg_no).timed = false;
    for rel_time_no = 1 : length(rel_times)
        if curr_t > (rel_times(rel_time_no)+(up.timed_ecg_tols(1)/(60*60))) && ...
                curr_t < (rel_times(rel_time_no)+up.timed_ecg_tols(2)/(60*60))
            extracted_data.ecg(ecg_no).timed = true;
        end
    end

end





end

function all_metadata = combine_and_save_metadata(sw_additional_metadata, up)
fprintf('\n   - Combining metadata and saving to file')

% - reformat sw_additional_metadata
sw_additional_metadata = struct2table(sw_additional_metadata);

% - load original metadata
fprintf('\n   - Importing original metadata')
sw_orig_metadata = readtable(up.paths.raw.original_metadata);

% - combine metadata variables
key_variable = 'sw_id';
all_metadata = outerjoin(sw_orig_metadata, sw_additional_metadata, ...
                         'Keys', key_variable);
all_metadata = renamevars(all_metadata, 'sw_id_sw_orig_metadata', 'sw_id');
all_metadata = removevars(all_metadata, 'sw_id_sw_additional_metadata');

% - save to file
fprintf('\n   - Saving to file')
filename = 'sw_metadata.csv';
cd(up.curated.public_folder);
writetable(all_metadata, filename);
cd(up.curated.private_folder);
writetable(all_metadata, filename);
save(strrep(filename, '.csv', '.mat'), 'all_metadata')

end

function subj_details = extract_subject_details(comb_qualtrics, curr_comb_qualtrics_row, link_key)

% randomised sw_id
subj_details.sw_id = identify_sw_id(comb_qualtrics.studyID(curr_comb_qualtrics_row), link_key);
if subj_details.sw_id ~= comb_qualtrics.sw_id(curr_comb_qualtrics_row)
    error('These should be the same')
end

% timings
% - start and end dates
subj_details.start_date = comb_qualtrics.Date_deb(curr_comb_qualtrics_row);
subj_details.end_date = comb_qualtrics.Date_fin(curr_comb_qualtrics_row);
% - whether or not the clocks changed during data collection
subj_details.clock_change_log = subj_details.start_date<datetime(2024,10,27) & subj_details.end_date>=datetime(2024,10,27);

% raw data file and folder names
% - pulseon arr web filename
subj_details.pulseonarr_systemid = comb_qualtrics.pulseonarr_systemID{curr_comb_qualtrics_row};
% - pulseon arr recording no
subj_details.pulseonarr_recno = comb_qualtrics.pulseonarr_recno(curr_comb_qualtrics_row);
% - bittium folder name
subj_details.curr_bittium_folder = comb_qualtrics.bittium_folder(curr_comb_qualtrics_row);
% - pulseon ohr folder name
subj_details.pulseonohr_folder = num2str(comb_qualtrics.pulseonohr_folder(curr_comb_qualtrics_row));

end

function collate_and_save_metadata(up)

%% Import metadata from matlab files in private dataset
fprintf('\n - Importing metadata from Matlab files')

% for interim files containing additional metadata
root_folder = up.curated.interim_folder;
dataset_type = 'interim';

% cycle through each subject
for subj_no = 1 : 100
    
    sw_id_str = ['sw_', sprintf('%03d', subj_no)];
    sw_additional_metadata(subj_no).sw_id = sw_id_str;
    
    %% chestpatch

    % - identify chestpatch files
    device_type = 'chestpatch';
    curr_path = generate_folder_path(dataset_type, device_type, up);
    curr_files = dir([curr_path, sw_id_str, '*.mat']);

    % - extract metadata from each file
    sw_additional_metadata(subj_no).chestpatch_start_time = inf;
    sw_additional_metadata(subj_no).chestpatch_end_time = 0;
    sw_additional_metadata(subj_no).chestpatch_durn = 0;
    sw_additional_metadata(subj_no).chestpatch_durn_ecg = 0;
    sw_additional_metadata(subj_no).chestpatch_durn_acc = 0;
    sw_additional_metadata(subj_no).chestpatch_fs_ecg = nan;
    sw_additional_metadata(subj_no).chestpatch_fs_acc = nan;
    for file_no = 1 : length(curr_files)
        curr_file_path = fullfile(curr_files(file_no).folder, curr_files(file_no).name);
        curr_chars = load(curr_file_path, [device_type, '_chars']);
        curr_chars = curr_chars.chestpatch_chars;
        if curr_chars.chestpatch_start_time < sw_additional_metadata(subj_no).chestpatch_start_time
            sw_additional_metadata(subj_no).chestpatch_start_time = curr_chars.chestpatch_start_time;
        end
        if curr_chars.chestpatch_end_time > sw_additional_metadata(subj_no).chestpatch_end_time
            sw_additional_metadata(subj_no).chestpatch_end_time = curr_chars.chestpatch_end_time;
        end
        sw_additional_metadata(subj_no).chestpatch_durn = sw_additional_metadata(subj_no).chestpatch_durn+curr_chars.chestpatch_durn_monitoring;
        if curr_chars.ecg_recorded
            sw_additional_metadata(subj_no).chestpatch_durn_ecg = sw_additional_metadata(subj_no).chestpatch_durn_ecg+curr_chars.chestpatch_durn_monitoring;
        end
        if curr_chars.acc_recorded
            sw_additional_metadata(subj_no).chestpatch_durn_acc = sw_additional_metadata(subj_no).chestpatch_durn_acc+curr_chars.chestpatch_durn_monitoring;
        end
        if isnan(sw_additional_metadata(subj_no).chestpatch_fs_ecg)
            sw_additional_metadata(subj_no).chestpatch_fs_ecg = curr_chars.ecg_fs;
        else
            if sw_additional_metadata(subj_no).chestpatch_fs_ecg ~= curr_chars.ecg_fs
                error('changing fs within a subject')
            end
        end
        if curr_chars.acc_recorded
            if isnan(sw_additional_metadata(subj_no).chestpatch_fs_acc)
                sw_additional_metadata(subj_no).chestpatch_fs_acc = curr_chars.acc_fs;
            else
                if sw_additional_metadata(subj_no).chestpatch_fs_acc ~= curr_chars.acc_fs
                    error('changing fs within a subject')
                end
            end
        end
    end
    sw_additional_metadata(subj_no).chestpatch_no_files = length(curr_files);

    %% wristband

    % - identify files
    device_type = 'wristband';
    curr_path = generate_folder_path(dataset_type, device_type, up);
    curr_files = dir([curr_path, sw_id_str, '*.mat']);
    
    % - extract metadata from each file
    sw_additional_metadata(subj_no).wristband_durn = 0;
    for file_no = 1 : length(curr_files)
        curr_file_path = fullfile(curr_files(file_no).folder, curr_files(file_no).name);
        curr_chars = load(curr_file_path, [device_type, '_chars']);
        curr_chars = curr_chars.wristband_chars;
        sw_additional_metadata(subj_no).wristband_durn = floor(sw_additional_metadata(subj_no).wristband_durn+curr_chars.wristband_durn_monitoring);
    end
    sw_additional_metadata(subj_no).wristband_no_files = length(curr_files);

    %% wristmonitorweb

    % - identify files
    device_type = 'wristmonitorweb';
    curr_path = generate_folder_path(dataset_type, device_type, up);
    curr_files = dir([curr_path, sw_id_str, '*.mat']);
    file_no = 1; % only one file per subject
    curr_file_path = fullfile(curr_files(file_no).folder, curr_files(file_no).name);
    curr_chars = load(curr_file_path, 'wristmonitor_chars');
    curr_chars = curr_chars.wristmonitor_chars;
    fields = fieldnames(curr_chars);
    fields = fields(~strcmp(fields, 'sw_id'));
    for field_no = 1 : length(fields)
        curr_field = fields{field_no};
        sw_additional_metadata(subj_no).(curr_field) = curr_chars.(curr_field);
    end

    %% wristmonitorsys

    device_type = 'wristmonitorsys';
    sigs = {'ACC', 'PPG'};

    for sig_no = 1 : length(sigs)

        curr_sig = sigs{sig_no};

        curr_path = generate_folder_path(dataset_type, device_type, up);
        curr_files = dir([curr_path, sw_id_str, '*', curr_sig, '.mat']);
        file_no = 1; % only one file per subject
        curr_file_path = fullfile(curr_files(file_no).folder, curr_files(file_no).name);
        curr_chars = load(curr_file_path, ['wristmonitor', curr_sig, '_chars']);
        curr_chars = curr_chars.(['wristmonitor', curr_sig, '_chars']);
        fields = fieldnames(curr_chars);
        fields = fields(~strcmp(fields, 'sw_id'));
        for field_no = 1 : length(fields)
            curr_field = fields{field_no};
            sw_additional_metadata(subj_no).(strrep(curr_field, 'wristmonitor', ['wristmonitor', curr_sig])) = curr_chars.(curr_field);
        end

    end

    %% sw_id
    sw_additional_metadata(subj_no).sw_id = str2double(sw_additional_metadata(subj_no).sw_id(4:end));

end

%% Save metadata
% - combine monitoring metadata generated by this script with the original
% metadata
all_metadata = combine_and_save_metadata(sw_additional_metadata, up);

end

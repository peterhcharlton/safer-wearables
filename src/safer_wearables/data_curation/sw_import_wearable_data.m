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
sw_counter = 0; sw_metadata = struct;
for curr_comb_qualtrics_row = 1 : (length(comb_qualtrics.studyID)-95) % CHANGE

    % skip if not in final dataset
    if ~isequal(comb_qualtrics.pt_status{curr_comb_qualtrics_row}, 'Participated')
        fprintf('\n - Subj no. %d: skipping as no data', curr_comb_qualtrics_row);
        continue
    end
    sw_counter = sw_counter+1;
    
    fprintf('\n - Importing data for subj no. %d', curr_comb_qualtrics_row);

    %% Extract subject details
    % find pulseon arr web filename
    subj_details.pulseonarr_systemid = comb_qualtrics.pulseonarr_systemID{curr_comb_qualtrics_row};
    subj_details.sw_id = identify_sw_id(comb_qualtrics.studyID(curr_comb_qualtrics_row), link_key);
    if subj_details.sw_id ~= comb_qualtrics.sw_id(curr_comb_qualtrics_row)
        error('These should be the same')
    end
    subj_details.start_date = comb_qualtrics.Date_deb(curr_comb_qualtrics_row);
    subj_details.end_date = comb_qualtrics.Date_fin(curr_comb_qualtrics_row);
    subj_details.curr_bittium_folder = comb_qualtrics.bittium_folder(curr_comb_qualtrics_row);
    subj_details.clock_change_log = subj_details.start_date<datetime(2024,10,27) & subj_details.end_date>=datetime(2024,10,27);
    
    %% Extract PulseOn Arr data (web)
    do_this = 1;
    if do_this
        sw_metadata = extract_pulseon_arr_web_data(subj_details, sw_counter, sw_metadata, up);
    end
    
    %% Extract Bittium Faros data
    do_this = 0;
    if do_this
        sw_metadata = extract_bittium_faros_data(subj_details, sw_metadata, sw_counter, up);
    end

    %% Extract PulseOn Arr data (signals)

    %% Extract PulseOn OHR data
    do_this = 0;
    

    %% Extract metadata



end

%% Save all pt-level characteristics

fields = fieldnames(sw_metadata);
for field_no = 1 : length(fields)
    sw_metadata.(fields{field_no}) = sw_metadata.(fields{field_no})(:);
end
sw_metadata = struct2table(sw_metadata);

filename = 'sw_w_metadata.csv';
cd(up.curated.public_folder);
writetable(sw_metadata, filename);
cd(up.curated.private_folder);
writetable(sw_metadata, filename);
filename = 'sw_w_metadata';
save(filename, 'sw_metadata')


end

function up = setup_up

fprintf('\n~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~')
fprintf('\n~~~~~~~~ Importing SAFER Wearables data ~~~~~~~~~')
fprintf('\n~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~')

fprintf('\n - Setting up universal parameters')

%% Paths
% - raw data
up.paths.raw.sw_transfers_folder = '/Users/petercharlton/Library/CloudStorage/OneDrive-UniversityofCambridge/SAFER_wearables_transfers/';
up.paths.raw.pulseonarr_web_folder = [up.paths.raw.sw_transfers_folder, 'PulseOnArr_system_downloads/'];
up.paths.raw.bittium_folder = [up.paths.raw.sw_transfers_folder, 'BittiumFaros_data_transfers/'];
up.paths.raw.pulseonarr_signals_folder = [up.paths.raw.sw_transfers_folder, 'PulseOnArr_data_transfers/'];
up.paths.raw.pulseonohr_signals_folder = [up.paths.raw.sw_transfers_folder, 'PulseOnOHR_data_transfers/'];
% - anon dataset
up.paths.raw.anon_dataset = '/Users/petercharlton/Library/CloudStorage/OneDrive-UniversityofCambridge/confidential_docs/safer_wearables/anon_dataset/safer_wearables_metadata.csv';
% - extracted qualtrics data
up.paths.raw.combined_qualtrics = '/Users/petercharlton/Library/CloudStorage/OneDrive-UniversityofCambridge/confidential_docs/safer_wearables/qualtrics_exports/combined_SAFER_Wearables.csv';
% - link key
up.paths.raw.link = '/Users/petercharlton/Library/CloudStorage/OneDrive-UniversityofCambridge/confidential_docs/safer_wearables/safer_wearables_links.csv';
% - curated datasets
up.curated.root_folder = '/Users/petercharlton/Library/CloudStorage/OneDrive-UniversityofCambridge/confidential_docs/safer_wearables/anon_dataset/';
up.curated.public_folder = [up.curated.root_folder, 'signals_public/'];
up.curated.private_folder = [up.curated.root_folder, 'signals_private/'];
up.curated.public_records_file = [up.curated.public_folder, 'RECORDS'];
up.curated.private_records_file = [up.curated.private_folder, 'RECORDS'];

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
up.redo_extraction = true;
up.timed_ecg_tols = [60*-1, 60*5];

end

function sw_id = identify_sw_id(studyID, link_key)

rel_row = find(link_key.studyID == studyID);
sw_id = link_key.sw_id(rel_row);

end

function sw_metadata = extract_bittium_faros_data(subj_details, sw_metadata, sw_counter, up)

fprintf('\n   - Extracting bittium faros data')

fprintf('\n     - Identifying file')
% bittium folder for raw data
if isempty(subj_details.curr_bittium_folder) || isnan(subj_details.curr_bittium_folder)
    return
end
curr_bittium_folder_path = [up.paths.raw.bittium_folder, num2str(subj_details.curr_bittium_folder), filesep];
% identify bittium edf
bittium_edf = dir([curr_bittium_folder_path, '*.EDF']);
if length(bittium_edf) > 1
    error('Need to add functionality for multiple EDFs')
end
file_no = 1;
bittium_edf_path = [bittium_edf(file_no).folder, filesep, bittium_edf(file_no).name];

% import data from bittium edf
fprintf('\n     - Importing from file')
data = edfread(bittium_edf_path, 'DataRecordOutputType', 'vector', 'TimeOutputType','datetime', 'SelectedSignals',["ECG", "Accelerometer_X", "Accelerometer_Y", "Accelerometer_Z"]);

% convert to table and rename variables
fprintf('\n     - Re-formatting data')
T = timetable2table(data);
T.t = T.("Record Time");
T = removevars(T, "Record Time");

% check that data are continuous
if length(unique(diff(T.t))) ~= 1
    error('data not continuous')
end

% - convert time to seconds since start date
fprintf('\n     - Removing date')
T.t = T.t - subj_details.start_date;
T.t = seconds(T.t);

% concatenate signals
fprintf('\n     - Concatenating signals')
T2.chestpatch_t_start = T.t(1);
T2.chestpatch_t_end = T.t(end)+1;
T2.ecg_fs = length(T.ECG{1});
T2.acc_fs = length(T.Accelerometer_X{1});
sig_names = T.Properties.VariableNames; sig_names(strcmp(sig_names, 't')) = [];
for sig_no = 1 : length(sig_names)
    curr_sig_name = sig_names{sig_no};
    eval(['T2.' curr_sig_name ' = vertcat(T.' curr_sig_name '{:});'])
end

% rename variables
old_names = {'ECG', 'Accelerometer_X', 'Accelerometer_Y', 'Accelerometer_Z'};
new_names = {'ecg', 'acc_x', 'acc_y', 'acc_z'};
for field_no = 1 : length(old_names)
    eval(['T2.' new_names{field_no} ' = T2.' old_names{field_no} ';'])
end
T2 = rmfield(T2, old_names);


% extract data characteristics
fprintf('\n     - Extracting data characteristics')
output_data = extract_bittium_data_characteristics(T2, subj_details.sw_id, up);

% collate pt-level characteristics
vars = fieldnames(output_data.chars);
for var_no = 1 : length(vars)
    eval(['sw_metadata.' vars{var_no} '(sw_counter) = output_data.chars.' vars{var_no} ';'])
end

% save to matlab file
fprintf('\n     - Saving to file')
save_bittium_to_file(output_data, subj_details.sw_id, up);

% output data files
% - one file per intermittent ECG (as in current files, making sure time is available, perhaps using different names for ECGs that do or don't last 30 secs)
% - one annotation file of IBIs
output_bittium_data_files(output_data, subj_details.sw_id, up);


error('start here')






end

function t = create_time_vector(t_start, t_end, fs)
t = t_start:(1/fs):(t_end+1-(1/fs));
t = t(:);
end


function sw_metadata = extract_pulseon_arr_web_data(subj_details, sw_counter, sw_metadata, up)

fprintf('\n   - Extracting PulseOn Arr web data')

% find out whether to load the data or redo the data extraction
mat_filepath = [up.curated.private_folder, 'sw_', sprintf('%03d', subj_details.sw_id), '_watchweb.mat'];
if ~up.redo_extraction && exist(mat_filepath, 'file')
    
    fprintf('\n     - Loading previously extracted data')
    load(mat_filepath)

    rel_vars = whos('watch_*');
    for var_no = 1 : length(rel_vars)
        eval(['output_data.' rel_vars(var_no).name(7:end) ' = ' rel_vars(var_no).name ';']);
    end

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
    fprintf('\n     - Finding timed ECGs')
    extracted_data = finding_timed_ecgs(extracted_data, subj_details.clock_change_log, up);

    % remove date from timestamps
    fprintf('\n     - Removing date')
    date_removed_data = remove_date_from_pulseon_arr_web(extracted_data, subj_details.start_date, up);

    % remove superfluous data (presumably generated during the download
    % process, rather than the participant wearing it)
    date_removed_data = remove_superfluous_data_from_pulseon_arr_web(date_removed_data, up);

    % extract data characteristics
    fprintf('\n     - Extracting data characteristics')
    output_data = extract_pulseon_arr_web_data_characteristics(date_removed_data, subj_details.sw_id, up);

end

% collate pt-level characteristics
vars = fieldnames(output_data.chars);
for var_no = 1 : length(vars)
    eval(['sw_metadata.' vars{var_no} '(sw_counter) = output_data.chars.' vars{var_no} ';'])
end

% save to matlab file
fprintf('\n     - Saving to file')
save_pulseon_arr_web_to_file(output_data, subj_details.sw_id, mat_filepath, up);

% output data files
% - one file per intermittent ECG (as in current files, making sure time is available, perhaps using different names for ECGs that do or don't last 30 secs)
% - one annotation file of IBIs
output_pulseon_arr_web_data_files(output_data, subj_details.sw_id, up);






end

function save_pulseon_arr_web_to_file(output_data, sw_id, filepath, up)

fields = fieldnames(output_data);
for field_no = 1 : length(fields)
    curr_field = fields{field_no};
    eval(['watch_' curr_field ' = output_data.' curr_field ';']);
end

save(filepath, 'watch_*')

end

function save_bittium_to_file(output_data, sw_id, up)

fields = fieldnames(output_data);
fields = fields(~strcmp(fields, 'chars'));
for field_no = 1 : length(fields)
    curr_field = fields{field_no};
    eval(['curr_var = output_data.' curr_field ';']);
    % check whether can be stored as integers, and if so, convert it
    curr_var = convert_to_integer_array(curr_var);
    % store
    eval(['chestpatch_' curr_field ' = curr_var;']);
    clear curr_var
end

filepath = [up.curated.private_folder, 'sw_', sprintf('%03d', sw_id), '_chestpatch'];
save(filepath, 'chestpatch_*')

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

fprintf('\n - Extracting data characteristics')

% ID
date_removed_data.chars.sw_id = sw_id;

% Find start time
rel_start_times = [date_removed_data.ibis.t(1)];
rel_end_times = [date_removed_data.ibis.t(end)];
if ~isempty(fieldnames(date_removed_data.ecg))
    rel_start_times = [rel_start_times, date_removed_data.ecg(1).t];
    rel_end_times = [rel_end_times, date_removed_data.ecg(end).t];
end
date_removed_data.chars.watch_start_time = round(seconds(min(rel_start_times)));
date_removed_data.chars.watch_end_time = round(seconds(max(rel_end_times)));
date_removed_data.chars.watch_durn_monitoring = date_removed_data.chars.watch_end_time - date_removed_data.chars.watch_start_time;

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
%             if target_date_time < date_removed_data.chars.watch_start_time || target_date_time < date_removed_data.chars.watch_end_time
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
date_removed_data.chars.watch_no_ecgs = length(t);
date_removed_data.chars.watch_no_ecgs_complete = sum(compl);
date_removed_data.chars.watch_no_ecgs_timed = sum(timed);
date_removed_data.chars.watch_no_ecgs_complete_timed = sum(compl & timed);
if num_ecgs > 0
    date_removed_data.chars.watch_no_ecgs_night = sum(at_night);
    date_removed_data.chars.watch_no_ecgs_complete_night = sum(compl & at_night);
else
    date_removed_data.chars.watch_no_ecgs_night = 0;
    date_removed_data.chars.watch_no_ecgs_complete_night = 0;
end
date_removed_data.chars.watch_no_time_opportunities = counter;
if ~isempty(t)
    date_removed_data.chars.watch_time_bet_first_last_ecg = round(seconds(t(end)-t(1)));
    date_removed_data.chars.watch_time_bet_first_last_complete_ecg = round(seconds(t(find(compl,1,'last'))-t(find(compl,1,'first'))));
else
    date_removed_data.chars.watch_time_bet_first_last_ecg = nan;
    date_removed_data.chars.watch_time_bet_first_last_complete_ecg = nan;
end
date_removed_data.chars.watch_time_bet_first_last_ibi = round(seconds(date_removed_data.ibis.t(end)-date_removed_data.ibis.t(1)));
date_removed_data.chars.watch_prop_ibi_interp = 0.1*round(10*100*mean(date_removed_data.ibi_analysis.ibi_class>0));
date_removed_data.chars.watch_prop_ibi_no_arr = 0.1*round(10*100*mean(date_removed_data.ibi_analysis.ibi_class==1)/mean(date_removed_data.ibi_analysis.ibi_class>0));
date_removed_data.chars.watch_prop_ibi_poss_arr = 0.1*round(10*100*mean(date_removed_data.ibi_analysis.ibi_class==2)/mean(date_removed_data.ibi_analysis.ibi_class>0));
ibi_night_log = rem(hours(date_removed_data.ibi_analysis.t_start),24) >= 22 | ...
    rem(hours(date_removed_data.ibi_analysis.t_end),24) <= 6;
date_removed_data.chars.watch_prop_ibi_interp_night = 0.1*round(10*100*mean(date_removed_data.ibi_analysis.ibi_class(ibi_night_log)>0));
date_removed_data.chars.watch_prop_ibi_interp_day = 0.1*round(10*100*mean(date_removed_data.ibi_analysis.ibi_class(~ibi_night_log)>0));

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
date_removed_data.chars.watch_no_compl_pq_ecgs = no_pq;
date_removed_data.chars.watch_no_compl_pq_ecgs_timed = no_pq_timed;
date_removed_data.chars.watch_no_compl_pq_ecgs_night = no_pq_night;
date_removed_data.chars.watch_no_compl_is_ecgs = no_is;
date_removed_data.chars.watch_no_compl_is_ecgs_timed = no_is_timed;
date_removed_data.chars.watch_no_compl_is_ecgs_night = no_is_night;

end

function date_removed_data = extract_bittium_data_characteristics(date_removed_data, sw_id, up)

fprintf('\n - Extracting data characteristics')

% ID
date_removed_data.chars.sw_id = sw_id;

% Find start time
date_removed_data.chars.chestpatch_start_time = date_removed_data.t_ecg(1);
date_removed_data.chars.chestpatch_end_time = ceil(date_removed_data.t_ecg(end));
date_removed_data.chars.chestpatch_durn_monitoring = date_removed_data.chars.chestpatch_end_time - date_removed_data.chars.chestpatch_start_time;

end

function output_pulseon_arr_web_data_files(extracted_data, sw_id, up)

fprintf('\n - Outputting data files')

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
fprintf('\n   - Outputting wrist ECGs')
export_wecgs(extracted_data, sw_id, up);

% - IBI files
fprintf('\n   - Outputting wrist IBIs')
export_wibis(extracted_data, sw_id, up);

% - IBI analysis files
fprintf('\n   - Outputting wrist IBI analysis')
export_wibi_analysis(extracted_data, sw_id, up);




end

function output_bittium_data_files(extracted_data, sw_id, up)

fprintf('\n - Outputting data files')


do_digital = false;

%% Export wrist ECGs

% Refer to ECGs as: sw_###_wecg_####### (sw ID and no. secs since 00:00 on day 1)

wecg_metadata_public = table;
wecg_metadata_private = table;

public_outpath = [up.curated.public_folder, 'sw_', sprintf('%03d', sw_id)];
if ~exist(public_outpath, 'dir')
    mkdir(public_outpath)
end
private_outpath = [up.curated.private_folder, 'sw_', sprintf('%03d', sw_id)];
if ~exist(private_outpath, 'dir')
    mkdir(private_outpath)
end

public_ecg_counter = 0;
for ecg_no = 1 : length(extracted_data.ecg)
    curr_ecg = extracted_data.ecg(ecg_no);

    % calc no. secs since start
    secs_since_start = seconds(curr_ecg.t);

    % add metadata
    wecg_metadata_private.duration(ecg_no) = (length(curr_ecg.v)-1)/curr_ecg.fs;
    wecg_metadata_private.duration(ecg_no) = floor(10*wecg_metadata_private.duration(ecg_no))/10;  % round to 1 dp
    wecg_metadata_private.t(ecg_no) = floor(secs_since_start);
    
    % only export if duration is >= 30 secs
    if wecg_metadata_private.duration(ecg_no) < 30
        continue
    end

    public_ecg_counter = public_ecg_counter + 1;
    
    % add more metadata
    wecg_metadata_public.duration(public_ecg_counter) = wecg_metadata_private.duration(ecg_no);
    wecg_metadata_public.t(public_ecg_counter) = wecg_metadata_private.t(ecg_no);
    for tag_no = 0:11
        eval(['wecg_metadata_private.cl_tag_' num2str(tag_no) '(ecg_no) = 0;']);
    end
    for s = 1 : length(curr_ecg.cl_tags)
        curr_tag = curr_ecg.cl_tags(s);
        eval(['wecg_metadata_private.cl_tag_' num2str(curr_tag) '(ecg_no) = 1;']);
    end
    
    % obtain filename
    filepath = ['sw_', sprintf('%03d', sw_id), '_wecg_' sprintf('%07d', floor(secs_since_start))];
    if ~ismember('filename', wecg_metadata_private.Properties.VariableNames)
        wecg_metadata_private.filename = strings(height(wecg_metadata_private), 1); % Initialize column
        wecg_metadata_public.filename = strings(height(wecg_metadata_public), 1); % Initialize column
    end
    [wecg_metadata_public.filename(public_ecg_counter), wecg_metadata_private.filename(ecg_no)] = deal(filepath);
    
    % obtain signals
    raw_ecg = curr_ecg.v;
    filtered_ecg = curr_ecg.cl_v(:,1);
    fs = curr_ecg.fs;

    % save public ECG signal
    info_str = '';
    cd(public_outpath);
    if do_digital
        [raw_ecg, raw_ecg_offset, raw_ecg_bit_res] = centre_sig(raw_ecg);
        mat2wfdb(raw_ecg, filepath, fs, raw_ecg_bit_res, 'unknown', info_str, 1, {'ECG lead I (raw)'}, -1*raw_ecg_offset, [], 1); %, 'first_time', curr_ecg.t);
    else
        mat2wfdb(raw_ecg, filepath, fs, [], 'unknown', info_str, [], {'ECG lead I (raw)'}); %, 'first_time', curr_ecg.t);
    end
    
    % Combine signals into a matrix (each signal as a column)
    if do_digital
        [filtered_ecg, filtered_ecg_offset, filtered_ecg_bit_res] = centre_sig(filtered_ecg);
        offset_matrix = [raw_ecg_offset; filtered_ecg_offset];
        bit_res_matrix = max([raw_ecg_bit_res; filtered_ecg_bit_res]);
    end
    signal_matrix = [raw_ecg, [filtered_ecg; zeros(length(raw_ecg)-length(filtered_ecg),1)]];
    
    cd(private_outpath)
    if do_digital
        mat2wfdb(signal_matrix, filepath, fs, bit_res_matrix, 'unknown', info_str, 1, {'ECG lead I (raw)', 'ECG lead I (filtered)'}, -1*offset_matrix, [], 1);
    else
        mat2wfdb(signal_matrix, filepath, fs, [], 'unknown', info_str, [], {'ECG lead I (raw)', 'ECG lead I (filtered)'});
    end

    % add line to records files
    line_to_write = ['sw_', sprintf('%03d', sw_id), filesep, filepath];
    writelines(line_to_write, up.curated.public_records_file,WriteMode="append");
    writelines(line_to_write, up.curated.private_records_file,WriteMode="append");

end

%% Export wrist ECG metadata

% rearrange vars
wecg_metadata_public = movevars(wecg_metadata_public,"filename",'Before',"duration");
wecg_metadata_private = movevars(wecg_metadata_private,"filename",'Before',"duration");

cd(public_outpath);
filename = ['sw_', sprintf('%03d', sw_id), '_wecg_metadata.csv'];
writetable(wecg_metadata_public, filename);

cd(private_outpath);
filename = ['sw_', sprintf('%03d', sw_id), '_wecg_metadata.csv'];
writetable(wecg_metadata_private, filename);

end

function export_wibi_analysis(data, sw_id, up)

% Export wrist IBI analysis to a CSV annotation file

% Obtain IBIs
T = table(seconds(data.ibi_analysis.t_start), seconds(data.ibi_analysis.t_end), data.ibi_analysis.ibi_class, ...
    'VariableNames', {'Start Time (s)', 'End Time (s)', 'IBI class'}); % Create a table

% Generate filename
filename = sprintf('sw_%03d_wibi_analysis.csv', sw_id);

% Write CSV file to both public and private datasets
[public_outpath, private_outpath] = generate_outpaths(sw_id, up);
writetable(T, fullfile(private_outpath, filename));

fprintf('\n     - CSV files of IBI analysis saved: %s\n', filename);

end

function export_wibis(data, sw_id, up)

% Export wrist IBIs to a CSV annotation file

% Obtain IBIs
T = table(seconds(data.ibis.t), data.ibis.v, ...
    'VariableNames', {'Time (s)', 'IBI (ms)'}); % Create a table

% Generate filename
filename = sprintf('sw_%03d_wibis.csv', sw_id);

% Write CSV file to both public and private datasets
[public_outpath, private_outpath] = generate_outpaths(sw_id, up);
paths = {public_outpath, private_outpath};
for path_no = 1:length(paths)
    writetable(T, fullfile(paths{path_no}, filename));
end

fprintf('\n     - CSV files of IBIs saved: %s\n', filename);

end


function export_wecgs(extracted_data, sw_id, up)

do_digital = false;

%% Export wrist ECGs

% Refer to ECGs as: sw_###_wecg_####### (sw ID and no. secs since 00:00 on day 1)

wecg_metadata_public = table;
wecg_metadata_private = table;

[public_outpath, private_outpath] = generate_outpaths(sw_id, up);

public_ecg_counter = 0;
if ~isempty(fieldnames(extracted_data.ecg))
    for ecg_no = 1 : length(extracted_data.ecg)
        curr_ecg = extracted_data.ecg(ecg_no);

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
        filepath_raw = ['sw_', sprintf('%03d', sw_id), '_wecg_' sprintf('%07d', floor(secs_since_start))];
        filepath_filt = ['sw_', sprintf('%03d', sw_id), '_wecg_' sprintf('%07d', floor(secs_since_start)), '_filt'];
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
            mat2wfdb(raw_ecg, filepath_raw, fs, [], 'unknown', info_str, [], {'ECG lead I (raw)'}); %, 'first_time', curr_ecg.t);
            mat2wfdb(filt_ecgs, filepath_filt, fs_ds, [], 'unknown', info_str, [], filt_ecg_sig_names); %, 'first_time', curr_ecg.t);
        end

        % Combine signals into a matrix (each signal as a column)
        if do_digital
            [filtered_ecg, filtered_ecg_offset, filtered_ecg_bit_res] = centre_sig(filtered_ecg);
            offset_matrix = [raw_ecg_offset; filtered_ecg_offset];
            bit_res_matrix = max([raw_ecg_bit_res; filtered_ecg_bit_res]);
        end
        signal_matrix = [raw_ecg, [filtered_ecg; zeros(length(raw_ecg)-length(filtered_ecg),1)]];

        cd(private_outpath)
        if do_digital
            mat2wfdb(signal_matrix, filepath_raw, fs, bit_res_matrix, 'unknown', info_str, 1, {'ECG lead I (raw)', 'ECG lead I (filtered)'}, -1*offset_matrix, [], 1);
        else
            mat2wfdb(signal_matrix, filepath_raw, fs, [], 'unknown', info_str, [], {'ECG lead I (raw)', 'ECG lead I (filtered)'});
            mat2wfdb(filt_ecgs, filepath_filt, fs_ds, [], 'unknown', info_str, [], filt_ecg_sig_names);
        end

        % add line to records files
        line_to_write = ['sw_', sprintf('%03d', sw_id), filesep, filepath_raw];
        writelines(line_to_write, up.curated.public_records_file,WriteMode="append");
        writelines(line_to_write, up.curated.private_records_file,WriteMode="append");
        line_to_write = ['sw_', sprintf('%03d', sw_id), filesep, filepath_filt];
        writelines(line_to_write, up.curated.public_records_file,WriteMode="append");
        writelines(line_to_write, up.curated.private_records_file,WriteMode="append");
        
    end
end

%% Export wrist ECG metadata

if ~isempty(wecg_metadata_public)

    % rearrange vars
    wecg_metadata_public = movevars(wecg_metadata_public,"filename",'Before',"duration");
    wecg_metadata_private = movevars(wecg_metadata_private,"filename",'Before',"duration");

    cd(public_outpath);
    filename = ['sw_', sprintf('%03d', sw_id), '_wecg_metadata.csv'];
    writetable(wecg_metadata_public, filename);

    cd(private_outpath);
    filename = ['sw_', sprintf('%03d', sw_id), '_wecg_metadata.csv'];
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

function [public_outpath, private_outpath] = generate_outpaths(sw_id, up)

public_outpath = [up.curated.public_folder, 'sw_', sprintf('%03d', sw_id)];
if ~exist(public_outpath, 'dir')
    mkdir(public_outpath)
end
private_outpath = [up.curated.private_folder, 'sw_', sprintf('%03d', sw_id)];
if ~exist(private_outpath, 'dir')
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
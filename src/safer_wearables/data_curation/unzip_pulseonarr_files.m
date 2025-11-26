function unzip_pulseonarr_files

% Used to unzip PulseOn Arr raw data files, stored in the
% 'sensor_data_zips' folder.

% Directory containing the zip files
zipDir = '/Users/petercharlton/Library/CloudStorage/OneDrive-UniversityofCambridge/SAFER_wearables_transfers/PulseOnArr_data_transfers/sensor_data_zips/';
zipDir = '/Volumes/T7/SAFER_Wearables_raw_data/PulseOnArr_data_transfers/sensor_data_zips/';

% List all zip files
zipFiles = dir(fullfile(zipDir, '*.zip'));
zipFiles = zipFiles(~startsWith({zipFiles.name}, '.'));

for k = 1 : length(zipFiles)
    zipPath = fullfile(zipDir, zipFiles(k).name);
    [~, zipBaseName] = fileparts(zipFiles(k).name);  % name without .zip

    % Unzip into same directory
    fprintf('\n - unzipping %s', zipBaseName)
    filenames = unzip(zipPath, zipDir);

    % identify new folder
    new_folder = filenames{1};
    if ~isequal(new_folder(end), filesep)
        error('this shouldnt happen')
    end
    fprintf('\n   - Unzipped to: %s', new_folder)

    % Construct full paths
    newPath = fullfile(zipDir, zipBaseName);

    % Rename extracted item to zip name (if not already named correctly)
    movefile(new_folder, newPath)
    fprintf('\n   - Moved from %s to %s', new_folder, zipBaseName)
    
end

fprintf('\nAll zip files processed.');

end
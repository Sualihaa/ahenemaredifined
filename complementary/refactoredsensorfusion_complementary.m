clear; clc;

folder_path = 'C:\Users\Nasara\Desktop\sensorfusion\P018\Without\t1';
filePattern = fullfile(folder_path, '*.txt');
txtFiles = dir(filePattern);

% Preallocate
rawData = cell(1, length(txtFiles));
timestamps = cell(1, length(txtFiles));
fileNames = cell(1, length(txtFiles));

% Read data
for k = 1:length(txtFiles)
    baseFileName = txtFiles(k).name;
    fullFileName = fullfile(txtFiles(k).folder, baseFileName);
    fprintf('Now reading %s\n', fullFileName);
    
    T = readtable(fullFileName, 'VariableNamingRule', 'preserve');
    varNames = matlab.lang.makeValidName(T.Properties.VariableNames);
    T.Properties.VariableNames = varNames;
    
    rawData{k} = T;
    fileNames{k} = baseFileName;
    
    timestamps{k} = datetime(T.Timestamp, "ConvertFrom", "epochtime", 'TicksPerSecond', 1e3);
end

% Get trial ID from any file (assume consistent naming)
parts = strsplit(fileNames{1}, {'_', '.'});

% Sync timestamps
[dt_start, dt_end, sens_times] = getSyncIndicesDatetime(timestamps);

% Sensor names
sensor_names = {'time'};
all_sensor_qahrs = sens_times; % start with time column

for sensor_it = 1:length(txtFiles)
    curr_file = txtFiles(sensor_it).name;
    curr_data = rawData{sensor_it};

    % Determine sensor name
    if contains(lower(curr_file), 'lowerback'), sens_name = 'pelvis_imu';
    elseif contains(lower(curr_file), 'rightthigh'), sens_name = 'femur_r_imu';
    elseif contains(lower(curr_file), 'leftthigh'), sens_name = 'femur_l_imu';
    elseif contains(lower(curr_file), 'rightshank'), sens_name = 'tibia_r_imu';
    elseif contains(lower(curr_file), 'leftshank'), sens_name = 'tibia_l_imu';
    elseif contains(lower(curr_file), 'rightfoot'), sens_name = 'calcn_r_imu';
    elseif contains(lower(curr_file), 'leftfoot'), sens_name = 'calcn_l_imu';
    else, sens_name = ['sensor' num2str(sensor_it)];
    end
    sensor_names{end+1} = sens_name;

    % Get interval
    idx1 = dt_start(sensor_it);
    idx2 = dt_end(sensor_it);

    % Preprocess signals
    acc = table2array(curr_data(idx1:idx2, ["Acc_X", "Acc_Y", "Acc_Z"])) * 9.80665 / 1000;
    gyro = convangvel(table2array(curr_data(idx1:idx2, ["Gyro_X", "Gyro_Y", "Gyro_Z"])), 'deg/s', 'rad/s');
    mag = table2array(curr_data(idx1:idx2, ["Magn_X", "Magn_Y", "Magn_Z"])) * 0.1;

    % Orientation estimation
    Fs = 100;
    cfilt = complementaryFilter('SampleRate', Fs);
    numSamples = size(acc, 1);
    qahrs = quaternion.zeros(numSamples, 1);

    for ii = 1:numSamples
        qahrs(ii) = cfilt(acc(ii, :), gyro(ii, :), mag(ii, :));
    end

    % Store quaternion
    all_sensor_qahrs = [all_sensor_qahrs, compact(qahrs)];
end

% Save to OpenSim STO
q_data.data = all_sensor_qahrs;
q_data.time = seconds(sens_times); % seconds from start
q_data.headers = sensor_names;
q_data.Rate = 100;

out_name = [parts{1} '_orientations.sto'];
writeSTO_IMU_double_corrected(q_data, out_name, folder_path);

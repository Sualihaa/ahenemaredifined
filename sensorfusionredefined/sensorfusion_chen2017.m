
addpath('C:\Users\USER\Desktop\sensorfusion\MADGWICK\quaternion_library');      % include quaternion library

clear all;
clc;

folder_path = "C:\Users\USER\Desktop\ahenemaredifined\idledata1.txt";  

% Get all .txt files in the specified folder
filePattern = fullfile(folder_path, '*.txt');
txtFiles = dir(filePattern);

% Preallocate cell arrays to hold data and time vectors
data = cell(1, length(txtFiles));
timestamps = cell(1, length(txtFiles));
fileNames = cell(1, length(txtFiles));
%%
%%
%%
% Read data from each file
for k = 1:length(txtFiles)
    baseFileName = txtFiles(k).name;
    fullFileName = fullfile(txtFiles(k).folder, baseFileName);
    fprintf('Now reading %s\n', fullFileName);
    data{k} = readtable(fullFileName, 'VariableNamingRule', 'preserve');
    fileNames{k} = baseFileName;
    
    % Sanitize variable names
    varNames = data{k}.Properties.VariableNames;
    varNames = matlab.lang.makeValidName(varNames);
    data{k}.Properties.VariableNames = varNames;
    
    %Get trial number
    parts = strsplit(fileNames{1},{'_','.'});
    
    % Extract and convert timestamps
    timestamps{k} = datestr(datetime(data{k}.Timestamp,"ConvertFrom","epochtime",'TicksPerSecond',1e3,"Format","dd-MMM-uuuu HH:mm:ss.SSS"),'SS.FFF');
end

%%
% Determine common time range (indices of start and end) across all sensors
%dt_start - array containing start index for each column/sensor
%dt_end - array containing end index for each column/sensor
%To validate check that (dt_end - dt_start) is the same for all columns/sensors
[dt_start, dt_end, sens_times] = getSyncIndices_alt(timestamps);

%%
%sensor_names = cell(1,length(txtFiles));
sensor_names = 'time';

all_sensor_qahrs = double(string(sens_times));

for sensor_it = 1:length(txtFiles)
    
    curr_sens = txtFiles(sensor_it);
    curr_sens_file = curr_sens.name;
    
    %Retrieve the sensor bodies and assign
    if contains(lower(curr_sens_file),'waist')
        sens_name = 'pelvis_imu';
    elseif contains(lower(curr_sens_file),'right_thigh')
        sens_name = 'femur_r_imu';
    elseif contains(lower(curr_sens_file),'left_thigh')
        sens_name = 'femur_l_imu';
    elseif contains(lower(curr_sens_file),'right_shank')
        sens_name = 'tibia_r_imu';
    elseif contains(lower(curr_sens_file),'left_shank')
        sens_name = 'tibia_l_imu';
    elseif contains(lower(curr_sens_file),'right_foot')
        sens_name = 'calcn_r_imu';
    elseif contains(lower(curr_sens_file),'left_foot')
        sens_name = 'calcn_l_imu';
    end
    
    %sensor_names{sensor_it} = sens_name;
    sensor_names = [sensor_names,'\t',sens_name];
    
    % Read the table
    fullFileName = fullfile(folder_path, curr_sens_file);
    data = readtable(fullFileName, 'VariableNamingRule', 'preserve');

    % Get the variable names
    varNames = data.Properties.VariableNames;

    % Replace spaces and special characters
    varNames = matlab.lang.makeValidName(varNames);

    % Assign the modified variable names back to the table
    data.Properties.VariableNames = varNames;

    newData = data(:, ["Acc_X", "Acc_Y", "Acc_Z", "Gyro_X", "Gyro_Y", "Gyro_Z", "Magn_X", "Magn_Y", "Magn_Z"]);

    % Create sensor data struct
    sensorData.Acceleration = struct('Acc_X', [], 'Acc_Y', [], 'Acc_Z', []);
    sensorData.AngularVelocity = struct('Gyro_X', [], 'Gyro_Y', [], 'Gyro_Z', []);
    sensorData.MagneticField = struct('Magn_X', [], 'Magn_Y', [], 'Magn_Z', []);

    % % Assign data to the fields
    % sensorData.Acceleration.Acc_X = data.Acc_X(dt_start(sensor_it):dt_end(sensor_it))* 9.80665 / 1000; %convert to meters squared per second
    % sensorData.Acceleration.Acc_Y = data.Acc_Y(dt_start(sensor_it):dt_end(sensor_it))* 9.80665 / 1000;
    % sensorData.Acceleration.Acc_Z = data.Acc_Z(dt_start(sensor_it):dt_end(sensor_it))* 9.80665 / 1000;
    % 
    % 
    % 
    % sensorData.AngularVelocity.Gyro_X = convangvel(data.Gyro_X(dt_start(sensor_it):dt_end(sensor_it)),'deg/s','rad/s');   %convert to radians per second
    % sensorData.AngularVelocity.Gyro_Y = convangvel(data.Gyro_Y(dt_start(sensor_it):dt_end(sensor_it)),'deg/s','rad/s');
    % sensorData.AngularVelocity.Gyro_Z = convangvel(data.Gyro_Z(dt_start(sensor_it):dt_end(sensor_it)),'deg/s','rad/s');
    % 
    % sensorData.MagneticField.Magn_X = data.Magn_X(dt_start(sensor_it):dt_end(sensor_it)) * 0.1;    % Convert mG to µT
    % sensorData.MagneticField.Magn_Y = data.Magn_Y(dt_start(sensor_it):dt_end(sensor_it)) * 0.1;
    % sensorData.MagneticField.Magn_Z = data.Magn_Z(dt_start(sensor_it):dt_end(sensor_it)) * 0.1;


    % Id.Fs = 100;  % Set the initial value for Fs (sampling rate)
    % Id.sensorData = sensorData;  % Assign the sensorData struct to the field in Id
    % 
    % eulerAngles = zeros(size(Id.sensorData.Acceleration.Acc_X, 1), 3); % Initialize array to store Euler angles
    % 
    % AHRS = MadgwickAHRS('SamplePeriod', 1/Id.Fs, 'Beta', 0.041);
    % qahrs = zeros(size(Id.sensorData.Acceleration.Acc_X, 1),4);
    % 
    % for ii = 1:size(Id.sensorData.Acceleration.Acc_X, 1)
    %     acc = [Id.sensorData.Acceleration.Acc_X(ii), Id.sensorData.Acceleration.Acc_Y(ii), Id.sensorData.Acceleration.Acc_Z(ii)];
    %     gyro = [Id.sensorData.AngularVelocity.Gyro_X(ii), Id.sensorData.AngularVelocity.Gyro_Y(ii), Id.sensorData.AngularVelocity.Gyro_Z(ii)];
    %     mag = [Id.sensorData.MagneticField.Magn_X(ii), Id.sensorData.MagneticField.Magn_Y(ii), Id.sensorData.MagneticField.Magn_Z(ii)];
    % 
    %     AHRS.Update(gyro, acc, mag);
    %     qahrs(ii,:) = AHRS.Quaternion;
    % 
    % 
    % end

   %%
    accel = [data.Acc_X, data.Acc_Y, data.Acc_Z] * 9.80665 / 1000;
    gyro = [data.Gyro_X, data.Gyro_Y, data.Gyro_Z];
    gyro = convangvel(gyro, 'deg/s', 'rad/s');
    mag = [data.Magn_X, data.Magn_Y, data.Magn_Z] * 0.1;

    accel = accel(dt_start(sensor_it):dt_end(sensor_it),:);
    gyro = gyro(dt_start(sensor_it):dt_end(sensor_it),:);
    mag = mag(dt_start(sensor_it):dt_end(sensor_it),:);

    freq = 100;
    InitialError = 0.01;
    gyroNoise = [0.05, 0.5, 2];
    accelNoise = [0.1, 1.0, 2];
    magNoise = [0.1, 1.0, 10];
    gyroBias = 0.05;
    ca = 0.9;
    cb = 0.9;
    QS = [1 2];

    q_output = Chen2017_HS(gyro, accel, mag, freq, InitialError, ...
        gyroNoise, accelNoise, gyroBias, magNoise, ca, cb, QS);
    % Extract the scalar and vector parts of the quaternion
    qahrs_double = qahrs;    

    % Store the quaternion components in the array
    all_sensor_qahrs = horzcat(all_sensor_qahrs,qahrs_double);
    
    clear qahrs
    
end

%%
%Use the quaternion double matrix
q_data.data = all_sensor_qahrs;
q_data.time = all_sensor_qahrs(:,1);
q_data.headers = sensor_names;
q_data.Rate = 100;

out_fldr = folder_path;
out_name = [parts{1} '_orientations_magwick.sto'];

writeSTO_IMU_double(q_data,out_name,out_fldr);




%%
function [start_indices, end_indices, times] = getSyncIndices_alt(dt_timestamps)
    % Get the number of columns (sensors)
    numCols = size(dt_timestamps, 2);
    
    %redefine times
    new_dt_timestamps = cell(1,numCols);
    for col = 1:numCols
        
        temp = double(string(dt_timestamps{col}));
        N = length(temp);
        strt = temp(1);
        
        temp2 = strt + (0:N-1)*0.01;
        
        new_dt_timestamps{col} = temp2';        
    end
    
    %find column with max start time
    t_min = 0;
    for col = 1:numCols
        
        temp_min = min(new_dt_timestamps{col});
        
        if temp_min>t_min
            t_min = temp_min;
            strt_col = col;
        end
    end
    
    % Initialize the common elements set with the elements of the first column
    %commonElements = double(string(dt_timestamps{1}));
    commonElements = new_dt_timestamps{strt_col};
        
    %tolerance = 0.008;
    tolerance = 0.005;
    
    % Intersect with elements of the remaining columns
    for col = 1:numCols
        commonElements = intersectWithTolerance(commonElements, new_dt_timestamps{col},tolerance);
    end
    
    % If there are common elements, return the first one that appears in the original matrix order
    if ~isempty(commonElements)
        % Flatten the matrix to search in original order
        db_dt_timestamps = new_dt_timestamps; %cellfun(@(x) double(string(x)),dt_timestamps,'UniformOutput',false);
        matrix_flat = vertcat(db_dt_timestamps{:});
        for i = 1:length(matrix_flat)
            if ismember(matrix_flat(i), commonElements) && matrix_flat(i) == commonElements(1)
                firstcommonElement = matrix_flat(i);
                
            elseif ismember(matrix_flat(i), commonElements) && matrix_flat(i) == commonElements(end)
                lastcommonElement = matrix_flat(i);
                break;
            end
        end
        
        % Find the index of the first common element in each column
        start_indices = zeros(1, numCols);
        for col = 1:numCols
            start_indices(col) = find(abs(db_dt_timestamps{col} - firstcommonElement) <= tolerance, 1);
        end
        
        % Find the index of the last common element in each column
        end_indices = zeros(1, numCols);
        for col = 1:numCols
            end_indices(col) = find(abs(db_dt_timestamps{col} - lastcommonElement) <= tolerance, 1);
        end
        
        %Select the sync timepoints
        times = db_dt_timestamps{1}(start_indices(1):end_indices(1));
        times = times - firstcommonElement;
        
    else
        % If no common element is found, return empty
        firstcommonElement = [];
        start_indices = [];
        end_indices = [];
        times = [];
    end
end

function result = intersectWithTolerance(a, b, tol)
    % Helper function to perform set intersection with tolerance
    result = [];
    for i = 1:length(a)
        if any(abs(b - a(i)) <= tol)
            result = [result; a(i)];
        end
    end
    result = unique(result,'stable');
end


%%

function [] = writeSTO_IMU_double(imu_Data,fName,out_FOLDER)

    %%Define parameters
    DataRate = num2str(imu_Data.Rate);            
	datatype = 'Quaternion';
	version = num2str(3);
	OpenSimVersion = num2str(4.5);
    
    headers = imu_Data.headers;
    imu_data = imu_Data.data;   
    
    %Create new file and write
	newSTO = fopen(fullfile(out_FOLDER,fName),'w');
    
    if newSTO < 0
		fprintf('\nERROR: %s could not be opened for writing...\n\n',name);
		return
    end
    
    % write the header information
	fprintf(newSTO,'DataRate=%s\n',DataRate);
	fprintf(newSTO,'DataType=%s\n', datatype); 
	fprintf(newSTO,'Version=%s\n',version); 
	fprintf(newSTO,'OpenSimVersion=%s\n',OpenSimVersion); 			
	fprintf(newSTO,'endheader\n');
    
    fprintf(newSTO,string(headers));
    
    %write the IMU data
    nRows = size(imu_data,1);
    nCols = 1+(size(imu_data,2)-1)/4;
	for i = 1:nRows
		fprintf(newSTO,'\n');
        
		for j = 1:nCols
			if j==1
                fprintf(newSTO, '%g\t', imu_data(i)); %for time column
            else
                qt = imu_data(i,(4*j)-6:(4*j)-3);
				fprintf(newSTO, '%0.8f,%0.8f,%0.8f,%0.8f\t', qt);
            end			
        end
    end
    
    fclose(newSTO);
    
end

%%

%% This code and its associated data can be used subject to citing the following research works:

% [Ref1]Howard Chen et al., "Effects of Movement Speed and Magnetic
% Disturbance on the Accuracy of Inertial Measurement Units"
% Proceedings of the Human Factors and Ergonomics Society 2017 Annual Meeting.

% [Ref2] M. Nazarahari, H. Rouhani, "Sensor Fusion Algorithms for Orientation
% Tracking via Magnetic and Inertial Measurement Units: An Experimental 
% Comparison Survey", 2021 (Under Review).

% [Ref3] M. Nazarahari, H. Rouhani, "Adaptive Gain Regulation of Sensor Fusion
% Algorithms for Orientation Estimation with Magnetic and Inertial
% Measurement Units", IEEE Transactions on Instrumentation and Measurement,
% VOL. 70, 2020.

%============================================================================
% Copyright (C) 2019, Milad Nazarahari, University of Alberta, December 2020
% 
% Permission is hereby granted, free of charge, to any person obtaining a
% copy of this software and associated documentation files (the "Software"),
% to use the software as is "ONLY" for non-commercial purposes. Also, 
% modification, merging, publishing, and distributing the Software or part of it
% are permitted provided that the following conditions are met:

% (1) Each user MUST check the original license of the Software generated by its
% original author(s) and comply with all the limitations/restrictions of
% the original license.

% (2) The above copyright notice and this permission notice shall be included in
% all copies or substantial portions of the Software.

% (3) For all non-commercial purposes: this Software and its associated data
% can be used subject to obtaining written permission for contributors
% or the citing the research works mentiond above.

% (4) For commercial purposes:  Contact Milad Nazarahari (nazaraha@ualberta.ca) 
% or Dr. Hossein Rouhani (hrouhani@ualberta.ca).

% THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
% IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
% FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.  IN NO EVENT SHALL
% THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
% LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
% FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER
% DEALINGS IN THE SOFTWARE.
%============================================================================

%% Sensor Fusion Algorithm

function [ out ]= Chen2017_HS(gyro, accel, mag, freq, InitialError, ...
    gyroNoise, accelNoise, gyroBias, magNoise, ca, cb, QS)
    % This function implements  the sensor fusion algorithm proposed in
    % Howard Chen, 2016 as a part of research on human motion monitoring
    % The description of this code is not available as a PUBLCATION,
    % but you can cite:
    % "Effects of Movement Speed and Magnetic Disturbance on the Accuracy of Inertial Measurement Units"
    % by Howard Chen et al.,
    % Proceedings of the Human Factors and Ergonomics Society 2017 Annual Meeting
    % https://doi.org/10.1177/1541931213601745
    
    % Find the ORIGINAL code developed by the authors at:
    % "https://github.com/how-chen/Biomech"
    
    % The ORIGINAL code was modified by Milad Nazarahari
    % (nazaraha@ualberta.ca), during Ph.D. studies under supervision of Dr. H. Rouhani
    % (hrouhani@ualberta.ca), University of Alberta, December 2020 as a part of
    % a comparative/benchmarking sutdy.
    
    % The MATLAB code performs the operations of the ORIGINAL code except for:
    % reference acceleration/magnetic field (Earth's magnetic field)
    % was obtained from sensor readout during motionless perioed at the begining of the experiment
    % & implementing adaptive parameter tuning (hard-switch)
    
    %  --------------- INPUT ---------------
    % accel   = Nx3 (m/s^2)
    % gyro	  = Nx3 (rad/s)
    % mag	  = Nx3 (a.u.) normalized units
    % freq    = IMU sampling frequency (Hz)
    
    % InitialError: Initial covariance error matrix
    
    % gyroNoise        = gyrsocope noise for process noise covariance matrix
    % (3x1) vector, the third element is the threshold for switching between
    % elments 1 (static) and 2 (dynamic)
    
    % accelNoise        = acceleration noise for measurement noise covariance matrix
    % (3x1) vector, the third element is the threshold for switching between
    % elments 1 (static) and 2 (dynamic)
    
    % magNoise        = magnetometer noise for measurement noise covariance matrix
    % (3x1) vector, the third element is the threshold for switching between
    % elments 1 (static) and 2 (dynamic)
    
    % gyroBias = gyrsocope bias for process noise covariance matrix
    % ca    = Accelerometer weight in first-order auto-regressive processes (0 to1)
    % cb    = Magnetometer weight in first-order auto-regressive processes (0 to1)
    % QS    = 1x2 quiet standing period at the begining of the trial (seconds)
    
    %Sampling Period
    dT=1/freq;
    
    %Variable Initialization
    A=eye(10);
    P = InitialError * eye(10,10);
    W=zeros(10,9);
    H=zeros(6,10);
    
    %Process Covariance Matrix
    Q=eye(9);
    Q(1:3,1:3)=gyroNoise(1)^2.*eye(3);
    Q(4:6,4:6)=gyroBias^2.*eye(3);
    Q(7:9,7:9)=eye(3);
    
    %Measurement Covariance Matrix
    R=eye(6);
    R(1:3,1:3)=accelNoise(1).*eye(3);
    R(4:6,4:6)=magNoise(1).*eye(3);
    
    %Variable constants
    g=[0 0 norm(mean(accel(QS(1)*freq:QS(2)*freq,:)))];
    H(1:3,8:10)=eye(3);
    A(8:10,8:10)=ca.*eye(3);
    W(5:7,4:6)= dT*eye(3);
    W(8:10,7:9)=cb*eye(3);
    
    x=[1 0 0 0 0 0 0 0 0 0]';
    out=zeros(length(accel),10);
    
    m_ref = norm(mean(mag(QS(1)*freq:QS(2)*freq, :)));
    acc_ref = norm(mean(accel(QS(1)*freq:QS(2)*freq,:)));
    
    for i=1:1:length(accel)
    % Updating Gyro noise adaptively (Q)
    if norm(gyro(i,:)) <= gyroNoise(3)
        Q(1:3,1:3)=gyroNoise(1)^2.*eye(3);
    else
        Q(1:3,1:3)=gyroNoise(2)^2.*eye(3);
    end
    
    % Updating Acc noise adaptively (R)
    if abs(norm(accel(i,:)) - acc_ref) <= accelNoise(3)
        R(1:3,1:3)=accelNoise(1).*eye(3);
    else
        R(1:3,1:3)=accelNoise(2).*eye(3);
    end
    
    % Updating Mag noise adaptively (R)
    if abs(norm(mag(i,:)) - m_ref) <= magNoise(3)
        R(4:6,4:6)=magNoise(1).*eye(3);
    else
        R(4:6,4:6)=magNoise(2).*eye(3);
    end
    
    %%% Prediction ---> x(k)- = F * x(k-1)+
    %quaternions
    x(1)=x(1)+0.5*(-x(2)*(gyro(i,1)-x(5)) - x(3)*(gyro(i,2)-x(6)) - x(4)*(gyro(i,3)-x(7)))*dT;
    x(2)=x(2)+0.5*( x(1)*(gyro(i,1)-x(5)) - x(4)*(gyro(i,2)-x(6)) + x(3)*(gyro(i,3)-x(7)))*dT;
    x(3)=x(3)+0.5*( x(4)*(gyro(i,1)-x(5)) + x(1)*(gyro(i,2)-x(6)) - x(2)*(gyro(i,3)-x(7)))*dT;
    x(4)=x(4)+0.5*(-x(3)*(gyro(i,1)-x(5)) + x(2)*(gyro(i,2)-x(6)) + x(1)*(gyro(i,3)-x(7)))*dT;

    %gyroscope bias
    x(5:7)=x(5:7);

    %acceleration (body frame)
    x(8:10)= ca.*x(8:10);
    
    %normalize quaternion
    n=sqrt(x(1).^2+x(2).^2+x(3).^2+x(4).^2);
    x(1:4)=x(1:4)./n;

    %Partial Derivatives for EKF
    A(1,1)=1;
    A(1,2)=-0.5*(gyro(i,1)-x(5))*dT;
    A(1,3)=-0.5*(gyro(i,2)-x(6))*dT;
    A(1,4)=-0.5*(gyro(i,3)-x(7))*dT;
    A(1,5)= 0.5*x(2)*dT;
    A(1,6)= 0.5*x(3)*dT;
    A(1,7)= 0.5*x(4)*dT;

    A(2,1)= 0.5*(gyro(i,1)-x(5))*dT;
    A(2,2)= 1;
    A(2,3)= 0.5*(gyro(i,3)-x(7))*dT;
    A(2,4)=-0.5*(gyro(i,2)-x(6))*dT;
    A(2,5)=-0.5*x(1)*dT;
    A(2,6)= 0.5*x(4)*dT;
    A(2,7)=-0.5*x(3)*dT;

    A(3,1)= 0.5*(gyro(i,2)-x(6))*dT;
    A(3,2)=-0.5*(gyro(i,3)-x(7))*dT;
    A(3,3)= 1;
    A(3,4)= 0.5*(gyro(i,1)-x(5))*dT;
    A(3,5)=-0.5*x(4)*dT;
    A(3,6)=-0.5*x(1)*dT;
    A(3,7)= 0.5*x(2)*dT;

    A(4,1)= 0.5*(gyro(i,3)-x(7))*dT;
    A(4,2)= 0.5*(gyro(i,2)-x(6))*dT;
    A(4,3)=-0.5*(gyro(i,1)-x(5))*dT;
    A(4,4)= 1;
    A(4,5)= 0.5*x(3)*dT;
    A(4,6)=-0.5*x(2)*dT;
    A(4,7)=-0.5*x(1)*dT;

    W(1,1)=-0.5*x(2)*dT;
    W(1,2)=-0.5*x(3)*dT;
    W(1,3)=-0.5*x(4)*dT;
    W(2,1)= 0.5*x(1)*dT;
    W(2,2)=-0.5*x(4)*dT;
    W(2,3)= 0.5*x(3)*dT;
    W(3,1)= 0.5*x(4)*dT;
    W(3,2)= 0.5*x(1)*dT;
    W(3,3)=-0.5*x(2)*dT;
    W(4,1)=-0.5*x(3)*dT;
    W(4,2)= 0.5*x(2)*dT;
    W(4,3)= 0.5*x(1)*dT;

    %quaternion to DCM conversion
    DCM(1,1)=x(1).^2+x(2).^2-x(3).^2-x(4).^2;
    DCM(1,2)=-2.*x(1).*x(4)+2.*x(2).*x(3);
    DCM(1,3)=2.*x(1).*x(3)+2.*x(2).*x(4);
    DCM(2,1)=2.*x(1).*x(4)+2.*x(2).*x(3);
    DCM(2,2)=x(1).^2-x(2).^2+x(3).^2-x(4).^2;
    DCM(2,3)=-2.*x(1).*x(2)+2.*x(3).*x(4);
    DCM(3,1)=-2.*x(1).*x(3)+2.*x(2).*x(4);
    DCM(3,2)=2.*x(1).*x(2)+2.*x(3).*x(4);
    DCM(3,3)=x(1).^2-x(2).^2-x(3).^2+x(4).^2;
    
    % calculate mag in earth frame
    b=DCM*[mag(i,1);mag(i,2);mag(i,3)];
    b=[sqrt(b(1)^2+b(2)^2),0,b(3)];

    % Measurement Partial Derivatives
    H(1,1) = -2*x(3)*g(3);
    H(1,2) =  2*x(4)*g(3);
    H(1,3) = -2*x(1)*g(3);
    H(1,4) =  2*x(2)*g(3);
    H(2,1) =  2*x(2)*g(3);
    H(2,2) =  2*x(1)*g(3);
    H(2,3) =  2*x(4)*g(3);
    H(2,4) =  2*x(3)*g(3);
    H(3,1) =  2*x(1)*g(3);
    H(3,2) = -2*x(2)*g(3);
    H(3,3) = -2*x(3)*g(3);
    H(3,4) =  2*x(4)*g(3);

    H(4,1) =  2*x(1)*b(1) - 2*x(3)*b(3);
    H(4,2) =  2*x(2)*b(1) + 2*x(4)*b(3);
    H(4,3) = -2*x(3)*b(1) - 2*x(1)*b(3);
    H(4,4) = -2*x(4)*b(1) + 2*x(2)*b(3);
    H(5,1) = -2*x(4)*b(1) + 2*x(2)*b(3); 
    H(5,2) =  2*x(3)*b(1) + 2*x(1)*b(3);
    H(5,3) =  2*x(2)*b(1) + 2*x(4)*b(3);
    H(5,4) = -2*x(1)*b(1) + 2*x(3)*b(3);
    H(6,1) =  2*x(3)*b(1) + 2*x(1)*b(3); 
    H(6,2) =  2*x(4)*b(1) - 2*x(2)*b(3);
    H(6,3) =  2*x(1)*b(1) - 2*x(3)*b(3); 
    H(6,4) =  2*x(2)*b(1) + 2*x(4)*b(3);

    %Kalman Update
    P=A*P*A'+W*Q*W';
    K=P*H'*(H*P*H'+R)^-1;
    x=x+K*([accel(i,1);accel(i,2);accel(i,3);mag(i,1);mag(i,2);mag(i,3)]-[x(8:10)+DCM'*g';DCM'*b']);
    P=(eye(10)-K*H)*P;

    %normalize quaternion
    n=sqrt(x(1).^2+x(2).^2+x(3).^2+x(4).^2);
    x(1:4)=x(1:4)./n;
    out(i,:)=x';
    end
end

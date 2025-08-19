function [] = writeSTO_IMU_double_corrected(imu_Data, fName, out_fldr)
    % Define metadata
    DataRate = num2str(imu_Data.Rate);            
    datatype = 'Quaternion';
    version = num2str(3);
    OpenSimVersion = num2str(4.5);
    
    headers = imu_Data.headers;     % Cell array: {'time', 'pelvis', 'femur_r', ...}
    imu_data = imu_Data.data;       % Matrix: Nx(1+4*imu_count) -> time + quaternions

    % Create file
    filePath = fullfile(out_fldr, fName);
    fid = fopen(filePath, 'w');
    
    if fid < 0
        error('Could not open file: %s', filePath);
    end

    % Write header
    fprintf(fid, 'DataRate=%s\n', DataRate);
    fprintf(fid, 'DataType=%s\n', datatype);
    fprintf(fid, 'version=%s\n', version);
    fprintf(fid, 'OpenSimVersion=%s\n', OpenSimVersion);
    fprintf(fid, 'endheader\n');

    % Write column headers
    fprintf(fid, 'time');
    for i = 2:length(headers)
        % Add .orientation to match OpenSim IMU naming conventions
        fprintf(fid, '\t%s.orientation', headers{i});
    end
    fprintf(fid, '\n');

    % Write data
    for i = 1:size(imu_data, 1)
        fprintf(fid, '%.6f', imu_data(i, 1));  % time column
        for j = 2:4:size(imu_data, 2)
            fprintf(fid, '\t%.8f\t%.8f\t%.8f\t%.8f', imu_data(i, j:j+3));  % quaternion [w x y z]
        end
        fprintf(fid, '\n');
    end

    fclose(fid);
    fprintf('STO file written to: %s\n', filePath);
end

function batch_vgrf_process()
    % ====== USER SETTINGS ======
    folder_path = 'C:\Users\USER\Desktop\ahenemaredifined\vGRF\'; % Path to your Excel files
    n_points = 101;  % number of points after interpolation
    output_file = fullfile(folder_path, 'AllParticipants_vGRF.xlsx');

    % ====== STORAGE ======
    all_results = [];  % to store data for all participants
    participant_ids = [];

    % ====== LOOP THROUGH PARTICIPANTS ======
    for p = 1:50  % Change 50 to your maximum participant number
        filename = sprintf('%s%02d.xlsx', folder_path, p);  % e.g., 01.xlsx, 02.xlsx

        if isfile(filename)
            fprintf('Processing: %s\n', filename);
            
            % Load barefoot & ahenema vGRF
            data = readtable(filename);
            
            % Check column names
            if ~all(ismember({'vGRF1','Time1','vGRF2','Time2'}, data.Properties.VariableNames))
                warning('Skipping %s: Column names do not match expected format', filename);
                continue;
            end
            
            % Clean and interpolate each condition
            bf_data = remove_flatline(data.vGRF1, data.Time1);
            ah_data = remove_flatline(data.vGRF2, data.Time2);
            
            % Skip if not enough points
            if size(bf_data,1) < 2 || size(ah_data,1) < 2
                warning('Skipping %s: Not enough data after flatline removal', filename);
                continue;
            end
            
            interp_bf = interpolate_vgrf(bf_data(:,1), bf_data(:,2), n_points);
            interp_ah = interpolate_vgrf(ah_data(:,1), ah_data(:,2), n_points);
            
            % Store results
            participant_ids = [participant_ids; p];
            all_results = [all_results; [interp_bf, interp_ah]];
        else
            fprintf('Missing: %s\n', filename);
        end
    end

    % ====== SAVE TO EXCEL ======
    varNames = [strcat('BF_Point', string(1:n_points)), strcat('AH_Point', string(1:n_points))];
    results_table = array2table(all_results, 'VariableNames', varNames);
    results_table.Participant = participant_ids;
    results_table = movevars(results_table, 'Participant', 'Before', 1);

    writetable(results_table, output_file);
    fprintf('Saved all results to %s\n', output_file);
end


% ====== FUNCTIONS ======
function cleaned_data = remove_flatline(vgrf, time)
    % Remove NaNs & Infs first
    valid_idx = isfinite(vgrf) & isfinite(time);
    vgrf = vgrf(valid_idx);
    time = time(valid_idx);

    % Remove initial flatline (vGRF close to zero)
    threshold = 5; % adjust based on your noise level
    first_idx = find(abs(vgrf) > threshold, 1, 'first');

    if isempty(first_idx)
        cleaned_data = [vgrf, time]; % keep as is if no signal found
    else
        cleaned_data = [time(first_idx:end), vgrf(first_idx:end)];
    end
end

function interp_vgrf = interpolate_vgrf(time, vgrf, n_points)
    % Ensure no NaN/Inf before interpolation
    valid_idx = isfinite(time) & isfinite(vgrf);
    time = time(valid_idx);
    vgrf = vgrf(valid_idx);

    target_time = linspace(time(1), time(end), n_points);
    interp_vgrf = interp1(time, vgrf, target_time, 'pchip');
end

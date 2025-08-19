function batch_vgrf_process()
    % SETTINGS
    folder_path = 'C:\Users\USER\Desktop\ahenemaredifined\vGRF\';
    output_file = fullfile(folder_path, 'vGRF_results1.xlsx');
    n_points = 101; % number of interpolation points
    max_participants = 50; % adjust to your dataset
    
    all_results = {}; % store all results for export
    row_counter = 1;
    
    for p = 1:max_participants
        filename = sprintf('%s%02d.xlsx', folder_path, p);
        
        if ~isfile(filename)
            fprintf('Skipping missing file: %s\n', filename);
            continue;
        end
        
        fprintf('Processing: %s\n', filename);
        
        % Read the data (assuming your sheet has vGRF1, Time1, vGRF2, Time2)
        try
            T = readtable(filename);
        catch
            warning('Could not read file: %s. Skipping.', filename);
            continue;
        end
        
        % Extract barefoot and ahenema data
        bf_data = [T.Time1, T.vGRF1];
        ah_data = [T.Time2, T.vGRF2];
        
        % Remove flatlines
        bf_data = remove_flatline(bf_data);
        ah_data = remove_flatline(ah_data);
        
        % Interpolate both time and vGRF
        [bf_time_interp, bf_vgrf_interp] = interpolate_vgrf(bf_data(:,1), bf_data(:,2), n_points);
        [ah_time_interp, ah_vgrf_interp] = interpolate_vgrf(ah_data(:,1), ah_data(:,2), n_points);
        
        % Store results
        participant_col = repmat(p, n_points, 1);
        result_block = table(participant_col, ...
                             bf_time_interp', bf_vgrf_interp', ...
                             ah_time_interp', ah_vgrf_interp', ...
                             'VariableNames', {'Participant', 'BF_Time', 'BF_vGRF', 'AH_Time', 'AH_vGRF'});
        
        all_results{row_counter} = result_block;
        row_counter = row_counter + 1;
    end
    
    % Combine all results and export to Excel
    if ~isempty(all_results)
        final_table = vertcat(all_results{:});
        writetable(final_table, output_file);
        fprintf('All results saved to %s\n', output_file);
    else
        warning('No results to save.');
    end
end

function cleaned_data = remove_flatline(data)
    % Remove initial flatline values before movement starts
    vgrf = data(:,2);
    time = data(:,1);
    
    % Find first point where vGRF changes significantly
    threshold = 1e-3; % adjust if needed
    diff_vgrf = abs(diff(vgrf));
    start_idx = find(diff_vgrf > threshold, 1, 'first');
    
    if isempty(start_idx)
        cleaned_data = data; % no change found
    else
        cleaned_data = data(start_idx:end,:);
    end
    
    % Remove NaN/Inf
    cleaned_data = cleaned_data(all(isfinite(cleaned_data),2), :);
end

function [interp_time, interp_vgrf] = interpolate_vgrf(time, vgrf, n_points)
    % Remove NaN and Inf
    valid_idx = isfinite(time) & isfinite(vgrf);
    time = time(valid_idx);
    vgrf = vgrf(valid_idx);
    
    % Interpolate
    interp_time = linspace(time(1), time(end), n_points);
    interp_vgrf = interp1(time, vgrf, interp_time, 'pchip');
end

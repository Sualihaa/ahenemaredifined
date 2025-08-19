function batch_vgrf_process_sheets()
    % SETTINGS
    folder_path = 'C:\Users\USER\Desktop\ahenemaredifined\vGRF\';
    output_file = fullfile(folder_path, 'vGRF_results_by_sheet.xlsx');
    n_points = 101; % number of interpolation points
    max_participants = 50; % adjust as needed
    
    for p = 1:max_participants
        filename = sprintf('%s%02d.xlsx', folder_path, p);
        
        if ~isfile(filename)
            fprintf('Skipping missing file: %s\n', filename);
            continue;
        end
        
        fprintf('Processing: %s\n', filename);
        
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
        
        % Create results table for this participant
        result_table = table((1:n_points)', ...
                             bf_time_interp', bf_vgrf_interp', ...
                             ah_time_interp', ah_vgrf_interp', ...
                             'VariableNames', {'Index', 'BF_Time', 'BF_vGRF', 'AH_Time', 'AH_vGRF'});
        
        % Save to specific sheet for this participant
        sheet_name = sprintf('P%02d', p);
        writetable(result_table, output_file, 'Sheet', sheet_name);
    end
    
    fprintf('All participants saved in separate sheets in %s\n', output_file);
end

function cleaned_data = remove_flatline(data)
    vgrf = data(:,2);
    time = data(:,1);
    threshold = 1e-3; 
    diff_vgrf = abs(diff(vgrf));
    start_idx = find(diff_vgrf > threshold, 1, 'first');
    
    if isempty(start_idx)
        cleaned_data = data;
    else
        cleaned_data = data(start_idx:end,:);
    end
    cleaned_data = cleaned_data(all(isfinite(cleaned_data),2), :);
end

function [interp_time, interp_vgrf] = interpolate_vgrf(time, vgrf, n_points)
    valid_idx = isfinite(time) & isfinite(vgrf);
    time = time(valid_idx);
    vgrf = vgrf(valid_idx);
    interp_time = linspace(time(1), time(end), n_points);
    interp_vgrf = interp1(time, vgrf, interp_time, 'pchip');
end

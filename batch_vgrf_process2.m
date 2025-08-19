function batch_vgrf_process2()
    folder_path = 'C:\Users\USER\Desktop\ahenemaredifined\vGRF';
    output_file = fullfile(folder_path, 'vGRF_results_master.xlsx');
    n_points = 101;

    % Initialize storage
    all_data = [];

    for p = 1:99
        filename = fullfile(folder_path, sprintf('%02d.xlsx', p));

        if isfile(filename)
            fprintf('Processing: %s\n', filename);
            T = readtable(filename);

            bf_data = [T.Time1, T.vGRF1];
            ah_data = [T.Time2, T.vGRF2];

            % Remove flatline
            bf_data = remove_flatline(bf_data);
            ah_data = remove_flatline(ah_data);

            % Interpolate or fill NaN
            [bf_time, bf_vgrf] = safe_interpolate(bf_data(:,1), bf_data(:,2), n_points);
            [ah_time, ah_vgrf] = safe_interpolate(ah_data(:,1), ah_data(:,2), n_points);

            stance_pct = linspace(0, 100, n_points)';

            % Create participant column
            participant_col = repmat(p, n_points, 1);

            % Append to combined matrix
            all_data = [all_data; [participant_col, stance_pct, bf_time, bf_vgrf, ah_time, ah_vgrf]];
        else
            fprintf('Skipping missing file: %s\n', filename);
        end
    end

    % Convert to table
    output_T = array2table(all_data, ...
        'VariableNames', {'Participant', 'StancePct', 'BF_Time', 'BF_vGRF', 'AH_Time', 'AH_vGRF'});

    writetable(output_T, output_file);
    fprintf('All participants saved to single sheet: %s\n', output_file);
end

function cleaned_data = remove_flatline(data)
    vgrf = data(:,2);
    diffs = abs(diff(vgrf));
    idx_start = find(diffs > 0.5, 1, 'first');
    if isempty(idx_start)
        idx_start = 1;
    end
    cleaned_data = data(idx_start:end, :);
end

function [interp_time, interp_vgrf] = safe_interpolate(time, vgrf, n_points)
    valid_idx = isfinite(time) & isfinite(vgrf);
    time = time(valid_idx);
    vgrf = vgrf(valid_idx);

    if length(time) < 2
        % Not enough data — fill with NaNs
        interp_time = nan(n_points, 1);
        interp_vgrf = nan(n_points, 1);
    else
        interp_time = linspace(time(1), time(end), n_points)';
        interp_vgrf = interp1(time, vgrf, interp_time, 'pchip');
    end
end

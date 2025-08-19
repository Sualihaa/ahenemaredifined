clear; clc;

% === USER SETTINGS ===
filename1 = 'C:\Users\USER\Desktop\ahenemaredifined\SPATIOTEMPORAL DATA.xlsx';
[status, sheet] = xlsfinfo(filename1);
disp('Available sheet:');
disp(sheet');

force_cols = strcat('p', string(1:101));  % Interpolated vGRF columns
normalize = true;   % Set to true if force is NOT already in %BW
stance_duration_sec = 0.25;  % Duration of stance phase (in seconds)

% === LOAD DATA ===
vgrf = readtable(filename1, 'Sheet', 'vgrf_interpolated');

% === Normalize vGRF to % Body Weight ===
if normalize
    for i = 1:length(force_cols)
        vgrf.(force_cols{i}) = vgrf.(force_cols{i}) ./ (vgrf.BW * 9.81) * 100;
    end
end

% === Unique Conditions & Sex ===
conditions = unique(vgrf.Condition);
sexes = unique(vgrf.Sex);

% === Initialize Output Table ===
feature_table = table;

% === Time vector in seconds ===
x = linspace(0, stance_duration_sec, 101);  % Time in seconds

% === Loop through groups ===
for s = 1:length(sexes)
    for c = 1:length(conditions)
        mask = strcmp(vgrf.Condition, conditions{c}) & strcmp(vgrf.Sex, sexes{s});
        group_data = vgrf(mask, :);
        n_trials = height(group_data);

        vgrf_mat = table2array(group_data(:, force_cols));

        % --- Parameter extraction ---
        first_peak = max(vgrf_mat(:, 1:40), [], 2);    % Early stance
        second_peak = max(vgrf_mat(:, 60:90), [], 2);  % Push-off
        impulse = trapz(x, vgrf_mat, 2);               % Area under curve

        % --- Loading rate calculation ---
        iLR_list = zeros(n_trials,1);
        aLR_list = zeros(n_trials,1);

        for i = 1:n_trials
            v = vgrf_mat(i,:);
            dvdt = diff(v) ./ diff(x);  % Now in %BW/s

            % === Instantaneous Loading Rate (iLR) ===
            % First 12.5% of stance (Futrell et al., 2018 → ~0.03125s)
            early_idx = find(x(2:end) <= 0.03125);  
            iLR_list(i) = max(dvdt(early_idx));

            % === Average Loading Rate (aLR) ===
            % FUTRELL et al., 2018 method: average slope from 3%–12% stance
            idx_start = round(0.03 * 100);  % 3% of 101 points
            idx_end   = round(0.12 * 100);
            aLR_list(i) = (v(idx_end) - v(idx_start)) / (x(idx_end) - x(idx_start));

            % --- ALTERNATIVE METHODS (commented out) ---
            % Method 1: Slope between 20–80% of force to first peak
%             [fp, fp_idx] = max(v(1:50));
%             th20 = 0.2 * fp;  th80 = 0.8 * fp;
%             idx20 = find(v > th20, 1, 'first');
%             idx80 = find(v > th80, 1, 'first');
%             if ~isempty(idx20) && ~isempty(idx80) && idx80 > idx20
%                 aLR_list(i) = (v(idx80) - v(idx20)) / (x(idx80) - x(idx20));
%             else
%                 aLR_list(i) = NaN;
%             end

            % Method 2: First 20% to 80% of time to impact peak
%             time_to_peak = x(fp_idx);
%             t20 = 0.2 * time_to_peak;
%             t80 = 0.8 * time_to_peak;
%             idx20t = find(x >= t20, 1, 'first');
%             idx80t = find(x >= t80, 1, 'first');
%             aLR_list(i) = (v(idx80t) - v(idx20t)) / (x(idx80t) - x(idx20t));
        end

        % Store features
        group_features = table;
        group_features.Subject = group_data.Subject;
        group_features.Condition = group_data.Condition;
        group_features.Sex = group_data.Sex;
        group_features.FirstPeak = first_peak;
        group_features.SecondPeak = second_peak;
        group_features.Impulse = impulse;
        group_features.iLR = iLR_list;
        group_features.aLR = aLR_list;

        feature_table = [feature_table; group_features]; %#ok<AGROW>

        % Plot average waveform ± SD
        mu = mean(vgrf_mat, 1);
        sigma = std(vgrf_mat, [], 1);

        figure;
        fill([x fliplr(x)], [mu+sigma fliplr(mu-sigma)], 'k', 'FaceAlpha', 0.3, 'EdgeColor', 'none');
        hold on;
        plot(x, mu, 'LineWidth', 2, 'Color', 'b');
        xlabel('Time (s)');
        ylabel('vGRF (% Body Weight)');
        title(sprintf('vGRF: %s - %s (n=%d)', conditions{c}, sexes{s}, n_trials));
        grid on;
        hold off;
    end
end

% === Summary statistics of extracted features ===
summary_stats = varfun(@mean, feature_table, ...
    'InputVariables', {'FirstPeak', 'SecondPeak', 'Impulse', 'iLR', 'aLR'}, ...
    'GroupingVariables', {'Condition', 'Sex'});

disp(summary_stats);


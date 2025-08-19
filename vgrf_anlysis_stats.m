function run_vgrf_analysis()
    clear; clc;

    % === USER SETTINGS ===
    filename1 = 'C:\Users\USER\Desktop\ahenemaredifined\SPATIOTEMPORAL DATA.xlsx';
    force_cols = strcat('p', string(1:101));  % Interpolated vGRF columns
    normalize = true;                         % Normalize to %BW if raw
    stance_duration_sec = 0.25;               % Stance duration (seconds)
    output_features_file = 'VGRF_Features.xlsx';
    output_stats_file = 'VGRF_Stats_Results.xlsx';

    % === LOAD DATA ===
    vgrf = load_vgrf_data(filename1, 'vgrf_interpolated', force_cols, normalize);

    % === FEATURE EXTRACTION ===
    feature_table = extract_vgrf_features(vgrf, force_cols, stance_duration_sec);
    writetable(feature_table, output_features_file);

    % === STATS ANALYSIS + PLOTS ===
    results = analyze_vgrf_stats(feature_table, true); % true = make plots
    writetable(results, output_stats_file);

    disp('Analysis complete. Results and plots saved.');
end


%% ----------------- HELPER FUNCTIONS -----------------

function vgrf = load_vgrf_data(filename, sheetname, force_cols, normalize)
    % Load VGRF data from Excel and normalize if needed
    [~, sheet] = xlsfinfo(filename);
    fprintf('Available sheets:\n');
    disp(sheet');

    vgrf = readtable(filename, 'Sheet', sheetname);

    if normalize
        for i = 1:length(force_cols)
            vgrf.(force_cols{i}) = vgrf.(force_cols{i}) ./ (vgrf.BW * 9.81) * 100;
        end
    end
end


function feature_table = extract_vgrf_features(vgrf, force_cols, stance_duration_sec)
    % Extract biomechanical features from vGRF data
    conditions = unique(vgrf.Condition);
    sexes = unique(vgrf.Sex);
    x = linspace(0, stance_duration_sec, 101);

    feature_table = table;

    for s = 1:length(sexes)
        for c = 1:length(conditions)
            mask = strcmp(vgrf.Condition, conditions{c}) & strcmp(vgrf.Sex, sexes{s});
            group_data = vgrf(mask, :);
            n_trials = height(group_data);
            vgrf_mat = table2array(group_data(:, force_cols));

            % Features
            first_peak  = max(vgrf_mat(:, 1:40), [], 2);
            second_peak = max(vgrf_mat(:, 60:90), [], 2);
            impulse     = trapz(x, vgrf_mat, 2);

            [iLR_list, aLR_list] = compute_loading_rates(vgrf_mat, x, n_trials);

            % Build table
            group_features = table(group_data.Subject, group_data.Condition, group_data.Sex, ...
                first_peak, second_peak, impulse, iLR_list, aLR_list, ...
                'VariableNames', {'Subject','Condition','Sex','FirstPeak','SecondPeak','Impulse','iLR','aLR'});

            feature_table = [feature_table; group_features];
        end
    end
end


function [iLR_list, aLR_list] = compute_loading_rates(vgrf_mat, x, n_trials)
    % Compute instantaneous and average loading rates
    iLR_list = zeros(n_trials,1);
    aLR_list = zeros(n_trials,1);

    for i = 1:n_trials
        v = vgrf_mat(i,:);
        dvdt = diff(v) ./ diff(x);

        % Instantaneous Loading Rate (first ~31 ms)
        early_idx = find(x(2:end) <= 0.03125);
        iLR_list(i) = max(dvdt(early_idx));

        % Average Loading Rate (30–120 ms)
        idx_start = round(0.03 * 100);
        idx_end   = round(0.12 * 100);
        aLR_list(i) = (v(idx_end) - v(idx_start)) / (x(idx_end) - x(idx_start));
    end
end


function results = analyze_vgrf_stats(feature_table, makePlots)
    % Statistical analysis of VGRF features with optional plotting
    metrics = {'FirstPeak','SecondPeak','Impulse','iLR','aLR'};
    results = table;

    for m = 1:length(metrics)
        metric_name = metrics{m};

        vals1 = feature_table{strcmp(feature_table.Condition,'Ahenema'), metric_name};
        vals2 = feature_table{strcmp(feature_table.Condition,'Barefoot'), metric_name};

        % Shapiro–Wilk normality test
        [~, p_norm1] = swtest(vals1);
        [~, p_norm2] = swtest(vals2);

        % Choose statistical test
        if p_norm1 > 0.05 && p_norm2 > 0.05
            [~, p_val] = ttest2(vals1, vals2);
            test_type = 't-test';
        else
            p_val = ranksum(vals1, vals2);
            test_type = 'Mann-Whitney';
        end

        % Store
        results = [results; table({metric_name}, p_norm1, p_norm2, {test_type}, p_val, ...
            'VariableNames', {'Metric','Shapiro_Ahenema','Shapiro_Barefoot','TestType','p_value'})];

        % Optional plots
        if makePlots
            plot_metric_boxplot(feature_table, metric_name, p_val);
        end
    end
end


function plot_metric_boxplot(feature_table, metric_name, p_val)
    % Create and save boxplot for a given metric
    figure('Name', metric_name, 'Color', 'w');
    boxplot(feature_table.(metric_name), feature_table.Condition, ...
        'Colors', 'bk', 'Symbol', 'o', 'Whisker', 1.5);
    ylabel(metric_name);
    title(sprintf('%s (p = %.4f)', metric_name, p_val));
    grid on;

    % Save plot
    saveas(gcf, sprintf('%s_Boxplot.png', metric_name));
    close;
end

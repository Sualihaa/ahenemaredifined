clear; clc;

% === USER SETTINGS ===
filename = 'C:\Users\USER\Desktop\ahenemaredifined\SPATIOTEMPORAL DATA.xlsx';
sheetname = 'selected_participants';  % Change if needed

% === Load data ===
spatio = readtable(filename, 'Sheet', sheetname);
spatio.Properties.VariableNames = matlab.lang.makeValidName(spatio.Properties.VariableNames);

% === Metrics to analyze ===
metrics = {'StepLength_m_', 'StepTime_s_', 'StrideLength_m_', 'StrideTime_s_', ...
           'Cadence_steps_min_', 'StancePhaseTime_s_', 'SwingPhaseTime_s_', 'GaitVelocity_m_s_'};

% === Step 1: Average across trials per participant per condition ===
subject_avg = varfun(@mean, spatio, ...
    'InputVariables', metrics, ...
    'GroupingVariables', {'Participant', 'Sex', 'Condition'});

% === Step 2: Group average and SD across participants ===
grouped_stats = table;

for i = 1:length(metrics)
    metric_mean = varfun(@mean, subject_avg, ...
        'InputVariables', ['mean_' metrics{i}], ...
        'GroupingVariables', {'Condition', 'Sex'});
    metric_std = varfun(@std, subject_avg, ...
        'InputVariables', ['mean_' metrics{i}], ...
        'GroupingVariables', {'Condition', 'Sex'});

    % Clean column names
    metric_mean.Properties.VariableNames{end} = 'MeanValue';
    metric_std.Properties.VariableNames{end} = 'StdValue';

    % Add parameter label
    metric_mean.Parameter = repmat(metrics(i), height(metric_mean), 1);
    metric_std.Parameter = repmat(metrics(i), height(metric_std), 1);

    % Combine
    block = [metric_mean(:, {'Condition', 'Sex', 'Parameter', 'MeanValue'}), ...
             metric_std(:, {'StdValue'})];
    grouped_stats = [grouped_stats; block]; %#ok<AGROW>
end

% === Output ===
disp(grouped_stats);

% === Optional: Save
writetable(grouped_stats, 'spatiotemporal_subject_group_stats.xlsx');

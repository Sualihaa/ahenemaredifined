clear; clc;

% === USER SETTINGS ===
filename = 'C:\Users\USER\Desktop\ahenemaredifined\SPATIOTEMPORAL DATA.xlsx';
force_cols = strcat('p', string(1:101));
normalize = true;
stance_duration_sec = 0.25;

% --- Load data raw ---
vgrf_raw = readtable(filename, 'Sheet', 'vgrf_interpolated');

% --- Normalize (manual) ---
vgrf_norm = vgrf_raw;
if normalize
    for i = 1:length(force_cols)
        vgrf_norm.(force_cols{i}) = vgrf_raw.(force_cols{i}) ./ (vgrf_raw.BW * 9.81) * 100;
    end
end

% --- Define groups ---
conditions = unique(vgrf_norm.Condition);
sexes = unique(vgrf_norm.Sex);
x = linspace(0, stance_duration_sec, 101);

% Pick a single group for comparison, e.g., Sex = 'm', Condition = 'Ahenema'
chosen_sex = 'm';
chosen_cond = 'Ahenema';

mask = strcmp(vgrf_norm.Condition, chosen_cond) & strcmp(vgrf_norm.Sex, chosen_sex);
group_data = vgrf_norm(mask, :);

fprintf('Number of trials for %s - %s: %d\n', chosen_cond, chosen_sex, height(group_data));

vgrf_mat = table2array(group_data(:, force_cols));

% --- Code 1 peak extraction ---
first_peak_1 = max(vgrf_mat(:, 1:40), [], 2);
second_peak_1 = max(vgrf_mat(:, 60:90), [], 2);
impulse_1 = trapz(x, vgrf_mat, 2);

% --- Code 1 loading rates ---
iLR_1 = zeros(height(group_data), 1);
aLR_1 = zeros(height(group_data), 1);
for i = 1:height(group_data)
    v = vgrf_mat(i,:);
    dvdt = diff(v) ./ diff(x);
    early_idx = find(x(2:end) <= 0.03125);
    iLR_1(i) = max(dvdt(early_idx));
    idx_start = round(0.03 * 100);
    idx_end = round(0.12 * 100);
    aLR_1(i) = (v(idx_end) - v(idx_start)) / (x(idx_end) - x(idx_start));
end

% --- Code 2 peak extraction ---
% (Replicating the functions exactly)

[first_peak_2, second_peak_2, impulse_2, iLR_2, aLR_2] = deal(zeros(height(group_data),1));

for i = 1:height(group_data)
    v = vgrf_mat(i,:);
    first_peak_2(i) = max(v(1:40));
    second_peak_2(i) = max(v(60:90));
    impulse_2(i) = trapz(x, v);

    dvdt = diff(v) ./ diff(x);
    early_idx = find(x(2:end) <= 0.03125);
    iLR_2(i) = max(dvdt(early_idx));
    idx_start = round(0.03 * 100);
    idx_end = round(0.12 * 100);
    aLR_2(i) = (v(idx_end) - v(idx_start)) / (x(idx_end) - x(idx_start));
end

% --- Compare results ---

fprintf('\nComparing features for %s - %s:\n', chosen_cond, chosen_sex);

fprintf('First Peak difference (mean abs): %.5f\n', mean(abs(first_peak_1 - first_peak_2)));
fprintf('Second Peak difference (mean abs): %.5f\n', mean(abs(second_peak_1 - second_peak_2)));
fprintf('Impulse difference (mean abs): %.5f\n', mean(abs(impulse_1 - impulse_2)));
fprintf('iLR difference (mean abs): %.5f\n', mean(abs(iLR_1 - iLR_2)));
fprintf('aLR difference (mean abs): %.5f\n', mean(abs(aLR_1 - aLR_2)));

% --- Show first 5 values for manual inspection ---
disp('First 5 values (Code 1):');
disp(table(first_peak_1(1:5), second_peak_1(1:5), impulse_1(1:5), iLR_1(1:5), aLR_1(1:5)));

disp('First 5 values (Code 2):');
disp(table(first_peak_2(1:5), second_peak_2(1:5), impulse_2(1:5), iLR_2(1:5), aLR_2(1:5)));

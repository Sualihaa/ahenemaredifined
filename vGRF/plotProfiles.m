% Clear workspace
clear all
clc

% Allow user to navigate to and select multiple files
[file_list, path_n] = uigetfile('*.xlsx', 'Grab the files you want to process','MultiSelect', 'on');
samplefreq = 20;

% Initialize containers to hold the aligned interpolated data
all_barefoot_vGRF = [];
all_ahenema_vGRF = [];
aligned_timeq = linspace(0, 1, 100); % Common time axis for interpolation

if iscell(file_list) == 0
    file_list = {file_list};
end

for i = 1:length(file_list)
    filename = file_list{i};
    data_in = readtable([path_n filename]);
    
    % Extract time and vGRF columns
    time1 = data_in{:, 'Time1'}; 
    vGRF1 = data_in{:, 'vGRF1'}; 
    time2 = data_in{:, 'Time2'}; 
    vGRF2 = data_in{:, 'vGRF2'}; 

    % Normalize the time for both profiles
    time1_norm = (time1 - min(time1)) / (max(time1) - min(time1));
    time2_norm = (time2 - min(time2)) / (max(time2) - min(time2));

    % Remove NaNs
    time1_norm(isnan(time1_norm)) = [];
    vGRF1(isnan(vGRF1)) = [];
    time2_norm(isnan(time2_norm)) = [];
    vGRF2(isnan(vGRF2)) = [];

    % Perform cubic spline interpolation for both profiles
    vGRF1_interp = spline(time1_norm, vGRF1, aligned_timeq);
    vGRF2_interp = spline(time2_norm, vGRF2, aligned_timeq);

    % Find the ground contact index (first significant rise above threshold)
    threshold = 0.05; % Adjust this threshold as needed
    ground_contact_idx1 = find(vGRF1_interp > threshold, 1, 'first');
    ground_contact_idx2 = find(vGRF2_interp > threshold, 1, 'first');

    % Align the profiles by shifting them so that ground contact aligns
    shift1 = aligned_timeq(ground_contact_idx1); % Time shift for barefoot
    shift2 = aligned_timeq(ground_contact_idx2); % Time shift for Ahenema

    aligned_time1 = aligned_timeq - shift1; % Align barefoot time axis
    aligned_time2 = aligned_timeq - shift2; % Align Ahenema time axis

    % Store the aligned data
    all_barefoot_vGRF = [all_barefoot_vGRF; interp1(aligned_time1, vGRF1_interp, aligned_timeq, 'linear', 'extrap')];
    all_ahenema_vGRF = [all_ahenema_vGRF; interp1(aligned_time2, vGRF2_interp, aligned_timeq, 'linear', 'extrap')];
end

% Cluster similar profiles (using k-means)
num_clusters = 3; % Choose a suitable number of clusters
all_vGRF = [all_barefoot_vGRF; all_ahenema_vGRF]; % Combine all profiles

% Perform k-means clustering
[idx, C] = kmeans(all_vGRF, num_clusters);

% Plot mean profiles for each cluster
for cluster_num = 1:num_clusters
    cluster_profiles = all_vGRF(idx == cluster_num, :);
    mean_profile = mean(cluster_profiles, 1);
    std_profile = std(cluster_profiles, 0, 1);
    
    figure;
    hold on;
    fill([aligned_timeq fliplr(aligned_timeq)], [mean_profile + std_profile fliplr(mean_profile - std_profile)], 'r', 'FaceAlpha', 0.3, 'EdgeColor', 'none');
    plot(aligned_timeq, mean_profile, 'r-', 'LineWidth', 2);
    xlabel('Normalized Time (Aligned to Ground Contact)');
    ylabel('vGRF');
    title(['Mean vGRF Profile for Cluster ' num2str(cluster_num)]);
    hold off;
    saveas(gcf, [path_n, 'Mean_vGRF_Cluster_', num2str(cluster_num), '.png']);
end
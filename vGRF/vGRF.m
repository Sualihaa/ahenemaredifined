% Clear workspace
clear all
clc

% Allow user to navigate to and select multiple files
% File type filter can be specified by replacing '.xlsx'
[file_list, path_n] = uigetfile('*.xlsx', 'Grab the files you want to process','MultiSelect', 'on');
samplefreq = 20;
GRF = [];

% Initialize containers to hold the interpolated data for all files
all_barefoot_vGRF = [];
all_ahenema_vGRF = [];
all_timeq = [];

if iscell(file_list) == 0
    file_list = {file_list};
end

for i = 1:length(file_list)
    % Specify name of file(i)
    filename = file_list{i};
    
    % Load data from file(i)
    data_in = readtable([path_n filename]);
    
    % Analysis for File(i)
    % Extract time and vGRF columns
    time1 = data_in{:, 'Time1'}; % Replace 'Time1' with the actual column name
    vGRF1 = data_in{:, 'vGRF1'}; % Replace 'vGRF1' with the actual column name
    time2 = data_in{:, 'Time2'}; % Replace 'Time2' with the actual column name
    vGRF2 = data_in{:, 'vGRF2'}; % Replace 'vGRF2' with the actual column name

    % Normalize the time for both profiles
    time1_norm = (time1 - min(time1)) / (max(time1) - min(time1));
    time2_norm = (time2 - min(time2)) / (max(time2) - min(time2));

    % Remove NaNs
    time1_norm(isnan(time1_norm)) = [];
    vGRF1(isnan(vGRF1)) = [];
    time2_norm(isnan(time2_norm)) = [];
    vGRF2(isnan(vGRF2)) = [];

    % Perform cubic spline interpolation for both profiles
    timeq = linspace(0, 1, 100); % Normalized query points
    vGRF1_interp = spline(time1_norm, vGRF1, timeq);
    vGRF2_interp = spline(time2_norm, vGRF2, timeq);

    % Store the interpolated data for collective plotting later
    all_barefoot_vGRF = [all_barefoot_vGRF; vGRF1_interp];
    all_ahenema_vGRF = [all_ahenema_vGRF; vGRF2_interp];
    all_timeq = timeq; % The timeq is the same for all files since it's normalized

    % Plot the original data points for both profiles
    figure; % Create a new figure
    plot(time1_norm, vGRF1, 'o', 'MarkerSize', 1);
    hold on;
    plot(time2_norm, vGRF2, 'x', 'MarkerSize', 1);
   
    % Plot the interpolated vGRF profiles
    plot(timeq, vGRF1_interp, 'r-', 'LineWidth', 2, 'DisplayName', 'Barefoot');
    plot(timeq, vGRF2_interp, 'b-', 'LineWidth', 2, 'DisplayName', 'Ahenema');
    
    % Add labels and legend
    xlabel('Normalized Time');
    ylabel('vGRF');
    title(['Normalized vGRF Profiles for ' filename]);
    legend('show');
    hold off;
    
    % Save each graph for further analysis
    %saveas(gcf, [path_n, 'vGRF_Profile_', num2str(i), '.png']);
    
%     % Find first and second peaks
%     [vertPeaks1, vertPeaks_indices1] = findpeaks(vGRF1_interp);
%     [vertPeaks2, vertPeaks_indices2] = findpeaks(vGRF2_interp);
% 
%     % Extract first and second peaks for barefoot and Ahenema
%     if length(vertPeaks1) >= 2
%         first_peak_barefoot = vertPeaks1(1), 'ro';
%         second_peak_barefoot = vertPeaks1(2), 'go';
%     else
%         first_peak_barefoot = vertPeaks1(1), 'ro';
%         second_peak_barefoot = NaN; % In case there’s only one peak
%     end
% 
%     if length(vertPeaks2) >= 2
%         first_peak_ahenema = vertPeaks2(1), 'ro';
%         second_peak_ahenema = vertPeaks2(2), 'go';
%     else
%         first_peak_ahenema = vertPeaks2(1), 'ro';
%         second_peak_ahenema = NaN; % In case there’s only one peak
%     end
% 
%     % Calculate support time (normalized time difference between first and last contact)
%     support_time_barefoot = timeq(find(vGRF1_interp > 0, 1, 'last')) - timeq(find(vGRF1_interp > 0, 1, 'first'));
%     support_time_ahenema = timeq(find(vGRF2_interp > 0, 1, 'last')) - timeq(find(vGRF2_interp > 0, 1, 'first'));
% 
%     % Calculate impulse (area under the curve for each vGRF profile)
%     impulse_barefoot = trapz(timeq, vGRF1_interp);
%     impulse_ahenema = trapz(timeq, vGRF2_interp);
% 
%     % Store results in a structure for further analysis
%     GRF(i).filename = filename;
%     GRF(i).first_peak_barefoot = first_peak_barefoot;
%     GRF(i).second_peak_barefoot = second_peak_barefoot;
%     GRF(i).support_time_barefoot = support_time_barefoot;
%     GRF(i).impulse_barefoot = impulse_barefoot;
% 
%     GRF(i).first_peak_ahenema = first_peak_ahenema;
%     GRF(i).second_peak_ahenema = second_peak_ahenema;
%     GRF(i).support_time_ahenema = support_time_ahenema;
%     GRF(i).impulse_ahenema = impulse_ahenema;
end
% 

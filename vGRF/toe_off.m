% MATLAB Code for Comparing Toe-off Times for Barefoot and Footwear Conditions

% This script processes VGRF profiles for 50 participants, where both barefoot and
% footwear (ahenema) conditions are stored on the same axes in each figure.

% Assumptions:
% - Each MATLAB figure contains both the barefoot and footwear profiles on the same axes.
% - Profiles are normalized in terms of time (e.g., percentage of stance phase).
%% Step 1: Initialize and Load Data
numParticipants = 40;  % Total number of participants
barefootToeOffTimes = [];  % Store all barefoot toe-off times
footwearToeOffTimes = [];  % Store all footwear toe-off times
timeVector = [];            % Store time vector (assumed consistent across all participants)

toeOffThreshold = 0.01;  % Threshold for detecting toe-off (1% of peak force)

for i = 1:numParticipants
    % Load the figure for the current participant
    figName = sprintf('P%d.fig', i);
    try
        h = openfig(figName, 'invisible');  % Load figure invisibly
        
        % Extract data from the figure (assuming barefoot and footwear are stored as separate line objects)
        axesObjs = get(h, 'Children');  % Get the axes handle
        dataObjs = findobj(axesObjs, 'Type', 'line');  % Get the line objects (data)
        
        % Extract XData (time) and YData (VGRF) for both barefoot and footwear profiles
        xData = get(dataObjs(1), 'XData');  % Extract XData (same for both profiles)
        barefootYData = get(dataObjs(2), 'YData');  % YData for barefoot (2nd line object)
        footwearYData = get(dataObjs(1), 'YData');  % YData for footwear (1st line object)
        
        % Store the time vector once (consistent across participants)
        if isempty(timeVector)
            timeVector = xData;
        end
        
        % Identify the toe-off time for the barefoot condition
        barefootToeOffIndex = find(barefootYData < toeOffThreshold * max(barefootYData), 1, 'last');
        barefootToeOffTime = timeVector(barefootToeOffIndex);
        barefootToeOffTimes = [barefootToeOffTimes; barefootToeOffTime];
        
        % Identify the toe-off time for the footwear condition
        footwearToeOffIndex = find(footwearYData < toeOffThreshold * max(footwearYData), 1, 'last');
        footwearToeOffTime = timeVector(footwearToeOffIndex);
        footwearToeOffTimes = [footwearToeOffTimes; footwearToeOffTime];
        
        % Close the figure after extracting the data
        close(h);
    catch
        % If the figure file is missing or any error occurs, skip to the next participant
        fprintf('Could not process Participant%d: File missing or corrupted.\n', i);
        continue;  % Skip to the next iteration
    end
end

%% Step 2: Perform Statistical Analysis (Paired t-tests) for Toe-off Times
% Perform paired t-test to compare toe-off times between barefoot and footwear conditions
[h, p, ci, stats] = ttest(barefootToeOffTimes, footwearToeOffTimes);

% Display results
fprintf('Paired t-test results for toe-off times:\n');
fprintf('t-statistic: %.3f, p-value: %.3f\n', stats.tstat, p);
fprintf('Confidence interval: [%.3f, %.3f]\n', ci(1), ci(2));

%% Step 3: Visualize Toe-off Time Comparison
figure;
hold on;
plot(1:numParticipants, barefootToeOffTimes, 'bo-', 'LineWidth', 2);
plot(1:numParticipants, footwearToeOffTimes, 'ro-', 'LineWidth', 2);
xlabel('Participant');
ylabel('Normalized Toe-off Time');
title('Comparison of Toe-off Times Between Barefoot and Footwear (Ahenema)');
legend('Barefoot', 'Footwear (Ahenema)');
grid on;
hold off;

%% Step 4: Save Results and Export Graphs
saveas(gcf, 'ToeOffTime_Comparison.png');  % Save the comparison plot

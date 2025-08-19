% MATLAB Code for Comparing Heel-Strike Times for Barefoot and Footwear Conditions

%% Step 1: Initialize and Load Data
numParticipants = 40;  % Total number of participants
barefootHeelStrikeTimes = [];  % Store all barefoot heel-strike times
footwearHeelStrikeTimes = [];  % Store all footwear heel-strike times
timeVector = [];               % Store time vector (assumed consistent across all participants)

heelStrikeThreshold = 0.01;  % Threshold for detecting heel-strike (1% of peak force)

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
        
        % Identify the heel-strike time for the barefoot condition
        barefootHeelStrikeIndex = find(barefootYData > heelStrikeThreshold * max(barefootYData), 1, 'first');
        barefootHeelStrikeTime = timeVector(barefootHeelStrikeIndex);
        barefootHeelStrikeTimes = [barefootHeelStrikeTimes; barefootHeelStrikeTime];
        
        % Identify the heel-strike time for the footwear condition
        footwearHeelStrikeIndex = find(footwearYData > heelStrikeThreshold * max(footwearYData), 1, 'first');
        footwearHeelStrikeTime = timeVector(footwearHeelStrikeIndex);
        footwearHeelStrikeTimes = [footwearHeelStrikeTimes; footwearHeelStrikeTime];
        
        % Close the figure after extracting the data
        close(h);
    catch
        % If the figure file is missing or any error occurs, skip to the next participant
        fprintf('Could not process Participant%d: File missing or corrupted.\n', i);
        continue;  % Skip to the next iteration
    end
end

%% Step 2: Perform Statistical Analysis (Paired t-tests) for Heel-Strike Times
% Perform paired t-test to compare heel-strike times between barefoot and footwear conditions
[h, p, ci, stats] = ttest(barefootHeelStrikeTimes, footwearHeelStrikeTimes);

% Display results
fprintf('Paired t-test results for heel-strike times:\n');
fprintf('t-statistic: %.3f, p-value: %.3f\n', stats.tstat, p);
fprintf('Confidence interval: [%.3f, %.3f]\n', ci(1), ci(2));

%% Step 3: Visualize Heel-Strike Time Comparison
figure;
hold on;
plot(1:numParticipants, barefootHeelStrikeTimes, 'bo-', 'LineWidth', 2);
plot(1:numParticipants, footwearHeelStrikeTimes, 'ro-', 'LineWidth', 2);
xlabel('Participant');
ylabel('Normalized Heel-Strike Time');
title('Comparison of Heel-Strike Times Between Barefoot and Footwear (Ahenema)');
legend('Barefoot', 'Footwear (Ahenema)');
grid on;
hold off;

%% Step 4: Save Results and Export Graphs
saveas(gcf, 'HeelStrikeTime_Comparison.png');  % Save the comparison plot

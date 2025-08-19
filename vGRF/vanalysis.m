% MATLAB Code for Analyzing VGRF Profiles with Both Conditions on the Same Axes

%% Step 1: Initialize and Load Data
numParticipants = 50;  % Total number of participants
barefootProfiles = [];  % Store all barefoot profiles
footwearProfiles = [];  % Store all footwear profiles
timeVector = [];        % Store time vector (assumed consistent across all participants)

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
        
        % Store the profiles and time vector
        barefootProfiles = [barefootProfiles; barefootYData];
        footwearProfiles = [footwearProfiles; footwearYData];
        if isempty(timeVector)
            timeVector = xData;  % Store the time vector once (consistent across participants)
        end
        
        % Close the figure after extracting the data
        close(h);
    catch
        % If the figure file is missing or any error occurs, skip to the next participant
        fprintf('Could not process Participant%d: File missing or corrupted.\n', i);
        continue;  % Skip to the next iteration
    end
end

%% Step 2: Compute Average Profiles with Variability
% Compute the average and variability (min and max) for both conditions
barefootAvg = mean(barefootProfiles, 1);
footwearAvg = mean(footwearProfiles, 1);

barefootMin = min(barefootProfiles, [], 1);
barefootMax = max(barefootProfiles, [], 1);
footwearMin = min(footwearProfiles, [], 1);
footwearMax = max(footwearProfiles, [], 1);

%% Step 3: Plotting the Average Profiles with Variability
figure;
subplot(1, 2, 1);
hold on;
fill([timeVector, fliplr(timeVector)], [barefootMax, fliplr(barefootMin)], [0.8 0.8 0.8], 'FaceAlpha', 0.5, 'EdgeColor', 'none');
plot(timeVector, barefootAvg, 'b', 'LineWidth', 2);
title('Barefoot Condition');
xlabel('Normalized Time (%)');
ylabel('VGRF (N)');
legend('Range (Min-Max)', 'Average Profile');

subplot(1, 2, 2);
hold on;
fill([timeVector, fliplr(timeVector)], [footwearMax, fliplr(footwearMin)], [0.8 0.8 0.8], 'FaceAlpha', 0.5, 'EdgeColor', 'none');
plot(timeVector, footwearAvg, 'r', 'LineWidth', 2);
title('Footwear (Ahenema) Condition');
xlabel('Normalized Time (%)');
ylabel('VGRF (N)');
legend('Range (Min-Max)', 'Average Profile');

%% Step 4: Statistical Analysis (Paired t-tests)
% Extract peak forces or other metrics for both conditions
peakForcesBarefoot = max(barefootProfiles, [], 2);
peakForcesFootwear = max(footwearProfiles, [], 2);

% Perform paired t-test
[h, p, ci, stats] = ttest(peakForcesBarefoot, peakForcesFootwear);

% Display results
fprintf('Paired t-test results for peak forces:\n');
fprintf('t-statistic: %.3f, p-value: %.3f\n', stats.tstat, p);
fprintf('Confidence interval: [%.3f, %.3f]\n', ci(1), ci(2));

%% Step 5: Save Results and Export Graphs
saveas(gcf, 'VGRF_Comparison.png');  % Save the comparison plots

% MATLAB Code for Comparing Peak Forces for Barefoot and Footwear Conditions

% This script processes VGRF profiles for 50 participants, where both barefoot and
% footwear (ahenema) conditions are stored on the same axes in each figure.

% Assumptions:
% - Each MATLAB figure contains both the barefoot and footwear profiles on the same axes.
% - The figures are stored in the current directory as "Participant1.fig", "Participant2.fig", etc.

%% Step 1: Initialize and Load Data
numParticipants = 50;  % Total number of participants
barefootPeakForces = [];  % Store all barefoot peak forces
footwearPeakForces = [];  % Store all footwear peak forces

for i = 1:numParticipants
    % Load the figure for the current participant
    figName = sprintf('P%d.fig', i);
    try
        h = openfig(figName, 'invisible');  % Load figure invisibly
        
        % Extract data from the figure (assuming barefoot and footwear are stored as separate line objects)
        axesObjs = get(h, 'Children');  % Get the axes handle
        dataObjs = findobj(axesObjs, 'Type', 'line');  % Get the line objects (data)
        
        % Extract YData (VGRF) for both barefoot and footwear profiles
        barefootYData = get(dataObjs(2), 'YData');  % YData for barefoot (2nd line object)
        footwearYData = get(dataObjs(1), 'YData');  % YData for footwear (1st line object)
        
        % Identify and store the peak forces for barefoot and footwear conditions
        barefootPeakForce = max(barefootYData);
        footwearPeakForce = max(footwearYData);
        
        barefootPeakForces = [barefootPeakForces; barefootPeakForce];
        footwearPeakForces = [footwearPeakForces; footwearPeakForce];
        
        % Close the figure after extracting the data
        close(h);
    catch
        % If the figure file is missing or any error occurs, skip to the next participant
        fprintf('Could not process Participant%d: File missing or corrupted.\n', i);
        continue;  % Skip to the next iteration
    end
end

% Remove NaN entries from the vectors for valid plotting
validIndices = ~isnan(barefootPeakForces) & ~isnan(footwearPeakForces);
barefootPeakForces = barefootPeakForces(validIndices);
footwearPeakForces = footwearPeakForces(validIndices);

%% Step 2: Perform Statistical Analysis (Paired t-tests) for Peak Forces
% Perform paired t-test to compare peak forces between barefoot and footwear conditions
[h, p, ci, stats] = ttest(barefootPeakForces, footwearPeakForces);

% Display results
fprintf('Paired t-test results for peak forces:\n');
fprintf('t-statistic: %.3f, p-value: %.3f\n', stats.tstat, p);
fprintf('Confidence interval: [%.3f, %.3f]\n', ci(1), ci(2));

%% Step 3: Visualize Peak Force Comparison
figure;
hold on;
plot(1:numParticipants, barefootPeakForces, 'bo-', 'LineWidth', 2);
plot(1:numParticipants, footwearPeakForces, 'ro-', 'LineWidth', 2);
xlabel('Participant');
ylabel('Peak Force (vGRF)');
title('Comparison of Peak Forces Between Barefoot and Footwear (Ahenema)');
legend('Barefoot', 'Footwear (Ahenema)');
grid on;
hold off;

%% Step 4: Save Results and Export Graphs
saveas(gcf, 'PeakForce_Comparison.png');  % Save the comparison plot

%% Step 2: Calculate Variability Metrics for Barefoot and Footwear Profiles

% Calculate standard deviation, coefficient of variation (CV), and range across participants
% Standard Deviation (SD) across participants for each time point
barefootSD = std(barefootProfiles, 0, 1);  % SD for barefoot
footwearSD = std(footwearProfiles, 0, 1);  % SD for footwear

% Coefficient of Variation (CV) across participants for each time point
barefootMean = mean(barefootProfiles, 1);  % Mean for barefoot
footwearMean = mean(footwearProfiles, 1);  % Mean for footwear

barefootCV = (barefootSD ./ barefootMean) * 100;  % CV in percentage for barefoot
footwearCV = (footwearSD ./ footwearMean) * 100;  % CV in percentage for footwear

% Range (Max - Min) across participants for each time point
barefootRange = max(barefootProfiles, [], 1) - min(barefootProfiles, [], 1);
footwearRange = max(footwearProfiles, [], 1) - min(footwearProfiles, [], 1);

%% Step 3: Visualize Variability Metrics

% Plot the standard deviation
figure;
subplot(3,1,1);
plot(timeVector, barefootSD, 'b-', 'LineWidth', 2);
hold on;
plot(timeVector, footwearSD, 'r-', 'LineWidth', 2);
xlabel('Normalized Time');
ylabel('Standard Deviation (vGRF)');
title('Standard Deviation of vGRF Profiles');
legend('Barefoot', 'Footwear (Ahenema)');
grid on;

% Plot the coefficient of variation (CV)
subplot(3,1,2);
plot(timeVector, barefootCV, 'b-', 'LineWidth', 2);
hold on;
plot(timeVector, footwearCV, 'r-', 'LineWidth', 2);
xlabel('Normalized Time');
ylabel('Coefficient of Variation (%)');
title('Coefficient of Variation of vGRF Profiles');
legend('Barefoot', 'Footwear (Ahenema)');
grid on;

% Plot the range (Max-Min)
subplot(3,1,3);
plot(timeVector, barefootRange, 'b-', 'LineWidth', 2);
hold on;
plot(timeVector, footwearRange, 'r-', 'LineWidth', 2);
xlabel('Normalized Time');
ylabel('Range (vGRF)');
title('Range of vGRF Profiles');
legend('Barefoot', 'Footwear (Ahenema)');
grid on;

%% Step 4: Save and Export Graphs
saveas(gcf, 'VariabilityMetrics_Comparison.png');  % Save the comparison plot
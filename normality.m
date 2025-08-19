clear; clc;

% === LOAD DATA ===
filename = 'C:\Users\USER\Desktop\ahenemaredifined\SPATIOTEMPORAL DATA.xlsx';
sheetname = 'selected_participants';  % Change if needed

data = readtable(filename, 'Sheet', sheetname);
data.Properties.VariableNames = matlab.lang.makeValidName(data.Properties.VariableNames); % Replace with your actual filename


% === SETTINGS ===
groupVar = 'Sex';
conditionVar = 'Condition';

% Ensure group and condition are strings
data.(groupVar) = string(data.(groupVar));
data.(conditionVar) = string(data.(conditionVar));

% Identify numeric variables
numericVars = data.Properties.VariableNames( ...
    varfun(@isnumeric, data, 'OutputFormat', 'uniform'));

% Remove identifiers
numericVars = setdiff(numericVars, {'Participant'}); 

% Get unique groups and conditions
groups = unique(data.(groupVar));
conditions = unique(data.(conditionVar));

alpha = 0.05; % significance level

% Store results
results = table('Size', [0 5], ...
    'VariableTypes', {'string', 'string', 'string', 'double', 'string'}, ...
    'VariableNames', {'Variable', 'Sex', 'Condition', 'pValue', 'Normality'});

% === LOOP THROUGH VARIABLES, GROUPS, CONDITIONS ===
for v = 1:length(numericVars)
    varName = numericVars{v};
    
    for g = 1:length(groups)
        for c = 1:length(conditions)
            % Subset data
            subset = data(data.(groupVar) == groups(g) & ...
                          data.(conditionVar) == conditions(c), :);
            values = subset.(varName);
            values = values(~isnan(values)); % remove missing
            
            if length(values) >= 3
                [h, p] = swtest(values, alpha);
                normStatus = "Normal";
                if h == 1
                    normStatus = "Not normal";
                end
                % Append row
                results = [results; {varName, groups(g), conditions(c), p, normStatus}];
            else
                results = [results; {varName, groups(g), conditions(c), NaN, "Not enough data"}];
            end
        end
    end
end

% === DISPLAY RESULTS ===
disp('--- Shapiro-Wilk Normality Test Results ---');
disp(results);

% === EXPORT TO EXCEL ===
outFile = 'NormalityResults.xlsx';
writetable(results, outFile);
fprintf('Results saved to %s\n', outFile);

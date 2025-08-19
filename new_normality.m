clear; clc;

% === LOAD DATA ===
filename = 'C:\Users\USER\Desktop\ahenemaredifined\SPATIOTEMPORAL DATA.xlsx';
sheetname = 'spatioT_Average';  % Change if needed

data = readtable(filename, 'Sheet', sheetname);
data.Properties.VariableNames = matlab.lang.makeValidName(data.Properties.VariableNames);

groupVar = 'Sex';        
conditionVar = 'Condition'; 

data.(groupVar) = string(data.(groupVar));
data.(conditionVar) = string(data.(conditionVar));

numericVars = data.Properties.VariableNames( ...
    varfun(@isnumeric, data, 'OutputFormat', 'uniform'));
numericVars = setdiff(numericVars, {'Participant'}); 

groups = unique(data.(groupVar));
conditions = unique(data.(conditionVar));
alpha = 0.05;

% === STEP 1: NORMALITY TEST ===
results = table('Size', [0 5], ...
    'VariableTypes', {'string', 'string', 'string', 'double', 'string'}, ...
    'VariableNames', {'Variable', 'Sex', 'Condition', 'pValue', 'Normality'});

for v = 1:length(numericVars)
    varName = numericVars{v};
    for g = 1:length(groups)
        for c = 1:length(conditions)
            subset = data(data.(groupVar) == groups(g) & ...
                          data.(conditionVar) == conditions(c), :);
            values = subset.(varName);
            values = values(~isnan(values));

            if length(values) >= 3
                [h, p] = swtest(values, alpha);
                status = "Normal";
                if h == 1
                    status = "Not normal";
                end
                results = [results; {varName, groups(g), conditions(c), p, status}];
            else
                results = [results; {varName, groups(g), conditions(c), NaN, "Not enough data"}];
            end
        end
    end
end

% Save Shapiro–Wilk results
writetable(results, 'NormalityResults_All.xlsx');

% === STEP 2: CLASSIFICATION ===
summaryStats = groupsummary(results, "Variable", @(x) all(x == "Normal"), "Normality");
summaryStats.Properties.VariableNames{'fun1_Normality'} = 'AllNormal';

% FIX: Parametric = fully normal; Nonparametric = everything else
parametricVars = summaryStats.Variable(summaryStats.AllNormal == 1);
nonparametricVars = setdiff(summaryStats.Variable, parametricVars);

fprintf('\nParametric Variables: %s\n', strjoin(parametricVars, ', '));
fprintf('Nonparametric Variables: %s\n', strjoin(nonparametricVars, ', '));

% === STEP 3: ANALYSIS TABLES ===
parametricResults = table('Size', [0 6], ...
    'VariableTypes', {'string', 'string', 'string', 'string', 'string', 'double'}, ...
    'VariableNames', {'Variable', 'ComparisonType', 'Group1', 'Group2', 'Test', 'pValue'});

nonparametricResults = parametricResults; % same structure

% PARAMETRIC ANALYSIS
for v = 1:length(parametricVars)
    varName = parametricVars(v);

    % Within-subject (Paired t-test)
    for g = 1:length(groups)
        subset = data(data.(groupVar) == groups(g), :);
        vals1 = subset.(varName)(subset.(conditionVar) == conditions(1));
        vals2 = subset.(varName)(subset.(conditionVar) == conditions(2));

        if numel(vals1) == numel(vals2)
            [~, p] = ttest(vals1, vals2);
            parametricResults = [parametricResults; {varName, 'Within', conditions(1), conditions(2), 'Paired t-test', p}];
        end
    end

    % Between-subject (Independent t-test)
    for c = 1:length(conditions)
        vals1 = data.(varName)(data.(groupVar) == groups(1) & data.(conditionVar) == conditions(c));
        vals2 = data.(varName)(data.(groupVar) == groups(2) & data.(conditionVar) == conditions(c));
        [~, p] = ttest2(vals1, vals2);
        parametricResults = [parametricResults; {varName, 'Between', groups(1), groups(2), 'Independent t-test', p}];
    end
end

% NONPARAMETRIC ANALYSIS
for v = 1:length(nonparametricVars)
    varName = nonparametricVars(v);

    % Within-subject (Wilcoxon signed-rank)
    for g = 1:length(groups)
        subset = data(data.(groupVar) == groups(g), :);
        vals1 = subset.(varName)(subset.(conditionVar) == conditions(1));
        vals2 = subset.(varName)(subset.(conditionVar) == conditions(2));

        if numel(vals1) == numel(vals2)
            p = signrank(vals1, vals2);
            nonparametricResults = [nonparametricResults; {varName, 'Within', conditions(1), conditions(2), 'Wilcoxon signed-rank', p}];
        end
    end

    % Between-subject (Mann–Whitney U)
    for c = 1:length(conditions)
        vals1 = data.(varName)(data.(groupVar) == groups(1) & data.(conditionVar) == conditions(c));
        vals2 = data.(varName)(data.(groupVar) == groups(2) & data.(conditionVar) == conditions(c));
        p = ranksum(vals1, vals2);
        nonparametricResults = [nonparametricResults; {varName, 'Between', groups(1), groups(2), 'Mann–Whitney U', p}];
    end
end

% === STEP 4: SAVE ANALYSIS RESULTS ===
writetable(parametricResults, 'AnalysisResults_Parametric.xlsx');
writetable(nonparametricResults, 'AnalysisResults_NonParametric.xlsx');

fprintf('\nAnalysis complete. Results saved to Excel files.\n');

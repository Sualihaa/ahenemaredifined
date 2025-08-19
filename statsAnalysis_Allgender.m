% Gait Data Statistical Analysis in MATLAB
clearvars; close all; clc;

function results = perform_gait_analysis(data, vars, alpha, method)
    if nargin < 2 || isempty(vars)
        vars = data.Properties.VariableNames( ...
            varfun(@isnumeric, data, 'OutputFormat', 'uniform') );
        vars = setdiff(vars, {'Participant'});
    end
    if nargin < 3, alpha = 0.05; end
    if nargin < 4, method = 'fdr'; end

    nVars = numel(vars);
    results = table('Size',[nVars,14], ...
        'VariableTypes',repmat("double",1,14), ...
        'VariableNames',{...
        'WithMean','WithoutMean','Diff','ShapiroP','IsNormal',...
        'Tstat','Tp','Wstat','Wp','CohensD',...
        'PcorrWilcoxon','WilcoxonSig','PcorrTtest','TtestSig'});

    vals = cell(nVars,1);
    for i = 1:nVars
        var = vars{i};
        grouped = unstack(data(:,{'Participant','Condition',var}), var, 'Condition');
        if ~all(ismember({'With Ahenema','Without Ahenema'}, grouped.Properties.VariableNames))
            % error('Missing condition for variable %s', var);
        end
        x = grouped.('With Ahenema');
        y = grouped.('Without Ahenema');
        mask = ~isnan(x) & ~isnan(y);
        x = x(mask); y = y(mask);

        withMean = mean(x);
        withoutMean = mean(y);
        diff = x - y;

        [~, shP] = swtest(diff, 0.05); % Shapiro-Wilk nearest via File Exchange
        isNorm = shP > 0.05;

        [~, tP, ci, statsT] = ttest(x, y);
        tstat = statsT.tstat;

        pW = signrank(x, y); % Wilcoxon signed-rank
        wstat = NaN; % MATLAB doesn't return W statistic

        cohensD = mean(diff) / std(diff);

        results.WithMean(i) = withMean;
        results.WithoutMean(i) = withoutMean;
        results.Diff(i) = mean(diff);
        results.ShapiroP(i) = shP;
        results.IsNormal(i) = isNorm;
        results.Tstat(i) = tstat;
        results.Tp(i) = tP;
        results.Wstat(i) = wstat;
        results.Wp(i) = pW;
        results.CohensD(i) = cohensD;
    end

    % Multiple comparisons correction
    pW_all = results.Wp;
    pT_all = results.Tp;
    [~, ~, pw_corr] = fdr_bh(pW_all, alpha);
    [~, ~, pt_corr] = fdr_bh(pT_all, alpha);

    results.PcorrWilcoxon = pw_corr;
    results.WilcoxonSig = pw_corr < alpha;
    results.PcorrTtest = pt_corr;
    results.TtestSig = pt_corr < alpha;

    % Decide recommended test
    rec_p = zeros(nVars,1);
    testRec = strings(nVars,1);
    for i = 1:nVars
        if results.IsNormal(i)
            rec_p(i) = results.PcorrTtest(i);
            testRec(i) = "T‑test";
        else
            rec_p(i) = results.PcorrWilcoxon(i);
            testRec(i) = "Wilcoxon";
        end
    end
    results.RecommendedP = rec_p;
    results.RecommendedTest = testRec;
    results.Significant = rec_p < alpha;
end

%% Main script usage
% Replace with actual path to your CSV
% % === USER SETTINGS ===
% filename = 'C:\Users\USER\Desktop\ahenemaredifined\SPATIOTEMPORAL DATA.xlsx';
% sheetname = 'selected_participants';  % Change if needed
% 
% % === Load data ===
% spatio = readtable(filename, 'Sheet', sheetname);
% spatio.Properties.VariableNames = matlab.lang.makeValidName(spatio.Properties.VariableNames);

path = 'C:\Users\USER\Desktop\ahenemaredifined\SPATIOTEMPORAL DATA.xlsx';
sheetname = 'spatioT_Average';  %
T = readtable(path, 'Sheet', sheetname);

varsToAnalyze = {'mean_stepLength','mean_stepTime','mean_StrideLength',...
    'mean_StrideTime','mean_cadence','mean_stance_phase_time',...
    'mean_swingphaseTime','mean_gaitVelocity'};

res = perform_gait_analysis(T, varsToAnalyze);

%% Plotting significant variables
sigIdx = find(res.Significant);
numSig = numel(sigIdx);
if numSig>0
    figure;
    for k = 1:numSig
        i = sigIdx(k);
        var = varsToAnalyze{i};
        subplot(ceil(numSig/3),3,k);
        grouped = unstack(T(:,{'Participant','Condition',var}), var, 'Condition');
        paired = grouped(~any(ismissing(grouped{:,2:3}),2),:);
        boxplot([paired{:,2}, paired{:,3}], {'With Ahenema','Without Ahenema'});
        hold on;
        scatter(repmat(1,sum(~ismissing(paired{:,2})),1),paired{:,2},'r','filled');
        scatter(repmat(2,sum(~ismissing(paired{:,3})),1),paired{:,3},'b','filled');
        title(sprintf('%s p=%.4f', var, res.RecommendedP(i)));
        grid on;
    end
    saveas(gcf,'significant_variables_comparison.png');
end

% Effect size plot
figure;
[~, order] = sort(abs(res.CohensD));
barh(order, res.CohensD(order), 'FaceColor','flat');
xlabel("Cohen's d");
yticks(order);
yticklabels(varsToAnalyze(order));
title('Effect Sizes (Cohen''s d)');
saveas(gcf,'effect_sizes_plot.png');

%% Display summary
nVars = size(res,1);
nNorm = sum(res.IsNormal);
nSig = sum(res.Significant);
fprintf('\nAnalysis Summary:\n');
fprintf('Variables = %d, NormDifferences = %d (%.1f%%)\n',nVars,nNorm,nNorm/nVars*100);
fprintf('Significant = %d after correction at alpha=%.2f\n',nSig,0.05);
for i = sigIdx'
    fprintf(' • %s: PubDiff=%.4f, d=%.3f (%s), test=%s, p=%.4f\n', ...
        varsToAnalyze{i}, res.Diff(i), res.CohensD(i), ...
        significanceLabel(res.CohensD(i)), res.RecommendedTest(i), res.RecommendedP(i));
end

function lbl = significanceLabel(d)
    if abs(d)<0.2, lbl = 'Negligible';
    elseif abs(d)<0.5, lbl = 'Small';
    elseif abs(d)<0.8, lbl = 'Medium';
    else 
        lbl = 'Large';
    end
end

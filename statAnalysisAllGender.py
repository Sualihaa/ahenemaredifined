#!/usr/bin/env python3
import pandas as pd
import numpy as np
import matplotlib.pyplot as plt
import seaborn as sns
from scipy.stats import wilcoxon, ttest_rel, shapiro
from statsmodels.stats.multitest import multipletests
import warnings
warnings.filterwarnings('ignore')

def load_gait_data(file_path):
    df = pd.read_excel(file_path)

    # Clean column names
    df.columns = df.columns.str.strip().str.lower().str.replace(' ', '_')

    # Clean 'condition' values
    df['condition'] = df['condition'].astype(str).str.strip().str.replace("'", "").str.title()

    print(f"Loaded {len(df)} observations from {df['participant'].nunique()} participants")
    print("\n📋 Cleaned column names:", df.columns.tolist())
    print("🧪 Unique conditions:", df['condition'].unique())
    return df

def perform_statistical_analysis(df, variables=None, alpha=0.05, correction_method='fdr_bh'):
    if variables is None:
        variables = df.select_dtypes(include=[np.number]).columns.tolist()

    print(f"\nAnalyzing {len(variables)} variables:")
    print(", ".join(variables))

    results = []

    for var in variables:
        print(f"\nAnalyzing {var}...")

        # Pivot to get paired rows by participant
        try:
            paired = df.pivot(index='participant', columns='condition', values=var).dropna()
        except KeyError:
            print(f"⚠️ Skipping {var}: column not found")
            continue

        if 'With Ahenema' not in paired.columns or 'Without Ahenema' not in paired.columns:
            print(f"⚠️ Skipping {var}: missing both conditions")
            continue

        with_data = paired['With Ahenema'].values
        without_data = paired['Without Ahenema'].values
        differences = with_data - without_data

        if len(differences) < 3:
            print(f"⚠️ Skipping {var}: not enough data for Shapiro test")
            continue

        # Normality test
        shapiro_stat, shapiro_p = shapiro(differences)
        is_normal = shapiro_p > 0.05

        # T-test and Wilcoxon
        t_stat, t_p = ttest_rel(with_data, without_data)
        try:
            w_stat, w_p = wilcoxon(with_data, without_data, zero_method='zsplit')
        except:
            w_stat, w_p = np.nan, 1.0

        # Effect size
        mean_diff = np.mean(differences)
        cohens_d = mean_diff / np.std(differences, ddof=1)

        if abs(cohens_d) < 0.2:
            effect = "Negligible"
        elif abs(cohens_d) < 0.5:
            effect = "Small"
        elif abs(cohens_d) < 0.8:
            effect = "Medium"
        else:
            effect = "Large"

        results.append({
            'Variable': var,
            'With_Mean': np.mean(with_data),
            'Without_Mean': np.mean(without_data),
            'Mean_Diff': mean_diff,
            'Shapiro_p': shapiro_p,
            'Normal': is_normal,
            'T_stat': t_stat,
            'T_p': t_p,
            'W_stat': w_stat,
            'W_p': w_p,
            'Cohens_d': cohens_d,
            'Effect_Interpretation': effect,
            'Sample_Size': len(differences)
        })

    results_df = pd.DataFrame(results)

    if len(results_df) > 1:
        print(f"\nApplying {correction_method} correction...")

        # Correct p-values
        t_corr = multipletests(results_df['T_p'], alpha=alpha, method=correction_method)
        w_corr = multipletests(results_df['W_p'], alpha=alpha, method=correction_method)

        results_df['T_p_corr'] = t_corr[1]
        results_df['T_significant'] = t_corr[0]
        results_df['W_p_corr'] = w_corr[1]
        results_df['W_significant'] = w_corr[0]

        results_df['Recommended_Test'] = results_df['Normal'].apply(lambda x: 'T-test' if x else 'Wilcoxon')
        results_df['Recommended_p'] = results_df.apply(
            lambda row: row['T_p_corr'] if row['Recommended_Test'] == 'T-test' else row['W_p_corr'], axis=1
        )
        results_df['Significant'] = results_df['Recommended_p'] < alpha

    return results_df

def create_summary_plots(df, results_df, save_path='./'):
    if 'Significant' not in results_df.columns or results_df.empty:
        print("⚠️ No significant variables to plot.")
        return

    sig_vars = results_df[results_df['Significant']]['Variable'].tolist()
    if not sig_vars:
        print("⚠️ No variables passed the significance threshold.")
        return

    print(f"\nCreating plots for {len(sig_vars)} significant variables...")

    fig, axs = plt.subplots(nrows=(len(sig_vars) + 2) // 3, ncols=3, figsize=(15, 4*((len(sig_vars)+2)//3)))
    axs = axs.flatten()

    for i, var in enumerate(sig_vars):
        ax = axs[i]
        sns.boxplot(x='condition', y=var, data=df, ax=ax)
        sns.stripplot(x='condition', y=var, data=df, ax=ax, color='black', alpha=0.5, jitter=True)
        pval = results_df.loc[results_df['Variable'] == var, 'Recommended_p'].values[0]
        ax.set_title(f"{var}\n(p = {pval:.4f})")
        ax.grid(True)

    for j in range(i+1, len(axs)):
        axs[j].axis('off')

    plt.tight_layout()
    plt.savefig(save_path + 'significant_variables_comparison.png', dpi=300)
    plt.close()
    print(f"✓ Plot saved to {save_path}significant_variables_comparison.png")

    # Effect size plot
    plt.figure(figsize=(10, 6))
    sorted_df = results_df.sort_values(by='Cohens_d', key=lambda x: abs(x))
    colors = ['red' if sig else 'gray' for sig in sorted_df['Significant']]
    plt.barh(sorted_df['Variable'], sorted_df['Cohens_d'], color=colors)
    plt.axvline(0.2, ls='--', color='green', label='Small')
    plt.axvline(0.5, ls='--', color='orange', label='Medium')
    plt.axvline(0.8, ls='--', color='red', label='Large')
    plt.axvline(0, color='black')
    plt.legend()
    plt.title("Effect Sizes (Cohen's d)")
    plt.grid(True, alpha=0.3)
    plt.tight_layout()
    plt.savefig(save_path + 'effect_sizes_plot.png', dpi=300)
    plt.close()
    print(f"✓ Effect size plot saved to {save_path}effect_sizes_plot.png")

def generate_results_summary(results_df, alpha=0.05):
    total = len(results_df)
    n_sig = results_df['Significant'].sum()
    n_norm = results_df['Normal'].sum()

    summary = f"""
STATISTICAL ANALYSIS SUMMARY
============================
Total Variables Analyzed: {total}
Sample size per condition (avg): {int(results_df['Sample_Size'].mean())}
Normally Distributed Differences: {n_norm}/{total}
Significant (after correction): {n_sig}/{total}
Alpha: {alpha}

Significant Findings:
---------------------
"""
    for _, row in results_df[results_df['Significant']].iterrows():
        direction = "increased" if row['Mean_Diff'] > 0 else "decreased"
        summary += (
            f"• {row['Variable']}: {direction} with Ahenema\n"
            f"  - Effect Size: {row['Cohens_d']:.2f} ({row['Effect_Interpretation']})\n"
            f"  - Test: {row['Recommended_Test']} | p = {row['Recommended_p']:.4f}\n\n"
        )

    summary += "Recommendations:\n"
    summary += "----------------\n"
    summary += "- Use Wilcoxon for non-normal data, T-test otherwise\n"
    summary += "- Report corrected p-values and Cohen’s d\n"
    return summary

def main():
    print("🔬 Gait Data Statistical Analysis - Implementation Guide")
    print("=" * 60)

    file_path = r'C:\Users\USER\Desktop\ahenemaredifined\spatioAllGender.xlsx'
    df = load_gait_data(file_path)

    variables_to_analyze = [
        'mean_steplength', 'mean_steptime', 'mean_stridelength',
        'mean_stridetime', 'mean_cadence', 'mean_stance_phase_time',
        'mean_swingphasetime', 'mean_gaitvelocity'
    ]

    results_df = perform_statistical_analysis(
        df,
        variables=variables_to_analyze,
        alpha=0.05,
        correction_method='fdr_bh'
    )

    if results_df.empty:
        print("❌ No variables were analyzed. Check column names or condition values.")
        return

    create_summary_plots(df, results_df, save_path='C:/Users/USER/Desktop/ahenemaredifined/')

    summary = generate_results_summary(results_df)
    print(summary)

    results_df.to_csv('C:/Users/USER/Desktop/ahenemaredifined/complete_analysis_results.csv', index=False)
    with open('C:/Users/USER/Desktop/ahenemaredifined/analysis_summary.txt', 'w') as f:
        f.write(summary)

    print("\n✅ ANALYSIS COMPLETE!")
    print("📊 Results: complete_analysis_results.csv")
    print("📋 Summary: analysis_summary.txt")
    print("📈 Plots: significant_variables_comparison.png and effect_sizes_plot.png")

    return results_df

if __name__ == "__main__":
    results = main()

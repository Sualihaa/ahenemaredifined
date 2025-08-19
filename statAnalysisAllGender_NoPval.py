import pandas as pd
import numpy as np
import scipy.stats as stats
import matplotlib.pyplot as plt
import seaborn as sns

# Load and clean the data
def load_gait_data(file_path):
    df = pd.read_excel(file_path)
    df.columns = df.columns.str.strip().str.lower().str.replace(' ', '_')
    df['condition'] = df['condition'].astype(str).str.strip().str.replace("'", '').str.title()
    print(f"Loaded {len(df)} observations from {df['participant'].nunique()} participants")
    print("\n🧰 Unique conditions:", df['condition'].unique())
    return df

# Perform paired t-test or Wilcoxon without p-value correction
def perform_statistical_analysis(df, variables):
    results = []
    for var in variables:
        print(f"\nAnalyzing {var}...")
        try:
            paired = df.pivot(index='participant', columns='condition', values=var).dropna()
            if paired.shape[1] != 2:
                print(f"Skipping {var}: missing both conditions")
                continue

            before = paired['With Ahenema']
            after = paired['Without Ahenema']
            differences = after - before

            # Normality test
            shapiro_p = stats.shapiro(differences)[1] if len(differences) >= 3 else np.nan

            if shapiro_p > 0.05:
                stat, p_value = stats.ttest_rel(before, after)
                test_used = 'Paired T-test'
            else:
                stat, p_value = stats.wilcoxon(before, after)
                test_used = 'Wilcoxon Signed-Rank'

            cohens_d = (differences.mean()) / differences.std(ddof=1)

            results.append({
                'Variable': var,
                'Test': test_used,
                'Shapiro_p': shapiro_p,
                'Raw_p': p_value,
                'Effect_Size_d': cohens_d,
                'Significant': p_value < 0.05
            })

        except Exception as e:
            print(f"Error analyzing {var}: {e}")

    return pd.DataFrame(results)

# Plot results
def plot_effect_sizes(results_df):
    plt.figure(figsize=(10, 6))
    sns.barplot(x='Effect_Size_d', y='Variable', data=results_df, hue='Significant', dodge=False)
    plt.axvline(0, color='black', linestyle='--')
    plt.title("Effect Sizes (Cohen's d)")
    plt.xlabel("Cohen's d")
    plt.tight_layout()
    plt.savefig("effect_sizes_plot_uncorrected.png")
    plt.show()

# Main execution
if __name__ == "__main__":
    file_path = "C:/Users/USER/Desktop/ahenemaredifined/spatioAllGender.xlsx"
    df = load_gait_data(file_path)

    variables_to_analyze = [
        'mean_steplength', 'mean_steptime', 'mean_stridelength',
        'mean_stridetime', 'mean_cadence', 'mean_stance_phase_time',
        'mean_swingphasetime', 'mean_gaitvelocity'
    ]

    results_df = perform_statistical_analysis(df, variables_to_analyze)

    if not results_df.empty:
        print("\nSTATISTICAL ANALYSIS SUMMARY (UNCORRECTED)")
        print(results_df)
        results_df.to_csv("uncorrected_results.csv", index=False)
        plot_effect_sizes(results_df)
    else:
        print("\n❌ No valid variables analyzed.")

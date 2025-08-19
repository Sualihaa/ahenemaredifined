import pandas as pd
import matplotlib.pyplot as plt
import seaborn as sns
from statsmodels.formula.api import ols
from statsmodels.multivariate.manova import MANOVA
import statsmodels.api as sm
import warnings
warnings.filterwarnings("ignore")

# Load and prepare data
file_path = 'C:/Users/USER/Desktop/ahenemaredifined/spatioAllGender.xlsx'
df = pd.read_excel(file_path)
df.columns = [col.strip().lower().replace(" ", "_") for col in df.columns]

# Preview
print(f"Loaded {len(df)} observations from {df['participant'].nunique()} participants")
print(f"\nColumns: {df.columns.tolist()}")

# MANOVA
gait_vars = [
    'mean_steplength', 'mean_steptime', 'mean_stridelength', 'mean_stridetime',
    'mean_cadence', 'mean_stance_phase_time', 'mean_swingphasetime', 'mean_gaitvelocity'
]

manova_formula = ' + '.join(gait_vars) + ' ~ sex * condition'
manova = MANOVA.from_formula(manova_formula, data=df)
print("\n🎯 MANOVA Results")
print(manova.mv_test())

# 2-way ANOVAs and interaction plots
print("\n📊 Individual 2-Way ANOVAs and Interaction Plots")
for var in gait_vars:
    print(f"\n--- {var} ---")
    model = ols(f'{var} ~ C(sex) * C(condition)', data=df).fit()
    anova_table = sm.stats.anova_lm(model, typ=2)
    print(anova_table)

    # Interaction plot
    plt.figure(figsize=(6, 4))
    sns.pointplot(
        data=df,
        x='condition', y=var, hue='sex',
        dodge=True, markers=['o', 's'], capsize=0.1, errwidth=1, palette='Set2'
    )
    plt.title(f'Interaction Plot: {var}')
    plt.tight_layout()
    plt.savefig(f'interaction_{var}.png', dpi=300)
    plt.close()

print("\n✅ All plots saved as interaction_<variable>.png")

###

# 📊 Group-wise Mean Comparison + Tukey HSD Post-Hoc

import pandas as pd
from statsmodels.stats.multicomp import pairwise_tukeyhsd
from statsmodels.multivariate.manova import MANOVA
import statsmodels.api as sm
import statsmodels.formula.api as smf

# Load cleaned data (same path used previously)
df = pd.read_csv("spatioAllGender.csv")

# Clean column names (if needed)
df.columns = df.columns.str.strip().str.lower().str.replace(' ', '_')

# Gait variables
vars_of_interest = [
    'mean_steplength', 'mean_steptime', 'mean_stridelength', 'mean_stridetime',
    'mean_cadence', 'mean_stance_phase_time', 'mean_swingphasetime', 'mean_gaitvelocity'
]

# Group means by sex
print("\n📊 Mean values by sex:\n")
print(df.groupby("sex")[vars_of_interest].mean())

# Run Tukey HSD for each variable
print("\n🔍 Tukey HSD results by sex (per variable):\n")
for var in vars_of_interest:
    tukey = pairwise_tukeyhsd(endog=df[var], groups=df['sex'], alpha=0.05)
    print(f"--- {var} ---")
    print(tukey.summary())

# Optional: Re-run MANOVA to confirm
manova_formula = ' + '.join(vars_of_interest) + ' ~ sex'
manova = MANOVA.from_formula(manova_formula, data=df)
print("\n🎯 Re-run MANOVA (sex only):\n")
print(manova.mv_test())

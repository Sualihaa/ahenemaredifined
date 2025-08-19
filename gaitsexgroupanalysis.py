# 📊 Group-wise Mean Comparison + Tukey HSD Post-Hoc

import pandas as pd
from statsmodels.stats.multicomp import pairwise_tukeyhsd
from statsmodels.multivariate.manova import MANOVA
import statsmodels.api as sm
import statsmodels.formula.api as smf

# Load cleaned data (same path used previously)
file_path = 'C:/Users/USER/Desktop/ahenemaredifined/spatioAllGender.xlsx'
df = pd.read_excel(file_path)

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

# Validation run

This directory contains a synthetic two-year, randomized complete-block test used only to verify that the pipeline executes end to end.

Validation covered:

- CSV preprocessing and treatment/block balance checks.
- Seedling density, leaf, fresh/dry mass, water content, and per-plant derivations.
- Theoretical and harvested yield.
- Stem, pod-shell, seed dry mass, N/P/K concentration, accumulation, and nutrient harvest index.
- Gaussian mixed models, ANOVA, estimated marginal means, Tukey-adjusted pairwise contrasts, negative-binomial/Poisson count models, residual and DHARMa diagnostics.
- Descriptive PFP, AE, apparent RE, PE, and internal efficiency.
- Chinese and English column aliases.
- Markdown report, CSV conclusions, PDF/PNG figures, and session information.

The synthetic treatment labels and results are not scientific evidence. Use actual field data and report the real design, units, field notes, and laboratory quality controls.

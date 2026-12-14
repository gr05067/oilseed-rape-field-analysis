# Oilseed rape field-trial literature and analysis workflow

The full annotated bibliography, including crop-specific papers, statistical methods, official R/SAS/SPSS documentation, current Chinese standards, and publication-graphics guidance, is in [official-sources.md](official-sources.md).

## Recommended reading order

1. Read Diepenbrock (2000), Angadi et al. (2003), and Sieling and Kage (2010) to establish yield-formation and nutrient-management logic.
2. Read Dobermann (2005), Li et al. (2017), and the Chinese fertilizer-efficiency standard or SOP before defining AE, PFP, RE, PE, and nutrient accumulation.
3. Use Gomez and Gomez (1984) or Welham et al. (2014) for experimental design, then the official `lme4`, `emmeans`, `glmmTMB`, and `DHARMa` documentation for estimation and diagnostics.
4. Use the `ggplot2` and `patchwork` documentation together with the figure papers from *PLoS Biology*, *Nature Communications*, and *PLoS Computational Biology*.
5. Check current Chinese standards at the official standards platform before writing the methods section.

## 1. Fix the estimand and design

Write down the treatment contrast or dose-response question before inspecting treatment effects. Record site, year, block, plot, sampling area, growth stage, harvest area, moisture basis, nutrient basis, and number of independent replicates. A quadrat is not a replicate for a treatment applied to the whole plot.

If multiple quadrats occur in a plot, average design-consistent metrics to one value per plot and stage. For repeated stages, preserve the plot random effect. If treatment is a fertilizer dose, analyze the dose as continuous or categorical according to the pre-specified question; do not choose this after looking at p-values.

## 2. Preprocess

1. Normalize column names using the alias table and record every mapping.
2. Validate unique `site-year-stage-plot_id-sample_id` keys, treatment-by-block balance, duplicate rows, and missing key fields.
3. Check sampling areas against documented quadrat sizes and flag impossible or inconsistent values.
4. Convert masses, areas, concentrations, and fertilizer rates to one declared unit system.
5. Preserve missingness. Do not replace missing measurements with zero. Treat zero counts as observed zeros.
6. Identify possible outliers from raw measurement rules, field notes, and model diagnostics. Never remove an outlier solely because it changes significance; record the reason and provide a sensitivity analysis when exclusion is material.
7. Keep a variable dictionary and an exclusion log.

## 3. Derive variables

For a sample with area `A` m2:

```text
plant_density_m2 = plant_count / A
leaves_per_plant = leaf_count / plant_count
leaf_density_m2 = leaf_count / A
individual_dry_g = dry_weight_g / plant_count
dry_matter_g_m2 = dry_weight_g / A
water_content_pct = 100 * (fresh_weight_g - dry_weight_g) / fresh_weight_g
```

For harvested yield:

```text
harvest_yield_kg_ha =
  harvest_fresh_yield_g / harvest_area_m2 *
  10 * (1 - harvest_moisture_pct / 100)
```

Label this expression as dry harvested yield or convert to the chosen commercial moisture basis explicitly. Do not label fresh mass as yield without conversion.

For theoretical yield, where density is plants/m2, `TSW` is thousand-seed weight in g, pods are effective pods per plant, and seeds are seeds per effective pod:

```text
theoretical_seed_yield_g_m2 =
  plant_density_m2 * pods_per_plant *
  seeds_per_pod * thousand_seed_weight_g / 1000

theoretical_seed_yield_kg_ha = theoretical_seed_yield_g_m2 * 10
```

For organ dry mass in kg/ha and nutrient concentration in g/kg:

```text
organ_nutrient_kg_ha = organ_dry_kg_ha * concentration_g_kg / 1000
total_nutrient_kg_ha =
  stem + pod_shell + seed
nutrient_harvest_index = seed_nutrient / total_nutrient
```

Maturity samples do not include leaves lost before harvest. Call the result harvest-stage aboveground accumulation unless litter or earlier sequential samples are included.

## 4. Fertilizer-use metrics

Let `Y_F` and `U_F` be yield and aboveground nutrient accumulation in a fertilized treatment, `Y_0` and `U_0` the matched zero-nutrient control, and `F` applied elemental nutrient in kg/ha:

```text
PFP = Y_F / F
AE = (Y_F - Y_0) / F
RE_pct = 100 * (U_F - U_0) / F
PE = (Y_F - Y_0) / (U_F - U_0)
internal_efficiency = Y / U
```

The apparent recovery `RE` requires a valid omission/zero-nutrient comparison. AE and PE require a control with the same management except the nutrient under study. Without such a control, report PFP or nutrient balance only. Match elemental N/P/K bases; convert P2O5 and K2O before dividing by fertilizer rate.

## 5. Explore

Produce:

- Completeness and replicate-count tables by treatment and stage.
- Distribution plots with all raw plot values.
- Treatment summaries for seedling density, leaves, biomass, yield components, organ accumulation, and efficiency metrics.
- A correlation matrix only for justified response groups; mark it exploratory.
- A data-quality report listing duplicates, missing keys, implausible units, missing controls, and treatment imbalance.

Do not run every possible correlation, PCA, or subgroup analysis and then report only significant results.

## 6. Model

Use separate models for distinct response variables. A typical randomized complete-block model is:

```r
lmer(response ~ treatment + (1 | block), data = plot_level_data)
```

For repeated stages:

```r
lmer(response ~ treatment * stage + (1 | block/plot_id), data = plot_level_data)
```

Use raw counts with an appropriate mixed GLM and an area offset when quadrat area varies. Use binomial mixed models for proportions based on successes and trials; use beta or other justified models for continuous proportions when appropriate. Do not use ordinary least squares solely because it is familiar.

Check residual distributions, fitted-vs-residual patterns, heteroscedasticity, influential observations, convergence, singularity, and overdispersion. Compare models only when the comparison answers the research question; use REML for final variance-component estimates and ML for nested models differing in fixed effects.

Obtain estimated marginal means and pre-planned contrasts with 95% confidence intervals. Adjust for multiple comparisons within a documented family. Report effect sizes and units. A p-value alone is not a conclusion.

If there are too few blocks or treatments for a stable random-effect model, explain the limitation and consider a fixed block effect or a simpler appropriate model; do not silently pool error terms.

## 7. Figures

- Show all independent plot observations when possible, overlaid on box/violin or estimation plots.
- Show estimated marginal means with 95% confidence intervals for treatment effects.
- Use line plots with plot trajectories for repeated stages.
- Use a heatmap for a small, pre-justified correlation matrix.
- Use color-blind-safe sequential palettes and preserve units in axis labels.
- Export editable vector figures (PDF/SVG) and a high-resolution PNG.

Bar charts should not replace the distribution of replicate values. Figure captions must state the model-derived summary, error interval, sample size, and multiplicity adjustment.

## 8. Conclusions

For each response, write:

1. The direction and magnitude of the contrast in measured units.
2. The 95% confidence interval and adjusted p-value.
3. Whether the evidence is confirmatory, supportive, exploratory, inconclusive, or unavailable because of design.
4. The population, site-year, stage, and treatment scope.
5. A limitation relevant to the design, especially pseudoreplication, missing controls, destructive sampling, or leaf loss.

Never convert a non-significant result into proof of no effect. Never infer causation for an observational correlation. Recommendations for fertilizer rates require an explicit response model, target yield/economic criterion, and validation outside the fitted data.

## 9. Reproducibility

Store the raw file hash or immutable copy, cleaned data, mapping, script version, R session information, and all outputs. Re-run the complete pipeline after any change to aliases, exclusions, models, or contrasts.

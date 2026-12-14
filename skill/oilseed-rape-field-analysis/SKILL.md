---
name: oilseed-rape-field-analysis
description: Analyze oilseed rape (rapeseed, Brassica napus) field-trial data from seedling through maturity, including preprocessing, exploratory analysis, mixed models, yield components, nutrient accumulation, fertilizer-use efficiency, publication graphics, and evidence-based conclusions. Use for 油菜/rapeseed/canola field experiments; not for unrelated crop trials.
---

# Oilseed Rape Field Analysis

## Operating rules

1. Establish the experimental design, treatment structure, block/replicate definition, experimental unit, sampling unit, stage definitions, measurement units, replicate count, and moisture basis before analyzing data. If a fact is absent, expose it as a required decision; do not infer scientific units or treatment meaning.
2. Treat the plot as the experimental unit. Quadrats, plants, and organ subsamples are observations within a plot. Either average subsamples to the plot level or model the hierarchy explicitly; never inflate treatment replication by treating subsamples as independent plots.
3. Keep raw data immutable. Write cleaned data, variable definitions, exclusions, model specifications, estimated marginal means, contrasts, diagnostics, figures, and session information to separate outputs.
4. Use methods and formulas from [official_sources.md](references/official_sources.md) and [workflow.md](references/workflow.md). Do not invent standards, citations, formulas, or optimized recommendations.
5. A result is a conclusion only when supported by the pre-specified contrast/model, an effect estimate, uncertainty, and a stated scope. Separate confirmatory findings from exploratory patterns. If the design lacks a control or omission treatment, state which fertilizer-efficiency metrics cannot be estimated.
6. For Chinese official methods, first check current status. NY/T 2017-2011 has been repealed; use current single-analyte standards or a documented, validated laboratory SOP.

## Workflow

1. Inspect the input and create a data dictionary. Read [data_schema.md](references/data_schema.md) if columns need mapping or the design is not already standardized.
2. Validate keys, duplicates, missingness, units, ranges, sampling areas, treatment/block balance, and consistency among plot, quadrat, and organ records.
3. Derive per-area, per-plant, yield-component, nutrient-accumulation, and fertilizer-efficiency variables using the formulas in [workflow.md](references/workflow.md).
4. Explore completeness, distributions, raw observations, correlations, and treatment-level summaries without presenting exploratory plots as hypothesis tests.
5. Fit response-specific models. Use block and plot hierarchy, diagnostics, estimated marginal means, and multiplicity-adjusted contrasts. For count/proportion data, use an appropriate GLMM rather than forcing a Gaussian model without justification.
6. Generate publication-ready figures that show distributions and uncertainty, and generate a concise Chinese report that distinguishes supported conclusions, non-significant evidence, and limitations.

## Execution

For a standardized CSV or XLSX file:

```powershell
& 'C:\Program Files\R\R-4.6.1\bin\x64\Rscript.exe' `
  'C:\Users\admin\.codex\skills\oilseed-rape-field-analysis\scripts\install_dependencies.R'

& 'C:\Program Files\R\R-4.6.1\bin\x64\Rscript.exe' `
  'C:\Users\admin\.codex\skills\oilseed-rape-field-analysis\scripts\analyze_trial.R' `
  --input '<data-file>' --out '<output-directory>'
```

Use `--treatment`, `--block`, and `--stage` when the standardized column names differ. Run `scripts/generate_example_data.R` only for demonstration or regression testing; never describe synthetic results as experimental findings.

## Resources

- [data_schema.md](references/data_schema.md): accepted tables, aliases, required keys, and unit conventions.
- [workflow.md](references/workflow.md): deterministic analysis, formulas, model decision rules, diagnostics, and conclusion rules.
- [official_sources.md](references/official_sources.md): annotated crop, nutrient-efficiency, statistics, software, standards, and figure-guideline sources.
- [install_dependencies.R](scripts/install_dependencies.R): install the required CRAN packages into the current user's R library.
- [analyze_trial.R](scripts/analyze_trial.R): end-to-end preprocessing, exploration, mixed-model analysis, figures, and report generation.
- [generate_example_data.R](scripts/generate_example_data.R): synthetic data for validating the pipeline.

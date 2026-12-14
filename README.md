# Oilseed Rape Field-Trial Analysis

This project packages a reproducible analysis workflow and a Codex skill for oilseed rape field experiments covering seedling and maturity measurements, yield components, organ nutrient accumulation, fertilizer-use efficiency, mixed-model inference, publication graphics, and evidence-based conclusions.

## What is included

- `skill/oilseed-rape-field-analysis/`: installable Codex skill.
- `docs/literature-and-workflow.md`: literature map, formulas, study-design requirements, and interpretation boundaries.
- `docs/data-schema.md`: standardized columns and common Chinese aliases.
- `scripts/install-skill.ps1`: installs or updates the skill in the current user's Codex skills directory.
- `validation/`: output from a synthetic end-to-end test. Synthetic data are not experimental evidence.

## Install the skill

From the cloned repository:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install-skill.ps1
```

The default destination is the current user's `.codex\skills` directory. Pass `-Destination <directory>` to install elsewhere.

## Install R dependencies

```powershell
& 'C:\Program Files\R\R-4.6.1\bin\x64\Rscript.exe' `
  .\skill\oilseed-rape-field-analysis\scripts\install_dependencies.R
```

Packages come from the official CRAN repository:

- `readxl`, `dplyr`, `tidyr`
- `ggplot2`, `patchwork`
- `lme4`, `lmerTest`, `emmeans`, `glmmTMB`, `DHARMa`

## Run an analysis

The wrapper checks for R, installs any missing CRAN dependencies into the current user's R library, and runs the pipeline:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass `
  -File .\scripts\run-analysis.ps1 `
  -InputFile '.\data\your_trial.csv' `
  -Output '.\outputs\analysis'
```

The direct R command is:

```powershell
& 'C:\Program Files\R\R-4.6.1\bin\x64\Rscript.exe' `
  .\skill\oilseed-rape-field-analysis\scripts\analyze_trial.R `
  --input '.\data\your_trial.csv' `
  --out '.\outputs\analysis'
```

CSV is read as UTF-8 by default. For a GB18030-encoded legacy file:

```powershell
--encoding GB18030
```

## Expected design

Each row normally represents one plot at one growth stage and sampling event. Required keys are `plot_id`, `block`, and `treatment`; `stage` is required when multiple stages are present. Quadrats and plants are subsamples of the plot and must not be treated as extra experimental replicates.

Read [data-schema.md](docs/data-schema.md) for field names, Chinese aliases, units, and nutrient-specific control columns.

## Analysis outputs

- Cleaned row-level and plot-stage data.
- Data dictionary, missingness, design balance, and validation issues.
- Treatment summaries and exploratory correlations.
- LMM results, ANOVA tables, estimated marginal means, adjusted pairwise contrasts, and count GLMMs.
- Model diagnostics (base R and DHARMa).
- Distribution, estimation, and correlation figures in PDF and PNG.
- Descriptive fertilizer-efficiency metrics.
- `analysis_report.md` and `conclusions.csv` distinguishing supported, inconclusive, exploratory, and unavailable findings.

## Scientific constraints

- Harvested yield is the primary yield endpoint; theoretical yield components are supporting decomposition.
- A mature stem/pod-shell/seed sample represents harvest-stage aboveground nutrient accumulation, not whole-season uptake that includes fallen leaves.
- AE and apparent RE require a valid zero-nutrient or nutrient-omission comparison. Without it, only metrics such as PFP or internal efficiency are interpretable.
- Experimental conclusions are limited to the sampled site-years unless the design and evidence support broader inference.
- Non-significant tests do not establish equivalence.

Detailed formulas, model decision rules, plotting guidance, and official source links are in [literature-and-workflow.md](docs/literature-and-workflow.md).

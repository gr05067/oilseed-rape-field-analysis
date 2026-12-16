# Oilseed Rape Field-Trial Analysis

This project packages a reproducible analysis workflow and a Codex/WorkBuddy skill for oilseed rape field experiments covering seedling and maturity measurements, yield components, organ nutrient accumulation, fertilizer-use efficiency, mixed-model inference, publication graphics, and evidence-based conclusions.

It also contains a **real 2023 bentonite field-trial analysis** driven by that skill (see below).

## What is included

- `skill/oilseed-rape-field-analysis/`: installable Codex/WorkBuddy skill.
- `docs/index.html`: published interactive report (GitHub Pages) for the real 2023 trial.
- `docs/literature-and-workflow.md`, `docs/data-schema.md`: workflow spec, formulas and column aliases.
- `scripts/install-skill.ps1`: installs or updates the skill in the current user's skills directory.
- `scripts/analyze_bentonite.py`: Python implementation of the skill workflow for the real trial.
- `data/`, `results/`, `process/run-log.md`: real data, full outputs and run log.
- `validation/`: output from a synthetic end-to-end test. Synthetic data are not experimental evidence.

## Install the skill

From the cloned repository:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\install-skill.ps1
```

The default destination is the current user's `.codex\skills` directory. Pass `-Destination <directory>` to install elsewhere.

## Install R dependencies (original skill)

```powershell
& 'C:\Program Files\R\R-4.6.1\bin\x64\Rscript.exe' `
  .\skill\oilseed-rape-field-analysis\scripts\install_dependencies.R
```

Packages from CRAN: `readxl`, `dplyr`, `tidyr`, `ggplot2`, `patchwork`, `lme4`, `lmerTest`, `emmeans`, `glmmTMB`, `DHARMa`.

## Scientific constraints

- Harvested yield is the primary yield endpoint; theoretical yield components are supporting decomposition.
- AE and apparent RE require a valid zero-nutrient or nutrient-omission comparison.
- Experimental conclusions are limited to the sampled site-years unless evidence supports broader inference.
- Non-significant tests do not establish equivalence.

Detailed formulas, model rules and sources are in [literature-and-workflow.md](docs/literature-and-workflow.md).

---

## Real data analysis: 2023 bentonite field trial

End-to-end analysis of a real 2023 oilseed rape field trial comparing three bentonite application methods on seed dry yield, executed strictly under the `oilseed-rape-field-analysis` SKILL workflow.

- **Live report (GitHub Pages)**: the Pages URL configured in repository Settings (root `docs/`).
- **Report source**: `docs/index.html` — self-contained interactive page, native SVG charts, no external dependencies.
- **Data**: `data/bentonite_yield_2023_raw.csv` (immutable) and `data/bentonite_yield_2023_plot_level.csv` (standardized input). Design and unit decisions are documented in `data/README.md`.
- **Analysis code**: `scripts/analyze_bentonite.py` — Python/statsmodels implementation of the SKILL workflow (no R on the local machine; the prescribed statistical procedure was reproduced equivalently in Python).
- **Outputs**: `results/` with cleaned data, QC, tables, figures, diagnostics and the Chinese report (`results/report/analysis_report.md`).
- **Run log**: `process/run-log.md`.

### Reproduce

```bash
python scripts/analyze_bentonite.py \
  --input data/bentonite_yield_2023_plot_level.csv \
  --out results
```

### Headline result

One-time bentonite application (OT) gave the highest seed yield (862.4 as-recorded), followed by annual application (AC, 491.7) and control (CK, 397.2). All three Tukey-adjusted pairwise contrasts were significant (treatment F(2,22)=175.3, P≈3e-14; Shapiro p=0.575, Levene p=0.145). Results are limited to this single site-year; the ambiguous source unit was not converted.

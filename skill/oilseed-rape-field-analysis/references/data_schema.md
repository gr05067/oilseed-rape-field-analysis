# Data schema

The analysis script accepts a CSV, XLSX, or XLS file in tidy form. Each row should normally represent one plot at one growth stage and one sampling event. Wide organ measurements are allowed because the analysis computes cross-organ totals.

## Required design columns

| Standard name | Meaning | Rules |
|---|---|---|
| `plot_id` | Unique experimental plot within a site-year | Required after alias mapping; must not change across stages for the same plot |
| `block` | Randomized block or replicate | Required; treatment levels should occur once per block unless the design says otherwise |
| `treatment` | Experimental treatment | Required; preserve the original treatment name in `treatment_label` if needed |
| `stage` | Growth stage | Required when stages are present; use comparable values such as `seedling`, `flowering`, `maturity` and keep BBCH codes separately |

Recommended columns are `site`, `year`, `sample_id`, `quadrat_id`, `sampling_date`, `bbch`, `treatment_label`, `notes`.

For fertilizer-efficiency estimates, use `is_control = TRUE` for the general zero-fertilizer control. If N, P, and K omission treatments are distinct, add boolean `is_control_n`, `is_control_p`, and `is_control_k` columns. When these nutrient-specific columns are absent, the script only uses rows marked `is_control` whose corresponding fertilizer rate is exactly zero; therefore AE and apparent RE remain unavailable for a nutrient without an omission treatment.

## Common Chinese aliases

The script normalizes exact aliases below. Confirm the mapping report before interpreting outputs.

| Aliases | Standard name |
|---|---|
| 株数、植株数 | `plant_count` |
| 叶片数 | `leaf_count` |
| 鲜重 | `fresh_weight_g` |
| 干重 | `dry_weight_g` |
| 样方面积 | `quadrat_area_m2` |
| 有效株数 | `effective_plant_count` |
| 单株角果数、有效角果数 | `pods_per_plant` |
| 每角粒数、角粒数 | `seeds_per_pod` |
| 千粒重 | `thousand_seed_weight_g` |
| 实收面积 | `harvest_area_m2` |
| 实收鲜重 | `harvest_fresh_yield_g` |
| 收获含水率 | `harvest_moisture_pct` |
| 茎秆干重 | `stem_dry_g` |
| 角壳干重 | `pod_shell_dry_g` |
| 籽粒干重 | `seed_dry_g` |
| 茎秆全氮、角壳全氮、籽粒全氮 | `stem_n_g_kg`, `pod_shell_n_g_kg`, `seed_n_g_kg` |
| 茎秆全磷、角壳全磷、籽粒全磷 | `stem_p_g_kg`, `pod_shell_p_g_kg`, `seed_p_g_kg` |
| 茎秆全钾、角壳全钾、籽粒全钾 | `stem_k_g_kg`, `pod_shell_k_g_kg`, `seed_k_g_kg` |
| 施氮量、施磷量、施钾量 | `fert_n_kg_ha`, `fert_p_kg_ha`, `fert_k_kg_ha` |

## Measurement and derivation fields

Use grams for fresh and dry mass, square metres for sampling area, grams per kilogram for plant nutrient concentration, and kilograms per hectare for fertilizer nutrients. Do not mix fertilizer oxide and elemental nutrient bases.

The script can derive:

- Density and per-plant values from `plant_count`, `leaf_count`, `quadrat_area_m2`, and mass.
- Harvest yield from `harvest_fresh_yield_g`, `harvest_area_m2`, and `harvest_moisture_pct`.
- Organ dry mass in kg/ha from either `*_dry_kg_ha` or `*_dry_g` plus `quadrat_area_m2`.
- Organ and total nutrient accumulation from dry mass and concentration.
- Nutrient harvest index and fertilizer PFP, AE, RE, and PE when control and fertilizer basis columns exist.

Missing optional fields do not stop generic preprocessing, but dependent estimates will be marked as unavailable. A control is a treatment explicitly identified by `is_control = TRUE`; absence of a row that merely looks like a control is not enough.

## Example structure

```csv
site,year,stage,plot_id,block,treatment,treatment_label,is_control,sample_id,quadrat_area_m2,plant_count,leaf_count,fresh_weight_g,dry_weight_g
S1,2026,seedling,P01,B1,N0,不施氮,TRUE,Q1,1.0,48,215,1234.5,183.2
S1,2026,seedling,P02,B1,N120,施氮120,TRUE,Q1,1.0,51,247,1430.1,211.8
```

For organ measurements, add `stem_dry_g`, `pod_shell_dry_g`, `seed_dry_g`, their N/P/K concentrations, and plot-level fertilizer nutrient rates. Keep the original instrument files and raw volumes or readings outside the standardized analysis table.

#!/usr/bin/env Rscript

args <- commandArgs(trailingOnly = TRUE)
output <- if (length(args) >= 1L) args[[1L]] else "example_trial_data.csv"

set.seed(20261214)

years <- c(2025L, 2026L)
blocks <- paste0("B", 1:4)
treatments <- data.frame(
  treatment = c("N0", "N90", "N180", "N270"),
  treatment_label = c("No N", "N 90", "N 180", "N 270"),
  is_control = c(TRUE, FALSE, FALSE, FALSE),
  fert_n_kg_ha = c(0, 90, 180, 270),
  stringsAsFactors = FALSE
)

rows <- list()
plot_index <- 0L

for (yr in years) {
  for (blk in blocks) {
    for (trt_i in seq_len(nrow(treatments))) {
      plot_index <- plot_index + 1L
      plot_id <- sprintf("P%02d", plot_index)
      trt <- treatments[trt_i, ]
      block_effect <- c(-0.08, 0.03, 0.06, -0.01)[match(blk, blocks)]
      year_effect <- if (yr == 2025L) -0.03 else 0.03
      dose <- trt$fert_n_kg_ha
      dose_scaled <- dose / 270

      for (stage in c("seedling", "maturity")) {
        if (stage == "seedling") {
          plant_count <- round(52 + 6 * dose_scaled + rnorm(1, 0, 3))
          leaf_count <- round(plant_count * (4.2 + 0.9 * dose_scaled + rnorm(1, 0, 0.25)))
          fresh_weight_g <- 1100 + 240 * dose_scaled + 65 * block_effect + rnorm(1, 0, 45)
          dry_weight_g <- fresh_weight_g * (0.145 + 0.012 * dose_scaled + rnorm(1, 0, 0.006))

          rows[[length(rows) + 1L]] <- data.frame(
            site = "DemoSite",
            year = yr,
            stage = stage,
            bbch = "19",
            plot_id = plot_id,
            block = blk,
            treatment = trt$treatment,
            treatment_label = trt$treatment_label,
            is_control = trt$is_control,
            sample_id = "Q1",
            quadrat_area_m2 = 1,
            plant_count = plant_count,
            leaf_count = leaf_count,
            fresh_weight_g = fresh_weight_g,
            dry_weight_g = dry_weight_g,
            effective_plant_count = NA_real_,
            pods_per_plant = NA_real_,
            seeds_per_pod = NA_real_,
            thousand_seed_weight_g = NA_real_,
            harvest_area_m2 = NA_real_,
            harvest_fresh_yield_g = NA_real_,
            harvest_moisture_pct = NA_real_,
            stem_dry_g = NA_real_,
            pod_shell_dry_g = NA_real_,
            seed_dry_g = NA_real_,
            stem_n_g_kg = NA_real_,
            pod_shell_n_g_kg = NA_real_,
            seed_n_g_kg = NA_real_,
            stem_p_g_kg = NA_real_,
            pod_shell_p_g_kg = NA_real_,
            seed_p_g_kg = NA_real_,
            stem_k_g_kg = NA_real_,
            pod_shell_k_g_kg = NA_real_,
            seed_k_g_kg = NA_real_,
            fert_n_kg_ha = dose,
            fert_p_kg_ha = 60,
            fert_k_kg_ha = 90,
            stringsAsFactors = FALSE
          )
        } else {
          effective_count <- round(45 + 4 * dose_scaled + rnorm(1, 0, 2.5))
          pods_per_plant <- 72 + 28 * dose_scaled + 20 * block_effect + rnorm(1, 0, 7)
          seeds_per_pod <- 15.5 + 1.4 * dose_scaled + rnorm(1, 0, 0.7)
          tsw <- 3.8 + 0.18 * dose_scaled + rnorm(1, 0, 0.12)
          stem_dry_g <- 315 + 60 * dose_scaled + 35 * block_effect + rnorm(1, 0, 28)
          pod_shell_dry_g <- 235 + 40 * dose_scaled + 20 * block_effect + rnorm(1, 0, 20)
          seed_dry_g <- 205 + 46 * dose_scaled + year_effect * 100 + rnorm(1, 0, 12)

          rows[[length(rows) + 1L]] <- data.frame(
            site = "DemoSite",
            year = yr,
            stage = stage,
            bbch = "89",
            plot_id = plot_id,
            block = blk,
            treatment = trt$treatment,
            treatment_label = trt$treatment_label,
            is_control = trt$is_control,
            sample_id = "S1",
            quadrat_area_m2 = 0.36,
            plant_count = NA_real_,
            leaf_count = NA_real_,
            fresh_weight_g = NA_real_,
            dry_weight_g = NA_real_,
            effective_plant_count = effective_count,
            pods_per_plant = pods_per_plant,
            seeds_per_pod = seeds_per_pod,
            thousand_seed_weight_g = tsw,
            harvest_area_m2 = 5.4,
            harvest_fresh_yield_g = 3800 + 760 * dose_scaled + year_effect * 450 + rnorm(1, 0, 110),
            harvest_moisture_pct = 9,
            stem_dry_g = stem_dry_g,
            pod_shell_dry_g = pod_shell_dry_g,
            seed_dry_g = seed_dry_g,
            stem_n_g_kg = 7.4 - 1.0 * dose_scaled + rnorm(1, 0, 0.35),
            pod_shell_n_g_kg = 5.1 - 0.4 * dose_scaled + rnorm(1, 0, 0.22),
            seed_n_g_kg = 31.5 + 2.2 * dose_scaled + rnorm(1, 0, 0.65),
            stem_p_g_kg = 1.6 + rnorm(1, 0, 0.08),
            pod_shell_p_g_kg = 1.2 + rnorm(1, 0, 0.07),
            seed_p_g_kg = 5.7 + rnorm(1, 0, 0.20),
            stem_k_g_kg = 17.5 + rnorm(1, 0, 0.7),
            pod_shell_k_g_kg = 22.0 + rnorm(1, 0, 0.8),
            seed_k_g_kg = 7.1 + rnorm(1, 0, 0.3),
            fert_n_kg_ha = dose,
            fert_p_kg_ha = 60,
            fert_k_kg_ha = 90,
            stringsAsFactors = FALSE
          )
        }
      }
    }
  }
}

demo <- do.call(rbind, rows)
demo[, setdiff(names(demo), "is_control")] <- lapply(
  demo[, setdiff(names(demo), "is_control"), drop = FALSE],
  function(x) if (is.numeric(x) && any(is.finite(x))) round(x, 3) else x
)

dir.create(dirname(output), recursive = TRUE, showWarnings = FALSE)
utils::write.csv(demo, output, row.names = FALSE, fileEncoding = "UTF-8")
message("Synthetic example written to: ", normalizePath(output, winslash = "/", mustWork = TRUE))
message("The output is for pipeline validation only and is not experimental evidence.")

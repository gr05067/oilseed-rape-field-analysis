#!/usr/bin/env Rscript

options(stringsAsFactors = FALSE)

user_library <- Sys.getenv("R_LIBS_USER")
if (nzchar(user_library) && dir.exists(user_library)) {
  .libPaths(unique(c(normalizePath(user_library, winslash = "/"), .libPaths())))
}

parse_args <- function(args) {
  parsed <- list()
  i <- 1L
  while (i <= length(args)) {
    key <- args[[i]]
    if (!startsWith(key, "--")) {
      stop("Unexpected argument: ", key, call. = FALSE)
    }
    key <- sub("^--", "", key)
    if (key == "help") {
      parsed$help <- TRUE
      i <- i + 1L
      next
    }
    if (i == length(args) || startsWith(args[[i + 1L]], "--")) {
      stop("Missing value for --", key, call. = FALSE)
    }
    parsed[[key]] <- args[[i + 1L]]
    i <- i + 2L
  }
  parsed
}

args <- parse_args(commandArgs(trailingOnly = TRUE))

if (isTRUE(args$help)) {
  cat(
    "Usage:\n",
    "  Rscript analyze_trial.R --input DATA --out OUTPUT_DIR [options]\n\n",
    "Options:\n",
    "  --treatment NAME   Treatment column after standardization (default: treatment)\n",
    "  --block NAME       Block/replicate column (default: block)\n",
    "  --stage NAME       Stage column (default: stage)\n",
    "  --encoding NAME    CSV encoding (default: UTF-8; use GB18030 if needed)\n",
    "  --alpha VALUE      Family-wise alpha for eligible contrasts (default: 0.05)\n"
  )
  quit(status = 0)
}

if (is.null(args$input) || is.null(args$out)) {
  stop("Both --input and --out are required. Use --help for usage.", call. = FALSE)
}

input_file <- args$input
out_dir <- args$out
alpha <- if (is.null(args$alpha)) 0.05 else as.numeric(args$alpha)
csv_encoding <- if (is.null(args$encoding)) "UTF-8" else args$encoding
if (!is.finite(alpha) || alpha <= 0 || alpha >= 1) {
  stop("--alpha must be between 0 and 1.", call. = FALSE)
}
if (!file.exists(input_file)) {
  stop("Input file does not exist: ", input_file, call. = FALSE)
}

required_packages <- c(
  "readxl", "dplyr", "tidyr", "ggplot2", "lme4", "lmerTest",
  "emmeans", "glmmTMB", "DHARMa", "patchwork"
)
missing_packages <- required_packages[
  !vapply(required_packages, requireNamespace, logical(1), quietly = TRUE)
]
if (length(missing_packages) > 0L) {
  stop(
    "Missing R packages: ", paste(missing_packages, collapse = ", "),
    "\nInstall with:\n",
    "Rscript -e \"install.packages(c(",
    paste(sprintf("'%s'", missing_packages), collapse = ", "),
    "), repos='https://cloud.r-project.org')\"",
    call. = FALSE
  )
}

suppressPackageStartupMessages({
  library(readxl)
  library(dplyr)
  library(tidyr)
  library(ggplot2)
  library(lme4)
  library(lmerTest)
  library(emmeans)
  library(glmmTMB)
  library(DHARMa)
  library(patchwork)
})

dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
dirs <- file.path(
  out_dir,
  c("cleaned", "qc", "tables", "figures", "diagnostics", "report", "logs")
)
invisible(vapply(dirs, dir.create, logical(1), recursive = TRUE, showWarnings = FALSE))

canonicalize_unicode_name <- function(x) {
  vapply(as.character(x), function(value) {
    if (grepl("<U\\+[0-9A-Fa-f]{4,6}>", value, perl = TRUE)) {
      return(gsub("<U\\+([0-9A-Fa-f]{4,6})>", "u\\1", value, perl = TRUE))
    }
    if (grepl("[^\\x01-\\x7F]", value, perl = TRUE, useBytes = TRUE)) {
      return(paste(sprintf("u%04X", utf8ToInt(enc2utf8(value))), collapse = ""))
    }
    value
  }, character(1), USE.NAMES = FALSE)
}

normalize_name <- function(x) {
  x <- canonicalize_unicode_name(x)
  x <- trimws(as.character(x))
  valid <- !is.na(x) & validUTF8(x)
  if (any(valid)) Encoding(x[valid]) <- "UTF-8"
  x <- gsub("\\s+", "", x)
  x <- gsub("（|）|：|，|、", "_", x, perl = TRUE)
  x <- gsub("[[:punct:]]+", "_", x, perl = TRUE)
  x <- gsub("_+", "_", x)
  x <- sub("^_+", "", x)
  x <- sub("_+$", "", x)
  tolower(x)
}

aliases <- c(
  "株数" = "plant_count",
  "植株数" = "plant_count",
  "plantcount" = "plant_count",
  "叶片数" = "leaf_count",
  "叶数" = "leaf_count",
  "leafnumber" = "leaf_count",
  "鲜重" = "fresh_weight_g",
  "地上部鲜重" = "fresh_weight_g",
  "freshweight" = "fresh_weight_g",
  "干重" = "dry_weight_g",
  "地上部干重" = "dry_weight_g",
  "dryweight" = "dry_weight_g",
  "样方面积" = "quadrat_area_m2",
  "取样面积" = "quadrat_area_m2",
  "有效株数" = "effective_plant_count",
  "单株角果数" = "pods_per_plant",
  "有效角果数" = "pods_per_plant",
  "每角粒数" = "seeds_per_pod",
  "角粒数" = "seeds_per_pod",
  "千粒重" = "thousand_seed_weight_g",
  "实收面积" = "harvest_area_m2",
  "实收鲜重" = "harvest_fresh_yield_g",
  "收获含水率" = "harvest_moisture_pct",
  "茎秆干重" = "stem_dry_g",
  "角壳干重" = "pod_shell_dry_g",
  "籽粒干重" = "seed_dry_g",
  "茎秆全氮" = "stem_n_g_kg",
  "角壳全氮" = "pod_shell_n_g_kg",
  "籽粒全氮" = "seed_n_g_kg",
  "茎秆全磷" = "stem_p_g_kg",
  "角壳全磷" = "pod_shell_p_g_kg",
  "籽粒全磷" = "seed_p_g_kg",
  "茎秆全钾" = "stem_k_g_kg",
  "角壳全钾" = "pod_shell_k_g_kg",
  "籽粒全钾" = "seed_k_g_kg",
  "施氮量" = "fert_n_kg_ha",
  "施磷量" = "fert_p_kg_ha",
  "施钾量" = "fert_k_kg_ha"
)
alias_keys <- names(aliases)
valid_alias_keys <- validUTF8(alias_keys)
if (any(valid_alias_keys)) Encoding(alias_keys[valid_alias_keys]) <- "UTF-8"
names(aliases) <- tolower(canonicalize_unicode_name(alias_keys))

ext <- tolower(tools::file_ext(input_file))
raw_data <- if (ext %in% c("xlsx", "xls")) {
  as.data.frame(readxl::read_excel(input_file))
} else if (ext == "csv") {
  utils::read.csv(input_file, check.names = FALSE, fileEncoding = csv_encoding)
} else {
  stop("Input must be CSV, XLSX, or XLS.", call. = FALSE)
}

original_names <- names(raw_data)
original_names[1L] <- sub("^\ufeff", "", original_names[1L])
normalized_names <- normalize_name(original_names)
mapped_names <- unname(ifelse(
  normalized_names %in% names(aliases),
  aliases[normalized_names],
  normalized_names
))

if (anyDuplicated(mapped_names)) {
  duplicated_targets <- unique(mapped_names[duplicated(mapped_names)])
  stop(
    "Multiple input columns map to the same standard name: ",
    paste(duplicated_targets, collapse = ", "),
    call. = FALSE
  )
}
names(raw_data) <- mapped_names
input_dictionary <- data.frame(
  standard_name = mapped_names,
  original_name = original_names,
  inferred_type = vapply(raw_data, function(x) class(x)[[1L]], character(1)),
  stringsAsFactors = FALSE
)

resolve_column <- function(value, default) {
  if (is.null(value)) return(default)
  candidate <- normalize_name(value)
  if (candidate %in% names(aliases)) candidate <- unname(aliases[[candidate]])
  candidate
}

treatment_col <- resolve_column(args$treatment, "treatment")
block_col <- resolve_column(args$block, "block")
stage_col <- resolve_column(args$stage, "stage")

if (!treatment_col %in% names(raw_data)) {
  stop("Treatment column not found: ", treatment_col, call. = FALSE)
}
if (!block_col %in% names(raw_data)) {
  stop("Block column not found: ", block_col, call. = FALSE)
}
if (!"plot_id" %in% names(raw_data)) {
  stop("Required plot_id column is missing.", call. = FALSE)
}

if (!stage_col %in% names(raw_data)) {
  raw_data[[stage_col]] <- "single_stage"
  warning("Stage column was absent; a single_stage value was added.", call. = FALSE)
}
if (!"site" %in% names(raw_data)) raw_data$site <- "unspecified_site"
if (!"year" %in% names(raw_data)) raw_data$year <- "unspecified_year"
if (!"sample_id" %in% names(raw_data)) raw_data$sample_id <- "S1"
if (!"quadrat_id" %in% names(raw_data)) raw_data$quadrat_id <- raw_data$sample_id

data <- raw_data
data$row_id <- seq_len(nrow(data))
data$plot_id <- as.character(data$plot_id)
data[[treatment_col]] <- factor(as.character(data[[treatment_col]]))
data[[block_col]] <- factor(as.character(data[[block_col]]))
data[[stage_col]] <- factor(as.character(data[[stage_col]]))
data$site <- as.character(data$site)
data$year <- as.character(data$year)

if (!"treatment_label" %in% names(data)) {
  data$treatment_label <- as.character(data[[treatment_col]])
}

parse_logical <- function(x) {
  tolower(trimws(as.character(x))) %in% c("true", "t", "1", "yes", "y", "是")
}
if (!"is_control" %in% names(data)) {
  data$is_control <- FALSE
  warning(
    "No is_control column supplied. AE and apparent RE will not be calculated.",
    call. = FALSE
  )
} else {
  data$is_control <- parse_logical(data$is_control)
}
for (nutrient in c("n", "p", "k")) {
  control_col <- paste0("is_control_", nutrient)
  if (control_col %in% names(data)) {
    data[[control_col]] <- parse_logical(data[[control_col]])
  }
}

numeric_names <- c(
  "quadrat_area_m2", "plant_count", "leaf_count", "fresh_weight_g",
  "dry_weight_g", "effective_plant_count", "pods_per_plant",
  "seeds_per_pod", "thousand_seed_weight_g", "harvest_area_m2",
  "harvest_fresh_yield_g", "harvest_moisture_pct",
  "stem_dry_g", "pod_shell_dry_g", "seed_dry_g",
  "stem_dry_kg_ha", "pod_shell_dry_kg_ha", "seed_dry_kg_ha",
  "stem_n_g_kg", "pod_shell_n_g_kg", "seed_n_g_kg",
  "stem_p_g_kg", "pod_shell_p_g_kg", "seed_p_g_kg",
  "stem_k_g_kg", "pod_shell_k_g_kg", "seed_k_g_kg",
  "fert_n_kg_ha", "fert_p_kg_ha", "fert_k_kg_ha"
)
for (nm in intersect(numeric_names, names(data))) {
  converted <- suppressWarnings(as.numeric(as.character(data[[nm]])))
  introduced <- is.na(converted) & !is.na(data[[nm]])
  if (any(introduced)) {
    warning(sum(introduced), " non-numeric value(s) coerced to NA in column ", nm)
  }
  data[[nm]] <- converted
}

key_cols <- c("site", "year", stage_col, "plot_id", "sample_id", "quadrat_id")
data$record_key <- do.call(paste, c(data[key_cols], sep = "|"))
duplicate_keys <- duplicated(data$record_key) | duplicated(data$record_key, fromLast = TRUE)

missing_summary <- data.frame(
  variable = names(data),
  n_missing = vapply(data, function(x) sum(is.na(x)), integer(1)),
  pct_missing = vapply(data, function(x) mean(is.na(x)) * 100, numeric(1))
)
missing_summary <- missing_summary[order(-missing_summary$pct_missing, missing_summary$variable), ]
utils::write.csv(
  missing_summary,
  file.path(out_dir, "qc", "missingness.csv"),
  row.names = FALSE,
  fileEncoding = "UTF-8"
)

balance_table <- data %>%
  count(
    .data$site, .data$year, .data[[stage_col]], .data[[block_col]],
    .data[[treatment_col]], name = "n_rows"
  )
utils::write.csv(
  balance_table,
  file.path(out_dir, "qc", "design_balance.csv"),
  row.names = FALSE,
  fileEncoding = "UTF-8"
)

issues <- c()
if (any(duplicate_keys)) {
  issues <- c(issues, paste0(sum(duplicate_keys), " row(s) share a sampling key."))
}
if (!any(data$is_control)) {
  issues <- c(issues, "No row is marked as a control.")
}
if (any(duplicated(paste(data[[treatment_col]], data[[block_col]], stage_col, sep = "|")))) {
  issues <- c(
    issues,
    "The treatment-by-block-by-stage key is duplicated; confirm subsampling versus plot-level rows."
  )
}
if ("quadrat_area_m2" %in% names(data)) {
  bad_area <- is.na(data$quadrat_area_m2) | data$quadrat_area_m2 <= 0
  if (any(bad_area)) issues <- c(issues, paste0(sum(bad_area), " row(s) have invalid quadrat area."))
}
if ("harvest_moisture_pct" %in% names(data)) {
  valid_moist <- is.na(data$harvest_moisture_pct) |
    (data$harvest_moisture_pct >= 0 & data$harvest_moisture_pct <= 100)
  if (any(!valid_moist)) {
    issues <- c(issues, "Harvest moisture values outside 0-100% were found and set to NA.")
    data$harvest_moisture_pct[!valid_moist] <- NA_real_
  }
}
writeLines(issues, file.path(out_dir, "qc", "validation_issues.txt"), useBytes = TRUE)

safe_div <- function(numerator, denominator) {
  out <- rep(NA_real_, length(numerator))
  ok <- is.finite(numerator) & is.finite(denominator) & denominator > 0
  out[ok] <- numerator[ok] / denominator[ok]
  out
}

area <- if ("quadrat_area_m2" %in% names(data)) data$quadrat_area_m2 else rep(NA_real_, nrow(data))
if ("plant_count" %in% names(data)) {
  data$plant_density_m2 <- safe_div(data$plant_count, area)
  data$individual_fresh_g <- safe_div(data$fresh_weight_g, data$plant_count)
  data$individual_dry_g <- safe_div(data$dry_weight_g, data$plant_count)
}
if ("leaf_count" %in% names(data)) {
  data$leaves_per_plant <- safe_div(data$leaf_count, data$plant_count)
  data$leaf_density_m2 <- safe_div(data$leaf_count, area)
}
if ("dry_weight_g" %in% names(data)) {
  data$dry_matter_g_m2 <- safe_div(data$dry_weight_g, area)
}
if (all(c("fresh_weight_g", "dry_weight_g") %in% names(data))) {
  water_ok <- is.finite(data$fresh_weight_g) & data$fresh_weight_g > 0
  data$water_content_pct <- NA_real_
  data$water_content_pct[water_ok] <- 100 * (
    data$fresh_weight_g[water_ok] - data$dry_weight_g[water_ok]
  ) / data$fresh_weight_g[water_ok]
}
if ("effective_plant_count" %in% names(data)) {
  data$effective_plant_density_m2 <- safe_div(data$effective_plant_count, area)
}

if (all(c("effective_plant_count", "pods_per_plant", "seeds_per_pod", "thousand_seed_weight_g") %in%
        names(data))) {
  data$theoretical_seed_yield_g_m2 <- (
    data$effective_plant_count *
      data$pods_per_plant *
      data$seeds_per_pod *
      data$thousand_seed_weight_g / 1000
  )
  data$theoretical_seed_yield_kg_ha <- data$theoretical_seed_yield_g_m2 * 10
}

if (all(c("harvest_fresh_yield_g", "harvest_area_m2") %in% names(data))) {
  moisture_factor <- if ("harvest_moisture_pct" %in% names(data)) {
    1 - data$harvest_moisture_pct / 100
  } else {
    rep(1, nrow(data))
  }
  data$harvest_yield_kg_ha <- safe_div(
    data$harvest_fresh_yield_g * moisture_factor * 10,
    data$harvest_area_m2
  )
}

for (organ in c("stem", "pod_shell", "seed")) {
  mass_g <- paste0(organ, "_dry_g")
  mass_ha <- paste0(organ, "_dry_kg_ha")
  if (!mass_ha %in% names(data) && mass_g %in% names(data)) {
    data[[mass_ha]] <- safe_div(data[[mass_g]], area) * 10
  }
}

for (nutrient in c("n", "p", "k")) {
  accum_cols <- character(0)
  for (organ in c("stem", "pod_shell", "seed")) {
    mass_col <- paste0(organ, "_dry_kg_ha")
    conc_col <- paste0(organ, "_", nutrient, "_g_kg")
    accum_col <- paste0(organ, "_", nutrient, "_kg_ha")
    if (all(c(mass_col, conc_col) %in% names(data))) {
      data[[accum_col]] <- data[[mass_col]] * data[[conc_col]] / 1000
      accum_cols <- c(accum_cols, accum_col)
    }
  }
  total_col <- paste0("total_", nutrient, "_kg_ha")
  if (length(accum_cols) > 0L) {
    data[[total_col]] <- rowSums(data[accum_cols], na.rm = FALSE)
  }
  seed_accum <- paste0("seed_", nutrient, "_kg_ha")
  hi_col <- paste0(nutrient, "_harvest_index")
  if (all(c(seed_accum, total_col) %in% names(data))) {
    data[[hi_col]] <- safe_div(data[[seed_accum]], data[[total_col]])
  }
}

group_cols <- c("site", "year", stage_col, "plot_id", block_col, treatment_col)
summary_numeric <- c(
  "plant_density_m2", "leaves_per_plant", "leaf_density_m2",
  "individual_fresh_g", "individual_dry_g", "dry_matter_g_m2",
  "water_content_pct", "effective_plant_density_m2", "pods_per_plant",
  "seeds_per_pod", "thousand_seed_weight_g", "direct_theoretical_placeholder"
)
derived_candidates <- grep(
  "(_kg_ha|_harvest_index|^theoretical_seed_yield|^harvest_yield_kg_ha)$",
  names(data), value = TRUE
)
summary_numeric <- unique(c(
  intersect(summary_numeric, names(data)),
  derived_candidates
))

plot_data <- data %>%
  group_by(across(all_of(group_cols))) %>%
  summarise(
    treatment_label = dplyr::first(.data$treatment_label),
    is_control = any(.data$is_control, na.rm = TRUE),
    across(
      any_of(c("is_control_n", "is_control_p", "is_control_k")),
      ~any(.x, na.rm = TRUE)
    ),
    n_source_rows = dplyr::n(),
    across(any_of(summary_numeric), ~mean(.x, na.rm = TRUE)),
    .groups = "drop"
  ) %>%
  mutate(across(any_of(summary_numeric), ~ifelse(is.nan(.x), NA_real_, .x)))

utils::write.csv(
  plot_data,
  file.path(out_dir, "cleaned", "plot_stage_data.csv"),
  row.names = FALSE,
  fileEncoding = "UTF-8"
)
utils::write.csv(
  data,
  file.path(out_dir, "cleaned", "cleaned_row_data.csv"),
  row.names = FALSE,
  fileEncoding = "UTF-8"
)

utils::write.csv(
  input_dictionary,
  file.path(out_dir, "cleaned", "data_dictionary.csv"),
  row.names = FALSE,
  fileEncoding = "UTF-8"
)

response_order <- c(
  "plant_density_m2", "leaves_per_plant", "leaf_density_m2",
  "individual_fresh_g", "individual_dry_g", "dry_matter_g_m2",
  "water_content_pct", "effective_plant_density_m2", "pods_per_plant",
  "seeds_per_pod", "thousand_seed_weight_g", "harvest_yield_kg_ha",
  "theoretical_seed_yield_kg_ha", "stem_dry_kg_ha", "pod_shell_dry_kg_ha",
  "seed_dry_kg_ha", "total_n_kg_ha", "total_p_kg_ha", "total_k_kg_ha",
  "n_harvest_index", "p_harvest_index", "k_harvest_index"
)
responses <- intersect(response_order, names(plot_data))

summary_long <- plot_data %>%
  select(all_of(c(group_cols, "treatment_label")), any_of(responses)) %>%
  pivot_longer(cols = any_of(responses), names_to = "response", values_to = "value") %>%
  group_by(.data$site, .data$year, .data[[stage_col]], .data[[treatment_col]],
           .data$treatment_label, .data$response) %>%
  summarise(
    n = sum(is.finite(.data$value)),
    mean = mean(.data$value, na.rm = TRUE),
    sd = sd(.data$value, na.rm = TRUE),
    se = sd / sqrt(n),
    minimum = if (any(is.finite(.data$value))) min(.data$value, na.rm = TRUE) else NA_real_,
    maximum = if (any(is.finite(.data$value))) max(.data$value, na.rm = TRUE) else NA_real_,
    .groups = "drop"
  ) %>%
  mutate(across(c(mean, sd, se, minimum, maximum), ~ifelse(is.nan(.x), NA_real_, .x)))
utils::write.csv(
  summary_long,
  file.path(out_dir, "tables", "treatment_summary.csv"),
  row.names = FALSE,
  fileEncoding = "UTF-8"
)

theme_trial <- function() {
  theme_classic(base_size = 10) +
    theme(
      strip.background = element_blank(),
      legend.position = "top",
      axis.text.x = element_text(angle = 30, hjust = 1)
    )
}

okabe_ito <- c(
  "#0072B2", "#D55E00", "#009E73", "#CC79A7",
  "#E69F00", "#56B4E9", "#F0E442", "#000000"
)

for (resp in responses) {
  plot_df <- plot_data %>%
    filter(is.finite(.data[[resp]]))
  if (nrow(plot_df) < 3L || length(unique(plot_df[[treatment_col]])) < 2L) next

  p <- ggplot(
    plot_df,
    aes(
      x = .data[[treatment_col]],
      y = .data[[resp]],
      color = .data[[treatment_col]]
    )
  ) +
    geom_boxplot(width = 0.55, outlier.shape = NA, alpha = 0.15, color = "grey25") +
    geom_jitter(width = 0.10, height = 0, size = 1.8, alpha = 0.80) +
    scale_color_manual(values = rep(okabe_ito, length.out = length(levels(plot_df[[treatment_col]])))) +
    labs(x = treatment_col, y = resp, color = treatment_col) +
    theme_trial() +
    guides(color = "none")

  if (length(unique(plot_df[[stage_col]])) > 1L) {
    p <- p + facet_wrap(vars(.data[[stage_col]]), scales = "free_y")
  }

  ggsave(
    file.path(out_dir, "figures", paste0("distribution_", resp, ".pdf")),
    p, width = 7, height = 5
  )
  ggsave(
    file.path(out_dir, "figures", paste0("distribution_", resp, ".png")),
    p, width = 7, height = 5, dpi = 300
  )
}

cor_responses <- responses[
  vapply(plot_data[responses], function(x) sum(is.finite(x)) >= 5L, logical(1))
]
if (length(cor_responses) >= 3L) {
  cor_mat <- stats::cor(plot_data[, cor_responses, drop = FALSE], use = "pairwise.complete.obs")
  cor_long <- as.data.frame(as.table(cor_mat))
  names(cor_long) <- c("response_1", "response_2", "correlation")
  cor_long$correlation[is.na(cor_long$correlation)] <- NA_real_
  utils::write.csv(
    cor_long,
    file.path(out_dir, "tables", "exploratory_correlations.csv"),
    row.names = FALSE,
    fileEncoding = "UTF-8"
  )
  p_cor <- ggplot(cor_long, aes(x = .data$response_1, y = .data$response_2, fill = .data$correlation)) +
    geom_tile(color = "white", linewidth = 0.4) +
    scale_fill_gradient2(low = "#0072B2", mid = "white", high = "#D55E00", midpoint = 0) +
    labs(x = NULL, y = NULL, fill = "r") +
    theme_minimal(base_size = 9) +
    theme(axis.text.x = element_text(angle = 45, hjust = 1))
  ggsave(
    file.path(out_dir, "figures", "exploratory_correlation_heatmap.pdf"),
    p_cor, width = 9, height = 7
  )
  ggsave(
    file.path(out_dir, "figures", "exploratory_correlation_heatmap.png"),
    p_cor, width = 9, height = 7, dpi = 300
  )
}

model_rows <- list()
emm_rows <- list()
contrast_rows <- list()
diagnostic_rows <- list()

site_year <- interaction(plot_data$site, plot_data$year, drop = TRUE)
plot_data$site_year <- site_year
multiple_site_years <- nlevels(site_year) > 1L
multiple_stages <- length(unique(plot_data[[stage_col]])) > 1L

for (resp in responses) {
  d <- plot_data
  d$response_value <- d[[resp]]
  d$stage_value <- d[[stage_col]]
  d$treatment_value <- d[[treatment_col]]
  d$block_value <- d[[block_col]]
  d <- d[
    is.finite(d$response_value) &
      !is.na(d$treatment_value) &
      !is.na(d$block_value) &
      !is.na(d$stage_value),
  ]

  if (nrow(d) < 6L || nlevels(droplevels(d$treatment_value)) < 2L ||
      nlevels(droplevels(d$block_value)) < 2L) {
    model_rows[[length(model_rows) + 1L]] <- data.frame(
      response = resp, model_type = "LMM", status = "skipped",
      formula = NA_character_, n_observations = nrow(d),
      n_treatments = nlevels(droplevels(d$treatment_value)),
      n_blocks = nlevels(droplevels(d$block_value)),
      singular = NA, error = "Insufficient structure for a mixed model",
      warnings = NA_character_
    )
    next
  }

  multiple_stages_model <- length(unique(d$stage_value)) > 1L
  repeated_plot <- any(table(d$plot_id) > 1L)
  fixed_part <- if (multiple_stages_model) {
    "response_value ~ treatment_value * stage_value"
  } else {
    "response_value ~ treatment_value"
  }
  random_terms <- c("(1 | block_value)")
  if (repeated_plot) random_terms <- c(random_terms, "(1 | plot_id)")
  if (multiple_site_years) random_terms <- c(random_terms, "(1 | site_year)")
  formula_text <- paste(fixed_part, "+", paste(random_terms, collapse = " + "))

  model_warnings <- character()
  fit <- tryCatch(
    withCallingHandlers(
      lmerTest::lmer(stats::as.formula(formula_text), data = d, REML = TRUE),
      warning = function(w) {
        model_warnings <<- c(model_warnings, conditionMessage(w))
        invokeRestart("muffleWarning")
      }
    ),
    error = function(e) e
  )

  if (inherits(fit, "error")) {
    model_rows[[length(model_rows) + 1L]] <- data.frame(
      response = resp, model_type = "LMM", status = "failed",
      formula = formula_text, n_observations = nrow(d),
      n_treatments = nlevels(droplevels(d$treatment_value)),
      n_blocks = nlevels(droplevels(d$block_value)),
      singular = NA, error = conditionMessage(fit), warnings = paste(model_warnings, collapse = " | ")
    )
    next
  }

  fit_status <- if (length(model_warnings) > 0L) "fitted_with_warning" else "fitted"
  model_rows[[length(model_rows) + 1L]] <- data.frame(
    response = resp, model_type = "LMM", status = fit_status,
    formula = formula_text, n_observations = nrow(d),
    n_treatments = nlevels(droplevels(d$treatment_value)),
    n_blocks = nlevels(droplevels(d$block_value)),
    singular = isSingular(fit), error = NA_character_,
    warnings = paste(model_warnings, collapse = " | ")
  )

  anova_result <- tryCatch(
    suppressWarnings(as.data.frame(anova(fit, type = 3, ddf = "Satterthwaite"))),
    error = function(e) NULL
  )
  if (!is.null(anova_result)) {
    anova_result$term <- rownames(anova_result)
    rownames(anova_result) <- NULL
    anova_result$response <- resp
    utils::write.csv(
      anova_result,
      file.path(out_dir, "tables", paste0("anova_", resp, ".csv")),
      row.names = FALSE,
      fileEncoding = "UTF-8"
    )
  }

  emm_spec <- if (multiple_stages_model) {
    stats::as.formula("~ treatment_value | stage_value")
  } else {
    stats::as.formula("~ treatment_value")
  }
  emm <- tryCatch(
    suppressWarnings(emmeans::emmeans(fit, emm_spec)),
    error = function(e) e
  )
  if (!inherits(emm, "error")) {
    emm_df <- as.data.frame(summary(emm, infer = c(TRUE, TRUE)))
    emm_df$response <- resp
    emm_rows[[length(emm_rows) + 1L]] <- emm_df

    con <- tryCatch(
      suppressWarnings(emmeans::contrast(emm, method = "pairwise", adjust = "tukey")),
      error = function(e) e
    )
    if (!inherits(con, "error")) {
      con_df <- as.data.frame(summary(con, infer = c(TRUE, TRUE)))
      con_df$response <- resp
      contrast_rows[[length(contrast_rows) + 1L]] <- con_df
    }

    if (multiple_stages_model) {
      p_emm <- ggplot(
        emm_df,
        aes(x = treatment_value, y = emmean, color = treatment_value)
      ) +
        geom_point(size = 2.2, position = position_dodge(width = 0.25)) +
        geom_errorbar(
          aes(ymin = lower.CL, ymax = upper.CL),
          width = 0.15, position = position_dodge(width = 0.25)
        ) +
        facet_wrap(vars(stage_value), scales = "free_y") +
        scale_color_manual(values = rep(okabe_ito, length.out = length(unique(emm_df$treatment_value)))) +
        labs(x = treatment_col, y = paste0("Estimated marginal mean: ", resp), color = NULL) +
        theme_trial() +
        guides(color = "none")
    } else {
      p_emm <- ggplot(
        emm_df,
        aes(x = treatment_value, y = emmean, color = treatment_value)
      ) +
        geom_point(size = 2.2) +
        geom_errorbar(aes(ymin = lower.CL, ymax = upper.CL), width = 0.15) +
        scale_color_manual(values = rep(okabe_ito, length.out = length(unique(emm_df$treatment_value)))) +
        labs(x = treatment_col, y = paste0("Estimated marginal mean: ", resp), color = NULL) +
        theme_trial() +
        guides(color = "none")
    }
    ggsave(
      file.path(out_dir, "figures", paste0("emm_", resp, ".pdf")),
      p_emm, width = 7, height = 5
    )
    ggsave(
      file.path(out_dir, "figures", paste0("emm_", resp, ".png")),
      p_emm, width = 7, height = 5, dpi = 300
    )
  }

  diag_file <- file.path(out_dir, "diagnostics", paste0("diagnostics_", resp, ".png"))
  grDevices::png(diag_file, width = 1200, height = 900, res = 140)
  old_par <- graphics::par(no.readonly = TRUE)
  graphics::par(mfrow = c(2, 2))
  try(graphics::plot(fit), silent = TRUE)
  graphics::par(old_par)
  grDevices::dev.off()

  dharma_status <- "not_run"
  dharma_error <- NA_character_
  dharma_test <- tryCatch(
    {
      sim <- DHARMa::simulateResiduals(fit, plot = FALSE, n = 250)
      capture.output(test <- DHARMa::testResiduals(sim))
      grDevices::png(
        file.path(out_dir, "diagnostics", paste0("dharma_", resp, ".png")),
        width = 1200, height = 900, res = 140
      )
      graphics::plot(sim)
      grDevices::dev.off()
      test
    },
    error = function(e) e
  )
  if (inherits(dharma_test, "error")) {
    dharma_status <- "failed"
    dharma_error <- conditionMessage(dharma_test)
  } else {
    dharma_status <- "completed"
  }
  diagnostic_rows[[length(diagnostic_rows) + 1L]] <- data.frame(
    response = resp,
    model_type = "LMM",
    dharma = dharma_status,
    error = dharma_error
  )
}

count_responses <- intersect(c("plant_count", "leaf_count", "effective_plant_count"), names(data))
for (resp in count_responses) {
  d <- data
  d$count_value <- d[[resp]]
  d$stage_value <- d[[stage_col]]
  d$treatment_value <- d[[treatment_col]]
  d$block_value <- d[[block_col]]
  d$area_value <- if ("quadrat_area_m2" %in% names(d)) d$quadrat_area_m2 else 1
  d <- d[
    is.finite(d$count_value) & d$count_value >= 0 &
      abs(d$count_value - round(d$count_value)) < 1e-8 &
      is.finite(d$area_value) & d$area_value > 0 &
      !is.na(d$treatment_value) & !is.na(d$block_value),
  ]

  if (nrow(d) < 6L || nlevels(droplevels(d$treatment_value)) < 2L ||
      nlevels(droplevels(d$block_value)) < 2L) next

  d$count_value <- as.integer(round(d$count_value))
  d$log_area <- log(d$area_value)
  stage_multiple <- length(unique(d$stage_value)) > 1L
  fixed_text <- if (stage_multiple) {
    "count_value ~ treatment_value * stage_value + offset(log_area)"
  } else {
    "count_value ~ treatment_value + offset(log_area)"
  }
  formula_text <- paste(fixed_text, "+ (1 | block_value)")

  capture_glmm <- function(family) {
    model_warnings <- character()
    fit <- tryCatch(
      withCallingHandlers(
        glmmTMB::glmmTMB(
          stats::as.formula(formula_text),
          family = family,
          data = d
        ),
        warning = function(w) {
          model_warnings <<- c(model_warnings, conditionMessage(w))
          invokeRestart("muffleWarning")
        }
      ),
      error = function(e) e
    )
    list(fit = fit, warnings = model_warnings)
  }

  nb_result <- capture_glmm(glmmTMB::nbinom2)
  fit_count <- nb_result$fit
  count_warnings <- nb_result$warnings
  family_name <- "negative_binomial"
  bad_nb <- inherits(fit_count, "error") ||
    any(grepl("convergence", count_warnings, ignore.case = TRUE)) ||
    (!inherits(fit_count, "error") && !isTRUE(fit_count$fit$convergence == 0))

  if (bad_nb) {
    poisson_result <- capture_glmm(stats::poisson)
    fit_count <- poisson_result$fit
    count_warnings <- c(count_warnings, poisson_result$warnings)
    family_name <- "poisson_fallback"
  }
  if (inherits(fit_count, "error")) {
    fit_count <- tryCatch(
      glmmTMB::glmmTMB(
        stats::as.formula(formula_text),
        family = stats::poisson,
        data = d
      ),
      error = function(e) e
    )
  }

  count_response <- paste0("raw_count_", resp)
  if (inherits(fit_count, "error")) {
    model_rows[[length(model_rows) + 1L]] <- data.frame(
      response = count_response, model_type = "GLMM", status = "failed",
      formula = formula_text, n_observations = nrow(d),
      n_treatments = nlevels(droplevels(d$treatment_value)),
      n_blocks = nlevels(droplevels(d$block_value)),
      singular = NA, error = conditionMessage(fit_count),
      warnings = paste(count_warnings, collapse = " | ")
    )
    next
  }

  count_status <- if (length(count_warnings) > 0L) "fitted_with_warning" else "fitted"
  model_rows[[length(model_rows) + 1L]] <- data.frame(
    response = count_response, model_type = family_name, status = count_status,
    formula = formula_text, n_observations = nrow(d),
    n_treatments = nlevels(droplevels(d$treatment_value)),
    n_blocks = nlevels(droplevels(d$block_value)),
    singular = NA, error = NA_character_,
    warnings = paste(count_warnings, collapse = " | ")
  )

  coeff <- summary(fit_count)$coefficients$cond
  coeff_df <- as.data.frame(coeff)
  coeff_df$term <- rownames(coeff_df)
  rownames(coeff_df) <- NULL
  coeff_df$response <- count_response
  utils::write.csv(
    coeff_df,
    file.path(out_dir, "tables", paste0("glmm_coefficients_", resp, ".csv")),
    row.names = FALSE,
    fileEncoding = "UTF-8"
  )

  emm <- tryCatch(
    emmeans::emmeans(
      fit_count,
      if (stage_multiple) ~ treatment_value | stage_value else ~ treatment_value,
      component = "cond",
      type = "response"
    ),
    error = function(e) e
  )
  if (!inherits(emm, "error")) {
    emm_df <- as.data.frame(summary(emm, infer = c(TRUE, TRUE)))
    emm_df$response <- count_response
    emm_rows[[length(emm_rows) + 1L]] <- emm_df
    con <- tryCatch(
      emmeans::contrast(emm, method = "pairwise", adjust = "tukey"),
      error = function(e) e
    )
    if (!inherits(con, "error")) {
      con_df <- as.data.frame(summary(con, infer = c(TRUE, TRUE)))
      con_df$response <- count_response
      contrast_rows[[length(contrast_rows) + 1L]] <- con_df
    }
  }

  diag_status <- "not_run"
  diag_error <- NA_character_
  count_diag <- tryCatch(
    {
      sim <- DHARMa::simulateResiduals(fit_count, plot = FALSE, n = 250)
      grDevices::png(
        file.path(out_dir, "diagnostics", paste0("dharma_", resp, "_count.png")),
        width = 1200, height = 900, res = 140
      )
      graphics::plot(sim)
      grDevices::dev.off()
      TRUE
    },
    error = function(e) e
  )
  if (inherits(count_diag, "error")) {
    diag_status <- "failed"
    diag_error <- conditionMessage(count_diag)
  } else {
    diag_status <- "completed"
  }
  diagnostic_rows[[length(diagnostic_rows) + 1L]] <- data.frame(
    response = count_response,
    model_type = family_name,
    dharma = diag_status,
    error = diag_error
  )
}

bind_rows_or_empty <- function(x) {
  if (length(x) == 0L) return(data.frame())
  dplyr::bind_rows(x)
}

model_table <- bind_rows_or_empty(model_rows)
emm_table <- bind_rows_or_empty(emm_rows)
contrast_table <- bind_rows_or_empty(contrast_rows)
diagnostic_table <- bind_rows_or_empty(diagnostic_rows)

utils::write.csv(
  model_table, file.path(out_dir, "tables", "model_inventory.csv"),
  row.names = FALSE, fileEncoding = "UTF-8"
)
utils::write.csv(
  emm_table, file.path(out_dir, "tables", "estimated_marginal_means.csv"),
  row.names = FALSE, fileEncoding = "UTF-8"
)
utils::write.csv(
  contrast_table, file.path(out_dir, "tables", "pairwise_contrasts.csv"),
  row.names = FALSE, fileEncoding = "UTF-8"
)
utils::write.csv(
  diagnostic_table, file.path(out_dir, "diagnostics", "diagnostics_summary.csv"),
  row.names = FALSE, fileEncoding = "UTF-8"
)

make_conclusions <- function(contrasts) {
  if (nrow(contrasts) == 0L) {
    return(data.frame(
      response = character(0), stage = character(0), contrast = character(0),
      estimate = numeric(0), ci_low = numeric(0), ci_high = numeric(0),
      p_value = numeric(0), evidence = character(0), conclusion = character(0)
    ))
  }

  p_col <- intersect(c("p.value", "p_value"), names(contrasts))[1L]
  stage_col_name <- intersect(c("stage_value", stage_col), names(contrasts))[1L]

  if (is.na(p_col) || !any(c("estimate", "ratio") %in% names(contrasts))) {
    return(data.frame())
  }

  p <- contrasts[[p_col]]
  estimate_value <- if ("estimate" %in% names(contrasts)) {
    contrasts$estimate
  } else {
    rep(NA_real_, nrow(contrasts))
  }
  estimate_scale <- rep("difference", nrow(contrasts))
  if ("ratio" %in% names(contrasts)) {
    use_ratio <- !is.finite(estimate_value) & is.finite(contrasts$ratio)
    estimate_value[use_ratio] <- contrasts$ratio[use_ratio]
    estimate_scale[use_ratio] <- "ratio"
  }

  first_non_missing <- function(columns) {
    out <- rep(NA_real_, nrow(contrasts))
    for (column in columns) {
      if (!column %in% names(contrasts)) next
      fill <- !is.finite(out) & is.finite(contrasts[[column]])
      out[fill] <- contrasts[[column]][fill]
    }
    out
  }
  ci_low <- first_non_missing(c("asymp.LCL", "lower.CL", "lower_cl"))
  ci_high <- first_non_missing(c("asymp.UCL", "upper.CL", "upper_cl"))
  evidence <- ifelse(
    is.finite(p) & p < alpha,
    "supported_contrast",
    "no_detectable_difference"
  )
  estimate_label <- ifelse(
    estimate_scale == "ratio",
    "response ratio = ",
    "difference = "
  )
  conclusion <- ifelse(
    is.finite(p) & p < alpha,
    paste0(
      "Adjusted contrast is statistically detectable; ",
      estimate_label,
      signif(estimate_value, 4),
      "."
    ),
    paste0(
      "No statistically detectable difference after the specified adjustment; ",
      "this does not establish equivalence."
    )
  )

  data.frame(
    response = contrasts$response,
    stage = if (!is.na(stage_col_name)) contrasts[[stage_col_name]] else "all",
    contrast = contrasts$contrast,
    estimate = estimate_value,
    estimate_scale = estimate_scale,
    ci_low = ci_low,
    ci_high = ci_high,
    p_value = p,
    evidence = evidence,
    conclusion = conclusion,
    stringsAsFactors = FALSE
  )
}

conclusions_table <- make_conclusions(contrast_table)
utils::write.csv(
  conclusions_table,
  file.path(out_dir, "report", "conclusions.csv"),
  row.names = FALSE,
  fileEncoding = "UTF-8"
)

derived_nue <- data.frame()
if (all(c(stage_col, treatment_col) %in% names(plot_data))) {
  group_nue <- c("site", "year", stage_col)
  nutrient_rows <- list()
  for (nutrient in c("n", "p", "k")) {
    yield_col <- "harvest_yield_kg_ha"
    uptake_col <- paste0("total_", nutrient, "_kg_ha")
    fert_col <- paste0("fert_", nutrient, "_kg_ha")
    if (!all(c(yield_col, uptake_col, fert_col) %in% names(plot_data))) next
    metric_data <- plot_data[is.finite(plot_data[[yield_col]]), , drop = FALSE]
    if (nrow(metric_data) == 0L) next

    control_col <- paste0("is_control_", nutrient)
    control_flag <- if (control_col %in% names(metric_data)) {
      metric_data[[control_col]]
    } else if ("is_control" %in% names(metric_data)) {
      metric_data$is_control & is.finite(metric_data[[fert_col]]) &
        metric_data[[fert_col]] == 0
    } else {
      rep(FALSE, nrow(metric_data))
    }

    ctrl <- metric_data[control_flag, , drop = FALSE] %>%
      group_by(across(all_of(group_nue))) %>%
      summarise(
        control_yield = mean(.data[[yield_col]], na.rm = TRUE),
        control_uptake = mean(.data[[uptake_col]], na.rm = TRUE),
        control_available = TRUE,
        .groups = "drop"
      )

    treated <- metric_data[
      is.finite(metric_data[[fert_col]]) & metric_data[[fert_col]] > 0,
      ,
      drop = FALSE
    ] %>%
      left_join(ctrl, by = group_nue)
    if (nrow(treated) == 0L) next

    treated$nutrient <- toupper(nutrient)
    treated$fertilizer_rate_kg_ha <- treated[[fert_col]]
    treated$pfp <- safe_div(treated[[yield_col]], treated[[fert_col]])
    treated$ae <- safe_div(
      treated[[yield_col]] - treated$control_yield,
      treated[[fert_col]]
    )
    treated$re_pct <- safe_div(
      100 * (treated[[uptake_col]] - treated$control_uptake),
      treated[[fert_col]]
    )
    uptake_gain <- treated[[uptake_col]] - treated$control_uptake
    treated$pe <- safe_div(treated[[yield_col]] - treated$control_yield, uptake_gain)
    treated$internal_efficiency <- safe_div(
      treated[[yield_col]],
      treated[[uptake_col]]
    )
    treated$control_available <- !is.na(treated$control_available)

    nutrient_rows[[length(nutrient_rows) + 1L]] <- treated %>%
      select(
        all_of(c(
          "site", "year", stage_col, "plot_id", block_col,
          treatment_col, "treatment_label", "nutrient",
          "fertilizer_rate_kg_ha", "control_available",
          "pfp", "ae", "re_pct", "pe", "internal_efficiency"
        ))
      )
  }
  if (length(nutrient_rows) > 0L) {
    derived_nue <- bind_rows_or_empty(nutrient_rows)
    utils::write.csv(
      derived_nue,
      file.path(out_dir, "tables", "descriptive_fertilizer_efficiency.csv"),
      row.names = FALSE,
      fileEncoding = "UTF-8"
    )
  }
}

utils::sessionInfo()
sink(file.path(out_dir, "logs", "session_info.txt"))
utils::sessionInfo()
sink()

model_counts <- if (nrow(model_table) == 0L) {
  "No model could be fitted."
} else {
  paste0(
    sum(startsWith(model_table$status, "fitted"), na.rm = TRUE), " fitted (",
    sum(model_table$status == "fitted_with_warning", na.rm = TRUE), " with warnings); ",
    sum(model_table$status == "failed", na.rm = TRUE), " failed; ",
    sum(model_table$status == "skipped", na.rm = TRUE), " skipped."
  )
}
significant_contrasts <- if (nrow(conclusions_table) == 0L) {
  0L
} else {
  sum(conclusions_table$evidence == "supported_contrast", na.rm = TRUE)
}

if (nrow(conclusions_table) > 0L && nrow(model_table) > 0L) {
  quality <- model_table %>%
    select("response", "status", "singular", "warnings")
  conclusions_table <- conclusions_table %>%
    left_join(quality, by = "response")
}
utils::write.csv(
  conclusions_table,
  file.path(out_dir, "report", "conclusions.csv"),
  row.names = FALSE,
  fileEncoding = "UTF-8"
)

top_conclusions <- if (nrow(conclusions_table) == 0L) {
  conclusions_table
} else {
  conclusions_table %>%
    filter(.data$evidence == "supported_contrast") %>%
    arrange(.data$p_value) %>%
    slice_head(n = 12)
}

format_conclusion_line <- function(row) {
  interval <- if (is.finite(row$ci_low) && is.finite(row$ci_high)) {
    paste0(", 95% CI ", signif(row$ci_low, 4), " to ", signif(row$ci_high, 4))
  } else {
    ""
  }
  caution <- if (
    (!is.na(row$singular) && isTRUE(row$singular)) ||
      identical(row$status, "fitted_with_warning")
  ) {
    " [model caution]"
  } else {
    ""
  }
  paste0(
    "- `", row$response, "`，", row$contrast,
    "：", signif(row$estimate, 4), " (", row$estimate_scale, ")",
    interval, "；调整后 P = ", signif(row$p_value, 4), caution, "。"
  )
}
top_conclusion_lines <- if (nrow(top_conclusions) == 0L) {
  "- 没有可报告的显著处理对比；这不等于处理等效。"
} else {
  vapply(seq_len(nrow(top_conclusions)), function(i) {
    format_conclusion_line(top_conclusions[i, , drop = FALSE])
  }, character(1))
}

report_lines <- c(
  "# 油菜田间试验分析报告",
  "",
  "本报告由 `oilseed-rape-field-analysis` 技能自动生成。",
  "",
  "## 数据与设计",
  "",
  paste0("- 输入文件：`", normalizePath(input_file, winslash = "/", mustWork = TRUE), "`"),
  paste0("- 行数：", nrow(data), "；小区-时期分析记录数：", nrow(plot_data)),
  paste0("- 处理列：`", treatment_col, "`；区组列：`", block_col, "`；时期列：`", stage_col, "`"),
  paste0("- QC 问题数：", length(issues), "。详见 `qc/validation_issues.txt`。"),
  "",
  "## 模型",
  "",
  paste0("- 模型状态：", model_counts),
  paste0("- 调整后显著对比数（alpha = ", alpha, "）：", significant_contrasts),
  "- 模型参数、ANOVA、估计边际均值和成对比较分别见 `tables/`。",
  "- 残差诊断图见 `diagnostics/`；模型失败或奇异时，不得据其输出作强结论。",
  "",
  "## 主要统计结论",
  "",
  top_conclusion_lines,
  "",
  "## 证据边界",
  "",
  "- 处理推断基于小区层级；样方和单株被视作子样本。",
  "- 未标记有效对照时，AE 和表观 RE 不计算；缺素处理不足时，P、K 效率也不能解释为完整肥料利用率。",
  "- 成熟期茎秆、角壳和籽粒的养分积累不等同于包含落叶的全季最大吸收量。",
  "- 统计不显著不能证明处理等效；相关、PCA 或热图属于探索性证据。",
  "- 单点单年试验不能直接外推为区域施肥推荐。",
  "",
  "## 关键资料",
  "",
  "- Diepenbrock (2000), https://doi.org/10.1016/S0378-4290(00)00082-4",
  "- Dobermann (2005), https://www.fertilizer.org/wp-content/uploads/2023/01/2005_ag_frankfurt_dobermann.pdf",
  "- Bates et al. (2015), https://doi.org/10.18637/jss.v067.i01",
  "- `emmeans` official documentation, https://cran.r-project.org/package=emmeans",
  "- NY/T 2419-2013, NY/T 2420-2013, NY/T 2421-2013, and NY/T 2911-2025",
  "",
  "## 输出清单",
  "",
  "- `cleaned/`：清洗后的逐行数据、小区-时期数据和变量字典。",
  "- `qc/`：缺失、设计平衡和验证问题。",
  "- `tables/`：描述统计、ANOVA、模型清单、EMM、成对比较、NUE 指标。",
  "- `figures/`：分布图、EMM 图和探索性相关热图。",
  "- `diagnostics/`：残差诊断和 DHARMa 结果。",
  "- `report/conclusions.csv`：逐项证据与限制。"
)

writeLines(
  report_lines,
  file.path(out_dir, "report", "analysis_report.md"),
  useBytes = TRUE
)

message("Analysis complete: ", normalizePath(out_dir, winslash = "/", mustWork = TRUE))

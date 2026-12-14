#!/usr/bin/env Rscript

packages <- c(
  "readxl", "dplyr", "tidyr", "ggplot2", "lme4", "lmerTest",
  "emmeans", "glmmTMB", "DHARMa", "patchwork"
)

user_library <- Sys.getenv("R_LIBS_USER")
dir.create(user_library, recursive = TRUE, showWarnings = FALSE)
.libPaths(c(user_library, .libPaths()))

missing_before <- packages[
  !vapply(packages, requireNamespace, logical(1), quietly = TRUE)
]
if (length(missing_before) > 0L) {
  install.packages(
    missing_before,
    lib = user_library,
    repos = "https://cloud.r-project.org",
    dependencies = NA
  )
}

missing_after <- packages[
  !vapply(packages, requireNamespace, logical(1), quietly = TRUE)
]
if (length(missing_after) > 0L) {
  stop(
    "Packages still unavailable: ",
    paste(missing_after, collapse = ", "),
    call. = FALSE
  )
}

cat("All analysis packages are available in:", user_library, "\n")

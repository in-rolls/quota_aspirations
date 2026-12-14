#!/usr/bin/env Rscript
# Run the full pure-R quota_aspirations pipeline.

suppressPackageStartupMessages(library(cli))

stages <- c(
  "scripts/01_replicate.R",
  "scripts/02_robustness.R",
  "scripts/03_mechanisms.R",
  "scripts/04_sensitivity.R"
)

for (s in stages) {
  cli_rule(s)
  status <- system2("Rscript", c("--vanilla", s))
  if (!identical(status, 0L)) stop("Stage failed: ", s, call. = FALSE)
}
cli_alert_success("All quota_aspirations stages completed.")

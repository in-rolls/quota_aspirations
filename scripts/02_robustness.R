#!/usr/bin/env Rscript
# Wild cluster bootstrap, multiplicity adjustments, and leave-one-GP-out sensitivity.

suppressPackageStartupMessages({
  library(cli)
  library(dplyr)
  library(ggplot2)
})

source("R/aspirations.R")

main <- function() {
  cli_h1("02_robustness: wild cluster bootstrap, multiplicity, and LOO")
  teen <- load_teen_data()

  rows <- lapply(seq_along(HEADLINE_OUTCOMES), function(i) {
    y <- HEADLINE_OUTCOMES[i]
    fit <- fit_beaman(teen, y)
    b <- unname(coef(fit)["Twice:Female"])
    p_raw <- unname(pvalue(fit)["Twice:Female"])
    p_wild <- wild_boot_pvalue(teen, y, draws = 999L, seed = 42L + i)
    tibble(
      Table = if_else(y %in% ASPIRATION_OUTCOMES, 2L, 3L),
      Outcome = y,
      Coefficient = b,
      `p (raw)` = p_raw,
      `p (wild)` = p_wild,
      N = nobs(fit),
      GPs = n_distinct(teen$AA0_2b[!is.na(teen[[y]])])
    )
  })
  summary_tbl <- bind_rows(rows) |>
    mutate(
      `p (Bonferroni)` = p.adjust(.data$`p (raw)`, method = "bonferroni"),
      `p (BH)` = p.adjust(.data$`p (raw)`, method = "BH")
    ) |>
    relocate(N, GPs, .after = last_col()) |>
    mutate(across(where(is.double), ~ round(.x, 4)))
  write_md_table(summary_tbl, "tabs/inference_summary.md", "Inference Summary Dashboard")

  gps <- sort(unique(teen$AA0_2b))
  loo <- bind_rows(lapply(gps, function(g) {
    sub <- teen |> filter(.data$AA0_2b != g)
    fit <- fit_beaman(sub, "no_housewife")
    tibble(
      dropped_gp = g,
      estimate = unname(coef(fit)["Twice:Female"]),
      p_value = unname(pvalue(fit)["Twice:Female"])
    )
  }))
  loo_summary <- tibble(
    outcome = "no_housewife",
    n_gps = nrow(loo),
    min_coef = round(min(loo$estimate), 4),
    max_coef = round(max(loo$estimate), 4),
    share_p_lt_05 = round(mean(loo$p_value < 0.05), 3)
  )
  write_md_table(loo_summary, "tabs/sensitivity_loo.md", "Leave-One-GP-Out Sensitivity (no_housewife)")

  p_loo <- ggplot(loo, aes(x = .data$estimate)) +
    geom_histogram(bins = 25, fill = "#08519C", color = "white", alpha = 0.85) +
    geom_vline(xintercept = summary_tbl$Coefficient[summary_tbl$Outcome == "no_housewife"],
               linetype = "dashed", color = "grey20") +
    labs(
      title = "Leave-one-GP-out distribution: no_housewife (Twice x Female)",
      x = "Estimated interaction coefficient",
      y = "Number of GPs"
    ) +
    theme_paper()
  save_evidence(p_loo, "figs/loo_sensitivity", width = 6.5, height = 3.8)
  cli_alert_success("Wrote tabs/inference_summary.md, tabs/sensitivity_loo.md, and figs/loo_sensitivity.pdf/.png")
}

if (sys.nframe() == 0L) main()

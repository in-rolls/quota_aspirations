#!/usr/bin/env Rscript
# Pure R replication of Tables 2 and 3 from Beaman et al. (2012, Science).

suppressPackageStartupMessages({
  library(cli)
  library(dplyr)
  library(ggplot2)
})

source("R/aspirations.R")

main <- function() {
  cli_h1("01_replicate: Beaman et al. (2012) Tables 2 and 3")
  teen <- load_teen_data()
  cli_inform("Loaded {nrow(teen)} adolescents across {n_distinct(teen$AA0_2b)} GPs.")

  nr <- teen |> filter(.data$never_res == 1L)
  t2_base <- bind_rows(lapply(ASPIRATION_OUTCOMES, function(y) {
    tibble(
      Outcome = y,
      Boys = mean(nr[[y]][nr$boy == 1L], na.rm = TRUE),
      Girls = mean(nr[[y]][nr$girl == 1L], na.rm = TRUE),
      Gap = Girls - Boys
    )
  })) |> mutate(across(where(is.numeric), ~ round(.x, 3)))
  write_md_table(t2_base, "tabs/table2_baselines.md", "Table 2: Never-Reserved Baselines")

  fmt_est <- function(b, s) {
    p <- 2 * pnorm(-abs(b / s))
    st <- if_else(p < 0.05, "*", "")
    sprintf("%+.3f (%.3f)%s", b, s, st)
  }

  t2_raw <- bind_rows(lapply(ASPIRATION_OUTCOMES, function(y) {
    extract_gap_components(fit_beaman(teen, y), y)
  }))
  t2_disp <- t2_raw |>
    transmute(
      Outcome = .data$outcome,
      Cycles = .data$cycles,
      Boys = fmt_est(.data$boys, .data$boys_se),
      Girls = fmt_est(.data$girls, .data$girls_se),
      `Gap diff` = fmt_est(.data$diff, .data$diff_se)
    )
  write_md_table(t2_disp, "tabs/table2_coefficients.md", "Table 2: Adolescent Aspirations - Treatment Effects")

  t3_raw <- bind_rows(lapply(EDU_OUTCOMES, function(y) {
    extract_gap_components(fit_beaman(teen, y), y)
  }))
  t3_disp <- t3_raw |>
    transmute(
      Outcome = .data$outcome,
      Cycles = .data$cycles,
      Boys = fmt_est(.data$boys, .data$boys_se),
      Girls = fmt_est(.data$girls, .data$girls_se),
      `Gap diff` = fmt_est(.data$diff, .data$diff_se)
    )
  write_md_table(t3_disp, "tabs/table3_education.md", "Table 3: Adolescent Education - Treatment Effects")

  plot_df <- t2_raw |>
    filter(.data$cycles == "Twice") |>
    mutate(
      lower = .data$diff - 1.96 * .data$diff_se,
      upper = .data$diff + 1.96 * .data$diff_se,
      outcome = factor(.data$outcome, levels = rev(ASPIRATION_OUTCOMES))
    )
  p <- ggplot(plot_df, aes(x = .data$diff, y = .data$outcome)) +
    geom_vline(xintercept = 0, color = "grey60", linewidth = 0.3) +
    geom_pointrange(aes(xmin = .data$lower, xmax = .data$upper), shape = 16, size = 0.4, color = "#08519C") +
    labs(
      title = "Twice-reserved x Female interaction (Table 2)",
      x = "Differential effect on girls vs. boys (95% CI, GP-clustered)",
      y = NULL
    ) +
    theme_paper()
  save_evidence(p, "figs/gender_gap_by_treatment", width = 6.5, height = 3.8)
  cli_alert_success("Wrote Table 2/3 outputs and figs/gender_gap_by_treatment.pdf/.png")
}

if (sys.nframe() == 0L) main()

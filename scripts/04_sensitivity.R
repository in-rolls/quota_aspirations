#!/usr/bin/env Rscript
# Sensitivity analyses for Beaman et al. (2012): ceiling-bound index items,
# adult age placebo (35+ vs. under 35), unused E_1-E_10 items, and time use.

suppressPackageStartupMessages({
  library(cli)
  library(dplyr)
  library(tibble)
})

source("R/aspirations.R")

run_ceiling_analysis <- function(teen, draws = 999L) {
  combos <- list(
    "All four (replication)" = ASPIRATION_OUTCOMES,
    "Ceiling only" = c("no_housewife", "marry_after18"),
    "Non-ceiling only" = c("wish_graduate", "wish_pradhan")
  )
  rows <- lapply(seq_along(combos), function(i) {
    label <- names(combos)[i]
    cols <- combos[[i]]
    sub <- teen |>
      filter(if_all(all_of(cols), ~ !is.na(.x))) |>
      make_index(cols)
    fit <- fit_beaman(sub, "idx")
    b <- unname(coef(fit)["Twice:Female"])
    se <- unname(se(fit)["Twice:Female"])
    p_cl <- unname(pvalue(fit)["Twice:Female"])
    p_wb <- wild_boot_pvalue(sub, "idx", draws = draws, seed = 100L + i)
    tibble(
      `Index specification` = label,
      N = as.character(nrow(sub)),
      `Twice:Female (SE)` = sprintf("%+.3f (%.3f)", b, se),
      `p (cluster)` = sprintf("%.3f", p_cl),
      `p (wild)` = sprintf("%.3f", p_wb)
    )
  })
  write_md_table(bind_rows(rows), "tabs/sensitivity_ceiling.md", "Ceiling Effects Analysis")
}

run_age_placebo <- function(adult) {
  groups <- list(
    "Women 35+" = adult |> filter(.data$Female == 1L, .data$age >= 35),
    "Women under 35" = adult |> filter(.data$Female == 1L, .data$age < 35)
  )
  rows <- list()
  for (label in names(groups)) {
    sub <- groups[[label]]
    for (e in names(E_SIGNS)) {
      y <- paste0(e, "_agree")
      d <- sub |> filter(!is.na(.data[[y]]))
      if (nrow(d) < 200L) next
      m <- fit_simple(d, y)
      star <- if (pvalue(m)["twice_res"] < 0.05) "*" else ""
      rows[[length(rows) + 1L]] <- tibble(
        `Age group` = label,
        Item = e,
        Description = unname(E_LABELS[[e]]),
        `Once (SE)` = sprintf("%+.3f (%.3f)", coef(m)["once_res"], se(m)["once_res"]),
        `Twice (SE)` = sprintf("%+.3f (%.3f)%s", coef(m)["twice_res"], se(m)["twice_res"], star)
      )
    }
  }
  write_md_table(bind_rows(rows), "tabs/sensitivity_age_placebo.md", "Age Placebo (E Items by Age Group)")
}

run_e_items <- function(teen) {
  rows <- lapply(names(E_SIGNS), function(e) {
    y <- paste0(e, "_agree")
    m <- fit_beaman(teen, y)
    b <- unname(coef(m)["Twice:Female"])
    s <- unname(se(m)["Twice:Female"])
    p <- unname(pvalue(m)["Twice:Female"])
    sign_lbl <- if (E_SIGNS[[e]] > 0L) "+" else if (E_SIGNS[[e]] < 0L) "-" else "P"
    star <- if (p < 0.05) "*" else ""
    tibble(
      Item = e,
      Description = unname(E_LABELS[[e]]),
      Direction = sign_lbl,
      `Twice:Female (SE)` = sprintf("%+.3f (%.3f)%s", b, s, star),
      `p-value` = sprintf("%.3f", p)
    )
  })
  write_md_table(bind_rows(rows), "tabs/sensitivity_e_items.md", "Unused E Items (Teen Gender Attitudes)")
}

run_time_use <- function(teen) {
  activities <- c(
    C1_1 = "Went to school yest",
    C1_3 = "Helped to cook",
    C1_7 = "Cleaned home",
    C1_8 = "Cleaned clothes",
    C1_9 = "Cared for kids/elderly",
    C1_10 = "Gathered fuel/firewood"
  )
  nr <- teen |> filter(.data$never_res == 1L)
  rows <- lapply(names(activities), function(q) {
    if (!(q %in% names(teen))) return(NULL)
    teen_q <- teen |> mutate(y_act = as.numeric(coalesce(as.numeric(.data[[q]]) == 1, FALSE)))
    nr_q <- nr |> mutate(y_act = as.numeric(coalesce(as.numeric(.data[[q]]) == 1, FALSE)))
    m <- fit_beaman(teen_q, "y_act")
    b <- unname(coef(m)["Twice:Female"])
    s <- unname(se(m)["Twice:Female"])
    p <- unname(pvalue(m)["Twice:Female"])
    star <- if (p < 0.05) "*" else ""
    tibble(
      Activity = unname(activities[[q]]),
      `Boys (NR)` = sprintf("%.3f", mean(nr_q$y_act[nr_q$boy == 1L], na.rm = TRUE)),
      `Girls (NR)` = sprintf("%.3f", mean(nr_q$y_act[nr_q$girl == 1L], na.rm = TRUE)),
      `Twice:Female (SE)` = sprintf("%+.3f (%.3f)%s", b, s, star),
      `p-value` = sprintf("%.3f", p)
    )
  })
  write_md_table(bind_rows(rows), "tabs/sensitivity_time_use.md", "Time Use (Chores Yesterday)")
}

main <- function() {
  cli_h1("04_sensitivity: ceiling index, age placebo, unused E items, time use")
  teen <- load_teen_data()
  adult <- load_adult_data()
  run_ceiling_analysis(teen)
  run_age_placebo(adult)
  run_e_items(teen)
  run_time_use(teen)
  cli_alert_success("Wrote tabs/sensitivity_ceiling.md, age_placebo, e_items, and time_use tables")
}

if (sys.nframe() == 0L) main()

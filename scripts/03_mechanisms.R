#!/usr/bin/env Rscript
# Behavioral mechanism tests for Beaman et al. (2012): pradhan contact,
# name recognition, Gram Sabha participation, and political engagement.

suppressPackageStartupMessages({
  library(cli)
  library(dplyr)
  library(tibble)
})

source("R/aspirations.R")

summarize_women_outcomes <- function(women, outcomes) {
  rows <- lapply(names(outcomes), function(v) {
    m <- fit_simple(women, v)
    base <- mean(women[[v]][women$never_res == 1L], na.rm = TRUE)
    tibble(
      Outcome = unname(outcomes[[v]]),
      `Baseline (NR)` = sprintf("%.3f", base),
      `Once (coef, p)` = sprintf("%+.3f (p=%.2f)", coef(m)["once_res"], pvalue(m)["once_res"]),
      `Twice (coef, p)` = sprintf("%+.3f (p=%.2f)", coef(m)["twice_res"], pvalue(m)["twice_res"])
    )
  })
  bind_rows(rows)
}

main <- function() {
  cli_h1("03_mechanisms: adult political engagement and role-model traces")
  adult <- load_adult_data()
  women <- adult |> filter(.data$Female == 1L)

  cells <- c(never_res = "Never", once_res = "Once", twice_res = "Twice")
  contact_tbl <- bind_rows(lapply(names(cells), function(col) {
    sub <- adult |> filter(.data[[col]] == 1L)
    tibble(
      `Treatment Cell` = unname(cells[[col]]),
      Men = sprintf("%.3f", mean(sub$approached[sub$Male == 1L], na.rm = TRUE)),
      Women = sprintf("%.3f", mean(sub$approached[sub$Female == 1L], na.rm = TRUE))
    )
  }))
  write_md_table(contact_tbl, "tabs/mechanisms_pradhan_contact.md", "Pradhan Contact by Treatment Cell")

  recog_tbl <- summarize_women_outcomes(women, c(
    knows_pradhan = "Knows curr pradhan",
    knows_prev_pradhan = "Knows prev pradhan",
    knows_mla = "Knows MLA"
  ))
  write_md_table(recog_tbl, "tabs/mechanisms_recognition.md", "Pradhan Recognition (Women Only)")

  gs_tbl <- summarize_women_outcomes(women, c(
    heard_gs = "Heard of GS",
    any_gs_activity = "Any activity marked",
    spoke_gs = "Spoke at last meeting"
  ))
  write_md_table(gs_tbl, "tabs/mechanisms_gram_sabha.md", "Gram Sabha and Gram Sansad Participation (Women Only)")

  pol_tbl <- summarize_women_outcomes(women, c(
    voted_gp = "Voted in last GP",
    reads_paper = "Reads newspaper"
  ))
  write_md_table(pol_tbl, "tabs/mechanisms_political.md", "Political Engagement (Women Only)")

  summary_outcomes <- c(
    approached = "Approached pradhan",
    knows_pradhan = "Knows pradhan name",
    spoke_gs = "Spoke at last meeting"
  )
  summary_tbl <- bind_rows(lapply(names(summary_outcomes), function(v) {
    m <- fit_simple(women, v)
    base <- mean(women[[v]][women$never_res == 1L], na.rm = TRUE)
    twice <- mean(women[[v]][women$twice_res == 1L], na.rm = TRUE)
    b <- unname(coef(m)["twice_res"])
    p <- unname(pvalue(m)["twice_res"])
    tibble(
      Outcome = unname(summary_outcomes[[v]]),
      `Never-reserved` = sprintf("%.1f%%", 100 * base),
      `Twice-reserved` = sprintf("%.1f%%", 100 * twice),
      Coefficient = sprintf("%+.3f", b),
      `p-value` = sprintf("%.2f", p),
      Sig = if_else(p < 0.05, "*", "")
    )
  }))
  write_md_table(summary_tbl, "tabs/mechanisms_summary.md", "Mechanism Evidence Summary")
  cli_alert_success("Wrote tabs/mechanisms_*.md")
}

if (sys.nframe() == 0L) main()

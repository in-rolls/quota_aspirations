library(testthat)

root <- normalizePath(file.path("..", ".."), winslash = "/", mustWork = TRUE)
source(file.path(root, "R", "aspirations.R"))

test_that("Unadjusted estimates agree with the seven reference contrasts", {
  teen <- load_teen_data(resolve_data_dir(file.path(root, "data")))
  expected <- c(
    no_housewife = 0.0888,
    marry_after18 = 0.0888,
    wish_graduate = 0.0175,
    wish_pradhan = -0.0137,
    attends_school = 0.0234,
    can_read_write = 0.0617,
    grade_completed = 0.6789
  )
  for (nm in names(expected)) {
    fit <- fit_beaman(teen, nm)
    got <- unname(coef(fit)["Twice:Female"])
    expect_equal(got, expected[[nm]], tolerance = 0.002, info = nm)
  }
})

test_that("expected outputs exist and are non-empty", {
  for (f in c(
    "tabs/table2_baselines.md",
    "tabs/table2_coefficients.md",
    "tabs/table3_education.md",
    "tabs/inference_summary.md",
    "tabs/sensitivity_loo.md",
    "figs/gender_gap_by_treatment.pdf",
    "figs/gender_gap_by_treatment.png",
    "figs/loo_sensitivity.pdf",
    "figs/loo_sensitivity.png"
  )) {
    p <- file.path(root, f)
    expect_true(file.exists(p), info = f)
    expect_gt(file.info(p)$size, 0)
  }
})

test_that("reported samples and adjustments use each model before rounding", {
  teen <- load_teen_data(resolve_data_dir(file.path(root, "data")))
  expect_equal(nrow(teen), 3642L)
  expect_equal(n_distinct(teen$AA0_2b), 162L)
  expect_false(anyNA(teen[c("Once", "Twice", "Female", "AA0_2b")]))
  models <- lapply(HEADLINE_OUTCOMES, function(y) fit_beaman(teen, y))
  raw <- vapply(models, function(m) pvalue(m)["Twice:Female"], numeric(1))
  lines <- readLines(file.path(root, "tabs", "inference_summary.md"))
  rows <- grep("^\\|", lines, value = TRUE)[-(1:2)]
  cells <- do.call(rbind, strsplit(rows, "|", fixed = TRUE))
  expect_equal(trimws(cells[, 3]), HEADLINE_OUTCOMES)
  expect_equal(as.numeric(cells[, 7]), round(p.adjust(raw, "bonferroni"), 4))
  expect_equal(as.numeric(cells[, 8]), round(p.adjust(raw, "BH"), 4))
  expect_equal(as.numeric(cells[, 9]), c(3642, 3642, 3471, 3575, 2062, 3642, 3642))
})

test_that("pre-primary categories count as zero completed grades", {
  teen <- load_teen_data(resolve_data_dir(file.path(root, "data")))
  zero <- teen$A1_7 %in% c(15, 16)
  expect_equal(sum(zero), 239L)
  expect_true(all(teen$grade_completed[zero] == 0))
})

test_that("meeting indicators retain numeric checkboxes and routed speakers", {
  adult <- load_adult_data(resolve_data_dir(file.path(root, "data")))
  expect_equal(sum(adult$any_gs_activity), 2675)
  expect_equal(sum(adult$spoke_gs, na.rm = TRUE), 950)
  expect_equal(sum(!is.na(adult$spoke_gs)), 2702)
})

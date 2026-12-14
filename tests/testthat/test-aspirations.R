library(testthat)

root <- normalizePath(file.path("..", ".."), winslash = "/", mustWork = TRUE)
source(file.path(root, "R", "aspirations.R"))

test_that("R replication reproduces Beaman et al. Table 2 and Table 3 headline coefficients", {
  teen <- load_teen_data(resolve_data_dir(file.path(root, "data")))
  expected <- c(
    no_housewife = 0.0888,
    marry_after18 = 0.0888,
    wish_graduate = 0.0175,
    wish_pradhan = -0.0137,
    attends_school = 0.0234,
    can_read_write = 0.0617,
    grade_completed = 0.1531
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

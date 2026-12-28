# Shared data loading, outcome construction, estimation, and theme helpers for quota_aspirations.

suppressPackageStartupMessages({
  library(dplyr)
  library(fixest)
  library(ggplot2)
  library(haven)
  library(knitr)
  library(stringr)
  library(tibble)
})

HOUSEWIFE_STRINGS <- c(
  "House Wife", "Housewife", "House Hold Work", "Household Work",
  "What In-Laws Want", "What In Laws Want", "What Husband Wants",
  "What Husband & In-Laws Want", "What Parents Want",
  "Parents Know", "Parent'S Know"
)

ASPIRATION_OUTCOMES <- c("no_housewife", "wish_graduate", "marry_after18", "wish_pradhan")
EDU_OUTCOMES <- c("attends_school", "can_read_write", "grade_completed")
HEADLINE_OUTCOMES <- c(ASPIRATION_OUTCOMES, EDU_OUTCOMES)

E_SIGNS <- c(
  E_1 = 1L, E_2 = -1L, E_3 = -1L, E_4 = 1L, E_5 = -1L,
  E_6 = -1L, E_7 = 0L, E_8 = 0L, E_9 = 0L, E_10 = 0L
)

E_LABELS <- c(
  E_1 = "Hitting wife never OK",
  E_2 = "Stricter to daughter than son",
  E_3 = "Better to be man than woman",
  E_4 = "Woman president good idea",
  E_5 = "Wife shouldn't contradict husband",
  E_6 = "Preschool child suffers if mom works",
  E_7 = "Rescue women first",
  E_8 = "Cherish/protect women",
  E_9 = "Women superior moral sense",
  E_10 = "Men sacrifice for women"
)

binary_top2 <- function(x) {
  v <- as.numeric(x)
  case_when(v %in% c(1, 2) ~ 1, v %in% c(4, 5) ~ 0, TRUE ~ NA_real_)
}

add_e_agree <- function(df) {
  for (e in names(E_SIGNS)) {
    if (e %in% names(df)) df[[paste0(e, "_agree")]] <- binary_top2(df[[e]])
  }
  df
}

resolve_data_dir <- function(base_dir = "data") {
  sentinel <- "powerful_women_in_india_teenager_survey.dta"
  if (file.exists(file.path(base_dir, sentinel))) {
    return(base_dir)
  }
  beaman <- file.path(base_dir, "beaman")
  if (file.exists(file.path(beaman, sentinel))) {
    return(beaman)
  }
  stop("Cannot find Beaman et al. .dta files under ", base_dir, call. = FALSE)
}

load_teen_data <- function(data_dir = resolve_data_dir()) {
  teen <- read_dta(file.path(data_dir, "powerful_women_in_india_teenager_survey.dta"))
  trt <- read_dta(file.path(data_dir, "powerful_women_in_india_pradhan_seats_reserved_for_women.dta"))
  roster <- read_dta(file.path(data_dir, "powerful_women_in_india_household_roster.dta"))

  trt <- trt |>
    transmute(
      AA0_2b = as.numeric(.data$AA0_2b),
      res_now = coalesce(as.numeric(.data$res_woman) == 1, FALSE),
      res_prev = coalesce(as.numeric(.data$prev_res_woman) == 1, FALSE),
      twice_res = as.integer(.data$res_now & .data$res_prev),
      ever_res = as.integer(.data$res_now | .data$res_prev),
      once_res = as.integer(.data$ever_res == 1L & .data$twice_res == 0L)
    ) |>
    select(AA0_2b, twice_res, once_res)

  roster_keep <- intersect(
    c("serialid", "membercode", "A1_2", "A1_4_year", "A1_5", "A1_6", "A1_7", "A1_8"),
    names(roster)
  )
  roster_sub <- roster |>
    select(all_of(roster_keep)) |>
    mutate(serialid = as.character(.data$serialid), membercode = as.numeric(.data$membercode))

  teen <- teen |>
    mutate(
      hhserialid = as.character(.data$hhserialid),
      hhmembercode = as.numeric(.data$hhmembercode),
      AA0_2b = as.numeric(.data$AA0_2b)
    ) |>
    left_join(roster_sub, by = c("hhserialid" = "serialid", "hhmembercode" = "membercode"), na_matches = "never") |>
    filter(.data$A1_4_year >= 11, .data$A1_4_year <= 15) |>
    left_join(trt, by = "AA0_2b") |>
    mutate(
      girl = as.integer(.data$A1_2 == 2),
      boy = as.integer(.data$A1_2 == 1),
      never_res = as.integer(.data$twice_res == 0L & .data$once_res == 0L),
      Female = .data$girl,
      Once = .data$once_res,
      Twice = .data$twice_res
    ) |>
    filter(!is.na(.data$twice_res), .data$girl == 1L | .data$boy == 1L)

  occ <- str_trim(as.character(teen$B1_3))
  age_m <- as.numeric(teen$B1_2)
  age_m[age_m %in% c(99, 999)] <- NA_real_

  grade <- if ("A1_7" %in% names(teen)) as.numeric(teen$A1_7) else NA_real_
  # The companion pradhan survey labels A1_7 codes 15 and 16 as less than
  # one completed class and never attended. The roster lacks value labels.
  grade[grade %in% c(15, 16)] <- 0
  grade[grade %in% c(99, 999)] <- NA_real_

  teen |>
    mutate(
      no_housewife = as.numeric(!(occ %in% HOUSEWIFE_STRINGS)),
      marry_after18 = if_else(is.na(age_m), NA_real_, as.numeric(age_m >= 19)),
      wish_graduate = if_else(is.na(.data$B1_1), NA_real_, as.numeric(as.numeric(.data$B1_1) == 13)),
      wish_pradhan = case_when(
        as.numeric(.data$B1_4) == 1 ~ 1,
        as.numeric(.data$B1_4) == 2 ~ 0,
        TRUE ~ NA_real_
      ),
      attends_school = if ("A1_8" %in% names(teen)) {
        if_else(is.na(.data$A1_8), NA_real_, as.numeric(as.numeric(.data$A1_8) == 1))
      } else {
        NA_real_
      },
      can_read_write = if ("A1_5" %in% names(teen)) {
        if_else(is.na(.data$A1_5), NA_real_, as.numeric(as.numeric(.data$A1_5) == 3))
      } else {
        NA_real_
      },
      grade_completed = grade
    ) |>
    add_e_agree()
}

load_adult_data <- function(data_dir = resolve_data_dir()) {
  adult <- read_dta(file.path(data_dir, "powerful_women_in_india_adult_survey.dta"))
  trt <- read_dta(file.path(data_dir, "powerful_women_in_india_pradhan_seats_reserved_for_women.dta"))
  roster <- read_dta(file.path(data_dir, "powerful_women_in_india_household_roster.dta"))

  trt <- trt |>
    transmute(
      AA0_2b = as.numeric(.data$AA0_2b),
      res_now = coalesce(as.numeric(.data$res_woman) == 1, FALSE),
      res_prev = coalesce(as.numeric(.data$prev_res_woman) == 1, FALSE),
      twice_res = as.integer(.data$res_now & .data$res_prev),
      ever_res = as.integer(.data$res_now | .data$res_prev),
      once_res = as.integer(.data$ever_res == 1L & .data$twice_res == 0L)
    ) |>
    select(AA0_2b, twice_res, once_res)

  roster_age <- roster |>
    transmute(
      serialid = as.character(.data$serialid),
      membercode = as.numeric(.data$membercode),
      age = as.numeric(.data$A1_4_year)
    )

  recode_12 <- function(x) {
    v <- as.numeric(x)
    case_when(v == 1 ~ 1, v == 2 ~ 0, TRUE ~ NA_real_)
  }
  recode_knows <- function(x) {
    v <- as.numeric(x)
    case_when(v == 1 ~ 1, v %in% c(2, 999) ~ 0, TRUE ~ NA_real_)
  }

  attend_cols <- paste0("D3_11_", 1:6)
  adult <- adult |>
    mutate(
      serialid = as.character(.data$serialid),
      AA0_2b = as.numeric(.data$AA0_2b),
      AA0_5 = as.numeric(.data$AA0_5)
    ) |>
    left_join(trt, by = "AA0_2b") |>
    left_join(roster_age, by = c("serialid" = "serialid", "AA0_5" = "membercode"), na_matches = "never") |>
    mutate(
      never_res = as.integer(.data$twice_res == 0L & .data$once_res == 0L),
      Male = as.integer(as.numeric(.data$gendercode) == 1),
      Female = as.integer(as.numeric(.data$gendercode) == 2),
      approached = recode_12(.data$D1_7),
      easy_meet = recode_12(.data$D1_9),
      knows_pradhan = recode_knows(.data$D1_1a_rem),
      knows_prev_pradhan = recode_knows(.data$D1_1b_rem),
      knows_mla = recode_knows(.data$D1_1c_rem),
      heard_gs = recode_12(.data$D3_1),
      # The follow-up is skipped for speakers identified by the routing check.
      spoke_gs = case_when(
        .data$D3_11_chk == 1 ~ 1,
        .data$D3_11_chk == 2 ~ recode_12(.data$D3_12),
        TRUE ~ NA_real_
      ),
      voted_gp = recode_12(.data$D1_3),
      reads_paper = recode_12(.data$D1_2)
    )

  # D3_11_5 is text. Mixing it with labeled numeric columns in a matrix
  # pads the numeric values with spaces and loses affirmative responses.
  marks <- lapply(adult[attend_cols], function(v) v %in% 1)
  adult$any_gs_activity <- as.numeric(Reduce(`|`, marks))
  add_e_agree(adult)
}

fit_simple <- function(df, outcome, regressors = c("once_res", "twice_res"), cluster_var = "AA0_2b") {
  sub <- df |> filter(!is.na(.data[[outcome]]))
  fml <- as.formula(paste0(outcome, " ~ ", paste(regressors, collapse = " + ")))
  feols(
    fml,
    data = sub,
    vcov = as.formula(paste0("~", cluster_var)),
    ssc = ssc(adj = TRUE, cluster.adj = TRUE)
  )
}

make_index <- function(df, cols) {
  nr <- df |> filter(.data$never_res == 1L)
  z_mat <- lapply(cols, function(col) {
    mu <- mean(nr[[col]], na.rm = TRUE)
    sd_v <- sd(nr[[col]], na.rm = TRUE)
    if (!is.na(sd_v) && sd_v > 0) (df[[col]] - mu) / sd_v else rep(NA_real_, nrow(df))
  })
  df$idx <- rowMeans(do.call(cbind, z_mat), na.rm = TRUE)
  df
}

fit_beaman <- function(df, outcome, cluster_var = "AA0_2b") {
  sub <- df |> filter(!is.na(.data[[outcome]]))
  fml <- as.formula(paste0(outcome, " ~ Once + Twice + Female + Once:Female + Twice:Female"))
  feols(
    fml,
    data = sub,
    vcov = as.formula(paste0("~", cluster_var)),
    ssc = ssc(adj = TRUE, cluster.adj = TRUE)
  )
}

extract_gap_components <- function(fit, outcome) {
  b <- coef(fit)
  v <- vcov(fit)
  rows <- lapply(c("Once", "Twice"), function(tr) {
    int_nm <- paste0(tr, ":Female")
    b_boys <- unname(b[tr])
    se_boys <- sqrt(v[tr, tr])
    b_diff <- unname(b[int_nm])
    se_diff <- sqrt(v[int_nm, int_nm])
    b_girls <- b_boys + b_diff
    se_girls <- sqrt(v[tr, tr] + v[int_nm, int_nm] + 2 * v[tr, int_nm])
    p_diff <- unname(pvalue(fit)[int_nm])
    tibble(
      outcome = outcome,
      cycles = tr,
      boys = b_boys, boys_se = se_boys,
      girls = b_girls, girls_se = se_girls,
      diff = b_diff, diff_se = se_diff,
      diff_p = p_diff,
      n = as.integer(fit$nobs)
    )
  })
  bind_rows(rows)
}

wild_boot_pvalue <- function(df, outcome, draws = 999L, seed = 42L) {
  sub <- df |> filter(!is.na(.data[[outcome]]))
  fml <- as.formula(paste0(outcome, " ~ Once + Twice + Female + Once:Female + Twice:Female"))
  m <- lm(fml, data = sub)
  set.seed(seed)
  dqrng::dqset.seed(seed)
  bt <- fwildclusterboot::boottest(
    m,
    param = "Twice:Female",
    clustid = "AA0_2b",
    B = draws,
    type = "rademacher",
    impose_null = TRUE,
    conf_int = FALSE,
    engine = "R",
    nthreads = 1L
  )
  unname(bt$p_val)
}

write_md_table <- function(df, path, title = NULL) {
  dir.create(dirname(path), showWarnings = FALSE, recursive = TRUE)
  md <- as.character(kable(df, format = "pipe"))
  lines <- if (!is.null(title)) c(paste("##", title), "", md, "") else c(md, "")
  writeLines(lines, path)
}

theme_paper <- function() {
  ggplot2::theme_minimal(base_size = 11, base_family = "sans") +
    ggplot2::theme(
      panel.grid.minor = ggplot2::element_blank(),
      panel.grid.major.y = ggplot2::element_blank(),
      strip.text = ggplot2::element_text(face = "bold"),
      plot.caption = ggplot2::element_text(hjust = 0),
      plot.title.position = "plot"
    )
}

save_evidence <- function(plot, stem, width = 7, height = 4.5, dpi = 180) {
  dir.create(dirname(stem), showWarnings = FALSE, recursive = TRUE)
  ggsave(paste0(stem, ".pdf"), plot, width = width, height = height)
  ggsave(paste0(stem, ".png"), plot, width = width, height = height, dpi = dpi)
}

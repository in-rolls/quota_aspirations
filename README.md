# Women Leaders and Adolescent Aspirations

Partial R replication and robustness analysis of:

> Beaman, L., Duflo, E., Pande, R., & Topalova, P. (2012).
> "Female Leadership Raises Aspirations and Educational Attainment for Girls:
> A Policy Experiment in India." *Science*, 335(6068), 582-586.
> [doi:10.1126/science.1212382](https://doi.org/10.1126/science.1212382)

## Overview

This repository compares selected outcomes from Tables 2 and 3 of Beaman et al. (2012). The paper adjusts for village characteristics. Here each adolescent gets equal weight and the regressions include only sex, reservation history and their interactions. The paper examines whether exposure to female political leaders affects adolescent girls' aspirations in rural India, exploiting random assignment of village council seats to women.

## Comparison-group means

The table compares published and reproduced means in never-reserved villages. Differences vary by outcome; several exceed rounding tolerance.

| Outcome | Boys (paper) | Boys (reproduced) | Girls (paper) | Girls (reproduced) |
|---------|--------------|-------------------|---------------|---------------------|
| no_housewife | 0.998 | 0.998 | 0.600 | 0.585 |
| wish_graduate | 0.296 | 0.290 | 0.195 | 0.190 |
| marry_after18 | 0.980 | 0.980 | 0.660 | 0.662 |
| wish_pradhan | 0.499 | 0.504 | 0.485 | 0.487 |

## Estimates and uncertainty

The [generated estimates and p-values](tabs/inference_summary.md) compare the girls-minus-boys gap in twice-reserved village councils (GPs) with the gap in never-reserved councils. A positive coefficient means the gap shifts toward girls. For example, the grade contrast combines a 0.312 grade increase for girls and a 0.366 grade decrease for boys relative to their respective comparison means.

Two of seven contrasts have GP-clustered p-values below 0.05. Only grade completed remains below 0.05 with the wild cluster bootstrap. Neither passes the seven-test Bonferroni or Benjamini-Hochberg (BH) adjustment. Both adjustments use the unrounded GP-clustered p-values for these seven interactions. They cover neither the ancillary analyses nor the paper's index tests.

The bootstrap imposes the null with Rademacher weights, 999 draws and seeds 43–49 in table order. The occupation result is close enough to 0.05 for simulation noise to matter. [Leaving one GP out](tabs/sensitivity_loo.md) measures influence on that estimate. The overlapping samples give no independent replications.

## Data

**Sources:**
- [Harvard Dataverse (J-PAL)](https://dataverse.harvard.edu/dataset.xhtml?persistentId=doi:10.7910/DVN/O3UKFO)
- [Stanford Redivis](https://stanford.redivis.com/datasets/q707-5rwxymgw0/tables)

Place these four files in `data/` or `data/beaman/`. Of 3,680 adolescents, 3,642 match the roster by household and member. All matched adolescents are 11–15 years old and have a matched GP.

| File | Rows | Description |
|------|------|-------------|
| `powerful_women_in_india_teenager_survey.dta` | 3,680 | Adolescent aspirations |
| `powerful_women_in_india_pradhan_seats_reserved_for_women.dta` | 165 | Treatment assignment |
| `powerful_women_in_india_household_roster.dta` | 37,263 | Demographics |
| `powerful_women_in_india_adult_survey.dta` | 13,508 | Adult attitudes |

**Treatment cells:**
- Twice-reserved: 20 GPs (both cycles)
- Once-reserved: 70 GPs (one cycle)
- Never-reserved: 72 GPs (control)

## Methods

### Measurement and sample limits

- The roster lacks value labels for highest education achieved. We use the matching `A1_7` labels in the companion pradhan survey. Codes 15 (did not complete class 1) and 16 (never attended) both mean zero grades completed. The earlier coding retained 15 as a grade and dropped 16. This change moves the gap estimate from 0.153 to 0.679 grades. The paper reports 0.681. In never-reserved GPs, the revised means are 5.528 for boys and 5.388 for girls, versus 5.538 and 5.409 in the paper.
- We use current attendance (`A1_8`). The paper describes ever attending in the text and labels Table 3 as attendance. Current attendance covers 2,062 adolescents in 99 GPs (43 never, 42 once and 14 twice reserved). All 63 remaining GPs lack `A1_8`. Some respondents still report a school type in `A1_9`. Treating every blank as absence would therefore be questionable.
- The [local four-item index](tabs/sensitivity_ceiling.md) includes the wish to be pradhan. The paper's normalized average instead includes a high-education job aspiration.
- [Meeting activity](tabs/mechanisms_gram_sabha.md) counts any mark in `D3_11_1` through `D3_11_6` among all women, including observation. Speaking covers women with an identified answer at their last Gram Sabha or Gram Sansad meeting. We use the routing check `D3_11_chk` for speakers who skip `D3_12`, then the follow-up for the rest. The check sometimes disagrees with the speaking checkbox. Comparisons among attendees can reflect who attends.

### Sensitivity Analysis

| Analysis | Purpose |
|----------|---------|
| Leave-one-out | Influence of individual GPs |
| Ceiling effects | Boys near 100% on some outcomes |
| Age placebo | Compare women 35 and older with younger women |
| Unused survey items | E_1 to E_10 gender attitudes |
| Time use | School attendance, domestic chores |

## Running the Code

```bash
make analysis  # runs scripts/01_replicate.R through scripts/04_sensitivity.R
make check  # runs the full pipeline, lintr, and testthat checks
```

## Output Files

| File | Description |
|------|-------------|
| `tabs/inference_summary.md` | Combined p-values across corrections |
| `tabs/table2_baselines.md` | Aspiration baselines |
| `tabs/table2_coefficients.md` | Aspiration treatment effects |
| `tabs/table3_education.md` | Education treatment effects |

Historical tables named `robustness_*`, `table3_baselines.md` and `table3_time_use.md` are outside the current build and can contain earlier definitions and estimates.

## Codebook

Variable definitions and data-loading helpers live in [R/aspirations.R](R/aspirations.R).

**Key variables:**

| Variable | Source | Coding |
|----------|--------|--------|
| `no_housewife` | `B1_3` | 0 for housework and listed family-directed answers, 1 otherwise (see `HOUSEWIFE_STRINGS`) |
| `wish_graduate` | `B1_1` | 1 for graduate or above (13), 0 otherwise, including unknown (999) |
| `marry_after18` | `B1_2` | 1 for 19 or higher, excluding 99 and 999. Unlabeled 777 counts as 1 under this rule |
| `wish_pradhan` | `B1_4` | 1 for yes, 0 for no, other codes omitted |
| `twice_res` | Treatment | 1 if reserved both cycles |

## License

MIT

<!-- adjacent:start -->

## 🔗 Adjacent Repositories

- [in-rolls/quota_corruption](https://github.com/in-rolls/quota_corruption) — Women’s seat reservations and corruption in rural India: published bribery evidence and SEPRI survey analysis.
- [in-rolls/quota_sanitation](https://github.com/in-rolls/quota_sanitation) — Replication and analysis of gender quotas, sanitation preferences and toilet provision in India
- [in-rolls/quota_spending](https://github.com/in-rolls/quota_spending) — Effects of Randomly Assigned Reservations for Women Leaders in Indian Local Government on Allocation and Development Outcomes
- [in-rolls/quota_marriage](https://github.com/in-rolls/quota_marriage) — Gender quotas and marriage outcomes in Rajasthan and Uttar Pradesh
- [in-rolls/quota_governance](https://github.com/in-rolls/quota_governance) — Women's political reservations and local governance in India

_Powered by [Adjacent](https://github.com/gojiplus/adjacent)_

<!-- adjacent:end -->

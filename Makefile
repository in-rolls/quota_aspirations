.PHONY: analysis lint test check

analysis:
	Rscript --vanilla scripts/99_run_all.R

lint:
	Rscript --vanilla -e 'l <- unlist(lapply(c("R", "scripts", "tests/testthat"), lintr::lint_dir), recursive = FALSE); print(l); stopifnot(length(l) == 0L)'

test:
	Rscript --vanilla -e 'testthat::test_dir("tests/testthat", stop_on_failure = TRUE)'

check: analysis lint test

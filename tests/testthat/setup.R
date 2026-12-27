# The tests don't use the internet.
withr::local_options(docly.cran = FALSE, .local_envir = teardown_env())

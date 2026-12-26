# Contributing to Docly for R

Thank you for helping. Questions, bug reports and changes are all welcome.

## Report a problem

Open an [issue](https://github.com/damurka/docly-r/issues) with:

- what you ran, what you expected, and what happened
- the output of `docly::docly_version()` and `sessionInfo()`
- a small package or file that shows the problem, if you can

The R functions are in this repository. The program that makes the pages has [a repository of its own](https://github.com/damurka/docly-js/issues), but you can report either here.

## Suggest a change

For a typo or a small fix, open a pull request. For anything larger, open an issue first, so we can agree on it before you spend time.

## Work on the code

1. Fork the repository and clone your fork.
2. Install what the package needs, and the Docly program:

   ```r
   devtools::install_dev_deps()
   devtools::load_all()
   install_docly()
   ```

3. Make a branch and your change. Add a test in `tests/testthat`.
4. Run the checks:

   ```r
   devtools::document()
   devtools::test()
   devtools::check()
   ```

5. If users will notice the change, add a line at the top of `NEWS.md`.
6. Open a pull request that says what changed and why.

## Good to know

- Help pages are made from the `#'` comments with roxygen2. Edit those, not the files in `man/`.
- Tests that need the Docly program are skipped when it isn't installed.
- Examples and tests don't use the internet.

By taking part, you agree to the [code of conduct](CODE_OF_CONDUCT.md). Your changes are published under the package's MIT license.

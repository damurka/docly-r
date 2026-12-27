## New submission

This package runs the 'Docly' command line program, as declared in SystemRequirements.

* Nothing is downloaded when the package is installed, loaded, checked or tested. Only `install_docly()` downloads the program, when the user calls it, over https, and compares its checksum.
* The program is kept in `tools::R_user_dir("docly", "cache")`. A new version replaces the old one, and the help page says how to delete it.
* Examples and tests that need the program run only where it is installed.
* `build_site()` and `preview_site()` ask cran.r-project.org whether the user's package is there, once per session and for at most a few seconds. The examples and tests don't. It fails quietly without internet, and `options(docly.cran = FALSE)` turns it off.
* `\dontrun{}` is used for `install_docly()`, which downloads about 80 MB, and for `preview_site()`, which starts a server and opens a browser.

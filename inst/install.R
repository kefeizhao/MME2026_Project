# Installs the R packages that mme2026 needs, then mme2026 itself. Run it once, from the root of the
# package (the folder with DESCRIPTION):
#
#   Rscript inst/install.R
#
# Two dependencies are compiled from source, so a compiler toolchain is needed (Rtools on Windows,
# the Xcode command line tools on macOS, the usual build tools on Linux):
#  - SDMTools 1.1-221.2, archived on CRAN. Its C code uses PI, which current R headers no longer
#    define, so it is built with -DPI=M_PI; its source is not changed.
#  - RcppSimpleTensor 0.2 (Thibaut Lamadon), from GitHub at the commit pinned in the authors'
#    packrat.lock. It also compiles C++ code (into ./.tensor) while the Shimer-Smith step (E2c) runs.

repos = "https://cloud.r-project.org"

cran = c("Matrix", "SparseM", "gtools", "ggplot2", "data.table", "FactoClass", "lpSolve", "reshape2",
         "stringr", "quadprog", "coneproj", "futile.logger", "plyr", "moments", "igraph",
         "Rcpp", "inline", "digest", "R.utils", "remotes")
missing = setdiff(cran, rownames(installed.packages()))
if (length(missing)) install.packages(missing, repos = repos)

if (!requireNamespace("SDMTools", quietly = TRUE)) {
  mk = tempfile(fileext = ".mk")
  writeLines(c("PKG_CPPFLAGS += -DPI=M_PI", "CPPFLAGS += -DPI=M_PI"), mk)
  Sys.setenv(R_MAKEVARS_USER = mk)
  install.packages("https://cran.r-project.org/src/contrib/Archive/SDMTools/SDMTools_1.1-221.2.tar.gz",
                   repos = NULL, type = "source")
  Sys.unsetenv("R_MAKEVARS_USER")
}

if (!requireNamespace("RcppSimpleTensor", quietly = TRUE))
  remotes::install_github("tlamadon/RcppSimpleTensor", ref = "f06bfa649ca5ea71625f93c9fdf5c35a622928e8",
                          upgrade = "never")

# the replication package itself
install.packages(".", repos = NULL, type = "source")

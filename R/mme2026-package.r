#' Replication package for Zhang and Zhao (2026), "The Static Model of BLM (2019): A Replication and
#' Monte Carlo Extensions"
#'
#' The functions in R/ are those of the replication package of Bonhomme, Lamadon and Manresa (2019),
#' "blmrep", restricted to what the static model of the report uses and patched to run on current R:
#'
#' - clustering.R: the k-means classification of firms (grouping.*);
#' - m2-mixt.r: the static finite-mixture model, its EM algorithm and its simulator (m2.mixt.*);
#' - m2-mixt-np.R: the mixture-of-mixtures version of the static model (m2.mixt.np.*);
#' - search.r: the Shimer-Smith sorting model with on-the-job search (shimersmith.*);
#' - utils*.R: EM controls, linear constraints and helpers.
#'
#' The replication scripts, the Monte Carlo extensions and the code for the report's tables and
#' figures are in inst/; see README.md.
#'
#' @docType package
#' @name mme2026
#' @title Replication package for the BLM (2019) static-model report
NULL

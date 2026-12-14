# Builds every table and figure of the report from the stored results in ./results, without running
# any estimation (it takes a few seconds). Run it from the root of the package:
#
#   Rscript inst/exhibits.R
#
# Output: results/exhibits/ (table-NN.csv, figure-02 and figure-03 in PDF and PNG, exhibits.md). The
# same function, report.exhibits(), is the last step of inst/main.R, where it reads ./tmp instead.
require(mme2026)

local_opts = list()
local_opts$wdir = "./results"

# the settings of inst/main.R, which the notes of some tables quote
local_opts$ext = list(
  nrep          = 1,
  em            = list(maxiter = 500, est_rep = 10, est_nbest = 5),
  kmeans        = list(nstart = 1000, iter.max = 200),
  rule          = list(nstart = 200, Kgrid = c(2:15, 18, 20, 25, 30, 35, 40)),
  vdec_sim_size = 1e5,
  akm_probes    = 50,
  K_grid        = c(3, 5, 10, 20, 40),
  L_grid        = c(3, 6, 9),
  tau           = c(0, 1),
  eta_sd        = 0.056,
  e2c_nworkers  = 5e5
)

source("inst/server/server-utils.R")
source("inst/server/estimation-static.r")
for (f in list.files("inst/ext", pattern = "^ext-.*\\.R$", full.names = TRUE)) source(f)

report.exhibits()

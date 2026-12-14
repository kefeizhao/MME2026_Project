# This is a copy of inst/main.R that runs every step with very few iterations and starts, as the
# authors' inst/main_dry.R does: it checks that all the steps chain correctly and that the tables and
# figures are written, in about an hour. Its numbers are NOT those of the report. Results go to
# ./tmp-dry, so they never mix with those of inst/main.R.
#
#   Rscript inst/main_dry.R
require(mme2026)

# ===== setup the parameters ===== #
local_opts = list()
dir.create("./tmp-dry", showWarnings = FALSE)
local_opts$wdir = "./tmp-dry"

# ---------   dry run configuration ---------
local_opts$cpu_count          = 2
local_opts$new_panel          = FALSE
local_opts$clustering         = list(nstart = 10)
local_opts$estimation.mixture = list(maxiter = 50, est_rep = 4, est_nbest = 2)

local_opts$ext = list(
  nrep          = 1,
  em            = list(maxiter = 20, est_rep = 2, est_nbest = 1),
  kmeans        = list(nstart = 5, iter.max = 50),
  rule          = list(nstart = 5, Kgrid = c(2:15, 18, 20, 25, 30, 35, 40)),
  vdec_sim_size = 1e4,
  akm_probes    = 5,
  K_grid        = c(3, 5, 10, 20, 40),
  L_grid        = c(3, 6, 9),
  tau           = c(0, 1),
  eta_sd        = 0.056,
  e2c_nworkers  = 5e4,
  e2c_solve     = list(maxiter = 2000, enditer = 1500)     # iterations of the Shimer-Smith solver
)

# ==== load the code =====
source("inst/server/server-utils.R")
source("inst/server/estimation-static.r")
for (f in list.files("inst/ext", pattern = "^ext-.*\\.R$", full.names = TRUE)) source(f)

# ===== replication on the default synthetic panel ========
prepare.static.data()
if (!res.exists("m2-mixt-d2003-groups"))    server.static.d2003.clustering()
if (!res.exists("m2-stats-d2003"))          server.static.d2003.clustering.stats()
if (!res.exists("m2-mixt-d2003-main-fixb")) server.static.mixture.d2003.estimate()

# ===== Monte Carlo extensions ========
server.ext.setup()
server.ext.calibrate()
server.ext.e1()
server.ext.e2a()
server.ext.e2b()
server.ext.e2c()
server.ext.e3()
server.ext.e4()

# ===== tables and figures ========
report.exhibits()

require(mme2026)

# Replication package of "The Static Model of BLM (2019): A Replication and Monte Carlo Extensions"
# (Yijiajun Zhang and Kefei Zhao, December 2026). Like the authors' inst/main.R, this file runs
# everything, one call per step. Run it from the root of the package (the folder with DESCRIPTION):
#
#   Rscript inst/main.R
#
# Every step saves its result in local_opts$wdir and skips it if it is already there, so a stopped
# run resumes where it left off. The last step writes the report's tables and figures to
# <wdir>/exhibits. With the settings below the run takes about 48 hours (see README.md);
# inst/main_dry.R runs the same steps with tiny settings in about an hour, as a check.

# ===== setup the parameters (as the authors' inst/main.R) ===== #
local_opts = list()
dir.create("./tmp", showWarnings = FALSE)
local_opts$wdir = "./tmp"

local_opts$cpu_count          = detectCores()   # number of cores that are available
local_opts$new_panel          = FALSE           # TRUE: draw a new default synthetic panel (as the authors' main.R
                                                # does) instead of using the one of the report, inst/extdata/data-static.dat
local_opts$clustering         = list(nstart = 10000)                              # k-means starts (authors' value)
local_opts$estimation.mixture = list(maxiter = 2000, est_rep = 50, est_nbest = 10)  # EM of the full fit (authors' values)

# Monte Carlo settings of the extensions (report, Section 3.2 and Table 5)
local_opts$ext = list(
  nrep          = 1,                                          # replications per cell
  em            = list(maxiter = 500, est_rep = 10, est_nbest = 5),   # EM: iterations, starts, best starts kept
  kmeans        = list(nstart = 1000, iter.max = 200),        # k-means of the firm classes
  rule          = list(nstart = 200, Kgrid = c(2:15, 18, 20, 25, 30, 35, 40)),  # BLM (2022) rule for K (Table 13)
  vdec_sim_size = 1e5,                                        # the package's simulated decomposition (ours is exact)
  akm_probes    = 50,                                         # random probes of the AKM bias correction (Table 6)
  K_grid        = c(3, 5, 10, 20, 40),                        # E3, number of firm classes (Tables 12-13, Figure 3)
  L_grid        = c(3, 6, 9),                                 # E3, number of worker types (Table 14)
  tau           = c(0, 1),                                    # E3, discrete (0) or continuous (1) worker types
  eta_sd        = 0.056,                                      # E3, sd of the firm effect within classes
  e2c_nworkers  = 5e5                                         # E2c, workers simulated in the Shimer-Smith model
)

# ==== load the code =====
source("inst/server/server-utils.R")
source("inst/server/estimation-static.r")
for (f in list.files("inst/ext", pattern = "^ext-.*\\.R$", full.names = TRUE)) source(f)

# ===== replication on the default synthetic panel (report, Section 2.3) ========
prepare.static.data()                                                             # the default synthetic panel
if (!res.exists("m2-mixt-d2003-groups"))    server.static.d2003.clustering()        # k-means firm classes, K = 10
if (!res.exists("m2-stats-d2003"))          server.static.d2003.clustering.stats()  # Table 1
if (!res.exists("m2-mixt-d2003-main-fixb")) server.static.mixture.d2003.estimate()  # Table 2 (estimate), Table 5

# ===== Monte Carlo extensions (report, Section 3) ========
server.ext.setup()        # truth of the authors' model, firm sizes of D3 (Tables 2, 3, 4)
server.ext.calibrate()    # Monte Carlo EM settings against the full-settings fit (Tables 2, 5)
server.ext.e1()           # E1: information per firm (Tables 3, 4, 6, 7)
server.ext.e2a()          # E2a: scale of the complementarities (Table 9, Figure 2)
server.ext.e2b()          # E2b: non-normal earnings within cells (Table 10)
server.ext.e2c()          # E2c: Shimer-Smith sorting model (Table 11)
server.ext.e3()           # E3: discrete or continuous heterogeneity; choice of K and L (Tables 12-14, Figure 3)
server.ext.e4()           # E4: firms that change class between periods (Table 15)

# ===== tables and figures of the report ========
report.exhibits()         # <wdir>/exhibits: table-NN.csv, figure-02 and figure-03 (PDF and PNG), exhibits.md

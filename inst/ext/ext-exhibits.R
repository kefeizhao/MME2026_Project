# =============================================================================
# The tables and figures of the report, built from the saved results
# =============================================================================
#
# report.exhibits() reads the results in <wdir> (the default-panel files *.dat and the Monte Carlo cells
# ext/*.rds) and writes to <wdir>/exhibits:
#   table-NN.csv  one file per table of the report, with its rows and columns (Table 2 has two panels,
#                 table-02a.csv and table-02b.csv); shares of Var(y), correlations and effects are x100;
#   figure-02.*, figure-03.*  Figures 2 and 3 (PDF and PNG);
#   exhibits.md   every table with its notes, in the order of the report.
# Rows labelled "Paper" are the published numbers of BLM (2019), typed in for comparison, as in the
# report. Figure 1 is reproduced from BLM (2019) and Table 8 lists the DGP switches of ext-dgp.R, so
# neither is computed. Values are rounded to the precision the report prints.

`%||%` <- function(a, b) if (is.null(a) || length(a) == 0) b else a

xh.dir  <- function() { d = file.path(local_opts$wdir, "exhibits"); dir.create(d, showWarnings = FALSE, recursive = TRUE); d }
xh.cell <- function(id) { if (!ext.done(id)) stop(sprintf("result %s is missing: run the step that creates it", id)); ext.load(id) }
xh.x100 <- function(f, keys) sapply(keys, function(k) if (is.null(f) || is.null(f[[k]])) NA_real_ else 100 * f[[k]])
xh.row  <- function(f, keys, ...) data.table(..., t(xh.x100(f, keys)))
xh.int  <- function(x) formatC(x, format = "d", big.mark = ",")
xh.Ks   <- function() local_opts$ext$K_grid %||% c(3, 5, 10, 20, 40)
xh.Ls   <- function() local_opts$ext$L_grid %||% c(3, 6, 9)

xh.lab = c(var_alpha = "Var(&alpha;)", var_psi = "Var(&psi;)", cov2 = "2Cov", resid = "Resid.", corr = "Corr",
           r2_add = "R&sup2;, add.", r2_sat = "R&sup2;, inter.", r2_gap = "R&sup2; gain", realloc_mean = "Realloc.",
           mi = "MI", ari = "ARI", design = "Design", estimator = "Estimator")

# an exhibit: label columns (character) followed by numeric columns; digits per numeric column (by = "col")
# or per row (by = "row")
xh.table <- function(file, title, data, digits, by = "col", notes = NULL, labels = NULL) {
  num = names(data)[sapply(data, is.numeric)]
  dg = if (by == "row") matrix(rep(digits, length(num)), nrow(data)) else
       matrix(rep(if (length(digits) == 1) rep(digits, length(num)) else digits, each = nrow(data)), nrow(data))
  for (j in seq_along(num)) set(data, j = num[j], value = round(data[[num[j]]], dg[, j]))
  list(file = file, title = title, data = data, dg = dg, num = num, notes = notes, labels = labels)
}

xh.markdown <- function(x) {
  d = copy(x$data)
  for (j in seq_along(x$num)) {
    v = d[[x$num[j]]]
    set(d, j = x$num[j], value = ifelse(is.na(v), "", sprintf("%.*f", as.integer(x$dg[, j]), v)))
  }
  lab = c(x$labels, xh.lab)
  hdr = sapply(names(d), function(n) if (n %in% names(lab)) lab[[n]] else n)
  right = names(d) %in% x$num
  c(sprintf("### %s", x$title), "",
    paste0("| ", paste(hdr, collapse = " | "), " |"),
    paste0("|", paste(ifelse(right, " ---: |", " --- |"), collapse = ""), ""),
    apply(d, 1, function(r) paste0("| ", paste(gsub("\\|", "/", r), collapse = " | "), " |")),
    "", if (!is.null(x$notes)) c(paste0("*Notes:* ", x$notes), ""))
}

# ---- Section 2.3: the replication on the default synthetic panel -------------------------------------

xh.table01 <- function() {
  g = as.data.table(res.load("m2-stats-d2003")$gstats)
  g = rbind(g[j1 > 0][order(j1)], g[j1 == 0])
  ours  = list(Mean = g$worker_mean_log_wage, Variance = g$worker_var_log_wage,
               Skewness = g$worker_skewness_log_wage, Kurtosis = g$worker_kurtosis_log_wage)
  paper = list(Mean     = c(9.69, 9.92, 10.01, 10.06, 10.15, 10.16, 10.24, 10.36, 10.50, 10.77, 10.18),
               Variance = c(.101, .054, .085, .051, .102, .051, .077, .096, .109, .173, .124),
               Skewness = c(-1.39, -0.71, 0.35, 0.02, 0.58, 0.43, 0.47, 0.70, 0.39, 1.00, 0.58),
               Kurtosis = c(7.8, 14.1, 9.0, 15.6, 7.8, 14.8, 10.0, 8.1, 6.7, 7.0, 7.4))
  dg = c(Mean = 2, Variance = 3, Skewness = 2, Kurtosis = 1)
  d = rbindlist(lapply(names(dg), function(mo) rbind(data.table(moment = mo, source = "Ours", t(ours[[mo]])),
                                                       data.table(moment = mo, source = "Paper", t(paper[[mo]])))))
  setnames(d, c("moment", "source", paste0("class_", 1:10), "all"))
  within = g[j1 > 0, sum(nwid * between_firm_wage_var) / sum(nwid)]; total = g[j1 == 0]$between_firm_wage_var
  xh.table("table-01", "Table 1. Earnings moments by firm class: our k-means classes on the synthetic panel against the paper's Table I",
           d, rep(dg, each = 2), by = "row", labels = c(moment = "", source = "Class", setNames(as.character(1:10), paste0("class_", 1:10)), all = "All"),
           notes = sprintf(paste("Ours: k-means classes (K = 10) on the default synthetic panel (%s workers, %s firms). Paper: BLM (2019), Table I, Swedish data.",
                                 "The ten classes capture %.0f%% of the between-firm variance of log earnings (%.4f left within classes out of %.4f)."),
                           xh.int(g[j1 == 0]$nwid), xh.int(g[j1 == 0]$nfid), 100 * (1 - within / total), within, total))
}

xh.table02 <- function() {
  st = ext.load("setup"); c0 = ext.load("C0-calibration"); fx = res.load("m2-mixt-d2003-main-fixb")
  cc = fx$vdec$cc
  pk = list(var_alpha = cc[2, 2] / cc[1, 1], var_psi = cc[3, 3] / cc[1, 1], cov2 = 2 * cc[2, 3] / cc[1, 1],
            resid = cc[4, 4] / cc[1, 1], corr = cc[2, 3] / sqrt(cc[2, 2] * cc[3, 3]))
  ka = c("var_alpha", "var_psi", "cov2", "resid", "corr", "r2_add", "r2_sat")
  A = rbind(data.table(row = "Paper, Table II", t(setNames(c(60.03, 2.56, 12.17, 25.24, 49.13, 74.8, 75.8), ka))),
            data.table(row = "(s.e.)", t(setNames(c(0.85, 0.16, 0.39, 0.59, 0.86, NA, NA), ka))),
            xh.row(st$truth_D3, ka, row = "Truth, Swedish mix"),
            xh.row(st$truth_D0, ka, row = "Truth, default panel"),
            xh.row(c0$full, ka, row = "Estimate, exact formulas"),
            xh.row(pk, ka, row = "Estimate, package sim."))
  kb = c("realloc_mean", "realloc_med", "realloc_q10", "realloc_q90", "realloc_var")
  B = rbind(data.table(row = "Paper, Table II", t(setNames(c(0.50, 0.58, 2.60, -1.24, -1.12), kb))),
            data.table(row = "(s.e.)", t(setNames(c(0.10, 0.11, 0.19, 0.31, 0.11), kb))),
            xh.row(st$truth_D3, kb, row = "Truth, Swedish mix"),
            xh.row(st$truth_D0, kb, row = "Truth, default panel"),
            xh.row(c0$full, kb, row = "Estimate, exact formulas"))
  ct = fx$ctrl; m = ext.base.model()
  note = sprintf(paste("Paper: BLM (2019), Table II, with parametric-bootstrap standard errors (200 replications) in parentheses.",
                       "Truth is computed exactly from the authors' stored model, on the stayer/mover mix of Sweden (%.1f%% movers) or of the default panel (%.0f%% movers).",
                       "The estimate is the authors' two-step estimator at their settings (%i EM starts, best %i kept, up to %i iterations) on the default panel;",
                       "the package's own decomposition uses %s simulated draws."),
                 100 * (1 - ext.stayer.share(m, ext.design("D3u"))), 100 * (1 - ext.stayer.share(m, ext.design("D0"))),
                 as.integer(ct$est_rep), as.integer(ct$est_nbest), as.integer(ct$maxiter), xh.int(as.integer(ct$vdec_sim_size)))
  list(xh.table("table-02a", "Table 2, panel A. Variance decomposition and additivity: the paper's Table II against the exact truth of the stored model and the full-settings estimate (x100)",
                A, 2, labels = c(row = ""), notes = NULL),
       xh.table("table-02b", "Table 2, panel B. Reallocation, random assignment minus data (x100)",
                B, 2, labels = c(row = "", realloc_mean = "Mean", realloc_med = "Median", realloc_q10 = "10th pct.",
                                 realloc_q90 = "90th pct.", realloc_var = "Variance"), notes = note))
}

# ---- Section 3.1-3.2: the authors' model and the designs --------------------------------------------

xh.table03 <- function() {
  st = ext.load("setup"); ds = st$describe; e1 = xh.cell("E1-D3-r01")
  tab = e1$blm$types$confusion; perm = e1$blm$types$perm
  rec = sapply(1:ncol(tab), function(k) { e = which(perm == k); if (length(e)) tab[e, k] / sum(tab[, k]) else NA })
  d = data.table(type = 1:6, mean_log_earnings = ds$type_mean, share_stayers = 100 * ds$share_stayers,
                 movers_per_100_stayers = 100 * ds$movers_per_stayer, gradient = ds$gradient,
                 sd_min = ds$sd_range[1, ], sd_max = ds$sd_range[2, ], interaction_share = 100 * ds$interaction_share,
                 recovered_D3 = 100 * rec)
  q = ds$class_type_shares
  xh.table("table-03", "Table 3. The six worker types of the authors' estimated model: size, mobility, pay gradient and recoverability",
           d, c(0, 2, 2, 2, 2, 2, 2, 1, 1),
           labels = c(type = "Type", mean_log_earnings = "Mean log earnings", share_stayers = "Share of stayers (%)",
                      movers_per_100_stayers = "Movers per 100 stayers", gradient = "Gradient, class 1 to 10",
                      sd_min = "Within-cell s.d., min", sd_max = "Within-cell s.d., max",
                      interaction_share = "Share of interaction var. (%)", recovered_D3 = "Recovered (%, D3)"),
           notes = sprintf(paste("Computed from the authors' stored model (types relabelled by mean earnings). Recovered: share of movers whose most likely estimated type is their true type, BLM with k-means classes in design D3.",
                                 "The bottom two types make up %.1f%% of the stayers of class 1 and the top three %.1f%% of those of class 10; the interaction accounts for %.2f%% of Var(y) (Swedish mix)."),
                           100 * sum(q[1, 1:2]), 100 * sum(q[10, 4:6]), 100 * st$truth_D3$r2_gap))
}

xh.table04 <- function() {
  lab = c(D0 = "Package default", D2 = "Small, equal", D3 = "Swedish, log-normal", D3u = "Swedish, equal")
  d = rbindlist(lapply(names(lab), function(dn) {
    s = xh.cell(sprintf("E1-%s-r01", dn))$sizes
    data.table(design = dn, firm_sizes = lab[[dn]], stayers = s$stayers, movers = s$movers, firms = s$firms,
               stayers_per_firm = s$stayers_per_firm, mover_spells_per_firm = s$mover_spells_per_firm,
               mover_share = 100 * s$movers / (s$stayers + s$movers))
  }))
  ln = ext.load("setup")$lognormal
  xh.table("table-04", "Table 4. The four simulated panels: workers, movers and firm sizes", d, c(0, 0, 0, 1, 2, 1),
           labels = c(firm_sizes = "Firm sizes", stayers = "Stayers", movers = "Movers", firms = "Firms",
                      stayers_per_firm = "Stayers per firm", mover_spells_per_firm = "Mover spells per firm",
                      mover_share = "Mover share (%)"),
           notes = sprintf(paste("A mover counts at both firms, so mover spells per firm are 2 x movers / firms. D3 draws firm sizes from a discretized log-normal",
                                 "with mu = %.3f and sigma = %.3f (mean %.1f workers per firm, %.1f%% of firms with at least 10 workers, %.1f%% with a single stayer)."),
                           ln$mu, ln$sd, ln$mean, 100 * ln$ge10, 100 * pnorm((log(1.5) - ln$mu) / ln$sd)))
}

xh.table05 <- function() {
  c0 = ext.load("C0-calibration"); fx = res.load("m2-mixt-d2003-main-fixb"); ct = fx$ctrl
  k = c("var_alpha", "var_psi", "cov2", "resid", "corr", "r2_gap", "realloc_mean", "mi")
  d = rbind(xh.row(c0$truth, k, row = "Truth"), xh.row(c0$full, k, row = "Full settings"),
            xh.row(c0$reduced, k, row = "Monte Carlo settings"))
  xh.table("table-05", "Table 5. Full against Monte Carlo EM settings on the same default panel (x100)", d, 2, labels = c(row = ""),
           notes = sprintf(paste("Full settings: %i EM starts, best %i kept, up to %i iterations (%.0f minutes). Monte Carlo settings: %i starts, best %i kept, %i iterations (%.1f minutes).",
                                 "Both fits use the same simulated panel; mover log likelihood %.1f (full) and %.1f (Monte Carlo)."),
                           as.integer(ct$est_rep), as.integer(ct$est_nbest), as.integer(ct$maxiter),
                           as.numeric(fx$time.taken, units = "mins"),
                           as.integer(c0$settings$est_rep), as.integer(c0$settings$est_nbest), as.integer(c0$settings$maxiter),
                           c0$minutes_reduced, c0$lik_full, c0$lik_reduced))
}

# ---- Section 3.3.1: E1 ---------------------------------------------------------------------------------

xh.table06 <- function() {
  k = c("var_alpha", "var_psi", "cov2", "resid", "corr")
  d = rbindlist(lapply(c("D0", "D2", "D3", "D3u"), function(dn) {
    cl = xh.cell(sprintf("E1-%s-r01", dn)); conn = 100 * cl$akm$connected$firms_share
    out = list()
    if (dn %in% c("D0", "D3")) out[[1]] = cbind(xh.row(cl$truth, k, design = dn, estimator = "Truth"), connected_firms = NA_real_)
    out[[2]] = cbind(xh.row(cl$akm$plain, k, design = dn, estimator = "AKM"), connected_firms = conn)
    bc = cl$akm$corrected
    out[[3]] = if (bc$var_psi < 0) {
      cbind(xh.row(NULL, k, design = dn, estimator = "AKM, bias-corrected (not defined: negative Var(psi))"), connected_firms = conn)
    } else {
      cbind(xh.row(bc, k, design = dn, estimator = "AKM, bias-corrected"), connected_firms = conn)
    }
    rbindlist(out)
  }))
  xh.table("table-06", "Table 6. E1: AKM, plain and bias-corrected, on panels with a known truth (x100)", d, c(2, 2, 2, 2, 2, 1),
           labels = c(connected_firms = "Connected set (% firms)"),
           notes = "AKM on the largest connected set; correction of Andrews et al. (2008) under homoskedasticity. The truth in D2 equals the truth in D0, and the truth in D3u equals the truth in D3. One replication per design.")
}

xh.table07 <- function() {
  k = c("var_alpha", "var_psi", "cov2", "corr", "mi", "r2_gap", "realloc_mean")
  d = rbindlist(lapply(c("D0", "D2", "D3"), function(dn) {
    cl = xh.cell(sprintf("E1-%s-r01", dn)); out = list()
    if (dn != "D2") out[[1]] = cbind(xh.row(cl$truth, k, design = dn, estimator = "Truth"), ari = NA_real_)
    out[[2]] = cbind(xh.row(cl$blm$fun, k, design = dn, estimator = "BLM, k-means"), ari = cl$blm$class$ari_firms)
    out[[3]] = cbind(xh.row(cl$blm_true$fun, k, design = dn, estimator = "BLM, true classes"), ari = cl$blm_true$class$ari_firms)
    rbindlist(out)
  }))
  d3 = xh.cell("E1-D3-r01")$blm$class
  xh.table("table-07", "Table 7. E1: BLM with k-means and with true classes as workers per firm and movers fall (x100)", d, 2,
           notes = sprintf("The truth in D2 equals the truth in D0. ARI: adjusted Rand index of firm classes. In D3 the worker-weighted ARI is %.2f and %.0f%% of workers are in misclassified firms. One replication per cell.",
                           d3$ari_workers, 100 * d3$misclassified_workers))
}

# ---- Section 3.3.2: E2 ---------------------------------------------------------------------------------

xh.e2a.data <- function() {
  rbindlist(lapply(c("D0", "D3"), function(dn) rbindlist(lapply(c(-1, 0, 1, 2), function(lam) {
    cl = xh.cell(if (lam == 1) sprintf("E1-%s-r01", dn) else sprintf("E2a-lam%g-%s-r01", lam, dn))
    data.table(design = dn, lambda = lam,
               r2_truth = 100 * cl$truth$r2_gap, r2_blm = 100 * cl$blm$fun$r2_gap, r2_blm_true = 100 * cl$blm_true$fun$r2_gap,
               realloc_truth = 100 * cl$truth$realloc_mean, realloc_blm = 100 * cl$blm$fun$realloc_mean,
               realloc_blm_true = 100 * cl$blm_true$fun$realloc_mean, akm_bc_corr = 100 * cl$akm$corrected$corr,
               corr_truth = 100 * cl$truth$corr, corr_blm = 100 * cl$blm$fun$corr, corr_blm_true = 100 * cl$blm_true$fun$corr)
  }))))
}

xh.table09 <- function(e2a = xh.e2a.data()) {
  d = e2a[, list(design, lambda, r2_truth, r2_blm, r2_blm_true, realloc_truth, realloc_blm, realloc_blm_true, akm_bc_corr)]
  rg = function(x) { a = sprintf("%.1f", min(x)); b = sprintf("%.1f", max(x)); if (a == b) a else paste0(a, "-", b) }
  xh.table("table-09", "Table 9. E2a: R2 gain and mean reallocation effect when the complementarities are scaled by lambda (x100)",
           d, c(0, 2, 2, 2, 2, 2, 2, 1),
           labels = c(lambda = "&lambda;", r2_truth = "R&sup2; gain: Truth", r2_blm = "BLM", r2_blm_true = "BLM, true cl.",
                      realloc_truth = "Reallocation: Truth", realloc_blm = "BLM", realloc_blm_true = "BLM, true cl.",
                      akm_bc_corr = "AKM-BC Corr"),
           notes = sprintf(paste("BLM: k-means classes. AKM-BC: bias-corrected AKM correlation; the true correlation is %s (D0) and %s (D3) across lambda.",
                                 "In D3, BLM's correlation is %s across lambda with k-means classes and %s with true classes. One replication per cell."),
                           rg(e2a[design == "D0"]$corr_truth), rg(e2a[design == "D3"]$corr_truth),
                           rg(e2a[design == "D3"]$corr_blm), rg(e2a[design == "D3"]$corr_blm_true)))
}

xh.figure02 <- function(e2a = xh.e2a.data()) {
  lv = c("Truth", "BLM, k-means classes", "BLM, true classes")
  d = rbind(e2a[, list(design, lambda, estimator = lv[1], y = realloc_truth)],
            e2a[, list(design, lambda, estimator = lv[2], y = realloc_blm)],
            e2a[, list(design, lambda, estimator = lv[3], y = realloc_blm_true)])
  d[, estimator := factor(estimator, lv)][, panel := ifelse(design == "D0", "D0: default panel", "D3: Swedish counts")]
  p = ggplot(d, aes(x = lambda, y = y, colour = estimator, linetype = estimator)) +
      geom_line() + geom_point(data = d[estimator != lv[1]], aes(shape = estimator)) + facet_wrap(~panel) +
      scale_colour_manual(values = setNames(c("black", "#1f4e9c", "#d95f02"), lv)) +
      scale_linetype_manual(values = setNames(c("dashed", "solid", "solid"), lv)) +
      scale_shape_manual(values = setNames(c(16, 15), lv[2:3]), guide = "none") +
      labs(x = "lambda (scale of the complementarities)", y = "Mean reallocation effect (x100)", colour = NULL, linetype = NULL) +
      theme_bw() + theme(legend.position = "bottom")
  for (ext in c("pdf", "png")) ggsave(file.path(xh.dir(), paste0("figure-02.", ext)), p, width = 8, height = 4, dpi = 150)
  invisible(p)
}

xh.table10 <- function() {
  k = c("var_alpha", "var_psi", "resid", "corr")
  rows = list()
  for (sh in c("skewed", "t5")) for (dn in c("D0", "D3")) {
    cl = xh.cell(sprintf("E2b-%s-%s-r01", sh, dn)); shp = c(skewed = "Skewed", t5 = "t5")[[sh]]
    if (sh == "skewed") rows[[length(rows) + 1]] = xh.row(cl$truth, k, shape = shp, design = dn, estimator = "Truth")
    rows[[length(rows) + 1]] = xh.row(cl$blm6$fun, k, shape = shp, design = dn, estimator = "Normal, L=6")
    if (!is.null(cl$blm7)) rows[[length(rows) + 1]] = xh.row(cl$blm7$fun, k, shape = shp, design = dn, estimator = "Normal, L=7")
    rows[[length(rows) + 1]] = xh.row(cl$mixmix$fun, k, shape = shp, design = dn, estimator = "Mixture of mixtures, L=6")
  }
  st = ext.load("setup")
  sk = sapply(c("D0", "D3"), function(dn) xh.cell(sprintf("E2b-skewed-%s-r01", dn))$class_skew$skew[10])
  xh.table("table-10", "Table 10. E2b: normal and mixture-of-mixtures fits when earnings within cells are skewed or heavy-tailed (x100)",
           rbindlist(rows), 2, labels = c(shape = "Shape"),
           notes = sprintf(paste("Same truth as the authors' model (only within-cell shapes change). Skewed: standardized 0.9 N(0,1) + 0.1 N(3,1), skewness %.2f and kurtosis %.1f;",
                                 "t5: scaled Student t with 5 degrees of freedom, kurtosis %.1f. With the skewed shape, the skewness of log earnings in class 10 is %.2f (D0) and %.2f (D3). One replication per cell."),
                           st$skewed_shape[["skew"]], st$skewed_shape[["kurt"]], st$t5_shape[["kurt"]], sk[["D0"]], sk[["D3"]]))
}

xh.table11 <- function() {
  k = c("var_alpha", "var_psi", "corr", "r2_gap", "realloc_mean")
  lab = c("NAM-authors" = "NAM, authors' settings", "NAM-small" = "NAM, small firms",
          "PAM-authors" = "PAM, authors' settings", "PAM-small" = "PAM, small firms")
  d = rbindlist(lapply(names(lab), function(nm) {
    cl = xh.cell(sprintf("E2c-%s-r01", nm))
    rbind(cbind(xh.row(cl$truth, k, case = lab[[nm]], estimator = "Truth"), ari = NA_real_),
          cbind(xh.row(cl$fit$fun, k, case = lab[[nm]], estimator = "BLM"), ari = cl$fit$class$ari_firms))
  }))
  xh.table("table-11", "Table 11. E2c: BLM on a Shimer-Smith sorting model with positive or negative assortative matching (x100)", d, 2,
           labels = c(case = "Case"),
           notes = "Authors' settings: 50 workers per firm, 90% of log-wage variance explained by types and firms. Small firms: 13.7 workers per firm, 75%. One draw per case.")
}

# ---- Section 3.3.3: E3 ---------------------------------------------------------------------------------

xh.e3.dgps = c("tf0" = "Discrete (tau_f=0)", "tf1" = "Continuous (tau_f=1)", "tf1-eta0.056" = "Continuous + eta")

xh.e3f.data <- function() {
  rbindlist(lapply(names(xh.e3.dgps), function(tag) rbindlist(lapply(c("D0", "D2"), function(dn) rbindlist(lapply(xh.Ks(), function(K) {
    cl = xh.cell(sprintf("E3f-%s-%s-K%02d-r01", tag, dn, K))
    data.table(tag = tag, dgp = xh.e3.dgps[[tag]], design = dn, K = K, truth_psi = 100 * cl$truth$var_psi, truth_corr = 100 * cl$truth$corr,
               var_psi = 100 * cl$blm$fun$var_psi, corr = 100 * cl$blm$fun$corr, heldout = cl$heldout$loglik %||% NA_real_)
  }))))))
}

xh.table12 <- function(e3 = xh.e3f.data()) {
  Ks = xh.Ks()
  d = e3[, c(list(truth = truth_psi[1]), setNames(as.list(var_psi[match(Ks, K)]), paste0("K", Ks))), list(dgp, design)]
  paper = data.table(dgp = "Paper, Table III", design = "", truth = NA_real_)
  for (K in Ks) paper[, (paste0("K", K)) := c(`3` = 1.4, `10` = 2.6, `20` = 2.9)[as.character(K)]]
  eta = e3[tag == "tf1-eta0.056"]
  xh.table("table-12", "Table 12. E3: estimated firm share Var(psi)/Var(y) by number of classes K, against the truth and the paper's Table III (x100)",
           rbind(d, paper), 2, labels = c(dgp = "DGP", truth = "Truth", setNames(paste0("K=", Ks), paste0("K", Ks))),
           notes = sprintf(paste("BLM with k-means classes and L = 6. One replication per cell. With the within-class firm effect eta the true correlation is %.1f;",
                                 "BLM's correlation is %.1f (D0) and %.1f (D2) at K = 10 and %.1f and %.1f at K = %i."),
                           eta$truth_corr[1], eta[design == "D0" & K == 10]$corr, eta[design == "D2" & K == 10]$corr,
                           eta[design == "D0" & K == max(Ks)]$corr, eta[design == "D2" & K == max(Ks)]$corr, max(Ks)))
}

xh.figure03 <- function(e3 = xh.e3f.data()) {
  d = copy(e3)[, dgp := factor(dgp, xh.e3.dgps)]
  d[, panel := factor(ifelse(design == "D0", "D0: 50 stayers per firm", "D2: 13.7 stayers per firm"))]
  tr = d[, list(truth = truth_psi[1]), list(dgp, panel)]
  pp = CJ(panel = levels(d$panel), K = c(3, 10, 20))[, y := c(`3` = 1.4, `10` = 2.6, `20` = 2.9)[as.character(K)]]
  pp[, panel := factor(panel, levels(d$panel))]
  cols = setNames(c("#b2182b", "#1b7837", "#2166ac"), xh.e3.dgps)
  p = ggplot(d, aes(x = K, y = var_psi, colour = dgp)) +
      geom_hline(data = tr, aes(yintercept = truth, colour = dgp), linetype = "dashed", alpha = 0.6) +
      geom_line() + geom_point() +
      geom_point(data = pp, aes(x = K, y = y), inherit.aes = FALSE, shape = 8, size = 2.5) +
      facet_wrap(~panel) + scale_x_log10(breaks = xh.Ks()) + scale_colour_manual(values = cols) +
      labs(x = "Number of classes K", y = "Var(psi)/Var(y) (x100)", colour = NULL,
           caption = "Dashed: true firm share of each DGP. Stars: the paper's Table III (Swedish data).") +
      theme_bw() + theme(legend.position = "bottom")
  for (ext in c("pdf", "png")) ggsave(file.path(xh.dir(), paste0("figure-03.", ext)), p, width = 8, height = 4.3, dpi = 150)
  invisible(p)
}

xh.table13 <- function(e3 = xh.e3f.data()) {
  rule = function(tag, dn) xh.cell(sprintf("E3rule-%s-%s-r01", tag, dn))$rule$K_hat
  ho = function(tg, dn) { x = e3[tag == tg & design == dn]; x$K[which.max(x$heldout)] }
  d = rbind(data.table(dgp = "Discrete, merged classes", design = c("D0", "D2"), true_K = 5,
                       rule_K = sapply(c("D0", "D2"), function(dn) rule("K5", dn)), heldout_K = NA_real_),
            rbindlist(lapply(names(xh.e3.dgps), function(tag) data.table(
              dgp = c("tf0" = "Discrete", "tf1" = "Continuous", "tf1-eta0.056" = "Continuous + eta")[[tag]],
              design = c("D0", "D2"), true_K = if (tag == "tf0") 10 else NA_real_,
              rule_K = sapply(c("D0", "D2"), function(dn) rule(tag, dn)),
              heldout_K = sapply(c("D0", "D2"), function(dn) ho(tag, dn))))))
  hl = e3[, sprintf("%s %s: %s", dgp, design, paste(sprintf("%.3f", heldout), collapse = ", ")), list(dgp, design)]$V1
  xh.table("table-13", "Table 13. E3: number of classes selected by the restored BLM (2022) rule and by a held-out likelihood",
           d, 0, labels = c(dgp = "DGP", true_K = "True K", rule_K = "BLM (2022) rule", heldout_K = "Held-out likelihood"),
           notes = sprintf(paste("Merged classes: a discrete DGP with five classes obtained by merging adjacent classes of the authors' model.",
                                 "The held-out likelihood is evaluated at K in {%s}; mean held-out log likelihood per mover at these K: %s."),
                           paste(xh.Ks(), collapse = ", "), paste(hl, collapse = "; ")))
}

xh.table14 <- function() {
  k = c("var_alpha", "var_psi", "resid", "corr")
  dl = c("0" = "Discrete (tau_w=0)", "1" = "Continuous (tau_w=1)")
  d = rbindlist(lapply(c(0, 1), function(tw) {
    cells = lapply(xh.Ls(), function(L) xh.cell(sprintf("E3w-tw%g-D0-L%02d-r01", tw, L)))
    rbind(cbind(xh.row(cells[[1]]$truth, k, dgp = dl[[as.character(tw)]], L = NA_real_), heldout = NA_real_),
          rbindlist(lapply(seq_along(cells), function(i)
            cbind(xh.row(cells[[i]]$blm$fun, k, dgp = dl[[as.character(tw)]], L = xh.Ls()[i]), heldout = cells[[i]]$heldout$loglik))))
  }))
  paper = data.table(dgp = "Paper, Table III", L = c(3, 9), var_alpha = c(13.5, 53.3), var_psi = c(13.4, 3.5),
                     resid = c(60.8, 30.1), corr = c(45.4, 48.2), heldout = NA_real_)
  xh.table("table-14", "Table 14. E3: decomposition by number of worker types L, against the truth and the paper's Table III (D0, K = 10, x100)",
           rbind(d, paper), c(0, 2, 2, 2, 2, 3), labels = c(dgp = "DGP", L = "L (empty: truth)", heldout = "Held-out log lik."),
           notes = "Held-out log likelihood: mean per held-out mover. One replication per cell.")
}

# ---- Section 3.3.4: E4 ---------------------------------------------------------------------------------

xh.table15 <- function() {
  k = c("var_alpha", "var_psi", "corr", "r2_gap")
  rows = list(cbind(xh.row(xh.cell("E4-pi0.1-D0-r01")$truth, k, pi = NA_real_, design = "", estimator = "Truth"), dest_wrong = NA_real_))
  for (pd in c(0.1, 0.3)) for (dn in c("D0", "D2")) {
    cl = xh.cell(sprintf("E4-pi%g-%s-r01", pd, dn))
    rows[[length(rows) + 1]] = cbind(xh.row(cl$blm_p1$fun, k, pi = pd, design = dn, estimator = "Period-1 classes (baseline)"), dest_wrong = 100 * cl$dest_mislabel$p1)
    rows[[length(rows) + 1]] = cbind(xh.row(cl$blm_p2$fun, k, pi = pd, design = dn, estimator = "Period-specific classes"), dest_wrong = 100 * cl$dest_mislabel$p2)
    if (!is.null(cl$blm_true))
      rows[[length(rows) + 1]] = cbind(xh.row(cl$blm_true$fun, k, pi = pd, design = dn, estimator = "True period-specific classes"), dest_wrong = NA_real_)
  }
  d = rbindlist(rows); setcolorder(d, c("pi", "design", "estimator"))
  xh.table("table-15", "Table 15. E4: period-1 against period-specific classification when firms drift between classes (x100)",
           d, c(1, 2, 2, 2, 2, 1), labels = c(pi = "&pi;", dest_wrong = "Dest. class wrong (%)"),
           notes = "Dest. class wrong: share of movers whose destination label differs from their true period-2 class; it combines classification error and drift. One replication per cell.")
}

# ---- all of them ------------------------------------------------------------------------------------

report.exhibits <- function() {
  out = xh.dir()
  if (ext.done("setup")) { st = ext.load("setup"); ext.lognormal.par <<- list(mu = st$lognormal$mu, sd = st$lognormal$sd) }
  try1 = function(what, f) tryCatch(f(), error = function(e) { flog.error("[exhibits] %s: %s", what, conditionMessage(e)); NULL })
  e2a = try1("E2a results", xh.e2a.data); e3 = try1("E3 results", xh.e3f.data)
  tabs = list(
    try1("Table 1", xh.table01), try1("Table 2", xh.table02), try1("Table 3", xh.table03), try1("Table 4", xh.table04),
    try1("Table 5", xh.table05), try1("Table 6", xh.table06), try1("Table 7", xh.table07),
    if (!is.null(e2a)) try1("Table 9", function() xh.table09(e2a)),
    try1("Table 10", xh.table10), try1("Table 11", xh.table11),
    if (!is.null(e3)) try1("Table 12", function() xh.table12(e3)), if (!is.null(e3)) try1("Table 13", function() xh.table13(e3)),
    try1("Table 14", xh.table14), try1("Table 15", xh.table15))
  tabs = Filter(Negate(is.null), unlist(lapply(tabs, function(x) if (!is.null(x$file)) list(x) else x), recursive = FALSE))
  if (!is.null(e2a)) try1("Figure 2", function() xh.figure02(e2a))
  if (!is.null(e3))  try1("Figure 3", function() xh.figure03(e3))
  md = c("# Tables and figures of the report", "",
         sprintf("Built by `report.exhibits()` from the results in `%s` on %s. Shares of Var(y), correlations and effects are x100.",
                 local_opts$wdir, format(Sys.Date())),
         "Figure 1 is reproduced from BLM (2019), Figure 2, and Table 8 lists the DGP switches of `inst/ext/ext-dgp.R`; neither is computed.", "")
  for (x in tabs) {
    fwrite(x$data, file.path(out, paste0(x$file, ".csv")))
    md = c(md, xh.markdown(x))
    if (x$file == "table-09") md = c(md, "### Figure 2. E2a: estimated against true mean reallocation effect as the scale of complementarity varies", "", "![Figure 2](figure-02.png)", "")
    if (x$file == "table-12") md = c(md, "### Figure 3. E3: estimated firm share against the number of classes K", "", "![Figure 3](figure-03.png)", "")
  }
  writeLines(md, file.path(out, "exhibits.md"), useBytes = TRUE)
  flog.info("[exhibits] %i tables and 2 figures written to %s", length(tabs), out)
  invisible(tabs)
}

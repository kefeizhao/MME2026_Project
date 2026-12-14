# =============================================================================
# Extensions: estimators (wrappers around the authors' blmrep functions) and choice of K and L
# =============================================================================

# EM control: the package's main settings (server.static.mixture.d2003.estimate) with the
# Monte Carlo numbers of starts and iterations from local_opts$ext$em
ext.ctrl <- function(opts) {
  em.control(nplot = 1000, ncat = 1e6, tol = 1e-7, dprior = 1.001, fixb = TRUE,
             sd_floor = 1e-7, posterior_reg = 1e-8,
             est_rep = opts$em$est_rep, est_nbest = opts$em$est_nbest, maxiter = opts$em$maxiter,
             sdata_subsample = 0.1, vdec_sim_size = opts$vdec_sim_size,
             file_backup_prefix = file.path(tempdir(), sprintf("ext-bu-%i", Sys.getpid())))
}

ext.make.cluster <- function(n) {
  if (n <= 1) return(NA)
  cl = makeCluster(n)
  clusterEvalQ(cl, suppressMessages(require(mme2026)))
  cl
}

ext.stop.cluster <- function(cl) if (!any(is.na(cl))) try(stopCluster(cl), silent = TRUE)

# ---- classification of firms ------------------------------------------------------------------
# k-means on the cdf of stayers' earnings at 20 points, weighted by firm size (as the package).
# Also returns the BLM (2022) noise level V_h of the firm moments: the package's line computing it
# (R/clustering.R, line 188) is commented out because it uses the weights before defining them.
ext.classify <- function(sim, K, opts, y_var = "y1", nstart = opts$kmeans$nstart) {
  ms = grouping.getMeasures(sim, "ecdf", Nw = 20, y_var = y_var)
  gr = grouping.classify.once(ms, k = K, nstart = nstart, iter.max = opts$kmeans$iter.max,
                              step = max(1, round(nstart / 10)))
  list(map = gr$best_cluster, Q = sum(gr$kres$withinss) / ms$N, ms = ms)
}

# V_h = (1/N) sum_j sum_d Var(F_j(y_d)) * n_j / Nw, the expected k-means objective due to noise alone.
# Var(F_j) is estimated by F(1-F)/(n-1); firms with one stayer get the average of the others.
ext.noise.Vh <- function(ms) {
  rs = copy(ms$rs)
  n = ms$W[match(rs$f1, ms$fids)]
  rs[, n := n]
  rs[, term := ifelse(n >= 2, cdf * (1 - cdf) * n / (n - 1), NA_real_)]
  fill = rs[n >= 2, mean(term), s]
  rs[is.na(term), term := fill$V1[match(s, fill$s)]]
  sum(rs$term) / (ms$N * ms$Nw)
}

# relabel classes by mean of stayers' period-1 earnings (as cluster.order does)
ext.order.map <- function(sim, map) {
  d = sim$sdata[, list(f1, y1)][, j := as.integer(map[f1])]
  o = d[, list(m = mean(y1)), j][order(j)]
  rk = rank(o$m)
  newlab = rk[match(as.integer(map), o$j)]
  structure(as.integer(newlab), names = names(map))
}

ext.set.classes <- function(sim, map1, map2 = map1) {
  sim$sdata[, j1 := as.integer(map1[f1])][, j2 := j1]
  sim$jdata[, j1 := as.integer(map1[f1])][, j2 := as.integer(map2[f2])]
  invisible(sim)
}

ext.true.map <- function(sim, period = 1) {
  col = if (period == 1) "l" else "l2"
  structure(sim$firms[[col]], names = sim$firms$f)
}

# ---- the BLM mixture -------------------------------------------------------------------------
ext.fit.blm <- function(sim, L, opts, cl) {
  t0 = Sys.time()
  res = m2.mixt.estimate.all(list(sdata = sim$sdata, jdata = sim$jdata), nk = L, ext.ctrl(opts), cl)
  list(model = res$model, likm = res$model$likm, connectedness = res$connectedness,
       reps = res$second_stage_reps, minutes = as.numeric(difftime(Sys.time(), t0, units = "mins")),
       vdec_package = res$vdec$cc)
}

# all the summaries of a fit that the report needs
ext.summarize.fit <- function(fit, sim, map, truth, nk_true, nf_true) {
  fit$fun = ext.model.functionals(fit$model)
  fit$types = ext.type.metrics(fit$model, sim$jdata, nk_true)
  if (!is.null(map)) fit$class = ext.class.metrics(sim, map)
  if (!is.null(fit$class$perm) && !is.null(fit$types$perm) && fit$model$nf == nf_true && fit$model$nk == nk_true)
    fit$cellmean = ext.cellmean.error(fit$model, truth$A1, truth$W, fit$class$perm, fit$types$perm)
  fit
}

# BLM with k-means classes; returns the fit, its summaries and the classification
ext.est.blm.kmeans <- function(sim, K, L, opts, cl, truth, nk_true = 6, nf_true = 10, cls = NULL) {
  if (is.null(cls)) cls = ext.classify(sim, K, opts)
  map = ext.order.map(sim, cls$map)
  ext.set.classes(sim, map)
  fit = ext.fit.blm(sim, L, opts, cl)
  fit = ext.summarize.fit(fit, sim, map, truth, nk_true, nf_true)
  fit$Q = cls$Q
  fit$map = map
  fit
}

# BLM with the true classes (period-2 classes for movers' destinations when there is drift)
ext.est.blm.true <- function(sim, L, opts, cl, truth, nk_true = 6, nf_true = 10) {
  map1 = ext.true.map(sim, 1); map2 = ext.true.map(sim, 2)
  ext.set.classes(sim, map1, map2)
  fit = ext.fit.blm(sim, L, opts, cl)
  fit = ext.summarize.fit(fit, sim, map1, truth, nk_true, nf_true)
  fit
}

# ---- mixture of mixtures (BLM 2019, Table III, panel D), started from a normal fit ------------------------
ext.fit.mixmix <- function(sim, model_normal, opts, nm = 3) {
  t0 = Sys.time()
  mm = model_normal
  mm$S1 = 0.9 * mm$S1 + 0.1 * mean(mm$S1)
  mm$S2 = 0.9 * mm$S2 + 0.1 * mean(mm$S2)
  model_np = m2.mixt.np.new.from.ns(mm, nm)
  ctrl = em.control(tol = 1e-6, fixb = FALSE, dprior = 1.001, ncat = 1e6, posterior_reg = 1e-7, sd_floor = 1e-6,
                    maxiter = opts$em$maxiter, sdata_subsample = 0.1)
  res = m2.mixt.np.movers.estimate(sim$jdata, model_np, ctrl)
  res$model$pk0 = res$model$pk0[1,,]
  sim$sdata[, sample := rank(runif(.N)) / .N <= ctrl$sdata_subsample, j1]
  res = m2.mixt.np.stayers.estimate(sim$sdata[sample == 1], res$model, ctrl)
  list(model = res$model, minutes = as.numeric(difftime(Sys.time(), t0, units = "mins")),
       fun = ext.model.functionals(res$model))
}

# ---- choice of K: BLM (2022) rule ----------------------------------------------------------------
ext.blm22.rule <- function(sim, Kgrid, opts, gamma = 1) {
  ms = grouping.getMeasures(sim, "ecdf", Nw = 20, y_var = "y1")
  Vh = ext.noise.Vh(ms)
  Q = sapply(Kgrid, function(K) {
    gr = grouping.classify.once(ms, k = K, nstart = opts$rule$nstart, iter.max = opts$kmeans$iter.max,
                                step = max(1, round(opts$rule$nstart / 10)))
    sum(gr$kres$withinss) / ms$N
  })
  ok = which(Q <= gamma * Vh)
  list(K_hat = if (length(ok)) Kgrid[min(ok)] else max(Kgrid), Q = Q, Kgrid = Kgrid, Vh = Vh, gamma = gamma)
}

# ---- choice of K and L: held-out likelihood of movers -------------------------------------------
# classes must already be set in sim (j1, j2); movers are split by worker
ext.heldout <- function(sim, L, opts, cl, frac = 0.8, seed = 1) {
  set.seed(seed)
  test = runif(nrow(sim$jdata)) > frac
  sim_tr = list(sdata = sim$sdata, jdata = sim$jdata[!test])
  fit = ext.fit.blm(sim_tr, L, opts, cl)
  list(loglik = ext.heldout.loglik(fit$model, sim$jdata[test]), n_test = sum(test), minutes = fit$minutes)
}

# ---- period-specific classification (E4) -----------------------------------------------------
# k-means on period-2 stayers' earnings; labels matched to period-1 labels by maximizing the
# number of stayers in firms keeping their label
ext.period2.map <- function(sim, map1, K, opts) {
  cls2 = ext.classify(sim, K, opts, y_var = "y2")
  map2 = cls2$map
  d = sim$sdata[, list(f1)][, `:=`(a = as.integer(map2[f1]), b = as.integer(map1[f1]))]
  tab = as.matrix(xtabs(~ factor(a, 1:K) + factor(b, 1:K), d))
  perm = ext.assign(tab)
  structure(perm[as.integer(map2)], names = names(map2))
}

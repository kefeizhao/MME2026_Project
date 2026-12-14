# =============================================================================
# Extensions: one server function per block, as in inst/server/estimation-static.r
# =============================================================================
#
# Each "cell" (extension x DGP x design x replication) is saved to <wdir>/ext/<id>.rds as soon as it is
# done, and skipped if it already exists, so a stopped run resumes where it left off.
# Data seeds depend only on (DGP, design, replication): E1's D0 panel is the same as E3's tau=0 D0
# panel and E2a's lambda=1 panel.
# Every cell runs exactly the estimators whose results the report shows (the table each block feeds is
# given in its header).

ext.dir <- function() {
  d = if (!is.null(local_opts$ext$outdir)) local_opts$ext$outdir else file.path(local_opts$wdir, "ext")
  dir.create(d, showWarnings = FALSE, recursive = TRUE); d
}
ext.path <- function(id) file.path(ext.dir(), paste0(id, ".rds"))
ext.done <- function(id) file.exists(ext.path(id))
ext.save <- function(id, x) { saveRDS(x, ext.path(id)); flog.info("[ext] saved %s", id) }
ext.load <- function(id) readRDS(ext.path(id))

ext.seed <- function(...) {
  v = utf8ToInt(paste(..., sep = "|"))
  as.integer((sum(as.numeric(v) * seq_along(v)^1.5) * 104729) %% 2147483647)
}

ext.opts <- function() local_opts$ext
`%||%` <- function(a, b) if (is.null(a) || length(a) == 0) b else a

ext.base.model <- function() {
  if (!exists(".ext_base_model", envir = globalenv()))
    assign(".ext_base_model", ext.load.truth.model(), envir = globalenv())
  get(".ext_base_model", envir = globalenv())
}

ext.design <- function(name) ext.designs()[[name]]

ext.sizes <- function(sim) list(stayers = nrow(sim$sdata), movers = nrow(sim$jdata), firms = nrow(sim$firms),
                                stayers_per_firm = nrow(sim$sdata) / nrow(sim$firms),
                                mover_spells_per_firm = 2 * nrow(sim$jdata) / nrow(sim$firms),
                                firms_ge10 = mean(sim$firms$size >= 10), firms_ge50 = mean(sim$firms$size >= 50))

ext.slim.fit <- function(fit) { fit$model$second_stage_reps_all = NULL; fit }

ext.try <- function(expr, what) tryCatch(expr, error = function(e) {
  flog.error("[ext] %s failed: %s", what, conditionMessage(e)); list(error = conditionMessage(e)) })

# ---- setup: calibrate firm sizes; the truth of the authors' model (Tables 2-4) -------------------
server.ext.setup <- function() {
  ext.dir()
  if (!ext.done("setup")) {
    ln = ext.calibrate.lognormal()
    m = ext.base.model()
    dgp = ext.dgp(m)
    out = list(lognormal = ln,
               truth_D0 = ext.truth(dgp, ext.design("D0")),
               truth_D3 = ext.truth(dgp, ext.design("D3u")),
               describe = ext.describe.truth(dgp, ext.design("D3u")),
               type_order_stored = m$type_order_stored,
               skewed_shape = { set.seed(3); z = ext.draw.eps(2e6, "skewed"); c(skew = mean(z^3), kurt = mean(z^4)) },
               t5_shape = { set.seed(3); z = ext.draw.eps(2e6, "t5"); c(skew = mean(z^3), kurt = mean(z^4)) })
    ext.save("setup", out)
  }
  st = ext.load("setup")
  ext.lognormal.par <<- list(mu = st$lognormal$mu, sd = st$lognormal$sd)
  flog.info("[ext] lognormal sizes: mu=%.3f sd=%.3f mean=%.2f ge10=%.3f ge50=%.3f",
            st$lognormal$mu, st$lognormal$sd, st$lognormal$mean, st$lognormal$ge10, st$lognormal$ge50)
  invisible(st)
}

# ---- C0: Monte Carlo EM settings against the saved full-settings fit (Table 5) -------------------
server.ext.calibrate <- function() {
  id = "C0-calibration"; if (ext.done(id)) return(invisible())
  opts = ext.opts()
  sim  = server.static.data()
  grps = res.load("m2-mixt-d2003-groups")
  sim  = grouping.append(sim, grps$best_cluster)
  full = res.load("m2-mixt-d2003-main-fixb")
  cl = ext.make.cluster(local_opts$cpu_count)
  set.seed(87954352)
  red = ext.fit.blm(sim, 6, opts, cl)
  ext.stop.cluster(cl)
  m = ext.base.model()
  ss = nrow(sim$sdata) / (nrow(sim$sdata) + nrow(sim$jdata))
  truth = ext.functionals(ext.cells.truth(ext.dgp(m)), ss)
  ext.save(id, list(full = ext.model.functionals(full$model), reduced = ext.model.functionals(red$model),
                    truth = truth, lik_full = full$model$likm, lik_reduced = red$likm,
                    minutes_reduced = red$minutes, settings = opts$em))
}

# ---- E1: information per firm (Tables 3, 4, 6, 7) -------------------------------------------------
# D3u (Swedish counts with equal firm sizes) enters the report only through its size (Table 4) and AKM
# (Table 6), so BLM is not fitted on it.
server.ext.e1 <- function(designs = c("D0", "D2", "D3u", "D3")) {
  opts = ext.opts(); m = ext.base.model(); dgp = ext.dgp(m)
  cl = ext.make.cluster(local_opts$cpu_count)
  for (r in 1:opts$nrep) for (dn in designs) {
    id = sprintf("E1-%s-r%02d", dn, r); if (ext.done(id)) next
    flog.info("[ext] ===== %s =====", id)
    des = ext.design(dn)
    sim = ext.simulate(dgp, des, ext.seed(dgp$name, dn, r))
    truth = ext.truth(dgp, des)
    out = list(id = id, ext = "E1", design = dn, rep = r, dgp = dgp$name, sizes = ext.sizes(sim),
               truth = truth[setdiff(names(truth), c("A1", "W"))])
    if (dn != "D3u") {
      out$blm      = ext.try(ext.slim.fit(ext.est.blm.kmeans(sim, 10, 6, opts, cl, truth)), "blm kmeans")
      out$blm_true = ext.try(ext.slim.fit(ext.est.blm.true(sim, 6, opts, cl, truth)), "blm true classes")
    }
    out$akm = ext.try(ext.akm(sim, opts$akm_probes), "akm")
    ext.save(id, out)
  }
  ext.stop.cluster(cl)
}

# ---- E2a: scale of the complementarities (Table 9, Figure 2; lambda = 1 is E1) ----------------------
server.ext.e2a <- function(lambdas = c(-1, 0, 2), designs = c("D0", "D3")) {
  opts = ext.opts(); m = ext.base.model()
  cl = ext.make.cluster(local_opts$cpu_count)
  for (r in 1:opts$nrep) for (lam in lambdas) for (dn in designs) {
    id = sprintf("E2a-lam%g-%s-r%02d", lam, dn, r); if (ext.done(id)) next
    flog.info("[ext] ===== %s =====", id)
    dgp = ext.dgp(m, lambda = lam); des = ext.design(dn)
    sim = ext.simulate(dgp, des, ext.seed(dgp$name, dn, r))
    truth = ext.truth(dgp, des)
    out = list(id = id, ext = "E2a", lambda = lam, design = dn, rep = r, dgp = dgp$name, sizes = ext.sizes(sim),
               truth = truth[setdiff(names(truth), c("A1", "W"))])
    out$blm      = ext.try(ext.slim.fit(ext.est.blm.kmeans(sim, 10, 6, opts, cl, truth)), "blm kmeans")
    out$blm_true = ext.try(ext.slim.fit(ext.est.blm.true(sim, 6, opts, cl, truth)), "blm true classes")
    out$akm = ext.try(ext.akm(sim, opts$akm_probes), "akm")
    ext.save(id, out)
  }
  ext.stop.cluster(cl)
}

# ---- E2b: non-normal earnings within cells (Table 10) -------------------------------------------
# The normal model with L = 7 is reported for the skewed shape in D0 only (cells listed in with_L7).
server.ext.e2b <- function(shapes = c("skewed", "t5"), designs = c("D0", "D3"), with_L7 = c("skewed-D0")) {
  opts = ext.opts(); m = ext.base.model()
  cl = ext.make.cluster(local_opts$cpu_count)
  for (r in 1:opts$nrep) for (sh in shapes) for (dn in designs) {
    id = sprintf("E2b-%s-%s-r%02d", sh, dn, r); if (ext.done(id)) next
    flog.info("[ext] ===== %s =====", id)
    dgp = ext.dgp(m, shape = sh); des = ext.design(dn)
    sim = ext.simulate(dgp, des, ext.seed(dgp$name, dn, r))
    truth = ext.truth(dgp, des)
    out = list(id = id, ext = "E2b", shape = sh, design = dn, rep = r, dgp = dgp$name, sizes = ext.sizes(sim),
               truth = truth[setdiff(names(truth), c("A1", "W"))],
               class_skew = rbind(sim$sdata[, list(y1, l = j1true)], sim$jdata[, list(y1, l = j1true)])[
                 , list(skew = mean((y1 - mean(y1))^3) / sd(y1)^3, kurt = mean((y1 - mean(y1))^4) / var(y1)^2), l][order(l)])
    cls = ext.classify(sim, 10, opts)
    out$blm6 = ext.try(ext.slim.fit(ext.est.blm.kmeans(sim, 10, 6, opts, cl, truth, cls = cls)), "blm L=6")
    if (paste(sh, dn, sep = "-") %in% with_L7)
      out$blm7 = ext.try(ext.slim.fit(ext.est.blm.kmeans(sim, 10, 7, opts, cl, truth, cls = cls)), "blm L=7")
    if (is.null(out$blm6$error)) {
      ext.set.classes(sim, out$blm6$map)
      out$mixmix = ext.try(ext.fit.mixmix(sim, out$blm6$model, opts), "mixture of mixtures")
    }
    ext.save(id, out)
  }
  ext.stop.cluster(cl)
}

# ---- E2c: Shimer-Smith sorting model (Table 11) ---------------------------------------------------
# opts$e2c_solve: iterations of the equilibrium solver (default 10,000 and 8,000, the values of the run)
ext.shimersmith.one <- function(rho, fsize, rsq, opts, cl, seed, nworkers = 5e5) {
  sv = opts$e2c_solve %||% list(maxiter = 10000, enditer = 8000)
  p = mme2026:::initp(b = 0.3, c = 0, sz = 1, nx = 6, ny = 10)
  p$pf = function(x, y, z = 0, p) (0.5 * x^p$rho + 0.5 * y^p$rho)^(1 / p$rho) + p$ay
  p$ay = 0.7; p$rho = rho; p$fsize = fsize
  set.seed(seed)
  model = shimersmith.solve.otj(p, maxiter = sv$maxiter, enditer = sv$enditer)
  model$wage = model$wage + 1
  cdata = shimersmith.simulate.otj(model, p, nworkers, rsq = rsq)
  cdata[, f1 := paste(f1)][, f2 := paste(f2)]
  setnames(cdata, "x", "k"); cdata[, x := 1L]
  sim = list(sdata = cdata[mover == 0], jdata = cdata[mover > 0])
  sim$firms = rbind(sim$sdata[, list(f = f1, l = t1)], sim$jdata[, list(f = f1, l = t1)],
                    sim$jdata[, list(f = f2, l = t2)])[, list(l = l[1]), f]
  sim$firms = merge(sim$firms, sim$sdata[, list(size = .N), list(f = f1)], by = "f", all.x = TRUE)
  sim$firms[is.na(size), size := 0L]
  sim$firms = sim$firms[size > 0]
  sim$sdata = sim$sdata[f1 %in% sim$firms$f]
  sim$jdata = sim$jdata[f1 %in% sim$firms$f & f2 %in% sim$firms$f]
  # truth: decomposition with true worker and firm types (sample cells)
  d = rbind(sim$sdata[, list(l = t1, k, y1, s = 1L)], sim$jdata[, list(l = t1, k, y1, s = 0L)])
  cells = d[, list(ps = sum(s), pm = sum(1L - s), mu = mean(y1), v = mean((y1 - mean(y1))^2)), list(l, k)]
  cells[, `:=`(fe = l, we = k)][, cell := .I]
  tf = ext.functionals(cells, mean(d$s), quantiles = FALSE)
  # estimate: k-means (K = 10), mixture (L = 6)
  cls = ext.classify(sim, 10, opts)
  map = ext.order.map(sim, cls$map)
  ext.set.classes(sim, map)
  fit = ext.fit.blm(sim, 6, opts, cl)
  fit$fun = ext.model.functionals(fit$model)
  fit$types = ext.type.metrics(fit$model, sim$jdata, 6)
  fit$class = ext.class.metrics(sim, map)
  list(rho = rho, fsize = fsize, rsq = rsq, truth = tf, fit = ext.slim.fit(fit),
       sizes = list(stayers = nrow(sim$sdata), movers = nrow(sim$jdata), firms = nrow(sim$firms)))
}

server.ext.e2c <- function() {
  opts = ext.opts()
  cl = ext.make.cluster(local_opts$cpu_count)
  cells = list(list(name = "PAM-authors", rho = -3, fsize = 50, rsq = 0.9),
               list(name = "NAM-authors", rho = 3, fsize = 50, rsq = 0.9),
               list(name = "PAM-small",   rho = -3, fsize = 13.7, rsq = 0.75),
               list(name = "NAM-small",   rho = 3, fsize = 13.7, rsq = 0.75))
  for (r in 1:opts$nrep) for (cc in cells) {
    id = sprintf("E2c-%s-r%02d", cc$name, r); if (ext.done(id)) next
    flog.info("[ext] ===== %s =====", id)
    out = ext.try(ext.shimersmith.one(cc$rho, cc$fsize, cc$rsq, opts, cl, ext.seed("E2c", cc$name, r),
                                      nworkers = opts$e2c_nworkers %||% 5e5), "shimer-smith")
    out$id = id; out$ext = "E2c"; out$cellname = cc$name; out$rep = r
    ext.save(id, out)
  }
  ext.stop.cluster(cl)
}

# ---- E3: discrete or continuous; choice of K and L (Tables 12-14, Figure 3) -----------------------
server.ext.e3 <- function() {
  opts = ext.opts(); m = ext.base.model()
  cl = ext.make.cluster(local_opts$cpu_count)
  for (r in 1:opts$nrep) {
    # firm side: (discrete, continuous, continuous with a firm effect) x design, all K on the same panel
    fdgps = list(list(tf = 0, eta = 0), list(tf = 1, eta = 0), list(tf = 1, eta = opts$eta_sd))
    for (fg in fdgps) for (dn in c("D0", "D2")) {
      tf = fg$tf; eta = fg$eta; tag = sprintf("tf%g%s", tf, ifelse(eta > 0, sprintf("-eta%g", eta), ""))
      dgp = ext.dgp(m, tau_f = tf, eta_sd = eta); des = ext.design(dn)
      sim = NULL
      truth = ext.truth(dgp, des)
      for (K in opts$K_grid) {
        id = sprintf("E3f-%s-%s-K%02d-r%02d", tag, dn, K, r); if (ext.done(id)) next
        flog.info("[ext] ===== %s =====", id)
        if (is.null(sim)) sim = ext.simulate(dgp, des, ext.seed(dgp$name, dn, r))
        out = list(id = id, ext = "E3f", tau_f = tf, eta_sd = eta, design = dn, K = K, rep = r, dgp = dgp$name,
                   sizes = ext.sizes(sim), truth = truth[setdiff(names(truth), c("A1", "W"))])
        out$blm = ext.try(ext.slim.fit(ext.est.blm.kmeans(sim, K, 6, opts, cl, truth)), "blm kmeans")
        if (is.null(out$blm$error)) {
          ext.set.classes(sim, out$blm$map)
          out$heldout = ext.try(ext.heldout(sim, 6, opts, cl, seed = ext.seed("ho", id)), "held-out")
        }
        ext.save(id, out)
      }
      id = sprintf("E3rule-%s-%s-r%02d", tag, dn, r)
      if (!ext.done(id)) {
        if (is.null(sim)) sim = ext.simulate(dgp, des, ext.seed(dgp$name, dn, r))
        ext.save(id, list(id = id, ext = "E3rule", tau_f = tf, eta_sd = eta, design = dn, rep = r,
                          rule = ext.try(ext.blm22.rule(sim, opts$rule$Kgrid, opts), "BLM22 rule")))
      }
    }
    # true K = 5 (merged classes): the BLM (2022) rule
    for (dn in c("D0", "D2")) {
      id = sprintf("E3rule-K5-%s-r%02d", dn, r); if (ext.done(id)) next
      dgp = ext.dgp(m, merge = TRUE); des = ext.design(dn)
      sim = ext.simulate(dgp, des, ext.seed(dgp$name, dn, r))
      ext.save(id, list(id = id, ext = "E3rule", tau_f = NA, K_true = 5, design = dn, rep = r,
                        rule = ext.try(ext.blm22.rule(sim, opts$rule$Kgrid, opts), "BLM22 rule")))
    }
    # worker side: tau_w x L (K = 10 k-means classes), D0
    for (tw in opts$tau) {
      dgp = ext.dgp(m, tau_w = tw); des = ext.design("D0")
      sim = NULL; cls = NULL
      truth = ext.truth(dgp, des)
      for (L in opts$L_grid) {
        id = sprintf("E3w-tw%g-D0-L%02d-r%02d", tw, L, r); if (ext.done(id)) next
        flog.info("[ext] ===== %s =====", id)
        if (is.null(sim)) { sim = ext.simulate(dgp, des, ext.seed(dgp$name, "D0", r)); cls = ext.classify(sim, 10, opts) }
        out = list(id = id, ext = "E3w", tau_w = tw, design = "D0", L = L, rep = r, dgp = dgp$name,
                   sizes = ext.sizes(sim), truth = truth[setdiff(names(truth), c("A1", "W"))])
        out$blm = ext.try(ext.slim.fit(ext.est.blm.kmeans(sim, 10, L, opts, cl, truth, cls = cls)), "blm kmeans")
        if (is.null(out$blm$error)) {
          ext.set.classes(sim, out$blm$map)
          out$heldout = ext.try(ext.heldout(sim, L, opts, cl, seed = ext.seed("ho", id)), "held-out")
        }
        ext.save(id, out)
      }
    }
  }
  ext.stop.cluster(cl)
}

# ---- E4: firms that change class between periods (Table 15) ---------------------------------------
# BLM with the true period-specific classes is reported for pi = 0.3 in D2 only (cells in with_true).
server.ext.e4 <- function(pis = c(0.1, 0.3), designs = c("D0", "D2"), with_true = c("0.3-D2")) {
  opts = ext.opts(); m = ext.base.model()
  cl = ext.make.cluster(local_opts$cpu_count)
  for (r in 1:opts$nrep) for (pd in pis) for (dn in designs) {
    id = sprintf("E4-pi%g-%s-r%02d", pd, dn, r); if (ext.done(id)) next
    flog.info("[ext] ===== %s =====", id)
    dgp = ext.dgp(m, pi_drift = pd); des = ext.design(dn)
    sim = ext.simulate(dgp, des, ext.seed(dgp$name, dn, r))
    truth = ext.truth(dgp, des)
    out = list(id = id, ext = "E4", pi = pd, design = dn, rep = r, dgp = dgp$name, sizes = ext.sizes(sim),
               truth = truth[setdiff(names(truth), c("A1", "W"))],
               drifted_firms = mean(sim$firms$l != sim$firms$l2),
               drifted_movers = mean(sim$jdata$j2true != sim$jdata$j2true_p1))
    cls  = ext.classify(sim, 10, opts)
    map1 = ext.order.map(sim, cls$map)
    # (1) baseline: one classification from period 1, used in both periods
    out$blm_p1 = ext.try(ext.slim.fit(ext.est.blm.kmeans(sim, 10, 6, opts, cl, truth, cls = cls)), "blm period-1 classes")
    # (2) period-specific classification (period-2 labels matched to period-1 labels)
    map2 = ext.try(ext.period2.map(sim, map1, 10, opts), "period-2 classification")
    ok2 = !is.list(map2)
    if (ok2) {
      out$blm_p2 = ext.try({
        ext.set.classes(sim, map1, map2)
        fit = ext.fit.blm(sim, 6, opts, cl)
        fit = ext.summarize.fit(fit, sim, map1, truth, 6, 10)
        fit$p2_class = ext.class.metrics(sim, map2, true_col = "l2")
        ext.slim.fit(fit)
      }, "blm period-specific classes")
    }
    # (3) infeasible benchmark: true period-specific classes
    if (paste(pd, dn, sep = "-") %in% with_true)
      out$blm_true = ext.try(ext.slim.fit(ext.est.blm.true(sim, 6, opts, cl, truth)), "blm true classes")
    # share of movers whose destination class is wrong, labels mapped with the period-1 permutation
    perm1 = out$blm_p1$class$perm
    if (!is.null(perm1)) {
      out$dest_mislabel = list(p1 = mean(perm1[map1[sim$jdata$f2]] != sim$jdata$j2true),
                               p2 = if (ok2) mean(perm1[map2[sim$jdata$f2]] != sim$jdata$j2true) else NA)
    }
    ext.save(id, out)
  }
  ext.stop.cluster(cl)
}

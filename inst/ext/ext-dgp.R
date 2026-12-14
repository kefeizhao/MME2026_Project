# =============================================================================
# Extensions to the static model of BLM (2019): data-generating processes
# =============================================================================
#
# Conventions of the authors' package (blmrep), kept here:
#   - in model objects, k indexes worker TYPES (nk of them) and l indexes firm CLASSES (nf);
#   - A1[l,k], S1[l,k]: mean and sd of period-1 log earnings; A2, S2: period 2 (movers' destination);
#   - pk0[1,l,k]: type shares of stayers in class l;  pk1[l1 + nf*(l2-1), k]: type shares of movers l1 -> l2;
#   - NNs[l]: stayers per class, stored for the 10% estimation subsample; NNm[l1,l2]: movers per flow.
#   - in data, k = true type, j1/j2 = classes used by the estimator, f1/f2 = firm ids.
#
# A DGP is the authors' model plus the switches of the report's Table 8:
#   lambda   scale of the interaction in cell means (1 = authors' model)        E2a
#   shape    distribution of earnings within a cell ("normal" = authors')      E2b
#   tau_f    continuity of firm heterogeneity (0 = discrete classes)            E3
#   tau_w    continuity of worker heterogeneity (0 = discrete types)            E3
#   pi_drift probability that a firm changes class between periods (0 = none)   E4
#   eta_sd   sd of a permanent firm effect within classes (0 = none)            E3
# and an optional merge of adjacent classes (true K = 5) for the K-selection check.

# ---- the authors' model, with types relabelled by mean earnings ------------------------------
ext.load.truth.model <- function(file = "inst/m2-mixt-y2003-main-fixb.rkiv") {
  e = new.env(); load(file, e)
  m = e$value$model
  nk = m$nk; nf = m$nf
  # population weights of stayers' cells, to order types by mean log earnings as in the paper
  w = m$pk0[1,,] * spread(m$NNs/sum(m$NNs), 2, nk)
  o = order(colSums(w * m$A1) / colSums(w))
  m$A1 = m$A1[, o]; m$A2 = m$A2[, o]; m$S1 = m$S1[, o]; m$S2 = m$S2[, o]
  m$pk0 = m$pk0[, , o, drop = FALSE]; m$pk1 = m$pk1[, o]
  m$type_order_stored = o          # stored label of each relabelled type
  m
}

# ---- interaction of cell means: population-weighted additive projection ----------------------
# weights: period-1 cross-section with the Swedish composition (stayers 10 x NNs, movers NNm)
ext.cell.weights <- function(m, s_share = NULL) {
  nf = m$nf; nk = m$nk
  ps = m$pk0[1,,] * spread(m$NNs/sum(m$NNs), 2, nk)                     # stayers  (nf x nk)
  pm = array(0, c(nf, nk))
  for (l1 in 1:nf) for (l2 in 1:nf) pm[l1,] = pm[l1,] + m$NNm[l1,l2] * m$pk1[l1 + nf*(l2-1), ]
  pm = pm / sum(pm)
  if (is.null(s_share)) s_share = sum(10*m$NNs) / (sum(10*m$NNs) + sum(m$NNm))
  s_share * ps + (1 - s_share) * pm
}

ext.additive.fit <- function(M, W, tol = 1e-14) {
  # weighted least squares of M[l,k] on row and column dummies (backfitting); returns fitted matrix
  a = rep(0, ncol(M)); b = rep(0, nrow(M))
  for (it in 1:10000) {
    b_new = rowSums(W * (M - spread(a, 1, nrow(M)))) / rowSums(W)
    a_new = colSums(W * (M - spread(b_new, 2, ncol(M)))) / colSums(W)
    d = max(abs(a_new - a), abs(b_new - b)); a = a_new; b = b_new
    if (d < tol) break
  }
  spread(b, 2, ncol(M)) + spread(a, 1, nrow(M))
}

# ---- merge adjacent classes into a model with nf/2 classes (true K = 5 check) ------------------
ext.merge.classes <- function(m, groups = rep(1:5, each = 2)) {
  nf = m$nf; nk = m$nk; G = max(groups)
  n_s = m$pk0[1,,] * spread(m$NNs, 2, nk)                                   # stayer counts by cell
  mm = m; mm$nf = G
  A1 = A2 = S1 = S2 = array(0, c(G, nk)); q = array(0, c(G, nk)); NNs = rep(0, G)
  for (g in 1:G) {
    I = which(groups == g)
    w = n_s[I, , drop = FALSE]; ws = colSums(w)
    A1[g,] = colSums(w * m$A1[I,,drop=FALSE]) / ws
    A2[g,] = colSums(w * m$A2[I,,drop=FALSE]) / ws
    S1[g,] = sqrt(colSums(w * (m$S1[I,,drop=FALSE]^2 + m$A1[I,,drop=FALSE]^2)) / ws - A1[g,]^2)
    S2[g,] = sqrt(colSums(w * (m$S2[I,,drop=FALSE]^2 + m$A2[I,,drop=FALSE]^2)) / ws - A2[g,]^2)
    NNs[g] = sum(m$NNs[I]); q[g,] = ws / sum(ws)
  }
  NNm = array(0, c(G, G)); pk1 = array(0, c(G*G, nk))
  for (g1 in 1:G) for (g2 in 1:G) {
    I1 = which(groups == g1); I2 = which(groups == g2); acc = rep(0, nk)
    for (l1 in I1) for (l2 in I2) { acc = acc + m$NNm[l1,l2] * m$pk1[l1 + nf*(l2-1), ]; NNm[g1,g2] = NNm[g1,g2] + m$NNm[l1,l2] }
    pk1[g1 + G*(g2-1), ] = if (sum(acc) > 0) acc/sum(acc) else rep(1/nk, nk)
  }
  mm$A1 = A1; mm$A2 = A2; mm$S1 = S1; mm$S2 = S2
  mm$pk0 = array(q, c(1, G, nk)); mm$pk1 = pk1; mm$NNs = NNs; mm$NNm = NNm
  mm
}

# ---- build a DGP ------------------------------------------------------------------------------
ext.dgp <- function(m, lambda = 1, shape = "normal", tau_f = 0, tau_w = 0, pi_drift = 0,
                    eta_sd = 0, merge = FALSE, name = NULL) {
  if (merge) m = ext.merge.classes(m)
  W  = ext.cell.weights(m)
  R1 = m$A1 - ext.additive.fit(m$A1, W)        # interaction; under fixb the same holds in period 2
  m$A1 = m$A1 - (1 - lambda) * R1
  m$A2 = m$A2 - (1 - lambda) * R1
  if (is.null(name)) name = sprintf("lam%g_%s_tf%g_tw%g_pi%g%s%s", lambda, shape, tau_f, tau_w, pi_drift,
                                    ifelse(eta_sd > 0, sprintf("_eta%g", eta_sd), ""), ifelse(merge, "_K5", ""))
  list(model = m, lambda = lambda, shape = shape, tau_f = tau_f, tau_w = tau_w, pi_drift = pi_drift,
       eta_sd = eta_sd, merge = merge, interaction = R1, name = name)
}

# ---- standardized within-cell shocks (mean 0, variance 1) --------------------------------------
ext.shape.par = list(skew_p = 0.1, skew_d = 3, t_df = 5)

ext.draw.eps <- function(n, shape) {
  if (shape == "normal") return(rnorm(n))
  if (shape == "skewed") {   # 0.9 N(0,1) + 0.1 N(3,1), standardized: skewness 0.80, kurtosis 3.9
    p = ext.shape.par$skew_p; d = ext.shape.par$skew_d
    z = rnorm(n) + d * (runif(n) < p)
    return((z - p*d) / sqrt(1 + p*(1-p)*d^2))
  }
  if (shape == "t5") { df = ext.shape.par$t_df; return(rt(n, df) / sqrt(df/(df-2))) }
  stop("unknown shape ", shape)
}

# cdf of the standardized shock, used for quantiles of the true distribution
ext.shape.cdf <- function(t, shape) {
  if (shape == "normal") return(pnorm(t))
  if (shape == "skewed") {
    p = ext.shape.par$skew_p; d = ext.shape.par$skew_d
    x = p*d + t * sqrt(1 + p*(1-p)*d^2)
    return((1-p) * pnorm(x) + p * pnorm(x - d))
  }
  if (shape == "t5") { df = ext.shape.par$t_df; return(pt(t * sqrt(df/(df-2)), df)) }
  stop("unknown shape ", shape)
}

# ---- bilinear interpolation of a [nf x nk] matrix at class position u and type position s ------
ext.interp <- function(M, u, s) {
  nf = nrow(M); nk = ncol(M)
  u0 = pmin(floor(u), nf - 1); wu = u - u0
  s0 = pmin(floor(s), nk - 1); ws = s - s0
  if (nf == 1) { u0[] = 1; wu[] = 0 }
  (1-wu)*(1-ws)*M[cbind(u0, s0)] + wu*(1-ws)*M[cbind(pmin(u0+1, nf), s0)] +
    (1-wu)*ws*M[cbind(u0, pmin(s0+1, nk))] + wu*ws*M[cbind(pmin(u0+1, nf), pmin(s0+1, nk))]
}

# ---- firm sizes -------------------------------------------------------------------------------
# "fixed": as m2.mixt.simulate.sim -- every stayer joins one of floor(N/fsize) firms at random.
# "lognormal": discretized log-normal, calibrated to Table I (mean 13.7 workers per firm,
#              20.7% of firms with at least 10 workers, 3.7% with at least 50).
ext.draw.sizes <- function(N, design) {
  if (N <= 0) return(integer(0))
  if (design$size_dist == "fixed") {
    nfirm = max(1, floor(N / design$fsize))
    a = tabulate(sample.int(nfirm, N, replace = TRUE), nfirm)
    return(a[a > 0])
  }
  if (design$size_dist == "lognormal") {
    sizes = integer(0)
    while (sum(sizes) < N) sizes = c(sizes, pmax(1L, as.integer(round(exp(design$ln_mu + design$ln_sd * rnorm(2000))))))
    cs = cumsum(sizes); n = which(cs >= N)[1]
    sizes = sizes[1:n]; sizes[n] = sizes[n] - (cs[n] - N)
    return(sizes[sizes > 0])
  }
  stop("unknown size distribution")
}

# draw one category per row from a matrix of probabilities (rows sum to one)
ext.draw.cat <- function(P) {
  cp = t(apply(P, 1, cumsum))
  if (ncol(P) == 1) return(rep(1L, nrow(P)))
  1L + as.integer(rowSums(runif(nrow(P)) > cp[, -ncol(P), drop = FALSE]))
}

# ---- simulate a panel -------------------------------------------------------------------------
# design: list(name, fsize, smult, mmult, size_dist, ln_mu, ln_sd)
ext.simulate <- function(dgp, design, seed) {
  set.seed(seed)
  m = dgp$model; nf = m$nf; nk = m$nk
  q = m$pk0[1,,, drop = TRUE]; if (is.null(dim(q))) q = matrix(q, nf, nk)

  # ---------------- firms ----------------
  Ns_l = round(m$NNs * design$smult)
  fd = rbindlist(lapply(1:nf, function(l) {
    sz = ext.draw.sizes(Ns_l[l], design)
    if (length(sz) == 0) return(NULL)
    data.table(f = sprintf("F%02d_%06d", l, seq_along(sz)), l = l, size = sz)
  }))
  fd[, u := pmin(pmax(l + dgp$tau_f * (runif(.N) - 0.5), 1), nf)]
  # drift between periods (firms on the edge always move inward)
  fd[, l2 := l]
  if (dgp$pi_drift > 0) {
    mv = runif(nrow(fd)) < dgp$pi_drift
    dir = sample(c(-1L, 1L), nrow(fd), replace = TRUE)
    dir[fd$l == 1] = 1L; dir[fd$l == nf] = -1L
    fd[mv, l2 := l + dir[mv]]
  }
  fd[, u2 := u - l + l2]
  fd[, eta := 0]
  if (!is.null(dgp$eta_sd) && dgp$eta_sd > 0) fd[, eta := rnorm(.N, 0, dgp$eta_sd)]

  # ---------------- stayers ----------------
  sd = fd[rep(seq_len(.N), size), list(f1 = f, j1true = l, j2true = l2, u1 = u, u2 = u2, eta1 = eta)]
  Ns = nrow(sd)
  if (dgp$tau_f == 0) {
    sd[, k := sample.int(nk, .N, replace = TRUE, prob = q[j1true[1], ]), j1true]
  } else {
    u0 = pmin(floor(sd$u1), nf - 1); wu = sd$u1 - u0
    sd[, k := ext.draw.cat((1 - wu) * q[u0, , drop = FALSE] + wu * q[u0 + 1, , drop = FALSE])]
  }
  sd[, s := pmin(pmax(k + dgp$tau_w * (runif(.N) - 0.5), 1), nk)]
  sd[, y1 := eta1 + ext.interp(m$A1, u1, s) + ext.interp(m$S1, u1, s) * ext.draw.eps(.N, dgp$shape)]
  sd[, y2 := eta1 + ext.interp(m$A2, u2, s) + ext.interp(m$S2, u2, s) * ext.draw.eps(.N, dgp$shape)]
  sd[, f2 := f1][, eta1 := NULL]

  # ---------------- movers ----------------
  NNm = round(m$NNm * design$mmult)
  fl = data.table(expand.grid(l1 = 1:nf, l2 = 1:nf))[, n := NNm[cbind(l1, l2)]][n > 0]
  jd = fl[rep(seq_len(.N), n), list(l1, l2)]
  jd[, k := sample.int(nk, .N, replace = TRUE, prob = m$pk1[l1[1] + nf*(l2[1]-1), ]), list(l1, l2)]
  # firms drawn with probability proportional to size: origin among firms of class l1 in period 1,
  # destination among firms of class l2 in period 2 (mobility depends on current classes)
  pick <- function(cls, n, col) { ff = fd[get(col) == cls]; ff$f[sample.int(nrow(ff), n, replace = TRUE, prob = ff$size)] }
  jd[, f1 := pick(l1[1], .N, "l"), l1]
  jd[, f2 := pick(l2[1], .N, "l2"), l2]
  for (it in 1:50) {                      # a mover changes firm
    same = which(jd$f1 == jd$f2); if (length(same) == 0) break
    jd[same, f2 := pick(l2[1], .N, "l2"), l2]
  }
  setkey(fd, f)
  jd[, `:=`(u1 = fd[J(f1), u], u2 = fd[J(f2), u2], j1true = fd[J(f1), l], j2true = fd[J(f2), l2],
            j2true_p1 = fd[J(f2), l], eta1 = fd[J(f1), eta], eta2 = fd[J(f2), eta])]
  jd[, s := pmin(pmax(k + dgp$tau_w * (runif(.N) - 0.5), 1), nk)]
  jd[, y1 := eta1 + ext.interp(m$A1, u1, s) + ext.interp(m$S1, u1, s) * ext.draw.eps(.N, dgp$shape)]
  jd[, y2 := eta2 + ext.interp(m$A2, u2, s) + ext.interp(m$S2, u2, s) * ext.draw.eps(.N, dgp$shape)]
  jd[, c("l1", "l2", "eta1", "eta2") := NULL]

  sd[, wid := sprintf("S%07d", .I)]; jd[, wid := sprintf("M%06d", .I)]
  sd[, x := 1L]; jd[, x := 1L]
  setcolorder(sd, c("wid", "f1", "f2", "y1", "y2", "k", "s", "j1true", "j2true"))
  setcolorder(jd, c("wid", "f1", "f2", "y1", "y2", "k", "s", "j1true", "j2true"))
  list(sdata = sd, jdata = jd, firms = fd, design = design, dgp_name = dgp$name, seed = seed)
}

# ---- designs (the report's Table 4) ----------------------------------------------------------------
ext.designs <- function() {
  ln = ext.get.lognormal()
  list(
    D0  = list(name = "D0",  fsize = 50,   smult = 1,  mmult = 1, size_dist = "fixed"),
    D2  = list(name = "D2",  fsize = 13.7, smult = 1,  mmult = 1, size_dist = "fixed"),
    D3u = list(name = "D3u", fsize = 13.7, smult = 10, mmult = 1, size_dist = "fixed"),
    D3  = list(name = "D3",  fsize = 13.7, smult = 10, mmult = 1, size_dist = "lognormal",
               ln_mu = ln$mu, ln_sd = ln$sd)
  )
}

# calibrated once by server.ext.setup() (ext.calibrate.lognormal) and read back from <ext dir>/setup.rds
ext.lognormal.par = list(mu = NA_real_, sd = NA_real_)
ext.get.lognormal <- function() {
  if (is.na(ext.lognormal.par$mu)) {
    f = file.path(ext.dir(), "setup.rds")
    if (file.exists(f)) { st = readRDS(f); ext.lognormal.par <<- list(mu = st$lognormal$mu, sd = st$lognormal$sd) }
  }
  ext.lognormal.par
}

# choose (mu, sd) so that the discretized log-normal has mean 13.7 and 20.7% of firms with >= 10 workers
ext.calibrate.lognormal <- function(target_mean = 599775/43826, target_ge10 = 9093/43826, n = 2e6, seed = 1) {
  set.seed(seed); z = rnorm(n)
  stat <- function(par) { s = pmax(1, round(exp(par[1] + par[2] * z))); c(mean(s), mean(s >= 10), mean(s >= 50)) }
  obj  <- function(par) { st = stat(par); (log(st[1]) - log(target_mean))^2 + (st[2] - target_ge10)^2 * 25 }
  opt  = optim(c(1, 1.6), obj, method = "Nelder-Mead", control = list(reltol = 1e-12, maxit = 2000))
  st = stat(opt$par)
  list(mu = opt$par[1], sd = opt$par[2], mean = st[1], ge10 = st[2], ge50 = st[3])
}

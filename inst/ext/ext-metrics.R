# =============================================================================
# Extensions: recovery metrics and the AKM estimator
# =============================================================================

# ---- classifications ----------------------------------------------------------------------------
ext.ari <- function(a, b) {
  tab = table(a, b); n = sum(tab)
  c2 = function(x) x * (x - 1) / 2
  sij = sum(c2(tab)); sa = sum(c2(rowSums(tab))); sb = sum(c2(colSums(tab)))
  e = sa * sb / c2(n)
  (sij - e) / ((sa + sb) / 2 - e)
}

# label permutation maximizing agreement; tab: rows = estimated labels, columns = true labels
ext.assign <- function(tab) {
  sol = lpSolve::lp.assign(as.matrix(tab), direction = "max")$solution
  apply(sol, 1, which.max)
}

# firm classes: map = named vector firm -> estimated class; truth = firm-level true class
ext.class.metrics <- function(sim, map, true_col = "l") {
  fd = sim$firms
  est = as.integer(map[fd$f]); tru = fd[[true_col]]
  ok = !is.na(est)
  r = list(ari_firms = ext.ari(est[ok], tru[ok]),
           ari_workers = ext.ari(rep(est[ok], fd$size[ok]), rep(tru[ok], fd$size[ok])))
  K = max(est, na.rm = TRUE); K0 = max(tru)
  if (K == K0) {
    tab = as.matrix(xtabs(fd$size[ok] ~ factor(est[ok], 1:K) + factor(tru[ok], 1:K0)))
    perm = ext.assign(tab)
    r$misclassified_workers = 1 - sum(tab[cbind(1:K, perm)]) / sum(tab)
    r$misclassified_firms   = mean(perm[est[ok]] != tru[ok])
    r$perm = perm
    r$confusion = tab
  }
  r
}

# ---- worker types --------------------------------------------------------------------------------
# posterior type probabilities of movers under a normal mixture model; jd must carry j1, j2
ext.mover.posterior <- function(model, jd) {
  nf = model$nf; nk = model$nk
  pk1 = model$pk1; if (length(dim(pk1)) == 3) pk1 = matrix(pk1, nf * nf, nk)
  lp = log(pk1[jd$j1 + nf * (jd$j2 - 1), , drop = FALSE] + 1e-300) +
       dnorm(jd$y1, model$A1[jd$j1, , drop = FALSE], model$S1[jd$j1, , drop = FALSE], log = TRUE) +
       dnorm(jd$y2, model$A2[jd$j2, , drop = FALSE], model$S2[jd$j2, , drop = FALSE], log = TRUE)
  mx = apply(lp, 1, max); P = exp(lp - mx); ll = mx + log(rowSums(P))
  list(post = P / rowSums(P), loglik = ll)
}

ext.type.metrics <- function(model, jd, nk_true = 6) {
  pp = ext.mover.posterior(model, jd)
  L = model$nk; post = pp$post
  modal = max.col(post, ties.method = "first")
  tab = as.matrix(table(factor(modal, 1:L), factor(jd$k, 1:nk_true)))
  ent = -rowSums(post * log(pmax(post, 1e-300)))
  r = list(confusion = tab, entropy = mean(ent) / log(L))
  if (L == nk_true) {
    perm = ext.assign(tab)
    r$perm = perm
    r$accuracy = sum(tab[cbind(1:L, perm)]) / sum(tab)
  }
  r
}

# held-out log likelihood of movers (mean per mover)
ext.heldout.loglik <- function(model, jd) mean(ext.mover.posterior(model, jd)$loglik)

# error of the type-by-class mean earnings (Figure 2) after matching labels
ext.cellmean.error <- function(model, A_true, W_true, class_perm, type_perm) {
  K = model$nf; L = model$nk
  E = array(NA, dim(A_true))
  for (c in 1:K) for (t in 1:L) E[class_perm[c], type_perm[t]] = model$A1[c, t]
  err = E - A_true
  list(rmse = sqrt(sum(W_true * err^2, na.rm = TRUE) / sum(W_true)), max_abs = max(abs(err), na.rm = TRUE),
       A_hat_matched = E)
}

# ---- AKM: two-way fixed effects on the largest connected set -------------------------------------
# With two periods, least squares with worker effects equals least squares on movers' first
# differences; stayers identify only their own effects. Period means are removed first.
# Decomposition on the period-1 cross-section (as BLM's), plus the homoskedastic bias correction of
# Andrews et al. (2008) for all three second moments, with traces by Hutchinson's estimator.
ext.akm <- function(sim, n_probe = 50, seed = 1) {
  jd = sim$jdata; sd = sim$sdata
  g = igraph::graph_from_data_frame(jd[, list(f1, f2)], directed = FALSE)
  cc = igraph::components(g)
  cs = names(cc$membership)[cc$membership == which.max(cc$csize)]
  jdc = jd[f1 %in% cs & f2 %in% cs]; sdc = sd[f1 %in% cs]
  J = length(cs); nm = nrow(jdc); ns = nrow(sdc)
  m1 = mean(c(sdc$y1, jdc$y1)); m2 = mean(c(sdc$y2, jdc$y2))

  # first differences of movers; firm 1 of the connected set is the reference (psi = 0)
  i1 = match(jdc$f1, cs); i2 = match(jdc$f2, cs)
  X = Matrix::sparseMatrix(i = c(1:nm, 1:nm), j = c(i2, i1), x = c(rep(1, nm), rep(-1, nm)), dims = c(nm, J))[, -1, drop = FALSE]
  dy = (jdc$y2 - m2) - (jdc$y1 - m1)
  A = Matrix::crossprod(X)
  ch = Matrix::Cholesky(A, LDL = FALSE)
  theta = as.numeric(Matrix::solve(ch, Matrix::crossprod(X, dy)))
  psi = c(0, theta)
  res_m = dy - as.numeric(X %*% theta)
  dys = (sdc$y2 - m2) - (sdc$y1 - m1)                       # stayers: pure noise in differences
  sig_d2 = (sum(res_m^2) + sum(dys^2)) / (nm + ns - (J - 1)) # Var(eps_2 - eps_1) = 2 sigma^2

  # period-1 cross-section
  ob = rbind(sdc[, list(y1, y2, f1, f2)], jdc[, list(y1, y2, f1, f2)])
  ob[, `:=`(p1 = psi[match(f1, cs)], p2 = psi[match(f2, cs)])]
  ob[, a := 0.5 * ((y1 - m1 - p1) + (y2 - m2 - p2))]
  N = nrow(ob); yc = ob$y1 - m1
  vy = var(yc) * (N - 1) / N
  cvf = function(x, z) mean((x - mean(x)) * (z - mean(z)))
  va = cvf(ob$a, ob$a); vp = cvf(ob$p1, ob$p1); cv = cvf(ob$a, ob$p1)
  ve = cvf(yc - ob$a - ob$p1, yc - ob$a - ob$p1)

  # bias terms: F selects period-1 firm, G averages period-1 and period-2 firms (columns 2..J)
  set.seed(seed)
  F1 = Matrix::sparseMatrix(i = 1:N, j = match(ob$f1, cs), x = 1, dims = c(N, J))[, -1, drop = FALSE]
  F2 = Matrix::sparseMatrix(i = 1:N, j = match(ob$f2, cs), x = 1, dims = c(N, J))[, -1, drop = FALSE]
  G  = 0.5 * (F1 + F2)
  tFF = tGG = tGF = 0
  for (r in 1:n_probe) {
    z = sample(c(-1, 1), J - 1, replace = TRUE)
    u = as.numeric(Matrix::solve(ch, z))
    Fz = as.numeric(F1 %*% z); Fu = as.numeric(F1 %*% u)
    Gz = as.numeric(G %*% z);  Gu = as.numeric(G %*% u)
    tFF = tFF + sum((Fz - mean(Fz)) * Fu)
    tGG = tGG + sum((Gz - mean(Gz)) * Gu)
    tGF = tGF + sum((Gz - mean(Gz)) * Fu)
  }
  tFF = tFF / n_probe; tGG = tGG / n_probe; tGF = tGF / n_probe
  bias_vp = sig_d2 * tFF / N
  bias_va = sig_d2 / 4 * (N - 1) / N + sig_d2 * tGG / N
  bias_cv = -sig_d2 * tGF / N
  vac = va - bias_va; vpc = vp - bias_vp; cvc = cv - bias_cv

  list(
    plain = list(var_alpha = va / vy, var_psi = vp / vy, cov2 = 2 * cv / vy, resid = ve / vy, corr = cv / sqrt(va * vp)),
    corrected = list(var_alpha = vac / vy, var_psi = vpc / vy, cov2 = 2 * cvc / vy,
                     resid = 1 - (vac + vpc + 2 * cvc) / vy, corr = cvc / sqrt(max(vac, 1e-12) * max(vpc, 1e-12))),
    connected = list(firms = J, firms_share = J / nrow(sim$firms), movers = nm, movers_share = nm / nrow(jd),
                     workers_share = N / (nrow(sd) + nrow(jd)), mover_spells_per_firm = 2 * nm / J),
    sig_d2 = sig_d2)
}

# =============================================================================
# Extensions: population functionals (truth) and the same functionals for estimates
# =============================================================================
#
# Everything is computed exactly from "cells" rather than by simulating 1,000,000 workers as the
# package does (m2.mixt.vdec, m2.mixt.meaneffect). A cell is a group of workers with the same
# worker-effect group (we), firm-effect group (fe), true type (k) and true class (l), with
#   ps, pm : mass among stayers and among movers (each normalized to one),
#   mu, v  : mean and variance of period-1 log earnings in the cell.
# The period-1 cross-section mixes stayers and movers with stayer share s_share, as in the package.
# For a discrete model, we = type and fe = class. With continuous firms, fe is a firm position;
# with continuous workers, we is a worker position.

# weighted least squares of y on two sets of dummies, by backfitting
ext.backfit <- function(y, g1, g2, w, tol = 1e-13, maxit = 50000) {
  g1 = as.integer(factor(g1)); g2 = as.integer(factor(g2))
  a = numeric(max(g1)); b = numeric(max(g2))
  sw1 = as.numeric(rowsum(w, g1)); sw2 = as.numeric(rowsum(w, g2))
  for (it in 1:maxit) {
    a_new = as.numeric(rowsum(w * (y - b[g2]), g1)) / sw1
    b_new = as.numeric(rowsum(w * (y - a_new[g1]), g2)) / sw2
    d = max(abs(a_new - a)) + max(abs(b_new - b))
    a = a_new; b = b_new
    if (d < tol) break
  }
  list(a = a[g1], b = b[g2], iter = it)
}

# mutual information between true class and true type, normalized by the smaller entropy
ext.mutual.info <- function(p, l, k) {
  d = data.table(p = p, l = l, k = k)[, list(p = sum(p)), list(l, k)][p > 0]
  d[, p := p / sum(p)]
  pl = d[, list(pl = sum(p)), l]; pk = d[, list(pk = sum(p)), k]
  d = merge(merge(d, pl, by = "l"), pk, by = "k")
  I = d[, sum(p * log(p / (pl * pk)))]
  H = function(x) -sum(x[x > 0] * log(x[x > 0]))
  I / min(H(pl$pl), H(pk$pk))
}

# quantile of a finite mixture: rows of `dist` have mass p, location mu, scale sd and a shape
ext.mixture.quantile <- function(dist, probs, shape = "normal") {
  lo = min(dist$mu - 10 * dist$sd); hi = max(dist$mu + 10 * dist$sd)
  Fm = function(y) sum(dist$p * ext.shape.cdf((y - dist$mu) / dist$sd, shape))
  sapply(probs, function(pr) uniroot(function(y) Fm(y) - pr, c(lo, hi), tol = 1e-10)$root)
}

# ---- the functionals ---------------------------------------------------------------------------
# cells: data.table(we, fe, l, k, ps, pm, mu, v[, cell]); comp: optional within-cell mixture
# components data.table(cell, w, mu, sd) for models whose cells are not normal (mixture of mixtures).
ext.functionals <- function(cells, s_share, shape = "normal", comp = NULL, quantiles = TRUE) {
  cl = copy(cells)
  cl[, ps := ps / sum(ps)][, pm := pm / sum(pm)]
  cl[, p := s_share * ps + (1 - s_share) * pm]
  EY = cl[, sum(p * mu)]
  VY = cl[, sum(p * (v + mu^2))] - EY^2

  # additive projection of y on worker-group and firm-group dummies (no interactions)
  bf = ext.backfit(cl$mu, cl$we, cl$fe, cl$p)
  cl[, alpha := bf$a][, psi := bf$b]
  ma = cl[, sum(p * alpha)]; mp = cl[, sum(p * psi)]
  va = cl[, sum(p * (alpha - ma)^2)]; vp = cl[, sum(p * (psi - mp)^2)]
  cv = cl[, sum(p * (alpha - ma) * (psi - mp))]
  vm = cl[, sum(p * mu^2)] - EY^2                       # variance of cell means (saturated fit)
  r = list(
    var_y = VY, mean_y = EY,
    var_alpha = va / VY, var_psi = vp / VY, cov2 = 2 * cv / VY, resid = (VY - va - vp - 2 * cv) / VY,
    corr = cv / sqrt(va * vp),
    r2_add = (va + vp + 2 * cv) / VY, r2_sat = vm / VY)
  r$r2_gap = r$r2_sat - r$r2_add

  # reallocation: within stayers and within movers, worker groups are matched to firm groups at random
  # (keeping both marginals), as in m2.mixt.meaneffect; cell distributions are unchanged
  ws = cl[, list(x = sum(ps)), we]; fs = cl[, list(x = sum(ps)), fe]
  wm = cl[, list(x = sum(pm)), we]; fm = cl[, list(x = sum(pm)), fe]
  cl[, pcf := s_share * ws$x[match(we, ws$we)] * fs$x[match(fe, fs$fe)] +
              (1 - s_share) * wm$x[match(we, wm$we)] * fm$x[match(fe, fm$fe)]]
  cl[, pcf := pcf / sum(pcf)]
  EYc = cl[, sum(pcf * mu)]; VYc = cl[, sum(pcf * (v + mu^2))] - EYc^2
  r$realloc_mean = EYc - EY
  r$realloc_var  = VYc - VY

  if (quantiles) {
    mk_dist = function(pcol) {
      if (is.null(comp)) return(data.table(p = cl[[pcol]], mu = cl$mu, sd = sqrt(cl$v)))
      d = merge(comp, cl[, list(cell, pc = get(pcol))], by = "cell")
      d[, list(p = pc * w, mu = mu, sd = sd)]
    }
    qa = ext.mixture.quantile(mk_dist("p"),   c(0.1, 0.5, 0.9), shape)
    qc = ext.mixture.quantile(mk_dist("pcf"), c(0.1, 0.5, 0.9), shape)
    r$realloc_q10 = qc[1] - qa[1]; r$realloc_med = qc[2] - qa[2]; r$realloc_q90 = qc[3] - qa[3]
  }
  r$mi = ext.mutual.info(cl$p, cl$l, cl$k)
  r
}

# ---- cells of the true DGP ----------------------------------------------------------------------
ext.mover.cells <- function(m) {
  nf = m$nf; nk = m$nk; pm = array(0, c(nf, nk))
  for (l1 in 1:nf) for (l2 in 1:nf) pm[l1, ] = pm[l1, ] + m$NNm[l1, l2] * m$pk1[l1 + nf * (l2 - 1), ]
  pm / sum(pm)
}

ext.cells.truth <- function(dgp, G = 40, H = 40, He = 20) {
  m = dgp$model; nf = m$nf; nk = m$nk
  q  = matrix(m$pk0[1,,], nf, nk)
  ws = m$NNs / sum(m$NNs)
  pm = ext.mover.cells(m)
  if (dgp$tau_f == 0 && dgp$tau_w == 0) {
    cells = data.table(expand.grid(l = 1:nf, k = 1:nk))
    cells[, `:=`(fe = l, we = k, ps = ws[l] * q[cbind(l, k)], pm = pm[cbind(l, k)],
                 mu = m$A1[cbind(l, k)], v = m$S1[cbind(l, k)]^2)]
  } else if (dgp$tau_f > 0) {
    if (!is.null(dgp$eta_sd) && dgp$eta_sd > 0) G = 20
    cells = data.table(expand.grid(g = 1:G, l = 1:nf, k = 1:nk))
    cells[, u := pmin(pmax(l + dgp$tau_f * ((g - 0.5) / G - 0.5), 1), nf)]
    u0 = pmin(floor(cells$u), nf - 1); wu = cells$u - u0
    qk = (1 - wu) * q[cbind(u0, cells$k)] + wu * q[cbind(u0 + 1, cells$k)]
    cells[, `:=`(fe = sprintf("%02d_%03d", l, g), we = k, ps = ws[l] * qk / G, pm = pm[cbind(l, k)] / G,
                 mu = ext.interp(m$A1, u, k), v = ext.interp(m$S1, u, k)^2)]
  } else {
    cells = data.table(expand.grid(h = 1:H, l = 1:nf, k = 1:nk))
    cells[, s := pmin(pmax(k + dgp$tau_w * ((h - 0.5) / H - 0.5), 1), nk)]
    cells[, `:=`(fe = l, we = sprintf("%02d_%03d", k, h), ps = ws[l] * q[cbind(l, k)] / H, pm = pm[cbind(l, k)] / H,
                 mu = ext.interp(m$A1, l, s), v = ext.interp(m$S1, l, s)^2)]
  }
  # permanent firm effect within classes: an equal-weight grid of normal quantiles (exact variance)
  if (!is.null(dgp$eta_sd) && dgp$eta_sd > 0) {
    e = qnorm(((1:He) - 0.5) / He); e = dgp$eta_sd * e / sqrt(mean(e^2))
    cells = cells[rep(seq_len(.N), each = He)]
    cells[, h := rep(1:He, .N / He)]
    cells[, `:=`(fe = paste(fe, h, sep = "_"), ps = ps / He, pm = pm / He, mu = mu + e[h])]
  }
  cells[, cell := .I]
  cells
}

# stayer share of the period-1 cross-section for a design (stayers in the panel / all workers)
ext.stayer.share <- function(m, design) {
  ns = sum(round(m$NNs * design$smult)); nm = sum(round(m$NNm * design$mmult))
  ns / (ns + nm)
}

ext.truth <- function(dgp, design) {
  cells = ext.cells.truth(dgp)
  r = ext.functionals(cells, ext.stayer.share(dgp$model, design), shape = dgp$shape)
  r$A1 = dgp$model$A1
  r$W  = ext.cell.weights(dgp$model, ext.stayer.share(dgp$model, design))
  r
}

# ---- the same functionals for an estimated model ---------------------------------------------
ext.full.NNm <- function(NNm, nf) {
  if (all(dim(NNm) == c(nf, nf))) return(NNm)
  M = array(0, c(nf, nf)); rn = as.integer(rownames(NNm)); cn = as.integer(colnames(NNm))
  M[rn, cn] = NNm; M
}

ext.cells.model <- function(model, subsample = 0.1) {
  nf = model$nf; nk = model$nk
  q = model$pk0; if (length(dim(q)) == 3) q = q[1,,]
  q = matrix(q, nf, nk)
  pk1 = model$pk1; if (length(dim(pk1)) == 3) pk1 = matrix(pk1, nf * nf, nk)
  NNs = model$NNs / subsample; NNm = ext.full.NNm(model$NNm, nf)
  pm = array(0, c(nf, nk))
  for (l1 in 1:nf) for (l2 in 1:nf) pm[l1, ] = pm[l1, ] + NNm[l1, l2] * pk1[l1 + nf * (l2 - 1), ]
  cells = data.table(expand.grid(l = 1:nf, k = 1:nk))
  np = !is.null(model$nm)
  if (!np) {
    cells[, `:=`(mu = model$A1[cbind(l, k)], v = model$S1[cbind(l, k)]^2)]
  } else {
    nm = model$nm
    cm = sapply(1:nm, function(c) model$W1[cbind(cells$l, cells$k, c)] * model$C1[cbind(cells$l, cells$k, c)])
    c2 = sapply(1:nm, function(c) model$W1[cbind(cells$l, cells$k, c)] * (model$C1[cbind(cells$l, cells$k, c)]^2 + model$S1[cbind(cells$l, cells$k, c)]^2))
    cells[, `:=`(mu = model$A1[cbind(l, k)] + rowSums(cm), v = rowSums(c2) - rowSums(cm)^2)]
  }
  cells[, `:=`(fe = l, we = k, ps = (NNs[l] / sum(NNs)) * q[cbind(l, k)], pm = pm[cbind(l, k)] / sum(pm))]
  cells[, cell := .I]
  comp = NULL
  if (np) {
    comp = rbindlist(lapply(1:model$nm, function(c) data.table(cell = cells$cell,
             w = model$W1[cbind(cells$l, cells$k, c)],
             mu = model$A1[cbind(cells$l, cells$k)] + model$C1[cbind(cells$l, cells$k, c)],
             sd = model$S1[cbind(cells$l, cells$k, c)])))
  }
  list(cells = cells, comp = comp, s_share = sum(NNs) / (sum(NNs) + sum(NNm)))
}

ext.model.functionals <- function(model, subsample = 0.1, quantiles = TRUE) {
  cm = ext.cells.model(model, subsample)
  ext.functionals(cm$cells, cm$s_share, comp = cm$comp, quantiles = quantiles)
}

# ---- description of the true worker types (Table 3) ----------------------------------------------
ext.describe.truth <- function(dgp, design) {
  m = dgp$model; nf = m$nf; nk = m$nk
  q = matrix(m$pk0[1,,], nf, nk); ws = m$NNs / sum(m$NNs)
  W = ext.cell.weights(m, ext.stayer.share(m, design))
  share_stayers = colSums(q * ws)
  pm = ext.mover.cells(m)
  movers_per_stayer = colSums(pm) * sum(m$NNm) / (share_stayers * sum(m$NNs / 0.1))
  R = m$A1 - ext.additive.fit(m$A1, W)
  inter_share = colSums(W * R^2) / sum(W * R^2)
  # contribution of each (class, type) cell to 2 Cov(alpha, psi)
  cells = ext.cells.truth(dgp)
  cl = copy(cells)[, ps := ps / sum(ps)][, pm := pm / sum(pm)]
  s = ext.stayer.share(m, design); cl[, p := s * ps + (1 - s) * pm]
  bf = ext.backfit(cl$mu, cl$we, cl$fe, cl$p)
  cl[, alpha := bf$a - sum(p * bf$a)][, psi := bf$b - sum(p * bf$b)]
  VY = cl[, sum(p * (v + mu^2))] - cl[, sum(p * mu)]^2
  cov_cells = cl[, list(l, k, contrib = 2 * p * alpha * psi / VY)]
  list(
    type_mean = colSums(W * m$A1) / colSums(W),
    share_stayers = share_stayers,
    movers_per_stayer = movers_per_stayer,
    gradient = apply(m$A1, 2, function(z) max(z) - min(z)),
    sd_range = apply(m$S1, 2, range),
    interaction_share = inter_share,
    rank_cor = cor(m$A1, method = "spearman"),
    class_type_shares = q,
    cov_cells = cov_cells,
    c_shift = rowMeans(m$A2 - m$A1)
  )
}

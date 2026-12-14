# Estimation steps of the authors' server code (inst/server/estimation-static.r of blmrep), restricted to
# the replication on the default synthetic panel that the report uses (Tables 1, 2 and 5): the k-means
# firm classes, their statistics, and the baseline mixture model at the authors' settings. Function
# bodies are the authors' except where a comment says "(ours)".

# ========= UTILS =========

#' loads static data
server.static.data <- function(remove_movers_from_sdata=T) {
  load(sprintf("%s/data-tmp/data-static.dat",local_opts$wdir))
  sdata[,x:=1][,y1_bu:=y1]
  if (remove_movers_from_sdata) {
    sdata=sdata[move==FALSE]
  }
  sim = list(jdata=jdata,sdata=sdata)
  rm(sdata,jdata)
  return(sim)
}

# ========= CLUSTERING =========

#' main estimation for the mixture model, this goes in
#' the paper main results
server.static.d2003.clustering <- function() {
  sim = server.static.data()

  # we start with clustering
  set.seed(65542134)
  # (ours) the number of k-means starts is read from local_opts$clustering$nstart (default 10,000, the
  # authors' value) so that inst/main_test.R can run this step quickly
  nstart = if (is.null(local_opts$clustering$nstart)) 10000 else local_opts$clustering$nstart
  ms    = grouping.getMeasures(sim,"ecdf",Nw=20,y_var = "y1")
  grps  = grouping.classify.once(ms,k = 10,nstart = nstart,iter.max = 200,step=100)
  sim   = grouping.append(sim,grps$best_cluster)
  res.save("m2-mixt-d2003-groups",grps)
}

server.static.d2003.clustering.stats <- function() {

  # computing some statistics
  sim = server.static.data(remove_movers_from_sdata=FALSE)

  # get clsuters
  grps  = res.load("m2-mixt-d2003-groups")
  sim   = grouping.append(sim,grps$best_cluster)

  mstats = sim$jdata[,list(m1=mean(y1),sd1=sd(y1),
                           m2=mean(y2),sd2=sd(y2),
                           v12 = cov(y1,y2),.N),list(j1,j2)]
  cstats = sim$sdata[,list(m1=mean(y1),sd1=sd(y1),
                           m2=mean(y2),sd2=sd(y2),
                           v12 = cov(y1,y2),.N),list(j1)]

  sdata = sim$sdata
  setkey(sdata,j1)
  sdata[,age:=2002 - birthyear]
  sdata[,asize := .N,f1]
  sdata[,fmw := mean(y1),f1]

  gstats = rbind(
    sdata[, data.frame(get.stats.clusters(.SD,ydep="y1")), j1],
    data.frame(list(get.stats.clusters(sdata,ydep="y1"),j1=0)))

  res.save("m2-stats-d2003",list(mstats=mstats,cstats=cstats,gstats = gstats))
}

# ==== MIXTURE MODEL =====

server.static.mixture.d2003.estimate <- function() {

  sim = server.static.data()
  grps  = res.load("m2-mixt-d2003-groups")
  sim   = grouping.append(sim,grps$best_cluster)

  # --- MAIN ESTIMATION ---- #
  set.seed(87954352)

  # --- use cluster ---#
  cl = makeCluster(local_opts$cpu_count)
  clusterEvalQ(cl,require(mme2026))

  # --- MAIN ESTIMATION -  STATIONARY INTERACTIONS ---- #
  ctrl      = em.control(nplot=50,tol=1e-7,dprior=1.001,fixb=TRUE,
                         sd_floor=1e-7,posterior_reg=1e-8,
                         est_rep=local_opts$estimation.mixture$est_rep,
                         est_nbest=local_opts$estimation.mixture$est_nbest,
                         sdata_subsample=0.1,
                         maxiter = local_opts$estimation.mixture$maxiter)

  res_mixt = m2.mixt.estimate.all(sim,nk=6,ctrl,cl)
  res.save("m2-mixt-d2003-main-fixb",res_mixt)

  # (ours) the authors' function goes on to estimate the fully non-stationary model
  # ("m2-mixt-d2003-main-ns"), which the report does not use; that part is removed.

  stopCluster(cl)
}

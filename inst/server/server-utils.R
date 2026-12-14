# Utility functions of the authors' server code (inst/server/server-utils.R of blmrep), restricted to the
# ones the report uses: saving and loading intermediate results, the firm-class statistics of Table 1,
# and the simulation of the default synthetic panel. Function bodies are the authors' unless noted.

res.load <- function(name) {
  destfile = sprintf("%s/%s.dat",local_opts$wdir,name)
  flog.info("loading %s",destfile)

  # check that dependent resource exists
  if (!file.exists(destfile)) {
    flog.error("Resource %s does not exists, you need to run the code that creates it.",name)
  }

  load(destfile)
  return(value)
}

res.exists <- function(name) {
  destfile = sprintf("%s/%s.dat",local_opts$wdir,name)
  file.exists(destfile)
}

res.save <- function(name,value) {
  destfile = sprintf("%s/%s.dat",local_opts$wdir,name)
  flog.info("saving to %s",destfile)
  save(value,file=destfile)
}

get.stats.clusters <- function(data,movers=FALSE,ydep="y1") {
  rr = list()
  rr$nwid       = data[,length(unique(wid))]   # unique worker
  rr$nfid       = data[,length(unique(f1))]

  # creating firm info from 2002
  fdata = data[,list(.N,ind=ind1[1],size1=size1[1],va1=va1[1],Nm=sum(move==TRUE)),f1]

  rr$nfirm_actualsize_ge10       = fdata[N>=10,.N]
  rr$nfirm_actualsize_ge50       = fdata[N>=50,.N]
  rr$nfirm_reportedsize_ge10       = fdata[size1>=10,.N]
  rr$nfirm_reportedsize_ge50       = fdata[size1>=50,.N]
  rr$nfirm_movers_ge1       = fdata[Nm>=1,.N]
  rr$nfirm_movers_ge5       = fdata[Nm>=5,.N]
  rr$nfirm_movers_ge10      = fdata[Nm>=10,.N]
  rr$firm_reportedsize_mean   = fdata[,mean(size1)]
  rr$firm_reportedsize_median = fdata[,median(size1)*1.0]
  rr$firm_actualsize_mean   = fdata[,mean(N)]
  rr$firm_actualsize_median = fdata[,median(N)*1.0]

  rr$firm_reportedsize_median_worker = data[,median(size1)*1.0]
  rr$firm_actualsize_median_worker = data[,median(asize)*1.0]
  rr$firm_mean_log_va = fdata[va1>0,mean(log(va1))]
  rr$firm_var_log_va = fdata[va1>0,var(log(va1))]
  rr$firm_neg_va = fdata[va1<=0,.N]

  rr$worker_share_educ1   = data[,mean(educ==1)]
  rr$worker_share_educ2   = data[,mean(educ==2)]
  rr$worker_share_educ3   = data[,mean(educ==3)]
  rr$worker_var_log_wage  = data[,var(get(ydep))]
  rr$worker_mean_log_wage = data[,mean (get(ydep))]
  rr$worker_skewness_log_wage = data[,skewness(get(ydep))]
  rr$worker_kurtosis_log_wage = data[,kurtosis(get(ydep))]

  rr$worker_share_ind_manu   = data[,mean(ind1=="Manufacturing")]
  rr$worker_share_ind_serv   = data[,mean(ind1=="Services")]
  rr$worker_share_ind_retail   = data[,mean(ind1=="Retail trade")]
  rr$worker_share_ind_cons   = data[,mean(ind1=="Construction etc.")]

  # between firm variance
  rr$between_firm_wage_var = data[, var(fmw)]

  rr$worker_share_age_0_30   = data[,mean(age<=30)]
  rr$worker_share_age_31_50  = data[,mean(age>=31 & age<=50)]
  rr$worker_share_age_51_inf = data[,mean(age>=51)]

  return(rr)
}

# The static half of the authors' generate_simulated_data(): draws a synthetic panel from the stored
# model (fsize = 50 stayers per firm) and saves it to <wdir>/data-tmp/data-static.dat. The authors'
# function sets no seed, so every call draws a different panel.
generate_simulated_data = function(force=FALSE) {
  if ( (force==FALSE) & file.exists(sprintf("%s/data-tmp/data-static.dat",local_opts$wdir))) {
    flog.info("data already exists, skipping simulation.")
  } else {
    load("inst/m2-mixt-y2003-main-fixb.rkiv")
    res_main = value
    model = res_main$model
    sim = m2.mixt.simulate.sim(model,fsize = 50)
    sdata = sim$sdata
    jdata = sim$jdata
    sdata$move=0
    jdata$move=1
    sdata[, birthyear := sample(1960:1980,.N,replace=T)]
    jdata[, birthyear := sample(1960:1980,.N,replace=T)]
    jdata[,x:=1][,j2true:=NULL]
    sdata[,wid:=sprintf("W%i",1:.N)]
    ns =sdata[,.N]
    jdata[,wid:=sprintf("W%i", ns+ (1:.N))]

    # draw industry for each firm
    fdata = data.table(f1 = unique(c(sdata$f1,jdata$f1,jdata$f2)))
    fdata [, ind := sample(c("Manufacturing","Services","Retail trade","Construction etc."),.N,replace=T)]
    fdata [, va := exp(rnorm(.N)),f1]
    setkey(fdata,f1)

    setkey(sdata,f1)
    sdata[, ind1:= fdata[sdata,ind]]
    sdata[, va1 := fdata[sdata,va]]
    setkey(sdata,f2)
    sdata[, ind2:= fdata[sdata,ind]]
    sdata[, va2 := fdata[sdata,va]]
    setkey(jdata,f1)
    jdata[, ind1:= fdata[jdata,ind]]
    jdata[, va1 := fdata[jdata,va]]
    setkey(jdata,f2)
    jdata[, ind2:= fdata[jdata,ind]]
    jdata[, va2 := fdata[jdata,va]]

    sdata[, educ:= sample(1:3,.N,replace=T)]
    jdata[, educ:= sample(1:3,.N,replace=T)]
    sdata[,size1 := .N,f1]
    jdata[,size1 := .N,f1]
    sdata = rbind(jdata,sdata)
    save(sdata,jdata,file=sprintf("%s/data-tmp/data-static.dat",local_opts$wdir))

    flog.info("!!! Using simulated data for static")
  }
}

# (ours) The default synthetic panel. The report's Tables 1, 2 and 5 use the panel that the authors'
# generate_simulated_data() drew for our run (77,575 workers, 1,156 firms); it is stored in
# inst/extdata/data-static.dat and copied to <wdir>/data-tmp/. With local_opts$new_panel = TRUE a new
# panel is drawn instead, as the authors' main.R does.
prepare.static.data <- function() {
  dir.create(sprintf("%s/data-tmp", local_opts$wdir), showWarnings = FALSE, recursive = TRUE)
  dest = sprintf("%s/data-tmp/data-static.dat", local_opts$wdir)
  if (file.exists(dest)) {
    flog.info("default panel already in %s", dest)
  } else if (isTRUE(local_opts$new_panel)) {
    generate_simulated_data()
  } else {
    file.copy("inst/extdata/data-static.dat", dest)
    flog.info("default panel copied from inst/extdata/data-static.dat to %s", dest)
  }
  invisible(dest)
}

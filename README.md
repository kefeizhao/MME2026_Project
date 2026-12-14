# Replication package: "The Static Model of BLM (2019): A Replication and Monte Carlo Extensions"

Replication package for our Fall 2026 Microeconometrics course project on BLM (2019), by Yijiajun Zhang and Kefei Zhao. Any errors are our own.

The report replicates the static model of Bonhomme, Lamadon and Manresa (2019), "A Distributional Framework for Matched Employer Employee Data" (*Econometrica* 87(3): 699–739), with the authors' replication package. It then asks, in Monte Carlo experiments with a known truth, when the paper's conclusions are reliable: information per firm (E1), the size of complementarities and the shape of earnings (E2), discrete or continuous heterogeneity and the choice of the numbers of classes and types (E3), and firms that change class over time (E4).

This repository holds the code and the stored results behind every table and figure of the report, no more and no less. It is built like the authors' package: an R package whose functions are in `R/` and whose scripts are in `inst/`, with one master script, `inst/main.R`, that runs every step in order.

## Download

One command downloads the whole package (code and stored results, about 6 MB):

```
git clone https://github.com/kefeizhao/MME2026_Project.git
```

Without git, the same in one line of R (the folder is then `MME2026_Project-main`):

```r
download.file("https://github.com/kefeizhao/MME2026_Project/archive/refs/heads/main.zip", "MME2026_Project.zip", mode = "wb"); unzip("MME2026_Project.zip")
```

## Quick start

From the root of the downloaded folder (the one with `DESCRIPTION`; in R, `setwd()` to it first), in R 4.6.1:

```r
source("inst/install.R")    # once: the dependencies and this package
source("inst/exhibits.R")   # a few seconds: the report's tables and figures, from the stored results
source("inst/main_dry.R")   # about an hour: every step with tiny settings, to check that the code runs
source("inst/main.R")       # about 48 hours: every result from scratch
```

The same scripts can be run from a terminal, e.g. `Rscript inst/main.R`. Every step of `main.R` saves its result and is skipped if the result is already there, so a stopped run resumes where it left off.

| Script | Reads | Writes |
| --- | --- | --- |
| `inst/exhibits.R` | `results/` (stored results of our run) | `results/exhibits/` |
| `inst/main.R` | `inst/extdata/data-static.dat`, `inst/m2-mixt-y2003-main-fixb.rkiv` | `tmp/`, with the tables and figures in `tmp/exhibits/` |
| `inst/main_dry.R` | the same | `tmp-dry/` (its numbers are not those of the report) |

`results/exhibits/` is already in the repository: `exhibits.md` shows every table with its notes, `table-NN.csv` holds the numbers of each table, and `figure-02` and `figure-03` are the two computed figures (PDF and PNG). Shares of Var(y), correlations and effects are multiplied by 100, as in the report.

## Contents

| Path | Content |
| --- | --- |
| `R/` | The authors' functions (package `blmrep`), restricted to what the report uses and patched to run on current R: k-means classification (`clustering.R`), the static mixture model and its EM algorithm (`m2-mixt.r`, `utils-em.R`, `utils-constraints.R`), the mixture of mixtures (`m2-mixt-np.R`), the Shimer–Smith model (`search.r`) and helpers (`utils.R`). |
| `inst/main.R` | Master script: every step of the report at full settings. |
| `inst/main_dry.R` | The same steps with very few iterations and starts, as in the authors' `main_dry.R`. |
| `inst/exhibits.R` | Builds the report's tables and figures from `results/`. |
| `inst/install.R` | Installs the dependencies and the package. |
| `inst/server/` | The authors' steps for the replication on the default synthetic panel: loading and saving results, the k-means classes, their statistics and the full-settings mixture fit (`estimation-static.r`, `server-utils.R`). |
| `inst/ext/` | Our code for the extensions: data-generating processes and designs (`ext-dgp.R`), exact truth functionals (`ext-truth.R`), metrics and AKM (`ext-metrics.R`), estimators (`ext-estim.R`), one step per extension (`ext-run.R`), and the tables and figures (`ext-exhibits.R`). |
| `inst/m2-mixt-y2003-main-fixb.rkiv` | The authors' estimated static model (6 worker types, 10 firm classes), from their package. It generates every simulated panel, so its exact functionals are the truth of every experiment. |
| `inst/extdata/data-static.dat` | The default synthetic panel of the report (77,575 workers, 1,156 firms; see Data). |
| `results/` | The stored results of our run (see Stored results). |

## Tables and figures

Each exhibit of the report, the step of `inst/main.R` that computes it, the stored results it is built from and the file `report.exhibits()` writes. Rows labelled "Paper" are the published numbers of BLM (2019), typed in for comparison as in the report.

| Exhibit | Content | Step in `inst/main.R` | Stored results (`results/`) | Output (`exhibits/`) |
| --- | --- | --- | --- | --- |
| Figure 1 | The paper's Figure 2, reproduced from BLM (2019) | not computed | | |
| Table 1 | Earnings moments by firm class | `server.static.d2003.clustering()`, `server.static.d2003.clustering.stats()` | `m2-stats-d2003.dat` | `table-01.csv` |
| Table 2 | The paper's Table II against the exact truth and the full-settings estimate | `server.static.mixture.d2003.estimate()`, `server.ext.setup()`, `server.ext.calibrate()` | `m2-mixt-d2003-main-fixb.dat`, `ext/setup.rds`, `ext/C0-calibration.rds` | `table-02a.csv`, `table-02b.csv` |
| Table 3 | The six worker types of the authors' model | `server.ext.setup()`, `server.ext.e1()` | `ext/setup.rds`, `ext/E1-D3-r01.rds` | `table-03.csv` |
| Table 4 | The four simulated panels | `server.ext.setup()`, `server.ext.e1()` | `ext/setup.rds`, `ext/E1-*.rds` | `table-04.csv` |
| Table 5 | Full against Monte Carlo EM settings | `server.ext.calibrate()` | `ext/C0-calibration.rds`, `m2-mixt-d2003-main-fixb.dat` | `table-05.csv` |
| Table 6 | E1: AKM, plain and bias-corrected | `server.ext.e1()` | `ext/E1-*.rds` | `table-06.csv` |
| Table 7 | E1: BLM with k-means and with true classes | `server.ext.e1()` | `ext/E1-{D0,D2,D3}-r01.rds` | `table-07.csv` |
| Table 8 | The switches of the data-generating process | not computed: they are defined in `inst/ext/ext-dgp.R` | | |
| Table 9, Figure 2 | E2a: scale of the complementarities | `server.ext.e2a()` (λ = 1 is E1) | `ext/E2a-*.rds`, `ext/E1-{D0,D3}-r01.rds` | `table-09.csv`, `figure-02.*` |
| Table 10 | E2b: non-normal earnings within cells | `server.ext.e2b()` | `ext/E2b-*.rds`, `ext/setup.rds` | `table-10.csv` |
| Table 11 | E2c: Shimer–Smith sorting model | `server.ext.e2c()` | `ext/E2c-*.rds` | `table-11.csv` |
| Table 12, Figure 3 | E3: firm share by number of classes K | `server.ext.e3()` | `ext/E3f-*.rds` | `table-12.csv`, `figure-03.*` |
| Table 13 | E3: number of classes selected | `server.ext.e3()` | `ext/E3rule-*.rds`, `ext/E3f-*.rds` | `table-13.csv` |
| Table 14 | E3: decomposition by number of worker types L | `server.ext.e3()` | `ext/E3w-*.rds` | `table-14.csv` |
| Table 15 | E4: firms that drift between classes | `server.ext.e4()` | `ext/E4-*.rds` | `table-15.csv` |

A Monte Carlo cell is named by its extension, its data-generating process, its design and its replication: `E2a-lam-1-D0-r01` is E2a with λ = −1 on design D0, replication 1. The designs D0, D2, D3 and D3u are those of the report's Table 4.

## Data

All data are synthetic, so the package runs anywhere. The default synthetic panel, used for Tables 1, 2 and 5, is drawn from the authors' estimated model by their function `generate_simulated_data()` (in `inst/server/server-utils.R`), as in their package. `inst/extdata/data-static.dat` is the panel of the report, drawn by that function in our run; `main.R` uses it, and `local_opts$new_panel = TRUE` draws a new one. The Monte Carlo panels of the extensions are simulated by `inst/ext/ext-dgp.R` with fixed seeds.

The paper's own results use Swedish administrative data, which cannot be shared. The authors' README explains how researchers can apply for access through the [IFAU](https://www.ifau.se/) (project IFAU-2015-65, "dnr65/2015"); with access, the authors' package, not this one, runs on those data.

## Requirements

- R with a compiler toolchain. We used R 4.6.1 with Rtools45 on Windows. Two dependencies are compiled from source: `SDMTools` 1.1-221.2, archived on CRAN, built with `-DPI=M_PI`, and `RcppSimpleTensor` 0.2 from GitHub (tlamadon, commit `f06bfa6`), which also compiles C++ code into `./.tensor` while E2c runs. `inst/install.R` does both.
- Our run used current CRAN versions, among them Matrix 1.7-5, data.table 1.18.6.1, ggplot2 4.0.3, FactoClass 1.2.9, igraph 2.3.4, lpSolve 5.6.23, quadprog 1.5-8 and coneproj 1.23.
- Memory: each EM worker process takes about 420 MB. `main.R` uses `detectCores()` workers; lower `local_opts$cpu_count` if memory is short.

## Computing time

Times of our run, on a Windows machine with 16 logical cores and 16 GB of RAM:

| Step | Exhibits | Worker processes | Time |
| --- | --- | --- | --- |
| `server.static.d2003.clustering()`, `server.static.d2003.clustering.stats()` | Table 1 | 1 | under 1 minute |
| `server.static.mixture.d2003.estimate()` | Tables 2, 5 | 4 | 61 minutes |
| `server.ext.setup()` | Tables 2–4 | 1 | under 1 minute |
| `server.ext.calibrate()` | Tables 2, 5 | 5 | 6 minutes |
| `server.ext.e1()` | Tables 3, 4, 6, 7 | 5 | 46 minutes |
| `server.ext.e2a()` | Table 9, Figure 2 | 5 | 62 minutes |
| `server.ext.e2b()` | Table 10 | 1 | 3.7 hours |
| `server.ext.e2c()` | Table 11 | 1 | 1.6 hours |
| `server.ext.e3()` | Tables 12–14, Figure 3 | 5 | 36 hours |
| `server.ext.e4()` | Table 15 | 1 | 3.5 hours |
| `report.exhibits()` | all | 1 | seconds |

In all, about 48 hours. The extensions use the Monte Carlo EM settings of the report (10 starts, best 5 kept, 500 iterations); at the authors' settings (`local_opts$ext$em = local_opts$estimation.mixture`) each fit takes about an hour.

## Random numbers

The steps keep the seeds the authors set for the k-means classes and the full fit, and every Monte Carlo panel is drawn with a seed derived from its data-generating process, design and replication (`ext.seed()` in `inst/ext/ext-run.R`), so the simulated panels are the same in every run. As in the authors' code, the starting values of the EM algorithm are drawn in the parallel worker processes.

## Stored results

`results/` contains:

- the three results of the replication on the default panel, in the authors' format (an object `value` saved with `save()`): the k-means classes (`m2-mixt-d2003-groups.dat`), their statistics (`m2-stats-d2003.dat`) and the full-settings fit (`m2-mixt-d2003-main-fixb.dat`);
- in `ext/`, the 66 Monte Carlo cells (`<cell>.rds`), one per extension, data-generating process, design and replication, plus `setup.rds` (the truth of the authors' model and the firm-size calibration of D3) and `C0-calibration.rds` (the two EM settings of Table 5);
- `exhibits/`, the output of `inst/exhibits.R`.

Each cell keeps the estimators whose results the report shows.

## Relation to the authors' package

The functions in `R/` and `inst/server/` are those of the authors' replication package (`blmrep` 0.2, Bonhomme, Lamadon and Manresa 2019), with these changes:

- **Scope.** `R/` keeps the seven files that the report's computations use; the dynamic model, the interactive regression model, the AKM and probabilistic estimators, and the data-processing and plotting files are removed. `inst/server/` keeps the steps of the static replication; `server.static.mixture.d2003.estimate()` estimates only the stationary ("fixb") model, since the report does not use the non-stationary fit the authors' version also estimates, and the number of k-means starts of the main classification can be set with `local_opts$clustering$nstart` (default 10,000, the authors' value) so that `main_dry.R` runs quickly. The authors' table code, which needs the `textables` package, is replaced by `inst/ext/ext-exhibits.R`.
- **Name.** The package is called `mme2026`, so it can be installed beside `blmrep`.
- **Patches for current R**, each keeping what the code did under R 3.5.1: `dim(A) <- unlist(dd)` in `rdim()`; `rbind`/`cbind` for the defunct `rBind`/`cBind` of Matrix; a `melt()` that sends data.tables to data.table and everything else to reshape2, as data.table 1.12 did; a format string in a `flog.info()` call; the EM backup file written to the session's temporary folder instead of the package folder; and `SDMTools` built with `-DPI=M_PI`. `m2.stayers.checkfit()`, which the report does not use, also reads its `sdata` argument instead of a global `jdata`.
- **Additions** (`inst/ext/`): the switches of the data-generating process (Table 8) and the designs (Table 4); exact functionals of the variance decomposition, the R² gain, the reallocation effects and the mutual information, used for the truth and for every estimate; AKM on the largest connected set with the bias correction of Andrews et al. (2008); the BLM (2022) rule for the number of classes with its noise term restored (the line computing it, `R/clustering.R` line 188, is commented out in the authors' code, so the package's rule always picks the largest K tried); a held-out likelihood of movers; and period-specific classification for E4.

## References

- Bonhomme, S., T. Lamadon and E. Manresa (2019). "A Distributional Framework for Matched Employer Employee Data." *Econometrica* 87(3): 699–739. Replication package: [github.com/tlamadon/blm-replicate](https://github.com/tlamadon/blm-replicate).
- Bonhomme, S., T. Lamadon and E. Manresa (2022). "Discretizing Unobserved Heterogeneity." *Econometrica* 90(2): 625–643.
- Andrews, M. J., L. Gill, T. Schank and R. Upward (2008). "High Wage Workers and Low Wage Firms: Negative Assortative Matching or Limited Mobility Bias?" *Journal of the Royal Statistical Society: Series A* 171(3): 673–697.

## License

MIT, as the authors' package.

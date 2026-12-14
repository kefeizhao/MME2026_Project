# Tables and figures of the report

Built by `report.exhibits()` from the results in `./results` on 2026-12-14. Shares of Var(y), correlations and effects are x100.
Figure 1 is reproduced from BLM (2019), Figure 2, and Table 8 lists the DGP switches of `inst/ext/ext-dgp.R`; neither is computed.

### Table 1. Earnings moments by firm class: our k-means classes on the synthetic panel against the paper's Table I

|  | Class | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | All |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Mean | Ours | 9.71 | 9.90 | 10.00 | 10.06 | 10.14 | 10.16 | 10.25 | 10.36 | 10.46 | 10.67 | 10.17 |
| Mean | Paper | 9.69 | 9.92 | 10.01 | 10.06 | 10.15 | 10.16 | 10.24 | 10.36 | 10.50 | 10.77 | 10.18 |
| Variance | Ours | 0.111 | 0.066 | 0.089 | 0.062 | 0.110 | 0.066 | 0.086 | 0.108 | 0.125 | 0.196 | 0.134 |
| Variance | Paper | 0.101 | 0.054 | 0.085 | 0.051 | 0.102 | 0.051 | 0.077 | 0.096 | 0.109 | 0.173 | 0.124 |
| Skewness | Ours | -1.36 | -0.19 | 0.30 | 0.06 | 0.24 | 0.01 | 0.93 | 0.48 | 0.25 | -0.26 | 0.43 |
| Skewness | Paper | -1.39 | -0.71 | 0.35 | 0.02 | 0.58 | 0.43 | 0.47 | 0.70 | 0.39 | 1.00 | 0.58 |
| Kurtosis | Ours | 6.5 | 10.6 | 7.5 | 11.2 | 7.3 | 12.0 | 8.7 | 6.3 | 5.5 | 6.5 | 6.2 |
| Kurtosis | Paper | 7.8 | 14.1 | 9.0 | 15.6 | 7.8 | 14.8 | 10.0 | 8.1 | 6.7 | 7.0 | 7.4 |

*Notes:* Ours: k-means classes (K = 10) on the default synthetic panel (77,575 workers, 1,156 firms). Paper: BLM (2019), Table I, Swedish data. The ten classes capture 97% of the between-firm variance of log earnings (0.0013 left within classes out of 0.0419).

### Table 2, panel A. Variance decomposition and additivity: the paper's Table II against the exact truth of the stored model and the full-settings estimate (x100)

|  | Var(&alpha;) | Var(&psi;) | 2Cov | Resid. | Corr | R&sup2;, add. | R&sup2;, inter. |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Paper, Table II | 60.03 | 2.56 | 12.17 | 25.24 | 49.13 | 74.80 | 75.80 |
| (s.e.) | 0.85 | 0.16 | 0.39 | 0.59 | 0.86 |  |  |
| Truth, Swedish mix | 60.13 | 2.54 | 12.09 | 25.24 | 48.87 | 74.76 | 75.68 |
| Truth, default panel | 59.78 | 2.55 | 11.51 | 26.16 | 46.55 | 73.84 | 74.90 |
| Estimate, exact formulas | 59.53 | 2.57 | 11.72 | 26.18 | 47.34 | 73.82 | 74.92 |
| Estimate, package sim. | 59.34 | 2.58 | 11.74 | 26.35 | 47.47 |  |  |

### Table 2, panel B. Reallocation, random assignment minus data (x100)

|  | Mean | Median | 10th pct. | 90th pct. | Variance |
| --- | ---: | ---: | ---: | ---: | ---: |
| Paper, Table II | 0.50 | 0.58 | 2.60 | -1.24 | -1.12 |
| (s.e.) | 0.10 | 0.11 | 0.19 | 0.31 | 0.11 |
| Truth, Swedish mix | 0.54 | 0.58 | 2.67 | -1.21 | -1.15 |
| Truth, default panel | 0.50 | 0.52 | 2.47 | -1.16 | -1.12 |
| Estimate, exact formulas | 0.48 | 0.56 | 2.56 | -1.46 | -1.02 |

*Notes:* Paper: BLM (2019), Table II, with parametric-bootstrap standard errors (200 replications) in parentheses. Truth is computed exactly from the authors' stored model, on the stayer/mover mix of Sweden (3.3% movers) or of the default panel (25% movers). The estimate is the authors' two-step estimator at their settings (50 EM starts, best 10 kept, up to 2000 iterations) on the default panel; the package's own decomposition uses 1,000,000 simulated draws.

### Table 3. The six worker types of the authors' estimated model: size, mobility, pay gradient and recoverability

| Type | Mean log earnings | Share of stayers (%) | Movers per 100 stayers | Gradient, class 1 to 10 | Within-cell s.d., min | Within-cell s.d., max | Share of interaction var. (%) | Recovered (%, D3) |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 9.68 | 4.45 | 6.18 | 1.01 | 0.45 | 1.01 | 75.9 | 75.1 |
| 2 | 9.89 | 22.84 | 4.32 | 0.19 | 0.12 | 0.23 | 11.2 | 86.7 |
| 3 | 10.11 | 40.52 | 2.40 | 0.18 | 0.09 | 0.14 | 2.8 | 84.4 |
| 4 | 10.36 | 19.91 | 3.35 | 0.32 | 0.12 | 0.34 | 2.8 | 84.5 |
| 5 | 10.68 | 9.28 | 3.58 | 0.11 | 0.13 | 0.28 | 5.9 | 90.5 |
| 6 | 11.16 | 2.99 | 4.54 | 0.57 | 0.14 | 0.40 | 1.4 | 85.4 |

*Notes:* Computed from the authors' stored model (types relabelled by mean earnings). Recovered: share of movers whose most likely estimated type is their true type, BLM with k-means classes in design D3. The bottom two types make up 98.8% of the stayers of class 1 and the top three 91.5% of those of class 10; the interaction accounts for 0.92% of Var(y) (Swedish mix).

### Table 4. The four simulated panels: workers, movers and firm sizes

| Design | Firm sizes | Stayers | Movers | Firms | Stayers per firm | Mover spells per firm | Mover share (%) |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| D0 | Package default | 58018 | 19557 | 1156 | 50.2 | 33.84 | 25.2 |
| D2 | Small, equal | 58018 | 19557 | 4229 | 13.7 | 9.25 | 25.2 |
| D3 | Swedish, log-normal | 580180 | 19557 | 42368 | 13.7 | 0.92 | 3.3 |
| D3u | Swedish, equal | 580180 | 19557 | 42344 | 13.7 | 0.92 | 3.3 |

*Notes:* A mover counts at both firms, so mover spells per firm are 2 x movers / firms. D3 draws firm sizes from a discretized log-normal with mu = 0.631 and sigma = 1.986 (mean 13.7 workers per firm, 20.7% of firms with at least 10 workers, 45.5% with a single stayer).

### Table 5. Full against Monte Carlo EM settings on the same default panel (x100)

|  | Var(&alpha;) | Var(&psi;) | 2Cov | Resid. | Corr | R&sup2; gain | Realloc. | MI |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Truth | 59.78 | 2.55 | 11.51 | 26.16 | 46.55 | 1.06 | 0.50 | 15.47 |
| Full settings | 59.53 | 2.57 | 11.72 | 26.18 | 47.34 | 1.10 | 0.48 | 16.38 |
| Monte Carlo settings | 61.39 | 2.37 | 11.20 | 25.04 | 46.44 | 0.88 | 0.51 | 16.14 |

*Notes:* Full settings: 50 EM starts, best 10 kept, up to 2000 iterations (61 minutes). Monte Carlo settings: 10 starts, best 5 kept, 500 iterations (6.3 minutes). Both fits use the same simulated panel; mover log likelihood 1879.9 (full) and 1879.5 (Monte Carlo).

### Table 6. E1: AKM, plain and bias-corrected, on panels with a known truth (x100)

| Design | Estimator | Var(&alpha;) | Var(&psi;) | 2Cov | Resid. | Corr | Connected set (% firms) |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| D0 | Truth | 59.78 | 2.55 | 11.51 | 26.16 | 46.55 |  |
| D0 | AKM | 73.50 | 4.48 | 7.88 | 12.04 | 21.70 | 100.0 |
| D0 | AKM, bias-corrected | 59.86 | 2.88 | 10.72 | 26.54 | 40.81 | 100.0 |
| D2 | AKM | 80.75 | 11.04 | -4.67 | 11.22 | -7.81 | 99.8 |
| D2 | AKM, bias-corrected | 62.51 | 4.02 | 8.08 | 25.39 | 25.47 | 99.8 |
| D3 | Truth | 60.13 | 2.54 | 12.09 | 25.24 | 48.87 |  |
| D3 | AKM | 94.89 | 25.84 | -33.56 | 11.08 | -33.89 | 23.8 |
| D3 | AKM, bias-corrected | 67.81 | 9.85 | -2.04 | 24.38 | -3.95 | 23.8 |
| D3u | AKM | 531.02 | 460.52 | -903.09 | 9.70 | -91.31 | 11.4 |
| D3u | AKM, bias-corrected (not defined: negative Var(psi)) |  |  |  |  |  | 11.4 |

*Notes:* AKM on the largest connected set; correction of Andrews et al. (2008) under homoskedasticity. The truth in D2 equals the truth in D0, and the truth in D3u equals the truth in D3. One replication per design.

### Table 7. E1: BLM with k-means and with true classes as workers per firm and movers fall (x100)

| Design | Estimator | Var(&alpha;) | Var(&psi;) | 2Cov | Corr | MI | R&sup2; gain | Realloc. | ARI |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| D0 | Truth | 59.78 | 2.55 | 11.51 | 46.55 | 15.47 | 1.06 | 0.50 |  |
| D0 | BLM, k-means | 58.93 | 2.53 | 11.33 | 46.43 | 15.13 | 1.30 | 0.62 | 0.78 |
| D0 | BLM, true classes | 60.12 | 2.54 | 11.48 | 46.48 | 15.80 | 1.20 | 0.66 | 1.00 |
| D2 | BLM, k-means | 60.05 | 2.30 | 11.43 | 48.63 | 18.32 | 1.17 | 0.72 | 0.33 |
| D2 | BLM, true classes | 59.86 | 2.77 | 11.66 | 45.25 | 15.31 | 1.47 | 0.47 | 1.00 |
| D3 | Truth | 60.13 | 2.54 | 12.09 | 48.87 | 18.47 | 0.92 | 0.54 |  |
| D3 | BLM, k-means | 59.66 | 2.39 | 12.56 | 52.61 | 22.04 | 0.83 | 0.59 | 0.12 |
| D3 | BLM, true classes | 59.89 | 2.55 | 11.93 | 48.31 | 18.42 | 0.99 | 0.53 | 1.00 |

*Notes:* The truth in D2 equals the truth in D0. ARI: adjusted Rand index of firm classes. In D3 the worker-weighted ARI is 0.68 and 15% of workers are in misclassified firms. One replication per cell.

### Table 9. E2a: R2 gain and mean reallocation effect when the complementarities are scaled by lambda (x100)

| Design | &lambda; | R&sup2; gain: Truth | BLM | BLM, true cl. | Reallocation: Truth | BLM | BLM, true cl. | AKM-BC Corr |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| D0 | -1 | 1.06 | 0.80 | 0.79 | -0.50 | -0.49 | -0.41 | 41.6 |
| D0 | 0 | -0.00 | 0.19 | 0.13 | 0.00 | 0.38 | -0.20 | 43.0 |
| D0 | 1 | 1.06 | 1.30 | 1.20 | 0.50 | 0.62 | 0.66 | 40.8 |
| D0 | 2 | 4.11 | 4.39 | 5.05 | 1.01 | 0.86 | 0.75 | 36.9 |
| D3 | -1 | 0.92 | 0.60 | 0.89 | -0.54 | -0.28 | -0.35 | -1.8 |
| D3 | 0 | -0.00 | 0.04 | 0.03 | 0.00 | -0.00 | 0.04 | 6.8 |
| D3 | 1 | 0.92 | 0.83 | 0.99 | 0.54 | 0.59 | 0.53 | -4.0 |
| D3 | 2 | 3.57 | 3.04 | 3.26 | 1.07 | 1.25 | 1.10 | -7.3 |

*Notes:* BLM: k-means classes. AKM-BC: bias-corrected AKM correlation; the true correlation is 46.4-46.6 (D0) and 48.9 (D3) across lambda. In D3, BLM's correlation is 50.5-52.8 across lambda with k-means classes and 45.2-48.7 with true classes. One replication per cell.

### Figure 2. E2a: estimated against true mean reallocation effect as the scale of complementarity varies

![Figure 2](figure-02.png)

### Table 10. E2b: normal and mixture-of-mixtures fits when earnings within cells are skewed or heavy-tailed (x100)

| Shape | Design | Estimator | Var(&alpha;) | Var(&psi;) | Resid. | Corr |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| Skewed | D0 | Truth | 59.78 | 2.55 | 26.16 | 46.55 |
| Skewed | D0 | Normal, L=6 | 55.01 | 3.32 | 29.69 | 44.32 |
| Skewed | D0 | Normal, L=7 | 56.83 | 3.16 | 28.11 | 44.43 |
| Skewed | D0 | Mixture of mixtures, L=6 | 59.12 | 2.52 | 27.06 | 46.25 |
| Skewed | D3 | Truth | 60.13 | 2.54 | 25.24 | 48.87 |
| Skewed | D3 | Normal, L=6 | 60.17 | 2.49 | 25.24 | 49.40 |
| Skewed | D3 | Mixture of mixtures, L=6 | 60.12 | 2.50 | 25.03 | 50.42 |
| t5 | D0 | Normal, L=6 | 59.91 | 2.58 | 25.57 | 48.02 |
| t5 | D0 | Mixture of mixtures, L=6 | 60.67 | 2.45 | 25.22 | 47.80 |
| t5 | D3 | Normal, L=6 | 59.41 | 2.77 | 24.82 | 50.65 |
| t5 | D3 | Mixture of mixtures, L=6 | 61.64 | 2.31 | 23.58 | 52.31 |

*Notes:* Same truth as the authors' model (only within-cell shapes change). Skewed: standardized 0.9 N(0,1) + 0.1 N(3,1), skewness 0.80 and kurtosis 4.0; t5: scaled Student t with 5 degrees of freedom, kurtosis 8.3. With the skewed shape, the skewness of log earnings in class 10 is 0.31 (D0) and 0.26 (D3). One replication per cell.

### Table 11. E2c: BLM on a Shimer-Smith sorting model with positive or negative assortative matching (x100)

| Case | Estimator | Var(&alpha;) | Var(&psi;) | Corr | R&sup2; gain | Realloc. | ARI |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| NAM, authors' settings | Truth | 90.35 | 10.45 | -27.44 | 5.86 | -0.45 |  |
| NAM, authors' settings | BLM | 86.75 | 6.39 | -19.60 | 4.36 | -0.36 | 0.30 |
| NAM, small firms | Truth | 75.09 | 8.67 | -27.61 | 4.91 | -0.45 |  |
| NAM, small firms | BLM | 69.04 | 2.79 | -17.59 | 1.87 | -0.15 | 0.11 |
| PAM, authors' settings | Truth | 64.55 | 4.49 | 37.73 | 7.93 | -1.10 |  |
| PAM, authors' settings | BLM | 67.11 | 3.37 | 40.93 | 6.64 | -0.96 | 0.53 |
| PAM, small firms | Truth | 53.77 | 3.68 | 37.33 | 6.61 | -1.09 |  |
| PAM, small firms | BLM | 57.98 | 2.06 | 43.19 | 3.38 | -0.88 | 0.20 |

*Notes:* Authors' settings: 50 workers per firm, 90% of log-wage variance explained by types and firms. Small firms: 13.7 workers per firm, 75%. One draw per case.

### Table 12. E3: estimated firm share Var(psi)/Var(y) by number of classes K, against the truth and the paper's Table III (x100)

| DGP | Design | Truth | K=3 | K=5 | K=10 | K=20 | K=40 |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Discrete (tau_f=0) | D0 | 2.55 | 1.79 | 1.97 | 2.51 | 2.43 | 2.59 |
| Discrete (tau_f=0) | D2 | 2.55 | 1.28 | 1.81 | 2.56 | 2.04 | 2.52 |
| Continuous (tau_f=1) | D0 | 2.53 | 1.52 | 1.98 | 2.13 | 2.57 | 2.27 |
| Continuous (tau_f=1) | D2 | 2.53 | 1.36 | 1.93 | 2.05 | 2.18 | 2.83 |
| Continuous + eta | D0 | 4.73 | 2.79 | 4.02 | 4.05 | 4.30 | 4.34 |
| Continuous + eta | D2 | 4.73 | 2.58 | 3.12 | 3.61 | 3.81 | 3.72 |
| Paper, Table III |  |  | 1.40 |  | 2.60 | 2.90 |  |

*Notes:* BLM with k-means classes and L = 6. One replication per cell. With the within-class firm effect eta the true correlation is 33.9; BLM's correlation is 44.2 (D0) and 46.3 (D2) at K = 10 and 44.6 and 46.5 at K = 40.

### Figure 3. E3: estimated firm share against the number of classes K

![Figure 3](figure-03.png)

### Table 13. E3: number of classes selected by the restored BLM (2022) rule and by a held-out likelihood

| DGP | Design | True K | BLM (2022) rule | Held-out likelihood |
| --- | --- | ---: | ---: | ---: |
| Discrete, merged classes | D0 | 5 | 5 |  |
| Discrete, merged classes | D2 | 5 | 4 |  |
| Discrete | D0 | 10 | 10 | 10 |
| Discrete | D2 | 10 | 5 | 10 |
| Continuous | D0 |  | 9 | 5 |
| Continuous | D2 |  | 5 | 5 |
| Continuous + eta | D0 |  | 10 | 3 |
| Continuous + eta | D2 |  | 5 | 10 |

*Notes:* Merged classes: a discrete DGP with five classes obtained by merging adjacent classes of the authors' model. The held-out likelihood is evaluated at K in {3, 5, 10, 20, 40}; mean held-out log likelihood per mover at these K: Discrete (tau_f=0) D0: -0.082, -0.022, -0.002, -0.078, -0.550; Discrete (tau_f=0) D2: -0.007, 0.002, 0.007, -0.131, -0.504; Continuous (tau_f=1) D0: -0.020, 0.032, -0.014, -0.060, -0.578; Continuous (tau_f=1) D2: -0.027, 0.004, -0.047, -0.112, -0.523; Continuous + eta D0: -0.079, -0.094, -0.093, -0.182, -0.645; Continuous + eta D2: -0.128, -0.104, -0.082, -0.187, -0.553.

### Table 14. E3: decomposition by number of worker types L, against the truth and the paper's Table III (D0, K = 10, x100)

| DGP | L (empty: truth) | Var(&alpha;) | Var(&psi;) | Resid. | Corr | Held-out log lik. |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Discrete (tau_w=0) |  | 59.78 | 2.55 | 26.16 | 46.55 |  |
| Discrete (tau_w=0) | 3 | 14.48 | 12.60 | 61.65 | 41.74 | -0.178 |
| Discrete (tau_w=0) | 6 | 58.92 | 2.63 | 26.99 | 46.00 | -0.015 |
| Discrete (tau_w=0) | 9 | 58.24 | 2.63 | 27.37 | 47.48 | 0.056 |
| Continuous (tau_w=1) |  | 59.60 | 2.54 | 26.69 | 45.36 |  |
| Continuous (tau_w=1) | 3 | 42.03 | 5.95 | 38.94 | 41.36 | -0.312 |
| Continuous (tau_w=1) | 6 | 58.42 | 2.64 | 27.85 | 44.69 | -0.160 |
| Continuous (tau_w=1) | 9 | 59.08 | 3.07 | 26.54 | 41.96 | -0.167 |
| Paper, Table III | 3 | 13.50 | 13.40 | 60.80 | 45.40 |  |
| Paper, Table III | 9 | 53.30 | 3.50 | 30.10 | 48.20 |  |

*Notes:* Held-out log likelihood: mean per held-out mover. One replication per cell.

### Table 15. E4: period-1 against period-specific classification when firms drift between classes (x100)

| &pi; | Design | Estimator | Var(&alpha;) | Var(&psi;) | Corr | R&sup2; gain | Dest. class wrong (%) |
| ---: | --- | --- | ---: | ---: | ---: | ---: | ---: |
|  |  | Truth | 59.78 | 2.55 | 46.55 | 1.06 |  |
| 0.1 | D0 | Period-1 classes (baseline) | 61.17 | 2.24 | 46.81 | 1.42 | 17.0 |
| 0.1 | D0 | Period-specific classes | 59.33 | 2.54 | 47.72 | 1.58 | 18.8 |
| 0.1 | D2 | Period-1 classes (baseline) | 59.87 | 2.16 | 47.23 | 0.91 | 55.7 |
| 0.1 | D2 | Period-specific classes | 60.90 | 2.16 | 47.56 | 0.90 | 56.7 |
| 0.3 | D0 | Period-1 classes (baseline) | 61.31 | 2.39 | 44.99 | 1.06 | 34.3 |
| 0.3 | D0 | Period-specific classes | 61.41 | 2.31 | 44.25 | 0.94 | 31.3 |
| 0.3 | D2 | Period-1 classes (baseline) | 60.50 | 1.97 | 51.01 | 0.70 | 52.6 |
| 0.3 | D2 | Period-specific classes | 62.15 | 1.86 | 49.50 | 0.68 | 50.2 |
| 0.3 | D2 | True period-specific classes | 61.38 | 2.33 | 46.15 | 0.93 |  |

*Notes:* Dest. class wrong: share of movers whose destination label differs from their true period-2 class; it combines classification error and drift. One replication per cell.


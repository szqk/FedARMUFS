# FedARMUFS

A MATLAB reference implementation of federated multi-view unsupervised
feature selection. In each trial, every client independently applies AFRC to
its own multi-view partition and computes scores for the original features.
Clients then normalize and jointly clip their multi-view score vectors before
one protected score-aggregation round selects shared features. The included
MATLAB program emulates all clients in one process; it is not a deployment with
isolated machines or a cryptographic secure-aggregation implementation.

## Run

Open the repository root in MATLAB R2022a or later and run:

```matlab
FedARMUFS
```

The program runs 30 independently seeded trials on the included HandWritten
dataset and prints only the mean ACC and NMI as percentages. Each trial repeats
the client partition, client-local AFRC fitting, score protection and
aggregation, and clustering evaluation. Clustering uses the bundled
`reference_kmeans` implementation with one K-means++ initialization per trial
and a maximum of 200 iterations. No MATLAB built-in `kmeans` is called, and no
trial-level metrics are printed.
To return the metrics to workspace variables, use:

```matlab
[ACC,NMI] = FedARMUFS;
```

The program does not write logs, figures, or experiment result files.

## HandWritten result

The main program's private FedARMUFS result is the mean over 30 complete runs
under the settings listed below. The separate Table 8 re-evaluation reports
the comparison settings and their run-to-run variability.

| Metric | Mean |
| --- | ---: |
| ACC | 76.5617% |
| NMI | 77.3726% |

### Table 8 re-evaluation

`experiments/run_handwritten_table8.m` evaluates private and non-private
FedARMUFS, random feature selection, and AllFea on the bundled data. It uses
30 seeds (3043–3072), five balanced IID clients, FR=0.40 per view, C=1,
epsilon=1, delta=1e-5, and the project's `reference_kmeans` with one
K-means++ initialization and a maximum of 200 iterations per evaluation. The
same K-means seed is used across methods within each run. For the main
comparison, all methods use feature-wise z-scoring followed by row-wise L2
normalization. `AllFea-raw` is an additional diagnostic without this
preprocessing and should not be compared directly with the main rows.

The table reports the project NMI (`MI/sqrt(H(Y)H(Z))`) and the PTFS NMI
(`MI/max(H(Y),H(Z))`) so the normalization definition is explicit. Values are
means ± sample standard deviations over 30 run-level scores.

| Selection | ACC (%) | NMI, geometric (%) | NMI, PTFS (%) | $\sigma_{\mathrm{agg}}$ | SNR |
| --- | ---: | ---: | ---: | ---: | ---: |
| Private | 76.5617 ± 9.0697 | 77.3726 ± 3.9560 | 76.5759 ± 4.3159 | 1.9379 | $(3.7710\pm0.0711)\times10^{-4}$ |
| Non-private | 70.0517 ± 6.1953 | 69.9351 ± 3.3637 | 69.1172 ± 3.4515 | — | — |
| Random | 75.7517 ± 6.6252 | 77.3265 ± 3.0552 | 76.3459 ± 3.3644 | — | — |
| AllFea, standardized + row L2 | 75.0417 ± 7.9914 | 77.2745 ± 3.8178 | 76.2812 ± 4.1676 | — | — |
| AllFea, raw concatenation¹ | 51.1717 ± 5.1138 | 57.4388 ± 2.4366 | 56.2573 ± 2.6582 | — | — |

¹ Diagnostic only. This row uses a different preprocessing pipeline.

The two AllFea diagnostic rows reproduce the values shown in the supplied
reference screenshot to rounding, using `reference_kmeans` with one
initialization per run. The manuscript's Table 8 instead reports AllFea as
67.12% ACC / 59.42% NMI, private as 87.95 ± 2.74% ACC / 82.46 ± 2.59% NMI,
non-private as 87.95%/82.46%, and SNR as 1.85×10⁻⁴. The current single-start
pipeline does not reproduce those Table 8 values. These results should be
treated as a repository-level diagnostic, not as an exact replication of the
original MATLAB experiment. The discrepancies need to be resolved before
using Table 8 to support a superiority claim.

To reproduce the comparison in MATLAB, run:

```matlab
addpath('experiments');
summary = run_handwritten_table8;
```

The script writes only `results/HandWritten_Table8_summary.csv` and
`results/HandWritten_Table8_runs.csv`. These contain summary statistics and
the 30 run-level ACC/NMI values under both NMI definitions, plus the private
setting's noise scale and SNR. They do not contain clustering labels or
per-client scores.

## Example settings

| Setting | Value |
| --- | --- |
| Dataset | HandWritten / UCI Multiple Features, fully observed views |
| Samples / classes / views | 2000 / 10 / 6 |
| View dimensions | 240 / 76 / 216 / 47 / 64 / 6 |
| Clients / partition | 5 / approximately equal IID subsets |
| Feature retention ratio | FR=0.40 in every view |
| Client-local learner | Each client independently runs AFRC through `src/AFRC.m` |
| Anchor ratio / lambda / gamma | 0.04 / 1 / 1 |
| Local stopping tolerance / maximum sweeps | 0.01 / 100 |
| Spectral scoring parameter | zeta=0.9 |
| Clipping bound / privacy epsilon / delta | 1 / 1 / 1e-5 |
| Random seeds | 3043–3072, MATLAB twister; one seed per complete run |
| K-means | `reference_kmeans`, one K-means++ initialization per run, 200 iterations maximum |

At Stage 1, each client z-scores its features using only its own samples, then
runs AFRC locally to learn feature relationships with cyclic block optimization
and compute original-feature importance by spectral scoring. No labels are
passed into this local scoring step. At Stage 2, each client normalizes scores
per view, jointly clips its complete multi-view contribution, and adds its
independent Gaussian noise share and cancelling mask. Public equal weights are
used in the one-round score aggregation. The bundled masks and noise streams
are simulated within the same MATLAB process; see
[`FEDERATED_PRIVACY.md`](FEDERATED_PRIVACY.md) for assumptions and limitations.

The offline evaluator concatenates selected original features, z-scores each
feature, and normalizes each sample row to unit L2 norm before clustering.
Labels are used only to set the number of clusters and calculate
ACC/NMI after feature selection. ACC uses optimal label matching; NMI uses
MI/sqrt(H(labels)*H(clusters)). Returned workspace values are fractions in
[0,1]; the console reports the 30-run means as percentages.

The simplex-constrained AFRC updates use batched accelerated projected
gradient with tolerance 1e-7 and at most 300 iterations per subproblem.

## Files

- `FedARMUFS.m`: the single runnable example.
- `src/AFRC.m`: client-local AFRC entry point.
- `src/`: local learning, spectral scoring, protected aggregation, and metrics.
- `data/HandWritten.mat`: the example input, containing aligned views `X` and labels `Y`.
- `data/README.md`: input format and dataset reference.

## Data and license

The input is a MATLAB container for the six views of
[UCI Multiple Features](https://archive.ics.uci.edu/dataset/72/multiple+features),
also called HandWritten or Mfeat. Citation: Duin, R. (1998), *Multiple Features*,
UCI Machine Learning Repository, [doi:10.24432/C5HC70](https://doi.org/10.24432/C5HC70).
The dataset is licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/),
separately from the software license.

The MATLAB code is distributed under the MIT License. See [NOTICE.md](NOTICE.md)
for AFRC attribution and [FEDERATED_PRIVACY.md](FEDERATED_PRIVACY.md) for the
privacy mechanism and simulation assumptions.

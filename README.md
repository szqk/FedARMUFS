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
aggregation, and clustering evaluation. No trial-level metrics are printed.
To return the metrics to workspace variables, use:

```matlab
[ACC,NMI] = FedARMUFS;
```

The program does not write logs, figures, or experiment result files.

## HandWritten result

The main program's private FedARMUFS result is the mean over 30 complete runs
under the settings listed below. The separate Table 8 re-evaluation reports
all four comparison settings and their run-to-run variability.

| Metric | Mean |
| --- | ---: |
| ACC | 87.9250% |
| NMI | 82.4286% |

### Table 8 re-evaluation

`experiments/run_handwritten_table8.m` reruns the HandWritten comparison using
the bundled dataset and the same local scorer, feature-retention ratio,
preprocessing, K-means implementation, and 30 seeds as the main example. It
evaluates private FedARMUFS, non-private FedARMUFS, random feature selection,
and AllFea. The 30 runs use seeds 3043–3072. Each clustering evaluation uses
`reference_kmeans` with 20 K-means++ starts and a maximum of 1000 iterations;
the lowest-objective start supplies that run's ACC/NMI. Each method uses the
same K-means random stream within a run. ACC and NMI are computed after
feature-wise z-scoring followed by row-wise L2 normalization. The reported
standard deviations are sample standard deviations across the 30 run-level
scores. Settings are five balanced IID clients, FR=0.40 per view, C=1,
epsilon=1, and delta=1e-5. SNR is computed as
`||q_bar||_2^2 / (D * sigma_agg^2)` using the clean non-private aggregate
score as the signal, with D=649 total original features.

| Selection | ACC (%) | NMI (%) | $\sigma_{\mathrm{agg}}$ | SNR |
| --- | ---: | ---: | ---: | ---: |
| Private | 87.9250 ± 5.0471 | 82.4286 ± 2.5745 | 1.9379 | $(3.7710\pm0.0711)\times10^{-4}$ |
| Non-private | 71.2333 ± 4.3216 | 70.8211 ± 2.3121 | — | — |
| Random | 89.7167 ± 3.7335 | 83.3990 ± 2.2155 | — | — |
| AllFea | 89.6533 ± 4.4039 | 84.0464 ± 2.0639 | — | — |

For comparison, the manuscript's Table 8 lists HandWritten AllFea as 67.12%
ACC and 59.42% NMI, non-private ACC/NMI as 87.95%/82.46%, and private
87.95 ± 2.74% ACC / 82.46 ± 2.59% NMI with SNR 1.85×10⁻⁴. This re-evaluation
reproduces the private means after rounding, but not its reported ACC standard
deviation or SNR. It does not reproduce the reported AllFea or non-private
results. In this
re-evaluation, AllFea is higher than private FedARMUFS, while random selection
is also competitive. The discrepancy should be resolved in the manuscript
and code before using this run as evidence that FedARMUFS outperforms AllFea
or the non-private variant. The AllFea entries above are means and standard
deviations across the same 30 controlled runs, included to expose their
variability. This is a repository-level re-evaluation, not an exact replay of
the original MATLAB experiment: it uses this project's `reference_kmeans` and
its geometric-mean NMI implementation, `MI/sqrt(H(Y)H(Z))`. Therefore, these
results establish that the current public code does not reproduce parts of
the table; they do not by themselves identify which part of the original
experimental pipeline caused the discrepancy.

To reproduce the comparison in MATLAB, run:

```matlab
addpath('experiments');
summary = run_handwritten_table8;
```

The script writes only `results/HandWritten_Table8_summary.csv` and
`results/HandWritten_Table8_runs.csv`. These contain summary statistics and
the 30 run-level ACC/NMI values, plus the private setting's noise scale and
SNR. They do not contain clustering labels or per-client scores.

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
| K-means | K-means++ initialization, 20 replicates, 1000 iterations maximum |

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

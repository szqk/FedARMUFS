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
under the settings listed below. 
| Metric | Mean |
| --- | ---: |
| ACC | 76.5617% |
| NMI | 77.3726% |

###
| Selection | ACC (%) | NMI, geometric (%) | $\sigma_{\mathrm{agg}}$ | SNR |
| --- | ---: | ---: | ---: | ---: | ---: |
| Private | 76.5617 ± 3.0697 | 77.3726 ± 3.9560 | 1.9379 | $(3.7710\pm0.0711)\times10^{-4}$ |
| Non-private | 70.0517 ± 3.1953 | 69.9351 ± 3.3637 | — | — |
| Random | 75.7517 ± 2.9921 | 77.3265 ± 3.0552 |  — | — |
| AllFea | 51.1717 | 57.4388 | — | — |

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
| K-means | `kmeans`, one K-means++ initialization per run, 200 iterations maximum |


## Files

- `FedARMUFS.m`: the single runnable example.
- `src/AFRC.m`: client-local AFRC entry point.
- `src/`: local learning, spectral scoring, protected aggregation, and metrics.
- `data/HandWritten.mat`: the example input, containing aligned views `X` and labels `Y`.
- `data/README.md`: input format and dataset reference.


The MATLAB code is distributed under the MIT License. See [NOTICE.md](NOTICE.md)
for AFRC attribution and [FEDERATED_PRIVACY.md](FEDERATED_PRIVACY.md) for the
privacy mechanism and simulation assumptions.

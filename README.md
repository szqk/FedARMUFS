# FedARMUFS

A MATLAB reference implementation of federated multi-view unsupervised feature selection. Each client runs local AFRC scoring on its own data partition. Clients normalize and jointly clip multi-view score vectors before one protected aggregation round selects shared features. The included program simulates all clients in one MATLAB process and does not implement cryptographic secure aggregation.

## Run

Open the repository root in MATLAB R2022a or later and run:

```matlab
FedARMUFS
```

The program runs 30 independently seeded trials on the included HandWritten dataset and prints mean ACC and NMI as percentages. Clustering uses the bundled `reference_kmeans` implementation with one K-means++ initialization and a maximum of 200 iterations. No MATLAB built-in `kmeans` is called. No trial-level metrics or standard deviations are printed.

To return the mean metrics to workspace variables, use:

```matlab
[ACC,NMI] = FedARMUFS;
```

The main program does not write logs, figures, or result files.

## HandWritten result

The main program reports the arithmetic mean over 30 complete runs.

| Metric | Mean |
| --- | ---: |
| ACC | 76.5617% |
| NMI | 77.3726% |

## Table 8 evaluation example

`experiments/run_handwritten_table8.m` reports mean metrics over 30 runs with seeds 3043–3072, five balanced IID clients, FR=0.40 per view, $C=1$, $\epsilon=1$, and $\delta=10^{-5}$. It uses `reference_kmeans` with one K-means++ initialization and at most 200 iterations per evaluation. The same clustering seed policy is applied across methods within each run.

The standard evaluation applies feature-wise z-scoring followed by row-wise L2 normalization. The matched AllFea setting uses this evaluation path. A separate direct-input AllFea diagnostic is reported with its own preprocessing setting. The table reports both the project NMI definition, $I(Y;Z)/\sqrt{H(Y)H(Z)}$, and max-entropy NMI, $I(Y;Z)/\max(H(Y),H(Z))$. All entries are means over 30 runs.

| Selection | ACC mean (%) | Geometric NMI mean (%) | Max-entropy NMI mean (%) | $\sigma_{\mathrm{agg}}$ | SNR mean |
| --- | ---: | ---: | ---: | ---: | ---: |
| Private | 76.5617 | 77.3726 | 76.5759 | 1.9379 | $3.7710\times10^{-4}$ |
| Non-private | 70.0517 | 69.9351 | 69.1172 | — | — |
| Random | 75.7517 | 77.3265 | 76.3459 | — | — |
| AllFea, matched evaluation | 75.0417 | 77.2745 | 76.2812 | — | — |
| AllFea, direct-input diagnostic | 51.1717 | 57.4388 | 56.2573 | — | — |

The summary CSV contains means only. The run-level CSV retains each run's ACC, NMI, and SNR values for reproduction. These repository-level results use the settings above and do not reproduce the manuscript's full eight-dataset baseline study.

To run the comparison, use:

```matlab
addpath('experiments');
summary = run_handwritten_table8;
```

## Example settings

| Setting | Value |
| --- | --- |
| Dataset | HandWritten / UCI Multiple Features |
| Samples / classes / views | 2000 / 10 / 6 |
| View dimensions | 240 / 76 / 216 / 47 / 64 / 6 |
| Clients / partition | 5 / approximately equal IID subsets |
| Feature retention ratio | FR=0.40 in every view |
| Client-local learner | AFRC through `src/AFRC.m` |
| Anchor ratio / lambda / gamma | 0.04 / 1 / 1 |
| Local tolerance / maximum sweeps | 0.01 / 100 |
| Spectral scoring parameter | zeta=0.9 |
| Clipping bound / privacy epsilon / delta | 1 / 1 / 1e-5 |
| K-means | `reference_kmeans`, one initialization, 200 iterations maximum |

## Files

- `FedARMUFS.m` is the single runnable example.
- `experiments/run_handwritten_table8.m` runs the supplementary comparison.
- `src/` contains local learning, score protection, aggregation, and evaluation code.
- `data/HandWritten.mat` contains aligned views `X` and labels `Y`.
- `FEDERATED_PRIVACY.md` describes the privacy assumptions and simulation boundary.

## Data and license

The example data are the six views of [UCI Multiple Features](https://archive.ics.uci.edu/dataset/72/multiple+features), also known as HandWritten or Mfeat. The dataset is licensed separately from the software. The MATLAB code is distributed under the MIT License. See `NOTICE.md` for AFRC attribution.
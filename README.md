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

The selected-feature settings apply feature-wise z-scoring followed by row-wise L2 normalization. AllFea retains the full input and uses the direct-input evaluation setting. NMI follows the project definition, $I(Y;Z)/\sqrt{H(Y)H(Z)}$. All entries are arithmetic means over 30 runs.

| Selection | ACC mean (%) | NMI mean (%) | $\sigma_{\mathrm{agg}}$ | SNR mean |
| --- | ---: | ---: | ---: | ---: |
| Private | 76.5617 | 77.3726 | 1.9379 | $3.7710\times10^{-4}$ |
| Non-private | 70.0517 | 69.9351 | — | — |
| Random | 75.7517 | 77.3265 | — | — |
| AllFea | 51.1717 | 57.4388 | — | — |

The summary CSV contains means only. The run-level CSV retains each run's ACC, NMI, and SNR values for reproduction. These repository-level results use the settings above and do not reproduce the manuscript's full eight-dataset baseline study.

To run the comparison, use:

```matlab
addpath('experiments');
summary = run_handwritten_table8;
```

## Feature-retention sweep

`experiments/run_handwritten_fr_sweep.m` evaluates the private FedARMUFS setting on HandWritten for FR values from 0.1 to 0.9. It uses 30 independently seeded runs, five balanced IID clients, the local AFRC scorer, and the bundled `reference_kmeans` evaluator with one K-means++ initialization and at most 200 iterations. Feature-wise z-scoring and row-wise L2 normalization are applied for clustering evaluation. The script calculates and saves arithmetic means only. It does not calculate standard deviations or save per-run metric records.

| FR | ACC mean (%) | NMI mean (%) |
| ---: | ---: | ---: |
| 0.1 | 73.0400 | 72.4248 |
| 0.2 | 76.8633 | 76.9215 |
| 0.3 | 76.1017 | 76.6247 |
| 0.4 | 76.5617 | 77.3726 |
| 0.5 | 75.5283 | 76.7188 |
| 0.6 | 76.0167 | 77.1568 |
| 0.7 | 76.2933 | 77.4078 |
| 0.8 | 75.3433 | 77.1230 |
| 0.9 | 74.0483 | 76.4630 |

The mean model-fitting time at FR=0.4 was 0.3719 seconds per run. The mean end-to-end trial time, including client partitioning and K-means evaluation, was 0.4281 seconds. Timing was measured with MATLAB R2025b on an Intel Core i9-14900KF. MATLAB startup and dataset loading are excluded. The means for all FR values and both timing measures are stored in `results/HandWritten_FR_sweep_mean.csv`.

To reproduce the sweep, run:

```matlab
addpath('experiments');
summary = run_handwritten_fr_sweep;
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
- `experiments/run_handwritten_fr_sweep.m` evaluates mean ACC, NMI, and runtime over FR values from 0.1 to 0.9.
- `src/` contains local learning, score protection, aggregation, and evaluation code.
- `data/HandWritten.mat` contains aligned views `X` and labels `Y`.
- `FEDERATED_PRIVACY.md` describes the privacy assumptions and simulation boundary.

## Original dataset source links

The original source archives are hosted by their respective providers and are not added to this repository. Download them directly from these sources:

- **COIL20:** [official unprocessed archive](https://www.cs.columbia.edu/CAVE/databases/SLAM_coil-20_coil-100/coil-20/coil-20-unproc.zip). The official unprocessed archive contains five objects, so it does not provide the full 20-class configuration in Table 2.
- **BBCSport:** [raw text archive](https://derekgreene.com/datasets/bbcsport-fulltext.zip). BBC article content remains copyrighted by the BBC and the provider states research/non-commercial terms.
- **Yale:** [original 165-image Yale Face Database archive](https://vision.ucsd.edu/datasets/yale_face_dataset_original/yalefaces.zip); [UCSD dataset page](https://vision.ucsd.edu/datasets/yale-face-database).
- **ORL_mtv:** [original AT&T/ORL image archive](http://www.cl.cam.ac.uk/Research/DTG/attarchive:pub/data/att_faces.zip) ([official dataset page](https://www.cl.cam.ac.uk/research/dtg/attarchive/facedatabase.html)).
- **WebKB:** [original CMU WebKB page archive](http://www.cs.cmu.edu/afs/cs.cmu.edu/project/theo-20/www/data/webkb-data.gtar.gz). This source is the historical CMU collection and may not match the 2,100-sample, 21-class configuration in Table 2.
- **Caltech101:** [original Caltech101 image archive](https://data.caltech.edu/records/mzrjq-6wc02/files/caltech-101.zip?download=1).

The multi-view feature matrices in Table 2 are derived representations and are not included here. Their exact sample subsets, feature extraction, and view construction must be matched separately. The repository currently includes only the HandWritten example data in `data/HandWritten.mat`.

HandWritten/Mfeat is available from the [UCI Machine Learning Repository](https://archive.ics.uci.edu/dataset/72/multiple+features) as six extracted feature sets. UCI states that the original image dataset is lost, so this is not a link to unprocessed source images. The dataset is licensed separately from the software. The MATLAB code is distributed under the MIT License. See `NOTICE.md` for AFRC attribution.

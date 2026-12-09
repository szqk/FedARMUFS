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

The following values are the means over 30 complete runs under the settings
listed below.

| Metric | Mean |
| --- | ---: |
| ACC | 87.9250% |
| NMI | 82.4286% |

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

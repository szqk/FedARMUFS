# FedARMUFS

A MATLAB reference implementation of federated multi-view unsupervised
feature selection. Each client runs AFRC locally and computes original-feature
scores. One round of protected score aggregation selects shared features.

## Run

Open the repository root in MATLAB R2022a or later and run:

```matlab
FedARMUFS
```

The program runs the included HandWritten example once and prints only ACC and NMI
as percentages.
To return the metrics to workspace variables, use:

```matlab
[ACC,NMI] = FedARMUFS;
```

The program does not write logs, figures, or experiment result files.

## Example settings

| Setting | Value |
| --- | --- |
| Dataset | HandWritten / UCI Multiple Features, fully observed views |
| Samples / classes / views | 2000 / 10 / 6 |
| View dimensions | 240 / 76 / 216 / 47 / 64 / 6 |
| Clients / partition | 5 / approximately equal IID subsets |
| Feature retention ratio | FR=0.40 in every view |
| Local learner | AFRC, through `src/AFRC.m` |
| Anchor ratio / lambda / gamma | 0.04 / 1 / 1 |
| Local stopping tolerance / maximum sweeps | 0.01 / 100 |
| Spectral scoring parameter | zeta=0.9 |
| Clipping bound / privacy epsilon / delta | 1 / 1 / 1e-5 |
| Random seed | 3043, MATLAB twister |
| K-means | K-means++ initialization, 20 replicates, 1000 iterations maximum |

Each client z-scores its features using only its own samples before AFRC
learning. This accommodates the different scales of the six feature sets.
The offline evaluator concatenates selected original features, z-scores each
feature, and normalizes each sample row to unit L2 norm before clustering.
Labels are used only to set the number of clusters and calculate
ACC/NMI after feature selection. ACC uses optimal label matching; NMI uses
MI/sqrt(H(labels)*H(clusters)). Returned workspace values are fractions in
[0,1]; the console multiplies them by 100 for percentage reporting.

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

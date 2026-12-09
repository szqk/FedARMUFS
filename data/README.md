# HandWritten example input

`HandWritten.mat` is the only dataset included in the example. It contains
2000 aligned samples from 10 handwritten-digit classes:

| X view | Feature set | Dimensions |
| --- | --- | ---: |
| 1 | Pixel averages | 240 |
| 2 | Fourier coefficients | 76 |
| 3 | Profile correlations | 216 |
| 4 | Zernike moments | 47 |
| 5 | Karhunen-Loeve coefficients | 64 |
| 6 | Morphological features | 6 |

Each `X{v}` is a sample-by-feature matrix. `Y` contains one label per sample.
There are no missing entries. The MAT container includes only these input
views and labels; it omits auxiliary view-name metadata.

The benchmark is [UCI Multiple Features](https://archive.ics.uci.edu/dataset/72/multiple+features),
also known as HandWritten or Mfeat. Please cite:

Duin, R. (1998). Multiple Features [Dataset]. UCI Machine Learning Repository.
https://doi.org/10.24432/C5HC70

The dataset is licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
The MATLAB code's MIT license does not replace the dataset license.

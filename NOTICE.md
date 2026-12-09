# Attribution and release scope

This repository contains a MATLAB implementation of FedARMUFS: client-local
anchor-based feature relationship learning, spectral scoring, score
protection, one-round aggregation, and an offline clustering evaluator.

## AFRC method attribution

The local model and spectral scoring follow the mathematical procedure in:

Qi Liu, Suyuan Liu, Jianhua Dai, Xueling Zhu, and Xinwang Liu,
“Linear Complexity Multi-View Unsupervised Feature Selection via
Anchor-Based Feature Relationship Construction,” IEEE Transactions on Image
Processing, 34:7889–7902, 2025.
https://doi.org/10.1109/TIP.2025.3635015

Upstream research-code reference: https://github.com/getupLiu/AFRC

The MATLAB files in this release implement the published equations. No source
files from the upstream AFRC repository are included. The method and its
authors are credited; the upstream software is not relicensed here.

## Dataset scope

The example includes one HandWritten / UCI Multiple Features input in
data/HandWritten.mat. Dataset citation:

Duin, R. (1998). Multiple Features [Dataset]. UCI Machine Learning Repository.
https://doi.org/10.24432/C5HC70

Dataset page: https://archive.ics.uci.edu/dataset/72/multiple+features
Dataset license: CC BY 4.0, https://creativecommons.org/licenses/by/4.0/

The supplied MAT container retains the six input matrices and labels and omits
auxiliary view-name metadata. Dataset licensing is separate from the MIT
license of the MATLAB code.

## Code license

The MATLAB code in this repository is distributed under the MIT license in
LICENSE. Dataset rights and the cited AFRC authorship remain separate.

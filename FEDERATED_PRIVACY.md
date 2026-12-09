# Privacy calibration and simulation boundary

The example calls AFRC through `src/AFRC.m` and computes feature scores on each
client's partition, then protects and aggregates the resulting score vectors.
The privacy statement below is conditional on the assumptions in the
manuscript. The MATLAB program simulates the arithmetic; it does not implement
cryptographic secure aggregation or isolated client machines.

## Local preprocessing and protected unit

The HandWritten example sets `standardize_features=true`. Each client z-scores
features using only its own samples; means and scales stay local. Labels are
not passed to local fitting, score normalization, clipping, noise generation,
or aggregation.

The analysis uses replace-one-client adjacency: one complete client's
multi-view dataset is replaced within a fixed cohort. K, the shared feature
schema, public settings, clipping bound, privacy parameters, and retention
ratios are fixed independently of private data. Each client contributes one
jointly clipped vector covering all views.

## One aggregation round

Raw scores are shifted by their per-view minimum and L2-normalized within each
view. The complete multi-view vector is concatenated and clipped so that
norm(q_k,2) <= C. Constant-score views become zero. With equal public weights
1/K, the mechanism is:

~~~text
q_bar           = sum_k(q_k)/K
Delta           = 2*C/K
sigma_agg       = Delta*sqrt(2*log(1.25/delta))/epsilon
sigma_client    = sigma_agg/sqrt(K)
eta_k           ~ N(0,sigma_client^2*I_D)
z_k             = q_k/K + eta_k + a_k
sum_k(a_k)      = 0
released_scores = sum_k(z_k) = q_bar + sum_k(eta_k)
~~~

The server does not divide the sum by K again. Summed noise has covariance
sigma_agg^2*I_D. Feature selection from the same aggregate is post-processing.
Setting dp_enabled=false removes Gaussian noise and provides no DP guarantee.

The classical scale is used for 0<epsilon<1. The implementation also checks
epsilon=1 using the analytic Gaussian privacy profile:

~~~text
Phi(Delta/(2*sigma_agg)-epsilon*sigma_agg/Delta)
 - exp(epsilon)*Phi(-Delta/(2*sigma_agg)-epsilon*sigma_agg/Delta) <= delta
~~~

The HandWritten example uses K=5, C=1, epsilon=1 and delta=1e-5. Its noise scale
is calculated at runtime using the formula above.

## Trust boundary and limitations

The guarantee for the aggregate assumes all K clients participate, noise
shares are independent and generated privately, a secure sum reveals only the
aggregate, and there is no server-client collusion or disclosure of individual
noise shares. The supplied mask cancellation and random streams execute in one
MATLAB process. They provide no cryptographic confidentiality, authentication,
dropout handling, key agreement, secure encoding, transport protection, or
multi-round privacy accounting.

Fixed seeds are used for reproducibility in the public example. They are not
appropriate for a deployed private mechanism, which needs independent private
randomness consistent with the privacy analysis. A calibration formula alone
does not make this simulator a production DP service.

The analyzed release is the noisy score aggregate and the selected indices.
The evaluator uses labels only after selection to set the number of clusters
and calculate ACC/NMI. Selected sample rows are L2-normalized before clustering
by default; this offline step is separate from the protected score normalization.
These pooled offline metrics are outside the protected
release interface and would require separate analysis if disclosed for private
data.

## Evaluation scope

The example runs 30 independently seeded trials on the HandWritten multi-view
input. Each trial creates an approximately equal IID partition across five
clients and retains 40% of the features in each view. The program prints only
the mean ACC and NMI and creates no experiment result files. This small example
illustrates the implementation; broader comparisons require their own
evaluation protocol.

A custom scorer can be supplied through fedarmufs_fit, but the bundled
afrc_local_scorer implements the local model used in the example. The score
protection and aggregation stage consists of one upload round.

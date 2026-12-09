function [objective,G,diagnostics] = AFRC(X,anchor_counts,max_iter,tol,lambda,gamma,standardize_features)
%AFRC Client-local anchor-based feature relationship construction.
%   [OBJECTIVE,G] = AFRC(X,M,MAX_ITER,TOL,LAMBDA,GAMMA) fits the
%   AFRC reconstruction/consensus objective on aligned local views X.
%   M specifies the anchor count in each view. G contains anchor-to-feature
%   relationship matrices. OBJECTIVE includes initialization and all complete
%   optimization sweeps; optional DIAGNOSTICS records stopping information.
%   No labels or data from other clients are accepted.
%
%   Input values are preserved unless STANDARDIZE_FEATURES=true is supplied.
%   Mathematical attribution and numerical solver details are in NOTICE.md
%   and afrc_local_fit.m. This entry point calls the bundled implementation.

    narginchk(2,7);
    if nargin < 3 || isempty(max_iter), max_iter = 100; end
    if nargin < 4 || isempty(tol), tol = 0.01; end
    if nargin < 5 || isempty(lambda), lambda = 1; end
    if nargin < 6 || isempty(gamma), gamma = 1; end
    if nargin < 7 || isempty(standardize_features), standardize_features = false; end
    validateattributes(max_iter,{'numeric'}, ...
        {'real','finite','scalar','integer','positive'});
    validateattributes(tol,{'numeric'},{'real','finite','scalar','positive'});
    validateattributes(lambda,{'numeric'},{'real','finite','scalar','positive'});
    validateattributes(gamma,{'numeric'},{'real','finite','scalar','positive'});
    if ~islogical(standardize_features) || ~isscalar(standardize_features)
        error('AFRC:Options','standardize_features must be true or false.');
    end
    config = struct('anchor_counts',anchor_counts,'max_iter',max_iter, ...
        'tol',tol,'lambda',lambda,'gamma',gamma, ...
        'standardize_features',standardize_features);
    [G,diagnostics] = afrc_local_fit(X,config);
    objective = diagnostics.objective;
end

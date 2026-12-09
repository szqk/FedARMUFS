function X = afrc_simplex_qp_batch(Q,C,X,tolerance,max_iterations)
%AFRC_SIMPLEX_QP_BATCH Solve shared-Hessian simplex QPs in a batch.
%   Each column x_j minimizes x_j'*Q*x_j - 2*C(:,j)'*x_j subject to
%   x_j >= 0 and sum(x_j)=1. Accelerated projected gradient solves the same
%   strictly convex subproblems as the scalar active-set formulation while
%   using matrix operations across all features.

    if nargin < 4 || isempty(tolerance), tolerance = 1e-7; end
    if nargin < 5 || isempty(max_iterations), max_iterations = 300; end
    [m,d] = size(C);
    if ~isequal(size(Q),[m m]) || ~isequal(size(X),[m d]) || ...
            any(~isfinite(Q(:))) || any(~isfinite(C(:))) || ...
            any(~isfinite(X(:)))
        error('AFRC:QPInput','Q, C, and X must be finite and dimensionally consistent.');
    end
    Q = (double(Q)+double(Q)')/2;
    C = double(C);
    X = double(X);
    if any(X(:) < 0) || any(abs(sum(X,1)-1) > 1e-8)
        error('AFRC:QPInput','Every initial column must lie on the probability simplex.');
    end

    eigenvalues = eig(Q);
    lipschitz = max(real(eigenvalues));
    strong_convexity = min(real(eigenvalues));
    if ~isfinite(lipschitz) || strong_convexity <= 0
        error('AFRC:QPInput','Q must be symmetric positive definite.');
    end
    momentum = (sqrt(lipschitz)-sqrt(strong_convexity)) / ...
        (sqrt(lipschitz)+sqrt(strong_convexity));
    accelerated = X;

    for iteration = 1:max_iterations
        next = project_columns(accelerated - (Q*accelerated-C)/lipschitz);
        change = max(abs(next(:)-X(:)));
        accelerated = next + momentum*(next-X);
        X = next;
        if change <= tolerance
            return;
        end
    end
end

function X = project_columns(Y)
    [m,d] = size(Y);
    sorted = sort(Y,1,'descend');
    cumulative = cumsum(sorted,1)-1;
    indices = (1:m)';
    active = sorted-bsxfun(@rdivide,cumulative,indices) > 0;
    support_size = sum(active,1);
    columns = 1:d;
    offsets = sub2ind([m,d],support_size,columns);
    threshold = cumulative(offsets)./support_size;
    X = max(bsxfun(@minus,Y,threshold),0);
end

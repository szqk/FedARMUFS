function [G, diagnostics] = afrc_local_fit(X, config)
%AFRC_LOCAL_FIT Fit the AFRC local factors from the published objective.
%   This is a MATLAB implementation of the equations documented in
%   Liu et al., IEEE TIP 34 (2025), Eqs. (4)-(13), and the FedARMUFS
%   manuscript. It is written from those mathematical descriptions and does
%   not include source files from the upstream AFRC repository.
%
%   X is a cell array of aligned samples-by-features views. config supplies
%   anchor_counts, lambda, gamma, max_iter, and tol. The returned G contains
%   the learned anchor-to-feature relationship matrices.

    [X, dimensions, n] = validate_multiview(X);
    if config.standardize_features
        X = standardize_local_views(X);
    end
    required = {'anchor_counts','lambda','gamma','max_iter','tol'};
    for j = 1:numel(required)
        if ~isfield(config,required{j})
            error('AFRC:Config','Missing local setting: %s.',required{j});
        end
    end
    mv = config.anchor_counts(:)';
    if numel(mv) ~= numel(dimensions) || any(mv < 1) || ...
            any(mv ~= floor(mv))
        error('AFRC:Config','anchor_counts must match the views.');
    end
    lambda = config.lambda;
    gamma = config.gamma;
    max_iter = config.max_iter;
    tolerance = config.tol;
    if lambda <= 0 || gamma <= 0 || max_iter < 1 || tolerance <= 0
        error('AFRC:Config','lambda, gamma, max_iter and tol must be positive.');
    end

    V = numel(X);
    m = sum(mv);
    H = cell(1,V);
    G = cell(1,V);
    W = cell(1,V);
    for v = 1:V
        H{v} = rand(mv(v),n);
        G{v} = rand(mv(v),dimensions(v));
        G{v} = bsxfun(@rdivide,G{v},sum(G{v},1));
        [orthogonal,~] = qr(rand(m,mv(v)),0);
        W{v} = orthogonal;
    end
    consensus = zeros(m,n);
    for v = 1:V
        consensus = consensus + W{v}*H{v};
    end
    consensus = consensus / V;

    objective = zeros(max_iter+1,1);
    relative_change = nan(max_iter+1,1);
    objective(1) = local_objective(X,H,G,W,consensus,lambda,gamma);
    completed = 0;

    for sweep = 1:max_iter
        for v = 1:V
            cross = consensus * H{v}';
            [left,~,right] = svd(cross,'econ');
            W{v} = left * right';

            identity = eye(mv(v));
            coefficient = identity + lambda*(G{v}*G{v}');
            target = W{v}'*consensus + lambda*(G{v}*X{v}');
            H{v} = coefficient \ target;

            quadratic = lambda*(H{v}*H{v}') + gamma*identity;
            linear = lambda*(H{v}*X{v});
            G{v} = afrc_simplex_qp_batch( ...
                quadratic,linear,G{v},1e-7,300);
        end

        consensus = zeros(m,n);
        for v = 1:V
            consensus = consensus + W{v}*H{v};
        end
        consensus = consensus / V;

        completed = sweep;
        objective(sweep+1) = local_objective( ...
            X,H,G,W,consensus,lambda,gamma);
        denominator = max(1,abs(objective(sweep)));
        relative_change(sweep+1) = ...
            abs(objective(sweep+1)-objective(sweep))/denominator;
        if relative_change(sweep+1) <= tolerance
            break;
        end
    end

    diagnostics = struct();
    diagnostics.objective = objective(1:completed+1);
    diagnostics.relative_change = relative_change(1:completed+1);
    diagnostics.sweeps = completed;
end

function value = local_objective(X,H,G,W,consensus,lambda,gamma)
    value = 0;
    for v = 1:numel(X)
        consensus_residual = W{v}*H{v} - consensus;
        reconstruction_residual = X{v} - H{v}'*G{v};
        value = value + sum(consensus_residual(:).^2) + ...
            lambda*sum(reconstruction_residual(:).^2) + ...
            gamma*sum(G{v}(:).^2);
    end
end
function X = standardize_local_views(X)
% Standardize each feature using only this client's samples.
    for v = 1:numel(X)
        center = mean(X{v},1);
        scale = std(X{v},0,1);
        scale(~isfinite(scale) | scale <= sqrt(eps)) = 1;
        X{v} = bsxfun(@rdivide,bsxfun(@minus,X{v},center),scale);
    end
end

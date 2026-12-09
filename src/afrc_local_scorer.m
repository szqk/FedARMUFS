function scores = afrc_local_scorer(local_X, config)
%AFRC_LOCAL_SCORER Fit the cited local AFRC model and return feature scores.
%   The local factors and raw scores remain at the client. Labels are never
%   accepted by this callback.

    [~,G] = AFRC(local_X,config.anchor_counts,config.max_iter, ...
        config.tol,config.lambda,config.gamma,config.standardize_features);
    scores = afrc_feature_scores(G,config.zeta);
end

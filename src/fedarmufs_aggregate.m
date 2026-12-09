function result = fedarmufs_aggregate(client_scores,options)
%FEDARMUFS_AGGREGATE One-round score-protection/aggregation simulation.
%   client_scores{k}{v} contains scores for the shared original features.
%   Local scores may come from the bundled AFRC scorer or another callback.
    if nargin < 2, options = struct(); end
    if ~iscell(client_scores) || ~isvector(client_scores) || numel(client_scores) < 2
        error('FedARMUFS:Scores','Supply score cells from at least two clients.');
    end
    K = numel(client_scores);
    [~,dimensions] = validate_feature_scores(client_scores{1});
    config = fedarmufs_config(dimensions,K,options);
    for k = 1:K
        [client_scores{k},d] = validate_feature_scores(client_scores{k});
        if ~isequal(d,dimensions)
            error('FedARMUFS:Schema','Client %d scores do not match the schema.',k);
        end
    end
    % Distinct streams for masks and client noise, separate from local scoring.
    % These seeded MATLAB streams are for numerical simulation, not deployment.
    seeds = randperm(2^20,K+1);
    mask_stream = RandStream('mt19937ar','Seed',seeds(end));
    masks = repmat({zeros(sum(dimensions),1)},K,1);
    for k = 1:K-1
        for ell = k+1:K
            a = randn(mask_stream,sum(dimensions),1);
            masks{k} = masks{k}+a;
            masks{ell} = masks{ell}-a;
        end
    end
    messages = cell(K,1);
    for k = 1:K
        context = struct('mask_vector',masks{k}, ...
            'noise_stream',RandStream('mt19937ar','Seed',seeds(k)));
        messages{k} = fedarmufs_protect(client_scores{k},config,context);
    end
    result = fedarmufs_server(messages,config);
end

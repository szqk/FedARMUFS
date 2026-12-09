function result = fedarmufs_fit(client_X,local_scorer,options)
%FEDARMUFS_FIT Fit client-local scores and aggregate them.
%   LOCAL_SCORER(local_X,config) must return one raw score vector per view.
%   Use @afrc_local_scorer for the bundled learner. No labels are passed.
    if nargin < 2 || ~isa(local_scorer,'function_handle')
        error('FedARMUFS:LocalScorerRequired', ...
            'Supply @afrc_local_scorer or another local_scorer(local_X,config).');
    end
    if nargin < 3, options = struct(); end
    if ~iscell(client_X) || ~isvector(client_X) || numel(client_X) < 2
        error('FedARMUFS:Data','Provide a cell vector with at least two clients.');
    end
    K = numel(client_X);
    [~,dimensions] = validate_multiview(client_X{1});
    config = fedarmufs_config(dimensions,K,options);
    for k = 1:K
        [~,d] = validate_multiview(client_X{k});
        if ~isequal(d,dimensions)
            error('FedARMUFS:Schema','Client %d does not share the schema.',k);
        end
    end
    client_scores = cell(K,1);
    for k = 1:K
        [local_X,~] = validate_multiview(client_X{k});
        [scores,d] = validate_feature_scores(local_scorer(local_X,config));
        if ~isequal(d,dimensions)
            error('FedARMUFS:Schema','Scorer output for client %d has the wrong schema.',k);
        end
        client_scores{k} = scores;
    end
    result = fedarmufs_aggregate(client_scores,options);
end

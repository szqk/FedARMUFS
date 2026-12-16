function [acc,nmi,labels] = evaluate_selected_features(X,selected,Y,num_replicates,standardize_features,row_normalize,max_kmeans_iter)
%EVALUATE_SELECTED_FEATURES Offline clustering of selected original features.
%   Y is used only here: it supplies the number of clusters and evaluation
%   labels. This pooled evaluator is not part of the protected server API.
%   Original input values are retained by default. Optional feature-wise
%   z-scoring must be explicitly requested and reported as preprocessing.
%   ROW_NORMALIZE optionally scales each concatenated sample to unit L2
%   norm after feature selection. Zero rows remain zero.
    [X,dimensions,n] = validate_multiview(X);
    if nargin < 4 || isempty(num_replicates), num_replicates = 1; end
    if nargin < 5 || isempty(standardize_features), standardize_features = false; end
    if nargin < 6 || isempty(row_normalize), row_normalize = false; end
    if nargin < 7 || isempty(max_kmeans_iter), max_kmeans_iter = 1000; end
    validateattributes(num_replicates,{'numeric'}, ...
        {'real','finite','scalar','integer','positive'});
    validateattributes(max_kmeans_iter,{'numeric'}, ...
        {'real','finite','scalar','integer','positive'});
    if ~islogical(standardize_features) || ~isscalar(standardize_features)
        error('FedARMUFS:Options','standardize_features must be true or false.');
    end
    if ~islogical(row_normalize) || ~isscalar(row_normalize)
        error('FedARMUFS:Options','row_normalize must be true or false.');
    end
    if ~iscell(selected) || numel(selected) ~= numel(X)
        error('FedARMUFS:Selection', 'Provide one selected index vector per view.');
    end
    validateattributes(Y, {'numeric'}, {'real','finite','vector','numel',n});
    data = [];
    for v = 1:numel(X)
        indices = selected{v};
        validateattributes(indices, {'numeric'}, ...
            {'real','finite','vector','integer','positive','nonempty','<=',dimensions(v)});
        if numel(unique(indices)) ~= numel(indices)
            error('FedARMUFS:Selection', 'Selected features must be unique.');
        end
        data = [data,X{v}(:,indices)]; %#ok<AGROW>
    end
    if standardize_features
        scale = std(data,0,1); scale(scale <= eps) = 1;
        data = bsxfun(@rdivide,bsxfun(@minus,data,mean(data,1)),scale);
    end
    if row_normalize
        scale = sqrt(sum(data.^2,2)); scale(scale <= eps) = 1;
        data = bsxfun(@rdivide,data,scale);
    end
    labels = reference_kmeans(data,numel(unique(Y)),num_replicates,max_kmeans_iter);
    [acc,nmi] = clustering_metrics(Y,labels);
end

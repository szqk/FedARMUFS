function [cluster_labels, centers, objective] = reference_kmeans(data, num_clusters, num_replicates, max_iter)
%REFERENCE_KMEANS Toolbox-free K-means with K-means++ initialization.
%   CLUSTER_LABELS = REFERENCE_KMEANS(DATA, NUM_CLUSTERS) clusters the rows of
%   DATA using squared Euclidean distance.  The implementation only uses
%   base MATLAB functions, so it does not require Statistics and Machine
%   Learning Toolbox.  The best solution over NUM_REPLICATES runs is kept.

    if nargin < 3 || isempty(num_replicates)
        num_replicates = 20;
    end
    if nargin < 4 || isempty(max_iter)
        max_iter = 1000;
    end

    if ~isnumeric(data) || ~isreal(data) || ndims(data) ~= 2 || isempty(data)
        error('data must be a nonempty real numeric matrix.');
    end
    data = double(data);
    if any(~isfinite(data(:)))
        error('data must not contain NaN or Inf.');
    end

    num_samples = size(data, 1);
    if ~isnumeric(num_clusters) || ~isscalar(num_clusters) || ...
            ~isfinite(num_clusters) || num_clusters < 1 || ...
            num_clusters ~= floor(num_clusters) || num_clusters > num_samples
        error('num_clusters must be a positive integer no greater than the sample count.');
    end
    if ~isnumeric(num_replicates) || ~isscalar(num_replicates) || ...
            ~isfinite(num_replicates) || num_replicates < 1 || ...
            num_replicates ~= floor(num_replicates)
        error('num_replicates must be a positive integer.');
    end
    if ~isnumeric(max_iter) || ~isscalar(max_iter) || ...
            ~isfinite(max_iter) || max_iter < 1 || max_iter ~= floor(max_iter)
        error('max_iter must be a positive integer.');
    end

    best_objective = inf;
    cluster_labels = zeros(num_samples, 1);
    centers = zeros(num_clusters, size(data, 2));

    for replicate = 1:num_replicates
        current_centers = initialize_kmeanspp(data, num_clusters);
        previous_labels = zeros(num_samples, 1);

        for iteration = 1:max_iter
            distances = squared_distances(data, current_centers);
            [minimum_distances, current_labels] = min(distances, [], 2);
            current_labels = repair_empty_clusters( ...
                current_labels, minimum_distances, num_clusters);
            current_centers = recompute_centers(data, current_labels, num_clusters);

            if isequal(current_labels, previous_labels)
                break;
            end
            previous_labels = current_labels;
        end

        residuals = data - current_centers(current_labels, :);
        current_objective = sum(sum(residuals .^ 2, 2));
        if current_objective < best_objective
            best_objective = current_objective;
            cluster_labels = current_labels;
            centers = current_centers;
        end
    end

    objective = best_objective;
end

function centers = initialize_kmeanspp(data, num_clusters)
% Choose well-separated initial centers without relying on randsample.

    num_samples = size(data, 1);
    centers = zeros(num_clusters, size(data, 2));
    selected = false(num_samples, 1);

    first_index = randi(num_samples);
    centers(1, :) = data(first_index, :);
    selected(first_index) = true;
    closest_distances = squared_distances(data, centers(1, :));

    for cluster = 2:num_clusters
        weights = closest_distances;
        weights(selected) = 0;
        total_weight = sum(weights);

        if ~isfinite(total_weight) || total_weight == 0
            candidates = find(~selected);
            next_index = candidates(randi(numel(candidates)));
        else
            threshold = rand * total_weight;
            next_index = find(cumsum(weights) > threshold, 1, 'first');
            if isempty(next_index)
                next_index = find(~selected, 1, 'last');
            end
        end

        centers(cluster, :) = data(next_index, :);
        selected(next_index) = true;
        closest_distances = min(closest_distances, ...
            squared_distances(data, centers(cluster, :)));
    end
end

function labels = repair_empty_clusters(labels, minimum_distances, num_clusters)
% Move the farthest eligible sample into each empty cluster.

    cluster_counts = accumarray(labels, 1, [num_clusters, 1]);
    empty_clusters = find(cluster_counts == 0);

    for i = 1:numel(empty_clusters)
        candidates = find(cluster_counts(labels) > 1);
        [~, candidate_position] = max(minimum_distances(candidates));
        sample_index = candidates(candidate_position);
        source_cluster = labels(sample_index);
        target_cluster = empty_clusters(i);

        labels(sample_index) = target_cluster;
        cluster_counts(source_cluster) = cluster_counts(source_cluster) - 1;
        cluster_counts(target_cluster) = 1;
        minimum_distances(sample_index) = -inf;
    end
end

function centers = recompute_centers(data, labels, num_clusters)
    centers = zeros(num_clusters, size(data, 2));
    for cluster = 1:num_clusters
        centers(cluster, :) = mean(data(labels == cluster, :), 1);
    end
end

function distances = squared_distances(data, centers)
% Return the squared Euclidean distance from each row to each center.

    data_norm = sum(data .^ 2, 2);
    center_norm = sum(centers .^ 2, 2)';
    distances = bsxfun(@plus, data_norm, center_norm) - 2 * (data * centers');
    distances(distances < 0) = 0; % Round-off can produce tiny negatives.
end
